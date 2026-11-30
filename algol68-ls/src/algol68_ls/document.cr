require "./tree_sitter"

module Algol68LS
  # How LSP positions count characters within a line.
  enum PositionEncoding
    UTF8
    UTF16
    UTF32

    def to_lsp : String
      case self
      in UTF8  then "utf-8"
      in UTF16 then "utf-16"
      in UTF32 then "utf-32"
      end
    end
  end

  # An open text document, its parse tree, and position conversions.
  class Document
    getter uri : String
    getter text : String
    getter version : Int64
    getter tree : TreeSitter::Tree
    @line_starts : Array(Int32)

    def initialize(@uri : String, @text : String, @version : Int64, @parser : TreeSitter::Parser)
      @tree = @parser.parse(@text)
      @line_starts = compute_line_starts(@text)
    end

    def update(text : String, version : Int64) : Nil
      @text = text
      @version = version
      @tree = @parser.parse(@text)
      @line_starts = compute_line_starts(@text)
    end

    # Converts an LSP position to a byte offset into `text`, clamped to the line.
    def offset_at(line : Int32, character : Int32, encoding : PositionEncoding) : Int32
      return @text.bytesize if line >= @line_starts.size
      start = @line_starts[line]
      finish = line + 1 < @line_starts.size ? @line_starts[line + 1] - 1 : @text.bytesize
      return Math.min(start + character, finish) if encoding.utf8?

      offset = start
      units = 0
      reader = Char::Reader.new(@text, start)
      while offset < finish && units < character
        char = reader.current_char
        units += encoding.utf16? && char.ord > 0xFFFF ? 2 : 1
        offset += char.bytesize
        reader.next_char
      end
      offset
    end

    # Converts a byte offset into an LSP position.
    def position_at(offset : Int32, encoding : PositionEncoding) : {Int32, Int32}
      offset = offset.clamp(0, @text.bytesize)
      line = (@line_starts.bsearch_index { |s| s > offset } || @line_starts.size) - 1
      start = @line_starts[line]
      return {line, offset - start} if encoding.utf8?

      units = 0
      @text.byte_slice(start, offset - start).each_char do |char|
        units += encoding.utf16? && char.ord > 0xFFFF ? 2 : 1
      end
      {line, units}
    end

    private def compute_line_starts(text : String) : Array(Int32)
      starts = [0]
      text.each_byte.with_index { |b, i| starts << i + 1 if b == '\n'.ord }
      starts
    end
  end
end
