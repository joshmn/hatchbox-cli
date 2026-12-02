# frozen_string_literal: true

module Hatchbox
  class PluginCommand < Hatchbox::Command
    def initialize(session:, argv:, entry:)
      super(session: session, argv: argv)
      @entry = entry
    end

    def call
      context = { "command" => meta[:name], "args" => args.to_h, "options" => options.to_h, "passthru" => passthru, "argv" => argv }
      Hatchbox::PluginHost.run_command(index: entry.index, session: session, context: context)
    end

    private

    attr_reader :entry

    def meta
      entry.meta
    end
  end
end
