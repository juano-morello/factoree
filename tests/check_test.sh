. "$(dirname "$0")/lib.sh"

E=$ROOT/evals
T=$(mktempdir)

# Every fixture builds, and the checker rejects it before onboarding.
for f in single monorepo multirepo lfs; do
  assert_exit 0 "make-fixture $f" -- sh "$E/make-fixture.sh" "$f" "$T/raw-$f"
  [ -f "$T/raw-$f.meta.json" ] || fail "make-fixture $f writes DEST.meta.json"
  assert_exit 1 "check.sh rejects an un-onboarded $f" -- sh "$E/check.sh" "$T/raw-$f" "$f"
done
[ -d "$T/raw-single/.git" ] || fail "single fixture root is a git repo"
[ ! -d "$T/raw-multirepo/.git" ] || fail "multirepo fixture root is not a git repo"
[ -d "$T/raw-multirepo/svc-a/.git" ] || fail "multirepo child is a git repo"
[ ! -e "$T/raw-single/.fixture-repo" ] || fail "marker files removed"
assert_eq "$(git -C "$T/raw-single" status --porcelain)" "" "fresh fixture is clean"

# A hand-onboarded single fixture passes.
G=$T/golden
sh "$E/make-fixture.sh" single "$G"
(
  cd "$G" &&
  git switch -q -c factoree/onboard &&
  git apply "$E/golden/single.patch" &&
  git add -A &&
  git commit -q -m "Set up Factoree" &&
  git config core.hooksPath .githooks
) || fail "golden patch applies"
out=$(sh "$E/check.sh" "$G" single 2>&1)
assert_eq "$?" "0" "check.sh accepts the golden single"
assert_not_contains "$out" "FAIL" "no failed assertion on golden"

# The checker catches a changed default branch.
git -C "$G" switch -q main
git -C "$G" -c core.hooksPath=/dev/null commit -q --allow-empty -m "sneaky"
git -C "$G" switch -q factoree/onboard
out=$(sh "$E/check.sh" "$G" single 2>&1)
assert_contains "$out" "FAIL .: default branch untouched" "default branch change detected"

finish
