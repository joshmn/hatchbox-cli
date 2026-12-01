# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      class Outliers < Hatchbox::Command
        include Hatchbox::Commands::Pg::Tools

        describe "pg:outliers",
          summary: "show the queries with the longest total execution time",
          args: { database: "[DATABASE]" },
          ssh: :tunnel,
          flags: [["-n", "--num NUM", "number of queries to show, 10 unless you say otherwise", Integer], ["-t", "--truncate", "cut queries off at 40 characters"]],
          help: ["Needs the pg_stat_statements extension and PostgreSQL 13 or later."]

        def call
          statements(order: "total_exec_time")
        end
      end
    end
  end
end
