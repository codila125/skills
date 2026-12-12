---
status: draft
blocking: 0
open-questions: 0
---

# Spec

## Codebase

| Where | What it is | Reuse or replace |
|-------|------------|------------------|
| `src/…:12` | … | … |

Prior art: <how this repo already solves a similar problem: `path:line`>

## External facts

| API / library | Version pinned | Fact relied on | Doc URL |
|---------------|----------------|----------------|---------|
| …             | …              | …              | …       |

## Behaviour per acceptance criterion

### <AC-id> — <short name>

States: <the states this behaviour can be in, e.g. loading / empty / error / success for a UI>
Edge cases: <…>
Failure states: <…>

## Proof

One test per AC, at the outermost layer the suite reaches.

| AC    | Test (file › name) | Layer it drives |
|-------|--------------------|-----------------|
| <AC-id> | `src/….test.ts` › "…" | … |

## Interfaces

<types, signatures, public surface — whatever this repo exposes: functions, CLI flags, routes, props, storage shapes>

## Data

<shapes persisted or sent, with migration notes if a shape changes>

## Non-functionals

- Performance: <budget from the brief>
- Accessibility: <level from the brief>
- Security: <…>
- Offline: <when it applies>

## Risks

| Risk | Why it bites | Spike or mitigation |
|------|--------------|---------------------|
| …    | …            | …                   |

## Decisions (ADRs)

<each decision that passes the ADR test in the ship skill's
`references/domain-modeling.md`: the path of its ADR file, or, when the repo has
no ADR folder, the ADR itself in that file's format>

## Defaults

- <default chosen> — <why>
