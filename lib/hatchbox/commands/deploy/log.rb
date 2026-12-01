# frozen_string_literal: true

module Hatchbox
  module Commands
    class Deploy
      class Log < Hatchbox::Command
        describe "deploy:log",
          summary: "view the output of the latest deploy",
          flags: [["-t", "--tail", "keep streaming until the deploy finishes, if it's still running"]],
          help: ["hatchbox releases:output reads the output of older deploys."],
          examples: [
            "$ hatchbox deploy",
            "Deploying main to fpd... queued, release 4212",
            "$ hatchbox deploy:log --tail",
            "-----> Starting deployment",
            "...",
            "Verifying deploy... done"
          ]

        def call
          log = operation.fetch(resolve_log(nil, kind: Hatchbox::Activity::DEPLOY))
          return follow_deploy(log["id"]) if options[:tail] && running?(log)

          print_deploy_log(log)
        end
      end
    end
  end
end
