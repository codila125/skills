# Ship-mini roles

The `ship-mini` crew. Its prompts are ship's, from `<ship>/ROLES.md`, and the
reviewers', from `<code-review>/ROLES.md`, with the additions below. Every
prompt opens with the worker preamble in `<ship>/ORCHESTRATION.md`.
`<template>` is the file's skeleton in `<skill>/templates/` when this skill has
one (`spec.md`), else where its owner keeps it.

## Crew

Model policy is `<ship>/CREW.md`; the builder-red rule is ship's.

| Role             | Family  | Tier   | Effort | Vision | Timeout (ms) | Why |
|------------------|---------|--------|--------|--------|--------------|-----|
| architect        | primary | lead   | high   | no     | 900000       | carries the research too, and nothing re-checks the Proof table but review — so it stays at lead on a small run |
| builder          | primary | worker | medium | no     | 1800000      | gate-checked |
| reviewer-primary | primary | worker | high   | no     | 900000       | performance and maintainability, against the repo's own rules |
| reviewer-cross   | cross   | lead   | high   | no     | 900000       | correctness, security, and the Proof tests: a different family has different blind spots than the builder |
| re-review        | as its reviewer | as its reviewer | low | no | 600000 | only the fix diff |

## architect → `spec.md`, then `plan.md`

Spec prompt: ship's, with its first line replaced (there is no researcher) and
two rules added:

```
Map the codebase this request touches, then fill spec.md. These rules carry it:
- Codebase and External facts: cite code as path:line, and check every external API against the docs
  for the exact version the repo pins, citing URL plus version. Never state an API fact from memory.
- Proof: name one test per AC id that proves it, driving the outermost layer the repo's test suite
  reaches (route, CLI, rendered component). There is no QA phase; this test is the only proof.
```

Plan prompt: ship's, plus:

```
Every Proof test in spec.md appears under "Tests to write first" in exactly one slice.
```

## builder → commits

Ship's slice, fix, and second-red prompts, with this line added to the slice
prompt:

```
The Proof tests spec.md assigns to this slice must exercise their AC as written, at the layer named.
```

## reviewer-primary and reviewer-cross → `review-primary.md` / `review-cross.md`

The reviewer and re-review prompts from `<code-review>/ROLES.md`, with this line
added to reviewer-cross's:

```
There is no QA phase. For each Proof test in spec.md, check that it actually exercises its AC at the
layer named. A test that would pass with the feature broken is a critical issue: its Basis is the change
that breaks the AC while the test stays green.
```
