# Defining your own operators

In most languages the set of operators is fixed. In Algol 68, the operators
are just procedures with a different calling syntax, and you can add your
own, or give the existing ones new meanings for your own modes.

## A first operator

Here is a two-dimensional vector mode, with `+` defined for it, and a new
operator `DOT` for the dot product:

```algol68
begin
   mode Vec = struct (real x, y);

   op + = (Vec a, b) Vec: (x of a + x of b, y of a + y of b);

   prio DOT = 7;
   op DOT = (Vec a, b) real: x of a * x of b + y of a * y of b;

   Vec u = (1, 2), v = (3, 4);
   Vec w = u + v;
   puts (fixed (x of w, 0, 1) + " " + fixed (y of w, 0, 1) + " " +
         fixed (u DOT v, 0, 1) + "'n")
end
```

```text,output
4.0 6.0 11.0
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

typedef struct { float x, y; } Vec;

/* C has no operator overloading: the operators become functions. */
Vec vec_add(Vec a, Vec b) { return (Vec){a.x + b.x, a.y + b.y}; }
float vec_dot(Vec a, Vec b) { return a.x * b.x + a.y * b.y; }

int main(void) {
    Vec u = {1, 2}, v = {3, 4};
    Vec w = vec_add(u, v);
    printf("%.1f %.1f %.1f\n", w.x, w.y, vec_dot(u, v));
    return 0;
}
```

```python
from dataclasses import dataclass


@dataclass
class Vec:
    x: float
    y: float

    def __add__(self, other):
        return Vec(self.x + other.x, self.y + other.y)

    def dot(self, other):
        return self.x * other.x + self.y * other.y


u, v = Vec(1, 2), Vec(3, 4)
w = u + v
print(f"{w.x:.1f} {w.y:.1f} {u.dot(v):.1f}")
```

</details>

An operator declaration looks like a procedure declaration with `op` instead
of `proc`. The operands are the parameters, one for a **monadic** (prefix)
operator, two for a **dyadic** (infix) one. Then:

- `u + v` calls the routine with `a` = `u` and `b` = `v`;
- `+` on `int`s still means what it always did: the operand modes decide which
  `+` is used (*overloading*);
- a new dyadic operator must be given a **priority** with `prio` before it
  can be used, here 7, the same as `*`. Without it, ga68 reports
  *dyadic DOT has no priority declaration*. Existing operators like `+` already
  have one.

(`x of a` selects field `x` of `a`; see [Structures](structures.md).)

## Why operators are words

Algol 68 uses words as operator names all the time: `ABS`, `MOD`, `UPB`,
`NOT`, `ROUND`. They are *bold words*, written with a capital letter, so they
can't be confused with identifiers. You make your own the same way: `DOT`,
`DIST`, `Cross`, `Mod2`.

Think of a word operator as a function you call without parentheses:
`ABS x` is like `abs(x)`, and `u DOT v` like `dot(u, v)`. The two notations
are really equivalent in power. Choose an operator when the operation is
naturally written in a formula, especially for small modes like vectors,
fractions or complex numbers. Choose a procedure for everything else.

## Monadic operators

A monadic operator takes one operand and always binds tighter than any dyadic
one; it needs no priority:

```algol68
begin
   mode Vec = struct (int x, y);
   op - = (Vec a) Vec: (-x of a, -y of a);
   op - = (Vec a, b) Vec: (x of a - x of b, y of a - y of b);
   op NORM1 = (Vec a) int: ABS x of a + ABS y of a;

   Vec p = (5, 7), q = (1, 2);
   Vec r = -(p - q);
   puts (whole (x of r, 0) + " " + whole (y of r, 0) + " " + whole (NORM1 r, 0) + "'n")
end
```

```text,output
-4 -5 9
```

The same symbol can be both monadic and dyadic, as with `-` here.

## Priorities change meaning

The priority decides how a formula groups. Here the same addition is
declared twice under different names and priorities:

```algol68
begin
   prio LOW = 6;
   op LOW = (int a, b) int: a + b;
   prio HIGH = 8;
   op HIGH = (int a, b) int: a + b;
   puts (whole (2 LOW 3 * 4, 0) + " " + whole (2 HIGH 3 * 4, 0) + "'n")
end
```

```text,output
14 20
```

With priority 6, `2 LOW 3 * 4` groups like `2 + (3 * 4)`; with priority 8 it
groups like `(2 + 3) * 4`. The priorities of the standard operators are
listed in [Formulas](formulas.md#precedence).

## Symbol operators

Operators can also be made of symbols, but only in a particular pattern: a
first character from `% ^ & + - ~ ! ?` or `> < / = *`, then optionally one of
`> < / = *`, and then optionally `:=` or `=:`. So `<>`, `+=` and `*=:` are
possible operator symbols, while `++` and `&+` are not.

```algol68
begin
   prio <> = 4;
   op <> = (int a, b) bool: a /= b;
   puts ((3 <> 4 | "different" | "same") + "'n")
end
```

```text,output
different
```

## Extending the standard modes

Operators can be added for the standard modes too. The prelude already
defines `string * int` to repeat a string; this adds the other order:

```algol68
begin
   op * = (int n, string s) string:
      begin
         string result := "";
         to n do result +:= s od;
         result
      end;
   puts ("ab" * 3 + " " + 2 * "xy" + "'n")
end
```

```text,output
ababab xyxy
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>
#include <string.h>

void repeat(char *out, const char *s, int n) {
    out[0] = '\0';
    for (int i = 0; i < n; i++) strcat(out, s);
}

int main(void) {
    char a[16], b[16];
    repeat(a, "ab", 3);
    repeat(b, "xy", 2);
    printf("%s %s\n", a, b);
    return 0;
}
```

```python
print("ab" * 3 + " " + 2 * "xy")
```

</details>

## Operators are procedures

Underneath, an operator is a routine. You can see this in its declaration,
`op NAME = routine text`, and it means everything in
[Procedures](procedures.md) applies: the body is a unit whose value is the
result, operands behave like parameters, and an operand of mode `ref …` lets
an operator change a variable, which is how `+:=` itself is defined.
