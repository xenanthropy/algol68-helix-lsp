# Modes (types)

Algol 68 calls types **modes**. A handful are built in, and every other mode is
made from them with a few constructors: `ref` (reference), `[ ]` (row, i.e.
array), `struct`, `union` and `proc`. This chapter covers the built-in modes
and the conversions between them; later chapters cover the constructors.

## The standard modes

| Mode | What it holds | Literals (*denotations*) | C | Python |
|---|---|---|---|---|
| `int` | a whole number (32-bit in ga68) | `42`, `0`, `1000000` | `int` | `int` |
| `real` | a floating-point number (single precision in ga68) | `3.14`, `.5`, `1e10`, `2.5e-3` | `float` | `float`* |
| `bool` | true or false | `true`, `false` | `bool` | `bool` |
| `char` | one character | `"A"`, `"'n"` | `char` | `str` of length 1 |
| `string` | text (a flexible row of `char`) | `"hello"`, `""` | `char *` | `str` |
| `bits` | a word of bits (32 in ga68) | `16rff`, `2r1010`, `8r777` | `unsigned` | `int` |
| `compl` | a complex number | built with `I`: `3 I 4` | `float complex` | `complex` |
| `void` | no value | | `void` | `None` |

\* Python's `float` is double precision; the closest Algol 68 mode is `long real`, see below.

Here are the most common ones in use:

```algol68
begin
   int count = 42;
   real ratio = 1.5;
   bool done = false;
   char initial = "A";
   string name = "Ada";
   puts (whole (count, 0) + " " + fixed (ratio, 0, 2) + " " +
         (done | "true" | "false") + " " + initial + " " + name + "'n")
end
```

```text,output
42 1.50 false A Ada
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdbool.h>
#include <stdio.h>

int main(void) {
    int count = 42;
    float ratio = 1.5f;
    bool done = false;
    char initial = 'A';
    const char *name = "Ada";
    printf("%d %.2f %s %c %s\n", count, ratio, done ? "true" : "false", initial, name);
    return 0;
}
```

```python
count = 42
ratio = 1.5
done = False
initial = "A"
name = "Ada"
print(f"{count} {ratio:.2f} {'true' if done else 'false'} {initial} {name}")
```

</details>

Some details worth knowing:

- **There is no built-in way to print a `bool`.** The usual idiom is the brief
  conditional `(done | "true" | "false")`; see
  [Choosing](choices.md).
- **A one-character string literal is a `char`.** `"A"` has mode `char`;
  `"AB"` has mode `string`. A `char` is accepted wherever a `string` is wanted
  (`string s = "A"` is fine), but not everywhere: this matters for
  [unions](structures.md#unions).
- **`string` is not a separate kind of thing**: it is `flex [] char`, a row of
  characters that can change length. Compiler messages call it `[] char`.

## Sizes: `long` and `short`

`int` and `real` come in more than one size, chosen with `long` (bigger) and
`short` (smaller). In ga68:

| Mode | Size | Range or precision |
|---|---|---|
| `int` | 32 bits | up to `max_int` = 2147483647 |
| `long int` | 64 bits | up to `long_max_int` = 9223372036854775807 |
| `real` | 32 bits (like C's `float`) | about 7 significant digits |
| `long real` | 64 bits (like C's `double`) | about 16 significant digits |

**For numeric work, use `long real`**: plain `real` is single precision, which
surprises people coming from C (`double`) or Python. Compare:

```algol68
begin
   real third = 1 / 3;
   long real precise_third = long 1 / long 3;
   puts (fixed (third, 0, 12) + "'n");
   puts (fixed (precise_third, 0, 12) + "'n")
end
```

```text,output
.333333349227
.333333333333
```

(`fixed (x, 0, 12)` prints 12 decimals; it leaves out the zero before the
point. [Strings, characters and output](strings.md) explains the formatting
procedures.)

Sizes don't mix automatically. A `long int` can't be multiplied by an `int`:
you write `long` before a literal to make a `long` literal, and convert
existing values with the operators `LENG` (to the next size up) and `SHORTEN`
(down):

```algol68
begin
   long int factorial := long 1;
   for i to 20 do factorial *:= LENG i od;
   puts (whole (factorial, 0) + "'n");
   puts (whole (max_int, 0) + " " + whole (long_max_int, 0) + "'n")
end
```

```text,output
2432902008176640000
2147483647 9223372036854775807
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <limits.h>
#include <stdio.h>

int main(void) {
    long long factorial = 1;
    for (int i = 1; i <= 20; i++) factorial *= i;
    printf("%lld\n", factorial);
    printf("%d %lld\n", INT_MAX, LLONG_MAX);
    return 0;
}
```

```python
import math

# Python integers never overflow, so there is no maximum; these are the
# limits of 32- and 64-bit integers for comparison.
print(math.factorial(20))
print(2**31 - 1, 2**63 - 1)
```

</details>

20! doesn't fit in an `int`, which is why the loop uses `long int`.

## Conversions

Algol 68 converts automatically only when nothing can be lost:

- **`int` to `real`** happens wherever a `real` is expected (*widening*).
- **`real` to `int`** never happens by itself. Choose how to round: `ROUND`
  (to the nearest, halves away from zero) or `ENTIER` (down, like `floor`).
- **`char` and `int`**: `ABS c` gives the character code, `REPR n` the
  character with that code.
- **`/` always gives a `real`**, even between two `int`s. Integer division has
  its own operator, `%` (also written `OVER`); see
  [Formulas](formulas.md).

```algol68
begin
   int n = 7;
   real half = n / 2;
   real widened = n;
   int rounded = ROUND half, floored = ENTIER half;
   char c = "a";
   puts (fixed (half, 0, 1) + " " + fixed (widened, 0, 1) + " " +
         whole (rounded, 0) + " " + whole (floored, 0) + "'n");
   puts (whole (ABS c, 0) + " " + REPR (ABS c + 1) + "'n")
end
```

```text,output
3.5 7.0 4 3
97 b
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <math.h>
#include <stdio.h>

int main(void) {
    int n = 7;
    float half = n / 2.0f;
    float widened = n;
    int rounded = (int)lroundf(half), floored = (int)floorf(half);
    char c = 'a';
    printf("%.1f %.1f %d %d\n", half, widened, rounded, floored);
    printf("%d %c\n", c, c + 1);
    return 0;
}
```

```python
import math

n = 7
half = n / 2
widened = float(n)
rounded, floored = math.floor(half + 0.5), math.floor(half)
c = "a"
print(f"{half:.1f} {widened:.1f} {rounded} {floored}")
print(f"{ord(c)} {chr(ord(c) + 1)}")
```

</details>

Trying to put a `real` into an `int` without saying how is an error:

```algol68,error
begin
   real x = 2.7;
   int n := x;
   skip
end
```

ga68 reports *real cannot be coerced to int in a strong-unit*: no automatic
conversion goes that way.

## Naming a mode

`mode` gives a mode a new name, like `typedef` in C:

```algol68
begin
   mode Meters = real, Seconds = real;
   Meters distance = 100;
   Seconds time = 9.58;
   puts (fixed (distance / time, 0, 2) + "'n")
end
```

```text,output
10.44
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

typedef float Meters;
typedef float Seconds;

int main(void) {
    Meters distance = 100;
    Seconds time = 9.58f;
    printf("%.2f\n", distance / time);
    return 0;
}
```

```python
Meters = float
Seconds = float

distance: Meters = 100
time: Seconds = 9.58
print(f"{distance / time:.2f}")
```

</details>

As with `typedef`, the new name is only another name: `Meters` and `Seconds`
are both just `real`, and the compiler won't stop you mixing them. Modes become
genuinely new when they are built with `struct` or `union` (see
[Structures and unions](structures.md)). Mode names are bold words, so they
start with a capital letter.

## Bits

`bits` is a fixed-size row of bits (32 in ga68), for flags and bit
manipulation. Denotations give a radix (2, 4, 8, 16, or 10) followed by `r`:

```algol68
begin
   bits flags := 2r0101;
   flags := flags OR 2r1000;
   puts (whole (ABS flags, 0) + " " + whole (ABS (flags SHL 1), 0) + " " +
         whole (ABS (flags AND 16r6), 0) + "'n")
end
```

```text,output
13 26 4
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    unsigned flags = 0x5;
    flags = flags | 0x8;
    printf("%u %u %u\n", flags, flags << 1, flags & 0x6);
    return 0;
}
```

```python
flags = 0b0101
flags = flags | 0b1000
print(flags, flags << 1, flags & 0x6)
```

</details>

`ABS` turns `bits` into an `int`, and `BIN` turns an `int` into `bits`. Note
that hexadecimal digits must be lowercase (`16rff`, not `16rFF`), and that
`ELEM`, which tests a single bit, counts from the **most significant** end:
`1 ELEM b` is the leftmost bit and `bits_width ELEM b` the rightmost.
