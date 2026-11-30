#!/bin/sh
# factoree: managed file, replaced on update.
# Rejects AI attribution in commit messages and pull request bodies.
#
#   attribution.sh FILE...        check commit message files
#   attribution.sh --range A..B   check every commit message in the range
#   attribution.sh --stdin        check standard input (a pull request body)
#
# Exit: 0 clean, 1 violations (listed on stderr), 2 usage error.
# A violation is a Co-authored-by trailer for an AI tool (recognised by its bot address, or by a name
# that is just a tool name such as "Claude Opus 5.5" or "Codex"), or a line starting "Generated with"
# an AI tool (after any emoji or symbols). People whose names or addresses merely contain a tool name
# pass. In commit message files, git's "#" comment lines and everything below the scissors line
# (the diff that `git commit -v` adds) are ignored.

AI_NAME='^(claude|claude code|codex|openai codex|chatgpt|copilot|github copilot|gemini|grok|cursor|cursor agent)( (opus|sonnet|haiku|fable|[0-9][0-9.]*))*$'
AI_ADDR='^(noreply@anthropic\.com|noreply@openai\.com|codex@openai\.com|copilot@github\.com|cursoragent@cursor\.com|[0-9]+\+(claude|codex|copilot|cursor|gemini)[^@]*@users\.noreply\.github\.com)$'
AI_TOOL='^[^a-z0-9]*generated with \[?(claude|codex|chatgpt|openai|copilot|gemini|grok|cursor)'

# check SOURCE MODE < text; MODE is "file" (a commit message file) or "text". Prints violations,
# returns 1 if any.
check() {
  # Patterns go through the environment: awk -v would eat their backslashes.
  AI_NAME=$AI_NAME AI_ADDR=$AI_ADDR AI_TOOL=$AI_TOOL awk -v src="$1" -v mode="$2" '
    BEGIN { ainame = ENVIRON["AI_NAME"]; aiaddr = ENVIRON["AI_ADDR"]; aitool = ENVIRON["AI_TOOL"] }
    mode == "file" && /^# -+ >8 -+$/ { exit }
    mode == "file" && /^#/ { next }
    {
      l = tolower($0)
      bad = 0
      if (l ~ /^[ \t]*co-authored-by:/) {
        v = l; sub(/^[ \t]*co-authored-by:[ \t]*/, "", v)
        name = v; addr = ""
        if (match(v, /<[^>]*>/)) {
          addr = substr(v, RSTART + 1, RLENGTH - 2)
          name = substr(v, 1, RSTART - 1)
        }
        sub(/[ \t]+$/, "", name)
        if (name ~ ainame || addr ~ aiaddr) bad = 1
      }
      if (l ~ aitool) bad = 1
      if (bad) { printf "%s:%d: %s\n", src, NR, $0 > "/dev/stderr"; found = 1 }
    }
    END { exit found ? 1 : 0 }
  '
}

summary() {
  echo "factoree: AI attribution is forbidden in this project (see AGENTS.md)." >&2
}

[ $# -gt 0 ] || { echo "usage: attribution.sh FILE... | --range A..B | --stdin" >&2; exit 2; }

status=0
case $1 in
  --stdin)
    check stdin text || status=1
    ;;
  --range)
    [ -n "$2" ] || { echo "usage: attribution.sh --range A..B" >&2; exit 2; }
    commits=$(git rev-list "$2") || { echo "factoree: cannot list commits in $2" >&2; exit 2; }
    for c in $commits; do
      git log -1 --format=%B "$c" | check "$(git rev-parse --short "$c")" text || status=1
    done
    ;;
  *)
    for f in "$@"; do
      check "$f" file < "$f" || status=1
    done
    ;;
esac

[ $status -eq 0 ] || summary
exit $status
