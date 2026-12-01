# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      class CacheHit < Hatchbox::Command
        include Hatchbox::Commands::Pg::Tools

        describe "pg:cache-hit",
          summary: "show how often index and table reads come from the buffer cache",
          args: { database: "[DATABASE]" },
          ssh: :tunnel,
          help: ["Both should sit above 0.99 on a healthy database. Lower than that usually means it needs more memory."]

        def call
          query(<<~SQL)
            SELECT
              'index hit rate' AS name,
              round(sum(idx_blks_hit) / nullif(sum(idx_blks_hit + idx_blks_read), 0), 4) AS ratio
            FROM pg_statio_user_indexes
            UNION ALL
            SELECT
              'table hit rate' AS name,
              round(sum(heap_blks_hit) / nullif(sum(heap_blks_hit) + sum(heap_blks_read), 0), 4) AS ratio
            FROM pg_statio_user_tables;
          SQL
        end
      end
    end
  end
end
