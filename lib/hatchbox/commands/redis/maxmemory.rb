# frozen_string_literal: true

module Hatchbox
  module Commands
    module Redis
      class Maxmemory < Hatchbox::Command
        include Hatchbox::Commands::Redis::Tools

        POLICIES = ["noeviction", "allkeys-lru", "allkeys-lfu", "allkeys-random", "volatile-lru", "volatile-lfu", "volatile-random", "volatile-ttl"].freeze

        describe "redis:maxmemory",
          summary: "show or set what Redis evicts when it runs out of memory",
          args: { database: "[DATABASE]" },
          ssh: :tunnel,
          flags: [
            ["-p", "--policy POLICY", "eviction policy: #{POLICIES.join(", ")}"],
            [nil, "--size SIZE", "memory limit, like 512mb or 2gb, or 0 for none"],
            DIRECT_FLAG
          ],
          help: [
            "With neither flag it prints the current policy and limit. A policy only kicks",
            "in once there's a limit, and Redis has none by default."
          ],
          examples: ["$ hatchbox redis:maxmemory", "$ hatchbox redis:maxmemory --policy allkeys-lru --size 512mb"]

        def call
          policy = options[:policy]
          size = options[:size]
          raise Hatchbox::Error, "#{policy} is not an eviction policy Redis takes: #{POLICIES.join(", ")}." if policy && !POLICIES.include?(policy)
          raise Hatchbox::Error, "#{size} is not a size. Use bytes or a unit, like 512mb or 2gb." if size && size !~ /\A[0-9]+(b|k|kb|m|mb|g|gb)?\z/i
          return show if policy.nil? && size.nil?

          with_redis do |connection|
            changes = { "maxmemory" => size&.downcase, "maxmemory-policy" => policy }.compact
            unsaved = ui.action("Setting #{changes.map { |name, value| "#{name} to #{value}" }.join(" and ")} on #{title_for(redis_record)}") do
              changes.map { |name, value| config_set(connection, name: name, value: value) }.compact.first
            end
            ui.warning("Redis took it, but couldn't save it to its config file, so it goes back on the next restart.\n#{unsaved}") if unsaved
          end
          0
        end

        private

        def show
          with_redis do |connection|
            limit = config_get(connection, "maxmemory").to_i
            printer.styled_hash([["Policy", config_get(connection, "maxmemory-policy")], ["Limit", limit.zero? ? "none" : human(limit)]])
          end
          0
        end

        def human(bytes)
          units = ["b", "kb", "mb", "gb", "tb"]
          value = bytes.to_f
          unit = units.shift
          while value >= 1024 && units.any?
            value /= 1024
            unit = units.shift
          end
          value == value.floor ? "#{value.to_i}#{unit}" : format("%.1f%s", value, unit)
        end
      end
    end
  end
end
