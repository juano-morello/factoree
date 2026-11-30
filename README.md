# Factoree

Factoree puts the discipline for working with coding agents **into the repository**, where every agent and every
person meets it, instead of into prompts an agent can skip:

- **Context:** `AGENTS.md` (read natively by Codex; `CLAUDE.md` imports it), `docs/decisions.md`, `docs/known-issues.md`.
- **Verification:** one `scripts/verify` command, with a fast tier for every push and a full tier that mirrors CI.
- **Enforcement:** git hooks, with a CI job as the backstop for clones that never installed them.

It works the same in Claude Code and Codex, inside T3 Code or without it.

## Install

Claude Code:

```sh
claude plugin marketplace add juano-morello/factoree
claude plugin install factoree@factoree
```

Codex:

```sh
codex plugin marketplace add juano-morello/factoree
codex plugin add factoree@factoree
```

## Use

In any project folder (a single repo, a monorepo, or a folder holding several repos), ask your agent to
**onboard Factoree**. It reads the project, asks a few questions, shows you the plan, writes on a
`factoree/onboard` branch once you approve, and proves the result: `verify` runs, and the commit hook
rejects a forbidden commit. It never pushes or opens a pull request without your yes.

To call the skill by name: `/factoree:onboard` in Claude Code, `$factoree:onboard` in Codex.

## Develop

```sh
sh tests/run.sh
```

Why Factoree is shaped this way: [docs/design.md](docs/design.md). Eval results: [evals/results/](evals/results/).

## License

MIT
