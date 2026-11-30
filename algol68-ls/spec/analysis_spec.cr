require "./spec_helper"

private SOURCE = <<-A68
  begin
     mode Point = struct (real x, y), Circle = struct (Point centre, real r);
     mode Alias = Circle;
     ref Circle cp = loc Circle;
     Alias a, b := a;
     int n_items;
     proc area = (Circle k, c2, int n) real: r'k * r'k;
     case u in (Point p): x'p esac;
     begin
        Point a := (1, 2);
        skip
     end
  end
  A68

private def analysis
  parser = Algol68LS::TreeSitter::Parser.new
  Algol68LS::Analysis.new(parser.parse(SOURCE).root)
end

private def at(marker)
  SOURCE.byte_index(marker) || raise "no #{marker}"
end

describe Algol68LS::Analysis do
  it "knows the declared mode of identifiers, including shared declarers" do
    an = analysis
    an.mode_of("a", at("Alias a")).not_nil!.display.should eq("Alias")
    an.mode_of("b", at("Alias a")).not_nil!.display.should eq("Alias")
    an.mode_of("c2", at("r'k")).not_nil!.display.should eq("Circle")
  end

  it "follows mode indications and dereferences ref" do
    an = analysis
    an.mode_of("a", at("Alias a")).not_nil!.field("centre").should_not be_nil
    an.mode_of("cp", at("ref Circle")).not_nil!.field("r").should_not be_nil
  end

  it "resolves selection chains, outermost field first" do
    an = analysis
    an.resolve_chain(["x", "centre", "cp"], at("ref Circle")).not_nil!.display.should eq("real")
    an.resolve_chain(["cp", "centre", "x"], at("ref Circle")).should be_nil
  end

  it "uses the innermost declaration in scope" do
    an = analysis
    an.mode_of("a", at("skip")).not_nil!.display.should eq("Point")
    an.mode_of("a", at("int n_items")).not_nil!.display.should eq("Alias")
  end

  it "scopes routine parameters and conformity specifications" do
    an = analysis
    an.mode_of("k", at("r'k")).should_not be_nil
    an.mode_of("k", at("int n_items")).should be_nil
    an.mode_of("p", at("x'p")).not_nil!.display.should eq("Point")
  end

  it "ignores stropping underscores in tags" do
    analysis.mode_of("nitems", at("int n_items")).not_nil!.display.should eq("int")
  end

  it "finds outermost chains with their style" do
    chains = analysis.chains
    chains.map(&.names).should contain(["r", "k"])
    chains.all?(&.brief).should be_true
  end
end
