require "./spec_helper"

private def init(id = 1, encodings = ["utf-8", "utf-16"])
  {jsonrpc: "2.0", id: id, method: "initialize",
   params: {capabilities: {general: {positionEncodings: encodings}}}}
end

private def open(text)
  {jsonrpc: "2.0", method: "textDocument/didOpen",
   params: {textDocument: {uri: "file:///t.a68", languageId: "algol68", version: 1, text: text}}}
end

private def complete(id, line, character)
  {jsonrpc: "2.0", id: id, method: "textDocument/completion",
   params: {textDocument: {uri: "file:///t.a68"}, position: {line: line, character: character}}}
end

private SHUTDOWN = [{jsonrpc: "2.0", id: 99, method: "shutdown"}, {jsonrpc: "2.0", method: "exit"}]

describe Algol68LS::Server do
  it "negotiates utf-8 positions and advertises completion" do
    code, replies = lsp_session([init] + SHUTDOWN)
    code.should eq(0)
    caps = replies.find! { |r| r["id"]? == 1 }["result"]["capabilities"]
    caps["positionEncoding"].should eq("utf-8")
    caps["completionProvider"]["triggerCharacters"].should eq(["."])
    caps["documentSymbolProvider"].should eq(true)
    caps["hoverProvider"].should eq(true)
    caps["codeActionProvider"]["codeActionKinds"].should eq(["quickfix"])
  end

  it "publishes reversed-selection hints on open" do
    text = "begin\n   mode Item = struct (int qty);\n   Item b;\n   int n := b'qty\nend\n"
    _, replies = lsp_session([init, open(text)] + SHUTDOWN)
    published = replies.select { |r| r["method"]? == "textDocument/publishDiagnostics" }
    published.last["params"]["diagnostics"][0]["code"].should eq("reversed-selection")
  end

  it "falls back to utf-16 when the client offers nothing else" do
    _, replies = lsp_session([init(encodings: [] of String)] + SHUTDOWN)
    replies.find! { |r| r["id"]? == 1 }["result"]["capabilities"]["positionEncoding"].should eq("utf-16")
  end

  it "answers completion requests from document state" do
    _, replies = lsp_session([init, open("begin\n   beg\nend\n"), complete(2, 1, 6)] + SHUTDOWN)
    result = replies.find! { |r| r["id"]? == 2 }["result"]
    result["items"].as_a.map(&.["label"].as_s).should contain("begin … end")
  end

  it "tracks changes" do
    change = {jsonrpc: "2.0", method: "textDocument/didChange",
              params: {textDocument: {uri: "file:///t.a68", version: 2},
                       contentChanges: [{text: "{ beg"}]}}
    _, replies = lsp_session([init, open("beg"), change, complete(2, 0, 5)] + SHUTDOWN)
    replies.find! { |r| r["id"]? == 2 }["result"].raw.should be_nil
  end

  it "rejects requests before initialize and unknown methods after" do
    early = {jsonrpc: "2.0", id: 5, method: "textDocument/hover", params: {} of String => String}
    _, replies = lsp_session([early, init, {jsonrpc: "2.0", id: 6, method: "nope/nope"}] + SHUTDOWN)
    replies.find! { |r| r["id"]? == 5 }["error"]["code"].should eq(-32002)
    replies.find! { |r| r["id"]? == 6 }["error"]["code"].should eq(-32601)
  end

  it "exits with 1 when told to exit without shutdown" do
    code, _ = lsp_session([init, {jsonrpc: "2.0", method: "exit"}])
    code.should eq(1)
  end
end
