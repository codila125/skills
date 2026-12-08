---
status: draft
blocking: 0
open-questions: 0
---

# QA report

Executed against the running software, not the source. Evidence paths are
relative to this run folder. `blocking` in the frontmatter is the number of bugs
whose status is `BLOCKING`.

## Round 1

| AC    | Check | Result | Evidence |
|-------|-------|--------|----------|
| <AC-id> | … | PASS | `evidence/…` |

Result is `PASS` or `FAIL`.

## Bugs

| Id  | Severity | Steps | Expected | Actual | Evidence | Status |
|-----|----------|-------|----------|--------|----------|--------|
| B-1 | …        | …     | …        | …      | `evidence/…` | BLOCKING |


Status is `BLOCKING` (at or above the brief's severity bar), `open` (below it),
or `fixed` (a re-test round passed it). Update a bug's status in place; keep its row.

## Rounds

Append re-test rounds as `## Round 2`, keeping earlier rounds intact. A later
round's row overrides the same AC and check in an earlier round.

## Defaults

- <default chosen> — <why>
