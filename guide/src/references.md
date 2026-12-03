# References and the heap

[Declarations](declarations.md) introduced *names*: a variable of mode
`ref int` is the name of an `int`, and Algol 68 dereferences it automatically
when a value is wanted. This chapter uses names directly, which is how linked
data structures are built.

## Names as values

A name is a value like any other, so it can be stored in a variable. A
variable that holds a name is what C calls a pointer variable:

```algol68
begin
   int a := 1, b := 2;
   ref int p := a;        { p refers to a }
   p := b;                { now p refers to b }
   ref int (p) := 20;     { assign 20 to what p refers to: b }
   puts (whole (a, 0) + " " + whole (b, 0) + " " + whole (p, 0) + "'n")
end
```

```text,output
1 20 20
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    int a = 1, b = 2;
    int *p = &a;
    p = &b;
    *p = 20;
    printf("%d %d %d\n", a, b, *p);
    return 0;
}
```

```python
# Python variables can't be referred to; mutable one-element lists stand in
# for names here.
a, b = [1], [2]
p = a
p = b
p[0] = 20
print(a[0], b[0], p[0])
```

</details>

The mode of `p` is `ref ref int`: a name (the variable `p`) of a name (of an
`int`). That's why the two assignments differ:

- **`p := b`** assigns to `p` itself: it makes `p` refer to `b`.
- **`ref int (p) := 20`** first turns `p` into the `ref int` it holds (the
  cast says "use `p` as a `ref int`"), then assigns through it.

Where C needs `&` and `*` to say which level is meant, Algol 68 decides from
the modes involved, and you use a cast when it can't. Reading `p` where an
`int` is wanted, as in `whole (p, 0)`, dereferences as many times as needed.

## Comparing names: `is` and `isnt`

`=` compares **values**. To ask whether two names are the **same name**, use
`:=:` (or `is`), and `:/=:` (or `isnt`) for the opposite:

```algol68
begin
   int a := 1, b := 1;
   ref int p = a, q = a, r = b;
   puts ((p :=: q | "same" | "different") + " " + (p is r | "same" | "different") + " " +
         (p = r | "equal" | "unequal") + "'n")
end
```

```text,output
same different equal
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    int a = 1, b = 1;
    int *p = &a, *q = &a, *r = &b;
    printf("%s %s %s\n", p == q ? "same" : "different", p == r ? "same" : "different",
           *p == *r ? "equal" : "unequal");
    return 0;
}
```

```python
a, b = [1], [1]
p, q, r = a, a, b
print("same" if p is q else "different", "same" if p is r else "different",
      "equal" if p == r else "unequal")
```

</details>

`p` and `r` refer to different variables, which happen to hold equal values.

## `nil` and the heap

`nil` is the name that refers to nothing, like C's `NULL` or Python's `None`.
Dereferencing it crashes the program (with a segmentation fault), so test for
it first.

`heap` creates a variable that outlives the block it was created in:
`heap Node` is like `malloc (sizeof (Node))` in C, except that the memory is
garbage-collected: it is reclaimed once nothing refers to it, and there is no
`free`. Together they build linked structures:

```algol68
begin
   mode Node = struct (int value, ref Node next);

   ref Node list := nil;
   for i to 4 do
      list := heap Node := (i * i, list)    { push onto the front }
   od;

   ref Node cur := list;
   while ref Node (cur) isnt nil do
      puts (whole (value of cur, 0) + " ");
      cur := next of cur
   od;
   puts ("'n")
end
```

```text,output
16 9 4 1 
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>
#include <stdlib.h>

typedef struct Node {
    int value;
    struct Node *next;
} Node;

int main(void) {
    Node *list = NULL;
    for (int i = 1; i <= 4; i++) {
        Node *n = malloc(sizeof *n);
        n->value = i * i;
        n->next = list;
        list = n;
    }
    for (Node *cur = list; cur != NULL; cur = cur->next) printf("%d ", cur->value);
    printf("\n");
    while (list) { Node *next = list->next; free(list); list = next; }
    return 0;
}
```

```python
from dataclasses import dataclass


@dataclass
class Node:
    value: int
    next: "Node | None"


lst = None
for i in range(1, 5):
    lst = Node(i * i, lst)

cur = lst
while cur is not None:
    print(cur.value, end=" ")
    cur = cur.next
print()
```

</details>

Things to notice:

- **A mode can refer to itself** through `ref`: `next` is a `ref Node`.
  (It can't contain itself directly, as in C.)
- **`heap Node := (i * i, list)`** creates a new `Node` on the heap, fills it
  in with a structure display, and yields its name, which is assigned to
  `list`.
- **`value of cur`** works although `cur` is a `ref ref Node`: selection
  dereferences as far as needed.
- **The loop condition is `ref Node (cur) isnt nil`, not `cur isnt nil`.**
  This is the most important detail in the chapter; see the next section.

## The `ref ref` trap

`cur` is a *variable* holding a `ref Node`, so its own mode is
`ref ref Node`. `isnt` compares names without dereferencing them, so
`cur isnt nil` compares **the variable `cur` itself** with `nil`. A variable
is never `nil`, so the test is always true, even when `cur` holds `nil`:

```algol68
begin
   ref int p := nil;
   puts ((p is nil | "nil" | "not nil") + " ");
   puts ((ref int (p) is nil | "nil" | "not nil") + "'n")
end
```

```text,output
not nil nil
```

A list loop written `while cur isnt nil` therefore runs past the end of the
list, and crashes dereferencing `nil`. The cast `ref Node (cur)` takes the
value out of the variable first, so the comparison is about the node it
refers to. **Whenever you compare a variable with `nil`, cast it to the
mode of what it holds.**

Identity declarations (`=`) don't have this problem, since they aren't
variables: with `ref Node head = …`, `head isnt nil` means what it says.

**Fields have it too.** Selecting a field from a node gives you the *field
itself*, something you could assign to, so `next of node` is a
`ref ref Node` just like a variable, whether `node` was declared with `=` or
`:=`. Comparing it with `nil` compares the field, not the node it points to:

```algol68
begin
   mode Node = struct (int value, ref Node next);
   ref Node last = heap Node := (1, nil);
   puts ((next of last is nil | "nil" | "not nil") + " ");
   puts ((ref Node (next of last) is nil | "nil" | "not nil") + "'n")
end
```

```text,output
not nil nil
```

So the rule is: **when comparing anything with `nil`, cast it to the mode it
holds**: `ref Node (cur) isnt nil`, `ref Node (next of cur) is nil`.

## Building a structure in a procedure

A procedure parameter can be a name too, so a procedure can change a list
variable belonging to its caller:

```algol68
begin
   mode Node = struct (int value, ref Node next);

   proc push = (ref ref Node list, int value) void:
      list := heap Node := (value, list);

   proc length = (ref Node list) int:
      begin
         int n := 0;
         ref Node cur := list;
         while ref Node (cur) isnt nil do n +:= 1; cur := next of cur od;
         n
      end;

   ref Node stack := nil;
   push (stack, 1); push (stack, 2); push (stack, 3);
   puts (whole (length (stack), 0) + " " + whole (value of stack, 0) + "'n")
end
```

```text,output
3 3
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>
#include <stdlib.h>

typedef struct Node { int value; struct Node *next; } Node;

void push(Node **list, int value) {
    Node *n = malloc(sizeof *n);
    n->value = value;
    n->next = *list;
    *list = n;
}

int length(Node *list) {
    int n = 0;
    for (Node *cur = list; cur; cur = cur->next) n++;
    return n;
}

int main(void) {
    Node *stack = NULL;
    push(&stack, 1); push(&stack, 2); push(&stack, 3);
    printf("%d %d\n", length(stack), stack->value);
    return 0;
}
```

```python
class Node:
    def __init__(self, value, next):
        self.value, self.next = value, next


def length(lst):
    n = 0
    while lst is not None:
        n, lst = n + 1, lst.next
    return n


stack = None
for v in (1, 2, 3):
    stack = Node(v, stack)
print(length(stack), stack.value)
```

</details>

`push` takes `ref ref Node`, the name of the caller's list variable (like
C's `Node **`), and assigns a new node to it. `length` only reads the list,
so `ref Node` is enough.
