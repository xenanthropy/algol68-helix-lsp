require "./tree_sitter"
require "./analysis"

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
    @analysis : Analysis?

    def initialize(@uri : String, @text : String, @version : Int64, @parser : TreeSitter::Parser)
      @tree = @parser.parse(@text)
      @line_starts = compute_line_starts(@text)
      @analysis = nil
    end

    def update(text : String, version : Int64) : Nil
      @text = text
      @version = version
      @tree = @parser.parse(@text)
      @line_starts = compute_line_starts(@text)
      @analysis = nil
    end

    def analysis : Analysis
      @analysis ||= Analysis.new(@tree.root)
    end

    # An LSP range for a byte span.
    def range(start : Int32, finish : Int32, encoding : PositionEncoding)
      s = position_at(start, encoding)
      e = position_at(finish, encoding)
      {start: {line: s[0], character: s[1]}, end: {line: e[0], character: e[1]}}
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

    # Byte offset of a 1-based display column (as GCC's SARIF output reports
    # them) on a 0-based line. A tab advances to the next multiple of 8 (GCC
    # always uses 8 there, whatever -ftabstop says); wide characters count as
    # two columns, combining marks as none.
    def offset_for_display_column(line : Int32, column : Int32) : Int32
      return @text.bytesize if line >= @line_starts.size
      start = @line_starts[line]
      finish = line + 1 < @line_starts.size ? @line_starts[line + 1] - 1 : @text.bytesize
      offset = start
      col = 0 # 0-based display column of the character at `offset`
      reader = Char::Reader.new(@text, start)
      while offset < finish && col < column - 1
        char = reader.current_char
        col = char == '\t' ? (col // 8 + 1) * 8 : col + Document.display_width(char)
        offset += char.bytesize
        reader.next_char
      end
      offset
    end

    # Whether the bytes on both sides of `offset` belong to one word.
    def inside_word?(offset : Int32) : Bool
      return false if offset <= 0 || offset >= @text.bytesize
      word_byte?(@text.byte_at(offset - 1)) && word_byte?(@text.byte_at(offset))
    end

    private def word_byte?(b : UInt8) : Bool
      b.unsafe_chr.ascii_alphanumeric? || b == '_'.ord
    end

    # The end of the word starting at `offset` (at least one character on).
    def end_of_word(offset : Int32) : Int32
      reader = Char::Reader.new(@text, offset.clamp(0, @text.bytesize))
      finish = offset
      while reader.has_next? && (reader.current_char.alphanumeric? || reader.current_char == '_')
        finish += reader.current_char.bytesize
        reader.next_char
      end
      finish == offset && offset < @text.bytesize ? offset + reader.current_char.bytesize : finish
    end

    # Approximates wcwidth(3): enough for the characters likely to appear in
    # Algol 68 source (CJK, Hangul, emoji, combining accents).
    def self.display_width(char : Char) : Int32
      c = char.ord
      return 0 if (0x0300..0x036F).includes?(c) || (0x200B..0x200F).includes?(c) || (0xFE00..0xFE0F).includes?(c)
      wide = (0x1100..0x115F).includes?(c) || (0x2E80..0x303E).includes?(c) ||
             (0x3041..0xA4CF).includes?(c) || (0xAC00..0xD7A3).includes?(c) ||
             (0xF900..0xFAFF).includes?(c) || (0xFE30..0xFE4F).includes?(c) ||
             (0xFF00..0xFF60).includes?(c) || (0xFFE0..0xFFE6).includes?(c) ||
             (0x1F300..0x1F64F).includes?(c) || (0x1F900..0x1F9FF).includes?(c) ||
             (0x20000..0x3FFFD).includes?(c)
      wide ? 2 : 1
    end

    private def compute_line_starts(text : String) : Array(Int32)
      starts = [0]
      text.each_byte.with_index { |b, i| starts << i + 1 if b == '\n'.ord }
      starts
    end
  end
end
