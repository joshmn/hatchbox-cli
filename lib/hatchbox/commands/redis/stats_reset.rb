# frozen_string_literal: true

module Hatchbox
  module Commands
    module Redis
      class StatsReset < Hatchbox::Command
        include Hatchbox::Commands::Redis::Tools

        describe "redis:stats-reset",
          summary: "reset the counters hatchbox redis:stats reports",
          args: { database: "[DATABASE]" },
          ssh: :tunnel,
          flags: [DIRECT_FLAG, CONFIRM_APP_FLAG],
          help: ["Runs CONFIG RESETSTAT, which zeroes hits, misses, evictions, command stats and the like. Keys stay put."]

        def call
          record = redis_record
          confirm(expected: app.name, lines: ["This command will reset every stat on #{record["name"]}, which can't be undone."])
          with_redis do |connection|
            ui.action("Resetting stats on #{title_for(record)}") { guarded { connection.call("CONFIG", "RESETSTAT") } }
          end
          0
        end
      end
    end
  end
end
