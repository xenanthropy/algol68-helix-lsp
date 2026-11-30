/*
 * External scanner for tree-sitter-algol68 (SUPPER stropping).
 *
 * Handles the tokens a regular grammar cannot express:
 *   - comments: `{ ... }`, which nest to any depth;
 *   - pragmats: `pr ... pr` and `pragmat ... pragmat` (not nestable);
 *   - string contents, so that `{` or `pr` inside a string is never
 *     mistaken for a comment or pragmat;
 *   - a zero-width "implicit end" at end of file that closes any clause
 *     still open, so unfinished code being typed still forms a proper tree.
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

static inline bool is_word_char(int32_t c) {
  return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') ||
         c == '_';
}

static inline bool is_space(int32_t c) {
  return c == ' ' || c == '\t' || c == '\n' || c == '\r' || c == '\f' || c == '\v';
}

/* Reads a run of word characters into buf (truncated, NUL-terminated). */
static unsigned read_word(TSLexer *lexer, char *buf, unsigned size) {
  unsigned len = 0;
  while (is_word_char(lexer->lookahead)) {
    if (len + 1 < size) buf[len] = (char)lexer->lookahead;
    len++;
    advance(lexer);
  }
  buf[len + 1 < size ? len : size - 1] = '\0';
  return len;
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

/*
 * Called with the lexer just past the opening word (`pr` or `pragmat`).
 * The pragmat ends at the next free-standing occurrence of the same word.
 */
static bool scan_pragmat_body(TSLexer *lexer, const char *opener) {
  char word[16];
  bool at_boundary = true;
  while (!lexer->eof(lexer)) {
    if (at_boundary && is_word_char(lexer->lookahead)) {
      read_word(lexer, word, sizeof word);
      if (strcmp(word, opener) == 0) {
        lexer->mark_end(lexer);
        lexer->result_symbol = PRAGMAT;
        return true;
      }
      at_boundary = false;
      continue;
    }
    at_boundary = !is_word_char(lexer->lookahead);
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

  if (lexer->lookahead == 'p' && valid_symbols[PRAGMAT]) {
    char word[16];
    read_word(lexer, word, sizeof word);
    if (strcmp(word, "pr") == 0 || strcmp(word, "pragmat") == 0) {
      return scan_pragmat_body(lexer, word);
    }
  }

  return false;
}
