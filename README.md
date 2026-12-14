# skills

[![Validate skills](https://github.com/codila125/skills/actions/workflows/validate.yml/badge.svg)](https://github.com/codila125/skills/actions/workflows/validate.yml) [![License: MIT](https://img.shields.io/github/license/codila125/skills.svg)](LICENSE)

Agent skills by [codila125](https://github.com/codila125). This repository is a plugin
marketplace named `codila125` for both **Claude Code** and **Codex**. Every skill is a
plain Markdown `SKILL.md` with [Agent Skills](https://agentskills.io) frontmatter. The
four engineering skills add one Claude Code field, `disable-model-invocation`, which
other runtimes ignore; it also keeps them off claude.ai uploads and the Skills API,
which accept the spec's six fields only. `socratic-tutor` uses those six only.

## Plugins

| Plugin | Skills | What it does |
|---|---|---|
| [`engineering`](plugins/engineering/README.md) | `ship`, `ship-mini`, `qa`, `code-review` | Takes one request from idea to delivered software through an orchestrated crew of agents, or QAs or reviews existing work. You give the request at the start and review the result at the end. |
| [`learning`](plugins/learning/README.md) | `socratic-tutor` | A strict Socratic tutor that takes you from your current level to mastery of a topic you choose. Copied from [janestreet/agent_skills](https://github.com/janestreet/agent_skills) (MIT). |

## Install

| Agent | Install | Update |
|---|---|---|
| Claude Code | `claude plugin marketplace add codila125/skills`<br>`claude plugin install codila125-engineering@codila125`<br>`claude plugin install codila125-learning@codila125` | `claude plugin marketplace update codila125`, or turn on auto-update under `/plugin` → Marketplaces |
| Codex | `codex plugin marketplace add codila125/skills`<br>`codex plugin add codila125-engineering@codila125`<br>`codex plugin add codila125-learning@codila125` | `codex plugin marketplace upgrade` |
| Other agents | `npx skills add codila125/skills -g` | `npx skills update -g` |

The four engineering skills read each other's files through `../ship`, `../qa`, and
`../code-review`, so install all four or none. `socratic-tutor` stands alone.

In Claude Code, plugin skills are namespaced: run `/codila125-engineering:ship`, `/codila125-engineering:ship-mini`, `/codila125-engineering:qa`, `/codila125-engineering:code-review`, or `/codila125-learning:socratic-tutor`.
In Codex, mention `$ship`, `$ship-mini`, `$qa`, `$code-review`, or `$socratic-tutor`.

### Manual install

Clone the repository and symlink the skills into your agent's skills folder. Link
all four side by side: each runs on its own, but they read each other's files
through `../ship`, `../qa`, and `../code-review`.

```sh
git clone https://github.com/codila125/skills ~/Developer/skills
ln -s ~/Developer/skills/plugins/engineering/skills/ship      ~/.claude/skills/ship
ln -s ~/Developer/skills/plugins/engineering/skills/ship-mini ~/.claude/skills/ship-mini
ln -s ~/Developer/skills/plugins/engineering/skills/qa        ~/.claude/skills/qa
ln -s ~/Developer/skills/plugins/engineering/skills/code-review ~/.claude/skills/code-review
```

## Layout

```
.claude-plugin/marketplace.json   Claude Code marketplace
.agents/plugins/marketplace.json  Codex marketplace
plugins/<plugin>/
  plugin.json                     portable Agent Plugins manifest
  .claude-plugin/plugin.json      Claude Code plugin manifest
  .codex-plugin/plugin.json       Codex plugin manifest
  skills/<skill>/
    SKILL.md                      the skill (frontmatter + instructions)
    agents/openai.yaml            Codex display name and default prompt
    scripts/                      gate and run-folder scripts the skill calls
scripts/validate.py               file checks run in CI
scripts/check-version-bump.py     version bump check run on pull requests
tests/run.sh                      script tests, run in CI on bash 5 and bash 3.2
tests/<skill>/test-*.sh           a skill's script tests, one file per script or gate
tests/contract/test-templates.sh  templates and gates agree, every skill walked through its phases
tests/repo/test-validate.sh       scripts/validate.py and check-version-bump.py catch what they exist for
```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md), the [code of conduct](CODE_OF_CONDUCT.md),
and the [security policy](SECURITY.md) for reporting vulnerabilities. Every push and pull request runs
[`validate.yml`](.github/workflows/validate.yml). It has these checks:

- **Skill files**: runs `scripts/validate.py`. Per skill: its frontmatter `name`
  matches its folder, it uses only the spec's six keys plus
  `disable-model-invocation`, its description is 1–1024 characters and its
  `compatibility` at most 500, its `agents/openai.yaml` has a display name, a short
  description, and a default prompt naming the skill, its files carry no credit or
  license text, and its plugin README links it. Per plugin: the portable, Claude,
  and Codex manifests agree on name, version, and description, and the Claude
  marketplace's description matches them. Both marketplaces list the same plugins
  from the same sources, and every plugin folder is listed. All JSON parses,
  relative Markdown links point to real files, and shell scripts are executable
  with valid syntax. Between skills: every `<ship>/…`, `<qa>/…`, or
  `<code-review>/…` path a skill names exists, every script subcommand the prose
  names exists, each `SKILL.md` phase list matches `check.sh`, and no sentence of a
  dozen words or more appears in two skill files: each procedure has one owner.
- **Shellcheck**: runs `shellcheck` at warning level on every `*.sh` git tracks or
  sees as untracked (ignored files excepted).
- **Actionlint**: runs `actionlint` on the workflow files, shellcheck included for
  their `run:` blocks.
- **Script tests**: runs [`tests/run.sh`](tests/run.sh) on Linux (bash 5) and on
  macOS's `/bin/bash` 3.2, so the gate scripts are proven on the oldest bash the
  skills support. Each test runs under a time limit, so a hang fails the test
  instead of stalling the job.
- **Plugin version bump** (pull requests): a plugin whose files changed must raise
  its version in all three manifests, or installed copies never update.
- **Claude plugin validate**: runs `claude plugin validate`, with a pinned Claude
  Code version, on the marketplace and on each plugin.

## License

[MIT](LICENSE) © codila125. Use, change, and share these skills freely; keep the copyright notice and license text in copies.
