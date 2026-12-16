#!/bin/sh
# Approved-file list for dev-gate. Stored inside .git so it is never committed.
# Usage: scope.sh set <file>...   replace the list
#        scope.sh add <file>...   append (after explicit approval)
#        scope.sh show | clear
set -e
GIT_DIR=$(git rev-parse --git-dir)
F="$GIT_DIR/dev-gate-scope.txt"
cmd=${1:-show}; [ $# -gt 0 ] && shift
case "$cmd" in
  set)   : > "$F"; for p in "$@"; do echo "$p" >> "$F"; done; echo "scope: $(wc -l < "$F" | tr -d ' ') files" ;;
  add)   for p in "$@"; do echo "$p" >> "$F"; done; sort -u "$F" -o "$F"; echo "scope: $(wc -l < "$F" | tr -d ' ') files" ;;
  show)  [ -f "$F" ] && cat "$F" || echo "(no approved scope set)" ;;
  clear) rm -f "$F"; echo "scope cleared" ;;
  *)     echo "usage: scope.sh set|add|show|clear [files]" >&2; exit 2 ;;
esac
