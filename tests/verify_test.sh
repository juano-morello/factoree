. "$(dirname "$0")/lib.sh"

V=$ROOT/plugin/templates/scripts/verify
T=$(mktempdir)
R=$T/repo
git_repo "$R"
mkdir -p "$R/scripts" "$R/sub"

# Replace the checks section of the template with test checks.
python3 - "$V" "$R/scripts/verify" <<'EOF'
import re, sys
src = open(sys.argv[1]).read()
begin, end = "# --- factoree:checks begin ---", "# --- factoree:checks end ---"
assert begin in src and end in src, "markers missing"
checks = '''
check fast "always-ok" true
check full "always-fails" false
check full "makes-file" touch made-by-check
ci_only "needs-db" "needs MySQL"
'''
pre, rest = src.split(begin, 1)
_, post = rest.split(end, 1)
open(sys.argv[2], "w").write(pre + begin + checks + end + post)
EOF
chmod +x "$R/scripts/verify"

out=$(cd "$R" && scripts/verify --fast 2>&1); code=$?
assert_eq "$code" "0" "--fast passes"
assert_contains "$out" "ok   always-ok" "--fast prints ok line"
assert_not_contains "$out" "always-fails" "--fast skips full checks"

rm -f "$R/made-by-check"
out=$(cd "$R" && scripts/verify 2>&1); code=$?
assert_eq "$code" "1" "default mode fails when a full check fails"
assert_contains "$out" "FAIL always-fails" "FAIL line"
assert_contains "$out" "skip needs-db (CI-only: needs MySQL)" "CI-only skip line"
[ -f "$R/made-by-check" ] || fail "checks after a failure still run"

rm -f "$R/made-by-check"
out=$(cd "$R" && scripts/verify --list 2>&1); code=$?
assert_eq "$code" "0" "--list exits 0"
assert_eq "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" "4" "--list prints one line per check"
assert_contains "$out" "$(printf 'fast\talways-ok')" "--list fast line"
assert_contains "$out" "$(printf 'ci-only\tneeds-db\tneeds MySQL')" "--list ci-only line"
[ ! -f "$R/made-by-check" ] || fail "--list runs nothing"

rm -f "$R/made-by-check"
(cd "$R/sub" && ../scripts/verify >/dev/null 2>&1)
[ -f "$R/made-by-check" ] || fail "runs at the repo root from a subfolder"

assert_exit 2 "unknown flag" -- sh -c "cd '$R' && scripts/verify --nope"

finish
