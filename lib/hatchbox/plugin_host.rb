# frozen_string_literal: true

module Hatchbox
  module PluginHost
    if RUBY_ENGINE == "spinel"
      module Native
        ffi_callback :host_fn, [:str], :str
        ffi_func :hb_open, [:host_fn], :int
        ffi_func :hb_load, [:str, :str], :str
        ffi_func :hb_call, [:str], :str
      end
    end

    class << self
      def load(flagged: [], store: Hatchbox::ConfigStore.new)
        return if @loaded

        @loaded = true
        unless RUBY_ENGINE == "spinel"
          Hatchbox::Ui.warning("Plugins only run in the compiled hatchbox binary, so --plugin was skipped.") if flagged.any?
          return
        end

        wanted = flagged.map { |path| File.expand_path(path) }
        wanted += saved(store) + from_env if Hatchbox.blank?(ENV["HATCHBOX_NO_PLUGINS"])
        wanted.uniq.each do |path|
          require_plugin(path)
        rescue Hatchbox::Error => e
          Hatchbox::Ui.warning(e.message)
        end
      end

      def require_plugin(path)
        raise Hatchbox::Error, "Plugins only run in the compiled hatchbox binary." unless RUBY_ENGINE == "spinel"
        raise Hatchbox::Error, "There's no plugin at #{Hatchbox.tilde(path)}." unless File.file?(path)

        return if loaded.include?(path)

        start
        problem = Native.hb_load(path, File.read(path))
        raise Hatchbox::Error, "Couldn't load the #{Hatchbox.tilde(path)} plugin: #{problem}\nhatchbox plugins:uninstall #{Hatchbox.tilde(path)} stops loading it." unless problem.empty?

        loaded << path
        register(path)
      end

      def loaded
        @paths ||= []
      end

      def commands_from(path)
        Hatchbox::Registry.commands.select { |command| command.meta[:plugin] == path }.map { |command| command.meta[:name] }.sort
      end

      def saved(store)
        Array(store.data["plugins"]).select { |path| path.is_a?(String) }
      end

      def save(path:, store:)
        store.update { |data| data["plugins"] = (Array(data["plugins"]) + [path]).uniq }
      end

      def forget(path:, store:)
        store.update do |data|
          data["plugins"] = Array(data["plugins"]) - [path]
          data.delete("plugins") if data["plugins"].empty?
        end
      end

      def run_command(index:, session:, context:)
        result = exchange(session: session, request: { "op" => "command", "index" => index, "context" => context })
        result["code"].is_a?(Integer) ? result["code"] : 0
      end

      def before(command:, session:, argv:)
        return unless @started

        exchange(session: session, request: { "op" => "hooks", "when" => "before", "command" => command, "context" => { "command" => command, "argv" => argv } })
      end

      def after(command:, session:, argv:, code:)
        return unless @started

        exchange(session: session, request: { "op" => "hooks", "when" => "after", "command" => command, "context" => { "command" => command, "argv" => argv, "code" => code } })
      end

      def host(request)
        @reply = JSON.generate({ "value" => serve(JSON.parse(request)) })
      rescue Hatchbox::Error => e
        @reply = JSON.generate({ "error" => e.message })
      rescue StandardError => e
        @reply = JSON.generate({ "error" => "#{e.class}: #{e.message}" })
      rescue Exception => e
        @pending = e
        @reply = JSON.generate({ "fatal" => e.message })
      end

      private

      def start
        return if @started

        status = Native.hb_open(method(:host))
        raise Hatchbox::Error, "Couldn't start the plugin runtime." unless status.zero?

        @started = true
      end

      def register(path)
        manifest = JSON.parse(Native.hb_call(JSON.generate({ "op" => "manifest", "source" => path })))
        Array(manifest["commands"]).each do |data|
          entry = Hatchbox::PluginEntry.new(data: data, source: path)
          taken = Hatchbox::Registry.find(entry.meta[:name])
          if taken
            Hatchbox::Ui.warning("Skipped #{entry.meta[:name]} from #{Hatchbox.tilde(path)}, since #{taken.meta[:plugin] ? Hatchbox.tilde(taken.meta[:plugin]) : "hatchbox"} already has it.")
            next
          end

          Hatchbox::Registry.add(entry)
        end
      end

      def exchange(session:, request:)
        @session = session
        @pending = nil
        $stdout.flush
        result = JSON.parse(Native.hb_call(JSON.generate(request)))
        raise @pending if @pending
        raise Hatchbox::Error, result["abort"].to_s if result.key?("abort")
        raise Hatchbox::Error, "A plugin failed: #{result["error"]}" if result.key?("error")

        result
      ensure
        @session = nil
      end

      def serve(request)
        case request["op"]
        when "print" then write(text: request["text"].to_s, stream: request["stream"])
        when "warn" then Hatchbox::Ui.warning(request["text"].to_s)
        when "app" then app_details
        when "api" then api(method: request["method"].to_s, path: request["path"].to_s, body: request["body"])
        when "run" then Hatchbox.run(Array(request["argv"]).map { |part| part.to_s })
        when "ssh" then ssh(command: request["command"].to_s, server: request["server"], tty: request["tty"] == true)
        else raise Hatchbox::Error, "hatchbox doesn't know the #{request["op"]} plugin call."
        end
      end

      def write(text:, stream:)
        io = stream == "stderr" ? $stderr : $stdout
        io.print(text)
        io.flush
        nil
      end

      def session
        raise Hatchbox::Error, "That only works while a command is running." unless @session

        @session
      end

      def app_details
        app = session.app
        { "id" => app.id.to_s, "name" => app.name.to_s }
      end

      def api(method:, path:, body:)
        raise Hatchbox::Error, "Plugins can only call Hatchbox API paths, like /apps, not #{path}." unless path.start_with?("/") && !path.start_with?("//")

        client = session.client
        response = client.raw(method: method, path: path, body: body)
        raise Hatchbox::Error, client.error_message(response) unless response.ok?

        response.json
      end

      def ssh(command:, server:, tty:)
        target = Hatchbox::SshTarget.for(session) { session.app.fleet.find_server(server) }
        Hatchbox.run(target.ssh(command: target.login_shell("#{target.enter_or_stop}\n#{command}"), tty: tty))
      end

      def from_env
        ENV["HATCHBOX_PLUGINS"].to_s.split(",").map { |path| path.strip }.reject { |path| path.empty? }.map { |path| File.expand_path(path) }
      end
    end
  end
end
