# Quick reference

A one-page reminder of what things *look like*. For what Algol 68's words
*mean* (mode, unit, name, …), see [The vocabulary](vocabulary.md); for
every standard operator and the common procedures, see
[Standard operators and procedures](standard-operators.md). Each
section here links back to the chapter that explains it, and all the snippets
on this page compile.

## Declarations

```algol68,fragment
int count := 0;                    { variable: := }
real ratio = 0.5;                  { constant: = }
long real precise = long 0.1;      { double precision }
bool done := false;
char initial = "A";                { one character is a char }
string name := "Ada";              { text }
[1:10] int table;                  { row (array) of 10 ints, indexed 1..10 }
[] int primes = (2, 3, 5, 7);      { constant row from a display }
flex [1:0] int growing;            { row that can change size }
[1:3, 1:3] real grid;              { two dimensions }
ref int alias = count;             { another name for count }
skip
```

See [Modes](modes.md), [Declarations](declarations.md) and [Rows](rows.md).

## Modes (types)

```algol68,fragment
mode Point = struct (real x, y);               { a structure }
mode Value = union (int, string);              { a union }
mode Node = struct (int value, ref Node next); { self-reference via ref }
mode Meters = real;                            { just another name }
Point origin = (0, 0);
Value v := 42;
skip
```

See [Modes](modes.md) and [Structures and unions](structures.md).

## Procedures (functions) and operators

```algol68,fragment
proc square = (int n) int: n * n;               { (parameters) result: body }
proc add = (real a, b) real: a + b;             { shared parameter mode }
proc greet = (string who) void:                 { void: no result }
   puts ("Hello, " + who + "'n");
proc tick = void: skip;                         { no parameters: call as `tick` }
proc swap = (ref int a, b) void:                { ref: may change the caller's variables }
   begin int t = a; a := b; b := t end;
proc (int) int f := square;                     { a procedure variable }
mode Vec = struct (real x, y);
op + = (Vec a, b) Vec: (x of a + x of b, y of a + y of b);   { overload + }
prio DOT = 7;                                   { priority for a new dyadic operator }
op DOT = (Vec a, b) real: x of a * x of b + y of a * y of b;
op NEG = (Vec a) Vec: (-x of a, -y of a);       { monadic: no prio needed }
skip
```

The result of a procedure is the value of its body; there is no `return`.
See [Procedures](procedures.md) and [Defining your own operators](operators.md).

## Clauses

```algol68,fragment
int n := 5, total := 0;

if n > 0 then total := 1 elif n = 0 then total := 0 else total := -1 fi;
total := (n > 0 | 1 | -1);                     { brief if }

case n in total := 10, total := 20 out total := 0 esac;   { chooses by 1, 2, ... }

for i from 1 to 10 do total +:= i od;
for i from 10 by -2 to 0 while total > 0 do total -:= i od;
while n > 0 do n -:= 1 od;
to 3 do total +:= 1 od;

int doubled = begin int t = total; t * 2 end;  { a block yields its last unit }
skip
```

See [Choosing](choices.md) and [Loops](loops.md).

## Using values

```algol68,fragment
mode Point = struct (real x, y);
mode Value = union (int, string);
Point p := (1, 2);
x of p := 3;                        { field x of p: the field comes first }
y'p := 4;                           { brief form of y of p }
[] int primes = (2, 3, 5, 7);
int last = primes[UPB primes];      { UPB: upper bound, LWB: lower bound }
[] int middle = primes[2:3];        { slice, renumbered from 1 }
Value v := "text";
case v in (int i): puts (whole (i, 0)), (string s): puts (s) esac;
puts (whole (42, 0) + " " + fixed (3.14159, 0, 2) + "'n")
```

See [Structures and unions](structures.md), [Rows](rows.md) and
[Strings and output](strings.md).

## Operators at a glance

| | |
|---|---|
| arithmetic | `+ - * /` (`/` gives a `real`), `%` integer division, `MOD` remainder, `**` power |
| comparison | `= /= < <= > >=` |
| logic | `AND OR NOT XOR` (both sides evaluated), `andth orel` (short-circuit) |
| assignment | `:=`, and `+:= -:= *:= /:= %:=` |
| names | `is` / `:=:` (same name), `isnt` / `:/=:` |
| strings | `+` join, `*` repeat, `UPB s` length |
| conversion | `ROUND`, `ENTIER` (real to int), `ABS` / `REPR` (char to and from int), `LENG` / `SHORTEN` (sizes) |

See [Formulas](formulas.md) for priorities and the full table.

## A module

```algol68,nocheck
module Stack =                      { file stack.a68, compile: ga68 -c stack.a68 }
def
   pub mode IntStack = struct (flex [1:0] int items);
   pub proc new_stack = ref IntStack: heap IntStack;
   pub proc push = (ref IntStack s, int v) void:
      begin
         [UPB items of s + 1] int bigger;
         bigger[:UPB items of s] := items of s;
         bigger[UPB bigger] := v;
         items of s := bigger
      end;
   skip                             { the def part must end with a unit }
fed
```

```algol68,nocheck
access Stack                        { compile: ga68 main.a68 stack.o -o main }
begin
   ref IntStack s = new_stack;      { see the note in Modules about this }
   push (s, 1); push (s, 2);
   puts (whole (UPB items of s, 0) + "'n")
end
```

See [Modules](modules.md), including its note on modes that contain rows.
