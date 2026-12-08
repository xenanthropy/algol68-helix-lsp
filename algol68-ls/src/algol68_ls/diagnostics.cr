require "json"
require "uri"
require "./document"

module Algol68LS
  # Runs ga68 on a file and turns its SARIF output into LSP diagnostics.
  module Diagnostics
    # LSP DiagnosticSeverity.
    SEVERITY = {"error" => 1, "warning" => 2, "note" => 3, "none" => 4}

    record Config, command : String = "ga68", args : Array(String) = [] of String

    record Result, diagnostics : Array(JSON::Any), failure : String? = nil

    # Compiles `path` with -fsyntax-only from the file's own directory, so
    # include pragmats and module access resolve as they do in a real build.
    # `extra` comes first, so modules built by `Modules` win over stale objects.
    def self.check(path : String, document : Document, encoding : PositionEncoding, config : Config,
                   extra = [] of String) : Result
      dir = File.dirname(path)
      args = ["-fsyntax-only", "-fdiagnostics-format=sarif-stderr"] + extra + ["-I", dir] +
             config.args + [File.basename(path)]
      stderr = IO::Memory.new
      begin
        Process.run(config.command, args, chdir: dir, output: Process::Redirect::Close, error: stderr)
      rescue ex : File::NotFoundError | IO::Error
        return Result.new([] of JSON::Any, "could not run #{config.command}: #{ex.message}")
      end
      from_sarif(stderr.to_s, File.basename(path), document, encoding)
    rescue ex : JSON::ParseException
      Result.new([] of JSON::Any, "could not read ga68 output: #{ex.message}")
    end

    # Converts SARIF results that refer to `file` (a path relative to the
    # directory ga68 ran in) into LSP diagnostics.
    def self.from_sarif(sarif : String, file : String, document : Document, encoding : PositionEncoding) : Result
      return Result.new([] of JSON::Any) if sarif.strip.empty?
      json = JSON.parse(sarif)
      diagnostics = [] of JSON::Any
      json["runs"]?.try(&.as_a).try &.each do |run|
        run["results"]?.try(&.as_a).try &.each do |result|
          location = result.dig?("locations", 0, "physicalLocation") || next
          uri = location.dig?("artifactLocation", "uri").try(&.as_s?) || next
          next unless same_file?(uri, file)
          region = location["region"]? || next
          diagnostics << diagnostic(result, region, document, encoding)
        end
      end
      Result.new(diagnostics)
    end

    private def self.same_file?(uri : String, file : String) : Bool
      path = uri.starts_with?("file://") ? URI.decode(URI.parse(uri).path) : URI.decode(uri)
      path == file || path == "./#{file}"
    end

    private def self.diagnostic(result : JSON::Any, region : JSON::Any, document : Document, encoding : PositionEncoding) : JSON::Any
      line = (region["startLine"]?.try(&.as_i) || 1) - 1
      start_col = region["startColumn"]?.try(&.as_i) || 1
      end_line = (region["endLine"]?.try(&.as_i) || line + 1) - 1
      start = document.offset_for_display_column(line, start_col)
      finish =
        if end_col = region["endColumn"]?.try(&.as_i)
          document.offset_for_display_column(end_line, end_col)
        else
          document.end_of_word(start)
        end
      finish = Math.max(finish, start)
      # ga68 measures tags without their stropping underscores, so a range
      # can stop short of the end of the word (`undeclared_thin|g`).
      finish = document.end_of_word(finish) if finish > start && document.inside_word?(finish)

      level = result["level"]?.try(&.as_s?) || "warning"
      rule = result["ruleId"]?.try(&.as_s?)
      start_pos = document.position_at(start, encoding)
      end_pos = document.position_at(finish, encoding)

      JSON.parse({
        range: {
          start: {line: start_pos[0], character: start_pos[1]},
          end:   {line: end_pos[0], character: end_pos[1]},
        },
        severity: SEVERITY[level]? || 2,
        source:   "ga68",
        code:     rule && rule.starts_with?("-W") ? rule : nil,
        message:  result.dig?("message", "text").try(&.as_s?) || "(no message)",
      }.to_json)
    end
  end
end
