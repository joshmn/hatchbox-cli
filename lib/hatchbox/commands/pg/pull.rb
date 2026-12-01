# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      class Pull < Hatchbox::Command
        include Hatchbox::Commands::Pg::Tools
        include Hatchbox::Commands::Pg::Restoring
        include Hatchbox::Commands::Pg::Backups::Fetching

        DUMPING = /dumping contents of table/

        DUMPED_TABLES = <<~SQL
          SELECT n.nspname, c.relname
          FROM pg_class c
          JOIN pg_namespace n ON n.oid = c.relnamespace
          WHERE c.relkind = 'r'
            AND n.nspname NOT IN ('pg_catalog', 'information_schema')
            AND n.nspname !~ '^pg_(toast|temp)'
            AND NOT EXISTS (SELECT 1 FROM pg_depend d WHERE d.classid = 'pg_class'::regclass AND d.objid = c.oid AND d.deptype = 'e')
        SQL

        describe "pg:pull",
          summary: "pull the database into a new local database",
          args: { source: "SOURCE", target: "TARGET" },
          ssh: :tunnel,
          flags: [
            ["-j", "--jobs N", "tables to dump and restore at once, default #{Hatchbox::Commands::Pg::Restoring::JOBS}"],
            [nil, "--backup", "restore the latest backup instead of dumping the database now"],
            [nil, "--exclude-table TABLES", "tables to leave out entirely, separated by semicolons"],
            [nil, "--exclude-table-data TABLES", "tables to copy without their data, separated by semicolons"],
            [nil, "--data-only", "copy rows into an existing local database that already has the schema"],
            [nil, "--direct", "connect straight to the database host instead of through an SSH tunnel"]
          ],
          help: [
            "SOURCE is the app's database, like DATABASE_URL. TARGET is a local database name",
            "or URL, which must not exist yet; it is created with createdb. Needs pg_dump,",
            "pg_restore, psql and createdb at least as new as the server.",
            "",
            "The dump goes to a temporary directory first, about the size of the server's",
            "table data, so tables can be dumped and restored in parallel. Indexes and",
            "constraints are built after the data. Each dump job is a connection to the",
            "server, so a high --jobs puts more load on it.",
            "",
            "--backup downloads the latest backup instead, which leaves the server alone and",
            "is as old as that backup. It works with backups kept in your own storage, not",
            "the local provider's. --exclude-table can't be used with it.",
            "",
            "Column options the local server doesn't know, which some server builds add,",
            "are left out of the schema.",
            "",
            "With --data-only, TARGET must already exist with a schema matching the server's,",
            "like after bin/rails db:schema:load. Every table in it is emptied once the dump",
            "finishes, then the rows are restored with triggers off, which needs a superuser",
            "locally. It's slower than a full pull, since every row updates indexes that",
            "already exist.",
            "",
            "TABLES take pg_dump patterns, like public.ahoy_*."
          ],
          examples: [
            "$ hatchbox pg:pull DATABASE_URL fpd_development",
            "$ hatchbox pg:pull DATABASE_URL fpd_development --backup",
            "$ hatchbox pg:pull DATABASE_URL fpd_development -j 8 --exclude-table 'ahoy_visits;ahoy_events'",
            "$ hatchbox pg:pull DATABASE_URL fpd_development --data-only"
          ]

        def call
          raise Hatchbox::Error, "--exclude-table can't be used with --backup. Use --exclude-table-data to skip a table's rows." if options[:backup] && tables(options[:exclude_table]).any?

          record = postgres(args[:source])
          target = args[:target]
          jobs = job_count
          backup = options[:backup] ? find_backup(record) : nil
          prepare_target(target)
          Dir.mktmpdir("hatchbox-pull") do |tmp|
            backup ? from_backup(record: record, backup: backup, target: target, tmp: tmp, jobs: jobs) : from_server(record: record, target: target, tmp: tmp, jobs: jobs)
          end
        end

        private

        def find_backup(record)
          backup = latest_backup(record)
          raise Hatchbox::Error, "#{title_for(record)} has no backup to restore. Drop --backup to dump it now." unless backup
          raise Hatchbox::Error, "--backup needs a backup kept in your own storage. This one is with the local provider, so drop --backup or copy it down with hatchbox pg:backups:download." if backup.kind == :local

          backup
        end

        def from_backup(record:, backup:, target:, tmp:, jobs:)
          archive = File.join(tmp, backup.name)
          code = fetch_backup(record: record, backup: backup, output: archive, shown: nil)
          return code unless code.zero?

          restore_archive(target: target, archive: archive, jobs: jobs, skip_data: tables(options[:exclude_table_data]))
        end

        def from_server(record:, target:, tmp:, jobs:)
          archive = File.join(tmp, "dump")
          code = with_connection(record) do |database, host, port|
            total = table_count(database: database, host: host, port: port)
            ui.action("Dumping #{record["name"]} with #{jobs_label(jobs)}") do |step|
              dumped = dump(database: database, host: host, port: port, dir: archive, jobs: jobs, step: step, total: total)
              step.status = color.yellow("failed", io: $stderr) unless dumped.zero?
              dumped
            end
          end
          return code unless code.zero?

          restore_archive(target: target, archive: archive, jobs: jobs)
        end

        def dump(database:, host:, port:, dir:, jobs:, step:, total:)
          argv = ["pg_dump", "--verbose", "-F", "d", "-Z", "0", "-j", jobs.to_s, "-f", dir, "--no-acl", "--no-owner", "-h", host, "-p", port, "-U", database.user, "-d", database.name]
          argv << "--data-only" if options[:data_only]
          argv += tables(options[:exclude_table]).map { |table| "--exclude-table=#{table}" }
          argv += tables(options[:exclude_table_data]).map { |table| "--exclude-table-data=#{table}" }
          finished = jobs > 1 ? FINISHED : DUMPING
          done = 0
          ticker = Thread.new do
            loop do
              step.count(done: [done, total].min, total: total, unit: "tables", detail: "#{megabytes(written(dir))} written")
              sleep(0.5)
            end
          end
          watch(argv: argv, env: pg_environment(database: database, dangerous: false), step: step) { |line| done += line.scan(finished).length }
        ensure
          ticker&.kill
          step.count(done: [done, total].min, total: total, unit: "tables", detail: "#{megabytes(written(dir))} written") if ticker
        end

        def table_count(database:, host:, port:)
          argv = ["psql", "-X", "-At", "-F", "\t", "-h", host, "-p", port, "-U", database.user, "-d", database.name, "-c", DUMPED_TABLES]
          output, status = Open3.capture2(pg_environment(database: database, dangerous: false), *argv)
          return 0 unless status.success?

          skipped = (tables(options[:exclude_table]) + tables(options[:exclude_table_data])).map { |pattern| table_matcher(pattern) }
          output.each_line.count do |line|
            schema, name = line.chomp.split("\t", 2)
            skipped.none? { |matcher| matcher.call(schema, name) }
          end
        end

        def written(dir)
          Dir.glob(File.join(dir, "*")).sum { |path| File.size?(path).to_i }
        end
      end
    end
  end
end
