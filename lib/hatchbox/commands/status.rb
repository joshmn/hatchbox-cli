# frozen_string_literal: true

module Hatchbox
  module Commands
    class Status < Hatchbox::Command
      describe "status",
        summary: "show the latest deploy",
        flags: [["-l", "--long", "include the deploy's output from each server"], JSON_FLAG],
        help: ["--json leaves the output out too, unless you also pass --long."]

      def call
        log = operation.fetch(resolve_log(nil, kind: Hatchbox::Activity::DEPLOY))
        return print_json(options[:long] ? log : without_output(log)) if json?

        ui.header("#{label} deploy #{log["id"]}")
        Hatchbox::ReleaseSummary.show(log)
        return failed?(log) ? 1 : 0 unless options[:long]

        puts
        print_deploy_log(log)
      end

      private

      def without_output(log)
        trimmed = log.except("body")
        trimmed["child_logs"] = log["child_logs"].map { |child| child.except("body") } if log["child_logs"].is_a?(Array)
        trimmed
      end
    end
  end
end
