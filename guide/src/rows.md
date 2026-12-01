# Rows (arrays)

Algol 68 calls arrays **rows** (or *multiple values*). A row has a lower and
an upper bound for each dimension, and the bounds are part of the value: a
row always knows its own size.

## Declaring rows

```algol68
begin
   [1:5] int squares;
   for i from LWB squares to UPB squares do squares[i] := i * i od;

   [] int primes = (2, 3, 5, 7, 11);

   puts (whole (squares[4], 0) + " " + whole (UPB squares, 0) + " " +
         whole (primes[1], 0) + " " + whole (UPB primes, 0) + "'n")
end
```

```text,output
16 5 2 5
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    int squares[5];
    for (int i = 0; i < 5; i++) squares[i] = (i + 1) * (i + 1);

    const int primes[] = {2, 3, 5, 7, 11};
    int nprimes = sizeof primes / sizeof primes[0];

    printf("%d %d %d %d\n", squares[3], 5, primes[0], nprimes);
    return 0;
}
```

```python
squares = [i * i for i in range(1, 6)]
primes = (2, 3, 5, 7, 11)
print(squares[3], len(squares), primes[0], len(primes))
```

</details>

- **`[1:5] int squares`** declares a row variable of five `int`s, indexed 1
  to 5. Any bounds are allowed (`[0:9]`, `[-3:3]`), and they may be
  computed at run time: `[n] real samples` is a row of `n` reals, indexed
  from 1 (`[n]` is short for `[1:n]`).
- **`[] int primes = (2, 3, 5, 7, 11)`** is a constant row. `(2, 3, 5, 7,
  11)` is a *row display*, the Algol 68 array literal; a display's bounds are
  always 1 to its length. `[]` without bounds means "a row of any size", as
  in parameter modes.
- **`LWB a` and `UPB a`** give the lower and upper bounds. With the default
  lower bound of 1, `UPB a` is the length.
- **Indexing uses square brackets**, `squares[4]`, and is checked: reading
  `primes[6]` stops the program with *runtime error: bound 6 out of range
  [1:5]* instead of reading random memory.

Note the off-by-one difference from C and Python: Algol 68 rows usually start
at 1, so the fourth square is `squares[4]`, where C and Python write `[3]`.
For loops over a row, `for i from LWB a to UPB a` works whatever the bounds
are.

## Rows are values

Assigning a row copies its elements, and the bounds must match:

```algol68
begin
   [] int original = (1, 2, 3);
   [3] int copy := original;
   copy[1] := 99;
   puts (whole (original[1], 0) + " " + whole (copy[1], 0) + "'n")
end
```

```text,output
1 99
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>
#include <string.h>

int main(void) {
    const int original[] = {1, 2, 3};
    int copy[3];
    memcpy(copy, original, sizeof copy);
    copy[0] = 99;
    printf("%d %d\n", original[0], copy[0]);
    return 0;
}
```

```python
original = [1, 2, 3]
copy = list(original)  # a plain `copy = original` would share the list
copy[0] = 99
print(original[0], copy[0])
```

</details>

Assigning a row of a different size to a fixed-size row variable is a
run-time error (*multiple bounds mismatch in assignation*). So is assigning a
display to a row that doesn't start at 1: a `[0:2] int` can't be given
`(7, 8, 9)`, because the display's bounds are `[1:3]`.

## Flexible rows

A **`flex`** row variable changes its bounds to match whatever is assigned to
it, so it can grow and shrink:

```algol68
begin
   flex [1:0] int numbers;
   puts (whole (UPB numbers, 0) + " ");
   numbers := (5, 10, 15);
   puts (whole (UPB numbers, 0) + " ");

   { grow by one: make a bigger row, copy, then assign }
   [UPB numbers + 1] int bigger;
   bigger[:UPB numbers] := numbers;
   bigger[UPB bigger] := 20;
   numbers := bigger;
   puts (whole (UPB numbers, 0) + " " + whole (numbers[4], 0) + "'n")
end
```

```text,output
0 3 4 20
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>
#include <stdlib.h>

int main(void) {
    int n = 0;
    int *numbers = NULL;
    printf("%d ", n);
    n = 3;
    numbers = malloc(n * sizeof *numbers);
    numbers[0] = 5; numbers[1] = 10; numbers[2] = 15;
    printf("%d ", n);
    numbers = realloc(numbers, (n + 1) * sizeof *numbers);
    numbers[n++] = 20;
    printf("%d %d\n", n, numbers[3]);
    free(numbers);
    return 0;
}
```

```python
numbers = []
print(len(numbers), end=" ")
numbers = [5, 10, 15]
print(len(numbers), end=" ")
numbers.append(20)
print(len(numbers), numbers[3])
```

</details>

`flex [1:0] int` starts empty: upper bound 0, below the lower bound 1. There
is no `append`; you build the new row and assign it, as shown. **`string`
is a flexible row**: it is defined as `flex [1:0] char`, which is why
strings can change length, and why `UPB s` is a string's length.

## Slices

Part of a row is selected with a *trimmer*, `lower:upper`. Either bound may
be left out to mean "from the start" or "to the end". Note that **a slice is
renumbered to start at 1**:

```algol68
begin
   [] int a = (10, 20, 30, 40, 50);
   [] int middle = a[2:4];
   [] int head = a[:2], tail = a[4:];
   puts (whole (middle[1], 0) + " " + whole (LWB middle, 0) + ".." +
         whole (UPB middle, 0) + " " + whole (UPB head, 0) + " " + whole (tail[1], 0) + "'n")
end
```

```text,output
20 1..3 2 40
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    int a[] = {10, 20, 30, 40, 50};
    int *middle = a + 1; /* elements 1..3 in 0-based terms */
    printf("%d %d..%d %d %d\n", middle[0], 1, 3, 2, a[3]);
    return 0;
}
```

```python
a = [10, 20, 30, 40, 50]
middle = a[1:4]
head, tail = a[:2], a[3:]
print(middle[0], f"{1}..{len(middle)}", len(head), tail[0])
```

</details>

To keep or choose the numbering, add `@` (or `at`) and the new lower bound:
`a[2:4 @ 2]` has bounds 2 to 4. A slice of a variable can be assigned to, as
in `bigger[:UPB numbers] := numbers` above.

## Two dimensions and more

A row can have several dimensions, separated by commas:

```algol68
begin
   [1:3, 1:4] int table;
   for i to 1 UPB table do
      for j to 2 UPB table do table[i, j] := i * 10 + j od
   od;
   [] int second_row = table[2, ];
   puts (whole (table[3, 4], 0) + " " + whole (2 UPB table, 0) + " " +
         whole (second_row[1], 0) + "'n")
end
```

```text,output
34 4 21
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    int table[3][4];
    for (int i = 0; i < 3; i++)
        for (int j = 0; j < 4; j++) table[i][j] = (i + 1) * 10 + (j + 1);
    int *second_row = table[1];
    printf("%d %d %d\n", table[2][3], 4, second_row[0]);
    return 0;
}
```

```python
table = [[i * 10 + j for j in range(1, 5)] for i in range(1, 4)]
second_row = table[1]
print(table[2][3], len(table[0]), second_row[0])
```

</details>

- `table[i, j]` indexes, with one subscript per dimension.
- `1 UPB table` and `2 UPB table` are the upper bounds of the first and second
  dimensions: `UPB` and `LWB` can be dyadic, with the dimension on the left.
- `table[2, ]` is the whole second row, a one-dimensional slice. `table[, 3]`
  would be the third column.

A **row of rows**, `[] [] int`, is different: each element is a separate row
and can have its own length:

```algol68
begin
   [] [] int triangle = ((1), (2, 3), (4, 5, 6));
   puts (whole (UPB triangle[3], 0) + " " + whole (triangle[2][2], 0) + "'n")
end
```

```text,output
3 3
```

(`(1)` is a one-element row here: where a row is expected, a single value is
turned into a row of one.)
