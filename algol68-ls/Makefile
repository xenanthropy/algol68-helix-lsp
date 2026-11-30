# Builds algol68-ls: a single executable with the tree-sitter runtime and the
# Algol 68 grammar compiled in, so nothing needs to be installed alongside it.

CRYSTAL ?= crystal
CC      ?= cc
CFLAGS  ?= -O2
PREFIX  ?= $(HOME)/.local

GRAMMAR := ../tree-sitter-algol68/src
TSLIB   := vendor/tree-sitter/lib
BUILD   := build
LIBTS   := $(BUILD)/libalgol68ts.a
SOURCES := $(shell find src -name '*.cr')

.PHONY: all release spec install clean

all: bin/algol68-ls

$(BUILD)/ts_lib.o: $(wildcard $(TSLIB)/src/*.c $(TSLIB)/src/*.h)
	@mkdir -p $(BUILD)
	$(CC) $(CFLAGS) -c -I$(TSLIB)/include -I$(TSLIB)/src $(TSLIB)/src/lib.c -o $@

$(BUILD)/parser.o: $(GRAMMAR)/parser.c
	@mkdir -p $(BUILD)
	$(CC) $(CFLAGS) -c -I$(GRAMMAR) $< -o $@

$(BUILD)/scanner.o: $(GRAMMAR)/scanner.c
	@mkdir -p $(BUILD)
	$(CC) $(CFLAGS) -c -I$(GRAMMAR) $< -o $@

$(LIBTS): $(BUILD)/ts_lib.o $(BUILD)/parser.o $(BUILD)/scanner.o
	ar rcs $@ $^

bin/algol68-ls: $(LIBTS) $(SOURCES)
	@mkdir -p bin
	$(CRYSTAL) build src/main.cr -o $@

release: $(LIBTS)
	@mkdir -p bin
	$(CRYSTAL) build --release --no-debug src/main.cr -o bin/algol68-ls

spec: $(LIBTS)
	$(CRYSTAL) spec

install: release
	install -Dm755 bin/algol68-ls $(PREFIX)/bin/algol68-ls

clean:
	rm -rf $(BUILD) bin
