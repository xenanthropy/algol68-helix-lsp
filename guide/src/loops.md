# Loops

Algol 68 has a single loop construct, the *loop clause*, made of optional
parts in a fixed order:

```algol68,nocheck
for counter from start by step to limit while condition do body od
```

Every part except `do … od` may be left out, which gives all the familiar
kinds of loop:

| Loop | Algol 68 | C | Python |
|---|---|---|---|
| counting | `for i from 1 to 10 do … od` | `for (i = 1; i <= 10; i++)` | `for i in range(1, 11):` |
| counting from 1 | `for i to 10 do … od` | | |
| with a step | `for i from 10 by -2 to 0 do … od` | `for (i = 10; i >= 0; i -= 2)` | `for i in range(10, -1, -2):` |
| n times | `to 3 do … od` | `for (int k = 0; k < 3; k++)` | `for _ in range(3):` |
| while | `while x > 0 do … od` | `while (x > 0)` | `while x > 0:` |
| counting with a condition | `for i to n while ok do … od` | `for (i = 1; i <= n && ok; i++)` | |
| forever | `do … od` | `for (;;)` | `while True:` |

`from` defaults to 1 and `by` to 1. A loop whose limit is already passed
doesn't run at all: `for i from 5 to 1 do … od` does nothing.

## Counting loops

```algol68
begin
   int total := 0;
   for i from 10 by -3 to 1 do
      puts (whole (i, 0) + " ");
      total +:= i
   od;
   puts ("= " + whole (total, 0) + "'n")
end
```

```text,output
10 7 4 1 = 22
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    int total = 0;
    for (int i = 10; i >= 1; i -= 3) {
        printf("%d ", i);
        total += i;
    }
    printf("= %d\n", total);
    return 0;
}
```

```python
total = 0
for i in range(10, 0, -3):
    print(i, end=" ")
    total += i
print(f"= {total}")
```

</details>

The counter, `i` here, is declared by the loop itself. It is a **constant
inside the body** (assigning to it is an error) and it **doesn't exist after
the loop**. The limit is worked out once, before the loop starts.

## While loops

A `while` part is checked before each round:

```algol68
begin
   int n := 1;
   while n < 1000 do n *:= 2 od;
   puts (whole (n, 0) + "'n")
end
```

```text,output
1024
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    int n = 1;
    while (n < 1000) n *= 2;
    printf("%d\n", n);
    return 0;
}
```

```python
n = 1
while n < 1000:
    n *= 2
print(n)
```

</details>

The `while` part is a small block of its own: it may contain declarations and
several steps, and its last unit is the condition. That lets a loop compute
something, test it, and use it in the body, without repeating the computation.
This counts the steps of the Collatz sequence starting at 27:

```algol68
begin
   int n := 27, steps := 0;
   while int next = (ODD n | 3 * n + 1 | n % 2);
         n /= 1
   do
      n := next;
      steps +:= 1
   od;
   puts (whole (steps, 0) + "'n")
end
```

```text,output
111
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    int n = 27, steps = 0;
    while (n != 1) {
        int next = (n % 2 != 0) ? 3 * n + 1 : n / 2;
        n = next;
        steps++;
    }
    printf("%d\n", steps);
    return 0;
}
```

```python
n, steps = 27, 0
while n != 1:
    n = 3 * n + 1 if n % 2 else n // 2
    steps += 1
print(steps)
```

</details>

## Counting with a condition

`for` and `while` combine: the loop counts, and stops early as soon as the
condition fails. This finds the position of the first number above 5:

```algol68
begin
   [] int values = (3, 8, 1, 9, 4);
   int found := 0;
   for i to UPB values while found = 0 do
      if values[i] > 5 then found := i fi
   od;
   puts (whole (found, 0) + "'n")
end
```

```text,output
2
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    int values[] = {3, 8, 1, 9, 4};
    int found = 0;
    for (int i = 1; i <= 5 && found == 0; i++)
        if (values[i - 1] > 5) found = i;
    printf("%d\n", found);
    return 0;
}
```

```python
values = [3, 8, 1, 9, 4]
found = 0
for i, value in enumerate(values, start=1):
    if value > 5:
        found = i
        break
print(found)
```

</details>

`UPB values` is the upper bound of the row (its last index); Algol 68 rows
start at 1 by default. See [Rows](rows.md).

## Leaving a loop early

There is no `break` or `continue`. The usual ways to stop early are:

- a `while` condition, as above (the cleanest);
- a jump to a label after the loop, with `goto` (or `go to`).

A label is an identifier followed by a colon, placed before a statement:

```algol68
begin
   int i := 0;
   do
      i +:= 1;
      if i * i > 50 then goto finished fi
   od;
finished:
   puts (whole (i, 0) + "'n")
end
```

```text,output
8
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    int i = 0;
    for (;;) {
        i++;
        if (i * i > 50) break;
    }
    printf("%d\n", i);
    return 0;
}
```

```python
i = 0
while True:
    i += 1
    if i * i > 50:
        break
print(i)
```

</details>

A label may only stand before a statement, not before a declaration. To
"continue", put the rest of the body in an `if`.

## Loops have no value

Unlike `if` and `case`, a loop yields nothing (`void`), so it can't be used
as an expression. To compute a value with a loop, put it in a block that ends
with the result:

```algol68
begin
   int sum_of_squares = begin
                           int s := 0;
                           for i to 10 do s +:= i * i od;
                           s
                        end;
   puts (whole (sum_of_squares, 0) + "'n")
end
```

```text,output
385
```
