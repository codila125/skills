# Crew: models, effort, budget

How the orchestrator of any skill in this plugin picks an agent kind, model, and
effort for each worker. The roles themselves — family, tier, effort, vision,
timeout — are the **Crew** table at the top of that skill's `ROLES.md`.

## Policy, not inventory

Which families exist, which models fill each tier, which kinds reach them, and
which effort levels those models accept are user- and machine-specific facts.
They live outside the skills: read the **local roster** at `$SHIP_CREW` if it is
set, else `~/.agents/crew.local.md`, else `~/.config/ship/crew.local.md`, in
the format under "Roster format". Everything below is policy — how to use
whatever that file lists.

With no roster, every role runs on the orchestrator kind's default model at the
role's own effort. With a single-family roster, roles take their tiers from it
as usual; only the cross family is missing. Either way a `cross` role runs in
the primary family and keeps its independence from a fresh context and its own
prompt. Record the degradation in `log.md`: a run on one family is a weaker run
than the one the policy describes.

## Roster format

A Markdown file with these sections; free prose around them is for the human.

- **Crew mode**: the crew modes (`ORCHESTRATION.md` "Crew modes") in the order
  preflight tries them.
- **Families**: one row per billing family, in tiebreak order. `Family`;
  `Billing`, the plan it spends; `Detect`, a command whose output shows the
  plan is active — a family that fails it sits out the run; `lead`, `worker`,
  `bulk`, the model filling each tier; `Vision`, which of those models are
  vision-capable; `Never use`, that family's models never spawned.
- **Kinds installed**: `Kind`, the CLI; `Reaches`, the families it can spawn;
  `Notes`.
- **Effort levels**: `Model`, and `Accepts`, the effort levels it obeys.
- **Fallbacks** (optional): per kind, its fallback-model flag and the value to
  pass on lead-tier spawns.

## Tiers

Each **family** is one billing budget. Within a family, models are ranked into
three tiers — `lead`, `worker`, `bulk` — and one model may fill more than one
tier. Roles name a tier, never a model id, so swapping a family or re-tiering a
model is a roster edit and not a prompt rewrite. With a roster, models outside
it are never used.

## Kinds

A **kind** is the CLI a worker agent runs on. A worker is only as reachable as
the CLI the user has installed and signed in. Read its `--help` for the model
and effort flags before spawning it. Which families a kind reaches here, and
which levels its models accept, come from the local roster: never assume a kind
can reach a family, and never pass a level its Effort levels row does not list for
that model.

## Orchestrator

The orchestrator is the session running the skill: its kind, model, and effort
stay exactly as the user started it. Its family is the **primary family**; the
**cross family** is the first family in the local roster that is not the primary
and passes its Detect command.

If the orchestrator's own kind is missing from the roster, treat its family as
the primary family for this run, spawn that family's roles on the kind's default
model, record this under Worker settings in `brief.md`, and at intake tell the
user to add the row to the roster.

## Cross-family roles

A role whose Family is `cross` runs as the kind that reaches the cross family —
never the kind its builder or runner uses — dispatched as a cli worker
(`ORCHESTRATION.md` "Dispatch") when that kind is not the orchestrator's. Verify the pairing before spawning: a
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
- A role the Crew table marks **Vision** runs only on a model the roster's Vision column marks as vision-capable; when its tier's model lacks vision, it runs one tier up.

## Escalation and fallback

- **Lead spawns** pass the kind's fallback-model flag and value when the roster's Fallbacks section lists one.
- **Budget exhausted**: a rate-limit or out-of-credit message in a worker's reply moves that role to the same tier in another family that passed Detect — never the primary family for a `cross` role — else one tier down in its own family, keeping every Vision role on a vision-capable model. Log the move.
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
