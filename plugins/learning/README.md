# learning

Skills for learning a topic yourself, with the agent as your tutor.

| Skill | What it does |
|---|---|
| [`socratic-tutor`](skills/socratic-tutor/SKILL.md) | A strict personal tutor that teaches a topic of your choice using the Socratic method: a diagnostic, a skill map with levels 0-5, one question at a time, spaced review, and a final assessment. |

## Usage

`socratic-tutor` starts when you ask to be taught, quizzed, or drilled on a topic
("teach me X", "quiz me on X"). It doesn't start for one-off "explain X" questions.
You can also call it directly:

| Agent | Command |
|---|---|
| Claude Code (plugin) | `/codila125-learning:socratic-tutor teach me Bayesian statistics` |
| Codex | `$socratic-tutor teach me Bayesian statistics` |

## Install

```sh
/plugin install codila125-learning --marketplace codila125/skills
```

The [root README](../../README.md#install) covers Codex, other agents, and a manual install.

## Credits

`socratic-tutor` is copied unchanged from
[janestreet/agent_skills](https://github.com/janestreet/agent_skills)
(commit `45a7e47`), © 2026 Jane Street Group, LLC, under the MIT License. Its license
is in [`skills/socratic-tutor/LICENSE.md`](skills/socratic-tutor/LICENSE.md).
