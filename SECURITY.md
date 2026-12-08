# Security policy

## Reporting a vulnerability

Report it privately through GitHub:
[Security → Report a vulnerability](https://github.com/codila125/skills/security/advisories/new).
Please don't open a public issue. You'll get a reply within 7 days, and a fix or
a decision within 30.

## What counts

These skills run with your agent's permissions, and their scripts run in your
shell. In scope:

- A script in `plugins/*/skills/*/scripts/` that runs, deletes, or sends
  something it shouldn't — including a way past `guard-git.sh`.
- Skill instructions that lead an agent to act outside what the user granted:
  pushing, merging, deploying, or touching files outside the run's worktree
  without a grant.
- A way for repository content an agent reads (a file, a PR body, a test
  fixture) to make these skills run commands — prompt injection that the skill
  instructions make easier.
- Secrets that end up in run folders, logs, or PR bodies the skills write.

Out of scope: problems in the agents themselves (Claude Code, Codex, Herdr), and
anything that needs a user to grant the action at intake first.

## Supported versions

Only the latest version on `main` gets fixes. Update with
`claude plugin marketplace update codila125`.
