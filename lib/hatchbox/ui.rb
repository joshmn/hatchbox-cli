# frozen_string_literal: true

module Hatchbox
  module Ui
    PREFIX = " !    "

    class Step
      BAR = 30
      REDRAW = 0.1

      attr_accessor :status

      def initialize(message:, io: $stderr)
        @message = message
        @io = io
        @line = "#{message}... "
        @moved = false
        @lock = Mutex.new
        @started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      end

      def transfer(done:, total: nil)
        draw(final: total && done >= total) do |elapsed|
          rate = elapsed.positive? ? "#{readable(done / elapsed)}/s" : nil
          shown = total&.positive? ? "#{bar(done: done, total: total)} #{readable(done)} of #{readable(total)}" : readable(done)
          [shown, rate].compact.join(", ")
        end
      end

      def count(done:, total:, unit:, detail: nil)
        draw(final: total.positive? && done >= total) do
          shown = total.positive? ? "#{bar(done: done, total: total)} #{done} of #{total} #{unit}" : "#{done} #{unit}"
          [shown, detail].compact.join(", ")
        end
      end

      def waiting(state: nil)
        draw(final: false) { |elapsed| [state, "#{duration(elapsed)} so far"].compact.join(", ") }
      end

      def say(text)
        @lock.synchronize do
          if io.tty?
            io.print("\r\e[K", text, "\n", @line)
          else
            io.print("\n") unless @moved
            io.puts(text)
          end
          io.flush
          @moved = true
        end
      end

      def finish(text)
        @lock.synchronize do
          io.print("\r\e[K#{message}... ") if @moved && io.tty?
          io.puts(text)
        end
      end

      private

      attr_reader :message, :io

      def draw(final:)
        return unless io.tty?

        @lock.synchronize do
          now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
          next if @drawn_at && now - @drawn_at < REDRAW && !final

          @drawn_at = now
          @line = "#{message}... #{yield(now - @started)}"
          io.print("\r\e[K", @line)
          io.flush
          @moved = true
        end
      end

      def bar(done:, total:)
        share = total.positive? ? [done.to_f / total, 1.0].min : 1.0
        filled = (share * BAR).floor
        "[#{"#" * filled}#{"-" * (BAR - filled)}] #{(share * 100).floor}%"
      end

      def duration(seconds)
        whole = seconds.floor
        whole < 60 ? "#{whole}s" : format("%dm %02ds", whole / 60, whole % 60)
      end

      def readable(bytes)
        return format("%.1f KB", bytes / 1024.0) if bytes < 1_048_576

        format("%.1f MB", bytes / 1_048_576.0)
      end
    end

    class << self
      def header(text)
        puts(Hatchbox::Color.bold("=== #{text}"))
      end

      def action(message)
        $stderr.print("#{message}... ")
        $stderr.flush
        step = Step.new(message: message)
        begin
          result = yield(step)
        rescue Interrupt, StandardError
          step.finish("!")
          raise
        end
        step.finish(step.status || "done")
        result
      end

      def error(message)
        emit(message, color: :red)
      end

      def warning(message)
        emit(message, color: :yellow)
      end

      def note(message)
        $stderr.puts(Hatchbox::Color.dim(message, io: $stderr))
      end

      def confirm(expected:, supplied:, lines:, prompt:)
        return if supplied == expected
        raise Hatchbox::Error, "Confirmation #{supplied} did not match #{expected}. Aborted." unless Hatchbox.blank?(supplied)
        raise Hatchbox::Error, (lines + ["To proceed, re-run this command with --confirm #{expected}"]).join("\n") unless prompt.available?

        warning((["Warning: potentially destructive action"] + lines + ["To proceed, type \"#{expected}\" or re-run this command with --confirm #{expected}"]).join("\n"))
        $stderr.puts
        answer = prompt.ask(question: "> ", io: $stderr)
        raise Hatchbox::Error, "Confirmation did not match #{expected}. Aborted." unless answer == expected
      end

      private

      def emit(message, color:)
        rows = message.to_s.split("\n")
        rows = [""] if rows.empty?
        rows.each { |row| $stderr.puts(Hatchbox::Color.paint("#{PREFIX}#{row}".rstrip, code: Hatchbox::Color::CODES.fetch(color), io: $stderr)) }
      end
    end
  end
end
