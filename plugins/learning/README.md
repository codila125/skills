# learning

Skills for learning a topic yourself, with the agent as your tutor.

| Skill | What it does |
|---|---|
| [`socratic-tutor`](skills/socratic-tutor/SKILL.md) | A strict tutor that teaches a topic of your choice by questioning: a concept map, a placement probe, one question per turn, levels earned on evidence, cold review checks, and a capstone. |

## Usage

`socratic-tutor` starts when you ask to be taught, quizzed, or drilled on a topic
("teach me X", "quiz me on X"). It doesn't start for one-off "explain X" questions.
You can also call it directly:

| Agent | Command |
|---|---|
| Claude Code (plugin) | `/codila125-learning:socratic-tutor teach me Bayesian statistics` |
| Codex | `$socratic-tutor teach me Bayesian statistics` |

## Credits

`socratic-tutor` is this repository's own, inspired by the skill of the same name in
[janestreet/agent_skills](https://github.com/janestreet/agent_skills).
[`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) records the source and its license.
