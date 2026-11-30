# <Project name>

<!-- factoree-todo: fill every <...> from what you read in the project; delete these comment lines. Stay under 150 lines: link to docs for detail. -->

## What this is

<One paragraph: what the project does, who uses it, and what matters most about it.>

## Layout

<!-- factoree-todo: the folders an agent needs to find its way, one line each. Multirepo child: add "Part of a workspace; read ../AGENTS.md first." -->
- `<path>/` — <what lives there>

## Commands

- `scripts/verify --fast` — <what the fast tier checks>; run before every push.
- `scripts/verify` — every check that can run locally, including what CI runs. Run it before saying work is done.
- `scripts/verify --list` — what each tier runs, and which checks are CI-only and why.
- <dev server, build, other commands people actually use>

## Setup for every clone

<!-- factoree-todo: one of the two lines below, matching .factoree.yaml `hooks`, plus setup steps such as `npm ci`. If the hook manager isn't installed, say hooks are inactive until it is. -->
- `git config core.hooksPath .githooks` — turns on the commit and push hooks.
- Hooks run through <husky|lefthook|pre-commit>; `<install command>` turns them on.
- Factoree's hooks are not active: <existing hooks, e.g. Git LFS> own `.git/hooks`. To turn them on, call
  `.githooks/commit-msg "$1"` and `.githooks/pre-push` from those hooks.

## Conventions

<!-- factoree-todo: rules found in existing agent files, README, CONTRIBUTING and config. Keep every existing rule. -->
- <rule>

## Risk areas

Changes here need a short written spec and the owner's approval before implementation. The list lives in
`.factoree.yaml` (`risk_areas`); this is its summary.

<!-- factoree-todo: if there are none, write "None yet." -->
- **<topic>** (`<paths>`) — <why>

## Enforced by structure

| Rule | Enforced by |
|---|---|
| `scripts/verify --fast` passes before a push | `.githooks/pre-push` (bypass once: `FACTOREE_SKIP_VERIFY=1 git push`) |
| <No AI attribution in commits (and PRs, when the factoree workflow exists)> | <`.githooks/commit-msg`, and the `factoree` workflow when present> |
| <CI checks> | <workflow file; if the project has no CI, drop this row and note that the hooks are the only enforcement> |

Anything not in this table is advice, not a guarantee.

## More

- `docs/decisions.md` — settled choices and why. Check before reopening one.
- `docs/known-issues.md` — gotchas, each with what would reopen it.
