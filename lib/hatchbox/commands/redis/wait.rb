# frozen_string_literal: true

module Hatchbox
  module Commands
    module Redis
      class Wait < Hatchbox::Command
        include Hatchbox::Commands::Redis::Tools

        POLL_SECONDS = 5
        MAX_WAIT_SECONDS = 1800

        describe "redis:wait",
          summary: "wait for a Redis database to finish provisioning",
          args: { database: "[DATABASE]" }

        def call
          record = redis_record
          waited = 0
          ui.action("Waiting for #{title_for(record)}") do |step|
            until ready?(record)
              raise Hatchbox::Error, "Gave up after #{MAX_WAIT_SECONDS / 60} minutes. hatchbox redis:info shows where it's at." if waited >= MAX_WAIT_SECONDS

              (POLL_SECONDS * 2).times do
                step.waiting
                sleep(0.5)
              end
              waited += POLL_SECONDS
            end
            step.status = "available"
          end
          0
        end

        private

        def ready?(record)
          cluster = (client.get("/accounts/#{account["id"]}/database_clusters").json || []).find { |row| row["id"].to_s == record["database_cluster_id"].to_s }
          raise Hatchbox::Error, "#{record["name"]}'s cluster is gone." unless cluster
          raise Hatchbox::Error, "Hatchbox doesn't say whether #{cluster["name"]} is ready." unless cluster.key?("active")

          cluster["active"]
        end
      end
    end
  end
end
