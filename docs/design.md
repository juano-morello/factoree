# Factoree: design

## The problem

A coding agent starts each session knowing nothing about the project. It can't be trusted when it says
"done", and the rules it's given in prompts and skills are advice: an agent under pressure skips them.
Orchestration layers built around agents add latency and supervision without fixing either problem.

Factoree puts the discipline **into the repository**, where every agent and every person meets it:

| Problem | What Factoree adds | Why it holds |
|---|---|---|
| Re-explaining the project | `AGENTS.md` (Codex reads it; `CLAUDE.md` imports it), `docs/decisions.md`, `docs/known-issues.md` | Versioned with the code; read by any agent |
| Trusting "done" | `scripts/verify`: a fast tier for every push, a full tier with everything that can run locally | One command, real output |
| Rules that get skipped | Git hooks, and a CI job as the backstop | A hook or CI job can't be talked out of a rule |

It ships as one plugin that Claude Code and Codex both install from the same marketplace. It has no CLI,
daemon or database.

## Principles

- **Structure over instructions.** A rule that matters is a hook, a check or a CI job. Anything else is
  labelled as advice.
- **Evidence over assertions.** Onboarding ends by running `verify` and showing the commit hook reject
  a forbidden commit.
- **Fast, or it fails.** Onboarding a single repo should take minutes. The pre-push tier stays well under
  a minute, and slow checks belong in CI.
- **Never surprise the project.** No commits to the default branch, no pushes or pull requests without a
  yes, no installs or downloads, and no silent takeover of existing hooks.

## The onboard skill

**Read → ask → propose → write → prove → report.** The agent reads the layout, stack, CI, manifests,
existing agent files and hooks. It asks only what the project can't answer, in one message: risk areas,
the attribution rule (`forbid` or `off`, chosen per project), and stale files. It then proposes every file
with diffs, and writes on a `factoree/onboard` branch once approved.

### Layouts

- **Single repo:** one project.
- **Monorepo:** one repo, one root `AGENTS.md`, and nested ones only where a package differs.
- **Multirepo:** a folder holding several repos. Each repo is onboarded on its own, and the root becomes
  a small workspace repo that maps them. Codex reads `AGENTS.md` only from a repo's root down, so each
  child links to `../AGENTS.md`.

### What `verify` runs

Everything CI checks, plus the project's own check scripts, classified **before anything runs**:

- **fast:** lint, format, typecheck.
- **full:** tests, build.
- **ci-only:** steps that need services or secrets. They're never run locally.
- **baseline failures:** checks already red on the default branch. They're kept out and recorded, so
  nobody is blocked by old failures.

### Ownership

Factoree owns its hooks, its workflow, the engine of `scripts/verify`, and the bookkeeping in
`.factoree.yaml`. Those are refreshed on a re-run unless the project edited them. The project owns its
context files, the checks inside `scripts/verify`, its risk areas and its choices; those change only
through a diff the user approves. A re-run on an unchanged project changes nothing.

### Existing hooks

Setting `core.hooksPath` would silently disable husky, lefthook, pre-commit, simple-git-hooks, Git LFS's
hooks and hand-written ones. So Factoree wires itself into an existing manager, or leaves its hooks
inactive and documented, with CI as the backstop.

## How it's tested

- **Unit tests** (`tests/`) for the shipped shell scripts. They run against real git repos and real
  pushes, covering the attribution matcher (human co-authors pass, `git commit -v` diffs are ignored),
  the hooks, the `verify` engine and CI script injection.
- **Evals** (`evals/`): fixtures for each layout plus an existing-hooks case, a deterministic checker,
  and recorded rounds of real onboarding runs under Claude and Codex, including re-runs.
