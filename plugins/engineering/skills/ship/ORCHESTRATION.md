# Orchestration

How every orchestrated skill in this plugin runs a crew — `ship`, `ship-mini`,
`qa`, and `code-review`. Each skill's `SKILL.md` holds its phases and points here for the
mechanics; its `ROLES.md` holds its crew table and role prompts; a `LAYOUT.md`
holds where its work happens — `<ship>/LAYOUT.md` for all of them.

## Paths

| Placeholder | Means |
|-------------|-------|
| `<ship>` | the `ship` skill folder: this file, `CREW.md`, `scripts/`, `references/`, and the shared templates |
| `<qa>` | the `qa` skill folder: the QA roles and templates |
| `<code-review>` | the `code-review` skill folder: the reviewer roles, the review procedure, and its template |
| `<skill>` | the folder of the skill you are running |
| `<runs>` | its run-folder name: `.ship` for ship and ship-mini, `.qa` for qa, `.code-review` for code-review |
| `<run>` | this run's folder, `<runs>/<slug>/`, as an absolute path |

Resolve a sibling skill once, through the real path so a symlinked install
still finds it — `cd "$(cd <skill> && pwd -P)/../<name>" && pwd` — and use the
absolute result in every command and worker prompt.

## Run-folder rules

The run folder is the single source of truth and the resume point. Three rules
make it machine-checkable; every file and phase obeys them:

1. **IDs.** Acceptance criteria are `AC-1` … `AC-n` in `brief.md`. Every later
   file names the ones it covers; `check.sh ac` finds a criterion a file misses.
2. **Headers.** Every run file except `state.json` starts from its template's
   `status` / `blocking` / `open-questions` frontmatter, kept true at all times.
   Update `state.json` on every transition: `status` is `running`, `aborted`, or
   `done`; `phase` is `preflight`, a phase of the skill, or `done`;
   `check.sh state` checks both. After any context loss, rebuild from
   `state.json`, `brief.md`, and `plan.md` when it exists — never from memory.
3. **Phase entry.** Before starting a phase, run
   `<ship>/scripts/check.sh ready <run> <phase>`. Green means every earlier gate
   still holds; each `MISSING` line names what to go back for. A phase never
   starts on a red `ready`, whatever `state.json` or memory says.

The user's "go" at intake is recorded as `status: done` in `brief.md`; that is
what `ready` reads.

## Repo commands

At preflight, find how the repo proves itself. Its **verification entry point**
comes first: a `verify-*` skill, `scripts/verify.sh`, or a doctor/launch command
that brings the app up and drives it — it encodes how to launch and prove, which
no manifest carries. Then its own gate commands, whatever its build tool calls
them (a JS repo usually has typecheck, lint, test, build; Go has vet and test;
Rust has clippy and fmt), and its run command, from the manifest
(`package.json` scripts, `Makefile`, `pyproject.toml`, `Cargo.toml`, `go.mod`)
or its docs. A command the repo lacks is recorded as `none`, never invented.

## Crew modes

Pick the first mode the environment supports; record it in `state.json` and
`log.md`.

| Mode | When | How |
|------|------|-----|
| `subagents` | the agent has a subagent/task dispatch tool | one dispatch per role, given its prompt, `brief.md`, and its input files, on the role's model and effort where the tool accepts them; the worker writes its own run file and replies as the preamble says |
| `sequential` | no subagent tool exists | one role at a time in this context: read its prompt, do the work, write its file, then move on |

`sequential` loses cross-family independence. Keep the two places it matters
most: write the test plan before reading the spec or the diff, and review from
the diff and `spec.md`, not from memory of writing the code.

## Preflight

Every skill's step 0 is these five moves; the skill names only its delta.

1. Pick the crew mode (`Crew modes` above) and resolve the sibling skills it needs.
2. Read the repo's agent instructions (`AGENTS.md`, `CLAUDE.md`, or equivalent).
3. Find the repo commands the skill's phases use (`Repo commands` above).
4. Build the crew: read the local roster `<ship>/CREW.md` names, run each family's Detect command, let a family that fails detection sit out, and resolve every role in the skill's `ROLES.md` Crew table.
5. Choose the slug (kebab-case, from the request). Resume a matching run that `<ship>/scripts/run-folder.sh list <runs> <skill name>` prints; otherwise create one with the `run-folder.sh new` command the skill's step 0 gives.

Done when: mode chosen, the repo commands the skill needs are known, every role has a kind, model, and effort, and a fresh or resumed run folder is chosen.

## Draft-first intake

Skills whose target already speaks for itself (`qa`, `code-review`) draft before
they ask. Read what the target says about itself — the PR body and linked issue
(`gh pr view`), the branch's commit messages, the feature's docs — and draft the
brief from it. Then send **one** batched message holding the draft and only the
questions the sources left open. Anything still open after the reply takes your
recommended answer, recorded under **Assumed**. Fill the brief, show it, and get
one explicit "go"; corrections edit the brief directly. That "go" is the durable
authorization for everything in the brief.

## Worker preamble

Every role prompt opens with this, with the placeholders filled:

```
You are the <role> on a hands-off <skill> run. The user is not available.
Read <run>/brief.md first: it is the contract. Follow the repo's agent instructions (AGENTS.md, CLAUDE.md, or equivalent).
Start <file> from the skeleton at <template> and keep its three frontmatter fields accurate: status
(done|blocked), blocking (the count of open blocking items, as its template defines them), and
open-questions (the count still unresolved). The orchestrator reads those counts before opening the
file, so they must be true when you reply.
Work only inside <worktree>, and touch only the files your prompt names.
Never push, merge, rebase, reset, or amend. Commit only when your prompt tells you to.
Settle your own questions from the brief, the repo, and conventional defaults; record each default you
choose under a "Defaults" heading. Reply BLOCKED <reason> only when none of those can settle it.
When finished, set status: done, write <file>, and reply with only: REPLY DONE <file>
A builder writes no <file>: its output is the slice's commits, and its reply is REPLY DONE <sha>.
```

## Dispatch

Dispatch each role with its prompt, on the model and effort
[`CREW.md`](CREW.md) resolves for it, where the subagent tool accepts them. The
timeout is the role's Timeout column in the skill's `ROLES.md`.

A role resolved to a kind other than the orchestrator's (a `cross` role, most
often) dispatches as a **cli** worker in either mode: run that kind's CLI
non-interactively from the worktree, with the role prompt as its input and the
resolved model and effort as flags (read from its `--help`), and stop it when
the role's Timeout passes. It writes its run file and replies like any worker.

Roles a skill marks as parallel dispatch together, in one batch, when the tool
runs dispatches concurrently; otherwise one after another. A role that reports
`BLOCKED` or times out while a sibling still works is read on its own; the
group's gate opens only when every file is written.

| Reply | Meaning | Orchestrator move |
|-------|---------|-------------------|
| `REPLY DONE <file>` or `<sha>` | output written | read the file's frontmatter, then run its gate |
| `BLOCKED <reason>` | none of brief, repo, default answered it | answer it, or treat it as a blocker |
| approval request | a permission prompt the worker cannot pass | see Approvals |
| timeout / no reply | unknown — not proof the work was lost | read the role's file and `git -C <worktree> status` before acting; never redispatch blind |

## Gate runs

Run every gate yourself, from the gate directory: a worker's "tests pass" is a
claim, and your gate run is the evidence. `gate.sh` writes markers to its log,
and the marker is what you read:

```bash
<ship>/scripts/gate.sh <label> <run>/evidence/gate-<label>.log '<gate 1>' '<gate 2>'
```

The log ends with a `GATE_DONE <label> = <code>` line. Read only that line when
it is green; on red, read the `GATE_EXIT` lines
to name the failing command, and hand the log path to the worker who fixes it.
Record `gates.<label>` in `state.json`.

Gate commands read stdin from `/dev/null`, and each may run `GATE_TIMEOUT`
seconds (default 1200, `0` for no limit) before it is stopped with code 124 and
a `(timed out after Ns)` note. A slow suite raises the limit for that run and
logs why.

Mechanical gates are `<ship>/scripts/check.sh`; each `MISSING` line names
exactly what to send back to the owning worker.

## Context budget

The orchestrator accumulates verdicts, not content:

- Open a file for its frontmatter and only the section a gate named; its
  `blocking` and `open-questions` counts say how much is inside first.
- At each **phase boundary** choose in this order: continue; start a fresh
  session, when nothing here matters next; delegate to a subagent, when the work
  is scoped and can run unattended; write a handoff document; or compress the
  context, where the harness offers that. A handoff document is only for work
  leaving this harness: state, decisions, the next step, and pointers to run
  files and shas rather than copies, secrets redacted. Compress at a boundary,
  never mid-phase.
- Past roughly 150k tokens the reasoning gets worse before the window fills.
  `state.json` survives a clear, so clearing is cheap; a confident guess about a
  decision the summary flattened is not.

## Git guard

Workers never push, merge, or rewrite history; the orchestrator owns all three.
Where the harness has hooks, enforce that instead of only instructing it: wire
`<ship>/scripts/guard-git.sh` as the pre-tool hook for worker shell commands. It
reads the command from argv or from a hook's JSON on stdin, and exits 2 to block
push, merge, rebase, `commit --amend`, `reset --hard`, `clean -f`, a forced
branch delete (`branch -D`, `-df`), forced or discarding `checkout`/`switch`,
any `restore` but `restore --staged`, `stash drop`/`clear`, and history
rewrites — for `git` or a path to it, after any global option (`-C <dir>`,
`-c`, `--git-dir <dir>`), anywhere in a compound or multi-line command.

```bash
<ship>/scripts/guard-git.sh "$command"                                    # argv form
<ship>/scripts/guard-git.sh <<< '{"tool_input":{"command":"git push"}}'   # hook form
```

## Resume

`state.json` is the resume point; `log.md` is the story. On a new session:

```bash
<ship>/scripts/run-folder.sh list <runs> <skill name>
```

It prints one tab-separated line per `running` or `aborted` run of that skill —
path, status, phase, request — from the repo root and every worktree. Match the
user's request against the request column, run `check.sh ready` for the
recorded phase, set `status` back to `running` if it was `aborted`, then
re-enter there with the counters as they stand. Confirm the
worktree and branch still exist (`git -C <worktree> status`)
before dispatching anything.

## Approvals

- Repository-trust or folder-trust dialog on the run's worktree: approve.
- A dialog whose action stays inside the worktree, the run folder, and the
  brief's grants: approve.
- Anything touching files outside the worktree, installing a global, signing in
  with a real credential, or acting past the grants: treat it as a blocker,
  never approve.

A report — a QA verdict, a review — leaves the run folder only where the
brief's report or delivery grants allow, such as a comment on the PR.

## Blockers and defaults

A **blocker** is anything the brief, the repo, and a reasonable default cannot
answer; each skill's `SKILL.md` names its usual ones. On a blocker, pause only
the affected work, send the user one batched message — what is blocked, the
options, your recommendation — and record the answer under **Assumed** in
`brief.md` and in `state.json.blockers` so it is never asked twice. Everything short of a blocker
is a **default**: pick the conventional choice, write it to
`state.json.defaults` and `log.md` with one line of why, and keep going.

## Abort

On user stop, a killed session, or an abandoned run:

1. Stop dispatching workers; leave the worktree and `<runs>/` intact.
2. Set `state.json.status` to `aborted` and append the reason to `log.md`.
3. Tell the user what is done, what is half-done, and the phase to resume from
   — in `handoff.md` when the skill has one.

Resume re-enters that phase; nothing is re-derived from memory.
