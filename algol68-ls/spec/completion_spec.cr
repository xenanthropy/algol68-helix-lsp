require "./spec_helper"

private def items_for(text : String)
  offset = text.byte_index("|") || raise "no marker"
  ctx = Algol68LS::CursorContext.at(text.sub("|", ""), offset)
  range = {start: {line: 0, character: ctx.prefix_start}, end: {line: 0, character: offset}}
  Algol68LS::Completion.items(ctx, range)
end

private def labels(items)
  items.map(&.["label"].as_s)
end

describe Algol68LS::Completion do
  it "offers block snippets that close their clause" do
    items = items_for("beg|")
    snippet = items.find! { |i| i["label"] == "begin … end" }
    snippet["insertTextFormat"].should eq(2)
    snippet["textEdit"]["newText"].as_s.should eq("begin\n\t$0\nend")
    snippet["filterText"].should eq("begin")
  end

  it "sorts the snippet above the plain keyword for block openers" do
    items = items_for("beg|")
    snippet = items.find! { |i| i["label"] == "begin … end" }
    keyword = items.find! { |i| i["label"] == "begin" }
    (snippet["sortText"].as_s < keyword["sortText"].as_s).should be_true
  end

  it "sorts the plain keyword first for loop-header words" do
    items = items_for("to|")
    snippet = items.find! { |i| i["label"] == "to … do … od" }
    keyword = items.find! { |i| i["label"] == "to" }
    (keyword["sortText"].as_s < snippet["sortText"].as_s).should be_true
  end

  it "offers every if form, including the brief one" do
    ifs = items_for("if|").select { |i| i["filterText"]? == "if" }
    labels(ifs).should contain("( … | … | … )")
    labels(ifs).size.should eq(4)
  end

  it "replaces exactly the typed prefix" do
    item = items_for("   beg|").find! { |i| i["label"] == "begin" }
    item["textEdit"]["range"]["start"]["character"].should eq(3)
  end

  it "offers standard operators for a capitalised prefix" do
    labels(items_for("x := Ab|")).should contain("ABS")
    labels(items_for("x := Ab|")).should_not contain("begin")
  end

  it "offers nothing inside comments, strings and pragmats" do
    items_for("{ beg| }").should be_empty
    items_for(%("beg|")).should be_empty
    items_for(%([[beg|]])).should be_empty
  end
end
