# frozen_string_literal: true

module Hatchbox
  module Commands
    module Apps
      class Dashboard < Hatchbox::Command
        describe "apps:dashboard",
          summary: "open the app's page on hatchbox.io",
          aliases: ["dashboard"]

        def call
          url = app.dashboard_url
          ui.action("Opening #{url}") { Hatchbox.browse(url) }
          0
        end
      end
    end
  end
end
