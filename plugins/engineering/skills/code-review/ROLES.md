# Review roles

The review crew and its role prompts. The `code-review` skill runs them on their
own, and `ship` and `ship-mini` run them for their review phase. Every prompt
opens with the worker preamble in `<ship>/ORCHESTRATION.md`; `<template>` is
`<code-review>/templates/review.md`.

## Crew

Model policy is `<ship>/CREW.md`. The two reviewers are a parallel pair.

| Role             | Family  | Tier   | Effort | Vision | Timeout (ms) | Why |
|------------------|---------|--------|--------|--------|--------------|-----|
| reviewer-cross   | cross   | lead   | high   | no     | 900000       | correctness and security: a different family has different blind spots than the author |
| reviewer-primary | primary | worker | high   | no     | 900000       | performance and maintainability, against the repo's own rules |
| re-review        | as its reviewer | as its reviewer | low | no | 600000 | only the fix diff |

| Reviewer | `<dimensions>` | Why this split |
|----------|----------------|----------------|
| reviewer-cross | Correctness (including what was promised) and Security | where a missed issue costs most; a different family from the author reads it |
| reviewer-primary | Performance and Maintainability (the repo's own rules first) | needs the repo's conventions and hot paths, which the primary family's context already holds |

Reviewers read the code and write only their review file; the source stays as
they found it.

## reviewer-primary and reviewer-cross → `review-primary.md` / `review-cross.md`

One prompt per reviewer. `<merge-base>` comes from `state.json`; `<file>` is the
reviewer's own file.

```
Review as <code-review>/references/code-review.md describes, on this branch against its merge-base
<merge-base>. Your dimensions are <dimensions>. Cover both fully and leave the other two to the other
reviewer.
Read brief.md for the focus and what was promised, and spec.md and plan.md when the run has them.
Write <file> in the template's shape: Summary, Critical issues, Suggestions, What looks good, Verdict.
A finding is critical only if it meets the critical bar in code-review.md: write its Basis (a failure
scenario, a quoted repo rule, or the line an AC misses) or move it to Suggestions. Every critical
issue carries file, line, the fix you expect, severity, dimension, Basis, and the AC id it breaks or
"none", with Round 1 and Status open. Cap at ten, ranked by severity.
Set blocking to the number of open critical issues, and the Verdict to match it.
```

Re-review prompt: `Review only the fix commits <shas> against your open critical issues, on the same dimensions. Mark each one fixed or leave it open, add any new critical issue the fix introduced as Round <n+1>, and update Summary, blocking, and Verdict. The lead judged these rejected: <ids with reasons>; their Status is already rejected, so do not raise them again.`
