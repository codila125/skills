---
status: draft
blocking: 0
open-questions: 0
---

# Code review: <dimensions>

Diff: `<merge-base>...<tip>` · Focus from the brief: <hot path, personal data, … or none>

## Summary

<one or two sentences: what the change does, and its overall quality>

## Critical issues

Merge-stopping. `blocking` in the frontmatter is the number of rows whose Status
is `open`. Status is `open`, `fixed` (a later round saw the fix), or `rejected`
(the lead judge ruled it out; the reason is in `log.md`). Update a row's Status
in place; a later round adds rows with its own Round number.

Every row needs a Basis: a failure scenario (input or state → wrong result), a
quoted repo rule with its file, or the line an AC misses (`spec.md`, else
`brief.md`). A finding without one belongs under Suggestions.

| # | File | Line | Issue and fix expected | Severity | Dimension | Basis | AC | Round | Status |
|---|------|------|------------------------|----------|-----------|-------|----|-------|--------|
| C1 | `path` | 42 | <what breaks; the fix expected> | 🔴 Critical | Security | <`?q=' OR 1=1` returns every row> | AC-1 | 1 | open |

## Suggestions

Non-blocking.

| # | File | Line | Suggestion | Category |
|---|------|------|------------|----------|
| S1 | `path` | 10 | <the change, and why> | Performance |

## What looks good

- <what the change does well>

## Verdict

<Approve | Request Changes | Needs Discussion> — <one line why>

## Defaults

- <default chosen> — <why>
