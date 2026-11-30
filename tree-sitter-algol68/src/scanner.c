/*
 * External scanner for tree-sitter-algol68 (SUPPER stropping).
 *
 * Handles the tokens a regular grammar cannot express:
 *   - comments: `{ ... }`, which nest to any depth;
 *   - pragmats: `[[ ... ]]` (not nestable; SUPPER has no `pr ... pr`);
 *   - string contents, so that `{` or `[[` inside a string is never
 *     mistaken for a comment or pragmat;
 *   - a zero-width "implicit end" at end of file that closes any clause
 *     still open, so unfinished code being typed still forms a proper tree;
 *   - bold words, telling standard-prelude operators (ABS, UPB, DOWN, ...)
 *     apart from other bold tags regardless of how they are capitalised.
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

#include "tree_sitter/parser.h"

#include <stdbool.h>
#include <string.h>

enum TokenType {
  COMMENT,
  PRAGMAT,
  STRING_CONTENT,
  IMPLICIT_END,
  BOLD_TAG,
  PRELUDE_OPERATOR,
  ERROR_SENTINEL,
};

void *tree_sitter_algol68_external_scanner_create(void) { return NULL; }
void tree_sitter_algol68_external_scanner_destroy(void *payload) { (void)payload; }
unsigned tree_sitter_algol68_external_scanner_serialize(void *payload, char *buffer) {
  (void)payload;
  (void)buffer;
  return 0;
}
void tree_sitter_algol68_external_scanner_deserialize(void *payload, const char *buffer,
                                                      unsigned length) {
  (void)payload;
  (void)buffer;
  (void)length;
}

static inline void advance(TSLexer *lexer) { lexer->advance(lexer, false); }
static inline void skip(TSLexer *lexer) { lexer->advance(lexer, true); }

static inline bool is_space(int32_t c) {
  return c == ' ' || c == '\t' || c == '\n' || c == '\r' || c == '\f' || c == '\v';
}

/*
 * Operators of the GNU Algol 68 standard prelude, as the compiler spells them
 * after normalising a bold word (upper case, underscores removed). SET, TEST,
 * CLEAR, LEVEL and I are left out: they read like ordinary mode names, and as
 * dyadic operators their position already identifies them.
 */
static const char *const PRELUDE_OPERATORS[] = {
  "ABS",    "AND",    "ARG",     "BIN",    "CONJ",    "DIVAB",   "DOWN",  "ELEM",
  "ELEMS",  "ENTIER", "EQ",      "FLOOR",  "GE",      "GT",      "IM",    "LE",
  "LENG",   "LT",     "LWB",     "MINUSAB", "MOD",    "MODAB",   "NE",    "NOT",
  "ODD",    "OR",     "OVER",    "OVERAB", "PLUSAB",  "PLUSTO",  "RE",    "REPR",
  "ROUND",  "SHL",    "SHORTEN", "SHR",    "SIGN",    "TIMESAB", "UP",    "UPB",
  "WORDEN", "XOR",
};

static bool is_prelude_operator(const char *word) {
  for (size_t i = 0; i < sizeof PRELUDE_OPERATORS / sizeof PRELUDE_OPERATORS[0]; i++) {
    if (strcmp(word, PRELUDE_OPERATORS[i]) == 0) return true;
  }
  return false;
}

static inline bool is_upper(int32_t c) { return c >= 'A' && c <= 'Z'; }

static inline bool is_bold_char(int32_t c) {
  return (c >= 'a' && c <= 'z') || is_upper(c) || (c >= '0' && c <= '9') || c == '_';
}

/* Scans a bold word starting at an upper-case letter. */
static bool scan_bold_word(TSLexer *lexer, const bool *valid_symbols) {
  char normal[16];
  unsigned len = 0;
  bool too_long = false;
  while (is_bold_char(lexer->lookahead)) {
    int32_t c = lexer->lookahead;
    if (c != '_') {
      if (len + 1 < sizeof normal) {
        normal[len++] = (char)(c >= 'a' && c <= 'z' ? c - 'a' + 'A' : c);
      } else {
        too_long = true;
      }
    }
    advance(lexer);
  }
  normal[len] = '\0';
  lexer->mark_end(lexer);

  bool prelude = !too_long && is_prelude_operator(normal);
  if (prelude && valid_symbols[PRELUDE_OPERATOR]) {
    lexer->result_symbol = PRELUDE_OPERATOR;
    return true;
  }
  if (valid_symbols[BOLD_TAG]) {
    lexer->result_symbol = BOLD_TAG;
    return true;
  }
  if (valid_symbols[PRELUDE_OPERATOR]) {
    lexer->result_symbol = PRELUDE_OPERATOR;
    return true;
  }
  return false;
}

/* Called with the lexer just past the opening `{`. */
static bool scan_comment_body(TSLexer *lexer) {
  unsigned depth = 1;
  while (depth > 0) {
    if (lexer->eof(lexer)) break; /* unterminated: comment runs to EOF */
    if (lexer->lookahead == '{') {
      depth++;
    } else if (lexer->lookahead == '}') {
      depth--;
    }
    advance(lexer);
  }
  lexer->mark_end(lexer);
  lexer->result_symbol = COMMENT;
  return true;
}

/* Called with the lexer just past the opening `[[`. */
static bool scan_pragmat_body(TSLexer *lexer) {
  while (!lexer->eof(lexer)) {
    if (lexer->lookahead == ']') {
      advance(lexer);
      if (lexer->lookahead == ']') {
        advance(lexer);
        break;
      }
      continue;
    }
    advance(lexer);
  }
  lexer->mark_end(lexer);
  lexer->result_symbol = PRAGMAT;
  return true;
}

bool tree_sitter_algol68_external_scanner_scan(void *payload, TSLexer *lexer,
                                               const bool *valid_symbols) {
  (void)payload;
  bool error_recovery = valid_symbols[ERROR_SENTINEL];

  /* Inside a string: everything up to a quote or a string break. */
  if (valid_symbols[STRING_CONTENT] && !error_recovery) {
    bool any = false;
    while (!lexer->eof(lexer) && lexer->lookahead != '"' && lexer->lookahead != '\'') {
      advance(lexer);
      any = true;
    }
    if (any) {
      lexer->mark_end(lexer);
      lexer->result_symbol = STRING_CONTENT;
      return true;
    }
    return false;
  }

  while (is_space(lexer->lookahead)) skip(lexer);

  /* Close clauses left open at end of file (see grammar.js). */
  if (lexer->eof(lexer)) {
    if (valid_symbols[IMPLICIT_END] && !error_recovery) {
      lexer->mark_end(lexer);
      lexer->result_symbol = IMPLICIT_END;
      return true;
    }
    return false;
  }

  if (lexer->lookahead == '{' && valid_symbols[COMMENT]) {
    advance(lexer);
    return scan_comment_body(lexer);
  }

  if (is_upper(lexer->lookahead) &&
      (valid_symbols[BOLD_TAG] || valid_symbols[PRELUDE_OPERATOR])) {
    return scan_bold_word(lexer, valid_symbols);
  }

  if (lexer->lookahead == '[' && valid_symbols[PRAGMAT]) {
    advance(lexer);
    if (lexer->lookahead != '[') return false;
    advance(lexer);
    return scan_pragmat_body(lexer);
  }

  return false;
}
