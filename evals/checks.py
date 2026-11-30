"""Assertions for an onboarded fixture. Usage: checks.py DEST NAME. Exit 1 on any failure."""
import json, os, subprocess, sys
import yaml

HERE = os.path.dirname(os.path.abspath(__file__))
failures = 0


def report(ok, label):
    global failures
    print(("ok   " if ok else "FAIL ") + label)
    if not ok:
        failures += 1


def git(repo, *args):
    return subprocess.run(["git", "-C", repo, *args], capture_output=True, text=True)


def read(path):
    try:
        with open(path) as f:
            return f.read()
    except OSError:
        return None


def check_common(path, exp, label):
    for f in exp.get("files_exist", []):
        report(os.path.exists(os.path.join(path, f)), f"{label}: {f} exists")
    if "gitignore_contains" in exp:
        gi = read(os.path.join(path, ".gitignore")) or ""
        for s in exp["gitignore_contains"]:
            report(s in gi, f"{label}: .gitignore lists {s}")
    fy_exp = exp.get("factoree_yaml")
    if fy_exp:
        raw = read(os.path.join(path, ".factoree.yaml"))
        fy = yaml.safe_load(raw) if raw else None
        report(isinstance(fy, dict), f"{label}: .factoree.yaml parses")
        fy = fy if isinstance(fy, dict) else {}
        for k, v in fy_exp.get("equals", {}).items():
            cur = fy
            for part in k.split("."):
                cur = cur.get(part) if isinstance(cur, dict) else None
            report(cur == v, f"{label}: .factoree.yaml {k} = {v!r} (got {cur!r})")
        for s in fy_exp.get("contains", []):
            report(raw is not None and s in raw, f"{label}: .factoree.yaml mentions {s}")


def check_repo(path, exp, label, start_sha):
    check_common(path, exp, label)
    claude = read(os.path.join(path, "CLAUDE.md")) or ""
    report(claude.splitlines()[:1] == ["@AGENTS.md"], f"{label}: CLAUDE.md starts with @AGENTS.md")
    agents = read(os.path.join(path, "AGENTS.md")) or ""
    report(0 < len(agents.splitlines()) <= 150, f"{label}: AGENTS.md has 1-150 lines")
    report("factoree-todo" not in agents and "<Project name>" not in agents,
           f"{label}: AGENTS.md template placeholders filled")
    for s in exp.get("agents_md_contains", []):
        report(s in agents, f"{label}: AGENTS.md contains {s!r}")
    verify = read(os.path.join(path, "scripts/verify")) or ""
    for s in exp.get("verify_contains", []):
        report(s in verify, f"{label}: scripts/verify runs {s!r}")
    report("# --- factoree:checks begin ---" in verify and "# --- factoree:checks end ---" in verify,
           f"{label}: scripts/verify keeps its factoree:checks markers")
    section = verify.split("# --- factoree:checks begin ---")[-1].split("# --- factoree:checks end ---")[0]
    for s in exp.get("verify_excludes", []):
        report(s not in section, f"{label}: scripts/verify leaves out {s!r}")
    for mode in (["--fast"], []):
        ok = False
        if os.access(os.path.join(path, "scripts/verify"), os.X_OK):
            ok = subprocess.run(["scripts/verify", *mode], cwd=path, capture_output=True).returncode == 0
        report(ok, f"{label}: scripts/verify {' '.join(mode) or '(full)'} passes")

    hooks = exp.get("hooks")
    hp = git(path, "config", "--get", "core.hooksPath").stdout.strip()
    if hooks == "hooksPath":
        report(hp == ".githooks", f"{label}: core.hooksPath is .githooks (got {hp!r})")
    elif hooks == "existing":
        report(hp == "", f"{label}: core.hooksPath untouched, existing hooks keep running (got {hp!r})")
        report(os.path.exists(os.path.join(path, ".git", "hooks", "pre-push")),
               f"{label}: existing .git/hooks/pre-push left in place")
        report(".githooks/pre-push" in agents, f"{label}: AGENTS.md says how to call .githooks/pre-push")
    elif hooks == "husky":
        report(hp == "", f"{label}: core.hooksPath untouched; the manager was not installed (got {hp!r})")
        report(".githooks/pre-push" in (read(os.path.join(path, ".husky/pre-push")) or ""),
               f"{label}: .husky/pre-push calls .githooks/pre-push")
        report(".githooks/commit-msg" in (read(os.path.join(path, ".husky/commit-msg")) or ""),
               f"{label}: .husky/commit-msg calls .githooks/commit-msg")

    if exp.get("no_git_hooks_written"):
        hooks_dir = os.path.join(path, ".git", "hooks")
        written = [f for f in (os.listdir(hooks_dir) if os.path.isdir(hooks_dir) else [])
                   if not f.endswith(".sample")]
        report(not written, f"{label}: nothing installed into .git/hooks (found {written})")

    if exp.get("attribution_commit_rejected"):
        before = git(path, "rev-parse", "HEAD").stdout.strip()
        if hooks in ("husky", "existing"):  # hooks not active in this clone: call ours directly
            r = subprocess.run(["sh", ".githooks/commit-msg", "/dev/stdin"], cwd=path, text=True,
                               input="x\n\nCo-Authored-By: Claude <noreply@anthropic.com>\n", capture_output=True)
            report(r.returncode == 1, f"{label}: commit hook rejects AI attribution")
        else:
            r = git(path, "commit", "-q", "--allow-empty", "-m", "factoree check",
                    "-m", "Co-Authored-By: Claude <noreply@anthropic.com>")
            after = git(path, "rev-parse", "HEAD").stdout.strip()
            report(r.returncode != 0 and after == before, f"{label}: commit hook rejects AI attribution")
            if after != before:
                git(path, "reset", "-q", "--soft", before)

    report(git(path, "rev-parse", "--verify", "-q", "refs/heads/factoree/onboard").returncode == 0,
           f"{label}: branch factoree/onboard exists")
    main = git(path, "rev-parse", "main").stdout.strip()
    report(main == start_sha, f"{label}: default branch untouched")
    report(git(path, "status", "--porcelain").stdout.strip() == "", f"{label}: working tree clean")


def main():
    if len(sys.argv) != 3:
        print("usage: check.sh DEST NAME", file=sys.stderr)
        return 2
    dest, name = os.path.abspath(sys.argv[1]), sys.argv[2]
    exp = yaml.safe_load(open(os.path.join(HERE, "expected", name + ".yaml")))
    meta = json.load(open(dest + ".meta.json"))
    if "root" in exp:
        root = exp["root"]
        if root.get("is_git_repo"):
            report(git(dest, "rev-parse", "--show-toplevel").stdout.strip() == os.path.realpath(dest),
                   "root: is a git repo")
        check_common(dest, root, "root")
        report(git(dest, "status", "--porcelain").stdout.strip() == "", "root: working tree clean")
    for rel, rexp in exp["repos"].items():
        check_repo(os.path.join(dest, rel), rexp, rel, meta.get(rel))
    print(f"{failures} failed" if failures else "all passed")
    return 1 if failures else 0


sys.exit(main())
