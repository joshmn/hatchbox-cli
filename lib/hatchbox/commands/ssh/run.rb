# frozen_string_literal: true

module Hatchbox
  module Commands
    module Ssh
      class Run < Hatchbox::Command
        describe "ssh:run",
          summary: "run a local script on one of the app's servers",
          usage: "ssh:run --file FILE [ARGS...]",
          args: { script_args: "[ARGS...]" },
          ssh: :shell,
          flags: [
            ["-f", "--file FILE", "the script to run, or - to read it from stdin"],
            ["-e", "--env ENV", "environment variables to set, like FOO=bar;BAZ=qux", :many],
            ["-s", "--server SERVER", "the server to run on, by name, id or role"]
          ],
          help: [
            "Sends the file over SSH and runs it from the app's current release, on the first",
            "server carrying an app role unless -s picks one. It runs with the interpreter its",
            "#! line names, or bash without one, and is deleted when it finishes.",
            "",
            "There's no tty, so the script's output, errors and exit code come back as they",
            "are and you can redirect them. It can't read from your terminal. Arguments that",
            "start with a dash go after --."
          ],
          examples: [
            "$ hatchbox ssh:run --file script/disk_report.sh > report.txt",
            "$ hatchbox ssh:run -f script/cleanup.sh -s worker -- --dry-run",
            "$ echo 'df -h' | hatchbox ssh:run -f -"
          ]

        def call
          usage_error("Must specify --file.") if Hatchbox.blank?(options[:file])

          upload = Hatchbox::ScriptUpload.new(path: options[:file])
          upload.body
          command = Hatchbox::RemoteCommand.new(text: "", env: options[:env])
          target = ssh_target(server: options[:server])
          launcher = (upload.interpreter || ["bash"]).map { |word| Shellwords.escape(word) }
          script = [command.exports, target.enter(separator: ""), upload.receive(launcher: launcher, args: args[:script_args] + passthru)].reject { |part| part.empty? }.join("\n")
          ui.action("Running #{upload.label} on #{label}") { |step| step.status = "up, #{target.label}" }
          upload.with_input { |path| Hatchbox.run(target.ssh(command: target.login_shell(script)), input: path) }
        end
      end
    end
  end
end
