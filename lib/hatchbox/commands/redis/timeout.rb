# frozen_string_literal: true

module Hatchbox
  module Commands
    module Redis
      class Timeout < Hatchbox::Command
        include Hatchbox::Commands::Redis::Tools

        describe "redis:timeout",
          summary: "show or set how long Redis keeps idle connections open",
          args: { database: "[DATABASE]" },
          ssh: :tunnel,
          flags: [["-s", "--seconds SECONDS", "idle seconds before Redis drops a connection, or 0 to never drop it"], DIRECT_FLAG],
          help: ["With no --seconds it prints the current timeout. Clients that hold idle connections, like a connection pool, need to reconnect on their own once this is set."],
          examples: ["$ hatchbox redis:timeout", "$ hatchbox redis:timeout --seconds 60"]

        def call
          seconds = options[:seconds]
          raise Hatchbox::Error, "#{seconds} is not a number of seconds." if seconds && seconds !~ /\A[0-9]+\z/

          show_or_set(name: "timeout", value: seconds, verb: "Setting the idle timeout to #{seconds}s", shown: ->(current) { current.to_i.zero? ? "0, so idle connections stay open" : "#{current}s" })
        end
      end
    end
  end
end
