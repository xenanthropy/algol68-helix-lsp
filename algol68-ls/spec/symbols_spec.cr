require "./spec_helper"

private def symbols(text)
  d = Algol68LS::Document.new("file:///t.a68", text, 1_i64, Algol68LS::TreeSitter::Parser.new)
  Algol68LS::Symbols.for(d, Algol68LS::PositionEncoding::UTF8)
end

describe Algol68LS::Symbols do
  it "lists modes, procedures, operators and top-level variables" do
    syms = symbols(<<-A68)
      begin
         mode Item = struct (string name, int qty);
         prio PLUS = 6;
         op PLUS = (Item a, b) Item: a;
         proc total = (int n) int:
         begin
            int local := n;
            proc helper = int: local;
            helper
         end;
         real limit = 1.5;
         skip
      end
      A68
    syms.map { |s| {s["name"].as_s, s["kind"].as_i} }.should eq([
      {"Item", 23}, {"PLUS", 25}, {"total", 12}, {"limit", 14},
    ])
    total = syms.find! { |s| s["name"] == "total" }
    total["detail"].should eq("(int n) int")
    total["children"].as_a.map(&.["name"].as_s).should eq(["helper"])
  end

  it "nests a module's contents" do
    syms = symbols("module Counter =\ndef\n   pub int count := 0;\n   pub proc bump = void: count +:= 1;\n   skip\nfed\n")
    syms.size.should eq(1)
    syms.first["kind"].should eq(2)
    syms.first["children"].as_a.map(&.["name"].as_s).should eq(["count", "bump"])
  end
end
