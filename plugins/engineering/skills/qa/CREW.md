# Crew: models, effort, budget

How the orchestrator picks an agent kind, model, and effort for each QA worker.

## Policy, not inventory

Which families exist, which models fill each tier, which kinds reach them, and
which effort levels those models accept are user- and machine-specific facts.
They live outside this skill, in the same **local roster** ship reads:
`$SHIP_CREW` if it is set, else `~/.agents/crew.local.md`, else
`~/.config/ship/crew.local.md`. Take the roster, the installed kinds, the vision
column, and the effort table from there. Everything below is policy — how to use
whatever that file lists.

No cross family — no local roster at all, or a roster with a single family — and
the rules below still run, with the primary family as the only family. The
qa-planner then keeps its independence from a fresh context and from planning
blind to the diff, rather than from a different family. Spawn workers on the
kind's own default model rather than inventing a tier, and record the degradation
in `log.md`: a plan and a run on one model is a weaker QA than the one the policy
describes.

## Tiers

Each **family** is one billing budget. Within a family, models are ranked into
three tiers — `lead`, `worker`, `bulk` — and one model may fill more than one
tier. Roles name a tier, never a model id, so swapping a family or re-tiering a
model is a roster edit and not a prompt rewrite. Models outside the roster are
never used.

## Kinds

A **kind** is the CLI a worker agent runs on. Model and effort args go after `--`
in `herdr agent start`:

| Kind     | Model flag              | Effort flag                  |
|----------|-------------------------|------------------------------|
| `claude` | `--model <id>`          | `--effort <level>`           |
| `pi`     | `--model <provider/id>` | `--thinking <level>`         |

Those two are examples, not the set: Herdr launches any of its kinds (`codex`,
`gemini`, `cursor`, `opencode`, `copilot`, …) by running that CLI. For any other
kind, read its `--help` for the model and effort flags before spawning it;
`herdr agent` prints the kind list the installed binary accepts, and that list is
the authority. Which families a kind reaches, and which levels its models accept,
come from the local roster: never assume a kind can reach a family, and never
pass a level the effort table does not list for that model.

## Orchestrator

The orchestrator is the session running this skill: its kind, model, and effort
stay exactly as the user started it. Its family is the **primary family**; the
**cross family** is the first family in the local roster that is not the primary
and has a plan.

If the orchestrator's own CLI is not in the local roster, add its row before
preflight: the runner needs a model to spawn on, and the primary family is where
it runs.

## Role defaults

| Role       | Family  | Tier   | Effort | Why |
|------------|---------|--------|--------|-----|
| qa-planner | cross   | lead   | high   | an independent reading of the brief by a different family, and nothing downstream checks the plan's judgment but you |
| qa-runner  | primary | worker | medium | drives the running app and reads its screens; its output is gate-checked and evidence-backed |
| re-test    | primary | worker | medium | same runner, scoped to the affected checks |

The qa-planner runs as the kind that reaches the cross family. Verify the pairing
before spawning: a kind with no key for its cross family drops the planner onto
the primary family, and the run loses its independent reading without saying so —
log it when that happens.

Preflight copies every resolved kind, model, and effort into `brief.md`, so a
resumed run or a re-test inherits its crew instead of re-resolving it against an
edited roster.

## Effort rules

- Effort follows how unchecked the output is: gate-checked work runs at medium, judgment nothing downstream verifies runs at high.
- Every spawn sets effort explicitly, `max` never.
- When a model does not accept the level a role asks for, round **up** to the nearest level it does accept and log the substitution.
- The qa-runner reads screenshots, so it runs only on a model the local roster marks as vision-capable. A family whose worker-tier model lacks vision runs the runner one tier up.

## Escalation and fallback

- **Runner stalls on the app** (cannot launch, cannot reach a screen) twice: retry once at the lead tier, high effort; a third stall is a blocker.
- **Lead spawns** in a family the local roster gives a fallback flag carry it.
- **Budget exhausted**: a rate-limit or out-of-credit message in a worker pane (`herdr agent read`) moves that role to the same tier in another family with a plan, or one tier down in its own family, whichever keeps the runner on a vision-capable model. Log the move.
- **No family has capacity** for a role: that role is a blocker.

## Deviating

The tables are defaults. The orchestrator may change a role's family, tier, or
effort for a run-specific reason (a target where a missed bug is expensive, such
as payments or native platform code, gets a lead-tier runner), staying inside the
roster and the effort rules, with one line of why in `log.md`.
