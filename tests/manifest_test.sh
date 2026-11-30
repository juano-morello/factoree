. "$(dirname "$0")/lib.sh"

M=$ROOT/.claude-plugin/marketplace.json
P=$ROOT/plugin/.claude-plugin/plugin.json

assert_exit 0 "marketplace.json parses" -- python3 -m json.tool "$M"
assert_exit 0 "plugin.json parses" -- python3 -m json.tool "$P"

out=$(python3 - "$M" "$P" "$ROOT" <<'EOF' 2>&1
import json, os, re, sys
m = json.load(open(sys.argv[1])); p = json.load(open(sys.argv[2])); root = sys.argv[3]
entry = [e for e in m.get("plugins", []) if e.get("name") == p.get("name")]
assert entry, "marketplace lists no plugin named %r" % p.get("name")
src = os.path.normpath(os.path.join(root, entry[0]["source"]))
assert os.path.isfile(os.path.join(src, ".claude-plugin", "plugin.json")), "source %s has no plugin.json" % src
assert re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", p.get("version", "")), "version not semver"
assert p.get("license") == "MIT", "license not MIT"
print("ok")
EOF
)
assert_eq "$out" "ok" "manifests agree"

finish
