# algol68-helix-lsp

Algol 68 support for the [Helix](https://helix-editor.com) editor, targeting the
**SUPPER stropping** regime used by the GNU Algol 68 compiler (`ga68`, GCC 16+).

Helix does all highlighting, indentation and text-object selection through
tree-sitter, so the core of this project is a tree-sitter grammar plus Helix
query files, with an optional language server (`algol68-ls`, Crystal) on top.

## Ground rules

- **Branch:** all work lives on the `claude/…` development branch. It is not
  going to be merged to `main`; do not open PRs against `main`.
- **Provenance:** language facts (reserved words, denotation syntax, comment and
  pragmat forms, clause structure) come from the language definition itself:
  the GNU `ga68` manual (https://gcc.gnu.org/onlinedocs/ga68/), the ga68
  compiler sources (`gcc/algol68/` in GCC; the scanner and keyword table are
  the final word when they disagree with the manual) and the Revised Report on
  Algol 68. Existing editor modes for other editors may be consulted
  only to sanity-check behaviour. Never copy their code, regexes, comments or
  structure, and do not name or credit their authors in this repo. Write
  everything from scratch in our own words.
- **License:** GPL-3.0-or-later (see `LICENSE`).

## Layout

```
tree-sitter-algol68/      tree-sitter grammar (self-contained, could be published alone)
  grammar.js              grammar definition
  src/scanner.c           external scanner: comments, pragmats, strings, bold words, implicit end
  src/parser.c …          GENERATED; committed so Helix can build it with only a C compiler
  test/corpus/*.txt       tree-sitter corpus tests
  examples/*.a68          sample programs (written fresh)
helix/
  languages.toml          snippet to merge into ~/.config/helix/languages.toml
  queries/algol68/*.scm   highlights / indents / textobjects / rainbows queries
guide/                    "Learning Algol 68 with ga68" (mdBook)
  src/*.md                chapters; SUMMARY.md is the table of contents
  check-examples.py       compiles/runs every example (ga68, cc, python3) and compares output
  assets/algol68-highlight.js   Algol 68 language for mdBook's bundled highlight.js 10
algol68-ls/               language server (Crystal, no shard dependencies)
  Makefile                compiles vendor/ + ../tree-sitter-algol68/src into build/libalgol68ts.a, then the binary
  src/main.cr             entry point (hand-rolled args; OptionParser would link libpcre2)
  src/algol68_ls/
    transport.cr          JSON-RPC over stdio with Content-Length framing
    server.cr             dispatch, document store, initialize/completion handlers
    document.cr           text, parse tree, LSP position <-> byte offset (utf-8/16/32)
    context.cr            comment/string/pragmat region + word prefix at the cursor (raw-text scan)
    completion.cr         snippets, keywords, modes, prelude names and operators
    diagnostics.cr        runs ga68 -fsyntax-only, converts its SARIF output to LSP diagnostics
    modules.cr            compiles accessed modules from their sources into a cache for diagnostics
    analysis.cr           scope-aware modes of identifiers and fields of structure modes
    selections.cr         `record.` field completion, reversed-selection hints/quick fixes, hover
    symbols.cr            textDocument/documentSymbol outline
    tree_sitter.cr        minimal FFI binding to the tree-sitter runtime + grammar
  spec/                   crystal spec (unit + in-memory protocol round trips)
  vendor/tree-sitter/     tree-sitter C runtime v0.25.10 (lib/ only, no wasm), MIT
```

## Commands

Run from `tree-sitter-algol68/` (tree-sitter CLI 0.25.x):

```bash
tree-sitter generate --abi 14   # ABI 14 keeps the parser loadable by older Helix releases
tree-sitter test
tree-sitter parse examples/*.a68 --quiet   # should report no ERROR/MISSING nodes
```

**Real-world check against GCC's testsuite** (should stay at 100%): fetch only
the Algol 68 directories, then parse every SUPPER test that is expected to
compile (UPPER-stropped tests and tests with expected errors are skipped):

```bash
git clone --depth 1 --filter=blob:none --sparse https://github.com/gcc-mirror/gcc.git gcc
git -C gcc sparse-checkout set gcc/algol68 gcc/testsuite/algol68
grep -rL 'stropping=upper\|dg-error\|dg-warning\|dg-excess' gcc/gcc/testsuite/algol68 --include=*.a68 > supper.txt
tree-sitter parse --paths supper.txt --quiet --stat
```

Always regenerate and commit `src/` after editing `grammar.js`.

Language server, from `algol68-ls/` (Crystal ≥ 1.12; developed with 1.22):

```bash
make            # debug build -> bin/algol68-ls
make spec       # run the specs
make release    # optimised build; `make install` puts it in ~/.local/bin
```

The server links the grammar's generated `parser.c`/`scanner.c` directly, so
after regenerating the grammar run `make clean && make` here too.

Guide, from the repository root (needs ga68, a C compiler and python3):

```bash
GA68=/path/to/ga68 guide/check-examples.py          # every chapter; must report 0 failed
mdbook build guide                                  # or `mdbook serve guide`
```

## Guide conventions

- Code blocks: ```` ```algol68 ```` is a complete program (compiled; run when
  a ```` ```text,output ```` block follows), ```` ```algol68,fragment ```` is
  wrapped in `begin … end` and syntax-checked, ```` ```algol68,error ```` must
  fail to compile, `,nocheck` skips a block, ```` ```console,nocheck ```` is
  a terminal session.
- Example layout: Algol 68 program, then its ```` ```text,output ````, then
  the comparisons collapsed in `<details class="compare">` with
  `<summary>C and Python equivalents</summary>` (blank lines around the
  fences inside it). The checker groups an output with the Algol 68 block(s)
  before it and the C/Python blocks after it, until the next Algol 68 block,
  heading or output; all must print the same output.
- `assets/code-labels.js` labels blocks by class (Algol 68, "does not
  compile", fragment, C, Python, Output, Terminal); `assets/guide.css` styles
  the labels and the `details.compare` sections with mdBook theme variables.
  Multi-file module examples and stdin/argv examples are `nocheck` and were
  verified by hand; re-verify them when editing.
- Every claim about ga68 behaviour or error wording in the guide was checked
  against the compiler; keep it that way (quote messages exactly).
- Write for programmers new to Algol 68: explain, compare with C and Python,
  and translate Algol 68 vocabulary (mode, unit, name, …).
- Don't name third-party authors (see Provenance).
- Facts the guide relies on that surprised us: `real` is single precision
  (`long real` is double); `%` is integer division and `MOD` is never
  negative; `AND`/`OR` don't short-circuit (`andth`/`orel` do); `-2 ** 2` = 4
  and `**` groups left; `"x"` is a `char`; slices renumber from 1; `fixed` with
  width 0 drops the leading zero and positive widths add `+`; `word`, `empty`,
  `at`, `is`, `in`, `out`, `by`, `go`, `def`, `egg`, `nest`, `file` are
  reserved; `string_to_real` follows the Revised Report's internal format
  (a mandatory leading sign, `^` before a signed exponent: `"+1.5^+2"`;
  `"3.14"` reads as -.14) and ignores the exponent (`expart = tmp` should be
  `:=` in libga68's standard.a68.in; GCC PR 128380); `string_to_int` isn't public in the ga68
  build used; `fixed (x, 0, n)` hangs for `real` x above max_int (it compares
  with the int power `10 ** length`, which wraps; `long real` is fine; PR 128382);
  postludes never run (the postlude's sentinel is incremented where the
  comment says decrease; a POSTDECREMENT fix was verified; not filed as of
  2026-12-13); `SET`/`CLEAR`/`TEST` number bits from the
  least significant, starting at 0, while `ELEM` counts from the most
  significant, starting at 1; plain `ELEMS` on a 2-D row gives only the first
  dimension (as the ga68 manual documents); `LEVEL`, sema `UP`/`DOWN` and `compl ** int` aren't implemented
  ("no lowering routine"). A module that publishes a
  mode which is or contains a row (`flex [1:0] int`, or a struct with a row
  field) makes ga68 crash (internal compiler error in `fill_in_buffer`) when
  the accessing program declares a variable of that mode (PR 127972: bounds
  of publicized modes "still to be implemented"); workarounds are a
  `pub proc new_x = ref X: heap X` factory or `[[include]]` (documented in
  modules.md and gotchas.md).

## Design notes

- **Implicit end at EOF.** The external scanner emits a zero-width
  `_implicit_end` token only at end of file, accepted wherever `end`, `)`, `fi`,
  `esac`, `od` or `fed` may close a clause. Without it, half-typed code
  (`begin⏎`) parses as one ERROR node and Helix's indent queries never match.
  The cost is that an unclosed clause at EOF is not flagged by the grammar.
- **One rule for identity and variable declarations** (`variable_declaration`):
  they differ only in `=` vs `:=`.
- **Formula precedence is flat.** User `prio` declarations can't be known while
  parsing, so all dyadic operators share one left-associative level. Monadic
  binds tighter.
- **Bold words get their role from position.** Spelling never says whether a
  bold word is a mode or an operator (`NP` can be a mode, `Abs` an operator;
  ga68 upper-cases every bold word). The scanner reads the whole word,
  normalises it like ga68 does, and reports standard-prelude operators
  (`PRELUDE_OPERATORS` in scanner.c, taken from ga68's prelude) as
  `_prelude_operator`; every other bold word is `_bold_tag`, which becomes a
  `mode_indication`, `operator_indication` or `module_indication` according
  to where it appears. For `Thing x` at the start of a phrase (declaration or
  monadic formula?) the declaration wins via dynamic precedence.
- **Conflicts** are only declared where the next token genuinely decides:
  `( Mode x` + `)` (routine parameters / declaration / conformity
  specification), bold word role, and comma-joined declarations (`mode A = int,
  B = real, proc f = …` may mix kinds).
- **Helix (25.07+, including helix-git) uses the LAST matching pattern** in
  `highlights.scm`, like its own bundled queries: generic catch-alls such as
  `(identifier) @variable` go first, specific patterns (calls, definitions,
  labels) after them. Older Helix used the first match; we target 25.07+.
- **Rainbow brackets** (`rainbows.scm`, Helix newer than 25.07): every
  bracketing clause is a `@rainbow.scope`, and its keywords (`begin`/`end`,
  `if`/`then`/`else`/`fi`, `case`/`in`/`out`/`esac`, loop headers + `do`/`od`,
  `def`/`postlude`/`fed`, brief `|`/`|:`) are `@rainbow.bracket`s captured only
  inside their own clause, so `go to`'s `to` stays plain.
- **Keywords are not strictly reserved by the parser.** When a keyword is not
  valid at a position, tree-sitter's keyword extraction falls back to reading
  it as an identifier (`x := end` parses). True reserved words need
  tree-sitter's `reserved` feature, which requires ABI 15 and would break
  older Helix releases; real errors come from ga68 diagnostics instead.

### Language server

- **No shards.** `elbywan/crystal-lsp` hard-codes its method table (no
  `textDocument/codeAction`), and the Crystal tree-sitter shards link a
  system libtree-sitter and dlopen grammars. Instead: a small JSON-RPC layer
  on stdlib `JSON`, and an FFI binding to a vendored tree-sitter runtime, so
  the result is one executable depending only on libc/libgcc. Keep it free of
  `Regex` (and OptionParser) so it doesn't pick up libpcre2.
- **Full document sync**; every change reparses the whole text (fast enough).
- **Position encoding**: utf-8 when the client offers it (Helix does), else
  utf-16.
- **Cursor context is scanned from raw text**, not the tree, because
  completion happens on half-typed code. An unclosed string ends at the end of
  the line so it doesn't swallow the rest of the file; comments do nest and
  span lines.
- **Snippets** use `\t` for one indentation level; Helix re-indents
  multi-line snippets to the surrounding code (verified in Helix 25.07).
  Block openers sort the snippet above the plain keyword; `to`/`do`/`while`
  sort the plain keyword first, since they also appear inside loop headers.
- **Prelude names** in `completion.cr` come from ga68's
  `a68-parser-prelude.cc` and libga68's `standard.a68.in` / `posix.a68`, and
  each one has been confirmed by compiling a program that uses it. ga68 has
  **no `print`, `read`, `put` or `get`** (in the prelude source those are only
  prefixes in a macro); programs write with `puts`, formatting numbers with
  `whole (i, width)` / `fixed (r, width, decimals)`.
- **Diagnostics** run on didOpen/didSave only (ga68 needs the file on disk:
  includes and module access resolve relative to it), in a fiber, from the
  file's directory with `-I <dir>`. Output is
  `-fdiagnostics-format=sarif-stderr`. Results for a stale document version
  are dropped. If ga68 can't be run, one `window/showMessage` warning is sent
  and diagnostics stay off. Config arrives as `initializationOptions`
  (`ga68`, `ga68Args`), i.e. Helix's `config = { … }`.
- **Modules for diagnostics** (`modules.cr`). ga68 never compiles a module
  source itself: `access Utils` needs `utils.o` (or `.m68`/`libutils.a`/
  `.so`) in an -I directory, named by the module in lower case without
  underscores (`StringUtils` -> `stringutils`, so `string_utils.o` is NOT
  found). Before each check the server indexes the `.a68` files in the
  file's directory and in `-I` dirs from `ga68Args` by the modules they
  define (tree-sitter, cached by mtime), compiles accessed modules with
  `ga68 -c`, dependencies first, into a cache directory and passes it first
  with -I. The `moduleCache` setting picks it: `"user"` (default,
  `$XDG_CACHE_HOME/algol68-ls/modules/<hash of dir>/`), `"local"`
  (`.algol68-ls/` next to the file) or `"off"` (never compile). Each object
  has a `.stamp` with the exact mtime (ns) and size of its source and of its
  dependencies' objects; any difference rebuilds, so sources restored with
  older timestamps are caught. A module that fails to compile leaves no
  object, so the user sees "cannot find module" and the real errors when
  opening that file. Auto-building runs the full compiler on files the user
  didn't open; the intended long-term replacement is a compile-commands file
  written by the user's build (see roadmap).
- **Analysis** (`analysis.cr`) is deliberately approximate: it records the
  declarer of every identifier (variable/identity declarations, parameters,
  conformity specifications) with its range, and the declarer of every mode
  indication. Lookup follows Algol 68 scoping: visible throughout the
  declaring range, innermost wins. `resolve` follows mode indications and
  dereferences `ref`. Tags compare without underscores, bold words
  upper-cased, as ga68 does. It does not type expressions (slices, calls,
  formulas), so chains must end in a plain identifier.
- **Selections** (`x'y'z` ≡ `x of y of z`). Field completion triggers on `.`,
  which has no meaning in Algol 68 code. The text is re-parsed with the `.`
  blanked out, and the item's textEdit replaces `record.` with
  `field'record` (filterText `record.field`, so Helix keeps filtering while
  the field is typed). The reversed-selection hint fires only when a chain
  fails to resolve **and** its reverse resolves, so unknown names never
  trigger it; it was checked against all of GCC's SUPPER tests (no hits).
  Compiler diagnostics are stored per document and republished together with
  these hints, so neither overwrites the other.
- **SARIF columns are display columns**: GCC expands tabs to multiples of 8
  (ignoring `-ftabstop`) and counts wide characters as 2. Text output's
  `-fdiagnostics-column-unit=byte` has no effect on SARIF.
  `Document#offset_for_display_column` undoes this. ga68 also measures tags
  without their stropping underscores, so ranges ending mid-word are extended
  to the end of the word.

## Testing in a real Helix

Helix 25.07+ can be tried in the container with a throwaway config:
`XDG_CONFIG_HOME=<tmp> HELIX_RUNTIME=<release>/runtime`, a `languages.toml`
whose grammar source is `{ path = "<repo>/tree-sitter-algol68" }`, plus
`use-grammars = { only = ["algol68"] }`. Create
`<tmp>/helix/runtime/grammars/` before `hx --grammar build` (the build doesn't
create it), and symlink `helix/queries/algol68` into
`<tmp>/helix/runtime/queries/`. Drive `hx` in tmux with `send-keys` to check
indentation (escape `;` as `\;` for tmux).

**ga68 for testing.** Ubuntu 24.04 has no GCC 16, so build the C and Algol 68
front ends from a shallow GCC clone (about 45 minutes with 4 cores; needs
`libgmp-dev libmpfr-dev libmpc-dev flex bison`):

```bash
git clone --depth 1 https://github.com/gcc-mirror/gcc.git gcc-full
mkdir gcc-build && cd gcc-build
../gcc-full/configure --prefix=$PWD/../ga68 --enable-languages=c,algol68 \
  --disable-bootstrap --disable-multilib --disable-libsanitizer --disable-werror
make -j4 && make install
```

Then `GA68=<prefix>/bin/ga68 make spec` also runs the live compiler spec, and
running a compiled program needs `LD_LIBRARY_PATH=<prefix>/lib64`. The
programs in `tree-sitter-algol68/examples/` all pass `ga68 -fsyntax-only`
(`report.a68` after compiling `modules.a68`); keep it that way. To try the language server, add
`language-servers = ["algol68-ls"]` and a `[language-server.algol68-ls]`
section pointing at `algol68-ls/bin/algol68-ls`. In the completion menu, Tab
selects the first item and Enter accepts it.

## SUPPER stropping conventions the grammar relies on

- Reserved words are lowercase (`begin`, `if`, `proc`, `mode`, …), taken from
  ga68's keyword table (`a68-parser-keywords.cc`). GNU additions: `andth`,
  `orel`, `access`, `def`, `postlude`, `fed`, `module`, `pub`, `nest`, `egg`,
  `assert`, `word`. A word with an underscore next to a taggle is never a
  keyword (`begin_` is an identifier).
- Identifiers (tags) are lowercase letters and digits; underscores are allowed
  between taggles and are not significant (`foo_bar` ≡ `foobar`).
- Bold tags (mode, operator and module indications) start with an uppercase
  letter; the rest may be any mix of letters and digits. ga68 upper-cases them,
  so `Abs` ≡ `ABS`.
- **Standard-prelude operators are bold tags**, not reserved words: `ABS x`,
  `UPB a`, `x MOD y`, `NOT ok`, `DOWN sema` (or `Abs`, `Upb`, …). A lowercase
  `abs` is an ordinary identifier. (The manual's lowercase bold in operator
  tables is typesetting, not SUPPER spelling.)
- `word` is a sizety like `long`/`short`: `word bits`, `word 16rff`.
- `nest "name"` / `nest C "name"` is a formal hole (foreign routine);
  `assert (…)` takes an enclosed clause.
- Comments: SUPPER has **only** `{ … }`, which nests. (`co`, `comment`, `#` and
  `note` are UPPER-only.)
- Pragmats: SUPPER has **only** `[[ … ]]` (not nestable), e.g.
  `[[include "file.a68"]]`, `[[access Foo in "foo.a68"]]`. `pr`/`pragmat` are
  UPPER-only, despite the manual's examples.
- Denotations: reals `3.14`, `.5`, `1.e5`, `2.5e-3` (exponent `e`/`E` only);
  bits `2r`, `4r`, `8r`, `16r`, plus GNU `10r`. Hex digits are lowercase.
  Blanks may follow the `r`, and may separate digits except for radix 16.
- Strings: `""` is a literal quote. String breaks are `''`, `'n`, `'f`, `'r`, `'t`
  and `'(u1234, U0001F600)`.
- `'` outside strings is brief selection, read like `of`: `x'p` ≡ `x of p`,
  `x'y'z` ≡ `x of y of z`.
- Operator symbols: a monad `% ^ & + - ~ ! ?` or nomad `> < / = *`, optionally
  followed by a nomad, optionally followed by `:=` or `=:`.

## Roadmap

1. **Phase 1 (done):** grammar + `highlights.scm`, `indents.scm`,
   `textobjects.scm`, `languages.toml`, README install steps.
2. **Phase 2:** `algol68-ls` in Crystal.
   - ✅ Snippet completions for block openers (`begin`→`end`, `if`→`fi`,
     `case`→`esac`, loops→`od`, `proc`/`op`, `module`→`fed`) plus a one-line
     brief `(c | a | b)` variant; none inside comments or strings.
   - ✅ Keyword, standard mode, prelude identifier and operator completion.
   - ✅ Diagnostics via `ga68 -fsyntax-only` (on open and save); accessed
     modules are compiled from source into a cache first.
   - ✅ Document symbols.
   - ✅ Field completion with `.`: `bolts.` offers `qty'bolts`, `name'bolts`
     and rewrites the text; nested records chain (`centre'c.` → `x'centre'c`).
   - ✅ Backwards-selection hint: when `z'y'x` does not resolve but `x'y'z`
     does, a warning with a quick fix.
   - ✅ Hover on selections (plain reading and mode), variables and modes.
   - Later, with the planned build tool: a compile-commands file (like
     clangd's `compile_commands.json`: per source, the ga68 command the build
     uses) so diagnostics use the user's own build flags and objects, and
     automatic module building can default to off.
   - Ideas: go-to-definition (the analysis already knows declarations), a
     hint for comparing a `ref ref` variable with `nil` (needs a cast:
     `ref Node (cur) isnt nil`), signature help for prelude procedures.
3. ✅ Guide (`guide/`): 16 chapters plus a quick reference and a standard
   operator/procedure reference, every example checked against ga68.
4. Maybe later: UPPER stropping as a separate `algol68-upper` language.
