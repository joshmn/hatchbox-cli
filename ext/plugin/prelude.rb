module Hatchbox
  class Error < StandardError; end
  class Abort < StandardError; end
  class Fatal < Exception; end

  @commands = []
  @hooks = []
  @source = nil

  class << self
    def command(name, summary: "", usage: nil, help: [], args: {}, flags: [], examples: [], aliases: [], app: true, &block)
      raise ArgumentError, "Hatchbox.command #{name} needs a block" unless block

      @commands << {
        "name" => name.to_s,
        "summary" => summary.to_s,
        "usage" => usage,
        "help" => Array(help).map { |line| line.to_s },
        "args" => args.to_a.map { |key, text| [key.to_s, text.to_s] },
        "flags" => flags.map { |spec| Array(spec).map { |part| part.nil? ? nil : part.to_s } },
        "examples" => Array(examples).map { |line| line.to_s },
        "aliases" => Array(aliases).map { |other| other.to_s },
        "app" => app ? true : false,
        "source" => @source,
        "block" => block
      }
      nil
    end

    def before(*names, &block)
      hook("before", names, block)
    end

    def after(*names, &block)
      hook("after", names, block)
    end

    def __loading(path)
      @source = path
    end

    def __drop(path)
      @commands.each { |entry| entry["dropped"] = true if entry["source"] == path }
      @hooks.reject! { |entry| entry["source"] == path }
    end

    def __describe(error)
      where = Array(error.backtrace).first
      text = "#{error.message} (#{error.class})"
      where ? "#{where}: #{text}" : text
    end

    def __error_reply(message)
      JSON.generate({ "error" => message })
    end

    def __dispatch(json)
      request = JSON.parse(json)
      reply = case request["op"]
              when "manifest" then manifest(request["source"])
              when "command" then run(@commands[request["index"]]["block"], Context.new(request["context"]))
              when "hooks" then hooks(request["when"], request["command"], Context.new(request["context"]))
              else { "error" => "unknown plugin request #{request["op"]}" }
              end
      JSON.generate(reply)
    end

    def __host(op, payload = {})
      payload["op"] = op
      reply = JSON.parse(__call(JSON.generate(payload)))
      raise Fatal, reply["fatal"].to_s if reply.key?("fatal")
      raise Error, reply["error"].to_s if reply.key?("error")

      reply["value"]
    end

    private

    def hook(moment, names, block)
      raise ArgumentError, "Hatchbox.#{moment} needs a block" unless block

      @hooks << { "when" => moment, "names" => names.empty? ? ["*"] : names.map { |name| name.to_s }, "source" => @source, "block" => block }
      nil
    end

    def manifest(source)
      found = []
      @commands.each_with_index do |entry, index|
        next if entry["dropped"] || entry["source"] != source

        found << entry.reject { |key, _value| key == "block" }.merge("index" => index)
      end
      { "commands" => found }
    end

    def hooks(moment, name, context)
      @hooks.each do |entry|
        next unless entry["when"] == moment
        next unless entry["names"].include?("*") || entry["names"].include?(name)

        reply = run(entry["block"], context)
        return reply unless reply["ok"]
      end
      { "ok" => true }
    end

    def run(block, context)
      value = block.call(context)
      code = if value.is_a?(Integer)
               value
             elsif value == false
               1
             else
               0
             end
      { "ok" => true, "code" => code }
    rescue Abort, Error => e
      { "abort" => e.message }
    rescue Exception => e
      { "error" => __describe(e) }
    end
  end

  class Context
    attr_reader :command, :args, :options, :passthru, :argv, :code

    def initialize(data)
      data ||= {}
      @command = data["command"]
      @args = data["args"] || {}
      @options = data["options"] || {}
      @passthru = data["passthru"] || []
      @argv = data["argv"] || []
      @code = data["code"]
    end

    def arg(name)
      args[name.to_s]
    end

    def flag(name)
      options[name.to_s]
    end

    def app
      @app ||= Hatchbox.__host("app")
    end

    def get(path)
      api("GET", path)
    end

    def post(path, body = nil)
      api("POST", path, body)
    end

    def put(path, body = nil)
      api("PUT", path, body)
    end

    def patch(path, body = nil)
      api("PATCH", path, body)
    end

    def delete(path)
      api("DELETE", path)
    end

    def api(method, path, body = nil)
      Hatchbox.__host("api", { "method" => method.to_s.upcase, "path" => path.to_s, "body" => body })
    end

    def run(*argv)
      Hatchbox.__host("run", { "argv" => argv.flatten.map { |part| part.to_s } })
    end

    def ssh(command, server: nil, tty: false)
      Hatchbox.__host("ssh", { "command" => command.to_s, "server" => server, "tty" => tty ? true : false })
    end

    def say(text)
      puts(text)
    end

    def warn(text)
      Hatchbox.__host("warn", { "text" => text.to_s })
      nil
    end

    def abort(message)
      raise Hatchbox::Abort, message.to_s
    end
  end
end

module Kernel
  def puts(*values)
    text = values.flatten.map { |value| value.nil? ? "" : value.to_s }.map { |line| line.end_with?("\n") ? line : "#{line}\n" }.join
    Hatchbox.__host("print", { "text" => values.empty? ? "\n" : text })
    nil
  end

  def print(*values)
    Hatchbox.__host("print", { "text" => values.map { |value| value.to_s }.join })
    nil
  end

  def p(*values)
    values.each { |value| puts(value.inspect) }
    values.length <= 1 ? values.first : values
  end

  def warn(*values)
    text = values.map { |value| value.to_s.end_with?("\n") ? value.to_s : "#{value}\n" }.join
    Hatchbox.__host("print", { "text" => text, "stream" => "stderr" })
    nil
  end
end
