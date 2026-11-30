require "json"
require "./document"

module Algol68LS
  # textDocument/documentSymbol: procedures, operators, modes and modules,
  # nested by where they are declared. Variables are listed only outside
  # routines, to keep the outline readable.
  module Symbols
    KIND_MODULE   =  2
    KIND_FUNCTION = 12
    KIND_VARIABLE = 13
    KIND_CONSTANT = 14
    KIND_STRUCT   = 23
    KIND_OPERATOR = 25

    def self.for(document : Document, encoding : PositionEncoding) : Array(JSON::Any)
      collect(document.tree.root, document, encoding, false)
    end

    private def self.collect(node, document, encoding, in_routine : Bool) : Array(JSON::Any)
      symbols = [] of JSON::Any
      node.named_children.each do |child|
        case child.type
        when "procedure_definition"
          symbols << symbol(child, child.field("name"), KIND_FUNCTION, signature(child.field("value")), document, encoding)
        when "operation_definition"
          symbols << symbol(child, child.field("name"), KIND_OPERATOR, signature(child.field("value")), document, encoding)
        when "mode_definition"
          type = child.field("type")
          symbols << symbol(child, child.field("name"), KIND_STRUCT, type.try { |t| Analysis.compact(t.text) }, document, encoding, recurse: false)
        when "module_definition"
          # A module's declarations are top-level, so its variables are listed.
          symbols << symbol(child, child.field("name"), KIND_MODULE, nil, document, encoding, in_routine: false)
        when "defining_identifier"
          value = child.field("value")
          if value && value.type == "routine_text"
            symbols << symbol(child, child.field("name"), KIND_FUNCTION, signature(value), document, encoding)
          elsif !in_routine
            constant = child.children.any? { |c| !c.named? && c.type == "=" }
            symbols << symbol(child, child.field("name"), constant ? KIND_CONSTANT : KIND_VARIABLE,
              declared_mode(child), document, encoding, recurse: false)
          end
        else
          symbols.concat(collect(child, document, encoding, in_routine || child.type == "routine_text"))
        end
      end
      symbols
    end

    private def self.symbol(node, name_node, kind, detail, document, encoding, recurse = true, in_routine = true) : JSON::Any
      name_node ||= node
      children = recurse ? collect(node, document, encoding, in_routine) : [] of JSON::Any
      JSON.parse({
        name:           name_node.text,
        kind:           kind,
        detail:         detail,
        range:          document.range(node.start_byte, node.end_byte, encoding),
        selectionRange: document.range(name_node.start_byte, name_node.end_byte, encoding),
        children:       children,
      }.to_json)
    end

    # `(int a, b) real` for a routine text.
    private def self.signature(routine) : String?
      return nil unless routine && routine.type == "routine_text"
      parts = [routine.field("parameters"), routine.field("result")].compact.map { |n| Analysis.compact(n.text) }
      parts.join(' ')
    end

    private def self.declared_mode(defining_identifier) : String?
      declaration = defining_identifier.parent || return nil
      last = nil
      declaration.named_children.each do |c|
        last = c if Analysis::DECLARERS.includes?(c.type)
        break if c.raw == defining_identifier.raw
      end
      last.try { |l| Analysis.compact(l.text) }
    end
  end
end
