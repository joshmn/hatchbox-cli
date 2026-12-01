# frozen_string_literal: true

module Hatchbox
  module Commands
    module Redis
      class Cli < Hatchbox::Command
        include Hatchbox::Commands::Redis::Tools

        describe "redis:cli",
          summary: "open a redis-cli session to the app's Redis",
          args: { database: "[DATABASE]" },
          ssh: :tunnel,
          flags: [DIRECT_FLAG],
          help: ["redis-cli's own arguments go after --."],
          examples: ["$ hatchbox redis:cli", "$ hatchbox redis:cli -- --scan --pattern 'session:*'"]

        def call
          with_redis_cli { |argv, env| Hatchbox.run(argv + passthru, env: env) }
        end
      end
    end
  end
end
