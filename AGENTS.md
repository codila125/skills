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
  Orchestrator skills set `disable-model-invocation: true`, the one
  Claude-specific frontmatter field allowed. They still install as a plugin or a
  symlink, but claude.ai uploads, the Skills API, and `package_skill.py` reject
  them: those accept the spec's six fields only.
- **Deterministic.** A gate a script can check is a script (exit code plus
  `MISSING` lines), not a sentence. Scripts run on bash 3.2.

## Writing

Write for the agent that runs it: short, positive instructions; each meaning in
one place; steps that end on a checkable "done when"; leading words over
restated triads; delete any sentence that changes nothing. Procedures go in
`references/`, skeletons in `templates/`.

## Before a commit

```bash
scripts/ci.sh
```

It is CI's own entry point; `scripts/ci.sh <step>` runs one step.

- A script change or bug fix lands with its test in `tests/<skill>/`.
- A template change keeps `tests/contract/test-templates.sh` green: the gates
  must still read every heading, column, and frontmatter key they check.
- Any change under `plugins/<plugin>/` except its README raises `version` in all
  three of its manifests.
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
