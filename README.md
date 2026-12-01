# skills

Agent skills by [codila125](https://github.com/codila125). This repository is a plugin
marketplace named `codila125` for both **Claude Code** and **Codex**. The skills
are plain Markdown with [Agent Skills](https://agentskills.io) frontmatter, so other
agents can use them too.

## Plugins

| Plugin | Skills | What it does |
|---|---|---|
| [`engineering`](plugins/engineering/README.md) | `ship`, `ship-mini` | Takes one request from idea to delivered software through an orchestrated crew of agents. You give the request at the start and review the result at the end. |
| [`learning`](plugins/learning/README.md) | `socratic-tutor` | A strict Socratic tutor that takes you from your current level to mastery of a topic you choose. Copied from [janestreet/agent_skills](https://github.com/janestreet/agent_skills) (MIT). |

## Install

| Agent | Install | Update |
|---|---|---|
| Claude Code | `claude plugin marketplace add codila125/skills`<br>`claude plugin install codila125-engineering@codila125`<br>`claude plugin install codila125-learning@codila125` | `claude plugin marketplace update codila125`, or turn on auto-update under `/plugin` → Marketplaces |
| Codex | `codex plugin marketplace add codila125/skills`<br>`codex plugin add codila125-engineering@codila125`<br>`codex plugin add codila125-learning@codila125` | `codex plugin marketplace upgrade` |
| Other agents | `npx skills add codila125/skills -g` | `npx skills update -g` |

In Claude Code, plugin skills are namespaced: run `/codila125-engineering:ship`, `/codila125-engineering:ship-mini`, or `/codila125-learning:socratic-tutor`.
In Codex, mention `$ship` or `$ship-mini`.

### Manual install

Clone the repository and symlink the skills into your agent's skills folder. Keep
`ship` and `ship-mini` together, because `ship-mini` reads files from `../ship`.

```sh
git clone https://github.com/codila125/skills ~/Developer/skills
ln -s ~/Developer/skills/plugins/engineering/skills/ship      ~/.claude/skills/ship
ln -s ~/Developer/skills/plugins/engineering/skills/ship-mini ~/.claude/skills/ship-mini
```

## Layout

```
.claude-plugin/marketplace.json   Claude Code marketplace
.agents/plugins/marketplace.json  Codex marketplace
plugins/<plugin>/
  .claude-plugin/plugin.json      Claude Code plugin manifest
  .codex-plugin/plugin.json       Codex plugin manifest
  skills/<skill>/
    SKILL.md                      the skill (frontmatter + instructions)
    agents/openai.yaml            Codex display name and default prompt
scripts/validate.py               checks run in CI
```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Every push and pull request runs
[`validate.yml`](.github/workflows/validate.yml). It has three checks:

- **Skill files**: runs `scripts/validate.py`. It checks that each skill's frontmatter
  `name` matches its folder name, that each skill has a description of 1024 characters
  or fewer, and that each skill has an `agents/openai.yaml`. It also checks that both
  marketplaces list the same plugins, that every plugin has a Claude and a Codex
  manifest, that all JSON parses, that relative Markdown links point to real files, and
  that shell scripts are executable and have valid syntax.
- **Shellcheck**: runs `shellcheck` on every `*.sh` in `plugins/`.
- **Claude plugin validate**: runs `claude plugin validate` on the marketplace and on
  each plugin.

## License

[MIT](LICENSE) © codila125. Use, change, and share these skills freely; keep the copyright notice and license text in copies.
