# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      class IndexUsage < Hatchbox::Command
        include Hatchbox::Commands::Pg::Tools

        describe "pg:index-usage",
          summary: "show how often each table is read through an index instead of a sequential scan",
          args: { database: "[DATABASE]" },
          ssh: :tunnel

        def call
          query(<<~SQL)
            SELECT
              schemaname AS schema,
              relname AS name,
              CASE
                WHEN coalesce(idx_scan, 0) = 0 THEN 'Insufficient data'
                ELSE (100 * idx_scan / (seq_scan + idx_scan))::text
              END AS percent_of_times_index_used,
              n_live_tup AS rows_in_table
            FROM pg_stat_user_tables
            ORDER BY n_live_tup DESC;
          SQL
        end
      end
    end
  end
end
