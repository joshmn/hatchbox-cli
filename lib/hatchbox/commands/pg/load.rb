# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      class Load < Hatchbox::Command
        include Hatchbox::Commands::Pg::Restoring

        describe "pg:load",
          summary: "restore a dump file into a new local database",
          args: { file: "FILE", target: "TARGET" },
          app: false,
          flags: [
            ["-j", "--jobs N", "tables to restore at once, default #{Hatchbox::Commands::Pg::Restoring::JOBS}"],
            [nil, "--exclude-table-data TABLES", "tables to restore without their data, separated by semicolons"],
            [nil, "--data-only", "copy rows into an existing local database that already has the schema"]
          ],
          help: [
            "FILE is a pg_dump archive in custom, directory or tar format, like the one",
            "hatchbox pg:backups:download brings down. TARGET is a local database name or URL,",
            "which must not exist yet; it is created with createdb. Tar archives restore one",
            "table at a time, since pg_restore can't read them in parallel.",
            "",
            "It restores the same way hatchbox pg:pull does: schema first, leaving out column",
            "options the local server doesn't know, then data, then indexes and constraints.",
            "--data-only works the same way too.",
            "",
            "TABLES take pg_dump patterns, like public.ahoy_*."
          ],
          examples: [
            "$ hatchbox pg:load mightdrop.dump might_drop_development",
            "$ hatchbox pg:load mightdrop.dump might_drop_development --exclude-table-data 'ahoy_*'"
          ]

        def call
          archive = args[:file]
          archive_format(archive)
          target = args[:target]
          jobs = job_count
          prepare_target(target)
          restore_archive(target: target, archive: archive, jobs: jobs, skip_data: tables(options[:exclude_table_data]))
        end
      end
    end
  end
end
