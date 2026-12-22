# Code review

## Pin the point

Review `git diff <merge-base>...HEAD`, three-dot against the merge-base. Confirm
the diff is not empty first: an empty diff is a report about the branch, not a
clean review. Take the **focus** from `brief.md` — a hot path, personal data, a
budget — and look hardest there. Review what this branch
changed and what that breaks elsewhere, such as an unchanged caller.

## Dimensions

Cover your assigned dimensions fully. An issue outside them that meets the
critical bar still goes in your file, under its own dimension.

- **Security** — including any new dependency and its maintenance.
- **Performance** — on the paths and data sizes this code really sees.
- **Correctness** — including every acceptance criterion the run promises
  (`spec.md`, else `brief.md`), with its loading, empty, and error states.
- **Maintainability** — the repo's own rules first (`AGENTS.md` or equivalent,
  `CONTRIBUTING.md`, the code around it), and tests for the new behaviour.

## The critical bar

A finding is **critical** — merge-stopping — only with a **basis** you can write
down: a **failure scenario** (this input or state → this wrong result, crash, or
leak), a **quoted rule** from a repo file that applies to this path, or an **AC
id** with the line it misses — in `spec.md`, or in `brief.md` when the run has
no spec. No basis, no critical: it is a suggestion. Never critical: a problem
that existed before this branch; what a formatter, linter, or type checker enforces; a rule
the code explicitly silences; style without a repo rule behind it.

Severity is a column of the Critical issues table, so both levels are
merge-stopping: 🔴 Critical — wrong results, data loss, a security hole, an AC
not delivered. 🟠 High — contained breakage a user will hit. List every one,
ranked by severity.

## Reporting

Summary (what changed, overall quality) → Critical issues (file, line, issue,
severity, dimension, basis, AC or `none`) → Suggestions (file, line, change,
category) → What looks good (what the builder should keep) → Verdict: Approve
(no open critical), Request Changes, or Needs Discussion (only the brief's owner
can settle it; count it in `open-questions`).
