# The vocabulary

Algol 68 was defined before today's programming vocabulary settled, and its
designers chose their own words, very precisely. Most of the confusion people
have with the language is really confusion about these words: the concepts are
mostly familiar, the names are not. This chapter is a phrasebook. Skim it now,
and come back when a term or a compiler message puzzles you.

## The everyday words

| Algol 68 says | You would say | Example |
|---|---|---|
| **mode** | type | `int`, `real`, `string`, `struct (int x, y)` |
| **procedure** (`proc`) | function | `proc square = (int n) int: n * n` |
| **routine text** | function literal, lambda | `(int n) int: n * n` |
| **operator** (`op`) | operator, including ones you define yourself | `+`, `ABS`, `MOD`, your own `DIST` |
| **formula** | an expression built with operators | `a + b * c` |
| **unit** | (roughly) an expression | `x := 3`, `f (2)`, `a + 1` |
| **clause** | a block or compound statement | `begin … end`, `if … fi` |
| **serial clause** | a sequence of statements and declarations | `int x := 1; x +:= 1; x` |
| **tag**, **identifier** | variable or function name | `total`, `max_count` |
| **bold word**, **indication** | a capitalised name: a mode or operator you defined | `Point`, `DIST` |
| **denotation** | literal | `42`, `3.14`, `"text"`, `true`, `16rff` |
| **name** | reference, address, lvalue | what `x` is in `x := 3` |
| **declarer** | type expression | `ref [] int` |
| **row**, **multiple value** | array | `[1:10] int` |
| **structure**, **field** | struct, member | `struct (string name, int age)` |
| **selection** | member access | `age of person`, or `age'person` |
| **united mode** | tagged union, sum type | `union (int, string)` |
| **conformity clause** | match on a union's type | `case u in (int i): …, (string s): … esac` |
| **generator** | allocation | `loc int`, `heap Node` |
| **transput** | input and output | `puts`, `gets` |
| **prelude**, **standard environ** | the standard library | `puts`, `sqrt`, `ABS`, `max_int` |
| **pragmat** | compiler directive | `[[include "file.a68"]]` |
| **stropping** | how keywords are told apart from names | see [the next chapter](syntax.md) |

## Operators and procedures

Since this is the most common stumbling block: an **operator** in Algol 68 is
exactly what you think it is, `+` or `<` or `*`. What is unusual is how much
you can do with operators:

- You can **define your own**, for your own modes or for the standard ones:
  `op + = (Vec a, b) Vec: …` makes `+` work on vectors.
- An operator's name can be a **word** as well as a symbol. Words are written
  with a capital (they are *bold words*): the standard library has `ABS`,
  `MOD`, `UPB`, `NOT`, `ROUND` and many more, and you can make `DIST` or `Dot`.
- You choose a new dyadic operator's **priority** (precedence), from 1 to 9,
  with `prio`.

So `ABS x` is an operator applied to `x`, just as `-x` is. A **procedure** is
what other languages call a function, and is called with parentheses:
`sqrt (2.0)`. The practical difference is syntax: operators sit between or
before their operands and need no parentheses, procedures are called with an
argument list. [Defining your own operators](operators.md) covers this in depth.

## Names and values

The idea that takes most getting used to is the **name**. In Algol 68 a
variable is a *name* (an address, a reference) that *refers to* a value. The
declaration

```algol68,fragment
int x := 5;
skip
```

creates a name of mode `ref int` (a reference to an int) and puts 5 in it.
When you use `x` where an `int` is wanted, the compiler automatically fetches
the value; this is called **dereferencing**. When you write `x := 6`, the
assignment needs a name on its left, and `x` is one.

On the other hand

```algol68,fragment
int y = 5;
skip
```

does *not* create a variable. It says "`y` *is* 5", forever: an **identity
declaration**, the same as a constant. You cannot assign to `y`, and if you try,
the compiler tells you that `y` "does not yield a name", which is its way of
saying "this isn't a variable". See
[Declarations](declarations.md) for the whole story.

## Words you will meet in compiler messages

| Message wording | Meaning |
|---|---|
| *tag 'x' has not been declared properly* | `x` is not declared (or misspelt) |
| *… does not yield a name* | you assigned to something that isn't a variable, usually a constant |
| *[] char cannot be coerced to int in a strong-unit* | type mismatch: no automatic conversion applies (`[] char` is how messages spell `string`) |
| *dyadic operator [] char - int has not been declared* | no `-` takes these two modes |
| *value of … will be voided* | a value is computed and thrown away (warning with `-Wvoiding`) |
| *unexpected end-symbol, check for missing matching 'fi'* | unbalanced block keywords |
| *skipped superfluous semi-symbol* | a `;` with nothing after it, such as just before `end` |

**Coercion** is Algol 68's word for automatic conversion, such as `int` to
`real` (*widening*), or a name to its value (*dereferencing*). The language is
strict and precise about where each coercion may happen, which is why its type
errors are sometimes phrased in terms of contexts (*strong*, *firm*, *meek*,
*weak*, *soft*). As a rule of thumb: the right-hand side of an assignment and
the arguments of a procedure accept the most conversions; operands of operators
accept fewer.
