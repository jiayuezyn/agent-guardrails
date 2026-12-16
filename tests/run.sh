#!/bin/sh
# Proves diff-gate.sh works: fails on a planted console.log, a fake apiKey and an
# out-of-scope file; passes a clean change. Run from anywhere; needs git + sh.
set -eu
HERE=$(cd "$(dirname "$0")/.." && pwd)
R=$(mktemp -d); trap 'rm -rf "$R"' EXIT
cd "$R"
git init -q .
git config user.name t && git config user.email t@example.invalid
mkdir -p src
echo 'export function add(a,b){return a+b}' > src/math.js
git add -A && git commit -qm init
GATE="sh $HERE/skills/dev-gate/scripts/diff-gate.sh"
SCOPE="sh $HERE/skills/dev-gate/scripts/scope.sh"

# 1. no scope set: warn, but a harmless change passes
echo '// comment tweak' >> src/math.js
$GATE > out.txt
grep -q "no approved list" out.txt
git checkout -q -- src/math.js

# 2. scope set; planted console.log must FAIL (debug check)
$SCOPE set src/math.js > /dev/null
echo 'console.log("debug")' >> src/math.js
if $GATE > out.txt; then echo "FAIL: planted console.log passed the gate"; exit 1; fi
grep -q "FAIL debug" out.txt
git checkout -q -- src/math.js

# 3. fake apiKey in a NEW out-of-scope file must FAIL (secrets + scope)
printf 'const apiKey = "abcdef1234567890abcdef";\n' > src/other.js
if $GATE > out.txt; then echo "FAIL: fake apiKey passed the gate"; exit 1; fi
grep -q "FAIL secrets" out.txt
grep -q "FAIL scope" out.txt
rm src/other.js

# 4. out-of-scope file must FAIL (scope check)
echo 'x' > unapproved.js
if $GATE > out.txt; then echo "FAIL: out-of-scope file passed the gate"; exit 1; fi
grep -q "FAIL scope" out.txt
rm unapproved.js

# 5. TODO/FIXME planted in an approved file must FAIL
echo '// TODO: later' >> src/math.js
if $GATE > out.txt; then echo "FAIL: planted TODO passed the gate"; exit 1; fi
grep -q "FAIL todo" out.txt
git checkout -q -- src/math.js

# 6. a staged line starting with +++ (diff-header look-alike) must still FAIL
echo '+++ console.log("header? no.")' >> src/math.js
git add src/math.js
if $GATE --staged > out.txt; then echo "FAIL: +++-prefixed console.log passed the gate"; exit 1; fi
grep -q "FAIL debug" out.txt
git reset -q HEAD src/math.js && git checkout -q -- src/math.js

# 7. clean approved change (staged) must PASS
$GATE --staged > out.txt
grep -q "diff-gate: PASS" out.txt

# 8. .env file in the diff must FAIL
printf 'X=1\n' > .env.local
if $GATE > out.txt; then echo "FAIL: .env file passed the gate"; exit 1; fi
grep -q "FAIL env" out.txt
rm .env.local
$GATE --staged > out.txt
grep -q "diff-gate: PASS" out.txt

# 9. scope.sh roundtrip: add appends, set replaces, show/clear behave
$SCOPE add src/other.js > /dev/null
[ "$(wc -l < "$R/.git/dev-gate-scope.txt" | tr -d ' ')" = 2 ] || { echo "FAIL: scope add"; exit 1; }
$SCOPE set src/math.js > /dev/null
[ "$(wc -l < "$R/.git/dev-gate-scope.txt" | tr -d ' ')" = 1 ] || { echo "FAIL: scope set replace"; exit 1; }
$SCOPE clear > /dev/null
[ ! -f "$R/.git/dev-gate-scope.txt" ] || { echo "FAIL: scope clear"; exit 1; }

echo "diff-gate tests ok"
