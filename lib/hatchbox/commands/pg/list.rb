# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      class List < Hatchbox::Command
        include Hatchbox::Commands::DatabaseListing

        ENGINE = "postgresql"

        describe "pg:list",
          summary: "list the PostgreSQL databases on every cluster, or on one",
          args: { cluster: "[CLUSTER]" },
          app: false,
          flags: [["-t", "--team TEAM", "only the clusters on this account, by name or id"], [nil, "--backups", "include each database's backup schedule"], JSON_FLAG],
          help: ["CLUSTER is a database cluster's name or id. --json leaves out each database's password and connection URI; hatchbox pg:credentials:url prints those.", "--backups makes one more request per database, so it's slower on big clusters."],
          examples: ["$ hatchbox pg:list", "$ hatchbox pg:list 11420 --json", "$ hatchbox pg:list --backups"]

        def call
          groups = cluster_groups
          raise Hatchbox::Error, "No PostgreSQL cluster called #{args[:cluster]}." if groups.empty? && args[:cluster]
          load_backups(groups) if backups?
          return print_json(groups.map { |group| group_json(group) }) if json?
          return puts("You have no PostgreSQL clusters.") if groups.empty?

          groups.each_with_index do |group, index|
            puts if index.positive?
            show(group)
          end
          0
        end

        private

        def backups?
          options.key?(:backups)
        end

        def load_backups(groups)
          records = groups.reject { |group| group[:cluster]["managed"] }.flat_map { |group| group[:databases] }
          @backups = Hatchbox.parallel(records.to_h { |record| [record["id"].to_s, -> { backup_configuration(record) }] })
        end

        def backup_line(group:, record:)
          return "handled by your provider" if group[:cluster]["managed"]

          Hatchbox::BackupSchedule.line(@backups[record["id"].to_s])
        end

        def show(group)
          cluster = group[:cluster]
          ui.header("#{cluster["name"]} (#{group[:account]["name"]})")
          printer.styled_hash([["Cluster ID", cluster["id"]], ["PG Version", cluster["version"]], ["Managed", cluster["managed"] ? "yes" : "no"], ["Region", cluster["region"]]])
          return puts("No databases on this cluster.") if group[:databases].empty?

          puts
          columns = [
            ["Database", ->(record) { record["name"] }],
            ["ID", ->(record) { record["id"] }],
            ["Attached To", ->(record) { attachments(record).join(", ") }]
          ]
          columns << ["Backups", ->(record) { backup_line(group: group, record: record) }] if backups?
          printer.table(rows: group[:databases], columns: columns)
        end

        def database_json(group:, record:)
          row = without_secrets(record)
          return row unless backups?

          row.merge("backup_configuration" => group[:cluster]["managed"] ? nil : @backups[record["id"].to_s])
        end
      end
    end
  end
end
