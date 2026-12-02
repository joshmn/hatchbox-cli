# frozen_string_literal: true

module Hatchbox
  class Options
    def initialize(flags:, values:)
      @flags = flags
      @values = values
    end

    def [](key)
      raise ArgumentError, "This command has no --#{key.to_s.tr("_", "-")} flag." unless flags.any? { |flag| flag.key == key }

      read(key)
    end

    def key?(key)
      values.key?(key)
    end

    def fetch(key, default: nil)
      flag = flags.find { |f| f.key == key }
      return default unless flag

      read(key)
    end

    def to_h
      flags.to_h { |flag| [flag.key.to_s, read(flag.key)] }
    end

    def fields_for(map)
      map.each_with_object({}) { |(key, field), found| found[field] = self[key] if key?(key) }
    end

    private

    attr_reader :flags, :values

    def read(key)
      flag = flags.find { |f| f.key == key }
      values.fetch(key) { flag.many? ? [] : nil }
    end
  end
end
