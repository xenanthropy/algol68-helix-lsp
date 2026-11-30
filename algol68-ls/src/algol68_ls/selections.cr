require "json"
require "./document"
require "./context"

module Algol68LS
  # Help with Algol 68's field-first selections (`qty'bolts`, `qty of bolts`):
  # completion after `bolts.`, a warning with a quick fix when a chain is
  # written record-first, and hover text that reads a chain aloud.
  module Selections
    KIND_FIELD = 5

    # Completion after `record.`: offers `field'record` for each field and
    # replaces the whole `record.` with it. `chain` may itself be a brief
    # selection (`centre'c.` offers `x'centre'c`).
    def self.field_completions(document : Document, context : CursorContext, cursor : Int32,
                               encoding : PositionEncoding, parser : TreeSitter::Parser) : Array(JSON::Any)?
      dot = context.prefix_start - 1
      return nil unless dot >= 0 && document.text.byte_at(dot) == '.'.ord
      start = dot
      bytes = document.text.to_slice
      while start > 0 && (word_byte?(bytes[start - 1]) || bytes[start - 1] == '\''.ord)
        start -= 1
      end
      chain_text = document.text.byte_slice(start, dot - start)
      return [] of JSON::Any if chain_text.empty? || !chain_text[0].ascii_lowercase?

      # The `.` is not Algol 68, so analyse a copy of the text without it.
      patched = document.text.byte_slice(0, dot) + " " + document.text.byte_slice(dot + 1)
      analysis = Analysis.new(parser.parse(patched).root)
      mode = analysis.resolve_chain(chain_text.split('\''), dot) || return [] of JSON::Any
      fields = mode.fields || return [] of JSON::Any

      edit_range = document.range(start, cursor, encoding)
      fields.map do |f|
        JSON.parse({
          label:      f.name,
          kind:       KIND_FIELD,
          detail:     "#{Analysis.compact(f.declarer.text)}  →  #{f.name}'#{chain_text}",
          filterText: "#{chain_text}.#{f.name}",
          textEdit:   {range: edit_range, newText: "#{f.name}'#{chain_text}"},
        }.to_json)
      end
    end

    record Reversed, chain : Analysis::Chain, replacement : String

    # Chains that only make sense read the other way round, e.g. `bolts'qty`
    # where `qty'bolts` resolves.
    def self.reversed(document : Document) : Array(Reversed)
      analysis = document.analysis
      analysis.chains.compact_map do |chain|
        offset = chain.node.start_byte
        next if analysis.resolve_chain(chain.names, offset)
        flipped = chain.names.reverse
        next unless analysis.resolve_chain(flipped, offset)
        Reversed.new(chain, flipped.join(chain.brief ? "'" : " of "))
      end
    end

    def self.hint_diagnostics(document : Document, encoding : PositionEncoding) : Array(JSON::Any)
      reversed(document).map do |r|
        written = Analysis.compact(r.chain.node.text)
        JSON.parse({
          range:    document.range(r.chain.node.start_byte, r.chain.node.end_byte, encoding),
          severity: 2,
          source:   "algol68-ls",
          code:     "reversed-selection",
          message:  "`#{written}` names the record first; Algol 68 selections name the field " \
                    "first (field'record). Did you mean `#{r.replacement}`?",
        }.to_json)
      end
    end

    # Quick fixes for reversed chains overlapping the requested range.
    def self.code_actions(document : Document, uri : String, start : Int32, finish : Int32,
                          encoding : PositionEncoding) : Array(JSON::Any)
      reversed(document).compact_map do |r|
        node = r.chain.node
        next if node.end_byte < start || node.start_byte > finish
        range = document.range(node.start_byte, node.end_byte, encoding)
        JSON.parse({
          title: "Change to `#{r.replacement}`",
          kind:  "quickfix",
          isPreferred: true,
          edit:  {changes: {uri => [{range: range, newText: r.replacement}]}},
        }.to_json)
      end
    end

    # Hover text for the identifier, field or mode indication at `offset`.
    def self.hover(document : Document, offset : Int32, encoding : PositionEncoding) : JSON::Any?
      analysis = document.analysis
      node = document.tree.root.descendant_for(offset)
      text = case node.type
             when "field_name"    then hover_field(node, analysis)
             when "identifier"    then hover_identifier(node, analysis)
             when "mode_indication" then hover_mode(node, analysis)
             end
      return nil unless text
      JSON.parse({
        contents: {kind: "markdown", value: text},
        range:    document.range(node.start_byte, node.end_byte, encoding),
      }.to_json)
    end

    private def self.hover_field(node, analysis) : String?
      selection = node.parent || return nil
      return nil unless selection.type == "selection"
      chain = Analysis.chain(selection) || return nil
      offset = selection.start_byte
      reading = chain.names.map { |n| "`#{n}`" }.join(" of ")
      result = analysis.resolve_chain(chain.names, offset)
      lines = ["**#{chain.names.join("'")}** reads as #{reading}"]
      if result
        lines << "mode: `#{result.display}`"
      elsif flipped = analysis.resolve_chain(chain.names.reverse, offset)
        lines << "This does not resolve, but `#{chain.names.reverse.join("'")}` does (mode `#{flipped.display}`)."
      end
      lines.join("\n\n")
    end

    private def self.hover_identifier(node, analysis) : String?
      declarer = analysis.declarer_of(node.text, node.start_byte) || return nil
      mode = analysis.resolve(declarer)
      lines = ["**#{node.text}**: `#{Analysis.compact(declarer.text)}`"]
      if fields = mode.fields
        lines << "fields: " + fields.map { |f| "`#{f.name}` (#{Analysis.compact(f.declarer.text)})" }.join(", ")
        lines << "Select one with `field'#{node.text}`, or type `#{node.text}.` to pick from a list."
      end
      lines.join("\n\n")
    end

    private def self.hover_mode(node, analysis) : String?
      definition = analysis.mode_definition(node.text) || return nil
      "```algol68\nmode #{Analysis.compact(definition.text)}\n```"
    end

    private def self.word_byte?(b : UInt8) : Bool
      b.unsafe_chr.ascii_alphanumeric? || b == '_'.ord
    end
  end
end
