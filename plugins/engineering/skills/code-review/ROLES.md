# Review roles

The review crew and its role prompts. The `code-review` skill runs them on their
own, and `ship` and `ship-mini` run them for their review phase. Every prompt
opens with the worker preamble in `<ship>/ORCHESTRATION.md`; `<template>` is
`<code-review>/templates/review.md`.

## Crew

Model policy is `<ship>/CREW.md`. The two reviewers are a parallel pair.

| Role             | Family  | Tier   | Effort | Vision | Timeout (ms) |
|------------------|---------|--------|--------|--------|--------------|
| reviewer-cross   | cross   | lead   | high   | no     | 900000       |
| reviewer-primary | primary | worker | high   | no     | 900000       |
| re-review        | as its reviewer | as its reviewer | low | no | 600000 |

| Reviewer | `<dimensions>` |
|----------|----------------|
| reviewer-cross | Correctness (including what was promised) and Security |
| reviewer-primary | Performance and Maintainability (the repo's own rules first) |

Reviewers read the code and write only their review file; the source stays as
they found it.

## reviewer-primary and reviewer-cross → `review-primary.md` / `review-cross.md`

One prompt per reviewer. `<merge-base>` comes from `state.json`; `<file>` is the
reviewer's own file.

```
Review as <code-review>/references/code-review.md describes, on this branch against its merge-base
<merge-base>. Your dimensions are <dimensions>. Cover both fully; the other reviewer covers the
other two, so outside yours report only critical issues you come across.
Read brief.md for the focus and what was promised, and spec.md and plan.md when the run has them.
Write <file> with every heading of the template.
A finding is critical only if it meets the critical bar in code-review.md: write its Basis or move it
to Suggestions. Fill every column of each critical row, with Round 1 and Status open.
Set blocking to the number of open critical issues, and the Verdict to match it.
```

Re-review prompt: `Review only the fix commits <shas> against your open critical issues, on the same dimensions. Mark each one fixed or leave it open, add any new critical issue the fix introduced as Round <n+1>, and update Summary, blocking, and Verdict. The lead judged these rejected: <ids with reasons>; their Status is already rejected, so do not raise them again.`
