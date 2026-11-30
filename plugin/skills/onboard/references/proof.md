# Proof

Run each of these in every onboarded repo, on `factoree/onboard`, and show the real output. For a new
multirepo workspace repo, run only 2 and `git status --porcelain` (expect nothing), on its default
branch. Report each repo in its own block.

1. **verify runs.**
   ```sh
   scripts/verify --list
   scripts/verify --fast
   scripts/verify
   ```
   Every included check must pass. A failure here is not a baseline failure, since baseline failures
   were kept out, so fix your setup before reporting.

2. **The commit hook rejects a forbidden commit** (attribution `forbid` only):
   ```sh
   git commit --allow-empty -m "factoree proof" -m "Co-Authored-By: Claude <noreply@anthropic.com>"
   ```
   Expect a non-zero exit and the `factoree: AI attribution is forbidden ...` line. When hooks run
   through a manager that isn't installed in this clone, or are inactive (`hooks: inactive`), don't make
   the commit; run the hook directly instead:
   `m=$(mktemp); printf 'x\n\nCo-Authored-By: Claude <noreply@anthropic.com>\n' > "$m"; .githooks/commit-msg "$m"; echo "exit $?"; rm -f "$m"`
   (expect `exit 1`). Say in the report that the hooks are wired but inactive until the manager is installed.
   If the commit went through anyway, the hooks aren't on: check `core.hooksPath` or the hook manager.
   Undo the proof commit only if `git log -1 --format=%s` prints `factoree proof`, and then only with
   `git reset --soft HEAD~1`, which keeps every file as it is.

3. **The push hook is on.** Run `git config core.hooksPath` (expect `.githooks`), or show the hook
   manager's file that calls `.githooks/pre-push`. For `hooks: inactive`, show that `core.hooksPath` is
   unset and the existing hooks are untouched.

4. **Nothing else changed.**
   ```sh
   git status --porcelain          # expect nothing
   git log --oneline <default>..factoree/onboard
   git rev-parse <default>         # same SHA you recorded in Step 1
   ```

## Report format

```text
Factoree onboarded <path> (<layout>)
Branch: factoree/onboard (<n> commits; default branch untouched)
Files: <created> created, <merged> merged
verify --fast: <n> checks ok (<s> s)   verify: <n> checks ok (<s> s)
CI-only: <name> — <why>
Baseline failures: <name> (recorded in docs/known-issues.md)
Commit hook: rejected an AI-attributed commit (or: run directly; hooks inactive because <reason>)
Not determined: <what you couldn't find out (written in plain words in the files too), or "nothing">
Next: push and open a pull request? (yes/no)
```
