require "json"
require "./context"

module Algol68LS
  module Completion
    # LSP CompletionItemKind values used here.
    KIND_FUNCTION = 3
    KIND_VARIABLE = 6
    KIND_KEYWORD  = 14
    KIND_SNIPPET  = 15
    KIND_CONSTANT = 21
    KIND_STRUCT   = 22
    KIND_OPERATOR = 24

    record Snippet,
      label : String,   # what the menu shows
      trigger : String, # the word that brings it up
      body : String,    # LSP snippet syntax; "\t" is one indentation level
      detail : String,
      first : Bool = true # list it above the plain keyword?

    # Block openers expand to the whole clause, so the closing keyword is
    # never forgotten. Bodies use one tab per indentation level and Helix
    # converts it to the configured indent.
    SNIPPETS = [
      Snippet.new("begin … end", "begin", "begin\n\t$0\nend", "Closed clause"),
      Snippet.new("if … fi", "if", "if ${1:condition} then\n\t$0\nfi", "Conditional clause"),
      Snippet.new("if … else … fi", "if", "if ${1:condition} then\n\t$2\nelse\n\t$0\nfi", "Conditional clause with else"),
      Snippet.new("if … elif … fi", "if", "if ${1:condition} then\n\t$2\nelif ${3:condition} then\n\t$4\nelse\n\t$0\nfi", "Conditional clause with elif"),
      Snippet.new("( … | … | … )", "if", "(${1:condition} | ${2:then} | ${0:else})", "Brief conditional, on one line"),
      Snippet.new("case … esac", "case", "case ${1:value} in\n\t$0\nesac", "Case clause"),
      Snippet.new("case … out … esac", "case", "case ${1:value} in\n\t$2\nout\n\t$0\nesac", "Case clause with out"),
      Snippet.new("case … (Mode x): … esac", "case", "case ${1:united} in\n\t(${2:int} ${3:i}): $4,\n\t(${5:string} ${6:s}): $0\nesac", "Conformity clause"),
      Snippet.new("for … do … od", "for", "for ${1:i} from ${2:1} to ${3:n} do\n\t$0\nod", "Counting loop"),
      Snippet.new("to … do … od", "to", "to ${1:n} do\n\t$0\nod", "Repeat n times", first: false),
      Snippet.new("while … do … od", "while", "while ${1:condition} do\n\t$0\nod", "While loop", first: false),
      Snippet.new("do … od", "do", "do\n\t$0\nod", "Endless loop", first: false),
      Snippet.new("proc … = (…) …: begin … end", "proc", "proc ${1:name} = (${2:int x}) ${3:void}:\nbegin\n\t$0\nend", "Procedure declaration"),
      Snippet.new("proc … = …: unit", "proc", "proc ${1:name} = (${2:int x}) ${3:int}:\n\t$0", "Procedure with a one-unit body"),
      Snippet.new("op … = (…) …: …", "op", "op ${1:NAME} = (${2:int a, b}) ${3:int}:\n\t$0", "Operator declaration"),
      Snippet.new("prio … = …", "prio", "prio ${1:NAME} = ${0:5}", "Operator priority (1–9)"),
      Snippet.new("mode … = struct (…)", "mode", "mode ${1:Name} = struct (${0:int field})", "Structure mode"),
      Snippet.new("mode … = union (…)", "mode", "mode ${1:Name} = union (${0:int, string})", "Union mode"),
      Snippet.new("module … = def … fed", "module", "module ${1:Name} =\ndef\n\t$0\nfed", "Definition module"),
      Snippet.new("module … = def … postlude … fed", "module", "module ${1:Name} =\ndef\n\t$2\npostlude\n\t$0\nfed", "Definition module with postlude"),
      Snippet.new("access … ( … )", "access", "access ${1:Module} (\n\t$0\n)", "Access clause"),
      Snippet.new("par ( … )", "par", "par (\n\t$0\n)", "Parallel clause"),
    ]

    # Reserved words of ga68 in SUPPER stropping (its keyword table).
    KEYWORDS = %w(
      begin end if then elif else fi case in ouse out esac
      for from by to while do od goto go exit par
      mode op prio proc struct union ref flex long short word loc heap
      of at is isnt andth orel
      module def postlude fed access pub nest assert egg
    )

    CONSTANTS = %w(true false nil skip empty)

    STD_MODES = %w(int real bool char string bits bytes compl void sema file channel)

    # Standard-prelude operators (bold tags in SUPPER).
    PRELUDE_OPERATORS = %w(
      ABS AND ARG BIN CLEAR CONJ DIVAB DOWN ELEM ELEMS ENTIER EQ FLOOR GE GT I IM
      LE LENG LEVEL LT LWB MINUSAB MOD MODAB NE NOT ODD OR OVER OVERAB PLUSAB
      PLUSTO RE REPR ROUND SET SHL SHORTEN SHR SIGN TEST TIMESAB UP UPB WORDEN XOR
    )

    # Identifiers from ga68's standard prelude and its Standard and POSIX
    # modules (those most commonly needed; `long`/`short` variants omitted).
    PRELUDE_IDENTIFIERS = %w(
      print put get read puts gets putchar getchar fputs fgets fputc fgetc
      whole fixed float int_width real_width exp_width
      fopen fcreate fclose fsize lseek fconnect perror strerror errno getenv
      argc argv posix_exit stdin stdout stderr
      pi sqrt exp ln log sin cos tan arcsin arccos arctan
      random next_random first_random
      max_int min_int max_real min_real small_real max_bits max_abs_char
      infinity minus_infinity blank flip flop null_character error_char eof_char
      bits_pack bytes_pack char_in_string
    )

    def self.items(context : CursorContext, edit_range) : Array(JSON::Any)
      return [] of JSON::Any unless context.code?

      items = [] of JSON::Any
      bold = context.prefix[0]?.try(&.ascii_uppercase?) || false

      if bold
        PRELUDE_OPERATORS.each do |name|
          items << item(name, KIND_OPERATOR, "standard operator", edit_range, sort: "2")
        end
        return items
      end

      SNIPPETS.each do |s|
        items << JSON.parse({
          label:            s.label,
          kind:             KIND_SNIPPET,
          detail:           s.detail,
          filterText:       s.trigger,
          sortText:         "#{s.first ? "0" : "1"}#{s.trigger}",
          insertTextFormat: 2,
          textEdit:         {range: edit_range, newText: s.body},
        }.to_json)
      end
      KEYWORDS.each { |w| items << item(w, KIND_KEYWORD, "keyword", edit_range, sort: "0#{w}~") }
      STD_MODES.each { |w| items << item(w, KIND_STRUCT, "standard mode", edit_range, sort: "1") }
      CONSTANTS.each { |w| items << item(w, KIND_CONSTANT, "constant", edit_range, sort: "1") }
      PRELUDE_IDENTIFIERS.each { |w| items << item(w, KIND_FUNCTION, "standard prelude", edit_range, sort: "2") }
      items
    end

    private def self.item(label, kind, detail, edit_range, sort) : JSON::Any
      JSON.parse({
        label:    label,
        kind:     kind,
        detail:   detail,
        sortText: "#{sort}#{label}",
        textEdit: {range: edit_range, newText: label},
      }.to_json)
    end
  end
end
