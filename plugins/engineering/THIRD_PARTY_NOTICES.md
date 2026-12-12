# Third-party notices

Parts of the skills in this plugin adapt work by others. The skill files hold
instructions only; their sources, licenses, and changes are recorded here. The
full license texts are in [`licenses/`](licenses/).

All adapted files are rewritten for a hands-off, multi-agent run, not kept as
mirrors: when a source changes upstream, its idea is taken, not its diff.

## mattpocock/skills

[github.com/mattpocock/skills](https://github.com/mattpocock/skills) ·
MIT License · Copyright (c) 2026 Matt Pocock ·
[`licenses/MIT-mattpocock-skills.txt`](licenses/MIT-mattpocock-skills.txt)

| File in this plugin | Adapts |
|---------------------|--------|
| `skills/ship/references/grilling.md` | `grilling` |
| `skills/ship/references/domain-modeling.md` | `domain-modeling` |
| `skills/ship/references/prototype.md` | `prototype` |
| `skills/ship/references/tdd.md` | `tdd` |
| `skills/ship/references/diagnosing-bugs.md` | `diagnosing-bugs` |
| `skills/ship/references/wizard.md` | `wizard` |

## poteto/noodle

[github.com/poteto/noodle](https://github.com/poteto/noodle) ·
MIT License · Copyright (c) 2026 Lauren Tan ·
[`licenses/MIT-poteto-noodle.txt`](licenses/MIT-poteto-noodle.txt)

Ideas, not text: the plan's **frontier** (slices whose blockers are done build
in parallel) and the per-slice **scope check** in `skills/ship/SKILL.md`, which
`ship-mini` inherits; and the orchestrator as **lead judge** of review findings
in `skills/code-review/SKILL.md` step 3, which `ship` and `ship-mini` point to.

## Anthropic

Apache License 2.0 · [`licenses/Apache-2.0.txt`](licenses/Apache-2.0.txt)

`skills/code-review/references/code-review.md` combines two Anthropic skills:

| Source | Taken |
|--------|-------|
| [`engineering/skills/code-review`](https://github.com/anthropics/knowledge-work-plugins/tree/main/engineering/skills/code-review) in `anthropics/knowledge-work-plugins` | the four review dimensions (security, performance, correctness, maintainability) and their checklists; the Summary → Critical issues → Suggestions → What looks good → Verdict report |
| [`plugins/code-review`](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/code-review) in `anthropics/claude-plugins-official` | the high-signal bar for a blocking finding, the list of what is never blocking, and checking each finding before it counts |

Changes made: the dimensions are split across two reviewers on different model
families; requirements are checked against the run's `spec.md`, else its
`brief.md`; the review focus
comes from the run's `brief.md`; a blocking finding needs a written basis (a
failure scenario, a quoted repo rule, or a missed acceptance criterion); the
orchestrator, as lead judge, does the per-finding check instead of separate
verifier agents; and each critical row's Status, with the `blocking` count,
drives `check.sh review`, the merge gate. The
template `skills/code-review/templates/review.md` and the reviewer prompts in
`skills/code-review/ROLES.md` follow from these changes.
