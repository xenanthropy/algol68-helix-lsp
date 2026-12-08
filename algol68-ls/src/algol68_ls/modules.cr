require "./tree_sitter"
require "./analysis"

module Algol68LS
  # Builds the modules a file accesses, so that `ga68 -fsyntax-only` can find
  # them while the user edits, before anything has been compiled.
  #
  # ga68 looks for module `StringUtils` as `stringutils.m68`, `.o`, `.a` or
  # `.so` in the -I directories; it never compiles sources itself. Here every
  # `.a68` file in the checked file's directory (and in -I directories from
  # the configured arguments) is indexed by the modules it defines; accessed
  # modules with a source are compiled with `ga68 -c`, dependencies first, into
  # a private cache directory, which is then passed to ga68 with -I. Objects are
  # rebuilt only when their source, or a module they access, is newer. Nothing
  # is written to the user's directories.
  class Modules
    record Info, mtime : Time, defines : Array(String), accesses : Array(String)

    def initialize(@command : String, @args : Array(String), @cache_root : String = Modules.default_cache_root)
      @parser = TreeSitter::Parser.new
      @index = {} of String => Info
      @mutex = Mutex.new
    end

    def self.default_cache_root : String
      base = ENV["XDG_CACHE_HOME"]?.presence || File.join(ENV["HOME"]? || Dir.tempdir, ".cache")
      File.join(base, "algol68-ls", "modules")
    end

    # Bold-word keys (`STRINGUTILS`) of the modules `source` defines and
    # accesses (`access` clauses and module revelations).
    def self.scan(root : TreeSitter::Node) : {Array(String), Array(String)}
      defines = [] of String
      accesses = [] of String
      walk(root) do |node|
        case node.type
        when "module_definition"
          node.field("name").try { |n| defines << Analysis.bold_key(n.text) }
        when "revelation"
          node.named_children.each do |c|
            accesses << Analysis.bold_key(c.text) if c.type == "module_indication"
          end
        end
      end
      {defines.uniq, accesses.uniq}
    end

    # File name ga68 looks for: the module name in lower case.
    def self.file_stem(key : String) : String
      key.downcase
    end

    # Extra ga68 arguments for checking `path` whose current text is `source`:
    # `-I <cache>` when at least one accessed module was built.
    def prepare(path : String, source : String) : Array(String)
      @mutex.synchronize do
        _, accesses = Modules.scan(@parser.parse(source).root)
        return [] of String if accesses.empty?
        dir = File.dirname(path)
        sources = module_sources(dir, path)
        cache = cache_dir(dir)
        built = false
        visiting = Set(String).new
        accesses.each { |m| built = true if ensure_built(m, sources, cache, visiting) }
        built ? ["-I", cache] : [] of String
      end
    end

    # Compiles module `key` (and what it accesses) if it has a source; returns
    # the object's modification time, or nil when there is nothing usable.
    private def ensure_built(key : String, sources : Hash(String, String), cache : String, visiting : Set(String)) : Time?
      src = sources[key]? || return nil
      return nil if visiting.includes?(key) # cyclic access: let ga68 report it
      visiting << key
      info = info_for(src) || return nil
      newest = info.mtime
      info.accesses.each do |dep|
        next if dep == key
        if t = ensure_built(dep, sources, cache, visiting)
          newest = t if t > newest
        end
      end
      visiting.delete(key)

      obj = File.join(cache, "#{Modules.file_stem(key)}.o")
      if (stat = File.info?(obj)) && stat.modification_time >= newest
        return stat.modification_time
      end
      Dir.mkdir_p(cache)
      args = ["-c", "-I", cache, "-I", File.dirname(src)] + @args + [File.basename(src), "-o", obj]
      status = Process.run(@command, args, chdir: File.dirname(src),
        output: Process::Redirect::Close, error: Process::Redirect::Close)
      unless status.success?
        File.delete(obj) if File.exists?(obj)
        return nil
      end
      File.info?(obj).try(&.modification_time)
    rescue File::NotFoundError | IO::Error
      nil
    end

    # Module key => source file, from `.a68` files in `dir` and the -I
    # directories of the configured arguments. The checked file is left out:
    # it can't access itself.
    private def module_sources(dir : String, exclude : String) : Hash(String, String)
      sources = {} of String => String
      ([dir] + include_dirs(dir)).uniq.each do |d|
        next unless Dir.exists?(d)
        Dir.children(d).select(&.ends_with?(".a68")).sort.each do |name|
          file = File.join(d, name)
          next if File.expand_path(file) == File.expand_path(exclude)
          info_for(file).try &.defines.each { |m| sources[m] ||= file }
        end
      end
      sources
    end

    private def include_dirs(base : String) : Array(String)
      dirs = [] of String
      i = 0
      while i < @args.size
        arg = @args[i]
        if arg == "-I" && i + 1 < @args.size
          dirs << File.expand_path(@args[i + 1], base)
          i += 1
        elsif arg.starts_with?("-I") && arg.size > 2
          dirs << File.expand_path(arg[2..], base)
        end
        i += 1
      end
      dirs
    end

    private def info_for(file : String) : Info?
      mtime = File.info?(file).try(&.modification_time) || return nil
      cached = @index[file]?
      return cached if cached && cached.mtime == mtime
      defines, accesses = Modules.scan(@parser.parse(File.read(file)).root)
      @index[file] = Info.new(mtime, defines, accesses)
    rescue File::NotFoundError | IO::Error
      nil
    end

    # One cache directory per source directory, named by a hash of its path.
    private def cache_dir(dir : String) : String
      hash = 0xcbf29ce484222325_u64
      File.expand_path(dir).each_byte { |b| hash = (hash ^ b) &* 0x100000001b3_u64 }
      File.join(@cache_root, hash.to_s(16))
    end

    private def self.walk(node : TreeSitter::Node, &block : TreeSitter::Node ->) : Nil
      block.call(node)
      node.named_children.each { |c| walk(c, &block) }
    end
  end
end
