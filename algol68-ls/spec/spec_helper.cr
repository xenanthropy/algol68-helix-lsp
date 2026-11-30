require "spec"
require "../src/algol68_ls/server"

# Frames JSON-RPC messages the way an LSP client does.
def lsp_frame(message) : String
  body = message.to_json
  "Content-Length: #{body.bytesize}\r\n\r\n#{body}"
end

# Sends messages to a fresh server and returns its responses.
def lsp_session(messages : Array) : {Int32, Array(JSON::Any)}
  input = IO::Memory.new(messages.map { |m| lsp_frame(m) }.join)
  output = IO::Memory.new
  code = Algol68LS::Server.new(Algol68LS::Transport.new(input, output)).run
  replies = [] of JSON::Any
  reader = Algol68LS::Transport.new(IO::Memory.new(output.to_s), IO::Memory.new)
  while reply = reader.read
    replies << reply
  end
  {code, replies}
end
