require "./tree_sitter"

module Algol68LS
  # What a document declares: the mode of each identifier and the fields of
  # each structure mode. It is an approximation, not a type checker, but it
  # follows Algol 68's scoping: an identifier is visible throughout the range
  # that declares it, and the innermost declaration wins.
  class Analysis
    alias Node = TreeSitter::Node

    DECLARERS = %w(primitive_mode sized_mode mode_indication reference_mode row_mode
      flexible_mode structure_mode union_mode procedure_mode)

    # Constructs that open a range for the declarations inside them.
    RANGES = %w(source_file closed_clause enquiry_clause then_part else_part in_part
      out_part do_part loop_clause routine_text specified_unit module_definition)

    record Binding, declarer : Node, scope : Node

    record Field, name : String, declarer : Node

    # A mode as far as we can tell: how to show it and, for a structure, its
    # fields.
    record Mode, display : String, fields : Array(Field)? = nil do
      def field(name : String) : Field?
        key = Analysis.tag_key(name)
        fields.try &.find { |f| Analysis.tag_key(f.name) == key }
      end
    end

    # A selection chain such as `x'y'z` (or `x of y of z`), outermost field
    # first, ending in an identifier.
    record Chain, names : Array(String), node : Node, brief : Bool

    # Underscores in tags are not significant (`foo_bar` is `foobar`).
    def self.tag_key(name : String) : String
      name.delete('_')
    end

    # Bold words are upper-cased by ga68 (`Point` is `POINT`).
    def self.bold_key(name : String) : String
      name.delete('_').upcase
    end

    def self.compact(text : String) : String
      String.build do |io|
        space = false
        text.each_char do |c|
          if c.whitespace?
            space = true
          else
            io << ' ' if space && io.bytesize > 0
            io << c
            space = false
          end
        end
      end
    end

    getter root : Node

    def initialize(@root : Node)
      @bindings = Hash(String, Array(Binding)).new { |h, k| h[k] = [] of Binding }
      @modes = {} of String => Node
      collect(@root)
    end

    # The declarer of the identifier `name` visible at `offset`.
    def declarer_of(name : String, offset : Int32) : Node?
      best = nil
      @bindings[Analysis.tag_key(name)]?.try &.each do |b|
        next unless b.scope.start_byte <= offset && offset <= b.scope.end_byte
        if best.nil? || span(b.scope) < span(best.scope)
          best = b
        end
      end
      best.try(&.declarer)
    end

    def mode_of(name : String, offset : Int32) : Mode?
      declarer_of(name, offset).try { |d| resolve(d) }
    end

    # The definition of a mode indication, if the document has one.
    def mode_definition(name : String) : Node?
      @modes[Analysis.bold_key(name)]?.try(&.parent)
    end

    # Resolves a declarer, following mode indications and dereferencing
    # `ref` (selection dereferences automatically).
    def resolve(declarer : Node, depth = 0) : Mode
      case declarer.type
      when "reference_mode"
        inner = declarer.named_children.find { |c| DECLARERS.includes?(c.type) }
        inner ? resolve(inner, depth + 1) : Mode.new(Analysis.compact(declarer.text))
      when "mode_indication"
        target = @modes[Analysis.bold_key(declarer.text)]?
        if target && depth < 16
          Mode.new(declarer.text, resolve(target, depth + 1).fields)
        else
          Mode.new(declarer.text)
        end
      when "structure_mode"
        Mode.new(Analysis.compact(declarer.text), struct_fields(declarer))
      else
        Mode.new(Analysis.compact(declarer.text))
      end
    end

    # The mode reached by following a chain, or nil when a step fails.
    def resolve_chain(names : Array(String), offset : Int32) : Mode?
      return nil if names.empty?
      mode = mode_of(names.last, offset) || return nil
      names[0...-1].reverse_each do |name|
        field = mode.field(name) || return nil
        mode = resolve(field.declarer)
      end
      mode
    end

    # Every outermost selection chain in the document.
    def chains : Array(Chain)
      found = [] of Chain
      walk(@root) do |node|
        next unless node.type == "selection"
        parent = node.parent
        next if parent && parent.type == "selection" && parent.field("value").try(&.raw) == node.raw
        chain = Analysis.chain(node)
        found << chain if chain
      end
      found
    end

    def self.chain(selection : Node) : Chain?
      names = [] of String
      brief = true
      node = selection
      while node.type == "selection"
        names << (node.field("field").try(&.text) || return nil)
        brief = false if node.children.any? { |c| !c.named? && c.type == "of" }
        node = node.field("value") || return nil
      end
      return nil unless node.type == "identifier"
      names << node.text
      Chain.new(names, selection, brief)
    end

    private def struct_fields(structure : Node) : Array(Field)
      fields = [] of Field
      last = nil
      structure.named_children.each do |c|
        case c.type
        when "field_declaration"
          last = c.field("type")
          name = c.named_children.find { |n| n.type == "field_name" }
          fields << Field.new(name.text, last) if last && name
        when "field_name"
          fields << Field.new(c.text, last) if last
        end
      end
      fields
    end

    private def collect(node : Node) : Nil
      case node.type
      when "mode_definition"
        name = node.field("name")
        type = node.field("type")
        @modes[Analysis.bold_key(name.text)] = type if name && type && DECLARERS.includes?(type.type)
      when "variable_declaration"
        last = nil
        node.named_children.each do |c|
          if DECLARERS.includes?(c.type)
            last = c
          elsif c.type == "defining_identifier" && last
            c.field("name").try { |n| bind(n.text, last, c) }
          end
        end
      when "parameter_list"
        last = nil
        node.named_children.each do |c|
          case c.type
          when "parameter"
            last = c.field("type")
            name = c.named_children.find { |n| n.type == "parameter_name" }
            bind(name.text, last, c) if last && name
          when "parameter_name"
            bind(c.text, last, c) if last
          end
        end
      when "specification"
        name = node.field("name")
        type = node.field("type")
        bind(name.text, type, node) if name && type
      end
      node.named_children.each { |c| collect(c) }
    end

    private def bind(name : String, declarer : Node, at : Node) : Nil
      scope = at
      at.ancestors do |a|
        scope = a
        break if RANGES.includes?(a.type)
      end
      @bindings[Analysis.tag_key(name)] << Binding.new(declarer, scope)
    end

    private def span(node : Node) : Int32
      node.end_byte - node.start_byte
    end

    private def walk(node : Node, &block : Node ->) : Nil
      yield node
      node.named_children.each { |c| walk(c, &block) }
    end
  end
end
