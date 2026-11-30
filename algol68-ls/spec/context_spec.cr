require "./spec_helper"

private def region_at(text : String, marker = "|")
  offset = text.byte_index(marker) || raise "no marker"
  Algol68LS::CursorContext.at(text.sub(marker, ""), offset)
end

describe Algol68LS::CursorContext do
  it "is code outside comments and strings" do
    region_at("begin x| end").code?.should be_true
  end

  it "detects comments, including nested ones" do
    region_at("{ note | }").region.comment?.should be_true
    region_at("{ outer { inner } still | } x").region.comment?.should be_true
    region_at("{ outer { inner } } |").code?.should be_true
  end

  it "detects strings and treats \"\" as a quote character" do
    region_at(%(s := "abc|")).region.string?.should be_true
    region_at(%(s := "say ""hi|"" now")).region.string?.should be_true
    region_at(%(s := "done"; |)).code?.should be_true
  end

  it "ends an unclosed string at the end of the line" do
    region_at(%(s := "oops\n|)).code?.should be_true
  end

  it "does not start a comment or string inside the other" do
    region_at(%("a { b"; |)).code?.should be_true
    region_at(%({ say "hi } |)).code?.should be_true
  end

  it "detects pragmats" do
    region_at(%([[include "|"]])).region.pragmat?.should be_true
    region_at(%([[include "x"]] |)).code?.should be_true
  end

  it "reports the word being typed" do
    ctx = region_at("   beg|")
    ctx.prefix.should eq("beg")
    ctx.prefix_start.should eq(3)
    region_at("x := Ab|").prefix.should eq("Ab")
    region_at("x := |").prefix.should eq("")
  end
end
