require "json"

module Algol68LS
  # JSON-RPC 2.0 messages framed with LSP `Content-Length` headers.
  class Transport
    def initialize(@input : IO, @output : IO)
      @write_lock = Mutex.new
    end

    # Returns the next message, or nil at end of input.
    def read : JSON::Any?
      length = nil
      while line = @input.gets(chomp: true)
        break if line.empty? && length
        next if line.empty?
        name, _, value = line.partition(':')
        length = value.strip.to_i if name.strip.downcase == "content-length"
      end
      return nil unless length
      body = Bytes.new(length)
      @input.read_fully(body)
      JSON.parse(String.new(body))
    end

    def write(payload : String) : Nil
      @write_lock.synchronize do
        @output << "Content-Length: " << payload.bytesize << "\r\n\r\n" << payload
        @output.flush
      end
    end

    def respond(id : JSON::Any, result) : Nil
      write(JSON.build do |json|
        json.object do
          json.field "jsonrpc", "2.0"
          json.field "id", id
          json.field "result" { result.to_json(json) }
        end
      end)
    end

    def respond_error(id : JSON::Any, code : Int32, message : String) : Nil
      write(JSON.build do |json|
        json.object do
          json.field "jsonrpc", "2.0"
          json.field "id", id
          json.field "error" do
            json.object do
              json.field "code", code
              json.field "message", message
            end
          end
        end
      end)
    end

    def notify(method : String, params) : Nil
      write(JSON.build do |json|
        json.object do
          json.field "jsonrpc", "2.0"
          json.field "method", method
          json.field "params" { params.to_json(json) }
        end
      end)
    end
  end
end
