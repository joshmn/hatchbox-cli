# frozen_string_literal: true

module Hatchbox
  module Commands
    module Context
      private

      def client
        session.client
      end

      def app
        session.app
      end

      def app_id
        session.app_id
      end

      def config
        session.config
      end

      def prompt
        session.prompt
      end

      def ui
        Hatchbox::Ui
      end

      def printer
        Hatchbox::Printer
      end

      def formatter
        Hatchbox::Formatter
      end

      def color
        Hatchbox::Color
      end

      def label
        app.label
      end

      def account
        @account ||= session.catalog.account_for(app_id)
        raise Hatchbox::Error, "Could not tell which account #{label} is on." unless @account

        @account
      end

      def json?
        options.key?(:json)
      end

      def print_json(data)
        puts(JSON.pretty_generate(data))
        0
      end

      def ssh_target(server: nil)
        Hatchbox::SshTarget.for(session) { app.fleet.find_server(server) }
      end
    end
  end
end
