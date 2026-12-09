require "./spec_helper"
require "file_utils"

private def scan(text)
  Algol68LS::Modules.scan(Algol68LS::TreeSitter::Parser.new.parse(text).root)
end

private UTILS = <<-A68
  module Utils =
  def
     pub proc check = (bool ok, string message) bool:
        (ok | true | fputs (stderr, message + "'n"); false);
     skip
  fed
  A68

private STRING_UTILS = <<-A68
  module StringUtils = access Utils
  def
     pub proc to_hashcode = (string key, int size) int:
     begin
        assert (check (size > 0, "size must be positive"));
        int h := 0;
        for i to UPB key do h := (31 * h + ABS key[i]) MOD size od;
        h
     end;
     skip
  fed
  A68

private MAIN = <<-A68
  access String_Utils
  begin puts (whole (to_hashcode ("hello", 101), 0) + "'n") end
  A68

describe Algol68LS::Modules do
  it "finds defined and accessed modules, as ga68 spells them" do
    scan(STRING_UTILS).should eq({["STRINGUTILS"], ["UTILS"]})
    scan(MAIN).should eq({[] of String, ["STRINGUTILS"]})
    scan("access A, pub B_c begin skip end").should eq({[] of String, ["A", "BC"]})
  end

  it "names the object file the way ga68 looks it up" do
    Algol68LS::Modules.file_stem("STRINGUTILS").should eq("stringutils")
  end

  it "builds nothing for a file that accesses no modules" do
    Algol68LS::Modules.new("/nonexistent/ga68", [] of String, cache_root: File.tempname("a68ls-cache"))
      .prepare("/tmp/x.a68", "begin skip end").should be_empty
  end

  it "reads the moduleCache setting" do
    mode = Algol68LS::Modules::CacheMode
    mode.from_setting(nil).should eq(Algol68LS::Modules::CacheMode::User)
    mode.from_setting("user").should eq(Algol68LS::Modules::CacheMode::User)
    mode.from_setting("local").should eq(Algol68LS::Modules::CacheMode::Local)
    mode.from_setting("off").should eq(Algol68LS::Modules::CacheMode::Off)
    mode.from_setting("elsewhere").should be_nil
  end

  it "builds nothing when moduleCache is off" do
    # The compiler doesn't exist: running it would raise.
    Algol68LS::Modules.new("/nonexistent/ga68", [] of String, mode: Algol68LS::Modules::CacheMode::Off)
      .prepare("/tmp/x.a68", MAIN).should be_empty
  end

  # Runs only when GA68 points at a real compiler.
  if ga68 = ENV["GA68"]?
    it "compiles accessed modules (and theirs) so the file checks cleanly" do
      dir = File.tempname("a68ls-mods")
      cache = File.tempname("a68ls-cache")
      Dir.mkdir_p(dir)
      File.write(File.join(dir, "utils.a68"), UTILS)
      # The file name doesn't match the module name: found by its contents.
      File.write(File.join(dir, "string_utils.a68"), STRING_UTILS)
      main = File.join(dir, "main.a68")
      File.write(main, MAIN)
      config = Algol68LS::Diagnostics::Config.new(ga68)
      doc = Algol68LS::Document.new("file://#{main}", MAIN, 1_i64, Algol68LS::TreeSitter::Parser.new)

      before = Algol68LS::Diagnostics.check(main, doc, Algol68LS::PositionEncoding::UTF8, config)
      before.diagnostics.map(&.["message"].as_s).should eq(["cannot find module 'STRINGUTILS'"])

      modules = Algol68LS::Modules.new(ga68, [] of String, cache_root: cache)
      extra = modules.prepare(main, MAIN)
      extra.first.should eq("-I")
      File.exists?(File.join(extra[1], "utils.o")).should be_true
      File.exists?(File.join(extra[1], "stringutils.o")).should be_true
      Algol68LS::Diagnostics.check(main, doc, Algol68LS::PositionEncoding::UTF8, config, extra)
        .diagnostics.should be_empty
      Dir.children(dir).sort.should eq(["main.a68", "string_utils.a68", "utils.a68"]) # nothing written there

      # A change to a module is picked up on the next check.
      stamp = File.info(File.join(extra[1], "stringutils.o")).modification_time
      sleep 10.milliseconds
      File.write(File.join(dir, "utils.a68"), UTILS.sub("pub proc check", "pub proc checked"))
      modules.prepare(main, MAIN)
      File.exists?(File.join(extra[1], "stringutils.o")).should be_false # no longer compiles
      File.info(File.join(extra[1], "utils.o")).modification_time.should be > stamp

      # Restoring the old source with an older timestamp rebuilds as well.
      old_time = Time.utc(2020, 1, 1)
      File.write(File.join(dir, "utils.a68"), UTILS)
      File.utime(old_time, old_time, File.join(dir, "utils.a68"))
      modules.prepare(main, MAIN)
      File.exists?(File.join(extra[1], "stringutils.o")).should be_true
      Algol68LS::Diagnostics.check(main, doc, Algol68LS::PositionEncoding::UTF8, config, extra)
        .diagnostics.should be_empty
    ensure
      FileUtils.rm_rf(dir) if dir
      FileUtils.rm_rf(cache) if cache
    end

    it "builds into .algol68-ls next to the file when moduleCache is local" do
      dir = File.tempname("a68ls-local")
      Dir.mkdir_p(dir)
      File.write(File.join(dir, "utils.a68"), UTILS)
      File.write(File.join(dir, "string_utils.a68"), STRING_UTILS)
      main = File.join(dir, "main.a68")
      File.write(main, MAIN)
      modules = Algol68LS::Modules.new(ga68, [] of String, mode: Algol68LS::Modules::CacheMode::Local)
      modules.prepare(main, MAIN).should eq(["-I", File.join(dir, ".algol68-ls")])
      Dir.children(File.join(dir, ".algol68-ls")).sort
        .should eq(["stringutils.o", "stringutils.o.stamp", "utils.o", "utils.o.stamp"])
    ensure
      FileUtils.rm_rf(dir) if dir
    end
  end
end
