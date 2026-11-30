; Algol 68 (SUPPER stropping) text objects for Helix.
; `mf`/`]f` work on procedures and operators, `mt`/`]t` on mode declarations.

(procedure_definition
  value: (routine_text body: (_) @function.inside)) @function.around

(operation_definition
  value: (routine_text body: (_) @function.inside)) @function.around

; `proc (int) int f = (int x) int: ...` and anonymous routine texts.
(defining_identifier
  value: (routine_text body: (_) @function.inside)) @function.around

(routine_text body: (_) @function.inside) @function.around

(mode_definition type: (_) @class.inside) @class.around

(parameter) @parameter.inside
(parameter_list (parameter_name) @parameter.inside)
(arguments (_) @parameter.inside)
(field_declaration) @parameter.inside

(comment) @comment.inside
(comment) @comment.around
