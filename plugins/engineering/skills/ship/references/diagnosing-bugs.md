# Diagnosing bugs

Reaching this file means a gate is red twice. Change no code until you have a
**tight loop**: one fast, deterministic command that goes red on *this* failure.

Then:

- Fix the root cause, not the symptom.
- Write the regression test where the loop reaches the bug, and confirm it fails
  without the fix and passes with it.
- Grep for the same pattern elsewhere.
- Redact secrets in anything you show or quote.
