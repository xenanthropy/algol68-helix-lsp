# Formulas and the standard operators

A *formula* is an expression made of operators and operands: `a + b * c`.
Algol 68's standard operators are mostly what you'd expect, with a few
important differences in meaning and in precedence. This chapter covers the
everyday ones; [Standard operators and procedures](standard-operators.md)
lists all of them, with the modes each one takes.

## Arithmetic

```algol68
begin
   int a = 17, b = 5;
   puts (whole (a + b, 0) + " " + whole (a - b, 0) + " " + whole (a * b, 0) + "'n");
   puts (whole (a % b, 0) + " " + whole (a MOD b, 0) + " " +
         fixed (a / b, 0, 1) + " " + whole (b ** 2, 0) + "'n")
end
```

```text,output
22 12 85
3 2 3.4 25
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    int a = 17, b = 5;
    printf("%d %d %d\n", a + b, a - b, a * b);
    printf("%d %d %.1f %d\n", a / b, a % b, (float)a / b, b * b);
    return 0;
}
```

```python
a, b = 17, 5
print(a + b, a - b, a * b)
print(a // b, a % b, f"{a / b:.1f}", b**2)
```

</details>

The table below lists what each operator means. **Watch out for `%`**: in
Algol 68 it is *division*, not remainder.

| Algol 68 | Means | C | Python |
|---|---|---|---|
| `a / b` | division, always giving a `real` | `(double)a / b` | `a / b` |
| `a % b`, `a OVER b` | integer division, truncating toward zero | `a / b` | `int(a / b)` |
| `a MOD b`, `a %* b` | remainder, never negative | — | `a % b` (for positive `b`) |
| `a ** b`, `a ^ b` | power | `pow(a, b)` | `a ** b` |
| `ABS a` | absolute value | `abs(a)` | `abs(a)` |
| `SIGN a` | -1, 0 or 1 | — | — |
| `ODD a` | is `a` odd? | `a % 2 != 0` | `a % 2 != 0` |
| `ROUND x`, `ENTIER x` | `real` to `int`: nearest, or down | `lround`, `floor` | `round`, `math.floor` |

With negative numbers the three languages disagree, so it's worth spelling
out:

| | Algol 68 | C | Python |
|---|---|---|---|
| -7 divided by 2 | `-7 % 2` = -3 | `-7 / 2` = -3 | `-7 // 2` = -4 |
| remainder of -7 by 2 | `-7 MOD 2` = 1 | `-7 % 2` = -1 | `-7 % 2` = 1 |

So Algol 68's division truncates like C, while its `MOD` is never negative,
like Python's `%`.

## Comparison and logic

| Algol 68 | Word form | C | Python |
|---|---|---|---|
| `=` | `EQ` | `==` | `==` |
| `/=` | `NE` | `!=` | `!=` |
| `<`, `<=`, `>`, `>=` | `LT`, `LE`, `GT`, `GE` | same | same |
| `AND` | | `&` (not `&&`!) | `&` |
| `OR` | | `\|` (not `\|\|`!) | `\|` |
| `NOT` | | `!` | `not` |
| `XOR` | | `^` | `^` |
| `andth` | | `&&` | `and` |
| `orel` | | `\|\|` | `or` |

In a formula, `=` compares, and assignment is always `:=`, so the two can't be
confused as they are in C (`if (x = 0)`). `=` has one other job: in a
declaration it means *is defined as*, as in `int limit = 10`, `mode Point = …`
or `proc square = …`. That isn't an assignment: nothing is stored that could
change later, `limit` simply *is* 10 (see [Declarations](declarations.md)).
A declaration always starts with a mode or a keyword such as `proc`, so the
compiler, and you, can always tell which `=` is meant.

**`AND` and `OR` always evaluate both operands**, unlike `&&` and `and`. When
the right-hand side is only safe to evaluate if the left-hand side was true,
use ga68's short-circuit forms `andth` and `orel`:

```algol68
begin
   int divisor = 0;
   bool big = divisor /= 0 andth 10 % divisor > 1;
   puts ((big | "big" | "not big") + "'n")
end
```

```text,output
not big
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdbool.h>
#include <stdio.h>

int main(void) {
    int divisor = 0;
    bool big = divisor != 0 && 10 / divisor > 1;
    printf("%s\n", big ? "big" : "not big");
    return 0;
}
```

```python
divisor = 0
big = divisor != 0 and 10 // divisor > 1
print("big" if big else "not big")
```

</details>

With `AND` instead of `andth`, that program divides by zero and crashes.

Strings and characters compare too, alphabetically: `"apple" < "banana"` is
true.

## Precedence

Algol 68 gives each dyadic (two-operand) operator a **priority** from 1 to 9;
higher binds tighter. Every **monadic** (one-operand) operator binds tighter
than any dyadic one.

| Priority | Operators |
|---|---|
| 9 | `I` (makes a `compl`), `+*` |
| 8 | `**`, `^`, `UPB`, `LWB`, `SHL`, `SHR`, `UP`, `DOWN`, `ELEMS` |
| 7 | `*`, `/`, `%`, `%*`, `OVER`, `MOD`, `ELEM`, `SET`, `CLEAR`, `TEST` |
| 6 | `+`, `-` |
| 5 | `<`, `<=`, `>`, `>=` |
| 4 | `=`, `/=` |
| 3 | `AND`, `XOR` |
| 2 | `OR` |
| 1 | `+:=`, `-:=`, `*:=`, `/:=`, `%:=`, `%*:=` and their word forms |

Operators of equal priority group from the left. That, together with
"monadic first", gives two results that differ from Python:

```algol68
begin
   puts (whole (-2 ** 2, 0) + " " + whole (2 ** 3 ** 2, 0) + "'n")
end
```

```text,output
4 64
```

`-2 ** 2` is `(-2) ** 2` = 4, because the monadic minus applies first; in
Python `-2 ** 2` is -4. And `2 ** 3 ** 2` is `(2 ** 3) ** 2` = 64, where
Python computes `2 ** (3 ** 2)` = 512. Use parentheses whenever it matters.

The bold operators in this table (`SHL`, `ELEM`, `SET`, …) are explained in
[Standard operators and procedures](standard-operators.md), along with
the monadic ones such as `ABS`, `REPR` and `ROUND`.

You can choose the priority of operators you define yourself with `prio`; see
[Defining your own operators](operators.md).

## Assignment operators

Algol 68 is where `+=` and its relatives come from, though here they keep the
colon of `:=`:

| Algol 68 | Word form | Means |
|---|---|---|
| `x +:= 1` | `x PLUSAB 1` | `x := x + 1` |
| `x -:= 1` | `x MINUSAB 1` | `x := x - 1` |
| `x *:= 2` | `x TIMESAB 2` | `x := x * 2` |
| `x /:= 2` | `x DIVAB 2` | `x := x / 2` (for `real` variables) |
| `x %:= 2` | `x OVERAB 2` | `x := x % 2` |
| `x %*:= 2` | `x MODAB 2` | `x := x MOD 2` |
| `s +=: t` | `s PLUSTO t` | `t := s + t`: prepends, handy for strings |

`+:=` also works on strings, so `line +:= "more text"` appends.

An assignment is itself a unit that yields the variable, so assignments can
be chained like in C: `a := b := 0` sets both. The ordinary assignment `:=`
isn't an operator, so it has no priority: it always applies last, after the
whole right-hand side.
