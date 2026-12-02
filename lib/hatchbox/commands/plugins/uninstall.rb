# frozen_string_literal: true

module Hatchbox
  module Commands
    module Plugins
      class Uninstall < Hatchbox::Command
        describe "plugins:uninstall",
          summary: "stop loading a plugin file",
          args: { file: "FILE" },
          app: false,
          help: ["The file itself stays where it is."],
          examples: ["$ hatchbox plugins:uninstall ./script/hatchbox.rb"]

        def call
          path = File.expand_path(args[:file])
          store = Hatchbox::ConfigStore.new
          saved = Hatchbox::PluginHost.saved(store)
          raise Hatchbox::Error, missing(path: path, saved: saved) unless saved.include?(path)

          ui.action("Removing #{Hatchbox.tilde(path)} from #{store.display_path}") { Hatchbox::PluginHost.forget(path: path, store: store) }
          0
        end

        private

        def missing(path:, saved:)
          return "#{Hatchbox.tilde(path)} isn't installed, and neither is any other plugin." if saved.empty?

          "#{Hatchbox.tilde(path)} isn't installed.\nInstalled plugins: #{saved.map { |entry| Hatchbox.tilde(entry) }.join(", ")}"
        end
      end
    end
  end
end
