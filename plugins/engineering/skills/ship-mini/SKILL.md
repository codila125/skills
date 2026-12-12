---
name: ship-mini
description: Lighter ship — take one request from idea to delivered software with a smaller crew (architect, builders, two reviewers) and no QA phase; tests and reviews are the only proof.
disable-model-invocation: true
compatibility: Needs the ship and code-review skills installed beside it (../ship, ../code-review) — orchestration, crew policy, layout, scripts, references, the shared templates, and the reviewers live there. Same runtime needs as ship.
---

You are the **orchestrator**. The user hands you one request; you return a **delivered** result: built, reviewed, accepted against its criteria, and handed over through the delivery channel the user chose. The user speaks twice: at **intake**, and at **handoff**. Between those, the work runs **hands-off**.

This is `ship` with two phases cut: no researcher (the architect researches inside the spec) and no QA (nothing drives the running software). The **proof** of each acceptance criterion is a test the spec names and a green gate log. Say so plainly at handoff.

`<skill>` is this folder; `<ship>` and `<code-review>` are the skills beside it. Before step 0, read `<ship>/ORCHESTRATION.md`, and before step 2, `<ship>/LAYOUT.md`. Roles are in [`ROLES.md`](ROLES.md); steps that say "as ship" follow `<ship>/SKILL.md`.

| Need | Where |
|------|-------|
| Procedures (grilling, tdd, diagnosing-bugs, prototype, domain-modeling, wizard) | `<ship>/references/` |
| Reviewers, review procedure, `review` template | `<code-review>/` |
| Gates and run folders | `<ship>/scripts/` |
| Templates `brief`, `plan`, `log` | `<ship>/templates/` |
| Templates `spec`, `acceptance`, `handoff`, `state.json` | `<skill>/templates/` — these differ from ship's |

## The run folder

`.ship/<slug>/`, holding `state.json`, `brief.md`, `spec.md`, `plan.md`, `review-primary.md`, `review-cross.md`, `acceptance.md`, `handoff.md`, `log.md`, and `evidence/`. Its `state.json` says `"skill": "ship-mini"`, which gives `check.sh ready` this skill's phases: `intake spec build review acceptance delivery`.

## 0. Preflight (`preflight`)

Preflight as `<ship>/ORCHESTRATION.md` "Preflight": `<runs>` is `.ship`, the skill name is `ship-mini`, the sibling skills are `<ship>` and `<code-review>` (no `<qa>`), and the repo commands are the verification entry point, the gate commands, and the run command. The crew is [`ROLES.md`](ROLES.md) plus the reviewers from `<code-review>/ROLES.md`. A new run is `<ship>/scripts/run-folder.sh new .ship <slug> "<request>" <skill>/templates/state.json <ship>/templates/brief.md <ship>/templates/log.md`.

## 1. Intake (`intake`, the user's first touchpoint)

As ship, with **at most two rounds** of `<ship>/references/grilling.md` — every branch without prerequisites in round 1, follow-ups only in round 2; anything still open after round 2 takes your recommended answer under **Assumed** — and the severity bar written as `none`.

## 2. Set up the crew (still `intake`)

As ship.

## 3. Spec and plan (`spec`)

Spawn **architect** with the spec prompt; it writes `spec.md`, including the **Proof** table. Then the plan prompt; it writes `plan.md` as tracer-bullet slices with blocked-by edges and exclusive files. A question the spec cannot settle on paper runs as a prototype first.

Check the Proof table yourself: each test drives the outermost layer the suite reaches. A gap goes back to the architect, named.

Gate: `check.sh ac <run> spec.md plan.md`, `check.sh clean <run> spec.md plan.md`, and `check.sh proof <run>` are green; every slice fits one worker turn with its files listed; every slice names a domain skill when one applies and a crew override when it deviates; no two slices that could run in parallel list the same file.

## 4. Build (`build`)

As ship's step 6.

## 5. Review (`review`)

As ship's step 7. With no QA, reviewer-cross also checks every Proof test: one that would pass with its AC broken is a critical issue.

## 6. Acceptance (`acceptance`)

You fill `acceptance.md` from `<skill>/templates/acceptance.md`: each AC → its Proof test → the gate log where it ran green → PASS/FAIL. Run a final gate on the integration tip into `evidence/gate-final.log`, with the test command's verbose reporter if it hides passing test names, and cite that. A Proof test whose name that log does not show passing is a FAIL. A FAIL routes back to its owner (spec gap → 3, bug → 4).

Gate: `check.sh acceptance <run>` is green.

## 7. Delivery and handoff (`delivery`, the user's second touchpoint)

Deliver as ship's step 10, then write `handoff.md` from `<skill>/templates/handoff.md`. Its **Not verified** section is not optional: name what tests and review could not see.

Gate: `<ship>/scripts/check.sh shape <run> handoff.md <skill>/templates/handoff.md` is green.

Report as ship's step 11, adding what was not verified. In the retro, a bug a reviewer caught that a test should have is first in line.

Done when: the user has the report, and `state.json` says `status: done` and `phase: done`.

## Usual blockers

Ship's, less the QA ones.
