#!/usr/bin/env bash
# Downloads the Linux tools that tools/run_tests.py needs into $1 (default .tools). Used by GitHub CI and cloud sessions.
set -euo pipefail
dir="${1:-.tools}"
mkdir -p "$dir"
cd "$dir"
LSP=1.70.1 # keep in step with tools/analyze_baseline.txt
fetch() { curl -sSfL -o "$2" "$1"; }
fetch https://github.com/luau-lang/luau/releases/latest/download/luau-ubuntu.zip luau.zip
fetch "https://github.com/JohnnyMorganz/luau-lsp/releases/download/$LSP/luau-lsp-linux-x86_64.zip" lsp.zip
fetch https://github.com/rojo-rbx/rojo/releases/download/v7.7.1/rojo-7.7.1-linux-x86_64.zip rojo.zip
fetch "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/$LSP/scripts/globalTypes.d.luau" globalTypes.d.luau
for z in luau lsp rojo; do unzip -oq "$z.zip"; done
chmod +x luau luau-compile luau-lsp rojo
