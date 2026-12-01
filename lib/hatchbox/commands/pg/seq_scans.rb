# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      class SeqScans < Hatchbox::Command
        include Hatchbox::Commands::Pg::Tools

        describe "pg:seq-scans",
          summary: "show how many sequential scans each table has had",
          args: { database: "[DATABASE]" },
          ssh: :tunnel

        def call
          query(<<~SQL)
            SELECT schemaname AS schema, relname AS name, seq_scan AS count
            FROM pg_stat_user_tables
            ORDER BY seq_scan DESC;
          SQL
        end
      end
    end
  end
end
