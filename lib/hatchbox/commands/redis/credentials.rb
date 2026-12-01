# frozen_string_literal: true

module Hatchbox
  module Commands
    module Redis
      class Credentials < Hatchbox::Command
        include Hatchbox::Commands::Redis::Tools

        describe "redis:credentials",
          summary: "show the connection URL for a Redis database",
          args: { database: "[DATABASE]" },
          aliases: ["redis:credentials:url"]

        def call
          print_url(redis)
        end
      end
    end
  end
end
