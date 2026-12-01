# frozen_string_literal: true

module Hatchbox
  module Commands
    class Deploy < Hatchbox::Command
      describe "deploy",
        summary: "deploy the app's branch, or one commit",
        flags: [
          [nil, "--sha SHA", "deploy this commit instead of the tip of the branch"],
          ["-t", "--tail", "stream the build and wait for the deploy to finish"]
        ],
        help: [
          "Returns once Hatchbox has queued the deploy. Pass --tail to stream the build,",
          "or read it later with hatchbox deploy:log."
        ],
        examples: [
          "$ hatchbox deploy",
          "Deploying main to fpd... queued, release 4212",
          "",
          "$ hatchbox deploy --tail",
          "Deploying main to fpd... queued, release 4213",
          "-----> Starting deployment",
          "...",
          "Verifying deploy... done"
        ]

      def call
        sha = options[:sha]
        ref = Hatchbox.blank?(sha) ? app.details["branch"] : sha[0, 7]
        log_id = nil
        ui.action("Deploying #{ref} to #{label}") do |step|
          log_id = (client.post("/apps/#{app_id}/deploy", body: Hatchbox.blank?(sha) ? nil : { "sha" => sha }).json || {})["id"]
          raise Hatchbox::Error, "Hatchbox accepted the deploy but returned no log id." if Hatchbox.blank?(log_id)

          step.status = "queued, release #{log_id}"
        end
        return follow_deploy(log_id) if options[:tail]

        ui.note("Follow it with hatchbox deploy:log --tail")
        0
      end
    end
  end
end
