. "$(dirname "$0")/lib.sh"

WF=$ROOT/plugin/templates/github/workflows/factoree.yml
T=$(mktempdir)

out=$(python3 - "$WF" "$T" <<'EOF' 2>&1
import sys, yaml
wf = yaml.safe_load(open(sys.argv[1]))
on = wf.get(True, wf.get("on"))  # YAML 1.1 reads the key `on` as True
assert wf["name"] == "factoree", "name"
assert isinstance(on, dict) and "pull_request" in on, "trigger"
# `edited` re-checks a body that gains attribution after the PR is opened.
assert set(on["pull_request"]["types"]) >= {"opened", "synchronize", "reopened", "edited"}, "trigger types"
assert wf["permissions"] == {"contents": "read"}, "permissions"
job = wf["jobs"]["attribution"]
steps = job["steps"]
runs = [s for s in steps if "run" in s]
for s in runs:
    assert "${{" not in s["run"], "expression interpolated into run: %r" % s["run"]
body = [s for s in runs if "PR_BODY" in s["run"]]
assert body and body[0]["env"]["PR_BODY"] == "${{ github.event.pull_request.body }}", "PR_BODY env"
rng = [s for s in runs if "--range" in s["run"]]
assert rng and set(rng[0]["env"]) >= {"BASE_SHA", "HEAD_SHA"}, "range env"
co = [s for s in steps if str(s.get("uses", "")).startswith("actions/checkout@")]
assert co and co[0]["with"]["fetch-depth"] == 0, "checkout fetch-depth 0"
# Write the run scripts out for the end-to-end check below.
open(sys.argv[2] + "/range.sh", "w").write(rng[0]["run"])
open(sys.argv[2] + "/body.sh", "w").write(body[0]["run"])
print("ok")
EOF
)
assert_eq "$out" "ok" "workflow structure"

# End to end: run the two steps' scripts in a repo laid out like an onboarded project.
R=$T/repo
git_repo "$R"
mkdir -p "$R/.githooks"
cp "$ROOT/plugin/templates/githooks/attribution.sh" "$R/.githooks/"
git -C "$R" commit -q --allow-empty -m "base"
base=$(git -C "$R" rev-parse HEAD)
git -C "$R" commit -q --allow-empty -m "feature"
head=$(git -C "$R" rev-parse HEAD)

assert_exit 0 "range step passes on clean commits" -- \
  sh -c "cd '$R' && BASE_SHA=$base HEAD_SHA=$head sh '$T/range.sh'"

code=$(cd "$R" && PR_BODY='$(touch pwned) `touch pwned2` "
Generated with Codex' sh "$T/body.sh" >/dev/null 2>&1; echo $?)
assert_eq "$code" "1" "body step catches attribution in a hostile body"
[ ! -e "$R/pwned" ] && [ ! -e "$R/pwned2" ] || fail "PR body was executed"

assert_exit 0 "body step passes a clean body" -- \
  sh -c "cd '$R' && PR_BODY='Adds a page.' sh '$T/body.sh'"

finish
