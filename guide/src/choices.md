# Choosing: if and case

## Conditional clauses

```algol68
begin
   for temperature from -10 by 15 to 35 do
      string feel = if temperature < 0 then "freezing"
                    elif temperature < 15 then "cold"
                    elif temperature < 25 then "pleasant"
                    else "hot"
                    fi;
      puts (whole (temperature, 0) + ": " + feel + "'n")
   od
end
```

```text,output
-10: freezing
5: cold
20: pleasant
35: hot
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    for (int temperature = -10; temperature <= 35; temperature += 15) {
        const char *feel;
        if (temperature < 0) feel = "freezing";
        else if (temperature < 15) feel = "cold";
        else if (temperature < 25) feel = "pleasant";
        else feel = "hot";
        printf("%d: %s\n", temperature, feel);
    }
    return 0;
}
```

```python
for temperature in range(-10, 36, 15):
    if temperature < 0:
        feel = "freezing"
    elif temperature < 15:
        feel = "cold"
    elif temperature < 25:
        feel = "pleasant"
    else:
        feel = "hot"
    print(f"{temperature}: {feel}")
```

</details>

The keywords are `if`, `then`, `elif`, `else` and `fi` (*if* backwards). The
condition needs no parentheses, and each part may hold several statements
separated by `;`. As in Python, `elif` avoids nesting.

The important difference from C and Python is that **a conditional clause is
an expression**: it yields the value of whichever branch ran, so `feel` above
can be a constant declared directly from it, with no variable assigned in
three places. This is why Algol 68 has no separate `?:` operator.

When the result isn't used, the `else` part is optional:

```algol68,fragment
int x := 0;
if x = 0 then x := 1 fi;
skip
```

## The brief form

Every `if … fi` can also be written with parentheses and bars:

| Long form | Brief form |
|---|---|
| `if c then a else b fi` | `(c \| a \| b)` |
| `if c1 then a elif c2 then b else d fi` | `(c1 \| a \|: c2 \| b \| d)` |

The brief form is common for short choices inside an expression, especially
when printing:

```algol68
begin
   for n from -1 to 1 do
      puts ((n < 0 | "negative" |: n = 0 | "zero" | "positive") + "'n")
   od
end
```

```text,output
negative
zero
positive
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    for (int n = -1; n <= 1; n++)
        printf("%s\n", n < 0 ? "negative" : n == 0 ? "zero" : "positive");
    return 0;
}
```

```python
for n in range(-1, 2):
    print("negative" if n < 0 else "zero" if n == 0 else "positive")
```

</details>

`(done | "true" | "false")` is the usual way to turn a `bool` into text.

## Case clauses

A `case` clause chooses by an **integer**, counting from 1:

```algol68
begin
   for day from 0 to 8 do
      string name = case day in "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"
                    out "?"
                    esac;
      puts (name + " ")
   od;
   puts ("'n")
end
```

```text,output
? Mon Tue Wed Thu Fri Sat Sun ? 
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    const char *names[] = {"Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"};
    for (int day = 0; day <= 8; day++) {
        const char *name = (day >= 1 && day <= 7) ? names[day - 1] : "?";
        printf("%s ", name);
    }
    printf("\n");
    return 0;
}
```

```python
names = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
for day in range(0, 9):
    name = names[day - 1] if 1 <= day <= 7 else "?"
    print(name, end=" ")
print()
```

</details>

- `case e in a, b, c out d esac` yields `a` when `e` is 1, `b` when 2, `c`
  when 3, and `d` otherwise. Each alternative is a single unit (use
  `begin … end` or parentheses for more), and there is no fall-through.
- The `out` part is optional when nothing is needed for other values.
- **Only integers can be chosen on.** There are no labelled cases as in C's
  `switch` or Python's `match`: to choose on a `char`, a `string`, or ranges
  of numbers, use `if … elif … fi`. (A `case` clause can also choose on the
  mode of a union value; see [Structures and unions](structures.md#unions).)

`ouse` (*else if* for case: `out` + `case`) tries a second integer when the
first one is out of range:

```algol68
begin
   for n to 6 do
      puts ((case n in "a", "b" ouse n - 2 in "c", "d" out "z" esac) + " ")
   od;
   puts ("'n")
end
```

```text,output
a b c d z z 
```

`case` has a brief form too: `(n | "one", "two" | "many")` is
`case n in "one", "two" out "many" esac`.
