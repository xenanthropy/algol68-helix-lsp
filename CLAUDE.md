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
  the GNU `ga68` manual (https://gcc.gnu.org/onlinedocs/ga68/) and the Revised
  Report on Algol 68. Existing editor modes for other editors may be consulted
  only to sanity-check behaviour. Never copy their code, regexes, comments or
  structure, and do not name or credit their authors in this repo. Write
  everything from scratch in our own words.
- **License:** GPL-3.0-or-later (see `LICENSE`).

## Layout

```
tree-sitter-algol68/      tree-sitter grammar (self-contained, could be published alone)
  grammar.js              grammar definition
  src/scanner.c           external scanner: nestable comments, pragmats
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
- **Conflicts** are kept minimal. The only genuine one is `( Mode x` followed
  by `)` — a routine-text parameter list, a declaration in a closed clause, or a
  conformity specification. The token after `)` decides.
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

- Reserved words are lowercase (`begin`, `if`, `proc`, `mode`, …).
- Identifiers (tags) are lowercase letters/digits with single underscores: `my_var`.
- Bold tags start with an uppercase letter. A bold tag containing a lowercase
  letter (`Point`, `List_node`) is treated as a **mode indication**. An all-caps
  bold tag (`PLUS`, `ELEM`) is treated as an **operator indication**. This is a
  highlighting heuristic, not a language rule. Defining positions
  (`mode X =`, `module X =`, `prio X =`, `op X =`) accept either kind.
- Bold words: a non-reserved bold word (mode or operator indication) must start
  with an uppercase letter. Lowercase bold words are reserved words, including the
  standard prelude operators (`abs`, `mod`, `upb`, `elem`, …).
- Underscores in tags/bold words are stropping, not significant (`foo_bar` ≡ `foobar`).
- Comments: SUPPER has **only** `{ … }`, which nests. (`co`, `comment`, `#` and
  `note` are UPPER-only.)
- Pragmats: `pr … pr` or `pragmat … pragmat`, not nestable,
  e.g. `pr include "file.a68" pr`.
- Strings: `""` is a literal quote. String breaks are `''`, `'n`, `'f`, `'r`, `'t`
  and `'(u1234, U0001F600)`.
- `'` outside strings is brief selection, read like `of`: `x'p` ≡ `x of p`,
  `x'y'z` ≡ `x of y of z`.
- Operator symbols: a monad `% ^ & + - ~ ! ?` or nomad `> < / = *`, optionally
  followed by a nomad, optionally followed by `:=` or `=:`.
- ga68 has no published reserved-word list; ours is assembled from the manual's
  examples and standard-prelude pages (see `STD_MODES` and `STD_OPERATORS` in grammar.js).

## Roadmap

1. **Phase 1 (done):** grammar + `highlights.scm`, `indents.scm`,
   `textobjects.scm`, `languages.toml`, README install steps.
2. **Phase 2:** `algol68-ls` in Crystal. Diagnostics via `ga68 -fsyntax-only`,
   keyword/prelude/snippet completion, document symbols.
3. Maybe later: UPPER stropping as a separate `algol68-upper` language.
