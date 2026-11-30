require "./spec_helper"

private UTF8 = Algol68LS::PositionEncoding::UTF8

private def doc(text)
  Algol68LS::Document.new("file:///t.a68", text, 1_i64, Algol68LS::TreeSitter::Parser.new)
end

private DECLS = "begin\n   mode Item = struct (string name, int qty);\n" \
                "   mode Point = struct (real x, y), Circle = struct (Point centre, real r);\n" \
                "   Item bolts := (\"bolts\", 12);\n   Circle c;\n"

private def fields_at(body)
  text = DECLS + body + "\nend\n"
  offset = text.byte_index("|") || raise "no marker"
  text = text.sub("|", "")
  d = doc(text)
  ctx = Algol68LS::CursorContext.at(text, offset)
  Algol68LS::Selections.field_completions(d, ctx, offset, UTF8, Algol68LS::TreeSitter::Parser.new)
end

describe Algol68LS::Selections do
  describe "field completion" do
    it "offers field'record for record." do
      items = fields_at("   int n := bolts.|").not_nil!
      items.map(&.["textEdit"]["newText"].as_s).should eq(["name'bolts", "qty'bolts"])
      items.first["filterText"].should eq("bolts.name")
    end

    it "replaces the record and the dot" do
      item = fields_at("   int n := bolts.|").not_nil!.first
      item["textEdit"]["range"]["start"]["character"].should eq(12)
    end

    it "follows a chain that is already a brief selection" do
      items = fields_at("   real v := centre'c.|").not_nil!
      items.map(&.["textEdit"]["newText"].as_s).should eq(["x'centre'c", "y'centre'c"])
    end

    it "keeps working while a field name is being typed" do
      items = fields_at("   int n := bolts.q|").not_nil!
      items.map(&.["label"].as_s).should contain("qty")
    end

    it "returns nothing useful for numbers or unknown records" do
      fields_at("   real v := 3.|").not_nil!.should be_empty
      fields_at("   int n := nosuch.|").not_nil!.should be_empty
    end

    it "is not involved without a dot" do
      fields_at("   int n := bol|").should be_nil
    end
  end

  describe "reversed selections" do
    it "flags a record-first chain that resolves the other way round" do
      d = doc(DECLS + "   int n := bolts'qty;\n   real v := c'centre'x\nend\n")
      Algol68LS::Selections.reversed(d).map(&.replacement).should eq(["qty'bolts", "x'centre'c"])
    end

    it "keeps the `of` style in the suggestion" do
      d = doc(DECLS + "   int n := bolts of qty\nend\n")
      Algol68LS::Selections.reversed(d).first.replacement.should eq("qty of bolts")
    end

    it "leaves correct and unknown chains alone" do
      d = doc(DECLS + "   int n := qty'bolts;\n   int m := foo'bar\nend\n")
      Algol68LS::Selections.reversed(d).should be_empty
    end

    it "publishes a warning and offers a quick fix" do
      text = DECLS + "   int n := bolts'qty\nend\n"
      d = doc(text)
      hints = Algol68LS::Selections.hint_diagnostics(d, UTF8)
      hints.size.should eq(1)
      hints.first["code"].should eq("reversed-selection")
      at = text.byte_index("bolts'qty").not_nil!
      actions = Algol68LS::Selections.code_actions(d, "file:///t.a68", at, at, UTF8)
      actions.first["edit"]["changes"]["file:///t.a68"][0]["newText"].should eq("qty'bolts")
    end
  end

  describe "hover" do
    it "reads a selection aloud with its mode" do
      text = DECLS + "   int n := qty'bolts\nend\n"
      hover = Algol68LS::Selections.hover(doc(text), text.byte_index("qty'bolts").not_nil!, UTF8).not_nil!
      hover["contents"]["value"].as_s.should contain("`qty` of `bolts`")
      hover["contents"]["value"].as_s.should contain("mode: `int`")
    end

    it "shows a variable's mode and fields" do
      text = DECLS + "   skip\nend\n"
      hover = Algol68LS::Selections.hover(doc(text), text.byte_index("bolts :=").not_nil!, UTF8).not_nil!
      hover["contents"]["value"].as_s.should contain("**bolts**: `Item`")
      hover["contents"]["value"].as_s.should contain("`qty` (int)")
    end

    it "shows a mode's definition" do
      text = DECLS + "   skip\nend\n"
      hover = Algol68LS::Selections.hover(doc(text), text.byte_index("Item bolts").not_nil!, UTF8).not_nil!
      hover["contents"]["value"].as_s.should contain("mode Item = struct (string name, int qty)")
    end
  end
end
