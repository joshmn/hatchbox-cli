# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      class LongRunningQueries < Hatchbox::Command
        include Hatchbox::Commands::Pg::Tools

        describe "pg:long-running-queries",
          summary: "show queries that have been running for more than five minutes",
          args: { database: "[DATABASE]" },
          ssh: :tunnel,
          help: ["hatchbox pg:kill PID cancels one."]

        def call
          query(<<~SQL)
            SELECT
              pid,
              now() - query_start AS duration,
              query
            FROM pg_stat_activity
            WHERE query <> ''
              AND query <> '<insufficient privilege>'
              AND state <> 'idle'
              AND pid <> pg_backend_pid()
              AND datname = current_database()
              AND now() - query_start > interval '5 minutes'
            ORDER BY now() - query_start DESC;
          SQL
        end
      end
    end
  end
end
