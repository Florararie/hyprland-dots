#!/usr/bin/env bash

#   themes.sh list [dir]    dump every theme file, prefixed with its path
#
# The settings app splits the output on @@THEME@@ so it can validate and name
# each file itself; invalid files are simply skipped there.

set -u

[ "${1:-list}" = "list" ] || exit 2

DIR=${2:-${THEME_DIR:-$HOME/.config/quickshell/themes}}

[ -d "$DIR" ] || exit 0

for f in "$DIR"/*.json; do
    [ -f "$f" ] || continue
    printf '@@THEME@@%s\n' "$f"
    cat "$f"
    printf '\n'
done
