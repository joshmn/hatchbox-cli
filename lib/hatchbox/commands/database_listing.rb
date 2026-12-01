# frozen_string_literal: true

module Hatchbox
  module Commands
    module DatabaseListing
      include Hatchbox::Commands::DatabaseLookup

      SECRETS = ["password", "private_connection_uri"].freeze

      private

      def catalog
        session.catalog
      end

      def accounts
        Hatchbox.blank?(options[:team]) ? catalog.usable_accounts : [catalog.find_account(options[:team])]
      end

      def clusters
        found = Hatchbox.parallel(accounts.to_h { |account| [account["id"].to_s, -> { catalog.database_clusters_for(account) }] })
        rows = accounts.flat_map do |account|
          found[account["id"].to_s].select { |cluster| cluster["engine"] == self.class::ENGINE }.map { |cluster| { account: account, cluster: cluster } }
        end
        return rows if args[:cluster].nil?

        wanted = args[:cluster].to_s
        rows.select { |row| row[:cluster]["id"].to_s == wanted || row[:cluster]["name"].to_s.casecmp?(wanted) }
      end

      def cluster_groups
        rows = clusters
        found = Hatchbox.parallel(rows.to_h { |row| [row[:cluster]["id"].to_s, -> { databases_for(row[:cluster]) }] })
        rows.map { |row| row.merge(databases: found[row[:cluster]["id"].to_s]) }
      end

      def databases_for(cluster)
        client.get("/database_clusters/#{cluster["id"]}/databases").json || []
      end

      def app_names
        @app_names ||= catalog.entries.to_h { |row| [row[:id], row[:name]] }
      end

      def attachments(record)
        Array(record["app_attachments"]).map { |row| "#{app_names[row["app_id"].to_s] || "app #{row["app_id"]}"} as #{row["env_var"]}" }
      end

      def without_secrets(record)
        record.reject { |key, _value| SECRETS.include?(key) }
      end

      def group_json(group)
        group[:cluster].merge(
          "account" => group[:account]["name"],
          "account_id" => group[:account]["id"],
          "databases" => group[:databases].map { |record| database_json(group: group, record: record) }
        )
      end

      def database_json(group:, record:)
        without_secrets(record)
      end
    end
  end
end
