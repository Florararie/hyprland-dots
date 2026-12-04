.pragma library

// Detect the package manager for use with the update wrappers
var detectScript = [
    "if command -v pacman >/dev/null 2>&1; then",
    "  flag=-arch",
    "elif command -v apt >/dev/null 2>&1; then",
    "  flag=-ubuntu",
    "elif command -v dnf >/dev/null 2>&1; then",
    "  flag=-fedora",
    "else",
    "  flag=-arch",
    "fi"
].join("\n");

// $1 is Quickshell.shellDir, appended by the caller.
var checkScript = [
    "dir=\"$1\"",
    detectScript,
    "bash \"$dir/scripts/checkUpdates.sh\" \"$flag\""
].join("\n");

var runScript = [
    "dir=\"$1\"",
    detectScript,
    "exec bash \"$dir/scripts/runUpdates.sh\" \"$flag\""
].join("\n");
