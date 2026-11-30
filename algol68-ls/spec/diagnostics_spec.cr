require "./spec_helper"

private UTF8 = Algol68LS::PositionEncoding::UTF8

private def doc(text)
  Algol68LS::Document.new("file:///dir/t.a68", text, 1_i64, Algol68LS::TreeSitter::Parser.new)
end

private def sarif(results)
  {runs: [{results: results}]}.to_json
end

private def result(line, col, end_col = nil, level = "error", uri = "t.a68", rule = "error", text = "boom")
  region = {"startLine" => line, "startColumn" => col}
  region["endColumn"] = end_col if end_col
  {ruleId: rule, level: level, message: {text: text},
   locations: [{physicalLocation: {artifactLocation: {uri: uri, uriBaseId: "PWD"}, region: region}}]}
end

private def ranges(text, results)
  d = doc(text)
  Algol68LS::Diagnostics.from_sarif(sarif(results), "t.a68", d, UTF8).diagnostics.map do |diag|
    r = diag["range"]
    {r["start"]["line"].as_i, r["start"]["character"].as_i, r["end"]["character"].as_i}
  end
end

describe Algol68LS::Diagnostics do
  it "maps SARIF regions to ranges" do
    ranges("begin\n   x := nope\nend\n", [result(2, 9, 13)]).should eq([{1, 8, 12}])
  end

  it "undoes GCC's display columns: tabs to multiples of 8, wide characters" do
    text = %(begin\n\ts := "é😀" + nope\nend\n)
    # Display: tab -> col 9, `s := "` 6 cols, é 1, 😀 2, `" + ` 4 => nope at col 22.
    # Bytes: é is 2 and 😀 is 4, so nope starts at byte 17.
    ranges(text, [result(2, 22, 26)]).should eq([{1, 17, 21}])
  end

  it "extends a range that stops inside a word (stropping underscores)" do
    # ga68 reports `undeclared_thing` as if it were `undeclaredthing`.
    ranges("x := undeclared_thing;\n", [result(1, 6, 21)]).should eq([{0, 5, 21}])
  end

  it "covers the word when there is no end column" do
    ranges("x := nope;\n", [result(1, 6)]).should eq([{0, 5, 9}])
  end

  it "keeps only results for the checked file" do
    ranges("skip\n", [result(1, 1, 5, uri: "other.a68"), result(1, 1, 5, uri: "./t.a68")]).size.should eq(1)
  end

  it "sets severity, source and warning codes" do
    d = doc("x\n")
    out = Algol68LS::Diagnostics.from_sarif(
      sarif([result(1, 1, 2, level: "warning", rule: "-Wvoiding", text: "voided")]), "t.a68", d, UTF8)
    diag = out.diagnostics.first
    diag["severity"].should eq(2)
    diag["source"].should eq("ga68")
    diag["code"].should eq("-Wvoiding")
    diag["message"].should eq("voided")
  end

  it "treats empty output as no diagnostics" do
    Algol68LS::Diagnostics.from_sarif("", "t.a68", doc("x"), UTF8).diagnostics.should be_empty
  end

  it "reports a failure when the compiler cannot be run" do
    path = File.tempname("a68ls", ".a68")
    File.write(path, "skip\n")
    config = Algol68LS::Diagnostics::Config.new("/nonexistent/ga68")
    Algol68LS::Diagnostics.check(path, doc("skip\n"), UTF8, config).failure.should_not be_nil
  ensure
    File.delete(path) if path && File.exists?(path)
  end

  # Runs only when GA68 points at a real compiler.
  if ga68 = ENV["GA68"]?
    it "checks a real file with ga68" do
      path = File.tempname("a68ls", ".a68")
      text = "begin\n   int x := 1;\n   x := missing_name\nend\n"
      File.write(path, text)
      res = Algol68LS::Diagnostics.check(path, doc(text), UTF8, Algol68LS::Diagnostics::Config.new(ga68))
      res.failure.should be_nil
      res.diagnostics.size.should eq(1)
      res.diagnostics.first["range"]["start"]["line"].should eq(2)
    ensure
      File.delete(path) if path && File.exists?(path)
    end
  end
end
