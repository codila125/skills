# Orchestration reference

Consulted on demand by the `qa` orchestrator: crew modes, Herdr recipes, gate
runs, the git guard, resume, approvals, abort. The steps themselves live in
[`SKILL.md`](SKILL.md).

The installed `herdr` binary is the authority for syntax. If a command here
fails, run `herdr <group>` to print its real usage before improvising.

## Crew modes

Pick the first mode the environment supports; record it in `state.json` and
`log.md`.

| Mode | When | How |
|------|------|-----|
| `herdr` | `test "${HERDR_ENV:-}" = 1` passes | Worker agents in panes, as below |
| `subagents` | the agent has a subagent/task dispatch tool | One dispatch per role, given the role section of [`ROLES.md`](ROLES.md), `brief.md`, and its input files, on the role's model and effort where the tool accepts them; the orchestrator writes the returned text to the run file |
| `sequential` | neither exists | One role at a time in this context: read that role's section, do the work, write its file, then move on |

`sequential` loses cross-family independence. Keep the one place it matters:
write `test-plan.md` before reading the change's diff, and do not read it at all
until the plan's gate is green.

## Layout

Test the current checkout in place. For another branch or a PR, create a
worktree from the **repo root** and read the JSON it returns for the workspace
id, root pane id, and path:

```bash
repo=$(git rev-parse --show-toplevel)
# a PR: fetch its head without touching the user's checkout, then use that sha
git -C "$repo" fetch origin "pull/<n>/head" && target_ref=$(git -C "$repo" rev-parse FETCH_HEAD)
herdr worktree create --cwd "$repo" --branch qa/<slug> --base <target_ref> \
  --label qa-<slug> --trust-repository --no-focus
```

`--trust-repository` is not optional: without it the first worker stops on a
repository-trust dialog. Outside Herdr, `git worktree add -b qa/<slug>
<path> <target_ref>` does the same. Record `target_ref`, `base_ref`, `worktree`,
and the branch in `state.json`.

Panes:

| Pane | Holds | Notes |
|------|-------|-------|
| `gates` | a plain shell, never an agent | regression gates run here and only here; `--cwd <checkout under test>` |
| `app` | the running software, when the runner asks for a long-lived server | optional; the runner can launch inside its own pane instead |
| one pane per role | that role's agent | closed when the phase ends |

```bash
herdr tab create --workspace <workspace> --cwd <checkout> --label gates --no-focus
herdr pane split <pane> --direction right --cwd <checkout> --no-focus
```

Two live agents at most: the planner and the runner never overlap.

## Spawn

```bash
herdr agent start <role> --kind <kind> --pane <pane> -- <model args> <effort args>
```

Model and effort flags per kind come from [`CREW.md`](CREW.md).

## Handoff

Confirm the target is ready before prompting — `--wait` matches the completion
of a turn already in flight, so a stale `done` can be mistaken for the new one:

```bash
herdr agent get <role>            # expect state idle or done
herdr agent prompt <role> "<role prompt>" --wait --until done --until blocked --timeout <ms from the table below>
```

| Phase | Timeout (ms) |
|-------|--------------|
| test plan | 900000 |
| execute | 1800000 |
| re-test | 900000 |

Worker states:

| State | Meaning | Orchestrator move |
|-------|---------|-------------------|
| `idle` / `done` + `REPLY DONE <file>` | output written | read the frontmatter, run the gate |
| `BLOCKED <reason>` | none of brief, repo, default answered it | answer it, or escalate |
| `blocked` (dialog) | approval prompt | see Approvals |
| timeout / stall | unknown — not proof the prompt was lost | `herdr agent read <role> --lines 20` before acting, never resend blind |

## Gate runs

`herdr pane run` types into a pane and returns no exit status, so the gate
script writes markers and the marker is what you read:

```bash
herdr pane run <gate_pane> "<skill>/scripts/gate.sh regression-r<n> <run>/evidence/gate-regression-r<n>.log \
  '<test command 1>' '<test command 2>'"
herdr pane wait-output <gate_pane> --regex 'GATE_DONE regression-r<n> = [0-9]+' --lines 5 --timeout 1200000
```

Read only the `GATE_DONE` line when it is green; on red, read the `GATE_EXIT`
lines to name the failing command, and hand the log path to the runner. Record
`gates.regression-r<n>` in `state.json`. The log ends with the same `GATE_DONE`
line, so in a mode without panes, read the log's last line.

Gate commands read stdin from `/dev/null`, and each may run `GATE_TIMEOUT`
seconds (default 1200, `0` for no limit) before it is stopped with code 124. A
slow suite raises the limit for that run and logs why.

Mechanical gates use `<skill>/scripts/check.sh`; a `MISSING` line names exactly
what to send back to the owning worker.

## Context budget

The orchestrator accumulates verdicts, not content. Open a run file for its
frontmatter and only the section a gate named; the `blocking` and
`open-questions` counts say how much is inside before you look. Read only the
latest round of `qa-report.md`. `state.json` survives a cleared context, so
clearing at a phase boundary is cheap.

## Git guard

QA workers never commit, push, merge, or rewrite history. Where the harness has
hooks, enforce that instead of only instructing it: wire
`<skill>/scripts/guard-git.sh` as the pre-tool hook for shell commands. It reads
the command from argv or from a hook's JSON on stdin, and exits 2 to block push,
merge, rebase, `commit --amend`, working-tree resets and discards, and history
rewrites — after any `git -C <dir>` or `-c` options, anywhere in a compound
command.

```bash
<skill>/scripts/guard-git.sh "$command"                                    # argv form
<skill>/scripts/guard-git.sh <<< '{"tool_input":{"command":"git push"}}'   # hook form
```

## Resume

`state.json` is the resume point; `log.md` is the story. On a new session:

```bash
<skill>/scripts/run-folder.sh list .qa qa
```

It prints one tab-separated line per `running` or `aborted` qa run — path,
status, phase, request — from the repo root and every worktree. Match the user's
request against the request column, run `check.sh ready <run> <phase>`, then
re-enter at `phase` with the counters as they stand. Confirm the worktree still exists
(`git -C <worktree> status`, `herdr agent list`) before prompting anything, and
close panes left over from a dead session.

## Approvals

- Repository-trust or folder-trust dialog on the checkout under test: approve.
- Any dialog whose action stays inside the checkout, the run folder, and the
  brief's environment (launching the app, a local dev server, a browser on it):
  approve.
- Anything that edits source, touches files outside the checkout, installs a
  global, signs in with a real credential, or reaches past the report grants:
  escalate, never approve.

## Abort

On user stop, killed session, or an abandoned run:

1. Close worker panes and any `app` pane (`herdr pane close`); leave the worktree
   and `.qa/` intact.
2. Set `state.json.status = "aborted"` and append the reason to `log.md`.
3. Report what was checked, what was not, and the phase to resume from.
