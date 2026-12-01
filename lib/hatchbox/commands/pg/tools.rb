# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      module Tools
        include Hatchbox::Commands::DatabaseConnection

        private

        def postgres(wanted)
          attached(wanted, engines: ["postgresql"])
        end

        def pg_environment(database:, dangerous:)
          env = { "PGPASSWORD" => database.password, "PGSSLMODE" => database.sslmode }
          return env if dangerous

          extra = [ENV["PGOPTIONS"], "-c default_transaction_read_only=on"].reject { |part| Hatchbox.blank?(part) }
          env.merge("PGOPTIONS" => extra.join(" "))
        end

        def query(sql)
          run_sql(record: postgres(args[:database]), sql: sql)
        end

        def statements(order:)
          shown = options[:truncate] ? "CASE WHEN length(query) <= 40 THEN query ELSE substr(query, 0, 39) || '...' END" : "query"
          query(<<~SQL)
            SELECT
              interval '1 millisecond' * total_exec_time AS total_exec_time,
              to_char((total_exec_time / sum(total_exec_time) OVER ()) * 100, 'FM90D0') || '%' AS prop_exec_time,
              to_char(calls, 'FM999G999G999G990') AS ncalls,
              #{shown} AS query
            FROM pg_stat_statements
            WHERE userid = (SELECT usesysid FROM pg_user WHERE usename = current_user LIMIT 1)
            ORDER BY #{order} DESC
            LIMIT #{(options[:num] || 10).to_i};
          SQL
        end

        def run_sql(record:, sql:)
          with_connection(record) do |database, host, port|
            argv = ["psql", "-X", "-h", host, "-p", port, "-U", database.user, "-d", database.name, "-c", sql]
            Hatchbox.run(argv, env: pg_environment(database: database, dangerous: false))
          end
        end
      end
    end
  end
end
