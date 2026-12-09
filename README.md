# algol68-helix-lsp

Algol 68 support for the [Helix](https://helix-editor.com) editor, for the
**SUPPER stropping** regime used by the GNU Algol 68 compiler (`ga68`, GCC 16+):
lowercase reserved words (`begin`, `if`, `proc`), capitalised mode indications
(`Point`) and upper-case operator indications (`DIST`).

What you get:

- **Syntax highlighting** for keywords, standard and user-defined modes,
  operators, denotations (including `16r ff` bits and `long` denotations),
  strings with string breaks (`'n`, `'(u0041)`), nested `{ }` comments and
  `[[ … ]]` pragmats.
- **Auto-indentation** for `begin … end`, `if … fi`, `case … esac`,
  `do … od`, brief `( … | … )` clauses, modules and routine texts.
- **Text objects**: `mif`/`maf` and `]f`/`[f` on procedures and operators,
  `mit`/`mat` on mode declarations, `mia` on parameters, `mic` on comments.
- **Comment toggling** with `{ }` (`Ctrl-c`).
- **Rainbow brackets** (Helix newer than 25.07, with `rainbow-brackets = true`
  under `[editor]`): besides `( )` and `[ ]`, matching keywords share a
  colour per nesting level: `begin`/`end`, `if`/`then`/`else`/`fi`,
  `case`/`in`/`out`/`esac`, loop headers with `do`/`od`, and
  `def`/`postlude`/`fed`. A run of `end`s at the bottom of nested blocks is
  easy to match up.
- **Language server** (`algol68-ls`, optional) with completion:
  - typing `begin`, `if`, `case`, `for`, `while`, `proc`, `op`, `mode`,
    `module`, … offers a snippet that inserts the whole clause with its
    closing word (`begin … end`, `if … fi`, `case … esac`, `do … od`, …) and
    puts the cursor inside; Tab jumps between the placeholders
  - `if` also offers `if … else … fi`, `if … elif … fi` and the one-line
    brief form `( … | … | … )`
  - keywords, standard modes, prelude procedures (`print`, `puts`, `whole`,
    …) and, for capitalised words, standard operators (`ABS`, `UPB`, …)
  - nothing is offered inside comments, strings or pragmats

  **field access help** for Algol 68's field-first selections
  (`qty'bolts` means "qty of bolts"):
  - type `bolts.` as you would in other languages and pick a field: it is
    rewritten to `qty'bolts`. This chains, so `centre'c.` offers `x'centre'c`
  - a record-first chain like `bolts'qty` gets a warning and a quick fix
    (`Space a`) that turns it into `qty'bolts`
  - hover a selection to see it read out ("`qty` of `bolts`") with its mode;
    hover a variable to see its mode and fields, or a mode to see its
    definition

  an **outline** for `Space s`: modes, procedures, operators, modules and
  top-level variables, nested where they're declared,

  and **compiler diagnostics**: when a file is opened or saved, the server
  runs `ga68 -fsyntax-only` on it (from the file's directory, so
  `[[include]]` and module `access` resolve as in a real build) and shows the
  errors and warnings in Helix. Modules that the file accesses are compiled
  for you first: the server finds the `.a68` file that defines each one (in
  the same directory, or a `-I` directory from `ga68Args`), builds it with
  `ga68 -c` into `~/.cache/algol68-ls/`, and rebuilds it when it changes, so
  `access Utils` works before you've run your own build. Set
  `moduleCache = "local"` in the server's `config` to keep those files in an
  `.algol68-ls/` folder next to your sources instead, or `"off"` to never
  compile anything the server wasn't asked to check (then build your modules
  yourself, and add `-I` for their folder to `ga68Args` if they aren't next to
  the file). Use `Space d` for the list, or set
  `end-of-line-diagnostics = "hint"` under `[editor]` in your Helix
  `config.toml` to see the messages next to the code. If ga68 is not
  on your `PATH`, set its location in the `config = { ga68 = … }` line of
  `languages.toml`; extra compiler flags go in `ga68Args`.

## Learning Algol 68

[`guide/`](guide/) is a practical introduction to Algol 68 as ga68 compiles
it, from the vocabulary and syntax through modes, procedures, operators,
structures, rows, references and modules, ending with a chapter of common
mistakes and the compiler messages they produce. Every example is shown next
to the same program in C and Python, and every example is compiled and run
by `guide/check-examples.py`, so the output shown is what ga68 really does.

Read the Markdown files in `guide/src/` directly, or build the book with
[mdBook](https://rust-lang.github.io/mdBook/) (`pacman -S mdbook` on Arch, a
single binary):

```bash
mdbook serve guide --open
```

## Installing

1. Add the contents of [`helix/languages.toml`](helix/languages.toml) to your
   `~/.config/helix/languages.toml`.
   For reproducible installs you can replace the branch name in `rev` with a
   commit hash.

2. Fetch and build the grammar (needs `git` and a C compiler):

   ```bash
   hx --grammar fetch
   hx --grammar build
   ```

3. Copy the query files into your Helix runtime directory:

   ```bash
   mkdir -p ~/.config/helix/runtime/queries
   cp -r helix/queries/algol68 ~/.config/helix/runtime/queries/
   ```

4. Optionally, build and install the language server (needs
   [Crystal](https://crystal-lang.org) 1.12 or later and a C compiler):

   ```bash
   cd algol68-ls
   make install            # installs ~/.local/bin/algol68-ls
   ```

   It is a single executable with the tree-sitter parser built in. If
   `~/.local/bin` is not on your `PATH`, put the full path in the
   `command = …` line of the `[language-server.algol68-ls]` section.

5. Check that everything is found:

   ```bash
   hx --health algol68
   ```

Open any `.a68` file and it should be highlighted.

### A note on which programs run

Neither Helix nor the language server runs commands through a shell. A bare
name such as `ga68` or `algol68-ls` is looked up on the `PATH` Helix was
started with, and the first match is run, the same one `which` would show
(`:sh which ga68` inside Helix tells you which one that is). Arguments are
passed exactly as written, so file names can't turn into extra commands.

For a little extra certainty, you can give full paths in your own
`~/.config/helix/languages.toml`, for example
`config = { ga68 = "/usr/bin/ga68" }` and
`command = "/home/you/.local/bin/algol68-ls"`. Then nothing earlier on your
`PATH` (a directory added by some other tool, or a stray script with the same
name) can stand in for the real compiler or server, and Helix started from a
desktop launcher, whose `PATH` can be shorter than your shell's, finds them
too.

Also worth knowing: Helix reads a `.helix/languages.toml` inside the project
you open as well, and its settings take precedence over yours. That's handy
for sharing a project's setup, but it also means a project can name a
different program in `command` or `ga68`. With projects you trust this is no
concern. If you open Algol 68 code from somewhere you don't know, take a
quick look in its `.helix/` folder first, as you would with a Makefile you're
about to run.

## Layout

| Path | What it is |
|---|---|
| `tree-sitter-algol68/` | The tree-sitter grammar. The generated parser in `src/` is committed, so building it only needs a C compiler. |
| `tree-sitter-algol68/test/corpus/` | Grammar tests (`tree-sitter test`). The grammar is also checked against every SUPPER program in GCC's Algol 68 testsuite. |
| `tree-sitter-algol68/examples/` | Sample Algol 68 programs. |
| `guide/` | The Algol 68 guide (mdBook), its example checker and its highlight.js support for Algol 68. |
| `algol68-ls/` | The language server, in Crystal. `vendor/tree-sitter/` is the tree-sitter C runtime (MIT), compiled in together with the grammar. |
| `helix/languages.toml` | Language, grammar and language-server configuration for Helix. |
| `helix/queries/algol68/` | Highlight, indent and text-object queries. |

## Known limitations

- Only SUPPER stropping is supported (UPPER stropping, `pr UPPER pr`, is not).
- Whether a bold word is a mode or an operator is worked out from where it
  appears (standard operators like `ABS`, `UPB` and `DOWN` are always
  recognised). A phrase like `Thing x` is read as a declaration, so a
  user-defined monadic operator used as a statement on its own is highlighted
  as a mode.
- Helix sets the indentation when a new line is opened and does not re-indent
  as you type, so after typing `fi`, `od`, `end`, etc. on a fresh line you may
  need to dedent it yourself (`<` in normal mode).
- The grammar is meant for editing and is lenient: it does not report every
  syntax error the compiler would.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
