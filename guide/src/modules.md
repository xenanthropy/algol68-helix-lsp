# Modules

The Revised Report defines no way to split a program into separately
compiled parts. ga68 adds **modules** as an extension: a module is a file
that publishes some declarations, and a program (or another module)
*accesses* it to use them.

## Writing a module

A module is a file containing a single *module declaration*:

```algol68,nocheck
{ counter.a68 }
module Counter =
def
   pub mode Tally = struct (string label, int count);
   pub int total := 0;

   pub proc bump = (ref Tally t) void:
      begin count of t +:= 1; total +:= 1 end;

   int secret = 42;     { not pub: only visible inside the module }
   skip
fed
```

- `module Counter = def … fed` declares the module. Its name is a bold word,
  so it starts with a capital.
- Declarations marked **`pub`** are the module's interface. Anything else,
  like `secret`, is private to the module.
- The part between `def` and `fed` (the module's *prelude*) is an ordinary
  sequence of declarations and statements that runs once, before the program
  that uses the module starts. It **must end with a unit, not a
  declaration**, which is why modules usually end with `skip`.

A module can also have a *postlude*, statements that run after the program
that accessed it has finished, for cleaning up:

```algol68,nocheck
module Log =
def
   pub proc log = (string message) void: puts ("log: " + message + "'n");
   log ("started");
   skip
postlude
   log ("finished")
fed
```

> **Note:** in the development version of ga68 used for this guide, postludes
> never run: the compiled postlude is called, but a counter meant to make it
> run exactly once is increased where it should be decreased, so its check
> always fails. Don't rely on postludes until that is fixed.

## Using a module

A program uses a module's public declarations by **accessing** it:

```algol68,nocheck
{ main.a68 }
access Counter
begin
   Tally apples := ("apples", 0);
   bump (apples);
   bump (apples);
   puts (label of apples + ": " + whole (count of apples, 0) +
         ", total " + whole (total, 0) + "'n")
end
```

Running it prints `apples: 2, total 2`.

`access Counter` followed by a clause makes `Counter`'s public declarations
visible inside that clause. Here it covers the whole program, which is the
usual form, but it can be used on any block, so that a module is only in
scope where it is needed:

```algol68,nocheck
begin
   puts ("before'n");
   access Counter
   begin
      Tally t := ("t", 0);
      bump (t)
   end;
   puts ("after'n")
end
```

Several modules are accessed at once with commas: `access Counter, Log`.

> **Known problem: modes containing rows.** With the development version of
> ga68 used for this guide, if a module publishes a mode that is or contains
> a row (`pub mode IntStack = flex [1:0] int`, or a `struct` with a row
> field), then *declaring a variable of that mode in the program that
> accesses the module* crashes the compiler with an *internal compiler
> error*. Passing row bounds through a module's interface isn't implemented
> yet (GCC bug
> [127972](https://gcc.gnu.org/bugzilla/show_bug.cgi?id=127972)). Two ways
> around it work:
>
> - Let the module create the values: publish a procedure such as
>   `pub proc new_stack = ref IntStack: heap IntStack`, and in the program
>   write `ref IntStack s = new_stack`. The program then only holds a
>   reference, and the module's procedures work on it as usual.
> - Or, for code you only reuse as source, put the declarations in a file
>   (without `module … def` and `fed`) and paste it in with
>   `[[include "stack.a68"]]`; the mode is then local to the program.
>
> Modes without rows, such as `struct (string label, int count)`, are not
> affected.

## Compiling

Each module is compiled on its own with `-c`, which produces an object file
that also carries the module's interface. The program is then compiled
against it, and linked with it:

```console,nocheck
$ ga68 -c counter.a68 -o counter.o
$ ga68 main.a68 counter.o -o main
$ ./main
apples: 2, total 2
```

To find module `Counter`, ga68 lowercases its name and looks for
`counter.m68`, `libcounter.so`, `libcounter.a` or `counter.o`, in the current
directory and in any directory given with `-I`. So keep each module in a file
named after it, all in lowercase: module `StringUtils` belongs in
`stringutils.a68`. A file called `string_utils.a68` compiles to
`string_utils.o`, which ga68 doesn't find (*cannot find module
'STRINGUTILS'*). To keep other file names, tell ga68 about them with
`-fmodules-map=filename=Module`, such as
`-fmodules-map=string_utils=StringUtils`.

The language server in this repository compiles the modules a file accesses
by itself, so Helix shows correct diagnostics before you've built anything.
That's only for checking: your own build still needs the steps above.

Compared with the alternatives:

| | Algol 68 (ga68) | C | Python |
|---|---|---|---|
| publish | `pub` in a `module` | declarations in a `.h` header | everything at top level (`_name` by convention) |
| use | `access Counter` | `#include "counter.h"` | `import counter` |
| private | anything without `pub` | `static` | (convention only) |
| build | `ga68 -c` each module, then link | `cc -c` each file, then link | none |

## Modules that use modules

A module can access other modules, by putting `access` between `=` and
`def`. Adding `pub` before the accessed name re-exports it, so programs
accessing the outer module get the inner one too:

```algol68,nocheck
module Report = access pub Counter
def
   pub proc show = (Tally t) void:
      puts (label of t + ": " + whole (count of t, 0) + "'n");
   skip
fed
```

## Including files

For simply pasting another file's text in, without separate compilation, use
the `include` pragmat (the path is relative to the including file):

```algol68,nocheck
[[include "helpers.a68"]]
```
