# frozen_string_literal: true

module Hatchbox
  class ScriptUpload
    def initialize(path:)
      @path = path
    end

    def label
      stdin? ? "stdin" : File.basename(path)
    end

    def body
      @body ||= read
    end

    def interpreter
      line = body.lines.first.to_s
      return nil unless line.start_with?("#!")

      words = Shellwords.split(line.sub("#!", "").strip)
      words.empty? ? nil : words
    end

    def receive(launcher:, args:)
      command = [*launcher, "\"$tmp\""].join(" ")
      command = "#{command} #{args.map { |arg| Shellwords.escape(arg) }.join(" ")}" if args.any?
      [
        "tmp=$(mktemp) || exit 1",
        "trap 'rm -f \"$tmp\"' EXIT",
        "cat > \"$tmp\"",
        "#{command} </dev/null"
      ].join("\n")
    end

    def with_input
      Tempfile.create("hbx") do |file|
        file.write(body)
        file.flush
        yield(file.path)
      end
    end

    private

    attr_reader :path

    def stdin?
      path == "-"
    end

    def read
      return $stdin.read if stdin?
      raise Hatchbox::Error, "#{path} is not a file." unless File.file?(path)

      File.read(path)
    rescue Errno::EACCES
      raise Hatchbox::Error, "Can't read #{path}."
    end
  end
end
