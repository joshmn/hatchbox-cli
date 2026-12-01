# frozen_string_literal: true

module Hatchbox
  module Commands
    module Redis
      class List < Hatchbox::Command
        include Hatchbox::Commands::DatabaseListing

        ENGINE = "redis"

        describe "redis:list",
          summary: "list the Redis databases on every cluster, or on one",
          args: { cluster: "[CLUSTER]" },
          app: false,
          flags: [["-t", "--team TEAM", "only the clusters on this account, by name or id"], JSON_FLAG],
          help: ["CLUSTER is a database cluster's name or id. --json leaves out each database's password and connection URI; hatchbox redis:credentials prints those."],
          examples: ["$ hatchbox redis:list", "$ hatchbox redis:list cache --json"]

        def call
          groups = cluster_groups
          raise Hatchbox::Error, "No Redis cluster called #{args[:cluster]}." if groups.empty? && args[:cluster]
          return print_json(groups.map { |group| group_json(group) }) if json?
          return puts("You have no Redis clusters.") if groups.empty?

          groups.each_with_index do |group, index|
            puts if index.positive?
            show(group)
          end
          0
        end

        private

        def show(group)
          cluster = group[:cluster]
          ui.header("#{cluster["name"]} (#{group[:account]["name"]})")
          printer.styled_hash([["Cluster ID", cluster["id"]], ["Version", cluster["version"]], ["Managed", cluster["managed"] ? "yes" : "no"], ["Region", cluster["region"]]])
          return puts("No databases on this cluster.") if group[:databases].empty?

          puts
          printer.table(rows: group[:databases], columns: [
            ["Database", ->(record) { record["name"] }],
            ["ID", ->(record) { record["id"] }],
            ["Attached To", ->(record) { attachments(record).join(", ") }]
          ])
        end
      end
    end
  end
end
