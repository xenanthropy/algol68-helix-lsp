# Declarations: constants, variables and names

## Two kinds of declaration

Algol 68 has two ways to declare something, and the difference is one
character:

```algol68,fragment
real pi2 = 2 * pi;     { identity declaration: pi2 IS this value }
int count := 0;        { variable declaration: count is a variable }
skip
```

- **`=` makes a constant** (an *identity declaration*). `pi2` *is* 6.28…;
  it can never change. Unlike C's `#define` or `constexpr`, the value doesn't
  have to be known at compile time: `int n = some_procedure (x)` is fine.
- **`:=` makes a variable** (a *variable declaration*). `count` holds a value
  that can be replaced with `:=`. The initial value is optional: `int count;`
  declares a variable without one (don't rely on what it contains).

```algol68
begin
   real pi2 = 2 * pi;
   int count := 0;
   count +:= 5;
   count := count * 2;
   puts (whole (count, 0) + " " + fixed (pi2, 0, 4) + "'n")
end
```

```text,output
10 6.2832
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    const float pi2 = 2 * 3.14159265f;
    int count = 0;
    count += 5;
    count = count * 2;
    printf("%d %.4f\n", count, pi2);
    return 0;
}
```

```python
import math

PI2 = 2 * math.pi  # Python has no real constants; the capitals are a convention
count = 0
count += 5
count = count * 2
print(f"{count} {PI2:.4f}")
```

</details>

Use `=` whenever a value doesn't need to change. It documents intent, and the
compiler holds you to it:

```algol68,error
begin
   int limit = 10;
   limit := 20
end
```

The error is *int secondary does not yield a name*: `limit` is an `int`, not a
variable, so there is nothing to assign to. This is probably the message
newcomers see most often; it nearly always means "you assigned to a constant",
or wrote `=` where you meant `:=`.

Several things can be declared at once, separated by commas, but all must be
the same kind:

```algol68,fragment
int width = 80, height = 24;      { two constants }
int row := 1, column := 1;        { two variables }
skip
```

Mixing the two in one declaration (`int a = 1, b := 2`) is an error: write
two declarations instead.

## What a variable really is: names

The two declarations are not as different as they look. A variable
declaration is shorthand for an identity declaration of a **name**:

```algol68,fragment
int count := 0;
{ means exactly: }
ref int count2 = loc int := 0;
skip
```

Reading the second line from the right: `loc int` makes room for an `int`
(*generates* a new, empty variable) and yields its *name*, which is its
address; `:= 0` puts 0 in it; and `ref int count2 = …` declares `count2` as
a constant whose value is that name. So `count2` itself never changes; what
changes is the `int` it refers to.

A **name** is what C calls an address or pointer, and what other languages
call a reference or an lvalue. The mode `ref int` is "name of an int". When
you use a variable where its value is wanted, as in `count + 1`, the compiler
fetches the value automatically (*dereferencing*). When you assign, `:=`
needs a name on its left.

This is not just theory. Because a name is a value, you can give a variable a
second name:

```algol68
begin
   int x := 5;
   ref int also_x = x;
   also_x := 7;
   puts (whole (x, 0) + "'n")
end
```

```text,output
7
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    int x = 5;
    int *also_x = &x;
    *also_x = 7;
    printf("%d\n", x);
    return 0;
}
```

```python
# Python can't refer to a variable itself; a one-element list is the
# closest equivalent of a name.
x = [5]
also_x = x
also_x[0] = 7
print(x[0])
```

</details>

Unlike C, there's no `*` or `&`: whether `also_x` means "the name" or "the
value it refers to" is decided by context. [References and the
heap](references.md) goes further, including the one place where this
automatic behaviour can surprise you.

## `loc` and `heap`

`loc int` creates a variable that lives as long as the block it is declared
in, like a C local variable. `heap int` creates one that lives as long as
anything refers to it, and is reclaimed by the garbage collector, like
`malloc` without the `free`, or any object in Python. Ordinary variable
declarations use `loc`; you write `heap` explicitly when a variable must
outlive the block, typically for linked data structures.

## Scope

A declaration is visible from the start to the end of the block (Algol 68
says *range*) that contains it. An inner declaration with the same name hides
the outer one until its block ends:

```algol68
begin
   int x = 1;
   begin
      int x = 2;
      puts (whole (x, 0))
   end;
   puts (" " + whole (x, 0) + "'n")
end
```

```text,output
2 1
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    int x = 1;
    {
        int x = 2;
        printf("%d", x);
    }
    printf(" %d\n", x);
    return 0;
}
```

```python
# Python blocks don't have their own scope; a function does.
x = 1


def inner():
    x = 2
    print(x, end="")


inner()
print(f" {x}")
```

</details>

Blocks with their own declarations are everywhere: `begin … end` and
`( … )`, but also the parts of `if`, `case` and loops. A loop's counter, for
example, only exists inside the loop.

Declarations and statements can be mixed freely in a block, as in C99 and
later. The usual style is to declare things just before they are first
needed.
