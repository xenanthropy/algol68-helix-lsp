module Algol68LS
  # What surrounds the cursor, worked out from the raw text rather than the
  # parse tree: completion is requested while code is half typed, which is
  # exactly when a tree is least reliable.
  struct CursorContext
    enum Region
      Code
      Comment # { ... }, nests
      String  # " ... "
      Pragmat # [[ ... ]]
    end

    getter region : Region
    # The word being typed (letters, digits, underscores) and where it starts.
    getter prefix : String
    getter prefix_start : Int32

    def initialize(@region, @prefix, @prefix_start)
    end

    def code? : Bool
      region.code?
    end

    def self.at(text : String, offset : Int32) : CursorContext
      offset = offset.clamp(0, text.bytesize)
      bytes = text.to_slice
      region = Region::Code
      depth = 0
      i = 0
      while i < offset
        b = bytes[i]
        case region
        in Region::Code
          if b == '{'.ord
            region = Region::Comment
            depth = 1
          elsif b == '"'.ord
            region = Region::String
          elsif b == '['.ord && i + 1 < offset && bytes[i + 1] == '['.ord
            region = Region::Pragmat
            i += 1
          end
        in Region::Comment
          if b == '{'.ord
            depth += 1
          elsif b == '}'.ord
            depth -= 1
            region = Region::Code if depth == 0
          end
        in Region::String
          # A string left unclosed while typing should not swallow the rest
          # of the file, so the region also ends at the end of the line.
          if b == '\n'.ord
            region = Region::Code
          elsif b == '"'.ord
            # `""` inside a string is a quote character, not the end.
            if i + 1 < bytes.size && bytes[i + 1] == '"'.ord && i + 1 < offset
              i += 1
            else
              region = Region::Code
            end
          end
        in Region::Pragmat
          if b == ']'.ord && i + 1 < offset && bytes[i + 1] == ']'.ord
            region = Region::Code
            i += 1
          end
        end
        i += 1
      end

      start = offset
      while start > 0 && word_byte?(bytes[start - 1])
        start -= 1
      end
      new(region, text.byte_slice(start, offset - start), start)
    end

    private def self.word_byte?(b : UInt8) : Bool
      b.unsafe_chr.ascii_alphanumeric? || b == '_'.ord
    end
  end
end
