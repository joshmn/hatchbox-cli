# frozen_string_literal: true

module Hatchbox
  module Commands
    module Redis
      class Clients < Hatchbox::Command
        include Hatchbox::Commands::Redis::Tools

        describe "redis:clients",
          summary: "list the connections open to Redis",
          args: { database: "[DATABASE]" },
          ssh: :tunnel,
          flags: [DIRECT_FLAG, JSON_FLAG],
          help: ["Leaves out this command's own connection. hatchbox redis:kill closes one by its ID."]

        def call
          rows = with_redis do |connection|
            own = connection.call("CLIENT", "ID").to_s
            parse(guarded { connection.call("CLIENT", "LIST") }).reject { |row| row["id"] == own }
          end
          return print_json(rows) if json?
          if rows.empty?
            puts("Nothing else is connected to #{title_for(redis_record)}.")
            return 0
          end

          printer.table(rows: rows, columns: [
            ["ID", ->(row) { row["id"] }],
            ["Address", ->(row) { row["addr"] }],
            ["Name", ->(row) { row["name"] }],
            ["DB", ->(row) { row["db"] }],
            ["Age", ->(row) { "#{row["age"]}s" }],
            ["Idle", ->(row) { "#{row["idle"]}s" }],
            ["Last Command", ->(row) { row["cmd"] }]
          ])
          0
        end

        private

        def parse(text)
          text.to_s.each_line.map { |line| line.split(" ").to_h { |pair| pair.split("=", 2) } }
        end
      end
    end
  end
end
