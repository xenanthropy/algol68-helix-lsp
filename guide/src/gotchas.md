# Common mistakes and confusing errors

This chapter collects the mistakes that newcomers to Algol 68 make most, each
with the message ga68 gives for it, so you can search for a message you got.
Every example here is checked: the mistakes really are rejected (or misbehave)
as described.

## Habits from other languages

### Assigning to a constant: *does not yield a name*

```algol68,error
begin
   int limit = 10;
   limit := 20
end
```

> error: int secondary does not yield a name

`=` declares a constant; only `:=` declares a variable. The same message
appears when assigning to a loop counter, or to a procedure's parameter.
Change the declaration to `int limit := 10`. See
[Declarations](declarations.md).

### Copying code from older books: *indicant BEGIN has not been declared*

```algol68,error
BEGIN
   INT x := 1;
   print ((x, newline))
END
```

> error: indicant BEGIN has not been declared properly

Most Algol 68 books and websites use *UPPER stropping*, where keywords are
capitals. ga68 expects lowercase keywords (`begin`, `int`). Either rewrite the
keywords in lowercase, or compile with `-fstropping=upper`. Either way,
`print` must also go.

### Using `print`: *tag 'print' has not been declared properly*

```algol68,error
begin
   print ((42, newline))
end
```

ga68 has no `print`, `read`, `newline` or format texts. Write strings with
`puts`, converting numbers with `whole` and `fixed`:
`puts (whole (42, 0) + "'n")`. See [Strings and output](strings.md#output).

### camelCase names: *indicant Count has not been declared*

```algol68,error
begin
   int myCount := 1;
   skip
end
```

> error: indicant Count has not been declared properly

Identifiers are lowercase. A capital letter starts a *bold word* (a mode or
operator name), so `myCount` reads as the identifier `my` followed by the mode
`Count`. Use `my_count` (underscores are ignored, so `mycount` is the same
name).

### Using a reserved word as a name: *… is an invalid serial clause*

```algol68,error
begin
   int word := 1;
   skip
end
```

> error: construct beginning with 'begin' in line 1 followed by a declarer and
> then a fixety and ':=' … is an invalid serial clause

A long message that describes the shape of the code it couldn't parse
usually means a reserved word is being used as a name. Besides the obvious
ones, watch for **`word`**, **`empty`**, **`skip`**, **`nil`**, **`at`**,
**`is`**, **`in`**, **`out`**, **`by`**, **`go`**, **`def`**, **`egg`**,
**`nest`** and **`file`**.

### Semicolons: *possibly a missing or erroneous separator nearby*

```algol68,error
begin
   int x := 1
   x := 2
end
```

`;` separates steps, so one is needed between them. The opposite mistake, a
`;` with nothing after it (`… x := 2; end`), gives the warning *skipped
superfluous semi-symbol*. See [How a program looks](syntax.md#semicolons-separate-they-dont-terminate).

### Mixing constants and variables in one declaration

```algol68,error
begin
   int a = 1, b := 2;
   skip
end
```

> error: mixed identity-declaration and variable-declaration

Split it into `int a = 1; int b := 2`.

## Operators that mean something else

### `%` divides

`7 % 2` is 3, not 1: `%` (or `OVER`) is integer division, and the remainder
is `MOD` (or `%*`). And `MOD` is never negative: `-7 MOD 2` is 1.

### `AND` and `OR` evaluate both sides

```algol68,nocheck
bool ok = d /= 0 AND 10 % d > 1     { divides by zero when d = 0 }
```

Unlike `&&` and `and`, `AND` and `OR` always evaluate both operands. When the
right side depends on the left, use `andth` and `orel`, which stop early.

### Priorities differ from Python

`-2 ** 2` is 4 (monadic minus binds first) and `2 ** 3 ** 2` is 64 (equal
priorities group from the left). Add parentheses when in doubt. See
[Formulas](formulas.md#precedence).

### A new operator needs a priority

```algol68,error
begin
   mode Vec = struct (real x, y);
   op DOT = (Vec a, b) real: x of a * x of b + y of a * y of b;
   skip
end
```

> error: dyadic DOT has no priority declaration

Add `prio DOT = 7;` before using it as a dyadic operator.

## Modes

### `real` is single precision

ga68's `real` has about 7 significant digits, like C's `float`. Use
`long real` (about 16 digits) for numeric work, writing `long` before
literals and using `LENG` to convert. See [Modes](modes.md#sizes-long-and-short).

### Sizes don't mix: *dyadic operator long int \* int has not been declared*

```algol68,error
begin
   long int big = long 9000000000;
   long int bigger = big * 1000;
   skip
end
```

Write `big * long 1000`, or `big * LENG n` for a variable.

### A one-character string is a `char`

```algol68,error
begin
   mode Value = union (int, string);
   proc show = (Value v) void: skip;
   show ("x")
end
```

> error: 'char' cannot be coerced to 'VALUE' …

`"x"` has mode `char`. Add `char` to the union, or don't pass single
characters where a `string` alternative is expected.

### An apostrophe in a string: *invalid string break sequence*

```algol68,error
begin
   puts ("it's")
end
```

`'` starts an escape in strings (`'n`, `'t`, …). Write `''` for an
apostrophe: `"it''s"`.

### `real` to `int` needs a choice: *real cannot be coerced to int*

```algol68,error
begin
   real x = 2.7;
   int n := x;
   skip
end
```

Use `ROUND x` (nearest) or `ENTIER x` (round down).

## Structures and rows

### Field selection backwards: *tag 'x' has not been declared*

```algol68,error
begin
   mode Point = struct (real x, y);
   Point p = (1, 2);
   real v = p'x;
   skip
end
```

The field comes first: `x'p`, or `x of p`. When the error names a field as
an undeclared tag, check the order. The Helix language server in this
repository flags reversed chains and offers to fix them.

### Comparing structures: *… cannot be coerced to real in this context*

```algol68,error
begin
   mode Point = struct (int x, y);
   Point p = (1, 2), q = (1, 2);
   bool same = p = q;
   skip
end
```

There is no built-in `=` for structures, and the message about `real` comes
from the compiler trying the standard `=` operators in turn. Define one:
`op = = (Point a, b) bool: x of a = x of b andth y of a = y of b`.

### One-field structures can't be written as displays

```algol68,error
begin
   mode Box = struct (int size);
   Box b = (3);
   skip
end
```

> error: 'int' cannot be coerced to 'BOX' in a strong-unit

`(3)` is just 3 in parentheses. Declare a variable and assign the field:
`Box b; size of b := 3`.

### Rows start at 1, and displays always do

`a[0]` is out of range for a row declared `[5] int` or created from a display;
the first element is `a[1]`. Assigning a display such as `(7, 8, 9)` to a
`[0:2] int` fails at run time with *multiple bounds mismatch in assignation*,
because the display's bounds are `[1:3]`. Slices are renumbered from 1 too.

### Comparing a variable with `nil`

```algol68,nocheck
ref Node cur := list;
while cur isnt nil do … od      { wrong: always true }
while ref Node (cur) isnt nil do … od      { right }
```

`cur` is a variable, so `cur isnt nil` compares the variable itself (never
nil) instead of the node it holds, and the loop runs off the end of the list.
Cast it to the mode of its contents. The same goes for fields:
`next of node is nil` is always false, because a selected field is itself
assignable; write `ref Node (next of node) is nil`. See
[References](references.md#the-ref-ref-trap).

## Output

### `fixed` drops the zero before the point

`fixed (0.5, 0, 2)` is `.50`. Give a width, such as `fixed (0.5, -5, 2)`
(`" 0.50"`), when a leading zero is wanted.

### `fixed` never returns for large `real` values

In the ga68 version used for this guide, `fixed (x, 0, 2)` loops forever when
`x` is a `real` above about 2.1 billion (`max_int`): with width 0 it sizes the
number with an integer power of ten, which overflows. Give a width
(`fixed (x, 20, 2)`), or use `long real`, which works up to about 9 × 10¹⁸.
This is GCC bug
[128382](https://gcc.gnu.org/bugzilla/show_bug.cgi?id=128382).

### Positive widths add a `+`

`whole (42, 5)` is `"  +42"`. Use width `0` for no padding, or a negative
width (`whole (42, -5)` = `"   42"`) for padding without a sign.

## Modules

### A module must end with a unit: *… is an invalid def-part*

```algol68,nocheck
module Tools =
def
   pub proc twice = (int n) int: 2 * n     { a declaration last: error }
fed
```

The part between `def` and `fed` must end with a unit. Add `; skip` after
the last declaration.

### *internal compiler error* when using a module's mode

If declaring a variable of a mode that a module publishes crashes ga68 with
*internal compiler error: Segmentation fault*, the mode is or contains a row:
a known problem in the development version used for this guide. See the note
in [Modules](modules.md#using-a-module) for two workarounds (a `new_…`
procedure in the module, or `[[include]]`).

### *cannot find module 'COUNTER'*

ga68 looks for module `Counter` in `counter.o` (or `counter.m68`,
`libcounter.a`, `libcounter.so`) in the current directory and in `-I`
directories. Compile the module first with `ga68 -c counter.a68`, keep the
file name in lowercase without underscores (`StringUtils` is looked up as
`stringutils.o`, never `string_utils.o`), and pass `-I dir` if it is
elsewhere. See
[Modules](modules.md#compiling).
