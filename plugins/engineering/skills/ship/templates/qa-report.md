---
status: draft
blocking: 0
open-questions: 0
---

# QA report

Executed against the running software, not the source. Evidence paths are
relative to this run folder.

## Round 1

| AC    | Check | Result | Evidence |
|-------|-------|--------|----------|
| <AC-id> | … | PASS | `evidence/…` |

Result is `PASS` or `FAIL`.

## Bugs

| Id  | Severity | Steps | Expected | Actual | Evidence | Status |
|-----|----------|-------|----------|--------|----------|--------|
| B-1 | …        | …     | …        | …      | `evidence/…` | `BLOCKING` or `fixed` |


## Rounds

Append later rounds as `## Round 2`, keeping earlier rounds intact. A later
round's row overrides the same AC and check in an earlier round, and a fixed
bug's status changes from `BLOCKING` to `fixed` in place.

## Defaults

- <default chosen> — <why>
