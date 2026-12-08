# Crew: models, effort, budget

How the orchestrator of any skill in this plugin picks an agent kind, model, and
effort for each worker. The roles themselves — family, tier, effort, vision,
timeout — are the **Crew** table at the top of that skill's `ROLES.md`.

## Policy, not inventory

Which families exist, which models fill each tier, which kinds reach them, and
which effort levels those models accept are user- and machine-specific facts.
They live outside the skills: read the **local roster** at `$SHIP_CREW` if it is
set, else `~/.agents/crew.local.md`, else `~/.config/ship/crew.local.md`. Take
the roster, the installed kinds, the vision column, and the effort table from
there. Everything below is policy — how to use whatever that file lists.

No cross family — no local roster at all, or a roster with a single family — and
the rules still run, with the primary family as the only family. A cross-family
role then keeps its independence from a fresh context and its own prompt rather
than from a different family. Spawn the run's workers on the kind's own default
model rather than inventing a tier, and record the degradation in `log.md`: a
run on one model is a weaker run than the one the policy describes.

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
`gemini`, `cursor`, `opencode`, `copilot`, …) by running that CLI, so a worker is
only as reachable as the CLI the user has installed and signed in.

For any other kind, read its `--help` for the model and effort flags before
spawning it; `herdr agent` prints the kind list the installed binary accepts, and
that list is the authority, not this table. Which families a kind reaches here,
and which levels its models accept, come from the local roster: never assume a
kind can reach a family, and never pass a level the effort table does not list
for that model.

## Orchestrator

The orchestrator is the session running the skill: its kind, model, and effort
stay exactly as the user started it. Its family is the **primary family**; the
**cross family** is the first family in the local roster that is not the primary
and has a plan.

If the orchestrator's own CLI is not in the local roster, add its row before
preflight: every role needs a model to spawn on, and the primary family is where
most of them run.

## Cross-family roles

A role whose Family is `cross` runs as the kind that reaches the cross family —
never the kind its builder or runner uses. Verify the pairing before spawning: a
kind with no key for the cross family drops the role onto the primary family,
and the run loses its independent reading without saying so. Log it when that
happens.

## Resolving the crew

At preflight, resolve every role in the skill's Crew table to a kind, model, and
effort, apply the substitutions below, and copy the resolved table into
`brief.md`. A resumed run or a re-test inherits that table instead of
re-resolving it against an edited roster.

## Effort rules

- Effort follows how unchecked the output is: gate-checked work runs at medium, judgment nothing downstream verifies runs at high.
- Every spawn sets effort explicitly, `max` never.
- When a model does not accept the level a role asks for, round **up** to the nearest level it does accept and log the substitution — a family whose `worker` model has no `medium` runs that role at `high`, which is a budget decision, not a formatting one.
- A role the Crew table marks **Vision** runs only on a model the local roster marks as vision-capable; when its tier's model lacks vision, it runs one tier up.

## Escalation and fallback

- **Lead spawns** in a family the local roster gives a fallback flag carry it.
- **Budget exhausted**: a rate-limit or out-of-credit message in a worker pane (`herdr agent read`) moves that role to the same tier in another family with a plan, or one tier down in its own family, whichever keeps every Vision role on a vision-capable model. Log the move.
- **No family has capacity** for a role: that role is a blocker.

A skill's `ROLES.md` adds its own escalations, such as a builder going red or a
runner stalling on the app.

## Deviating

The Crew tables are defaults. The orchestrator may change a role's family, tier,
or effort for a run-specific reason (work where a mistake is expensive to find,
such as payments or native platform code, gets a lead-tier worker), staying
inside the roster and the effort rules, with one line of why in `log.md` — and
on the slice in `plan.md` when the run has one, so the override survives a
context loss.
