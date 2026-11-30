. "$(dirname "$0")/lib.sh"

H=$ROOT/plugin/templates/githooks
T=$(mktempdir)
R=$T/repo
git_repo "$R"
mkdir -p "$R/.githooks"
cp "$H/attribution.sh" "$H/commit-msg" "$H/pre-push" "$R/.githooks/"
chmod +x "$R/.githooks/"*
git -C "$R" config core.hooksPath .githooks
git -C "$R" commit -q --allow-empty -m "first"

# commit-msg
count() { git -C "$R" rev-list --count HEAD; }
before=$(count)
assert_exit 1 "commit with Claude trailer rejected" -- \
  git -C "$R" commit -q --allow-empty -m "x" -m "Co-Authored-By: Claude <noreply@anthropic.com>"
assert_eq "$(count)" "$before" "rejected commit not recorded"
assert_exit 0 "clean commit accepted" -- git -C "$R" commit -q --allow-empty -m "clean"

# pre-push
git init -q --bare "$T/remote.git"
git -C "$R" remote add origin "$T/remote.git"

out=$(git -C "$R" push -q origin main 2>&1)
assert_eq "$?" "0" "push without scripts/verify succeeds"
assert_contains "$out" "factoree: scripts/verify not found, skipping" "skip notice"

mkdir -p "$R/scripts"
printf '#!/bin/sh\n[ "$1" = "--fast" ] || exit 3\nexit 1\n' > "$R/scripts/verify"
chmod +x "$R/scripts/verify"
git -C "$R" commit -q --allow-empty -m "second"
assert_exit 1 "push rejected when verify --fast fails" -- git -C "$R" push -q origin main

out=$(cd "$R" && FACTOREE_SKIP_VERIFY=1 git push -q origin main 2>&1)
assert_eq "$?" "0" "FACTOREE_SKIP_VERIFY=1 lets the push through"
assert_contains "$out" "FACTOREE_SKIP_VERIFY" "skip is announced"

printf '#!/bin/sh\n[ "$1" = "--fast" ] || exit 3\nexit 0\n' > "$R/scripts/verify"
git -C "$R" commit -q --allow-empty -m "third"
assert_exit 0 "push accepted when verify --fast passes" -- git -C "$R" push -q origin main

# pre-push runs from the repo root even when pushed from a subfolder
mkdir -p "$R/sub"
git -C "$R" commit -q --allow-empty -m "fourth"
assert_exit 0 "push from a subfolder" -- sh -c "cd '$R/sub' && git push -q origin main"

finish
