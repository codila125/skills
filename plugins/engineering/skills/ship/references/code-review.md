# Code review

## Pin the point

Review `git diff <merge-base>...HEAD`, three-dot against the merge-base. Confirm
the diff is not empty first: an empty diff is a report about the branch, not a
clean review. Take the **focus** from `brief.md` — a hot path, personal data, a
budget — and look hardest there. Review only the lines this branch changed.

## Dimensions

Cover your assigned dimensions fully, and only those.

- **Security** — injection (SQL, command, template), XSS, CSRF; authn/authz
  flaws; secrets in code or logs; insecure deserialization; path traversal;
  SSRF; a new dependency and its maintenance.
- **Performance** — N+1 queries; unbounded queries, loops, or payloads; O(n²)
  or worse on a hot path; missing indexes; needless allocation; leaked handles,
  listeners, or timers.
- **Correctness** — empty, null, zero, overflow, unicode; error handling and
  propagation; races and ordering; off-by-one; type safety; and every
  acceptance criterion `spec.md` promises, with its loading, empty, and error states.
- **Maintainability** — the repo's own rules first (`AGENTS.md` or equivalent,
  `CONTRIBUTING.md`, the code around it), then naming, single responsibility,
  duplication, tests for the new behaviour, and comments on non-obvious logic.

## The critical bar

A finding is **critical** — merge-stopping — only with a **basis** you can write
down: a **failure scenario** (this input or state → this wrong result, crash, or
leak), a **quoted rule** from a repo file that applies to this path, or an **AC
id** with the `spec.md` line it misses. No basis, no critical: it is a suggestion.
Never critical: what existed before this branch; what a formatter, linter, or
type checker enforces; a rule the code explicitly silences; style without a
repo rule behind it. If you are not certain it is real, it is not critical.

Severity: 🔴 Critical — wrong results, data loss, a security hole, an AC not
delivered. 🟠 High — contained breakage a user will hit. Cap at ten, ranked.

## Reporting

Summary (what changed, overall quality) → Critical issues (file, line, issue,
severity, dimension, basis, AC or `none`) → Suggestions (file, line, change,
category) → What looks good (what the builder should keep) → Verdict: Approve
(no open critical), Request Changes, or Needs Discussion (only the brief's owner
can settle it; count it in `open-questions`).

Adapted from two Apache-2.0 Anthropic skills. From `engineering/code-review`
(`anthropics/knowledge-work-plugins`): the four dimensions, their checklists,
and the Summary → Verdict report. From `code-review`
(`anthropics/claude-plugins-official`): the high-signal bar, the never-critical
list, and checking each finding before it counts — which ship's lead judge does.
Changed for ship: dimensions split across two reviewers, requirements checked
against `spec.md`, focus from `brief.md`, severity tied to the merge gate.
