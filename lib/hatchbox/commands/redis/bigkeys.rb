# frozen_string_literal: true

module Hatchbox
  module Commands
    module Redis
      class Bigkeys < Hatchbox::Command
        include Hatchbox::Commands::Redis::Tools

        describe "redis:bigkeys",
          summary: "find the biggest key of each type",
          args: { database: "[DATABASE]" },
          ssh: :tunnel,
          flags: [["-m", "--memory", "rank by memory used instead of length"], DIRECT_FLAG],
          help: [
            "Runs redis-cli --bigkeys, or --memkeys with --memory, which SCANs every key. It's",
            "safe on a live server but takes a while on a big one. Needs redis-cli installed."
          ]

        def call
          with_redis_cli { |argv, env| Hatchbox.run(argv + [options[:memory] ? "--memkeys" : "--bigkeys"], env: env) }
        end
      end
    end
  end
end
