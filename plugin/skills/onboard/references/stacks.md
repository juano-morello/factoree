# Finding the commands

Read all three. CI tells you what the project requires; manifests and docs add the rest:

1. **CI config** (`.github/workflows/*.yml`, `.gitlab-ci.yml`, `.circleci/`, `Jenkinsfile`,
   `buildkite`). What CI runs is the project's real definition of healthy, so `verify` includes all of it.
   Note which steps need services (`services:`, database URLs) or secrets (`secrets.*`); those are
   CI-only.
2. **Manifests:** `package.json` scripts, `Makefile` targets, `justfile`, `Taskfile.yml`, `go.mod`,
   `pyproject.toml` (tool sections), `Cargo.toml`, `project.godot`.
3. **README** and `CONTRIBUTING.md`.

Use the project's own package manager and lockfile: `npm` with `package-lock.json`, `pnpm` with
`pnpm-lock.yaml`, `yarn` with `yarn.lock`, `bun` with `bun.lockb` or `bun.lock`. Never switch it.

## Notes per stack

**Node and TypeScript**
- fast: `lint`, `typecheck` (or `tsc --noEmit`), `format:check`.
- full: `test`, `build`, end-to-end tests (Playwright, Cypress).
- Playwright needs browsers (`npx playwright install`) and often a running app or database; if CI
  starts services for it, it's CI-only.
- `next build` can need environment variables. If it fails only because a secret is missing, it's
  CI-only, not a baseline failure.

**Go**
- fast: `gofmt -l .` (fails when it lists files), `go vet ./...`.
- full: `go test ./...` (add `-race` if CI does), `staticcheck ./...` if CI runs it.

**Python**
- fast: `ruff check`, `ruff format --check` or `black --check`, `mypy` if quick.
- full: `pytest`.
- Use the project's runner (`uv run`, `poetry run`, `hatch run`) if it has one.

**Rust**
- fast: `cargo fmt --check`, `cargo clippy -- -D warnings`.
- full: `cargo test`.

**Godot**
- fast: `gdlint`, `gdformat --check`, if the project uses gdtoolkit.
- full: a headless test run (`godot --headless -s addons/gut/gut_cmdln.gd` or gdUnit4's runner), if
  present.
- Scene and visual checks are for people, not `verify`.

## Writing checks into `scripts/verify`

One line per check, between the `factoree:checks` markers:

```sh
check fast "lint" npm run lint
check fast "typecheck" npm run typecheck
check full "build" npm run build
check full "unformatted go files" sh -c 'test -z "$(gofmt -l .)"'
ci_only "e2e" "needs MySQL and Playwright browsers started by CI"
```

Name each check after what it proves, not after the tool.
