# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      class UnusedIndexes < Hatchbox::Command
        include Hatchbox::Commands::Pg::Tools

        describe "pg:unused-indexes",
          summary: "show indexes that are rarely used, biggest waste first",
          args: { database: "[DATABASE]" },
          ssh: :tunnel,
          help: [
            "Lists non-unique indexes with fewer than 50 scans on tables bigger than five pages.",
            "Scans count from the last stats reset and only on this server, so check replicas",
            "and give a new database time before dropping anything."
          ]

        def call
          query(<<~SQL)
            SELECT
              ui.schemaname || '.' || ui.relname AS table,
              ui.indexrelname AS index,
              pg_size_pretty(pg_relation_size(i.indexrelid)) AS index_size,
              ui.idx_scan AS index_scans
            FROM pg_stat_user_indexes ui
            JOIN pg_index i ON ui.indexrelid = i.indexrelid
            WHERE NOT i.indisunique
              AND ui.idx_scan < 50
              AND pg_relation_size(ui.relid) > 5 * current_setting('block_size')::bigint
            ORDER BY
              pg_relation_size(i.indexrelid) / nullif(ui.idx_scan, 0) DESC NULLS FIRST,
              pg_relation_size(i.indexrelid) DESC;
          SQL
        end
      end
    end
  end
end
