# algol68-helix-lsp

Algol 68 support for the [Helix](https://helix-editor.com) editor, targeting the
**SUPPER stropping** regime used by the GNU Algol 68 compiler (`ga68`, GCC 16+).

Helix does all highlighting, indentation and text-object selection through
tree-sitter, so the core of this project is a tree-sitter grammar plus Helix
query files. A small language server comes later.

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
  queries/algol68/*.scm   highlights / indents / textobjects queries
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
- **Helix picks the first matching pattern** in `highlights.scm`: keep specific
  patterns above generic ones and `(identifier) @variable` last.

## Testing in a real Helix

Helix 25.07+ can be tried in the container with a throwaway config:
`XDG_CONFIG_HOME=<tmp> HELIX_RUNTIME=<release>/runtime`, a `languages.toml`
whose grammar source is `{ path = "<repo>/tree-sitter-algol68" }`, plus
`use-grammars = { only = ["algol68"] }`. Create
`<tmp>/helix/runtime/grammars/` before `hx --grammar build` (the build doesn't
create it), and symlink `helix/queries/algol68` into
`<tmp>/helix/runtime/queries/`. Drive `hx` in tmux with `send-keys` to check
indentation (escape `;` as `\;` for tmux).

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
   - Snippet completions for block openers (`begin`→`end`, `if`→`fi`,
     `case`→`esac`, loops→`od`, `proc`/`op`, `module`→`fed`) plus a one-line
     brief `(c | a | b)` variant; none inside comments or strings.
   - Diagnostics via `ga68 -fsyntax-only`.
   - Keyword/prelude completion, document symbols.
   - Field completion with `.`: `bolts.` offers `qty'bolts`, `name'bolts` and
     rewrites the text (`.` has no meaning in Algol 68 code, so it is a safe
     trigger); nested records chain (`centre'c.` → `x'centre'c`).
   - Backwards-selection hint: when `z'y'x` does not resolve but `x'y'z` does,
     warn "record'field instead of field'record?" with a quick fix.
   - Hover on selections showing the plain reading and resulting mode.
3. Maybe later: UPPER stropping as a separate `algol68-upper` language.
