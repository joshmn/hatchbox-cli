# frozen_string_literal: true

module Hatchbox
  module Commands
    module Rails
      class Runner < Hatchbox::Command
        describe "rails:runner",
          summary: "run Ruby with the app loaded, from a local file or the command line",
          usage: "rails:runner [CODE | --file FILE] [-- ARGS...]",
          args: { code: "[CODE]" },
          ssh: :shell,
          flags: [
            ["-f", "--file FILE", "the Ruby file to run, or - to read it from stdin"],
            ["-e", "--env ENV", "environment variables to set, like FOO=bar;BAZ=qux", :many],
            ["-s", "--server SERVER", "the server to run on, by name, id or role"]
          ],
          help: [
            "Runs bin/rails runner in the app's current release, on the first server carrying",
            "an app role unless -s picks one. A --file is sent over SSH and deleted when it",
            "finishes; the file stays on your machine.",
            "",
            "There's no tty, so output, errors and the exit code come back as they are and",
            "you can redirect them. Arguments after -- end up in ARGV."
          ],
          examples: [
            "$ hatchbox rails:runner 'puts User.count'",
            "$ hatchbox rails:runner --file script/export_orders.rb > orders.csv",
            "$ hatchbox rails:runner -f script/backfill.rb -- --since 2026-01-01"
          ]

        def call
          usage_error("Pass CODE or --file, not both.") if args[:code] && options[:file]
          usage_error("Must specify CODE or --file.") if Hatchbox.blank?(args[:code]) && Hatchbox.blank?(options[:file])

          upload = options[:file] ? Hatchbox::ScriptUpload.new(path: options[:file]) : nil
          upload&.body
          command = Hatchbox::RemoteCommand.new(text: "", env: options[:env])
          target = ssh_target(server: options[:server])
          script = [target.enter_or_stop, command.exports, runner(upload)].reject { |part| part.empty? }.join("\n")
          ui.action("Running #{upload ? upload.label : "rails runner"} on #{label}") { |step| step.status = "up, #{target.label}" }
          remote = target.ssh(command: target.login_shell(script))
          return Hatchbox.run(remote, input: File::NULL) unless upload

          upload.with_input { |path| Hatchbox.run(remote, input: path) }
        end

        private

        def runner(upload)
          return upload.receive(launcher: ["bin/rails", "runner"], args: passthru) if upload

          (["exec", "bin/rails", "runner", Shellwords.escape(args[:code])] + passthru.map { |arg| Shellwords.escape(arg) }).join(" ")
        end
      end
    end
  end
end
