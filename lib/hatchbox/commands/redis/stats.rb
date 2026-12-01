# frozen_string_literal: true

module Hatchbox
  module Commands
    module Redis
      class Stats < Hatchbox::Command
        include Hatchbox::Commands::Redis::Tools

        describe "redis:stats",
          summary: "show memory, clients, hit rate and keys, straight from Redis",
          args: { database: "[DATABASE]" },
          ssh: :tunnel,
          flags: [DIRECT_FLAG, JSON_FLAG],
          help: ["Reads INFO, so counters like hit rate and evictions go back to the last restart or hatchbox redis:stats-reset. --json prints all of INFO."]

        def call
          info = with_redis { |connection| server_info(connection) }
          return print_json(info) if json?

          ui.header(title_for(redis_record))
          printer.styled_hash(summary(info))
          0
        end

        private

        def summary(info)
          [
            ["Version", info["redis_version"]],
            ["Role", info["role"]],
            ["Uptime", uptime(info["uptime_in_seconds"])],
            ["Memory", memory(info)],
            ["Peak Memory", info["used_memory_peak_human"]],
            ["Fragmentation", info["mem_fragmentation_ratio"]],
            ["Eviction Policy", info["maxmemory_policy"]],
            ["Evicted Keys", info["evicted_keys"]],
            ["Clients", clients(info)],
            ["Ops/sec", info["instantaneous_ops_per_sec"]],
            ["Hit Rate", hit_rate(info)],
            ["Persistence", persistence(info)],
            ["Replicas", info["connected_slaves"].to_i.positive? ? info["connected_slaves"] : nil],
            ["Keyspace", keyspace(info)]
          ]
        end

        def memory(info)
          limit = info["maxmemory"].to_i.zero? ? "no limit" : "#{info["maxmemory_human"]} limit"
          "#{info["used_memory_human"]} used, #{limit}"
        end

        def clients(info)
          blocked = info["blocked_clients"].to_i
          blocked.positive? ? "#{info["connected_clients"]} connected, #{blocked} blocked" : "#{info["connected_clients"]} connected"
        end

        def hit_rate(info)
          hits = info["keyspace_hits"].to_i
          total = hits + info["keyspace_misses"].to_i
          return "no reads yet" if total.zero?

          format("%.1f%% (%d hits, %d misses)", hits * 100.0 / total, hits, total - hits)
        end

        def persistence(info)
          modes = []
          modes << "RDB, last saved #{formatter.ago(Time.at(info["rdb_last_save_time"].to_i))}" if info["rdb_last_save_time"].to_i.positive?
          modes << "AOF" if info["aof_enabled"] == "1"
          modes.empty? ? nil : modes.join(", ")
        end

        def keyspace(info)
          rows = info.select { |key, _value| key =~ /\Adb[0-9]+\z/ }
          return "empty" if rows.empty?

          rows.map do |key, value|
            fields = value.split(",").to_h { |pair| pair.split("=", 2) }
            "#{key}: #{fields["keys"]} keys, #{fields["expires"]} with a TTL"
          end
        end

        def uptime(seconds)
          return nil if seconds.nil?

          total = seconds.to_i
          days, rest = total.divmod(86_400)
          hours, rest = rest.divmod(3600)
          minutes = rest / 60
          return "#{days}d #{hours}h" if days.positive?
          return "#{hours}h #{minutes}m" if hours.positive?

          "#{minutes}m"
        end
      end
    end
  end
end
