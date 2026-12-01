# frozen_string_literal: true

module Hatchbox
  module Color
    CODES = { red: 31, green: 32, yellow: 33, cyan: 36, dim: 90, bold: 1 }.freeze

    class << self
      def red(text, io: $stdout, force: false)
        paint(text, code: CODES[:red], io: io, force: force)
      end

      def green(text, io: $stdout, force: false)
        paint(text, code: CODES[:green], io: io, force: force)
      end

      def yellow(text, io: $stdout, force: false)
        paint(text, code: CODES[:yellow], io: io, force: force)
      end

      def cyan(text, io: $stdout, force: false)
        paint(text, code: CODES[:cyan], io: io, force: force)
      end

      def dim(text, io: $stdout, force: false)
        paint(text, code: CODES[:dim], io: io, force: force)
      end

      def bold(text, io: $stdout, force: false)
        paint(text, code: CODES[:bold], io: io, force: force)
      end

      def paint(text, code:, io: $stdout, force: false)
        force || Hatchbox.color?(io) ? "\e[#{code}m#{text}\e[0m" : text
      end
    end
  end
end
