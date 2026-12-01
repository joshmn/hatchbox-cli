# frozen_string_literal: true

module Hatchbox
  module Commands
    module Ps
      class Copy < Hatchbox::Command
        describe "ps:copy",
          summary: "copy a file off one of the app's servers",
          args: { file: "FILE" },
          ssh: :shell,
          flags: [["-o", "--output FILE", "where to write it, the file's own name unless you say otherwise"], SERVER_FLAG],
          help: ["A relative FILE is read from the app's current release."],
          examples: ["$ hatchbox ps:copy log/production.log", "Copying log/production.log to production.log... done"]

        def call
          file = args[:file]
          output = options[:output] || File.basename(file)
          raise Hatchbox::Error, "#{output} already exists. Pick another name with --output." if File.exist?(output) && options[:output].nil?

          target = ssh_target(server: options[:server])
          remote = file.start_with?("/") || target.app_dir.nil? ? file : File.join(target.app_dir, file)
          argv = ["scp", "-q", "-P", target.port.to_s] + Hatchbox.ssh_options + ["#{target.address}:#{Shellwords.escape(remote)}", output]
          code = nil
          ui.action("Copying #{file} to #{output}") do |step|
            code = Hatchbox::Transfer.follow(pid: Process.spawn(*argv), path: output, total: remote_size(target: target, remote: remote), step: step)
            step.status = code.zero? ? "done" : color.red("failed", io: $stderr)
          end
          code
        rescue Errno::ENOENT
          raise Hatchbox::Error, "scp is required and is not installed."
        end

        private

        def remote_size(target:, remote:)
          output, status = Open3.capture2(*target.ssh(command: "wc -c < #{Shellwords.escape(remote)}"), err: File::NULL)
          status.success? ? output.strip.to_i : nil
        end
      end
    end
  end
end
