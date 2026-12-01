# frozen_string_literal: true

module Hatchbox
  module Commands
    module Redis
      class Kill < Hatchbox::Command
        include Hatchbox::Commands::Redis::Tools

        describe "redis:kill",
          summary: "close a connection to Redis",
          args: { client: "CLIENT_ID", database: "[DATABASE]" },
          ssh: :tunnel,
          flags: [DIRECT_FLAG]

        def call
          id = args[:client]
          raise Hatchbox::Error, "#{id} is not a client ID. hatchbox redis:clients lists them." unless id =~ /\A[0-9]+\z/

          with_redis do |connection|
            ui.action("Closing connection #{id} on #{title_for(redis_record)}") do
              killed = guarded { connection.call("CLIENT", "KILL", "ID", id) }
              raise Hatchbox::Error, "No connection #{id} on #{title_for(redis_record)}. hatchbox redis:clients lists them." if killed.to_i.zero?
            end
          end
          0
        end
      end
    end
  end
end
