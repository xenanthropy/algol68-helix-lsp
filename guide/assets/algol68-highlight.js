// Algol 68 (SUPPER stropping, GNU ga68) syntax highlighting for the guide.
//
// mdBook bundles highlight.js 10, which has no Algol 68 support. mdBook
// highlights code blocks before running additional scripts, so this file
// registers the language and then re-highlights the Algol 68 blocks.

(function () {
  "use strict";
  if (typeof hljs === "undefined") return;

  // Standard-prelude operators: bold words, written in any capitalisation.
  var PRELUDE_OPERATORS = [
    "ABS", "AND", "ARG", "BIN", "CLEAR", "CONJ", "DIVAB", "DOWN", "ELEM",
    "ELEMS", "ENTIER", "EQ", "FLOOR", "GE", "GT", "IM", "LE", "LENG", "LEVEL",
    "LT", "LWB", "MINUSAB", "MOD", "MODAB", "NE", "NOT", "ODD", "OR", "OVER",
    "OVERAB", "PLUSAB", "PLUSTO", "RE", "REPR", "ROUND", "SET", "SHL",
    "SHORTEN", "SHR", "SIGN", "TEST", "TIMESAB", "UP", "UPB", "WORDEN", "XOR"
  ];

  hljs.registerLanguage("algol68", function (hljs) {
    var ESCAPE = { className: "symbol", begin: /""|'[nfrt']|'\([^)]*\)/ };
    return {
      name: "Algol 68",
      aliases: ["a68"],
      case_insensitive: false,
      keywords: {
        // Tags are lowercase letters, digits and underscores, so `max_int`
        // is one word and `begin_` is not a keyword.
        $pattern: /[a-z][a-z0-9_]*/,
        keyword:
          "begin end if then elif else fi case in ouse out esac for from by " +
          "to while do od goto go exit par mode op prio proc struct union " +
          "ref flex long short word loc heap of at is isnt andth orel " +
          "module def postlude fed access pub nest assert egg",
        literal: "true false nil skip empty",
        type: "int real bool char string bits bytes compl void sema file channel",
        built_in:
          "puts gets putchar getchar fputs fgets fputc fgetc whole fixed float " +
          "fopen fcreate fclose fsize lseek fconnect perror strerror errno " +
          "getenv argc argv posix_exit stdin stdout stderr pi sqrt exp ln log " +
          "sin cos tan arcsin arccos arctan random next_random max_int min_int " +
          "max_real min_real small_real max_bits bits_width infinity " +
          "minus_infinity blank char_in_string"
      },
      contains: [
        // { comments } nest.
        hljs.COMMENT(/\{/, /\}/, { contains: ["self"] }),
        { className: "meta", begin: /\[\[/, end: /\]\]/ },
        { className: "string", begin: /"/, end: /"/, contains: [ESCAPE] },
        // Bits before plain numbers: 16rff, 2r1010, 8r 777.
        { className: "number", begin: /\b(?:2|4|8|10|16)r ?[0-9a-f]+/ },
        { className: "number", begin: /\b\d+\.\d*(?:[eE][+-]?\d+)?|\.\d+(?:[eE][+-]?\d+)?|\b\d+(?:[eE][+-]?\d+)?/ },
        // Bold words: standard operators, then other modes/operators/modules.
        // A bold word starts with a capital; the rest may be in either case
        // (`Abs` is `ABS`), but lowercase `abs` is an ordinary identifier.
        {
          className: "built_in",
          begin: new RegExp("\\b(?:" + PRELUDE_OPERATORS.map(function (name) {
            return name[0] + name.slice(1).replace(/[A-Z]/g, function (c) {
              return "[" + c + c.toLowerCase() + "]";
            });
          }).join("|") + ")\\b"),
          relevance: 0
        },
        { className: "type", begin: /\b[A-Z][A-Za-z0-9_]*\b/, relevance: 0 }
      ]
    };
  });

  document.querySelectorAll("code.language-algol68").forEach(function (block) {
    block.textContent = block.textContent; // drop the earlier, generic pass
    hljs.highlightBlock(block);
    block.classList.add("hljs");
  });
})();
