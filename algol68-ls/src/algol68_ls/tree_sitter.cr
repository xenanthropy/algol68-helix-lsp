# Minimal bindings to the tree-sitter C runtime, plus the Algol 68 grammar.
# Both are compiled into build/libalgol68ts.a by the Makefile.

@[Link(ldflags: "#{__DIR__}/../../build/libalgol68ts.a")]
lib LibTreeSitter
  struct TSNode
    context : UInt32[4]
    id : Void*
    tree : Void*
  end

  struct TSPoint
    row : UInt32
    column : UInt32
  end

  fun ts_parser_new : Void*
  fun ts_parser_delete(parser : Void*)
  fun ts_parser_set_language(parser : Void*, language : Void*) : Bool
  fun ts_parser_parse_string(parser : Void*, old_tree : Void*, string : UInt8*, length : UInt32) : Void*

  fun ts_tree_delete(tree : Void*)
  fun ts_tree_root_node(tree : Void*) : TSNode

  fun ts_node_type(node : TSNode) : UInt8*
  fun ts_node_string(node : TSNode) : UInt8*
  fun ts_node_start_byte(node : TSNode) : UInt32
  fun ts_node_end_byte(node : TSNode) : UInt32
  fun ts_node_start_point(node : TSNode) : TSPoint
  fun ts_node_end_point(node : TSNode) : TSPoint
  fun ts_node_is_null(node : TSNode) : Bool
  fun ts_node_is_named(node : TSNode) : Bool
  fun ts_node_is_missing(node : TSNode) : Bool
  fun ts_node_has_error(node : TSNode) : Bool
  fun ts_node_parent(node : TSNode) : TSNode
  fun ts_node_child_count(node : TSNode) : UInt32
  fun ts_node_child(node : TSNode, index : UInt32) : TSNode
  fun ts_node_named_child_count(node : TSNode) : UInt32
  fun ts_node_named_child(node : TSNode, index : UInt32) : TSNode
  fun ts_node_child_by_field_name(node : TSNode, name : UInt8*, length : UInt32) : TSNode
  fun ts_node_descendant_for_byte_range(node : TSNode, start : UInt32, finish : UInt32) : TSNode

  fun tree_sitter_algol68 : Void*
end

module Algol68LS::TreeSitter
  class Parser
    def initialize
      @parser = LibTreeSitter.ts_parser_new
      unless LibTreeSitter.ts_parser_set_language(@parser, LibTreeSitter.tree_sitter_algol68)
        raise "tree-sitter rejected the Algol 68 grammar (ABI mismatch?)"
      end
    end

    def parse(source : String) : Tree
      raw = LibTreeSitter.ts_parser_parse_string(@parser, nil, source.to_unsafe, source.bytesize.to_u32)
      Tree.new(raw, source)
    end

    def finalize
      LibTreeSitter.ts_parser_delete(@parser)
    end
  end

  class Tree
    getter source : String

    def initialize(@raw : Void*, @source : String)
    end

    def root : Node
      Node.new(LibTreeSitter.ts_tree_root_node(@raw), self)
    end

    def finalize
      LibTreeSitter.ts_tree_delete(@raw)
    end
  end

  # A node keeps a reference to its tree so the tree outlives it.
  struct Node
    getter raw : LibTreeSitter::TSNode

    def initialize(@raw : LibTreeSitter::TSNode, @tree : Tree)
    end

    def type : String
      String.new(LibTreeSitter.ts_node_type(@raw))
    end

    def null? : Bool
      LibTreeSitter.ts_node_is_null(@raw)
    end

    def named? : Bool
      LibTreeSitter.ts_node_is_named(@raw)
    end

    def missing? : Bool
      LibTreeSitter.ts_node_is_missing(@raw)
    end

    def error? : Bool
      type == "ERROR"
    end

    def has_error? : Bool
      LibTreeSitter.ts_node_has_error(@raw)
    end

    def start_byte : Int32
      LibTreeSitter.ts_node_start_byte(@raw).to_i
    end

    def end_byte : Int32
      LibTreeSitter.ts_node_end_byte(@raw).to_i
    end

    def start_point : {Int32, Int32}
      p = LibTreeSitter.ts_node_start_point(@raw)
      {p.row.to_i, p.column.to_i}
    end

    def end_point : {Int32, Int32}
      p = LibTreeSitter.ts_node_end_point(@raw)
      {p.row.to_i, p.column.to_i}
    end

    def text : String
      @tree.source.byte_slice(start_byte, end_byte - start_byte)
    end

    def parent : Node?
      wrap(LibTreeSitter.ts_node_parent(@raw))
    end

    def children : Array(Node)
      Array(Node).new(LibTreeSitter.ts_node_child_count(@raw)) do |i|
        Node.new(LibTreeSitter.ts_node_child(@raw, i), @tree)
      end
    end

    def named_children : Array(Node)
      Array(Node).new(LibTreeSitter.ts_node_named_child_count(@raw)) do |i|
        Node.new(LibTreeSitter.ts_node_named_child(@raw, i), @tree)
      end
    end

    def field(name : String) : Node?
      wrap(LibTreeSitter.ts_node_child_by_field_name(@raw, name.to_unsafe, name.bytesize.to_u32))
    end

    # The smallest node spanning the byte range.
    def descendant_for(start : Int32, finish : Int32 = start) : Node
      Node.new(LibTreeSitter.ts_node_descendant_for_byte_range(@raw, start.to_u32, finish.to_u32), @tree)
    end

    def ancestors(&)
      node = parent
      while node
        yield node
        node = node.parent
      end
    end

    def sexp : String
      ptr = LibTreeSitter.ts_node_string(@raw)
      String.new(ptr).tap { LibC.free(ptr.as(Void*)) }
    end

    private def wrap(raw : LibTreeSitter::TSNode) : Node?
      LibTreeSitter.ts_node_is_null(raw) ? nil : Node.new(raw, @tree)
    end
  end
end
