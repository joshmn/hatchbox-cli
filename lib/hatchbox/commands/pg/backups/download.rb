# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      module Backups
        class Download < Hatchbox::Command
          include Hatchbox::Commands::Pg::Backups::Tools

          MAX_REDIRECTS = 3
          BACKUP_DIR = "/home/deploy/backups"

          describe "pg:backups:download",
            summary: "download the latest backup",
            args: { database: "[DATABASE]" },
            ssh: :backups,
            flags: [
              ["-o", "--output FILE", "where to write it, the backup's own file name unless you say otherwise"],
              [nil, "--dump", "skip the backups and dump the database over SSH now"]
            ],
            help: [
              "Backups kept with the local provider come down with scp from /home/deploy/backups",
              "on the database server. With no backup to download, it offers to dump the",
              "database over SSH instead."
            ]

          def call
            record = one_database
            return dump(record) if options.dump

            config = backup_configuration(record)
            provider = config["backup_provider"].to_s.downcase
            found = ["", "local"].include?(provider) && !config.key?("error") ? local_backup(record) : stored_backup(record: record, config: config)
            return found.call if found

            offer_dump(record)
          end

          private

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

            -> { fetch_url(record: record, data: data, url: url) }
          end

          def fetch_url(record:, data:, url:)
            output = output_for(default_name(url))
            ui.action("Downloading the #{formatter.short_date(data["last_backup_at"])} backup of #{title_for(record)} (#{record["name"]}) to #{output}") do |step|
              size = fetch(uri: URI.parse(url), output: output)
              step.status = "done, #{megabytes(size)}"
            end
            0
          end

          def local_backup(record)
            target = Hatchbox::SshTarget.for(session) { database_server }
            pattern = "#{Shellwords.escape(File.join(BACKUP_DIR, record["name"].to_s))}/*/*.tar.gz"
            found, status = Open3.capture2(*target.ssh(command: "ls -1 #{pattern} 2>/dev/null | sort | tail -n 1"))
            raise Hatchbox::Error, "Could not ssh to #{target.address}. #{session.config.ssh_hint(remote: session.remote, key: "user")}" if status.exitstatus == 255

            path = found.strip
            return nil if path.empty?

            -> { copy_local(record: record, target: target, path: path) }
          rescue Errno::ENOENT
            raise Hatchbox::Error, "ssh is required and is not installed."
          end

          def copy_local(record:, target:, path:)
            output = output_for(File.basename(path))
            argv = ["scp", "-q", "-P", target.port.to_s] + Hatchbox.ssh_options + ["#{target.address}:#{Shellwords.escape(path)}", "#{output}.part"]
            ui.action("Copying the #{taken_at(path)} backup of #{title_for(record)} (#{record["name"]}) from #{target.label} to #{output}") do |step|
              finish(code: Hatchbox.run(argv), output: output, step: step)
            end
          end

          def taken_at(path)
            parts = File.basename(File.dirname(path)).split(".")
            return File.basename(File.dirname(path)) unless parts.length == 6 && parts.all? { |part| part.match?(/\A\d+\z/) }

            formatter.short_date(Time.utc(*parts.map { |part| part.to_i }).iso8601)
          end

          def offer_dump(record)
            question = "#{title_for(record)} (#{record["name"]}) has no backup to download. Dump it over SSH now? [y/N] "
            raise Hatchbox::Error, "#{title_for(record)} has no backup to download. Pass --dump to dump it over SSH now." unless prompt.available?
            return 1 unless prompt.yes?(question: question)

            dump(record)
          end

          def dump(record)
            database = Hatchbox::Database.new(private_text(record))
            target = Hatchbox::SshTarget.for(session) { database_server }
            output = output_for("#{record["name"]}.dump")
            argv = target.ssh(command: "bash -c #{Shellwords.escape(dump_script(database))}")
            ui.action("Dumping #{title_for(record)} (#{record["name"]}) on #{target.label} to #{output}") do |step|
              IO.popen(argv, "w", out: ["#{output}.part", File::WRONLY | File::CREAT | File::TRUNC, 0o600]) { |io| feed(io: io, text: database.password) }
              finish(code: Hatchbox.exit_code($?), output: output, step: step)
            end
          rescue Errno::ENOENT
            raise Hatchbox::Error, "ssh is required and is not installed."
          end

          def feed(io:, text:)
            io.puts(text)
          rescue Errno::EPIPE
            nil
          end

          def dump_script(database)
            argv = ["pg_dump", "-F", "c", "-h", database.host, "-p", database.port, "-U", database.user, "-d", database.name]
            "IFS= read -r PGPASSWORD; export PGPASSWORD PGSSLMODE=#{Shellwords.escape(database.sslmode)}; exec #{Shellwords.join(argv)}"
          end

          def private_text(record)
            text = record["private_connection_uri"].to_s
            text = record["public_connection_uri"].to_s if Hatchbox.blank?(text)
            raise Hatchbox::Error, "That database has no connection URI, so there's nothing to dump." if Hatchbox.blank?(text)

            text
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

          def output_for(name)
            output = options.output || name
            raise Hatchbox::Error, "#{output} already exists. Pick another name with --output." if File.exist?(output) && options.output.nil?

            output
          end

          def default_name(url)
            name = File.basename(URI.decode_www_form_component(URI.parse(url).path.to_s))
            name.empty? || name == "/" ? "latest.dump" : name
          end

          def fetch(uri:, output:, hops: 0)
            raise Hatchbox::Error, "Too many redirects fetching the backup." if hops > MAX_REDIRECTS

            Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: 15, read_timeout: 300) do |http|
              http.request_get(uri.request_uri) do |response|
                return fetch(uri: URI.parse(response["location"]), output: output, hops: hops + 1) if response.is_a?(Net::HTTPRedirection)
                raise Hatchbox::Error, "Storage returned HTTP #{response.code} for the backup." unless response.is_a?(Net::HTTPSuccess)

                return save(response: response, output: output)
              end
            end
          end

          def save(response:, output:)
            written = 0
            File.open("#{output}.part", "wb") do |file|
              response.read_body do |chunk|
                file.write(chunk)
                written += chunk.bytesize
              end
            end
            File.rename("#{output}.part", output)
            written
          end

          def megabytes(bytes)
            format("%.1f MB", bytes / 1_048_576.0)
          end
        end
      end
    end
  end
end
