# TDD

Work **vertically**: one behaviour at a time, its test before its code. Cases of
one behaviour may share a table test.

- Red first, for the right reason: run the test and read the failure.
- Test at a public interface, and take the expected value from the spec or a
  known-good literal, never from the code under test.
- Where no test can go red first (config, styling, docs), the slice's done bar
  and the gates are the proof.
- Once green, refactor inside the slice's files, then commit.
