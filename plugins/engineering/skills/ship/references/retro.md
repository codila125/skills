# Retro

Every loop-back in a run is a candidate for a fix, and the categories are ordered
by what fixes them most cheaply.

1. **An automated check** that would have caught it — the default. A gate
   command, lint rule, or pre-commit hook beats any sentence, and a repo gate
   that exists but runs nowhere is the finding. A QA run that had to improvise
   launch or drive steps is the same finding one level up: the repo needs a
   verification entry point (launch, doctor, drive, prove) that QA and builders
   load instead of rediscovering. Name it concretely.
2. **A navigation pointer** — the agent spent time finding something a one-line
   pointer would have named.
3. **A coding standard** the reviewer enforces — judgement calls only, the ones
   no check could ever catch.
4. **Tool economy and no-ops** — an expensive call that could be cheaper, an
   instruction that changes nothing.

A note earns its place only if the agent would reliably get it wrong without it,
and it is frequent or high-impact. Route each finding to the file that owns it —
the repo's agent-instructions file, its standards file, or this skill — and
apply it only with the user's ok.

Write one `retro` row in `log.md` per loop-back: the loop-back, the fix, and the
file that owns it. List each proposed fix under "Waiting on you" in
`handoff.md`.

Done when: every loop-back in `log.md` has a `retro` row.
