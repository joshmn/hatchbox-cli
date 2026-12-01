# frozen_string_literal: true

module Hatchbox
  module Commands
    module Redis
      class Slowlog < Hatchbox::Command
        include Hatchbox::Commands::Redis::Tools

        describe "redis:slowlog",
          summary: "show the slowest recent commands",
          args: { database: "[DATABASE]" },
          ssh: :tunnel,
          flags: [["-n", "--num NUM", "number of entries to show, 10 unless you say otherwise", Integer], DIRECT_FLAG, JSON_FLAG],
          help: ["Redis keeps commands slower than slowlog-log-slower-than, 10ms by default, and only the last slowlog-max-len of them, 128 by default."]

        def call
          entries = with_redis { |connection| guarded { connection.call("SLOWLOG", "GET", (options[:num] || 10).to_s) } }
          rows = Array(entries).map { |entry| row(entry) }
          return print_json(rows) if json?
          if rows.empty?
            puts("Nothing in the slow log on #{title_for(redis_record)}.")
            return 0
          end

          printer.table(rows: rows, columns: [
            ["ID", ->(row) { row["id"] }],
            ["When", ->(row) { formatter.ago(Time.at(row["at"])) }],
            ["Took", ->(row) { format("%.1fms", row["microseconds"] / 1000.0) }],
            ["Client", ->(row) { row["client"] }],
            ["Command", ->(row) { shorten(row["command"].join(" ")) }]
          ])
          0
        end

        private

        def row(entry)
          id, at, micros, command, client, name = entry
          { "id" => id, "at" => at.to_i, "microseconds" => micros.to_i, "command" => Array(command), "client" => client, "client_name" => name }
        end

        def shorten(text)
          text.length > 80 ? "#{text[0, 77]}..." : text
        end
      end
    end
  end
end
