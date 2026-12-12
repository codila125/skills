---
status: running
blocking: 0
open-questions: 0
---

# Log

Append-only, newest last. `state.json` is the resume point; this file is the
story a human reads at handoff.

Kind is `phase`, `default`, `blocker`, `loop-back`, or `retro`.

| Time | Phase | Kind | Event |
|------|-------|------|-------|
| …    | <phase> | default | <what was assumed> — <why> |
| …    | <phase> | blocker | <what> → user chose <answer> (recorded in brief.md) |
