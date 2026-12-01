# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      module Backups
        module Fetching
          MAX_REDIRECTS = 3
          BACKUP_DIR = "/home/deploy/backups"

          Latest = Struct.new(:kind, :location, :name, :taken_at, :target, :size, keyword_init: true)

          private

          def latest_backup(record)
            config = backup_configuration(record)
            provider = config["backup_provider"].to_s.downcase
            ["", "local"].include?(provider) && !config.key?("error") ? local_backup(record) : stored_backup(record: record, config: config)
          end

          def fetch_backup(record:, backup:, output:, shown: output)
            backup.kind == :stored ? fetch_url(record: record, backup: backup, output: output, shown: shown) : copy_local(record: record, backup: backup, output: output, shown: shown)
          end

          def stored_backup(record:, config:)
            response = client.raw(method: "GET", path: "/databases/#{record["id"]}/backups/latest")
            unless response.ok?
              raise Hatchbox::Error, client.error_message(response) if config.key?("error")

              ui.warning(client.error_message(response))
              return nil
            end

            data = response.json || {}
            url = data["url"].to_s
            return nil if url.empty?

            Latest.new(kind: :stored, location: url, name: default_name(url), taken_at: formatter.short_date(data["last_backup_at"]))
          end

          def local_backup(record)
            target = Hatchbox::SshTarget.for(session) { database_server }
            pattern = "#{Shellwords.escape(File.join(BACKUP_DIR, record["name"].to_s))}/*/*.tar.gz"
            script = "f=$(ls -1 #{pattern} 2>/dev/null | sort | tail -n 1); [ -n \"$f\" ] && wc -c < \"$f\" && printf '%s\\n' \"$f\""
            found, status = Open3.capture2(*target.ssh(command: script))
            raise Hatchbox::Error, "Could not ssh to #{target.address}. #{session.config.ssh_hint(remote: session.remote, key: "user")}" if status.exitstatus == 255

            size, path = found.lines.map { |line| line.strip }
            return nil if Hatchbox.blank?(path)

            Latest.new(kind: :local, location: path, name: File.basename(path), taken_at: taken_at(path), target: target, size: size.to_i)
          rescue Errno::ENOENT
            raise Hatchbox::Error, "ssh is required and is not installed."
          end

          def fetch_url(record:, backup:, output:, shown:)
            ui.action(["Downloading the #{backup.taken_at} backup of #{title_for(record)} (#{record["name"]})", shown].compact.join(" to ")) do |step|
              size = fetch(uri: URI.parse(backup.location), output: output, step: step)
              step.status = "done, #{megabytes(size)}"
            end
            0
          end

          def copy_local(record:, backup:, output:, shown:)
            target = backup.target
            argv = ["scp", "-q", "-P", target.port.to_s] + Hatchbox.ssh_options + ["#{target.address}:#{Shellwords.escape(backup.location)}", "#{output}.part"]
            ui.action(["Copying the #{backup.taken_at} backup of #{title_for(record)} (#{record["name"]}) from #{target.label}", shown].compact.join(" to ")) do |step|
              finish(code: Hatchbox::Transfer.follow(pid: Process.spawn(*argv), path: "#{output}.part", total: backup.size, step: step), output: output, step: step)
            end
          rescue Errno::ENOENT
            raise Hatchbox::Error, "scp is required and is not installed."
          end

          def taken_at(path)
            parts = File.basename(File.dirname(path)).split(".")
            return File.basename(File.dirname(path)) unless parts.length == 6 && parts.all? { |part| part.match?(/\A\d+\z/) }

            formatter.short_date(Time.utc(*parts.map { |part| part.to_i }).iso8601)
          end

          def database_server
            found = app.fleet.holding("postgresql")
            raise Hatchbox::Error, "Could not tell which server holds the database. #{session.config.ssh_hint(remote: session.remote, key: "host")}" unless found

            found
          end

          def finish(code:, output:, step:)
            unless code.zero?
              FileUtils.rm_f("#{output}.part")
              step.status = color.red("failed", io: $stderr)
              return code
            end

            File.rename("#{output}.part", output)
            step.status = "done, #{megabytes(File.size(output))}"
            0
          end

          def default_name(url)
            name = File.basename(URI.decode_www_form_component(URI.parse(url).path.to_s))
            name.empty? || name == "/" ? "latest.dump" : name
          end

          def fetch(uri:, output:, step:, hops: 0)
            raise Hatchbox::Error, "Too many redirects fetching the backup." if hops > MAX_REDIRECTS

            Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: 15, read_timeout: 300) do |http|
              http.request_get(uri.request_uri) do |response|
                return fetch(uri: URI.parse(response["location"]), output: output, step: step, hops: hops + 1) if response.is_a?(Net::HTTPRedirection)
                raise Hatchbox::Error, "Storage returned HTTP #{response.code} for the backup." unless response.is_a?(Net::HTTPSuccess)

                return save(response: response, output: output, step: step)
              end
            end
          end

          def save(response:, output:, step:)
            total = response["content-length"]&.to_i
            written = 0
            File.open("#{output}.part", "wb") do |file|
              response.read_body do |chunk|
                file.write(chunk)
                written += chunk.bytesize
                step.transfer(done: written, total: total)
              end
            end
            File.rename("#{output}.part", output)
            written
          rescue Interrupt, StandardError
            FileUtils.rm_f("#{output}.part")
            raise
          end

          def megabytes(bytes)
            format("%.1f MB", bytes / 1_048_576.0)
          end
        end
      end
    end
  end
end
