. "$(dirname "$0")/lib.sh"

out=$(python3 - "$ROOT" <<'EOF' 2>&1
import os, re, sys, yaml
root = sys.argv[1]
skill_dir = os.path.join(root, "plugin/skills/onboard")
tpl_dir = os.path.join(root, "plugin/templates")
problems = []

skill = open(os.path.join(skill_dir, "SKILL.md")).read()
m = re.match(r"---\n(.*?)\n---\n", skill, re.S)
fm = yaml.safe_load(m.group(1)) if m else {}
if fm.get("name") != "onboard": problems.append("frontmatter name != onboard")
if not str(fm.get("description", "")).strip(): problems.append("empty description")
if len(skill.splitlines()) > 200: problems.append("SKILL.md over 200 lines")

refs = sorted(set(re.findall(r"references/[\w-]+\.md", skill)))
for r in refs:
    if not os.path.isfile(os.path.join(skill_dir, r)): problems.append("missing " + r)
for r in ["layout", "stacks", "merge-rules", "proof"]:
    if "references/%s.md" % r not in refs: problems.append("SKILL.md does not link references/%s.md" % r)

corpus = skill + "".join(open(os.path.join(skill_dir, "references", f)).read()
                         for f in os.listdir(os.path.join(skill_dir, "references")))
templates = []
for d, _, files in os.walk(tpl_dir):
    for f in files:
        templates.append(os.path.relpath(os.path.join(d, f), os.path.join(root, "plugin")))
for t in templates:
    if t not in corpus: problems.append("template never mentioned: " + t)
for t in set(re.findall(r"templates/[\w./-]+[\w]", corpus)):
    if not os.path.exists(os.path.join(root, "plugin", t)): problems.append("mentioned template missing: " + t)

agents = open(os.path.join(tpl_dir, "context/AGENTS.md")).read()
heads = ["## What this is", "## Layout", "## Commands", "## Setup for every clone", "## Conventions",
         "## Risk areas", "## Enforced by structure", "## More"]
if not agents.startswith("# "): problems.append("AGENTS.md does not start with a title")
pos = [agents.find(h) for h in heads]
if -1 in pos or pos != sorted(pos): problems.append("AGENTS.md headings missing or out of order")
if len(agents.splitlines()) > 150: problems.append("AGENTS.md over 150 lines")
for s in ["scripts/verify --fast", "docs/decisions.md", "docs/known-issues.md"]:
    if s not in agents: problems.append("AGENTS.md lacks " + s)

if open(os.path.join(tpl_dir, "context/CLAUDE.md")).readline().strip() != "@AGENTS.md":
    problems.append("CLAUDE.md first line")

fy = yaml.safe_load(open(os.path.join(tpl_dir, "context/factoree.yaml")))
for k in ["factoree", "layout", "projects", "repos", "choices", "risk_areas", "baseline_failures",
          "managed_files", "hooks"]:
    if k not in fy: problems.append("factoree.yaml lacks " + k)
if "attribution" not in (fy.get("choices") or {}): problems.append("factoree.yaml lacks choices.attribution")

# Private words (one per line) live in an untracked .private-words file, so the guard itself never
# publishes them. Everything except untracked docs/private/ is scanned.
words_file = os.path.join(root, ".private-words")
words = [w.strip() for w in open(words_file)] if os.path.exists(words_file) else []
words = [w for w in words if w]
for d, dirs, files in os.walk(root):
    dirs[:] = [x for x in dirs if x not in (".git", ".superpowers", "private")]
    for f in files:
        path = os.path.join(d, f)
        if f == ".private-words": continue
        try: text = open(path, encoding="utf-8").read().lower()
        except (UnicodeDecodeError, OSError): continue
        for w in words:
            if w.lower() in text: problems.append("private word in " + os.path.relpath(path, root))

print("\n".join(problems) or "ok")
EOF
)
assert_eq "$out" "ok" "skill and templates"

finish
