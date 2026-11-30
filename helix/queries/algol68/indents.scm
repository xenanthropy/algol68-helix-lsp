; Algol 68 (SUPPER stropping) indentation for Helix.
;
; Each clause indents its contents one level; the keywords that separate or
; close the parts of a clause line up with the clause's opening keyword.
;
;   if a            case i           for i to n        module M =
;   then            in  a,           do                def
;      b               b                body              ...
;   else            out c            od                postlude
;      c            esac                                  ...
;   fi                                                 fed

[
  (closed_clause)
  (conditional_clause)
  (case_clause)
  (loop_clause)
  (brief_choice_clause)
  (module_definition)
  (structure_mode)
  (union_mode)
  (parameter_list)
  (arguments)
  (indexer)
  (bounds)
] @indent

; A routine text indents its body when the body starts on a new line, except
; when the body is a `begin ... end` / `( ... )` block, which stays level with
; the declaration (as is customary in Algol 68 code).
(routine_text
  body: (_) @_body
  (#not-kind-eq? @_body "closed_clause")) @indent

; A declaration or assignation whose source continues on the next line:
;
;   string kind =               x :=
;      if i = 3 then "middle"      long expression
;      else "other"
;      fi;
;
; Routine texts are left to the routine_text rule above.
(defining_identifier
  value: (_) @_value
  (#not-kind-eq? @_value "routine_text")) @indent

(assignation
  right: (_) @_value
  (#not-kind-eq? @_value "routine_text")) @indent

(mode_definition) @indent

[
  "end"
  ")"
  "]"
  "then"
  "elif"
  "else"
  "fi"
  "in"
  "ouse"
  "out"
  "esac"
  "do"
  "od"
  "def"
  "postlude"
  "fed"
  "|"
  "|:"
] @outdent

; Loop headers written one part per line stay aligned with `for`.
(loop_clause ["from" "by" "to" "while"] @outdent)
