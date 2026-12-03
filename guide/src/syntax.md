# How a program looks

## Stropping: lowercase keywords, capitalised names

Algol 68 was designed to be *printed*. In the Revised Report, keywords and
type names appear in **bold**: **begin**, **int**, **if**. Computers of the
time had no bold, so implementations "stropped" these words in some other way:
in quotes (`'BEGIN'`), with a leading dot (`.BEGIN`), or in capitals. That
choice is called the **stropping regime**.

ga68 uses **SUPPER stropping** by default, which looks like most languages
today:

- **Reserved words are lowercase**: `begin`, `if`, `int`, `proc`, `mode`.
  They can't be used as names.
- **Bold words you make up start with a capital**: modes such as `Point` and
  operators such as `DIST`. The standard library's operators are spelt the
  same way: `ABS`, `UPB`, `MOD`.
- **Identifiers are lowercase**: `total`, `max_count`, `x2`.

Most older books and online examples use **UPPER stropping** instead, where
*all* bold words, keywords included, are in capitals and names are lowercase:

```algol68,nocheck
BEGIN
   INT total := 0;
   FOR i TO 10 DO total +:= i OD;
   print ((total, newline))
END
```

ga68 can compile that style too, with `-fstropping=upper` (and the old
`print` would also have to become `puts`). In SUPPER stropping the same
program is:

```algol68
begin
   int total := 0;
   for i to 10 do total +:= i od;
   puts (whole (total, 0) + "'n")
end
```

```text,output
55
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    int total = 0;
    for (int i = 1; i <= 10; i++) total += i;
    printf("%d\n", total);
    return 0;
}
```

```python
total = 0
for i in range(1, 11):
    total += i
print(total)
```

</details>

`whole (total, 0)` converts the integer to a string (the `0` means "no
padding"); [Strings, characters and output](strings.md) covers formatting.

## Names

An identifier is made of lowercase letters and digits, starting with a letter.
Underscores may separate the parts, but **they don't count**: `max_count` and
`maxcount` are the same identifier. (The parts are called *taggles*, which is
why ga68 calls identifiers *tags*.) Capital letters are not allowed in
identifiers at all.

A bold word (a mode, operator or module name) starts with a capital letter,
and after that capitals and lowercase are equivalent: `Point`, `POINT` and
`PoInT` are all the same mode. By convention modes are written `Point` and
operators `DIST`.

```algol68
begin
   int max_count = 3;
   puts (whole (maxcount, 0) + "'n")   { the same name as max_count }
end
```

```text,output
3
```

## Naming conventions

Because capitals change what a word *is* (a lowercase word is an identifier,
a capitalised one is a mode or an operator), the naming style is partly
dictated by the language. Within those rules, this is the usual style, and
the one this guide follows:

| What | Style | Examples |
|---|---|---|
| variables, constants | lowercase, `_` between words | `total`, `max_count` |
| procedures (functions) | lowercase, `_` between words | `square`, `push_front` |
| fields of a structure | lowercase, `_` between words | `name`, `next_node` |
| labels | lowercase | `done`, `next_line` |
| modes (types) | capitalised, CamelCase | `Point`, `LinkedList`, `HashTable` |
| operators made of words | ALL CAPS | `DIST`, `DOT`, `PUSH` |
| modules | capitalised, CamelCase | `Counter`, `LinkedList` |

Some things to keep in mind:

- **Modes and procedures are told apart by case.** A mode is a *type*, so
  it is capitalised like a class name in other languages (`Point`). A
  procedure is a *function*, so it is lowercase like a variable (`square`).
  When you're unsure what something is, look at the first letter.
- **Operators in ALL CAPS** stand out from modes in a formula: in
  `a DIST b`, `DIST` is clearly an operator. The standard ones follow this
  style: `ABS`, `MOD`, `UPB`.
- **Bold words ignore case and underscores after the first letter**, so
  `LinkedList`, `Linkedlist`, `LINKEDLIST` and `Linked_List` are all the same
  name. Pick one spelling and stick to it; the compiler won't complain about
  inconsistency.

```algol68
begin
   mode LinkedList = struct (string name, int length);
   LINKEDLIST a := ("a", 1);        { the same mode, spelt differently }
   Linked_List b := ("b", 2);
   puts (whole (length of a + length of b, 0) + "'n")
end
```

```text,output
3
```

The flip side is that two names you meant to be different can collide:

```algol68,error
begin
   mode LinkedList = struct (int length);
   mode LINKED_LIST = struct (real total);
   skip
end
```

> error: multiple declaration of mode indicant 'LINKEDLIST'

- **Prefer CamelCase over underscores in bold words.** Underscores in modes,
  operators and module names are a GNU extension (rejected with
  `-std=algol68`), and CamelCase keeps module file names obvious: ga68 looks
  for module `LinkedList` in `linkedlist.a68` / `linkedlist.o`, the name in
  lowercase with no underscores. See [Modules](modules.md#compiling).

## Comments

Comments are written in braces and may be nested, so you can comment out a
block that already contains comments:

```algol68,fragment
{ This is a comment.
  { So is this, inside it. }
  It ends here: }
skip
```

There is no end-of-line comment like C's `//` or Python's `#`. (The older
`co … co`, `comment … comment` and `# … #` comments only exist in UPPER
stropping.)

## Semicolons separate, they don't terminate

In C, `;` ends a statement. In Algol 68, `;` goes **between** two steps of a
sequence, like the separators of a list. So the last thing in a block has no
`;` after it:

```algol68
begin
   int n := 2;
   n *:= 10;
   puts (whole (n, 0) + "'n")
end
```

```text,output
20
```

A `;` just before `end` (or `fi`, `od`, `esac`, `)`) is strictly an error;
ga68 accepts it with a warning, "skipped superfluous semi-symbol". A missing
`;` between two steps is a real error.

The comma is also a separator, but with a different meaning. A list of units
separated by commas is a **collateral clause**: its parts may be evaluated in
any order (or, in principle, at the same time). You'll mostly see commas in
argument lists and in *row displays*, the Algol 68 version of array literals:
`(1, 2, 3)`.

## Everything has a value

Most constructs in Algol 68 produce a value. A `begin … end` block (or its
short form, parentheses) yields the value of its last unit, so you can compute
something with a few temporary variables and use the result directly:

```algol68
begin
   int area = begin
                 int width = 6, height = 7;
                 width * height
              end;
   puts (whole (area, 0) + "'n")
end
```

```text,output
42
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    int area;
    {
        int width = 6, height = 7;
        area = width * height;
    }
    printf("%d\n", area);
    return 0;
}
```

```python
width, height = 6, 7
area = width * height
print(area)
```

</details>

`if` and `case` are expressions in the same way, which is why Algol 68 needs
no separate "ternary operator": see [Choosing: if and case](choices.md).

## Layout

Spaces, tabs and newlines don't matter between symbols, so lay programs out as
you like. The usual style indents by three spaces, and puts `begin` and `end`
(or `do` and `od`, and so on) in the same column, but nothing enforces it.

## Pragmats

Directives to the compiler are written in double square brackets and are
called *pragmats*. The most useful is `include`, which pastes in another file
(the path is relative to the file that contains it):

```algol68,nocheck
[[include "helpers.a68"]]
```
