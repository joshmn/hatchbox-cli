# frozen_string_literal: true

module Hatchbox
  module Commands
    module Redis
      class Info < Hatchbox::Command
        include Hatchbox::Commands::Redis::Tools

        describe "redis:info",
          summary: "show the app's Redis databases",
          args: { database: "[DATABASE]" },
          aliases: ["redis"],
          help: ["hatchbox redis:stats asks Redis itself for memory, clients and hit rate."]

        def call
          pool = args[:database].nil? ? app.databases.select { |record| record["engine"] == "redis" } : [redis]
          return puts("No Redis database is attached to #{label}.") if pool.empty?

          pool.each_with_index do |record, index|
            puts if index.positive?
            show(record)
          end
          0
        end

        private

        def show(record)
          cluster = database_cluster(record["database_cluster_id"])
          ui.header(title_for(record))
          printer.styled_hash([
            ["Database", record["name"]],
            ["Cluster", cluster["name"]],
            ["Version", cluster["version"]],
            ["Managed", flag(cluster: cluster, key: "managed", on: "yes", off: "no")],
            ["Region", cluster["region"]],
            ["Status", flag(cluster: cluster, key: "active", on: "Available", off: "Provisioning")]
          ])
        end

        def flag(cluster:, key:, on:, off:)
          return nil unless cluster.key?(key)

          cluster[key] ? on : off
        end
      end
    end
  end
end
