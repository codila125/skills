## Summary

<!-- The smallest view that makes the change obvious: a tree, a call flow, a
before/after diff, or a few lines of pseudocode. -->

## Evidence

- **Before:** <!-- failing test, output, or screenshot -->
  **After:** <!-- passing test, output, or screenshot -->

## Merge Danger

**Door:** <!-- one-way (hard to revert) | two-way -->

**Blast Radius:** <!-- one word: which skills or users this can affect -->

## Checklist

- [ ] `python3 scripts/validate.py` and `tests/run.sh` pass locally
- [ ] A bug fix comes with the test that failed before it
- [ ] A change under `plugins/<plugin>/` raises its version in both manifests
- [ ] Shared behaviour is changed in its owner skill, not copied (see CONTRIBUTING)
