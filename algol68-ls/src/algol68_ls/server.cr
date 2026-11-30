require "json"
require "log"
require "./transport"
require "./document"
require "./completion"

module Algol68LS
  VERSION = "0.1.0"

  Log = ::Log.for("algol68-ls")

  class Server
    # JSON-RPC error codes.
    METHOD_NOT_FOUND       = -32601
    INVALID_REQUEST        = -32600
    SERVER_NOT_INITIALIZED = -32002

    @encoding = PositionEncoding::UTF16
    @initialized = false
    @shutdown = false

    def initialize(@transport : Transport)
      @parser = TreeSitter::Parser.new
      @documents = {} of String => Document
    end

    # Runs until `exit`; returns the process exit code.
    def run : Int32
      while message = @transport.read
        code = handle(message)
        return code if code
      end
      1 # input closed without `exit`
    end

    # Returns an exit code when the server should stop.
    private def handle(message : JSON::Any) : Int32?
      method = message["method"]?.try(&.as_s?)
      id = message["id"]?
      params = message["params"]? || JSON::Any.new(nil)
      return nil unless method # a response to something we never send

      if method == "exit"
        return @shutdown ? 0 : 1
      end

      if !@initialized && method != "initialize"
        @transport.respond_error(id, SERVER_NOT_INITIALIZED, "server not initialized") if id
        return nil
      end

      if id
        handle_request(method, id, params)
      else
        handle_notification(method, params)
      end
      nil
    rescue ex
      Log.error(exception: ex) { "while handling #{method}" }
      @transport.respond_error(id, -32603, ex.message || "internal error") if id
      nil
    end

    private def handle_request(method : String, id : JSON::Any, params : JSON::Any) : Nil
      case method
      when "initialize"
        @initialized = true
        @transport.respond(id, initialize_result(params))
      when "shutdown"
        @shutdown = true
        @transport.respond(id, nil)
      when "textDocument/completion"
        @transport.respond(id, completion(params))
      else
        @transport.respond_error(id, METHOD_NOT_FOUND, "unsupported method #{method}")
      end
    end

    private def handle_notification(method : String, params : JSON::Any) : Nil
      case method
      when "textDocument/didOpen"
        doc = params["textDocument"]
        uri = doc["uri"].as_s
        @documents[uri] = Document.new(uri, doc["text"].as_s, doc["version"].as_i64, @parser)
      when "textDocument/didChange"
        uri = params["textDocument"]["uri"].as_s
        version = params["textDocument"]["version"].as_i64
        # Full synchronisation: the last change holds the whole text.
        text = params["contentChanges"].as_a.last["text"].as_s
        if document = @documents[uri]?
          document.update(text, version)
        else
          @documents[uri] = Document.new(uri, text, version, @parser)
        end
      when "textDocument/didClose"
        @documents.delete(params["textDocument"]["uri"].as_s)
      end
    end

    private def initialize_result(params : JSON::Any)
      offered = params.dig?("capabilities", "general", "positionEncodings").try(&.as_a?) || [] of JSON::Any
      @encoding =
        if offered.any? { |e| e.as_s? == "utf-8" }
          PositionEncoding::UTF8
        elsif offered.any? { |e| e.as_s? == "utf-32" }
          PositionEncoding::UTF32
        else
          PositionEncoding::UTF16
        end

      {
        capabilities: {
          positionEncoding: @encoding.to_lsp,
          textDocumentSync: 1, # full
          completionProvider: {resolveProvider: false},
        },
        serverInfo: {name: "algol68-ls", version: VERSION},
      }
    end

    private def completion(params : JSON::Any)
      uri = params["textDocument"]["uri"].as_s
      document = @documents[uri]? || return nil
      line = params["position"]["line"].as_i
      character = params["position"]["character"].as_i

      offset = document.offset_at(line, character, @encoding)
      context = CursorContext.at(document.text, offset)
      return nil unless context.code?

      start_line, start_char = document.position_at(context.prefix_start, @encoding)
      edit_range = {
        start: {line: start_line, character: start_char},
        end:   {line: line, character: character},
      }
      {isIncomplete: false, items: Completion.items(context, edit_range)}
    end
  end
end
