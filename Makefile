LUA ?= lua
LUAC ?= luac
LUACHECK ?= luacheck
LUACOV ?= luacov
LUAROCKS ?= luarocks
STATIC_CHECK ?= emmylua_check
STYLUA ?= stylua

LUA_FILES := $(shell find lua spec -type f -name '*.lua' -print)

.PHONY: check coverage format format-check lint package rockspec static syntax test

check: format-check lint static syntax test rockspec

test:
	$(LUA) spec/run.lua

syntax:
	$(LUAC) -p $(LUA_FILES)

format:
	$(STYLUA) lua spec

format-check:
	$(STYLUA) --check lua spec

lint:
	$(LUACHECK) lua spec

static:
	$(STATIC_CHECK) --warnings-as-errors lua

coverage:
	rm -f luacov.stats.out luacov.report.out
	$(LUA) -lluacov spec/run.lua
	$(LUACOV)

rockspec:
	$(LUAROCKS) lint luajira-0.1.0-1.rockspec

package:
	$(LUAROCKS) make luajira-0.1.0-1.rockspec
