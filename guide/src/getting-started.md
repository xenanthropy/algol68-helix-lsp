# Getting started

## Installing ga68

ga68 is part of GCC 16 and later, but most distributions don't enable it in
their main GCC package yet.

- **Debian (testing/unstable)** and distributions based on it package it
  separately, as `ga68-16`.
- **openSUSE Tumbleweed** packages it as `gcc-algol68`.
- **Arch Linux**: this repository has a PKGBUILD that builds ga68 from GCC's
  development branch, in `packaging/arch/gcc-algol68-git`. See its README.
- **Anywhere else**, build GCC yourself with only the C and Algol 68 front
  ends: `configure --enable-languages=c,algol68 --disable-bootstrap`. It takes
  under an hour on a modern machine.

Note that `algol68g`, which many distributions also offer, is *Algol 68
Genie*: a different implementation (an interpreter) with its own extensions.
Programs in this guide are written for ga68.

Check that it works:

```console,nocheck
$ ga68 --version
ga68 (GCC) 17.0.0 …
```

## Hello, world

Save this as `hello.a68`:

```algol68
begin
   puts ("Hello, world!'n")
end
```

```text,output
Hello, world!
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    fputs("Hello, world!\n", stdout);
    return 0;
}
```

```python
print("Hello, world!")
```

</details>

Compile and run it like a C program:

```console,nocheck
$ ga68 hello.a68 -o hello
$ ./hello
Hello, world!
```

A few things are already visible:

- A program is a `begin … end` block (or, equally, a pair of parentheses).
  Unlike C there is no `main` function: the whole block *is* the program.
- `puts` writes a string to standard output. It does not add a newline.
- Inside a string, `'n` is a newline, like `\n` in C. Algol 68 uses `'` as its
  escape character in strings: `'t` is a tab, `''` an apostrophe, and `""` (two
  double quotes) a double quote.

## Compiler options worth knowing

ga68 accepts the usual GCC options:

| Option | What it does |
|---|---|
| `-o file` | name the output file |
| `-c` | compile only, producing an object file (used for modules) |
| `-fsyntax-only` | check the program without producing anything (fast) |
| `-O2` | optimise |
| `-g` | include debugging information, for `gdb` |
| `-Wall`, `-Wvoiding` | more warnings; `-Wvoiding` warns when a value is thrown away |
| `-I dir` | where to look for modules and included files |

When the compiler finds a problem it reports the file, line and column, like
GCC does for C:

```console,nocheck
hello.a68:3:4: error: tag 'put' has not been declared properly
```

ga68 calls identifiers *tags*; the [vocabulary](vocabulary.md) chapter
explains this and the other unusual words in its messages.
