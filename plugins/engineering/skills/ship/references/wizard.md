# Wizard

For the steps only a human can take: credentials, a third-party dashboard, a
release submission, a one-off cutover. The deliverable is a bash script that walks
them through it. Never for anything the agent can do itself.

**Scope it from the repo first**, not by asking: `.env*`, the README, and its CI
config — `.github/workflows/*`, `.gitlab-ci.yml`, or whatever the repo uses (every
`secrets.*` / `vars.*` in it is a value the wizard must produce). Then list the
stages in order, and for each: where the human gets the value, where it is
written, and whether it is secret. Confirm the list with the user before writing
code.

The script:

- takes one step per stage, in dependency order, showing its n/N position;
- opens or prints the URL before asking for the value found there;
- reads secrets with input hidden, and never echoes them to the screen;
- writes each value where it was scoped: the repo's `.env`, replacing any old
  value, or a CI secret through the CI's CLI, only when CI needs it;
- asks for an explicit yes before every irreversible action.

Never invent a UI path you have not verified — say the step is unverified instead.

**Verify statically**: `bash -n`, `shellcheck` when available, `chmod +x`; then
trace it — every value is captured and lands where scoped, and every
CI secret it sets matches a `secrets.*` in CI. Never run it end to end; it waits
on a human. Ephemeral by default: keep it in `scripts/` and delete it once the
job is done.
