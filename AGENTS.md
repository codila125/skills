# AGENTS.md

codila125's personal skills, published as a plugin marketplace for Claude Code
and Codex. Plugins live in `plugins/<plugin>/`: `engineering` (`ship`,
`ship-mini`, `qa`, `code-review`) and `learning` (`socratic-tutor`).

## What a skill is here

- **Written or copied, always fitted in.** A skill is written for this repo,
  adapted from another, or copied unchanged when its license allows — as long as
  it fits the rules here. Credits and sources go in the plugin's README or
  `THIRD_PARTY_NOTICES.md`, license texts in `licenses/`. The skill files carry no
  credit text; the one exception is a skill copied unchanged, which keeps its own
  `LICENSE.md` beside it (`socratic-tutor` is one, and stays as it is).
- **Instructions only.** A skill file holds what the agent does, and nothing about
  where it came from or why it changed.
- **One job, callable alone.** Each skill does one job and starts on its own.
- **One owner per job.** Skills may depend on each other inside this repo, never
  on a skill outside it. Shared behaviour lives in exactly one skill; others
  point to it as `<ship>/…`, `<qa>/…`, or `<code-review>/…` and name the
  dependency in their `compatibility:` line. `ship` owns orchestration, crew
  policy, layout, scripts, references, and shared templates; `qa` owns the QA
  roles and templates; `code-review` owns the reviewers, the review procedure,
  the lead-judge step, and the review template.
- **Agent-agnostic.** Skill content works in any Agent Skills runtime. Anything
  Claude- or Codex-specific belongs in the manifests and `agents/openai.yaml`.
  Orchestrator skills set `disable-model-invocation: true`.
- **Deterministic.** A gate a script can check is a script (exit code plus
  `MISSING` lines), not a sentence. Scripts run on bash 3.2.

## Writing

Write for the agent that runs it: short, positive instructions; each meaning in
one place; steps that end on a checkable "done when"; leading words over
restated triads; delete any sentence that changes nothing. Procedures go in
`references/`, skeletons in `templates/`.

## Before a commit

```bash
python3 scripts/validate.py
bash tests/run.sh
BASH_BIN=/bin/bash bash tests/run.sh
shellcheck -S warning $(git ls-files '*.sh')
python3 scripts/check-version-bump.py main
claude plugin validate plugins/<plugin>
```

- A script change or bug fix lands with its test in `tests/<skill>/`.
- Any change under `plugins/<plugin>/` except its README raises `version` in both
  of its manifests.
- A new skill gets `agents/openai.yaml`, a row in its plugin README, and both
  marketplaces stay in step.

## Git and GitHub

- Branch off `main`; `main` changes only through a PR.
- PR body follows `.github/pull_request_template.md`: Summary, Evidence, Merge
  Danger.
- Merge only when the user says so and checks are green, with
  `gh pr merge --rebase --delete-branch` (squash and merge commits are off).
- Never comment, review, or post on GitHub in the user's name unless asked; hand
  the user the exact text instead.

## Working with the user

The user writes tersely and wants action, not options. Do the obvious thing,
give one recommendation where a choice is real, and report results plainly.
