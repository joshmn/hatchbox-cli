# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      class TableIndexesSize < Hatchbox::Command
        include Hatchbox::Commands::Pg::Tools

        describe "pg:table-indexes-size",
          summary: "show the total size of each table's indexes, largest first",
          args: { database: "[DATABASE]" },
          ssh: :tunnel

        def call
          query(<<~SQL)
            SELECT n.nspname AS schema, c.relname AS table, pg_size_pretty(pg_indexes_size(c.oid)) AS index_size
            FROM pg_class c
            JOIN pg_namespace n ON n.oid = c.relnamespace
            WHERE n.nspname NOT IN ('pg_catalog', 'information_schema')
              AND n.nspname !~ '^pg_toast'
              AND c.relkind IN ('r', 'm')
            ORDER BY pg_indexes_size(c.oid) DESC;
          SQL
        end
      end
    end
  end
end
