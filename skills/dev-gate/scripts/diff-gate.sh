#!/bin/sh
# dev-gate diff gate. Checks the working diff (default) or staged diff (--staged)
# against the approved scope and for debug leftovers / secrets on ADDED lines only.
# Exit 0 = pass, 1 = fail.
MODE=""
[ "$1" = "--staged" ] && MODE="--cached"
GIT_DIR=$(git rev-parse --git-dir) || exit 2
SCOPE="$GIT_DIR/dev-gate-scope.txt"
fail=0

# Changed files: tracked diff + untracked new files (working mode only).
changed=$(git diff $MODE --name-only)
[ -z "$MODE" ] && changed=$(printf '%s\n%s' "$changed" "$(git ls-files --others --exclude-standard)")
changed=$(echo "$changed" | sed '/^$/d' | sort -u)

if [ -f "$SCOPE" ]; then
  extra=$(echo "$changed" | grep -vxF -f "$SCOPE")
  if [ -n "$extra" ]; then
    echo "FAIL scope: files outside the approved list:"; echo "$extra" | sed 's/^/  /'; fail=1
  else
    echo "ok   scope: $(echo "$changed" | grep -c .) files, all approved"
  fi
else
  echo "warn scope: no approved list (run scope.sh set ...)"
fi

added=$( { git diff $MODE -U0; [ -z "$MODE" ] && git ls-files --others --exclude-standard -z | xargs -0 -I{} sh -c 'sed "s|^|+|" "{}"' 2>/dev/null; } \
  | grep '^+' | grep -v '^+++ b/' )

check() { # label, extended regex, [grep flags]
  hits=$(echo "$added" | grep -nE ${3:+"$3"} "$2" | head -5)
  if [ -n "$hits" ]; then echo "FAIL $1:"; echo "$hits" | sed 's/^/  /'; fail=1; else echo "ok   $1"; fi
}
check "debug"   'console\.log\(|(^|[^a-zA-Z_.])print\(|debugger;?$|\bdebugger\b'
check "todo"    '\bTODO\b|\bFIXME\b'
check "secrets" '(api[_-]?key|secret|password|passwd|token)["'"'"' ]*[:=] *["'"'"'][^"'"'"' ]{8,}|sk-[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY' -i

envs=$(echo "$changed" | grep -E '(^|/)\.env' )
[ -n "$envs" ] && { echo "FAIL env files in diff:"; echo "$envs" | sed 's/^/  /'; fail=1; }

[ $fail -eq 0 ] && echo "diff-gate: PASS" || echo "diff-gate: FAIL"
exit $fail
