---
status: draft
blocking: 0
open-questions: 0
---

# QA brief: `<slug>`

## Request

<the user's request, verbatim>

## Target

- Under test: <current checkout | branch `<ref>` | PR <url> | feature with no diff>
- Target ref: <sha or ref under test>
- Base ref: <ref the change is measured against, or none>
- Sources read for the criteria: <PR body, issue, commits, docs>

## Acceptance criteria

| ID   | Criterion (observable) |
|------|------------------------|
| AC-1 | Given … When … Then … |

## Out of scope

- <not checked in this run>

## Environment

- Run: <verification entry point, or the run command>
- Tests (regression gate): <the repo's own names and commands — `<name>` `<command>`, repeated; `none` where absent>
- Where it runs: <local | staging URL the user named>
- Data and accounts: <seed or fixture files to use>

## Severity bar

`BLOCKING` (verdict NO-SHIP): <default: any failed AC check, data loss, a crash, a security hole>.
Everything else is `open`.

## Report grants

- [ ] run folder only
- [ ] comment the report on the PR

## Worker settings

| Role       | Kind | Model | Effort | Why |
|------------|------|-------|--------|-----|
| qa-planner | …    | …     | …      | …   |
| qa-runner  | …    | …     | …      | …   |
| re-test    | …    | …     | …      | …   |

Resolved at preflight from the local crew roster. A resumed run or a re-test
inherits this table, not the roster it came from.

Worker permission mode: `<mode>`

## Assumed

- <question the user left open> → <the answer assumed> — <why>
