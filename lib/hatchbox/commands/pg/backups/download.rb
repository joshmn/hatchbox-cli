# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      module Backups
        class Download < Hatchbox::Command
          include Hatchbox::Commands::Pg::Backups::Tools
          include Hatchbox::Commands::Pg::Backups::Fetching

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
              "database over SSH instead. Load what comes down with hatchbox pg:load."
            ]

          def call
            record = one_database
            return dump(record) if options[:dump]

            backup = latest_backup(record)
            return offer_dump(record) unless backup

            fetch_backup(record: record, backup: backup, output: output_for(backup.name))
          end

          private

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
              reader, writer = IO.pipe
              pid = Process.spawn(*argv, in: reader, out: ["#{output}.part", File::WRONLY | File::CREAT | File::TRUNC, 0o600])
              reader.close
              feed(io: writer, text: database.password)
              finish(code: Hatchbox::Transfer.follow(pid: pid, path: "#{output}.part", step: step), output: output, step: step)
            end
          rescue Errno::ENOENT
            raise Hatchbox::Error, "ssh is required and is not installed."
          end

          def feed(io:, text:)
            io.puts(text)
          rescue Errno::EPIPE
            nil
          ensure
            io.close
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

          def output_for(name)
            output = options[:output] || name
            raise Hatchbox::Error, "#{output} already exists. Pick another name with --output." if File.exist?(output) && options[:output].nil?

            output
          end
        end
      end
    end
  end
end
