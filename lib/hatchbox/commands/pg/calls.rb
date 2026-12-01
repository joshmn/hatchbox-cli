# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      class Calls < Hatchbox::Command
        include Hatchbox::Commands::Pg::Tools

        describe "pg:calls",
          summary: "show the queries that have been called the most",
          args: { database: "[DATABASE]" },
          ssh: :tunnel,
          flags: [["-n", "--num NUM", "number of queries to show, 10 unless you say otherwise", Integer], ["-t", "--truncate", "cut queries off at 40 characters"]],
          help: ["Needs the pg_stat_statements extension and PostgreSQL 13 or later."]

        def call
          statements(order: "calls")
        end
      end
    end
  end
end
