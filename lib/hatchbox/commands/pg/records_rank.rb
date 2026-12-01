# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      class RecordsRank < Hatchbox::Command
        include Hatchbox::Commands::Pg::Tools

        describe "pg:records-rank",
          summary: "show the estimated number of rows in each table, largest first",
          args: { database: "[DATABASE]" },
          ssh: :tunnel,
          help: ["The counts are PostgreSQL's estimates, so they lag until autovacuum or ANALYZE catches up."]

        def call
          query(<<~SQL)
            SELECT schemaname AS schema, relname AS name, n_live_tup AS estimated_count
            FROM pg_stat_user_tables
            ORDER BY n_live_tup DESC;
          SQL
        end
      end
    end
  end
end
