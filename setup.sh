#!/bin/bash
# setup.sh — link the helper scripts from scripts/ into ~/.local/bin, so keybinds
# and other tools find them on PATH while the repo stays their single source.
# Safe to run again. A different regular file already in ~/.local/bin is left
# alone unless --force is given.
#
# Usage: ./setup.sh [--force]

set -euo pipefail

SHELL_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
BIN_DIR="$HOME/.local/bin"
FORCE=0
[ "${1:-}" = "--force" ] && FORCE=1

mkdir -p "$BIN_DIR"

for src in "$SHELL_DIR"/scripts/*; do
    [ -f "$src" ] || continue
    name="$(basename "$src")"
    dest="$BIN_DIR/$name"

    if [ -L "$dest" ] && [ "$(readlink -f "$dest")" = "$src" ]; then
        echo "ok       $name"
        continue
    fi

    if [ -e "$dest" ] && [ ! -L "$dest" ] && ! cmp -s "$src" "$dest" && [ "$FORCE" -eq 0 ]; then
        echo "skipped  $name (a different file is already in $BIN_DIR; rerun with --force)"
        continue
    fi

    ln -sfn "$src" "$dest"
    echo "linked   $name"
done
