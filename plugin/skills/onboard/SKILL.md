---
name: onboard
description: Set up Factoree in a project - single repo, monorepo, or a folder holding several repos. Reads the project, asks a few questions, proposes AGENTS.md, a scripts/verify command, git hooks and a CI check, writes them on a factoree/onboard branch once approved, and proves they work. Use when the user asks to onboard Factoree, set up Factoree, or to re-run or update Factoree in a project.
---

# Onboard Factoree

Factoree puts the discipline for working with agents into the repository: context every agent reads,
one command that says whether the project is healthy, and hooks plus CI that enforce the rules that
matter. Your job: read the project, propose a setup that fits *this* project, write it once approved,
and prove it works.

Templates live in the plugin's `templates/` folder: from this file's folder (`skills/onboard/`), go up two
levels, so `<plugin root>/templates/`. Read each one before using it.

## Rules

- Read before you ask. Ask only what the project can't tell you, in **one** message, each question with
  your proposed answer.
- Change nothing until the user approves the plan. Reading and running checks is fine.
- Write on a new branch `factoree/onboard`. Never commit to the default branch. The one exception is the
  first commit of a brand-new multirepo workspace repo (see `references/layout.md`).
- Never push, create a remote or open a pull request without the user's yes. Inside T3 Code, use its
  pull request tool if it's present. Otherwise use `gh`.
- Never fix a check that already fails on the default branch. Record it (see Step 2).
- Project-owned files (`AGENTS.md`, `CLAUDE.md`, `docs/*`, `scripts/verify`, and the `choices` and
  `risk_areas` in `.factoree.yaml`) change only through a diff the user approved. See
  `references/merge-rules.md`.
- No secrets in any file you write.
- Install, download or activate nothing (no `npm install`, `npx`, writes to `.git/hooks`) without the
  user's yes. Setup that a clone needs goes in `AGENTS.md` under "Setup for every clone".
- Be quick. A single repo should take about 10 minutes of your time. Don't explore beyond what the
  steps need.

## 0. Already onboarded?

If `.factoree.yaml` exists (for a multirepo, at the root; each child has its own too), this is a re-run.
Work on `factoree/onboard` if that branch exists and isn't merged yet, otherwise on a new
`factoree/onboard` from the default branch. A squash or rebase merge leaves the local branch looking
unmerged, so count it as merged when any of these holds: it's an ancestor of the default branch; `gh pr
list --head factoree/onboard --state merged` lists a PR (when `gh` works here); or every file it changed
(`git diff --name-only <default>...factoree/onboard`) is identical on the default branch. Before creating
the new branch, rename a merged one to `factoree/onboard-<its short sha>`, never delete it. Then:

- Refresh what Factoree owns (see `references/merge-rules.md`): the files in `managed_files` that still
  match an earlier Factoree template (if the project edited one, show the diff and ask instead), the
  engine part of `scripts/verify` (everything outside the `factoree:checks` markers), and
  `.factoree.yaml` apart from `choices` and `risk_areas`, applying today's rules (for example, local-path
  remotes become null).
- Take the layout from `.factoree.yaml`. Re-derive Steps 1 and 2 (check out the default branch for the
  baseline, then return), and propose diffs for project-owned files only where the result differs in
  substance from what's there (a new script, a new CI step, a new package, a check that turned green).
- Refreshing what Factoree owns needs no approval, but list each refreshed file in the report. Any
  difference counts, comments included; commit it as `Refresh Factoree managed files`.
- If nothing differs, say "nothing to change" and stop, without a new branch or commit.

## 1. Read

Run nothing that changes state. Find:

1. **The layout:** single repo, monorepo, multirepo, or not a git repo. Follow
   `references/layout.md`. If it's not a git repo, stop and say what's needed.
2. **The default branch and working tree.** The default branch is `origin/HEAD`'s target
   (`git symbolic-ref --short refs/remotes/origin/HEAD`). Without it, use `main` or `master`, whichever
   exists locally or as `origin/main` / `origin/master`, or else the current branch. It must be checked out and the tree clean; otherwise stop and
   ask the user to commit or stash. **Record its SHA now**, because the proof compares against it.
3. **The stack and commands of each project:** follow `references/stacks.md`. CI is the first source
   of truth.
4. **Existing agent files:** `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.codex/`, `.agents/`,
   `.cursor/rules`, `.github/copilot-instructions.md`, `CONTRIBUTING.md`. Every rule in them must
   survive.
5. **Existing hooks:** a hook manager (`.husky/`, `lefthook.yml`, `.lefthook.yml`, `lefthook.yaml`,
   `.pre-commit-config.yaml`, `simple-git-hooks` in `package.json`), a `core.hooksPath` already set, any
   non-`.sample` file in `.git/hooks/` (Git LFS installs some), or `filter=lfs` in `.gitattributes`.
   Setting `core.hooksPath` would silently switch all of these off, so see `references/merge-rules.md`.
6. **Risky areas:** payments, auth, migrations and schemas, deploy and infrastructure, data
   deletion, anything a README or doc warns about.
7. **The last ~30 commits** (`git log --oneline -30`), for conventions and how the project is
   worked on.

## 2. Baseline

Classify from the CI config and manifests **before running anything**. Never run deploy, publish,
release or migrate steps, or a step that needs CI services (a database, a queue) or secrets: those are
ci-only, and a local run could hit real data through a `.env`. **Candidate checks** are every other check CI runs, plus every manifest script or target that is a check (lint,
format, typecheck, test, build), plus anything the docs call a check. Setup steps (`npm ci`, `go mod
download`, installing browsers) are not checks; list them as setup in `AGENTS.md`. So `verify` is a
superset of CI. When an aggregate script only runs per-package scripts (`npm test --workspaces`), use
the per-package lines and not the aggregate, so a failure names its package. Run each candidate once, on the default branch, and time it. Sort each check:

- **fast:** lint, format check and typecheck. The pre-push hook runs these, so together they should take
  well under 60 s. Tests stay in full, even when quick today.
- **full:** tests, build and everything else that can run here.
- **ci-only:** needs secrets, a database, a cloud service or special hardware. Record why.
- **baseline failure:** it fails on the default branch. Keep it out of `verify`, and record it in
  `.factoree.yaml` (`baseline_failures`) and in `docs/known-issues.md`, with "green on the default
  branch" as the reopen condition.

If installing dependencies is needed to run checks (for example `npm ci`), ask in Step 3, run it only
after approval, then do this step before proposing.

## 3. Ask (one message)

- **Risk areas:** list the ones you found, with paths and why, and ask what to add or drop. Finding
  none is fine: propose an empty list.
- **AI attribution:** `forbid` (a commit hook and a CI job reject AI co-author trailers and
  "Generated with" lines) or `off`. Propose `forbid` unless the project's history shows AI
  co-author trailers on purpose. Some employers require them; then it's `off`.
- **Existing agent files:** ask about anything that looks stale or contradictory.
- **Multirepo only:** ask whether to create the workspace repo at the root, and for each file or folder
  at the root that isn't a repo, whether to commit it or ignore it (propose commit for small text docs,
  ignore for large, binary or generated files).

## 4. Propose and wait

Show:

1. A table of every file: path, **create**, **merge** or **update**, and one line on its content.
2. A diff for every merge into an existing file.
3. The `verify` tiers: each check, its command, its tier and its measured time. Also list the baseline
   failures and CI-only checks.
4. How hooks will be turned on (`core.hooksPath` or the existing hook manager).
5. The CI change: the `factoree` workflow when the project uses GitHub Actions; the snippet to paste
   when it uses another CI; nothing when it has no CI (then the local hook is the only enforcement, and
   `AGENTS.md` says so).

Wait for approval. Adjust and show the plan again if the user asks for changes.

## 5. Write

On branch `factoree/onboard`, in each affected repo:

| Template | Goes to | When |
|---|---|---|
| `templates/context/AGENTS.md` | `AGENTS.md` | always (create or merge) |
| `templates/context/CLAUDE.md` | `CLAUDE.md` | always (see `references/merge-rules.md`) |
| `templates/context/decisions.md` | `docs/decisions.md` | if missing |
| `templates/context/known-issues.md` | `docs/known-issues.md` | if missing; add baseline failures |
| `templates/context/factoree.yaml` | `.factoree.yaml` | always |
| `templates/scripts/verify` | `scripts/verify` | always (fill the checks section only) |
| `templates/githooks/pre-push` | `.githooks/pre-push` | always |
| `templates/githooks/commit-msg` | `.githooks/commit-msg` | attribution `forbid` |
| `templates/githooks/attribution.sh` | `.githooks/attribution.sh` | attribution `forbid` |
| `templates/github/workflows/factoree.yml` | `.github/workflows/factoree.yml` | `forbid` and the project uses GitHub Actions |

Then:

- In every Markdown file you write from a template, fill each `<...>` and delete every `factoree-todo`
  comment and every example line you have no content for (an empty list says "None yet."). In
  `.factoree.yaml`, replace each `<...>`. Keep the `# factoree: managed file` headers and the
  `factoree:checks` markers in `scripts/verify`: re-runs need them. Keep `AGENTS.md` under 150 lines.
- `stack` in `.factoree.yaml` is free text (`node`, `ts`, `go`, `python`, `make`, ...).
- Make `scripts/verify` and the `.githooks/*` files executable.
- List every Factoree-managed file you wrote in `managed_files`: the `.githooks/*` files, the workflow,
  and hook-manager files you created (such as `.husky/pre-push`). Not `.factoree.yaml` itself.
- Turn on hooks as approved: `git config core.hooksPath .githooks`, or the hook-manager wiring in
  `references/merge-rules.md`.
- Commit with a plain message such as `Set up Factoree: context, verify, hooks`. Write no AI
  attribution: under `forbid` the commit hook checks your own commit when hooks are active.

For a multirepo layout, also set up the workspace repo, as described in `references/layout.md`.

## 6. Prove

Follow `references/proof.md`: run `verify`, show the hook rejecting a forbidden commit, and check
that the default branch is untouched. Show the real output, not a summary.

## 7. Report

Report the files written, the proof output, the baseline failures, the CI-only checks, anything you
couldn't determine, and the branch name. Then ask whether to push and open a pull request. If the
user says yes, do it, then watch CI and report its result.
