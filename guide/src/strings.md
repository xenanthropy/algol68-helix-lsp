# Strings, characters and output

## Strings

A `string` is a flexible row of characters (`flex [1:0] char`), so
everything from [Rows](rows.md) applies: `UPB s` is its length, `s[i]` its
`i`th character (counting from 1), and `s[a:b]` a slice. The standard
operators add the usual string operations:

```algol68
begin
   string greeting := "Hello";
   greeting +:= ", world";
   string shout = greeting + "!";
   puts (shout + "'n");
   puts (whole (UPB shout, 0) + " " + shout[1:5] + " " + shout[8:] + " " + shout[1] + "'n");
   puts (3 * "ab" + " " + ("apple" < "banana" | "sorted" | "unsorted") + "'n");
   greeting[1] := "J";
   puts (greeting + "'n")
end
```

```text,output
Hello, world!
13 Hello world! H
ababab sorted
Jello, world
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>
#include <string.h>

int main(void) {
    char greeting[32] = "Hello";
    strcat(greeting, ", world");
    char shout[40];
    snprintf(shout, sizeof shout, "%s!", greeting);
    printf("%s\n", shout);
    printf("%zu %.5s %s %c\n", strlen(shout), shout, shout + 7, shout[0]);
    printf("ababab %s\n", strcmp("apple", "banana") < 0 ? "sorted" : "unsorted");
    greeting[0] = 'J';
    printf("%s\n", greeting);
    return 0;
}
```

```python
greeting = "Hello"
greeting += ", world"
shout = greeting + "!"
print(shout)
print(len(shout), shout[0:5], shout[7:], shout[0])
print(3 * "ab", "sorted" if "apple" < "banana" else "unsorted")
greeting = "J" + greeting[1:]  # Python strings can't be changed in place
print(greeting)
```

</details>

| Operation | Algol 68 | C | Python |
|---|---|---|---|
| join | `a + b` | `strcat` | `a + b` |
| append | `s +:= t` | `strcat(s, t)` | `s += t` |
| prepend | `t +=: s` | | `s = t + s` |
| repeat | `3 * s` or `s * 3` | | `3 * s` |
| length | `UPB s` | `strlen(s)` | `len(s)` |
| character | `s[i]` (from 1) | `s[i - 1]` | `s[i - 1]` |
| substring | `s[a:b]` (inclusive) | | `s[a - 1:b]` |
| compare | `=`, `/=`, `<`, … | `strcmp` | `==`, `<`, … |

Slices include both ends: `shout[1:5]` is characters 1 to 5.

## Characters

A `char` is a single character; its literal is a one-character string,
`"A"`. Characters compare by their codes, and convert to and from numbers
with `ABS` and `REPR`:

```algol68
begin
   proc upper = (char c) char:
      (c >= "a" AND c <= "z" | REPR (ABS c - ABS "a" + ABS "A") | c);
   string text = "algol 68";
   string result := "";
   for i to UPB text do result +:= upper (text[i]) od;
   puts (result + " " + whole (ABS "A", 0) + "'n")
end
```

```text,output
ALGOL 68 65
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

char upper(char c) { return (c >= 'a' && c <= 'z') ? c - 'a' + 'A' : c; }

int main(void) {
    const char *text = "algol 68";
    char result[16];
    int i;
    for (i = 0; text[i]; i++) result[i] = upper(text[i]);
    result[i] = '\0';
    printf("%s %d\n", result, 'A');
    return 0;
}
```

```python
def upper(c: str) -> str:
    return chr(ord(c) - ord("a") + ord("A")) if "a" <= c <= "z" else c


text = "algol 68"
result = "".join(upper(c) for c in text)
print(result, ord("A"))
```

</details>

## Special characters in strings

Algol 68 uses the apostrophe `'` as its escape character in strings:

| Write | For | C / Python |
|---|---|---|
| `'n` | newline | `\n` |
| `'t` | tab | `\t` |
| `'r` | carriage return | `\r` |
| `'f` | form feed | `\f` |
| `''` | an apostrophe | `'` |
| `""` | a double quote | `\"` |
| `'(u00e9)`, `'(U0001F600)` | Unicode characters by code point | `é`, `\U0001F600` |

```algol68
begin
   puts ("He said ""it''s done"".'n")
end
```

```text,output
He said "it's done".
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    printf("He said \"it's done\".\n");
    return 0;
}
```

```python
print('He said "it\'s done".')
```

</details>

A single apostrophe always starts an escape, so `"it's"` is an error (*invalid
string break sequence*: `'s` is not an escape). Write `''` for an apostrophe,
as in `"it''s"` above.

(Note also that the variable in the previous example is called `text`, not
`word`: `word` is a reserved word in ga68, used in modes like `word int`.)

## Output

`puts (s)` writes a string to standard output, adding nothing. A `char` can
be passed too. For standard error, use `fputs (stderr, s)`.

There is no `printf`: numbers are converted to strings with three
procedures, and the pieces are joined with `+`.

| Procedure | Converts | Like C's |
|---|---|---|
| `whole (i, width)` | an `int` (or `long int`) | `%d` |
| `fixed (x, width, decimals)` | a `real` with a fixed number of decimals | `%.Nf` |
| `float (x, width, decimals, exponent digits)` | a `real` in scientific notation | `%e` |

The **width** argument works in an unusual way:

- **`0`** gives the shortest form: `whole (42, 0)` is `"42"`. This is what
  you want most of the time.
- **A positive width** pads on the left to that width, and **always shows a
  sign**: `whole (42, 5)` is `"  +42"`.
- **A negative width** pads to the absolute width, with a sign only for
  negative numbers: `whole (42, -5)` is `"   42"`, like `%5d`.

```algol68
begin
   puts ("[" + whole (42, 0) + "] [" + whole (42, 5) + "] [" + whole (42, -5) + "]'n");
   puts ("[" + fixed (3.14159, 0, 2) + "] [" + fixed (3.14159, -8, 3) + "] [" +
         fixed (0.5, 0, 2) + "] [" + fixed (0.5, -5, 2) + "]'n")
end
```

```text,output
[42] [  +42] [   42]
[3.14] [   3.142] [.50] [ 0.50]
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>

int main(void) {
    printf("[%d] [%+5d] [%5d]\n", 42, 42, 42);
    printf("[%.2f] [%8.3f] [.50] [%5.2f]\n", 3.14159, 3.14159, 0.5);
    return 0;
}
```

```python
print(f"[{42}] [{42:+5d}] [{42:5d}]")
print(f"[{3.14159:.2f}] [{3.14159:8.3f}] [.50] [{0.5:5.2f}]")
```

</details>

Notice `fixed (0.5, 0, 2)` gives `.50`: with width 0 there is no room left
for the `0` before the decimal point, so it is left out. Give a width (a
negative one avoids the `+`) when numbers below 1 should print with a
leading zero.

## Reading input

The standard input procedures are minimal; the most dependable is
`getchar`, which reads one character and returns `eof_char` at the end of
the input. A procedure to read a line at a time is short:

```algol68,nocheck
begin
   proc read_line = (ref string line) bool:
      begin
         line := "";
         char c := getchar;
         while c /= eof_char andth c /= "'n" do
            line +:= c;
            c := getchar
         od;
         c /= eof_char orel line /= ""
      end;

   string line;
   int count := 0;
   while read_line (line) do
      count +:= 1;
      puts (whole (count, 0) + ": " + line + "'n")
   od
end
```

Given the three lines `alpha`, `beta` and `gamma` on standard input, it
prints `1: alpha`, `2: beta` and `3: gamma`. `read_line` returns `false` at
the end of the input. (The `andth` matters: it stops before comparing
`eof_char` with `"'n"` needlessly; `orel` keeps a last line that has no
newline.)

To turn text into a number, convert the digits yourself:

```algol68
begin
   proc to_int = (string s) int:
      begin
         int n := 0;
         for i to UPB s do n := n * 10 + (ABS s[i] - ABS "0") od;
         n
      end;
   puts (whole (to_int ("123") + 1, 0) + "'n")
end
```

```text,output
124
```

<details class="compare">
<summary>C and Python equivalents</summary>

```c
#include <stdio.h>
#include <stdlib.h>

int main(void) {
    printf("%d\n", atoi("123") + 1);
    return 0;
}
```

```python
print(int("123") + 1)
```

</details>

## Command-line arguments and the environment

`argc` is the number of command-line words, **including the program name**,
and `argv (i)` is the `i`th, counting from 1, so `argv (1)` is the program
name and `argv (2)` the first real argument. `getenv ("HOME")` reads an
environment variable, and `posix_exit (status)` ends the program with an exit
status.

```algol68,nocheck
begin
   if argc < 2 then
      fputs (stderr, "usage: greet NAME'n");
      posix_exit (1)
   fi;
   puts ("Hello, " + argv (2) + "!'n")
end
```
