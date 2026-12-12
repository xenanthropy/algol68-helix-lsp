# Standard operators and procedures

The earlier chapters introduce the standard operators as they come up. This
chapter collects them in one place: what each one takes, what it gives back,
and an example. Every value shown was produced by ga68.

## How to read an operator

Operators come in two kinds, and the kind decides how many operands there are:

- A **monadic** operator takes **one** operand, written after it:
  `ABS x`, `REPR 65`, `UPB a`, `NOT done`, `-n`.
- A **dyadic** operator takes **two**, one on each side: `a + b`,
  `a MOD b`, `bits SHL 3`, `1 UPB grid`.

Operators never take their operands in parentheses the way a procedure does.
So when you see

```algol68,fragment
char c = "a";
string code = whole (ABS c, 0);
skip
```

read it from the inside out: `ABS c` is one operator with one operand, giving
the character code 97 as an `int`. The parentheses and the comma belong to the
**procedure** `whole`, which takes two arguments: the number, and a width.
It's the same as writing

```algol68,fragment
char c = "a";
int code = ABS c;
string text = whole (code, 0);
skip
```

Parentheses *around* an operand, as in `ABS (x - y)`, are just grouping: they
make `x - y` the operand. Without them, `ABS x - y` means `(ABS x) - y`,
because monadic operators bind tighter than any dyadic one (see
[Precedence](formulas.md#precedence)).

Some operators are both: `-x` is monadic (negate) and `a - b` is dyadic
(subtract); `UPB a` and `2 UPB a` are the two forms of `UPB`.

In the tables below, *L* means "any size of": `L int` covers `int`,
`long int` and `long long int`, and the result has the same size as the
operands. Operands of different sizes don't mix (see
[Modes](modes.md#sizes-long-and-short)).

## Arithmetic

| Operator | Operands → result | Meaning | Example |
|---|---|---|---|
| `+`, `-`, `*` | `L int`, `L int` → `L int`; same for `L real`, `L compl` | add, subtract, multiply | `17 * 5` = 85 |
| `/` | `L int`, `L int` → `L real`; also `L real`, `L compl` | division with a fractional result | `17 / 5` = 3.4 |
| `%`, `OVER` | `L int`, `L int` → `L int` | integer division, truncating toward zero | `7 % 2` = 3, `-7 % 2` = -3 |
| `MOD`, `%*` | `L int`, `L int` → `L int` | remainder, never negative | `-7 MOD 3` = 2 |
| `**`, `^` | `L int`, `int` → `L int`; `L real`, `int` → `L real` | power | `2 ^ 10` = 1024, `2.0 ** 3` = 8.0 |
| `+`, `-` (monadic) | `L int` → `L int`; also `L real`, `L compl` | plus, negate | `-x` |
| `ABS` | `L int` → `L int`; `L real` → `L real` | absolute value | `ABS -4` = 4 |
| `SIGN` | `L int` or `L real` → `int` | -1, 0 or 1 | `SIGN -7` = -1 |
| `ODD` | `L int` → `bool` | is it odd? | `ODD 7` = true |

```algol68
begin
   puts (whole (7 OVER 2, 0) + " " + whole (-7 MOD 3, 0) + " " + whole (2 ^ 10, 0) + " " +
         fixed (2.0 ** 3, 0, 1) + "'n");
   puts (whole (ABS -4, 0) + " " + whole (SIGN -7, 0) + " " + (ODD 7 | "odd" | "even") + "'n")
end
```

```text,output
3 2 1024 8.0
4 -1 odd
```

In C, `/` on two ints divides and `%` gives the remainder; in Algol 68 `/`
always gives a `real`, `%` is integer division and `MOD` the remainder. See
[Formulas](formulas.md#arithmetic) for how negative numbers compare across
the three languages.

## Conversions

Algol 68 widens automatically where nothing can be lost (an `int` is accepted
where a `real` is wanted), but every other conversion is an operator:

| Operator | Operands → result | Meaning | Example |
|---|---|---|---|
| `ROUND` | `L real` → `L int` | nearest integer, halves away from zero | `ROUND 2.5` = 3, `ROUND -2.5` = -3 |
| `ENTIER`, `FLOOR` | `L real` → `L int` | round down (toward minus infinity) | `ENTIER -2.5` = -3, `FLOOR 2.7` = 2 |
| `ABS` | `char` → `int` | the character's code (Unicode) | `ABS "0"` = 48 |
| `REPR` | `int` → `char` | the character with that code | `REPR 98` = `"b"` |
| `ABS` | `bool` → `int` | 1 for true, 0 for false | `ABS true` = 1 |
| `ABS` | `L bits` → `L int` | the bits read as a number | `ABS 2r1010` = 10 |
| `BIN` | `L int` → `L bits` | the number as bits | `BIN 5` = `2r101` |
| `LENG` | `int` → `long int`, `real` → `long real`, … | one size longer | `LENG max_int + LENG 1` |
| `SHORTEN` | `long int` → `int`, … | one size shorter | `SHORTEN LENG 7` = 7 |

`ABS` and `REPR` are how you do character arithmetic, which in C happens
implicitly because a `char` is a small integer:

```algol68
begin
   char c = "a";
   char digit = "7";
   puts (REPR (ABS c + 1) + " " + whole (ABS digit - ABS "0", 0) + " " +
         whole (ROUND 2.5, 0) + " " + whole (ENTIER -2.5, 0) + "'n");
   long int big = LENG max_int + LENG 1;
   puts (whole (big, 0) + " " + whole (ABS true, 0) + " " + whole (ABS 2r1010, 0) + "'n")
end
```

```text,output
b 7 3 -3
2147483648 1 10
```

| Algol 68 | C | Python |
|---|---|---|
| `ABS c` | `(int)c` | `ord(c)` |
| `REPR n` | `(char)n` | `chr(n)` |
| `ROUND x` | `lroundf(x)` | `round(x)`, but Python rounds halves to even |
| `ENTIER x` | `(int)floorf(x)` | `math.floor(x)` |
| `LENG n` | `(long long)n` | (not needed) |

## Comparison

| Operator | Word form | Operands | Meaning |
|---|---|---|---|
| `=` | `EQ` | numbers, `char`, `string`, `bool`, `bits` | equal |
| `/=` | `NE` | the same | not equal |
| `<`, `<=` | `LT`, `LE` | numbers, `char`, `string`; `<=` also `bits` | less, less or equal |
| `>`, `>=` | `GT`, `GE` | numbers, `char`, `string`; `>=` also `bits` | greater, greater or equal |

All of them give a `bool`. Characters compare by code, and strings
character by character, so capitals sort before lowercase letters and a
prefix sorts before the longer string. On `bits`, `a <= b` asks whether every
bit set in `a` is also set in `b` (a subset test):

```algol68
begin
   puts ((("B" < "a") | "B first" | "a first") + " " + (("ab" < "abc") | "prefix first" | "?") + " " +
         ((2r0011 <= 2r0111) | "subset" | "not subset") + " " + ((3 GE 2) | "yes" | "no") + "'n")
end
```

```text,output
B first prefix first subset yes
```

To compare *names* (references) rather than values, use `is`/`:=:` and
`isnt`/`:/=:`; they are part of the language, not operators. See
[References](references.md#comparing-names-is-and-isnt).

## Logic

| Operator | Operands → result | Meaning | C | Python |
|---|---|---|---|---|
| `NOT` | `bool` → `bool` | not | `!a` | `not a` |
| `AND` | `bool`, `bool` → `bool` | and, both sides evaluated | `a & b` | `a & b` |
| `OR` | `bool`, `bool` → `bool` | or, both sides evaluated | `a \| b` | `a \| b` |
| `XOR` | `bool`, `bool` → `bool` | exactly one is true | `a != b` | `a != b` |
| `andth` | (keyword) | and, right side only if needed | `a && b` | `a and b` |
| `orel` | (keyword) | or, right side only if needed | `a \|\| b` | `a or b` |

`andth` and `orel` are reserved words of ga68 rather than operators, which
is why they are lowercase. See
[Formulas](formulas.md#comparison-and-logic).

## Bits

A `bits` value is a fixed-size set of `bits_width` bits (32 in ga68),
written in a radix: `2r1011`, `8r17`, `16rff`. It's the type for flags and
bit manipulation, where C would use `unsigned`.

| Operator | Operands → result | Meaning | Example |
|---|---|---|---|
| `AND`, `OR`, `XOR` | `L bits`, `L bits` → `L bits` | bitwise and, or, exclusive or | `16rf0 AND 16r3c` = `16r30` |
| `NOT` | `L bits` → `L bits` | flip every bit | `NOT 2r0` = all ones |
| `SHL`, `UP` | `L bits`, `int` → `L bits` | shift toward the high end; bits shifted out are lost | `2r1 SHL 4` = `2r10000` |
| `SHR`, `DOWN` | `L bits`, `int` → `L bits` | shift toward the low end | `16rff SHR 4` = `16rf` |
| `SET` | `L bits`, `int` → `L bits` | turn bit *n* on | `2r0 SET 0` = `2r1` |
| `CLEAR` | `L bits`, `int` → `L bits` | turn bit *n* off | `2r111 CLEAR 0` = `2r110` |
| `TEST` | `L bits`, `int` → `bool` | is bit *n* on? | `2r100 TEST 2` = true |
| `ELEM` | `int`, `L bits` → `bool` | is bit *n* on, counting from the **high** end, starting at 1? | `bits_width ELEM 2r1` = true |
| `ABS`, `BIN` | | convert to and from `int` (see above) | `ABS 16rff` = 255 |
| `=`, `/=`, `<=`, `>=` | `L bits`, `L bits` → `bool` | equal, unequal, subset, superset | `2r011 <= 2r111` = true |

**Bit numbering differs between the operators.** `SET`, `CLEAR` and `TEST`
count from the least significant bit, starting at 0, like C's `1u << n`.
`ELEM`, from the Revised Report, counts from the most significant bit,
starting at 1, so bit `bits_width` is the lowest. Note the operand order too:
the bit number comes first in `n ELEM b` and last in `b TEST n`.

```algol68
begin
   proc show = (bits b) string: whole (ABS b, 0);
   bits flags := 2r0;
   flags := flags SET 0;
   flags := flags SET 3;
   puts (show (flags) + " " + (flags TEST 3 | "on" | "off") + " " +
         show (flags CLEAR 3) + " " + (bits_width ELEM flags | "on" | "off") + "'n");
   puts (show (16rf0 AND 16r3c) + " " + show (16rf0 XOR 16rff) + " " + show (2r1 SHL 4) + " " +
         show (16rff SHR 4) + " " + show (2r1 UP 3) + " " + show (2r1000 DOWN 3) + "'n")
end
```

```text,output
9 on 1 on
48 15 16 15 8 1
```

| Algol 68 | C | Python |
|---|---|---|
| `b AND c`, `b OR c`, `b XOR c` | `b & c`, `b \| c`, `b ^ c` | the same |
| `NOT b` | `~b` | `~b` |
| `b SHL n`, `b SHR n` | `b << n`, `b >> n` | the same |
| `b SET n` | `b \| (1u << n)` | `b \| (1 << n)` |
| `b CLEAR n` | `b & ~(1u << n)` | `b & ~(1 << n)` |
| `b TEST n` | `(b >> n) & 1` | `(b >> n) & 1` |

## Rows

| Operator | Operands → result | Meaning | Example |
|---|---|---|---|
| `LWB` | row → `int` | lower bound (first index) | `LWB a` |
| `UPB` | row → `int` | upper bound (last index) | `UPB "hello"` = 5 |
| `ELEMS` | row → `int` | number of elements | `ELEMS a` |
| `n LWB`, `n UPB`, `n ELEMS` | `int`, row → `int` | the same, for dimension *n* of a multi-dimensional row | `2 UPB grid` |

A `string` is a row of `char`, so these work on strings too. For a row
declared `[0:4] int z`, `LWB z` is 0, `UPB z` is 4 and `ELEMS z` is 5. Loop
over a row with `for i from LWB a to UPB a`, which works whatever its bounds.

```algol68
begin
   [0:4] int z;
   [1:2, 1:3] int grid;
   puts (whole (LWB z, 0) + " " + whole (UPB z, 0) + " " + whole (ELEMS z, 0) + " " +
         whole (UPB "hello", 0) + "'n");
   puts (whole (1 UPB grid, 0) + " " + whole (2 UPB grid, 0) + " " + whole (2 ELEMS grid, 0) + "'n")
end
```

```text,output
0 4 5 5
2 3 3
```

For a multi-dimensional row, give the dimension: plain `ELEMS grid` is the
size of the first dimension (2 here), not the total count of 6, as the ga68
manual documents.

| Algol 68 | C | Python |
|---|---|---|
| `UPB s` (string from 1) | `strlen(s)` | `len(s)` |
| `ELEMS a` | `sizeof a / sizeof a[0]` (fixed arrays only) | `len(a)` |
| `2 UPB grid` | (known at compile time) | `len(grid[0])` |

## Strings

| Operator | Operands → result | Meaning | Example |
|---|---|---|---|
| `+` | `string` or `char`, `string` or `char` → `string` | join | `"a" + "b"` = `"ab"` |
| `*` | `string` or `char`, `int` → `string` (either order) | repeat | `"ab" * 3` = `"ababab"` |
| `+:=` | `ref string`, `string` or `char` | append to a variable | `s +:= "!"` |
| `+=:` | `string` or `char`, `ref string` | prepend to a variable | `"ab" +=: s` |
| `*:=` | `ref string`, `int` | repeat a variable's contents | `s *:= 2` |
| `=`, `<`, … | `string`, `string` → `bool` | compare (see above) | `"apple" < "banana"` |

```algol68
begin
   string s := "cd";
   "ab" +=: s;
   s +:= "e";
   s +:= "!";
   puts (s + " " + "ab" * 3 + " " + "-" * 5 + "'n")
end
```

```text,output
abcde! ababab -----
```

More on strings, including slicing and searching, is in
[Strings, characters and output](strings.md).

## Complex numbers

| Operator | Operands → result | Meaning | Example |
|---|---|---|---|
| `I`, `+*` | `L real`, `L real` → `L compl` | make a complex number | `3 I 4` |
| `RE`, `IM` | `L compl` → `L real` | real and imaginary parts | `RE (3 I 4)` = 3.0 |
| `ABS` | `L compl` → `L real` | magnitude | `ABS (3 I 4)` = 5.0 |
| `ARG` | `L compl` → `L real` | angle in radians | `ARG (0 I 1)` = 1.5708 |
| `CONJ` | `L compl` → `L compl` | complex conjugate | `IM CONJ (3 I 4)` = -4.0 |
| `+ - * /` | `L compl`, `L compl` → `L compl` | arithmetic | `(3 I 4) * (3 I 4)` = `-7 I 24` |

```algol68
begin
   compl z = 3 I 4;
   compl square = z * z;
   puts (fixed (ABS z, 0, 1) + " " + fixed (RE square, 0, 1) + " " + fixed (IM square, 0, 1) + " " +
         fixed (IM CONJ z, 0, 1) + "'n")
end
```

```text,output
5.0 -7.0 24.0 -4.0
```

## Assignment operators

Each combines an operator with assignment; the left operand must be a
variable. The word forms are the same operators under another name.

| Symbol | Word form | Means | Works on |
|---|---|---|---|
| `+:=` | `PLUSAB` | `x := x + y` | numbers, strings |
| `-:=` | `MINUSAB` | `x := x - y` | numbers |
| `*:=` | `TIMESAB` | `x := x * y` | numbers, strings (repeat) |
| `/:=` | `DIVAB` | `x := x / y` | `real`, `compl` |
| `%:=` | `OVERAB` | `x := x % y` | `int` |
| `%*:=` | `MODAB` | `x := x MOD y` | `int` |
| `+=:` | `PLUSTO` | `y := x + y` | strings (prepend) |

```algol68
begin
   int x := 5;
   x PLUSAB 2; x TIMESAB 3; x -:= 1; x %:= 4; x %*:= 3;
   puts (whole (x, 0) + "'n")
end
```

```text,output
2
```

(5 + 2 = 7, × 3 = 21, − 1 = 20, ÷ 4 = 5, and 5 MOD 3 = 2.)

## Not available in ga68 yet

The Revised Report also defines `LEVEL`, and `UP`/`DOWN` on semaphores
(`sema`) for parallel clauses, and `compl` powers (`z ** 2`). The ga68 version
used for this guide rejects these with *no lowering routine installed for
construct*, meaning the compiler doesn't implement them yet. For a complex
power, multiply: `z * z`.

## Common procedures

These are procedures, so their arguments go in parentheses, separated by
commas.

| Procedure | Arguments → result | Meaning |
|---|---|---|
| `puts (s)` | `string` | write to standard output |
| `whole (n, width)` | `L int`, `int` → `string` | an integer as text; width 0 for no padding |
| `fixed (x, width, decimals)` | `L real`, `int`, `int` → `string` | a real as text with a fixed number of decimals |
| `sqrt (x)`, `exp (x)`, `ln (x)`, `log (x)` | `real` → `real` | square root, *e*ˣ, natural log, log base 10 |
| `sin (x)`, `cos (x)`, `tan (x)` | `real` → `real` | trigonometry, in radians |
| `arcsin (x)`, `arccos (x)`, `arctan (x)` | `real` → `real` | inverse trigonometry |
| `long_sqrt (x)`, `long_exp (x)`, … | `long real` → `long real` | the same for `long real` |
| `random` | → `real` | a pseudo-random number, at least 0 and below 1 |
| `char_in_string (c, pos, s)` | `char`, `ref int`, `string` → `bool` | is `c` in `s`? If so, `pos` is set to its first index |
| `argc`, `argv (i)` | → `int`; `int` → `string` | command-line arguments; `argv (1)` is the program name |
| `getenv (name)` | `string` → `string` | an environment variable, or `""` if it isn't set |

```algol68
begin
   int pos;
   puts (fixed (sqrt (2), 0, 4) + " " + fixed (ln (10), 0, 4) + " " + fixed (log (1000), 0, 1) + " " +
         fixed (arctan (1) * 4, 0, 4) + " " + fixed (long_sqrt (long 2), 0, 12) + "'n");
   puts ((char_in_string ("l", pos, "hello") | whole (pos, 0) | "none") + " " +
         (char_in_string ("z", pos, "hello") | whole (pos, 0) | "none") + "'n")
end
```

```text,output
1.4142 2.3026 3.0 3.1416 1.414213562373
3 none
```

Width rules for `whole` and `fixed` (a positive width adds a `+`, width 0
drops the zero before the point) are in
[Strings, characters and output](strings.md#output).

## Constants

| Name | Mode | Value in ga68 |
|---|---|---|
| `max_int`, `min_int` | `int` | 2147483647, -2147483648 |
| `long_max_int` | `long int` | 9223372036854775807 |
| `pi` | `real` | 3.14159… (also `long_pi`) |
| `small_real` | `real` | about 1.19 × 10⁻⁷: the smallest `x` with `1 + x /= 1` |
| `bits_width` | `int` | 32 |
| `max_abs_char` | `int` | 1114111, the largest character code |
| `blank` | `char` | `" "` |
| `flip`, `flop` | `char` | `"T"` and `"F"` |
| `eof_char` | `char` | what `getchar` gives at the end of input |
| `true`, `false`, `nil`, `skip`, `empty` | | reserved words, not names |

```algol68
begin
   puts (whole (max_int, 0) + " " + whole (long_max_int, 0) + " " + whole (bits_width, 0) + " " +
         whole (max_abs_char, 0) + " " + fixed (pi, 0, 5) + "'n")
end
```

```text,output
2147483647 9223372036854775807 32 1114111 3.14159
```

Remember that `int` is only 32 bits and overflow wraps silently: for counts
that may grow large, use `long int`.
