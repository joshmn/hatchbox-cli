# frozen_string_literal: true

module Hatchbox
  class PluginEntry
    attr_reader :index, :meta

    def initialize(data:, source:)
      @index = data["index"].to_i
      name = data["name"].to_s
      args = Array(data["args"]).map { |pair| [pair[0].to_s, pair[1].to_s] }
      flags = Array(data["flags"]).map { |spec| Hatchbox::Flag.new(Array(spec).first(3)) }
      clashing = flags.select { |flag| flag.global? }
      raise Hatchbox::Error, "#{name} from #{Hatchbox.tilde(source)} can't define #{clashing.map { |flag| flag.label.strip }.join(" or ")}, since hatchbox reads those itself." if clashing.any?

      @meta = {
        name: name,
        summary: data["summary"].to_s,
        usage: data["usage"] ? data["usage"].to_s : ([name] + args.map { |pair| pair[1] }).join(" "),
        help: Array(data["help"]).map { |line| line.to_s },
        args: args.map { |pair| Hatchbox::Arguments::Spec.new(name: pair[0].to_sym, text: pair[1]) },
        flags: flags,
        examples: Array(data["examples"]).map { |line| line.to_s },
        aliases: Array(data["aliases"]).map { |other| other.to_s },
        app: data["app"] == true,
        ssh: nil,
        lenient: false,
        plugin: source
      }
    end

    def call(session:, argv:)
      command = Hatchbox::PluginCommand.new(session: session, argv: argv, entry: self)
      command.prepare
      command.call
    rescue Hatchbox::UsageError => e
      raise Hatchbox::Error, "Usage: hatchbox #{meta[:usage]}\n#{e.message}"
    end
  end
end
