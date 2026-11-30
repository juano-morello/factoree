. "$(dirname "$0")/lib.sh"

# A change to what the plugin ships must come with a version bump, so a re-run can tell
# old templates from new ones. plugin/content.sha records "<version> <hash>".
content_hash() {
  (cd "$ROOT/plugin" && find skills templates -type f ! -name .DS_Store | LC_ALL=C sort | xargs cat | shasum -a 256 | cut -d' ' -f1)
}
hash=$(content_hash)

# Finder litter must not change the hash.
if [ ! -e "$ROOT/plugin/templates/.DS_Store" ]; then
  printf 'finder' > "$ROOT/plugin/templates/.DS_Store"
  assert_eq "$(content_hash)" "$hash" ".DS_Store changes the content hash"
  rm -f "$ROOT/plugin/templates/.DS_Store"
fi
version=$(python3 -c "import json;print(json.load(open('$ROOT/plugin/.claude-plugin/plugin.json'))['version'])")
rec=$(cat "$ROOT/plugin/content.sha" 2>/dev/null)
if [ "${rec%% *}" = "$version" ]; then
  assert_eq "$hash" "${rec#* }" "plugin content changed without a version bump (bump plugin.json, then: sh tests/version_test.sh --record)"
else
  fail "plugin/content.sha records '${rec%% *}', plugin.json says '$version' (run: sh tests/version_test.sh --record)"
fi
if [ "${1:-}" = --record ]; then
  printf '%s %s\n' "$version" "$hash" > "$ROOT/plugin/content.sha"
  echo "recorded $version $hash"
  exit 0
fi

finish
