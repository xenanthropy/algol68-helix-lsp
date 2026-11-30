; Algol 68 (SUPPER stropping) rainbow brackets for Helix.
;
; Besides ( ) and [ ], the keywords that open, divide and close a clause are
; coloured as brackets, so `begin`/`end`, `if`/`then`/`else`/`fi`,
; `case`/`in`/`out`/`esac`, loop headers with `do`/`od`, and
; `def`/`postlude`/`fed` match their partners. Keywords are captured only
; inside their own clause (so the `to` of `go to` is left alone).

[
  (closed_clause)
  (conditional_clause)
  (case_clause)
  (loop_clause)
  (brief_choice_clause)
  (module_definition)
  (arguments)
  (parameter_list)
  (indexer)
  (bounds)
  (structure_mode)
  (union_mode)
  (procedure_mode)
  (operator_plan)
  (specification)
] @rainbow.scope

["(" ")" "[" "]"] @rainbow.bracket

(closed_clause ["begin" "end"] @rainbow.bracket)

(conditional_clause ["if" "fi"] @rainbow.bracket)
(then_part "then" @rainbow.bracket)
(elif_part "elif" @rainbow.bracket)
(else_part "else" @rainbow.bracket)

(case_clause ["case" "esac"] @rainbow.bracket)
(in_part "in" @rainbow.bracket)
(ouse_part "ouse" @rainbow.bracket)
(out_part "out" @rainbow.bracket)

(brief_choice_clause ["|" "|:"] @rainbow.bracket)

(loop_clause ["for" "from" "by" "to" "while"] @rainbow.bracket)
(do_part ["do" "od"] @rainbow.bracket)

(module_definition ["def" "fed"] @rainbow.bracket)
(postlude "postlude" @rainbow.bracket)
