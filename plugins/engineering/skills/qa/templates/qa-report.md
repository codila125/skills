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

| AC    | Check | Result | Evidence | Bug |
|-------|-------|--------|----------|-----|
| <AC-id> | … | PASS | `evidence/…` | none |

Result is `PASS` or `FAIL`; a `FAIL` row names its bug's Id. Append each re-test
round at the end of the file as `## Round <n>`, keeping earlier rounds intact. A
later round's row overrides the same AC and check in an earlier round.

## Bugs

| Id  | Severity | Steps | Expected | Actual | Evidence | Status |
|-----|----------|-------|----------|--------|----------|--------|
| B-1 | …        | …     | …        | …      | `evidence/…` | BLOCKING |

Status is `BLOCKING` (at or above the brief's severity bar), `open` (below it),
or `fixed` (a re-test round passed it). Update a bug's status in place; keep its row.

## Defaults

- <default chosen> — <why>
