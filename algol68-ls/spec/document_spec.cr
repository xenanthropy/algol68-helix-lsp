require "./spec_helper"

private def doc(text)
  Algol68LS::Document.new("file:///t.a68", text, 1_i64, Algol68LS::TreeSitter::Parser.new)
end

describe Algol68LS::Document do
  it "converts positions to byte offsets in utf-8" do
    d = doc("begin\n   x\nend\n")
    d.offset_at(1, 3, Algol68LS::PositionEncoding::UTF8).should eq(9)
    d.position_at(9, Algol68LS::PositionEncoding::UTF8).should eq({1, 3})
  end

  it "counts utf-16 code units, including surrogate pairs" do
    d = doc(%(s := "😀é"; x))
    utf16 = Algol68LS::PositionEncoding::UTF16
    x = d.text.byte_index("x").not_nil!
    d.position_at(x, utf16).should eq({0, 12})
    d.offset_at(0, 12, utf16).should eq(x)
  end

  it "clamps positions past the end of a line" do
    d = doc("ab\ncd")
    d.offset_at(0, 99, Algol68LS::PositionEncoding::UTF8).should eq(2)
    d.offset_at(9, 0, Algol68LS::PositionEncoding::UTF8).should eq(5)
  end

  it "parses the text and reparses on update" do
    d = doc("begin skip end")
    d.tree.root.has_error?.should be_false
    d.update("begin x := ; end", 2_i64)
    d.version.should eq(2)
    d.tree.root.has_error?.should be_true
  end
end
