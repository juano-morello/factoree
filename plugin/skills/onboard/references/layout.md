# Layout detection

Decide from the folder you were started in.

## Single repo

`git rev-parse --show-toplevel` succeeds, and the repo has one set of project manifests at or near the
root. Onboard it as one project: `layout: single`, with one `projects` entry.

## Monorepo

One git repo with either of these:

- workspace markers: `package.json` `workspaces`, `pnpm-workspace.yaml`, `go.work`, `turbo.json`,
  `nx.json`, `[workspace]` in `Cargo.toml`, `lerna.json`; or
- several manifests (`package.json`, `go.mod`, `pyproject.toml`, `Cargo.toml`, `project.godot`) in
  separate subfolders.

Write `layout: monorepo`, with one `projects` entry per package that has its own commands, plus `.` when
the root has its own checks.

- The root `AGENTS.md` covers the whole repo: layout, shared commands, conventions.
- Add a nested `AGENTS.md` only in a package whose commands or conventions differ from the root. Keep
  it short and start it with "Read ../AGENTS.md first" (adjust the path). Claude Code and Codex both
  read nested files when working in that folder.
- The root `scripts/verify` runs per-package checks. For `--fast`, use the repo's own affected-only
  tool when it has one (`turbo run lint --filter=...[HEAD^1]`, `nx affected`, `go list` diffs).
  Otherwise run every package's fast checks, if that stays under 60 s.

## Multirepo

The folder is **not** a git repo but holds two or more git repos as direct children. Write
`layout: multirepo`.

1. Onboard each child repo as a single repo, with its own branch `factoree/onboard`. In each child's
   `AGENTS.md` Layout section, add: "Part of a workspace; read `../AGENTS.md` first." Codex reads
   `AGENTS.md` only from the git root down, so it won't find the parent's file on its own.
2. With the user's yes, make the root a **workspace repo**:
   - `git init -b <branch>`, using the children's default branch name (else `main`). Add a `.gitignore`
     listing every child repo folder and each root file or folder the user chose to ignore. Commit the
     ones the user chose to keep. Nothing at the root stays untracked.
   - Write `AGENTS.md`: what the workspace is, each repo with its purpose and remote, how the repos
     depend on each other, the order to change them in, and how to run them together.
   - Write `CLAUDE.md` (`@AGENTS.md`), `docs/decisions.md` for decisions that span repos, and
     `.factoree.yaml` with `layout: multirepo`, `repos: [{path, remote}]` (from
     `git -C <child> remote get-url origin`, so another machine can clone the set; null when there's
     none or when it's a local path, which wouldn't work elsewhere and would leak a home folder),
     `choices`, cross-repo `risk_areas`, `hooks` and `managed_files`. Leave out `projects` and
     `baseline_failures`.
   - Use the `AGENTS.md` template, but replace Commands with how to work across the repos, drop the
     `scripts/verify` lines and the pre-push row, and point to each child's `AGENTS.md`.
   - Under attribution `forbid`, also add `.githooks/commit-msg` and `.githooks/attribution.sh` and set
     `core.hooksPath`, so the workspace repo keeps the rule its `AGENTS.md` states. No `scripts/verify`
     and no pre-push hook: the children own the checks.
   - Each child's `.factoree.yaml` says `layout: single`.
   - If a root `CLAUDE.md` or `AGENTS.md` already exists, merge it (see `merge-rules.md`).
   - Commit straight to the new repo's default branch, since there's nothing to protect yet.
   - Creating a remote for the workspace repo needs the user's yes.
3. Never change the contents of root files or folders that aren't repos. Mention them in the workspace
   `AGENTS.md` if they matter.

## Not a git repo, no git repos inside

Stop. Say what you found (for example "a flat folder of files, no git history"), and that Factoree
needs a git repository. Offer nothing else.
