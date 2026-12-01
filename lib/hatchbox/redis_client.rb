# frozen_string_literal: true

require "openssl"

module Hatchbox
  class RedisClient
    class ReplyError < Hatchbox::Error
      def code
        message[/\A[A-Z]+/].to_s
      end
    end

    CONNECT_SECONDS = 10
    READ_SECONDS = 30

    def initialize(database:, host:, port:)
      @database = database
      @host = host
      @port = port
    end

    def open
      @socket = connect
      authenticate
      select_database
      self
    rescue Errno::ECONNREFUSED, Errno::EHOSTUNREACH, Errno::ETIMEDOUT, SocketError, IOError => e
      close
      raise Hatchbox::Error, "Could not connect to Redis at #{host}:#{port}: #{e.message}"
    rescue OpenSSL::SSL::SSLError => e
      close
      raise Hatchbox::Error, "Could not start TLS with Redis at #{database.host}: #{e.message}"
    end

    def call(*command)
      write(command)
      read
    end

    def close
      @socket.close if @socket && !@socket.closed?
    rescue IOError, OpenSSL::SSL::SSLError
      nil
    end

    private

    attr_reader :database, :host, :port, :socket

    def connect
      tcp = TCPSocket.new(host, port.to_i, connect_timeout: CONNECT_SECONDS)
      tcp.timeout = READ_SECONDS if tcp.respond_to?(:timeout=)
      return tcp unless database.scheme == "rediss"

      context = OpenSSL::SSL::SSLContext.new
      context.set_params(verify_mode: OpenSSL::SSL::VERIFY_PEER)
      ssl = OpenSSL::SSL::SSLSocket.new(tcp, context)
      ssl.hostname = database.host
      ssl.sync_close = true
      ssl.connect
      ssl.post_connection_check(database.host)
      ssl
    end

    def authenticate
      return if Hatchbox.blank?(database.password)
      return call("AUTH", database.password) if Hatchbox.blank?(database.user)

      call("AUTH", database.user, database.password)
    rescue ReplyError => e
      raise unless e.message.include?("wrong number of arguments")

      call("AUTH", database.password)
    end

    def select_database
      call("SELECT", database.name) if database.name =~ /\A[0-9]+\z/ && database.name != "0"
    end

    def write(command)
      parts = command.map { |part| part.to_s }
      payload = +"*#{parts.length}\r\n"
      parts.each { |part| payload << "$#{part.bytesize}\r\n#{part}\r\n" }
      socket.write(payload)
    end

    def read
      line = socket.gets("\r\n")
      raise Hatchbox::Error, "Redis closed the connection." if line.nil?

      kind = line[0]
      body = line[1..-3]
      case kind
      when "+" then body
      when "-" then raise ReplyError, body
      when ":" then body.to_i
      when "$" then bulk(body.to_i)
      when "*" then body.to_i.negative? ? nil : Array.new(body.to_i) { read }
      else raise Hatchbox::Error, "Redis sent something that isn't a reply: #{line.inspect}"
      end
    end

    def bulk(length)
      return nil if length.negative?

      data = socket.read(length + 2)
      raise Hatchbox::Error, "Redis closed the connection." if data.nil? || data.bytesize < length + 2

      data[0, length].force_encoding(Encoding::UTF_8)
    end
  end
end
