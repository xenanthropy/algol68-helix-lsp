# Procedures

A **procedure** is what other languages call a function. It is declared with
`proc`, a name, `=`, and a *routine text*: the parameter list, the result
mode, a colon, and the body.

```algol68
begin
   proc square = (int n) int: n * n;

   proc hypotenuse = (real a, b) real:
      sqrt (a * a + b * b);

   proc greet = (string who) void:
      puts ("Hello, " + who + "!'n");

   greet ("Ada");
   puts (whole (square (12), 0) + " " + fixed (hypotenuse (3, 4), 0, 1) + "'n")
end
```

```text,output
Hello, Ada!
144 5.0
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <math.h>
#include <stdio.h>

int square(int n) { return n * n; }

float hypotenuse(float a, float b) { return sqrtf(a * a + b * b); }

void greet(const char *who) { printf("Hello, %s!\n", who); }

int main(void) {
    greet("Ada");
    printf("%d %.1f\n", square(12), hypotenuse(3, 4));
    return 0;
}
```

```python
import math


def square(n: int) -> int:
    return n * n


def hypotenuse(a: float, b: float) -> float:
    return math.sqrt(a * a + b * b)


def greet(who: str) -> None:
    print(f"Hello, {who}!")


greet("Ada")
print(square(12), f"{hypotenuse(3, 4):.1f}")
```

</details>

Reading the first declaration: `square` is a procedure taking `(int n)`,
yielding `int`, and its body is `n * n`.

- **The result is the value of the body.** There is no `return`: the body is
  a unit, and its value is what the call yields. For a longer body, use
  `begin … end` (or parentheses); its last unit is the result.
- **A `void` procedure yields nothing**, like a C `void` function.
- **Parameters of the same mode can share it**: `(real a, b)`.
- **Procedures are declared before use only by convention.** A declaration
  is visible throughout its block, so procedures may call each other in any
  order, recursion included.

## Calling, and procedures without parameters

Arguments go in parentheses, separated by commas: `hypotenuse (3, 4)`. Note
that `3` and `4` are `int`s and are widened to `real` automatically.

A procedure with no parameters is declared without a parameter list, and
**called without parentheses**:

```algol68
begin
   int calls := 0;
   proc next_ticket = int: calls +:= 1;
   int first = next_ticket;
   int second = next_ticket;
   puts (whole (first, 0) + " " + whole (second, 0) + "'n")
end
```

```text,output
1 2
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

static int calls = 0;

int next_ticket(void) { return ++calls; }

int main(void) {
    int first = next_ticket();
    int second = next_ticket();
    printf("%d %d\n", first, second);
    return 0;
}
```

```python
calls = 0


def next_ticket() -> int:
    global calls
    calls += 1
    return calls


first = next_ticket()
second = next_ticket()
print(first, second)
```

</details>

(`calls +:= 1` yields the variable `calls`, which is then dereferenced to its
new value: so `next_ticket` returns the incremented count.)

## Parameters are values; pass a name to modify

Parameters behave like identity declarations: inside the procedure, `n` *is*
the value passed in, and can't be assigned to. To let a procedure change the
caller's variable, the parameter's mode is `ref int`, a name of an int, and
the caller passes its variable:

```algol68
begin
   proc increment = (ref int counter) void: counter +:= 1;
   proc swap = (ref int a, b) void:
      begin int t = a; a := b; b := t end;

   int n := 5, m := 9;
   increment (n);
   swap (n, m);
   puts (whole (n, 0) + " " + whole (m, 0) + "'n")
end
```

```text,output
9 6
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

void increment(int *counter) { *counter += 1; }

void swap(int *a, int *b) {
    int t = *a;
    *a = *b;
    *b = t;
}

int main(void) {
    int n = 5, m = 9;
    increment(&n);
    swap(&n, &m);
    printf("%d %d\n", n, m);
    return 0;
}
```

```python
# Python can't pass a variable by reference; returning new values is the
# usual way.
def increment(counter: int) -> int:
    return counter + 1


n, m = 5, 9
n = increment(n)
n, m = m, n
print(n, m)
```

</details>

Compared with C there's no `&` at the call and no `*` inside: the mode
`ref int` says that a name is wanted, and Algol 68 passes the variable's name
and dereferences it where a value is needed.

## Rows as parameters

A parameter of mode `[] int` accepts a row of any length; `LWB` and `UPB`
give its bounds. A *row display* such as `(1, 2, 3, 4)` can be passed
directly:

```algol68
begin
   proc sum = ([] int values) int:
      begin
         int total := 0;
         for i from LWB values to UPB values do total +:= values[i] od;
         total
      end;
   puts (whole (sum ((1, 2, 3, 4)), 0) + "'n")
end
```

```text,output
10
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int sum(const int *values, int count) {
    int total = 0;
    for (int i = 0; i < count; i++) total += values[i];
    return total;
}

int main(void) {
    int values[] = {1, 2, 3, 4};
    printf("%d\n", sum(values, 4));
    return 0;
}
```

```python
def total(values: list[int]) -> int:
    result = 0
    for v in values:
        result += v
    return result


print(total([1, 2, 3, 4]))
```

</details>

Note the double parentheses in `sum ((1, 2, 3, 4))`: the outer pair is the
argument list, the inner pair the row display.

## Returning early

With no `return`, a procedure that wants to stop early either arranges its
body as a conditional, or jumps to a label at the end of its body, whose last
unit is the result:

```algol68
begin
   proc first_negative = ([] int values) int:
      begin
         int position := 0;
         for i from LWB values to UPB values do
            if values[i] < 0 then position := i; goto done fi
         od;
      done:
         position
      end;
   puts (whole (first_negative ((4, -2, 7, -1)), 0) + "'n")
end
```

```text,output
2
```

Often a loop with a `while` condition reads better than a jump; see
[Loops](loops.md#counting-with-a-condition).

## Procedures are values

A procedure has a mode like any other value: `proc (int) int` is "procedure
taking an int and yielding an int". So procedures can be stored in
variables, passed as arguments, and written anonymously as *routine texts*
(lambdas):

```algol68
begin
   proc apply_twice = (proc (int) int f, int x) int: f (f (x));
   proc add_one = (int n) int: n + 1;

   puts (whole (apply_twice (add_one, 5), 0) + " ");
   puts (whole (apply_twice ((int n) int: n * n, 3), 0) + "'n");

   proc (int) int operation := add_one;
   operation := (int n) int: n * 10;
   puts (whole (operation (4), 0) + "'n")
end
```

```text,output
7 81
40
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int apply_twice(int (*f)(int), int x) { return f(f(x)); }
int add_one(int n) { return n + 1; }
int square(int n) { return n * n; }
int times_ten(int n) { return n * 10; }

int main(void) {
    printf("%d ", apply_twice(add_one, 5));
    printf("%d\n", apply_twice(square, 3));  /* C has no lambdas */
    int (*operation)(int) = add_one;
    operation = times_ten;
    printf("%d\n", operation(4));
    return 0;
}
```

```python
def apply_twice(f, x):
    return f(f(x))


def add_one(n):
    return n + 1


print(apply_twice(add_one, 5), end=" ")
print(apply_twice(lambda n: n * n, 3))
operation = add_one
operation = lambda n: n * 10
print(operation(4))
```

</details>

`proc (int) int operation := add_one` is an ordinary variable declaration:
its mode is `proc (int) int`, and it holds a procedure.

Procedures can also be declared inside other procedures, and can use the
enclosing procedure's parameters and variables:

```algol68
begin
   proc scaled_sum = (int factor) int:
      begin
         proc scale = (int m) int: m * factor;
         scale (2) + scale (3)
      end;
   puts (whole (scaled_sum (10), 0) + "'n")
end
```

```text,output
50
```

**One limit:** a routine text may only be used while the block whose values
it uses still exists. Returning `(int x) int: x + n` from a procedure in
which `n` is a parameter, to make an "adder", is a *scope violation*: the
routine would outlive `n`. Python's closures and C++ lambdas that capture by
value allow this; Algol 68 doesn't promise it works. ga68 compiles it, and
warns about it with `-Wscope`.

## No default arguments

Every call must pass every argument; leaving one out is an error
(*incorrect number of arguments for proc (int, int) int*). There are two
usual substitutes:

- **A second procedure** that fills in the default and calls the first, such
  as `proc pad_default = (string s) string: pad (s, 8)`. It needs its own
  name, because procedures can't share a name (see below).
- **An optional parameter:** make the parameter a union with `void`, so the
  caller can pass `empty`, the one value of mode `void`, to mean "not given".
  A conformity `case` then supplies the default:

```algol68
begin
   mode MaybeInt = union (int, void);

   proc pad = (string s, MaybeInt width) string:
      begin
         int w = case width in (int n): n out 8 esac;   { 8 when not given }
         string result := s;
         while UPB result < w do result := " " + result od;
         result
      end;

   puts ("[" + pad ("ab", 5) + "] [" + pad ("ab", empty) + "]'n")
end
```

```text,output
[   ab] [      ab]
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

/* C has no default arguments either; a sentinel value is the usual trick. */
#define DEFAULT_WIDTH (-1)

void pad(char *out, const char *s, int width) {
    int w = width == DEFAULT_WIDTH ? 8 : width;
    sprintf(out, "%*s", w, s);
}

int main(void) {
    char a[32], b[32];
    pad(a, "ab", 5);
    pad(b, "ab", DEFAULT_WIDTH);
    printf("[%s] [%s]\n", a, b);
    return 0;
}
```

```python
def pad(s: str, width: int | None = None) -> str:
    w = 8 if width is None else width
    return s.rjust(w)


print(f"[{pad('ab', 5)}] [{pad('ab')}]")
```

</details>

`empty` plays the role of Python's `None` here, and the union mode says
exactly which values are allowed: an `int`, or nothing.

## No overloading

Two procedures in the same block can't share a name, even with different
parameter modes. Operators *can* be overloaded, which is one reason to define
an operator instead; see the next chapter.
