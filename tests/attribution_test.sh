. "$(dirname "$0")/lib.sh"

A=$ROOT/plugin/templates/githooks/attribution.sh
T=$(mktempdir)

msg() { # EXPECTED_EXIT LABEL CONTENT
  printf 'Subject line\n\n%s\n' "$3" > "$T/msg"
  assert_exit "$1" "$2" -- sh "$A" "$T/msg"
}

# Violations
msg 1 "Claude trailer" "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
msg 1 "Codex trailer, lowercase key" "co-authored-by: Codex <codex@openai.com>"
msg 1 "Claude Code footer" "🤖 Generated with [Claude Code](https://claude.com/claude-code)"
msg 1 "Copilot trailer" "Co-authored-by: GitHub Copilot <copilot@github.com>"

# Not violations
msg 0 "human co-author" "Co-authored-by: Jane Doe <jane@example.com>"
msg 0 "GitHub squash co-author" "Co-authored-by: juano-morello <12345+juano-morello@users.noreply.github.com>"
msg 0 "body sentence" "We generated with care"
printf 'Fix Claude settings path\n' > "$T/subject"
assert_exit 0 "subject mentioning Claude" -- sh "$A" "$T/subject"

# Human co-authors whose names or addresses merely contain a tool name pass (final review)
msg 0 "human named Claude" "Co-authored-by: Claude Dupont <claude.dupont@example.fr>"
msg 0 "human named Jean-Claude" "Co-authored-by: Jean-Claude Martin <jc@example.com>"
msg 0 "domain containing cursor" "Co-authored-by: Ana Ruiz <ana@precursor.io>"
msg 0 "vendor employee address" "Co-authored-by: Sam Lee <sam@anthropic.com>"
msg 1 "Cursor agent address" "Co-authored-by: Cursor Agent <cursoragent@cursor.com>"
msg 1 "Copilot bot address" "Co-authored-by: Copilot <175728472+Copilot@users.noreply.github.com>"
msg 1 "bare tool name" "Co-authored-by: Codex <codex@example.com>"

# "Generated with" only flags AI tools
msg 0 "generated with a script" "Generated with scripts/gen-fixtures.sh after the schema change."
msg 0 "generated with protoc, bulleted" "- Generated with protoc 3.21"
msg 1 "generated with Codex" "Generated with Codex"

# Commit message files: git comments and the -v diff below the scissors line are not the message
printf 'Regenerate client\n\n# Please enter the commit message\n# Co-Authored-By: Claude <noreply@anthropic.com>\n# ------------------------ >8 ------------------------\n# Do not modify or remove the line above.\ndiff --git a/c.ts b/c.ts\n-// Generated with Claude Code\n' > "$T/verbose"
assert_exit 0 "git comments and verbose diff ignored" -- sh "$A" "$T/verbose"

# Output names the source and line, then the summary line
printf 'Subject\n\nCo-Authored-By: Claude <noreply@anthropic.com>\n' > "$T/m2"
err=$(sh "$A" "$T/m2" 2>&1 >/dev/null)
assert_contains "$err" "$T/m2:3: Co-Authored-By: Claude" "violation names file and line"
assert_contains "$err" "factoree: AI attribution is forbidden in this project (see AGENTS.md)." "summary line"

# --range
R=$T/repo
git_repo "$R"
git -C "$R" commit -q --allow-empty -m "clean one"
base=$(git -C "$R" rev-parse HEAD)
git -C "$R" commit -q --allow-empty -m "clean two"
assert_exit 0 "clean range" -- sh -c "cd '$R' && sh '$A' --range $base..HEAD"
git -C "$R" commit -q --allow-empty -m "bad" -m "Co-Authored-By: Claude <noreply@anthropic.com>"
assert_exit 1 "range with a violating commit" -- sh -c "cd '$R' && sh '$A' --range $base..HEAD"
err=$(cd "$R" && sh "$A" --range "$base..HEAD" 2>&1 >/dev/null)
assert_contains "$err" "Co-Authored-By: Claude" "range output names the line"

assert_exit 2 "unknown range fails loudly" -- sh -c "cd '$R' && sh '$A' --range deadbeef..HEAD"

# --stdin
assert_exit 1 "stdin body" -- sh -c "printf 'body\n\nGenerated with Codex\n' | sh '$A' --stdin"
assert_exit 0 "clean stdin body" -- sh -c "printf 'Adds a page.\n' | sh '$A' --stdin"

# Usage
assert_exit 2 "no arguments" -- sh "$A"

finish
