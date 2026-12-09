require "json"
require "log"
require "./transport"
require "./document"
require "./completion"
require "./diagnostics"
require "./modules"
require "./symbols"
require "./selections"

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
    @ga68 = Diagnostics::Config.new
    @modules : Modules? = nil
    @ga68_warned = false

    def initialize(@transport : Transport)
      @parser = TreeSitter::Parser.new
      @documents = {} of String => Document
      # Compiler diagnostics from the last ga68 run, kept so they can be
      # republished together with the server's own hints.
      @compiler_diagnostics = {} of String => Array(JSON::Any)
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
      when "textDocument/documentSymbol"
        @transport.respond(id, document_symbols(params))
      when "textDocument/hover"
        @transport.respond(id, hover(params))
      when "textDocument/codeAction"
        @transport.respond(id, code_actions(params))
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
        publish_all(uri)
        check(uri)
      when "textDocument/didSave"
        check(params["textDocument"]["uri"].as_s)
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
        publish_all(uri)
      when "textDocument/didClose"
        uri = params["textDocument"]["uri"].as_s
        @documents.delete(uri)
        @compiler_diagnostics.delete(uri)
        publish(uri, [] of JSON::Any, nil)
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

      if options = params["initializationOptions"]?.try(&.as_h?)
        command = options["ga68"]?.try(&.as_s?) || "ga68"
        args = options["ga68Args"]?.try(&.as_a?).try(&.compact_map(&.as_s?)) || [] of String
        @ga68 = Diagnostics::Config.new(command, args)
      end
      setting = params.dig?("initializationOptions", "moduleCache").try(&.as_s?)
      mode = Modules::CacheMode.from_setting(setting)
      unless mode
        Log.warn { "unknown moduleCache #{setting.inspect}; using \"user\"" }
        mode = Modules::CacheMode::User
      end
      @modules = Modules.new(@ga68.command, @ga68.args, mode)

      {
        capabilities: {
          positionEncoding: @encoding.to_lsp,
          textDocumentSync: {openClose: true, change: 1, save: {includeText: false}}, # full sync
          completionProvider: {resolveProvider: false, triggerCharacters: ["."]},
          documentSymbolProvider: true,
          hoverProvider: true,
          codeActionProvider: {codeActionKinds: ["quickfix"]},
        },
        serverInfo: {name: "algol68-ls", version: VERSION},
      }
    end

    # Compiles the saved file with ga68 in the background and publishes the
    # result. Only files on disk can be checked: ga68 resolves includes and
    # module access relative to the file.
    private def check(uri : String) : Nil
      return unless uri.starts_with?("file://")
      document = @documents[uri]? || return
      path = URI.decode(URI.parse(uri).path)
      return unless File.file?(path)
      version = document.version
      text = document.text
      modules = @modules
      spawn do
        # Build the modules the file accesses first, so ga68 can find them.
        extra = modules.try(&.prepare(path, text)) || [] of String
        result = Diagnostics.check(path, document, @encoding, @ga68, extra)
        if failure = result.failure
          warn_once(failure)
        elsif @documents[uri]?.try(&.version) == version
          @compiler_diagnostics[uri] = result.diagnostics
          publish_all(uri)
        end
      end
    end

    # Publishes compiler diagnostics plus the server's own hints.
    private def publish_all(uri : String) : Nil
      document = @documents[uri]? || return
      hints = Selections.hint_diagnostics(document, @encoding)
      publish(uri, (@compiler_diagnostics[uri]? || [] of JSON::Any) + hints, document.version)
    end

    private def publish(uri : String, diagnostics : Array(JSON::Any), version : Int64?) : Nil
      @transport.notify("textDocument/publishDiagnostics",
        {uri: uri, version: version, diagnostics: diagnostics})
    end

    private def warn_once(message : String) : Nil
      Log.warn { message }
      return if @ga68_warned
      @ga68_warned = true
      @transport.notify("window/showMessage", {
        type:    2,
        message: "algol68-ls: #{message}. Compiler diagnostics are disabled; " \
                 "set `ga68` in the language server config to the compiler's path.",
      })
    end

    private def completion(params : JSON::Any)
      uri = params["textDocument"]["uri"].as_s
      document = @documents[uri]? || return nil
      line = params["position"]["line"].as_i
      character = params["position"]["character"].as_i

      offset = document.offset_at(line, character, @encoding)
      context = CursorContext.at(document.text, offset)
      return nil unless context.code?

      if fields = Selections.field_completions(document, context, offset, @encoding, @parser)
        return {isIncomplete: false, items: fields}
      end

      start_line, start_char = document.position_at(context.prefix_start, @encoding)
      edit_range = {
        start: {line: start_line, character: start_char},
        end:   {line: line, character: character},
      }
      {isIncomplete: false, items: Completion.items(context, edit_range)}
    end

    private def document_symbols(params : JSON::Any)
      document = @documents[params["textDocument"]["uri"].as_s]? || return nil
      Symbols.for(document, @encoding)
    end

    private def hover(params : JSON::Any)
      document = @documents[params["textDocument"]["uri"].as_s]? || return nil
      position = params["position"]
      offset = document.offset_at(position["line"].as_i, position["character"].as_i, @encoding)
      Selections.hover(document, offset, @encoding)
    end

    private def code_actions(params : JSON::Any)
      uri = params["textDocument"]["uri"].as_s
      document = @documents[uri]? || return nil
      range = params["range"]
      start = document.offset_at(range["start"]["line"].as_i, range["start"]["character"].as_i, @encoding)
      finish = document.offset_at(range["end"]["line"].as_i, range["end"]["character"].as_i, @encoding)
      Selections.code_actions(document, uri, start, finish, @encoding)
    end
  end
end
