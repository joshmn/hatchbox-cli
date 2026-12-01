# frozen_string_literal: true

module Hatchbox
  module Commands
    module Pg
      class Extensions < Hatchbox::Command
        include Hatchbox::Commands::Pg::Tools

        describe "pg:extensions",
          summary: "list the extensions installed in the database",
          args: { database: "[DATABASE]" },
          ssh: :tunnel,
          flags: [[nil, "--all", "include extensions the server has but the database hasn't installed"]]

        def call
          query(<<~SQL)
            SELECT name, default_version, installed_version, comment
            FROM pg_available_extensions
            #{options[:all] ? "" : "WHERE installed_version IS NOT NULL"}
            ORDER BY name;
          SQL
        end
      end
    end
  end
end
