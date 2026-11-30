# Ownership and merging

## Who owns what

| Owner | Files | On a re-run |
|---|---|---|
| Factoree | The paths in `managed_files` (the `.githooks/*` files and the workflow it wrote), the one line it added to each hook-manager file, `scripts/verify` outside its `factoree:checks` markers, and `.factoree.yaml` except `choices` and `risk_areas` | Replaced from the current templates without asking, unless the project edited them: then show the diff and ask |
| Project | `AGENTS.md`, `CLAUDE.md`, `docs/decisions.md`, `docs/known-issues.md`, the checks between the `scripts/verify` markers, and `choices` and `risk_areas` in `.factoree.yaml` | Changed only through a diff the user approves |

Factoree never deletes a project-owned file.

## An existing `CLAUDE.md` or `AGENTS.md`

1. Keep every rule. Losing one is the worst outcome of onboarding.
2. Move content that applies to every agent into `AGENTS.md`, under the matching section.
3. Content that applies only to Claude (Claude-specific tools, settings, slash commands) stays in
   `CLAUDE.md`, below the `@AGENTS.md` line.
4. When both files exist and disagree, ask the user which rule stands. Don't pick.
5. If the result would exceed 150 lines, keep the rules and move long explanations into
   `docs/` files linked from `AGENTS.md`.
6. Show the before and after as a diff in the proposal.

An `AGENTS.md` in a subfolder belongs to that subfolder. Leave it there, and merge only if the user
asks.

## Existing hook managers

Setting `core.hooksPath` silently turns off husky, lefthook, pre-commit, simple-git-hooks, Git LFS's
hooks and any hand-written hook in `.git/hooks/` for everyone. When any of these is present, still write
`.githooks/*`, don't set `core.hooksPath`, and wire the hooks into the manager:

- **husky:** add the line `.githooks/commit-msg "$1"` to `.husky/commit-msg` (create the file if
  needed) and `.githooks/pre-push` to `.husky/pre-push`. For husky v8 and older (a `.husky/_/husky.sh`
  exists), a new file needs the `#!/bin/sh` and `. "$(dirname "$0")/_/husky.sh"` lines and an exec bit.
- **lefthook:** in `lefthook.yml`, under `commit-msg: commands: factoree: run: .githooks/commit-msg {1}`
  and `pre-push: commands: factoree: run: .githooks/pre-push`.
- **pre-commit:** add a `local` repo with two hooks, `id: factoree-commit-msg` (`stages: [commit-msg]`,
  `entry: .githooks/commit-msg`, `language: script`) and `id: factoree-pre-push`
  (`stages: [pre-push]`, `entry: .githooks/pre-push`, `language: script`, `pass_filenames: false`), and
  add `commit-msg` and `pre-push` to `default_install_hook_types`, or `pre-commit install` won't
  activate them.
- **simple-git-hooks:** add `"commit-msg": ".githooks/commit-msg $1"` and `"pre-push": ".githooks/pre-push"`
  to its config, merging with any existing command using `&&`.
- **Git LFS, a custom `core.hooksPath`, or hand-written `.git/hooks/*`:** don't touch them. Record
  `hooks: inactive`, write in `AGENTS.md` how to call `.githooks/commit-msg` and `.githooks/pre-push` from
  the existing hooks, and mark the hooks inactive in the report and in the "Enforced by structure"
  table. CI is then the only backstop; if the project has no CI, say plainly that nothing enforces the
  rules until someone chains the hooks.

Record the manager in `.factoree.yaml` under `hooks`, and describe the setup in `AGENTS.md` under
"Setup for every clone".

**A manager whose files exist but isn't installed** (for example `.husky/` with no `husky` dependency,
no `prepare` script and no `core.hooksPath`): wire the files as above and stop there. Don't install it,
don't run `npx`, don't write `.git/hooks`, and don't add scripts. Write in `AGENTS.md` that hooks are
inactive until a clone runs the manager's install (for husky: add it as a dev dependency with a
`prepare` script, or run `npx husky` once), and say it in the report. The proof then runs the hook
directly (see `proof.md`).

## Existing CI

Don't change existing CI jobs: other people depend on them. Add only `.github/workflows/factoree.yml`.
If the project's CI is not GitHub Actions, show the user a snippet with the same two commands
(`sh .githooks/attribution.sh --range "$BASE..$HEAD"` and the PR body piped into
`sh .githooks/attribution.sh --stdin`), passing values through environment variables, never through
template interpolation.
