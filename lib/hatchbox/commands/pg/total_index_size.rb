# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      class TotalIndexSize < Hatchbox::Command
        include Hatchbox::Commands::Pg::Tools

        describe "pg:total-index-size",
          summary: "show the combined size of every index",
          args: { database: "[DATABASE]" },
          ssh: :tunnel

        def call
          query(<<~SQL)
            SELECT pg_size_pretty(coalesce(sum(pg_relation_size(c.oid)), 0)) AS size
            FROM pg_class c
            JOIN pg_namespace n ON n.oid = c.relnamespace
            WHERE n.nspname NOT IN ('pg_catalog', 'information_schema')
              AND n.nspname !~ '^pg_toast'
              AND c.relkind = 'i';
          SQL
        end
      end
    end
  end
end
