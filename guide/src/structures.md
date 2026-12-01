# Structures and unions

## Structures

A `struct` mode groups named fields, like a C `struct` or a Python dataclass:

```algol68
begin
   mode Person = struct (string name, int age);

   Person ada := ("Ada", 36);
   age of ada +:= 1;
   name of ada +:= " Lovelace";
   puts (name of ada + ", " + whole (age of ada, 0) + "'n")
end
```

```text,output
Ada Lovelace, 37
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>
#include <string.h>

typedef struct {
    char name[32];
    int age;
} Person;

int main(void) {
    Person ada = {"Ada", 36};
    ada.age += 1;
    strcat(ada.name, " Lovelace");
    printf("%s, %d\n", ada.name, ada.age);
    return 0;
}
```

```python
from dataclasses import dataclass


@dataclass
class Person:
    name: str
    age: int


ada = Person("Ada", 36)
ada.age += 1
ada.name += " Lovelace"
print(f"{ada.name}, {ada.age}")
```

</details>

- **`mode Person = struct (string name, int age)`** declares the mode.
  Fields of the same mode can share it: `struct (real x, y)`.
- **`("Ada", 36)`** is a *structure display*: the field values in order. It
  needs to appear where the compiler knows which mode is wanted, as here on
  the right of a declaration. Elsewhere, such as in a formula, cast it:
  `Person ("Ada", 36)`.
- **Structures are values.** Assigning one copies all its fields, as in C;
  there is no sharing as with Python objects. (To share, use references; see
  [References and the heap](references.md).)
- There is no built-in `=` for structures. Define one with `op` if you need it.

## Field selection: the field comes first

This is the part that trips everyone up at first. To get field `age` of
`ada`, Algol 68 writes **the field first**:

| Algol 68 | Brief form | C, Python |
|---|---|---|
| `age of ada` | `age'ada` | `ada.age` |
| `x of centre of circle` | `x'centre'circle` | `circle.centre.x` |

Read `of` (and its short form `'`) as English *of*: "the age **of** Ada",
"the x **of** the centre **of** the circle". The order is the reverse of the
dot notation you are used to, so a chain reads from the inside out:

```algol68
begin
   mode Point = struct (real x, y);
   mode Circle = struct (Point centre, real radius);

   Circle c := ((1, 2), 3);
   y of centre of c := 5;
   puts (fixed (x'centre'c, 0, 1) + " " + fixed (y of centre of c, 0, 1) + " " +
         fixed (radius'c, 0, 1) + "'n")
end
```

```text,output
1.0 5.0 3.0
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

typedef struct { float x, y; } Point;
typedef struct { Point centre; float radius; } Circle;

int main(void) {
    Circle c = {{1, 2}, 3};
    c.centre.y = 5;
    printf("%.1f %.1f %.1f\n", c.centre.x, c.centre.y, c.radius);
    return 0;
}
```

```python
from dataclasses import dataclass


@dataclass
class Point:
    x: float
    y: float


@dataclass
class Circle:
    centre: Point
    radius: float


c = Circle(Point(1, 2), 3)
c.centre.y = 5
print(f"{c.centre.x:.1f} {c.centre.y:.1f} {c.radius:.1f}")
```

</details>

Writing it record-first, `c'centre'x`, is wrong, and the error message is
not obvious: ga68 reports *tag 'x' has not been declared properly*. It reads
the *last* name as the record, and there is no variable `x`. When you see
that message for a name that is really a field, check the order of the
chain. If you use the Helix support in this repository, the
language server spots that mistake and offers to reverse the chain. It also
lets you type the familiar way round: write `c.` and pick a field from the
list, and it is rewritten as `centre'c`.

Selecting a field from a **row of structures** gives a row of that field,
all at once:

```algol68
begin
   mode Point = struct (int x, y);
   [] Point points = ((1, 2), (3, 4), (5, 6));
   [] int xs = x of points;
   puts (whole (xs[3], 0) + " " + whole (y of points[2], 0) + "'n")
end
```

```text,output
5 4
```

`x of points` is the row `(1, 3, 5)`; `y of points[2]` is field `y` of the
second point. (Indexing binds tighter than selection.)

## Unions

A `union` mode holds a value of one of several modes, and remembers which:
what other languages call a tagged union, variant or sum type. You find out
which mode it holds with a **conformity clause**, a `case` whose alternatives
are modes:

```algol68
begin
   mode Value = union (int, real, string);

   proc describe = (Value v) string:
      case v
      in (int i): "the integer " + whole (i, 0),
         (real r): "the real " + fixed (r, 0, 2),
         (string s): "the string """ + s + """"
      esac;

   [] Value values = (42, 2.5, "hello");
   for i to UPB values do puts (describe (values[i]) + "'n") od
end
```

```text,output
the integer 42
the real 2.50
the string "hello"
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

/* C has untagged unions; the tag must be kept by hand. */
typedef enum { INT, REAL, STRING } Kind;
typedef struct {
    Kind kind;
    union { int i; float r; const char *s; } as;
} Value;

void describe(Value v) {
    switch (v.kind) {
        case INT: printf("the integer %d\n", v.as.i); break;
        case REAL: printf("the real %.2f\n", v.as.r); break;
        case STRING: printf("the string \"%s\"\n", v.as.s); break;
    }
}

int main(void) {
    Value values[] = {{INT, {.i = 42}}, {REAL, {.r = 2.5f}}, {STRING, {.s = "hello"}}};
    for (int i = 0; i < 3; i++) describe(values[i]);
    return 0;
}
```

```python
def describe(v: int | float | str) -> str:
    match v:
        case int(i):
            return f"the integer {i}"
        case float(r):
            return f"the real {r:.2f}"
        case str(s):
            return f'the string "{s}"'


for v in [42, 2.5, "hello"]:
    print(describe(v))
```

</details>

- Each alternative is `(mode identifier): unit`. Inside the unit,
  the identifier has that mode. The identifier is optional:
  `(int): "an integer"`.
- An `out` part handles every mode not listed.
- A union variable can be assigned a value of any of its modes:
  `Value v := 3; v := "text"`.
- Values become union values automatically (*uniting*), so `describe (42)`
  works.

**Beware single characters:** `"x"` is a `char`, not a `string`, and `char`
isn't one of `Value`'s modes, so `describe ("x")` is an error. Write the
string another way, or add `char` to the union.

## Unions of structures

Unions are most useful for data that comes in several shapes. With
structures as the alternatives, this is the Algol 68 way of doing what an
inheritance hierarchy does in object-oriented languages:

```algol68
begin
   mode Point = struct (real x, y);
   mode Circle = struct (Point centre, real radius);
   mode Rectangle = struct (Point corner, real width, height);
   mode Shape = union (Circle, Rectangle);

   proc area = (Shape s) real:
      case s
      in (Circle c): pi * radius'c ** 2,
         (Rectangle r): width'r * height'r
      esac;

   [] Shape shapes = (Circle ((0, 0), 1), Rectangle ((0, 0), 2, 3));
   real total := 0;
   for i to UPB shapes do total +:= area (shapes[i]) od;
   puts (fixed (total, 0, 2) + "'n")
end
```

```text,output
9.14
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

typedef struct { float x, y; } Point;
typedef enum { CIRCLE, RECTANGLE } Kind;
typedef struct {
    Kind kind;
    union {
        struct { Point centre; float radius; } circle;
        struct { Point corner; float width, height; } rectangle;
    } as;
} Shape;

float area(Shape s) {
    switch (s.kind) {
        case CIRCLE: return 3.14159265f * s.as.circle.radius * s.as.circle.radius;
        case RECTANGLE: return s.as.rectangle.width * s.as.rectangle.height;
    }
    return 0;
}

int main(void) {
    Shape shapes[2];
    shapes[0].kind = CIRCLE;
    shapes[0].as.circle.centre = (Point){0, 0};
    shapes[0].as.circle.radius = 1;
    shapes[1].kind = RECTANGLE;
    shapes[1].as.rectangle.corner = (Point){0, 0};
    shapes[1].as.rectangle.width = 2;
    shapes[1].as.rectangle.height = 3;
    float total = 0;
    for (int i = 0; i < 2; i++) total += area(shapes[i]);
    printf("%.2f\n", total);
    return 0;
}
```

```python
import math
from dataclasses import dataclass


@dataclass
class Circle:
    centre: tuple[float, float]
    radius: float


@dataclass
class Rectangle:
    corner: tuple[float, float]
    width: float
    height: float


def area(s: Circle | Rectangle) -> float:
    match s:
        case Circle(radius=r):
            return math.pi * r**2
        case Rectangle(width=w, height=h):
            return w * h


shapes = [Circle((0, 0), 1), Rectangle((0, 0), 2, 3)]
print(f"{sum(area(s) for s in shapes):.2f}")
```

</details>

`Circle ((0, 0), 1)` is a cast of a structure display to `Circle`, needed
here because the row's elements have the union mode `Shape`, so the compiler
needs to be told which structure each display is meant to be.

**One-field structures** are the exception to displays: `(1)` is just the
number 1 in parentheses, so a `struct (real radius)` can't be written as a
display. Declare a variable and assign the field instead.
