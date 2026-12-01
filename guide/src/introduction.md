# Introduction

Algol 68 is a programming language designed in the late 1960s by IFIP Working
Group 2.1, and revised in 1975 (the *Revised Report*). It never became a
mainstream language, but it is one of the most influential: ideas that are now
everywhere were either invented or first combined in it, among them
user-defined types built from a few orthogonal pieces (`struct`, `union`,
references, arrays), operators you can define and overload, expressions where
other languages have statements, and the `+:=` family of assignment operators.
Dennis Ritchie named Algol 68 as an influence on C, and you will recognise
much of it.

In late 2025 the GNU Compiler Collection gained an Algol 68 front end,
**ga68**, first released with GCC 16 in 2026. It compiles Algol 68 to native
code like any other GCC language, and adds a few modern conveniences such as
modules. That makes now a
good time to learn the language: it is no longer only a historical curiosity
or an interpreter, and you can write real programs with it.

## Who this guide is for

You already program in some other language, and you want to read and write
Algol 68 without first studying the Revised Report. The guide explains each
part of the language with small, complete programs. Under most of them, after
the program's output, a collapsed **C and Python equivalents** section shows
the same program in those two languages, so you can map what you see onto
what you know. Open it when a comparison helps, skip it when it doesn't.

Every code block is labelled with its language in its top-left corner.
Programs that are *meant* not to compile, in the chapter on mistakes, are
labelled "does not compile".

Most existing Algol 68 material was written for older compilers. It is
correct about the language, but code copied from it usually won't compile with
ga68 as is: it is written in the older *UPPER stropping* style (`BEGIN`,
`INT`), uses `print` (ga68 has `puts`), and misses ga68 features. Everything
here is written for ga68 as it is today.

## How the examples are checked

Every program in this guide is compiled and run by a script
(`guide/check-examples.py` in the repository) with ga68, and the C and Python
versions are compiled and run too. The script checks that all three print
exactly the output shown, and that the examples of *mistakes*
really are rejected by the compiler. So what you read here is what ga68 does,
not what an old textbook says it should do.

The examples were last checked with ga68 from GCC's development branch
(version 17.0.0, December 2026).

## How to read it

The chapters build on each other, but each one stands on its own once you
have read the first three:

- [Getting started](getting-started.md) installs ga68 and runs a first
  program.
- [The vocabulary](vocabulary.md) translates Algol 68's unusual terms
  (*mode*, *unit*, *name*, …) into the ones you already know. Read it early;
  most confusion about Algol 68 is really confusion about its words.
- [How a program looks](syntax.md) covers the shape of a program: reserved
  words, capitalised words, comments, and semicolons.

After that, read in order or jump to what you need. The last chapter,
[Common mistakes and confusing errors](gotchas.md), collects the things that
trip up newcomers, with the compiler messages they produce.

If you use the Helix editor, this repository also provides syntax
highlighting and a language server that understand everything in this guide.
See the repository's README.
