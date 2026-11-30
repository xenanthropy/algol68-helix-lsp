/**
 * @file Tree-sitter grammar for Algol 68 in the SUPPER stropping regime (GNU ga68).
 * @license GPL-3.0-or-later
 *
 * Node names follow Revised Report terminology where practical (serial clause,
 * enquiry clause, trimmer, specification, generator, formula, ...).
 *
 * The grammar is deliberately lenient: it aims to give editors a useful tree
 * for highlighting, indentation and text objects, not to validate programs.
 */

/// <reference types="tree-sitter-cli/dsl" />
// @ts-check

const PREC = {
  routine: 1,
  assignation: 2,
  relation: 3, // identity relations: is, isnt, :=:, :/=:
  conditional_op: 4, // andth, orel
  dyadic: 5,
  monadic: 6,
  secondary: 7, // selections, generators
  primary: 8, // calls, slices, brief selections
};

// Standard modes that are reserved words in ga68.
const STD_MODES = [
  'int', 'real', 'bool', 'char', 'string', 'bits', 'bytes', 'compl',
  'void', 'sema', 'file', 'channel',
];

// Bold words (mode, operator and module indications) are scanned by the
// external scanner. Spelling does not say whether a bold word is a mode or an
// operator, so the role normally comes from its position. The exception is
// the standard-prelude operators (ABS, UPB, DOWN, ...), which the scanner
// recognises in any capitalisation and reports as `_prelude_operator`; this
// resolves phrases such as `DOWN mutex` or `Abs (x)` that position alone
// cannot.

const commaSep1 = (rule) => seq(rule, repeat(seq(',', rule)));

module.exports = grammar({
  name: 'algol68',

  word: $ => $.identifier,

  externals: $ => [
    $.comment,
    $.pragmat,
    $._string_content,
    // Zero-width token produced only at end of file, so that clauses still
    // open while the user is typing get closed and remain real nodes (which
    // keeps highlighting and auto-indentation working on unfinished code).
    $._implicit_end,
    $._bold_tag,
    $._prelude_operator,
    $._error_sentinel,
  ],

  extras: $ => [/\s/, $.comment, $.pragmat],

  conflicts: $ => [
    // `(int a) int: ...` routine text vs. `(int a := 1; ...)` closed clause
    // vs. `(int a): ...` conformity specification; the token after `)` decides.
    [$.parameter, $.defining_identifier],
    [$.specification, $.defining_identifier, $.parameter],
    // `Thing x` at the start of a phrase: a declaration of `x` with mode
    // Thing, or the monadic operator Thing applied to `x`. Declarations win.
    [$.mode_indication, $.operator_indication],
    // Declarations may be joined by commas, even of different kinds:
    // `mode A = int, B = real, proc f = void: skip`. After a comma, the next
    // token decides whether the same declaration continues.
    [$.mode_declaration],
    [$.priority_declaration],
    [$.procedure_declaration],
    [$.operation_declaration],
    [$.module_declaration],
  ],

  rules: {
    source_file: $ => optional($._series),

    // ------------------------------------------------------------------
    // Serial clauses
    // ------------------------------------------------------------------

    // A series of phrases. `,` (collateral) and `;` (go-on) are both accepted
    // so the same rule covers serial and collateral clauses. A trailing `;` is
    // tolerated, as GNU Algol 68 only warns about it.
    _series: $ => prec.left(seq(
      $._phrase,
      repeat(seq(choice(';', ',', $.completer), $._phrase)),
      optional(';'),
    )),

    completer: _ => 'exit',

    _phrase: $ => choice(
      $._unit,
      $._declaration,
      $.labeled_unit,
      $.specified_unit,
    ),

    label: $ => seq(field('name', $.identifier), ':'),

    labeled_unit: $ => seq($.label, choice($._unit, $.labeled_unit)),

    // `(int i): unit` — an alternative of a conformity clause.
    specified_unit: $ => seq($.specification, field('body', $._unit)),

    specification: $ => seq(
      '(',
      field('type', $._declarer),
      optional(field('name', $.identifier)),
      ')',
      ':',
    ),

    // ------------------------------------------------------------------
    // Declarations
    // ------------------------------------------------------------------

    _declaration: $ => choice(
      $.mode_declaration,
      $.priority_declaration,
      $.variable_declaration,
      $.procedure_declaration,
      $.operation_declaration,
      $.module_declaration,
    ),

    mode_declaration: $ => seq(
      optional('pub'),
      'mode',
      commaSep1($.mode_definition),
    ),

    mode_definition: $ => seq(
      field('name', $.mode_indication),
      '=',
      field('type', choice($._declarer, $.incomplete)),
    ),

    priority_declaration: $ => seq(
      optional('pub'),
      'prio',
      commaSep1($.priority_definition),
    ),

    priority_definition: $ => seq(
      field('name', $._operator),
      '=',
      field('priority', $.integer),
    ),

    // Covers identity declarations (`real pi = 3.14`) and variable
    // declarations (`int x := 0`, `heap Node n`). They differ only in the
    // symbol before the source, so one rule is simpler and more forgiving.
    // Dynamic precedence: when `Thing x` could also be a monadic formula, the
    // declaration reading is preferred.
    variable_declaration: $ => prec.dynamic(1, prec.right(seq(
      optional('pub'),
      optional(choice('loc', 'heap')),
      field('type', $._declarer),
      $.defining_identifier,
      // `Item a, bool found := false`: a later item may bring its own declarer.
      repeat(seq(',', optional(field('type', $._declarer)), $.defining_identifier)),
    ))),

    defining_identifier: $ => prec.right(seq(
      field('name', $.identifier),
      optional(seq(choice('=', ':='), field('value', choice($._unit, $.incomplete)))),
    )),

    procedure_declaration: $ => seq(
      optional('pub'),
      optional(choice('loc', 'heap')),
      'proc',
      commaSep1($.procedure_definition),
    ),

    procedure_definition: $ => prec.right(seq(
      field('name', $.identifier),
      choice('=', ':='),
      field('value', choice($._unit, $.incomplete)),
    )),

    operation_declaration: $ => seq(
      optional('pub'),
      'op',
      optional(field('type', $.operator_plan)),
      commaSep1($.operation_definition),
    ),

    operator_plan: $ => seq(
      '(', commaSep1($._declarer), ')', $._declarer,
    ),

    operation_definition: $ => prec.right(seq(
      field('name', $._operator),
      '=',
      field('value', choice($._unit, $.incomplete)),
    )),

    module_declaration: $ => seq(
      'module',
      commaSep1($.module_definition),
    ),

    module_definition: $ => seq(
      field('name', $.module_indication),
      '=',
      optional($.revelation),
      'def',
      optional(field('prelude', $._series)),
      optional($.postlude),
      choice('fed', $._implicit_end),
    ),

    postlude: $ => seq('postlude', optional($._series)),

    // `access Foo, pub Bar`
    revelation: $ => seq(
      'access',
      commaSep1(seq(optional('pub'), field('module', $.module_indication))),
    ),

    // ------------------------------------------------------------------
    // Declarers
    // ------------------------------------------------------------------

    _declarer: $ => choice(
      $.primitive_mode,
      $.sized_mode,
      $.mode_indication,
      $.reference_mode,
      $.row_mode,
      $.flexible_mode,
      $.structure_mode,
      $.union_mode,
      $.procedure_mode,
    ),

    primitive_mode: _ => choice(...STD_MODES),

    sized_mode: $ => seq(repeat1(choice('long', 'short', 'word')), $.primitive_mode),

    reference_mode: $ => prec.right(seq('ref', $._declarer)),

    flexible_mode: $ => prec.right(seq('flex', $._declarer)),

    row_mode: $ => prec.right(seq($.bounds, $._declarer)),

    bounds: $ => seq(
      '[',
      optional($.bound),
      repeat(seq(',', optional($.bound))),
      ']',
    ),

    bound: $ => choice(
      seq(optional(field('lower', $._unit)), ':', optional(field('upper', $._unit))),
      field('upper', $._unit),
    ),

    // `struct (int a, b, real c)` — a bare name after a comma shares the
    // declarer of the previous field.
    structure_mode: $ => seq(
      'struct',
      '(',
      $.field_declaration,
      repeat(seq(',', choice($.field_declaration, alias($.identifier, $.field_name)))),
      ')',
    ),

    field_declaration: $ => seq(field('type', $._declarer), alias($.identifier, $.field_name)),

    union_mode: $ => seq('union', '(', commaSep1($._declarer), ')'),

    procedure_mode: $ => prec.right(seq(
      'proc',
      optional(seq('(', commaSep1($._declarer), ')')),
      field('result', $._declarer),
    )),

    // A bold word in declarer position. A prelude operator name is accepted
    // too, in case a program declares a mode with that name.
    mode_indication: $ => choice($._bold_tag, $._prelude_operator),

    // A bold word in operator position.
    operator_indication: $ => choice($._bold_tag, $._prelude_operator),

    module_indication: $ => $._bold_tag,

    // ------------------------------------------------------------------
    // Units
    // ------------------------------------------------------------------

    _unit: $ => choice(
      $.assignation,
      $.identity_relation,
      $.conditional_formula,
      $.routine_text,
      $.jump,
      $.formal_hole,
      $.assertion,
      $._tertiary,
    ),

    assignation: $ => prec.right(PREC.assignation, seq(
      field('left', $._tertiary),
      ':=',
      field('right', choice($._unit, $.incomplete)),
    )),

    identity_relation: $ => prec.left(PREC.relation, seq(
      field('left', $._tertiary),
      field('operator', choice('is', 'isnt', ':=:', ':/=:')),
      field('right', $._tertiary),
    )),

    // `andth` / `orel` pseudo-operators.
    conditional_formula: $ => prec.left(PREC.conditional_op, seq(
      field('left', choice($._tertiary, $.identity_relation, $.conditional_formula)),
      field('operator', choice('andth', 'orel')),
      field('right', choice($._tertiary, $.identity_relation)),
    )),

    routine_text: $ => prec.right(PREC.routine, seq(
      optional(field('parameters', $.parameter_list)),
      field('result', $._declarer),
      ':',
      field('body', choice($._unit, $.incomplete)),
    )),

    parameter_list: $ => seq(
      '(',
      $.parameter,
      repeat(seq(',', choice($.parameter, alias($.identifier, $.parameter_name)))),
      ')',
    ),

    parameter: $ => seq(field('type', $._declarer), alias($.identifier, $.parameter_name)),

    jump: $ => prec.right(seq(
      choice('goto', seq('go', 'to')),
      field('label', $.identifier),
    )),

    // `nest "name"` / `nest C "name"`: a routine provided by another language.
    formal_hole: $ => seq(
      'nest',
      optional(field('language', alias($._bold_tag, $.language_indication))),
      field('name', $.string),
    ),

    assertion: $ => seq('assert', $._enclosed_clause),

    _tertiary: $ => choice($.formula, $._secondary),

    formula: $ => choice(
      prec.left(PREC.dyadic, seq(
        field('left', $._tertiary),
        field('operator', $._operator),
        field('right', $._tertiary),
      )),
      prec(PREC.monadic, seq(
        field('operator', choice($._operator, '~')),
        field('operand', $._tertiary),
      )),
    ),

    _operator: $ => choice(
      $.operator,
      $.operator_indication,
      '=',
    ),

    // Monad or nomad, optionally followed by a nomad, optionally followed by
    // `:=` or `=:`.
    operator: _ => token(seq(
      /[%^&+\-~!?<>\/=*]/,
      optional(/[<>\/=*]/),
      optional(choice(':=', '=:')),
    )),

    _secondary: $ => choice($.selection, $.generator, $._primary),

    // `field of value`, or GNU brief selection `field'value`. Both read the
    // same way round: `x'y'z` is `x of y of z`.
    selection: $ => prec.right(PREC.secondary, seq(
      field('field', alias($.identifier, $.field_name)),
      choice('of', '\''),
      field('value', $._secondary),
    )),

    generator: $ => prec.right(PREC.secondary, seq(
      choice('loc', 'heap'),
      field('type', $._declarer),
    )),

    _primary: $ => choice(
      $.identifier,
      $._denotation,
      $._enclosed_clause,
      $.call,
      $.slice,
      $.cast,
      $.skip,
      $.nil,
      $.empty,
    ),

    call: $ => prec(PREC.primary, seq(
      field('function', $._primary),
      field('arguments', $.arguments),
    )),

    arguments: $ => seq('(', commaSep1($._unit), ')'),

    slice: $ => prec(PREC.primary, seq(
      field('value', $._primary),
      field('index', $.indexer),
    )),

    // Empty positions are allowed: `a[2,]` takes a whole row.
    indexer: $ => seq(
      '[',
      optional(choice($._unit, $.trimmer)),
      repeat(seq(',', optional(choice($._unit, $.trimmer)))),
      ']',
    ),

    trimmer: $ => choice(
      seq(
        optional(field('lower', $._unit)),
        ':',
        optional(field('upper', $._unit)),
        optional($._revised_lower_bound),
      ),
      $._revised_lower_bound,
    ),

    _revised_lower_bound: $ => seq(choice('@', 'at'), field('revised', $._unit)),

    cast: $ => prec(PREC.primary, seq(
      field('type', $._declarer),
      field('value', $._enclosed_clause),
    )),

    // Placeholder for a source that hasn't been typed yet at end of file
    // (`string kind =⏎`), so the declaration still forms a node.
    incomplete: $ => $._implicit_end,

    skip: _ => choice('skip', '~'),
    nil: _ => 'nil',
    empty: _ => 'empty',

    // ------------------------------------------------------------------
    // Enclosed clauses
    // ------------------------------------------------------------------

    _enclosed_clause: $ => choice(
      $.closed_clause,
      $.parallel_clause,
      $.conditional_clause,
      $.brief_choice_clause,
      $.case_clause,
      $.loop_clause,
      $.access_clause,
    ),

    closed_clause: $ => choice(
      seq('begin', optional($._series), choice('end', $._implicit_end)),
      seq('(', $._series, choice(')', $._implicit_end)),
    ),

    parallel_clause: $ => seq('par', $.closed_clause),

    conditional_clause: $ => seq(
      'if', field('condition', $.enquiry_clause),
      choice(
        seq(
          $.then_part,
          repeat($.elif_part),
          optional($.else_part),
          choice('fi', $._implicit_end),
        ),
        $._implicit_end,
      ),
    ),

    enquiry_clause: $ => $._series,

    then_part: $ => seq('then', optional($._series)),
    elif_part: $ => seq('elif', field('condition', $.enquiry_clause), $.then_part),
    else_part: $ => seq('else', optional($._series)),

    case_clause: $ => seq(
      'case', field('selector', $.enquiry_clause),
      choice(
        seq(
          $.in_part,
          repeat($.ouse_part),
          optional($.out_part),
          choice('esac', $._implicit_end),
        ),
        $._implicit_end,
      ),
    ),

    in_part: $ => seq('in', optional($._series)),
    ouse_part: $ => seq('ouse', field('selector', $.enquiry_clause), $.in_part),
    out_part: $ => seq('out', optional($._series)),

    // `( a | b | c )` and `( a | b |: c | d | e )`, used for both brief
    // conditional and brief case clauses.
    brief_choice_clause: $ => seq(
      '(',
      field('condition', $.enquiry_clause),
      '|',
      $._series,
      repeat(seq('|:', field('condition', $.enquiry_clause), '|', $._series)),
      optional(seq('|', $._series)),
      ')',
    ),

    loop_clause: $ => seq(
      optional(seq('for', field('counter', $.identifier))),
      optional(seq('from', field('from', $._unit))),
      optional(seq('by', field('by', $._unit))),
      optional(seq('to', field('to', $._unit))),
      optional(seq('while', field('condition', $.enquiry_clause))),
      $.do_part,
    ),

    do_part: $ => seq('do', optional($._series), choice('od', $._implicit_end)),

    // `access Foo, Bar begin ... end`
    access_clause: $ => seq($.revelation, field('body', $._enclosed_clause)),

    // ------------------------------------------------------------------
    // Denotations
    // ------------------------------------------------------------------

    _denotation: $ => choice(
      $.integer,
      $.real,
      $.bits,
      $.long_denotation,
      $.string,
      $.boolean,
    ),

    integer: _ => /[0-9]+/,

    real: _ => token(choice(
      seq(/[0-9]*/, '.', /[0-9]+/, optional(seq(/[eE]/, optional(/[+-]/), /[0-9]+/))),
      seq(/[0-9]+/, '.', /[eE]/, optional(/[+-]/), /[0-9]+/),
      seq(/[0-9]+/, /[eE]/, optional(/[+-]/), /[0-9]+/),
    )),

    // Radix 2, 4, 8, 10 (GNU) or 16. Blanks may follow the `r`; between the
    // digits they are allowed except for radix 16. Hex digits are lowercase.
    bits: _ => token(choice(
      seq('16r', /[ \t]*/, /[0-9a-f]+/),
      seq(choice('2r', '4r', '8r', '10r'), /[ \t]*/, /[0-9]+([ \t]+[0-9]+)*/),
    )),

    long_denotation: $ => seq(
      repeat1(choice('long', 'short', 'word')),
      choice($.integer, $.real, $.bits),
    ),

    boolean: _ => choice('true', 'false'),

    string: $ => seq(
      '"',
      repeat(choice($._string_content, $.escape_sequence)),
      token.immediate('"'),
    ),

    escape_sequence: _ => token.immediate(choice(
      '""',
      /'[nfrt']/,
      /'\(\s*([uU][0-9a-fA-F]+)(\s*,\s*[uU][0-9a-fA-F]+)*\s*\)/,
    )),

    identifier: _ => /[a-z][a-z0-9_]*/,
  },
});
