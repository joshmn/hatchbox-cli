# frozen_string_literal: true

module Hatchbox
  module Commands
    module Plugins
      class List < Hatchbox::Command
        describe "plugins",
          summary: "list the plugins hatchbox loads",
          app: false,
          help: ["Shows the plugins saved in ~/.hatchbox, the ones from HATCHBOX_PLUGINS and --plugin, and the commands each one adds."]

        def call
          paths = Hatchbox::PluginHost.loaded
          if paths.empty?
            puts("No plugins. hatchbox plugins:install FILE adds one.")
            return 0
          end

          ui.header("Plugins")
          paths.each do |path|
            added = Hatchbox::PluginHost.commands_from(path)
            puts(added.empty? ? Hatchbox.tilde(path) : "#{Hatchbox.tilde(path)}  #{color.dim(added.join(", "))}")
          end
          0
        end
      end
    end
  end
end
