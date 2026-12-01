# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      module Restoring
        JOBS = 4

        COLUMN_OPTIONS = ["n_distinct", "n_distinct_inherited"].freeze

        COLUMN_SET = /\A(?<head>ALTER TABLE ONLY .+ ALTER COLUMN .+ SET )\((?<options>.+)\);\z/

        TABLE_DATA = /\A\d+; \d+ \d+ TABLE DATA (?<schema>\S+) (?<name>\S+) /

        FINISHED = /finished item \d+/

        SERIAL_ITEM = /pg_restore: (processing data for table|executing SEQUENCE SET|creating )/

        PREFIX = /\A(\s*pg_(restore|dump):\s*)+/

        SHOWN = /\A(error|warning|detail|hint|Command was)/

        STRAY = /\A(connecting|executing|processing|launching|finished|creating|entering|dumping|reading|saving|setting)\b/

        RESTORE_SETTINGS = ["-c maintenance_work_mem=512MB", "-c synchronous_commit=off"].freeze

        TRUNCATE_ALL = <<~SQL
          DO $$
          DECLARE tables text;
          BEGIN
            SELECT string_agg(format('%I.%I', schemaname, tablename), ', ') INTO tables
            FROM pg_tables WHERE schemaname NOT IN ('pg_catalog', 'information_schema');
            IF tables IS NOT NULL THEN
              EXECUTE 'TRUNCATE ' || tables || ' RESTART IDENTITY CASCADE';
            END IF;
          END $$;
        SQL

        COUNT_TABLES = "select count(*) from pg_tables where schemaname not in ('pg_catalog', 'information_schema')"

        private

        def job_count
          jobs = (options[:jobs] || JOBS).to_i
          raise Hatchbox::Error, "--jobs must be a whole number of at least 1." unless jobs.positive?

          jobs
        end

        def tables(list)
          list.to_s.split(";").map { |table| table.strip }.reject { |table| table.empty? }
        end

        def prepare_target(target)
          options[:data_only] ? check_schema(target) : create(target)
        end

        def restore_archive(target:, archive:, jobs:, skip_data: [])
          jobs = 1 if archive_format(archive) == :tar
          Dir.mktmpdir("hatchbox-restore") do |tmp|
            list, dropped = skip_data.any? ? toc_without_data(archive: archive, patterns: skip_data, path: File.join(tmp, "toc.list")) : [nil, 0]
            sections = options[:data_only] ? ["data"] : ["data", "post-data"]
            total = entries(archive: archive, sections: sections) - dropped
            if options[:data_only]
              restore_data(target: target, archive: archive, jobs: jobs, list: list, total: total)
            else
              restore_all(target: target, archive: archive, jobs: jobs, list: list, total: total)
            end
          end
        end

        def archive_format(archive)
          return :directory if File.directory?(archive)

          head = File.binread(archive, 512).to_s
          return :custom if head.start_with?("PGDMP")
          return :tar if head.byteslice(257, 5) == "ustar"
          raise Hatchbox::Error, "#{archive} is gzipped. Unpack it first and point at the dump inside." if head.start_with?("\x1F\x8B".b)

          raise Hatchbox::Error, "#{archive} isn't a pg_dump archive. If it's plain SQL, load it with psql -f instead."
        rescue Errno::ENOENT
          raise Hatchbox::Error, "#{archive} doesn't exist."
        end

        def restore_all(target:, archive:, jobs:, list:, total:)
          schema = ui.action("Creating the schema") do |step|
            errors = create_schema(target: target, archive: archive, list: list)
            step.status = color.yellow("#{errors} errors", io: $stderr) if errors.positive?
            errors.positive? ? 1 : 0
          end
          data = ui.action("Restoring data, indexes and constraints with #{jobs_label(jobs)}") do |step|
            argv = restore_argv(jobs: jobs, list: list) + ["--section=data", "--section=post-data", "-d", target, archive]
            restored = run_restore(argv: argv, step: step, total: total, parallel: jobs > 1)
            step.status = color.yellow("finished with errors", io: $stderr) unless restored.zero?
            restored
          end
          [schema, data].max
        end

        def restore_data(target:, archive:, jobs:, list:, total:)
          truncate(target)
          ui.action("Restoring data with #{jobs_label(jobs)}") do |step|
            argv = restore_argv(jobs: jobs, list: list) + ["--data-only", "--disable-triggers", "-d", target, archive]
            restored = run_restore(argv: argv, step: step, total: total, parallel: jobs > 1)
            step.status = color.yellow("finished with errors", io: $stderr) unless restored.zero?
            restored
          end
        end

        def jobs_label(jobs)
          jobs == 1 ? "1 job" : "#{jobs} jobs"
        end

        def restore_argv(jobs:, list:)
          argv = ["pg_restore", "--verbose", "--no-acl", "--no-owner"]
          argv += ["-j", jobs.to_s] if jobs > 1
          list ? argv + ["-L", list] : argv
        end

        def run_restore(argv:, step:, total:, parallel:)
          done = 0
          step.count(done: done, total: total, unit: "items")
          watch(argv: argv, env: restore_environment, step: step) do |line|
            found = parallel ? line.scan(FINISHED).length : (SERIAL_ITEM.match?(line) ? 1 : 0)
            next unless found.positive?

            done += found
            step.count(done: [done, total].min, total: total, unit: "items")
          end
        end

        def watch(argv:, env:, step:)
          Open3.popen2e(env, *argv) do |stdin, output, waiter|
            stdin.close
            output.each_line do |line|
              yield(line)
              step.say(line.chomp) unless chatter?(line)
            end
            Hatchbox.exit_code(waiter.value)
          end
        rescue Errno::ENOENT
          raise Hatchbox::Error, "#{argv.first} is required and is not installed."
        end

        def chatter?(line)
          bare = line.sub(PREFIX, "").lstrip
          return false if SHOWN.match?(bare)
          return true if PREFIX.match?(line)

          STRAY.match?(bare)
        end

        def entries(archive:, sections:)
          toc, status = Open3.capture2("pg_restore", "-l", *sections.map { |section| "--section=#{section}" }, archive)
          raise Hatchbox::Error, "pg_restore couldn't list #{archive}." unless status.success?

          toc.each_line.count { |line| !line.start_with?(";") && !line.strip.empty? }
        end

        def create_schema(target:, archive:, list:)
          argv = ["pg_restore", "--no-acl", "--no-owner", "--section=pre-data", "-f", "-"]
          argv += ["-L", list] if list
          sql, status = Open3.capture2(*argv, archive)
          raise Hatchbox::Error, "pg_restore couldn't read the schema from #{archive}." unless status.success?

          output, = Open3.capture2e(restore_environment, "psql", "-X", "-q", "-d", target, "-f", "-", stdin_data: portable(sql))
          errors = output.lines.select { |line| line.include?("ERROR:") }
          $stderr.print("\n", output) if errors.any?
          errors.length
        rescue Errno::ENOENT
          raise Hatchbox::Error, "pg_restore and psql are required and one isn't installed."
        end

        def portable(sql)
          sql.each_line.filter_map do |line|
            match = COLUMN_SET.match(line.chomp)
            next line unless match

            kept = match[:options].split(/,\s*/).select { |option| COLUMN_OPTIONS.include?(option.split("=").first) }
            "#{match[:head]}(#{kept.join(", ")});\n" if kept.any?
          end.join
        end

        def toc_without_data(archive:, patterns:, path:)
          toc, status = Open3.capture2("pg_restore", "-l", archive)
          raise Hatchbox::Error, "pg_restore couldn't list #{archive}." unless status.success?

          matchers = patterns.map { |pattern| table_matcher(pattern) }
          dropped, kept = toc.each_line.partition do |line|
            match = TABLE_DATA.match(line)
            match && matchers.any? { |matcher| matcher.call(match[:schema], match[:name]) }
          end
          File.write(path, kept.join)
          [path, dropped.length]
        end

        def table_matcher(pattern)
          schema, name = pattern.include?(".") ? pattern.split(".", 2) : [nil, pattern]
          glob = ->(text) { Regexp.new("\\A#{Regexp.escape(text).gsub("\\*", ".*").gsub("\\?", ".")}\\z") }
          wanted_name = glob.call(name)
          wanted_schema = schema ? glob.call(schema) : nil
          ->(found_schema, found_name) { wanted_name.match?(found_name) && (wanted_schema.nil? || wanted_schema.match?(found_schema)) }
        end

        def restore_environment
          { "PGOPTIONS" => [ENV["PGOPTIONS"], *RESTORE_SETTINGS].reject { |part| Hatchbox.blank?(part) }.join(" ") }
        end

        def check_schema(target)
          output, status = Open3.capture2e("psql", "-X", "-At", "-d", target, "-c", COUNT_TABLES)
          raise Hatchbox::Error, "Can't open local database #{target}:\n#{output.strip}\nCreate it and load the schema first, like bin/rails db:schema:load." unless status.success?
          raise Hatchbox::Error, "Local database #{target} has no tables. Load the schema first, like bin/rails db:schema:load." if output.strip == "0"
        rescue Errno::ENOENT
          raise Hatchbox::Error, "psql is required and is not installed."
        end

        def truncate(target)
          output, status = Open3.capture2e("psql", "-X", "-q", "-v", "ON_ERROR_STOP=1", "-d", target, "-c", TRUNCATE_ALL)
          raise Hatchbox::Error, "Emptying #{target} failed:\n#{output.strip}" unless status.success?
        end

        def create(target)
          output, status = Open3.capture2e("createdb", target)
          return if status.success?

          raise Hatchbox::Error, "Local database #{target} already exists. Drop it first or pick another name." if output.include?("already exists")

          raise Hatchbox::Error, "createdb #{target} failed:\n#{output.strip}"
        rescue Errno::ENOENT
          raise Hatchbox::Error, "createdb is required and is not installed."
        end
      end
    end
  end
end
