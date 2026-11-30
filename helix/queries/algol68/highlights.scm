; Algol 68 (SUPPER stropping) highlights for Helix.
; Helix uses the first matching pattern, so specific patterns come first.

; ---------------------------------------------------------------------------
; Comments, pragmats, literals
; ---------------------------------------------------------------------------

(comment) @comment.block
(pragmat) @keyword.directive

(string) @string
(escape_sequence) @constant.character.escape

(integer) @constant.numeric.integer
(real) @constant.numeric.float
(bits) @constant.numeric
(long_denotation ["long" "short" "word"] @keyword.storage.modifier)

(boolean) @constant.builtin.boolean
[(nil) (skip) (empty)] @constant.builtin

; ---------------------------------------------------------------------------
; Definitions
; ---------------------------------------------------------------------------

(procedure_definition name: (identifier) @function)
(operation_definition name: (_) @function.special)
(priority_definition name: (_) @function.special)
(mode_definition name: (_) @type)
(module_indication) @namespace
(language_indication) @namespace

(label name: (identifier) @label)
(jump label: (identifier) @label)

; `proc f = (x) int: ...` and `proc f := ...` stored in variables
(defining_identifier
  name: (identifier) @function
  value: (routine_text))

(parameter_name) @variable.parameter
(field_name) @variable.other.member
(specification name: (identifier) @variable.parameter)
(loop_clause counter: (identifier) @variable)

; ---------------------------------------------------------------------------
; Calls
; ---------------------------------------------------------------------------

(call function: (identifier) @function)

; ---------------------------------------------------------------------------
; Types
; ---------------------------------------------------------------------------

(primitive_mode) @type.builtin
(mode_indication) @type

; ---------------------------------------------------------------------------
; Operators
; ---------------------------------------------------------------------------

(operator) @operator
(operator_indication) @operator
(formula operator: "=" @operator)
(formula operator: "~" @operator)

[
  ":="
  ":=:"
  ":/=:"
  "@"
] @operator

[
  "is"
  "isnt"
  "andth"
  "orel"
  "of"
  "at"
] @keyword.operator

; ---------------------------------------------------------------------------
; Keywords
; ---------------------------------------------------------------------------

[
  "if"
  "then"
  "elif"
  "else"
  "fi"
  "case"
  "in"
  "ouse"
  "out"
  "esac"
] @keyword.control.conditional

(brief_choice_clause ["|" "|:"] @keyword.control.conditional)

[
  "for"
  "from"
  "by"
  "to"
  "while"
  "do"
  "od"
] @keyword.control.repeat

[
  "goto"
  "go"
] @keyword.control

(completer) @keyword.control.return

[
  "module"
  "def"
  "postlude"
  "fed"
  "access"
] @keyword.control.import

"pub" @keyword.storage.modifier

[
  "begin"
  "end"
  "par"
  "assert"
] @keyword

"nest" @keyword.directive

[
  "mode"
  "struct"
  "union"
] @keyword.storage.type

[
  "proc"
  "op"
  "prio"
] @keyword.function

[
  "ref"
  "flex"
  "long"
  "short"
  "word"
  "loc"
  "heap"
] @keyword.storage.modifier

; ---------------------------------------------------------------------------
; Punctuation
; ---------------------------------------------------------------------------

["(" ")" "[" "]"] @punctuation.bracket
["," ";" ":"] @punctuation.delimiter
"'" @punctuation.delimiter

; ---------------------------------------------------------------------------
; Fallback
; ---------------------------------------------------------------------------

(identifier) @variable
