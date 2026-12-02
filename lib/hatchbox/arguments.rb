# frozen_string_literal: true

module Hatchbox
  class Arguments
    def initialize(specs:, values:)
      @specs = specs
      @values = values
      @bound = {}
      @extra = values.dup
      specs.each { |spec| bind(spec) }
    end

    def [](key)
      bound[key]
    end

    def to_h
      bound.to_h { |key, value| [key.to_s, value] }
    end

    def problem
      missing = specs.select { |spec| spec.required? && [nil, []].include?(bound[spec.name]) }
      return "Must specify #{missing.map { |spec| spec.label }.join(" and ")}." if missing.any?
      return nil if extra.empty?
      return "Unexpected argument: #{extra.join(" ")}" unless specs.length == 1

      "Only one #{specs.first.label} at a time, got #{values.join(" ")}. Quote it as one argument if it has spaces."
    end

    private

    attr_reader :specs, :values, :bound, :extra

    def bind(spec)
      bound[spec.name] = spec.many? ? extra.shift(extra.length) : extra.shift
    end
  end
end
