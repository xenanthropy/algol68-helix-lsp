; Algol 68 (SUPPER stropping) highlights for Helix.
;
; Helix (25.07 and later) uses the LAST pattern that matches a node, so the
; generic catch-alls come first and the more specific patterns after them.

; ---------------------------------------------------------------------------
; Generic fallbacks
; ---------------------------------------------------------------------------

(identifier) @variable
(mode_indication) @type
(primitive_mode) @type.builtin
(operator) @operator
(operator_indication) @operator

; ---------------------------------------------------------------------------
; Punctuation
; ---------------------------------------------------------------------------

["(" ")" "[" "]"] @punctuation.bracket
["," ";" ":"] @punctuation.delimiter
"'" @punctuation.delimiter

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
; Operators
; ---------------------------------------------------------------------------

[
  ":="
  ":=:"
  ":/=:"
  "@"
] @operator

(formula operator: "=" @operator)
(formula operator: "~" @operator)

[
  "is"
  "isnt"
  "andth"
  "orel"
  "of"
  "at"
] @keyword.operator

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
; Names with a specific role (these override the fallbacks above)
; ---------------------------------------------------------------------------

(parameter_name) @variable.parameter
(field_name) @variable.other.member
(specification name: (identifier) @variable.parameter)

(module_indication) @namespace
(language_indication) @namespace

; Calls: `puts (...)`, `whole (n, 0)`.
(call function: (identifier) @function)

; Definitions.
(procedure_definition name: (identifier) @function)
(defining_identifier
  name: (identifier) @function
  value: (routine_text))
(operation_definition name: (_) @function.special)
(priority_definition name: (_) @function.special)
(mode_definition name: (_) @type)

(label name: (identifier) @label)
(jump label: (identifier) @label)
