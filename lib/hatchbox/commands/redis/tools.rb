# frozen_string_literal: true

module Hatchbox
  module Commands
    module Redis
      module Tools
        include Hatchbox::Commands::DatabaseConnection

        DIRECT_FLAG = [nil, "--direct", "connect straight to the Redis host instead of through an SSH tunnel"].freeze

        private

        def redis(wanted = args[:database])
          attached(wanted, engines: ["redis"])
        end

        def redis_record
          @redis_record ||= redis
        end

        def with_redis(record = redis_record)
          with_connection(record, role: "redis") do |database, host, port|
            connection = Hatchbox::RedisClient.new(database: database, host: host, port: port).open
            begin
              yield(connection)
            rescue IOError, SystemCallError => e
              raise Hatchbox::Error, "Lost the connection to Redis: #{e.message}"
            ensure
              connection.close
            end
          end
        end

        def with_redis_cli(record = redis_record)
          with_connection(record, role: "redis") do |database, host, port|
            argv = ["redis-cli", "-h", host, "-p", port]
            argv.concat(["--tls", "--sni", database.host]) if database.scheme == "rediss"
            argv.concat(["-n", database.name]) if database.name =~ /\A[0-9]+\z/
            argv.concat(["--user", database.user]) unless Hatchbox.blank?(database.user)
            env = Hatchbox.blank?(database.password) ? {} : { "REDISCLI_AUTH" => database.password }
            yield(argv, env)
          end
        end

        def server_info(connection, section = nil)
          text = section ? connection.call("INFO", section) : connection.call("INFO")
          text.to_s.each_line.with_object({}) do |line, found|
            key, value = line.strip.split(":", 2)
            found[key] = value unless value.nil? || key.start_with?("#")
          end
        end

        def config_get(connection, name)
          reply = guarded { connection.call("CONFIG", "GET", name) }
          Array(reply).each_slice(2).to_h.fetch(name, nil)
        end

        def config_set(connection, name:, value:)
          guarded { connection.call("CONFIG", "SET", name, value) }
          connection.call("CONFIG", "REWRITE")
          nil
        rescue Hatchbox::RedisClient::ReplyError => e
          e.message
        end

        def guarded
          yield
        rescue Hatchbox::RedisClient::ReplyError => e
          raise Hatchbox::Error, config_refused(e) if e.message =~ /unknown command|NOPERM|no permissions/i

          raise Hatchbox::Error, e.message
        end

        def config_refused(error)
          "#{redis_record["name"]} won't run CONFIG, which managed providers usually turn off. Change it in the provider's dashboard instead.\n#{error.message}"
        end

        def show_or_set(name:, value:, verb:, shown: ->(current) { current })
          with_redis do |connection|
            next puts("#{title_for(redis_record)} #{name} is #{shown.call(config_get(connection, name))}.") if value.nil?

            unsaved = ui.action("#{verb} on #{title_for(redis_record)}") { config_set(connection, name: name, value: value) }
            ui.warning("Redis took it, but couldn't save it to its config file, so it goes back on the next restart.\n#{unsaved}") if unsaved
          end
          0
        end
      end
    end
  end
end
