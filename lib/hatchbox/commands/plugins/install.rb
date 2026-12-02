# frozen_string_literal: true

module Hatchbox
  module Commands
    module Plugins
      class Install < Hatchbox::Command
        describe "plugins:install",
          summary: "load a plugin file on every run",
          args: { file: "FILE" },
          app: false,
          help: [
            "FILE is a Ruby file that calls Hatchbox.command, Hatchbox.before or Hatchbox.after.",
            "It runs in mruby inside the hatchbox binary, so gems aren't available. It only goes",
            "in the plugins list in ~/.hatchbox once it loads. hatchbox plugins:uninstall takes it",
            "back out."
          ],
          examples: [
            "$ hatchbox plugins:install ./script/hatchbox.rb",
            "~/code/app/script/hatchbox.rb adds console and db:seed"
          ]

        def call
          path = File.expand_path(args[:file])
          store = Hatchbox::ConfigStore.new
          raise Hatchbox::Error, "#{Hatchbox.tilde(path)} is already installed." if Hatchbox::PluginHost.saved(store).include?(path)

          Hatchbox::PluginHost.require_plugin(path)
          Hatchbox::PluginHost.save(path: path, store: store)
          added = Hatchbox::PluginHost.commands_from(path)
          puts(added.empty? ? "#{Hatchbox.tilde(path)} adds hooks and no commands" : "#{Hatchbox.tilde(path)} adds #{added.join(", ")}")
          0
        end
      end
    end
  end
end
