# Evals

Fixtures are tiny projects in each layout. `make-fixture.sh` builds one as real git repos, and
`check.sh` asserts what onboarding must produce (`expected/<name>.yaml`).

```sh
sh evals/make-fixture.sh single /tmp/run/claude-single
# run the onboard skill there under the provider you're testing, then:
sh evals/check.sh /tmp/run/claude-single single
```

In T3 Code, run each provider with a `delegate_task` whose task names the fixture folder, tells the agent
to follow `plugin/skills/onboard/SKILL.md`, and gives answers for the questions (see
`results/2026-11-30.md` for the exact wording). Record each round in `results/`.
