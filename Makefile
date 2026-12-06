SHELL := /bin/bash
.DEFAULT_GOAL := all
.PHONY: all install backend build-source install-source uninstall clean check help

VERSION := v1.1.1
SHA256 := 4b9b9119085dc529ab4479b6436391d55f41020f42446e2b5cdba4c4c8bbcf38
UPSTREAM := https://github.com/abba23/spotify-adblock
BUILD := .build/$(VERSION)
LIB := $(BUILD)/target/release/libspotifyadblock.so
CONFIG := $(BUILD)/config.toml

all: backend

backend: $(LIB) $(CONFIG)
	@printf '%s  %s\n' '$(SHA256)' '$(LIB)' | sha256sum -c -

$(LIB):
	@test "$$(uname -m)" = x86_64 || { echo 'Only x86_64 is supported.' >&2; exit 1; }
	@mkdir -p "$(@D)"
	curl --fail --location --retry 3 --proto '=https' -o "$@.tmp" '$(UPSTREAM)/releases/download/$(VERSION)/spotify-adblock.so'
	@printf '%s  %s\n' '$(SHA256)' '$@.tmp' | sha256sum -c -
	mv "$@.tmp" "$@"

$(CONFIG):
	@mkdir -p "$(@D)"
	curl --fail --location --retry 3 --proto '=https' -o "$@.tmp" 'https://raw.githubusercontent.com/abba23/spotify-adblock/$(VERSION)/config.toml'
	@test -s "$@.tmp"
	mv "$@.tmp" "$@"

install: backend
	bash install.sh "$(BUILD)"

build-source:
	@test "$$(uname -m)" = x86_64 || { echo 'Only x86_64 is supported.' >&2; exit 1; }
	@command -v cargo >/dev/null || { echo 'Install Rust/Cargo first (https://rustup.rs).' >&2; exit 1; }
	@mkdir -p .build
	@test -d "$(BUILD)-source/.git" || git clone --depth 1 --branch "$(VERSION)" "$(UPSTREAM).git" "$(BUILD)-source"
	cd "$(BUILD)-source" && CARGO_TARGET_DIR="$$PWD/target" cargo build --release --locked

install-source: build-source
	bash install.sh "$(BUILD)-source"

uninstall:
	bash uninstall.sh

clean:
	rm -rf -- .build

check:
	bash -n install.sh uninstall.sh scripts/control.sh
	@if command -v node >/dev/null; then node --check extension.js; fi
	@echo 'Syntax checks complete.'

help:
	@printf '%s\n' 'make install         Download, verify and install (no Rust)' 'make install-source  Build from source and install (Rust required)' 'make                 Download and verify backend only' 'make uninstall       Remove extension, preserve backend and Spotify data' 'make clean           Remove local build/download cache' 'make check           Check script syntax'
