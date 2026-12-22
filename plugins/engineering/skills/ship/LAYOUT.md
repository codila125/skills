# Layout

Where a run's work happens. `ship` and `ship-mini` build in an integration
worktree with one worktree per slice; `qa` and `code-review` work in the
checkout under test. A run that runs gates has a gate directory: the integration
worktree or the checkout under test, where gates and merges run and nowhere else.

## Integration worktree

Create the branch and the worktree from the **repo root**, wherever the session
started:

```bash
repo=$(git rev-parse --show-toplevel)
git -C "$repo" worktree add -b <type>/<slug> <path> <base_ref>
```

| Placeholder | Means |
|-------------|-------|
| `<type>` | `feat`, `fix`, or `chore`, from the request |
| `<path>` | where the new worktree goes, outside the user's checkout |
| `<base_ref>` | the default branch, unless the brief names another |
| `<slice-worktree>` | a slice's own worktree path, beside `<path>` |

Record `base_ref`, `merge_base`
(`git -C <worktree> merge-base <base_ref> HEAD`), `worktree`, and `branch` in
`state.json`, then move `.ship/<slug>/` into the worktree. The user's checkout
stays untouched.

## Checkout under test

`qa` and `code-review` work on the current checkout in place. For another branch
or a PR, create a worktree from the **repo root** on branch `<skill name>/<slug>`
(`qa/<slug>`, `code-review/<slug>`):

```bash
repo=$(git rev-parse --show-toplevel)
# a PR: fetch its head without touching the user's checkout, then use that sha
# (GitHub: pull/<n>/head; GitLab: merge-requests/<n>/head)
git -C "$repo" fetch origin "pull/<n>/head" && target_ref=$(git -C "$repo" rev-parse FETCH_HEAD)
git -C "$repo" worktree add -b <skill name>/<slug> <path> <target_ref>
```

Record `target.ref`, `target.base_ref`, `merge_base`
(`git -C <checkout> merge-base <base_ref> HEAD`, for a change), and `worktree` in
`state.json`, then move the run folder into the checkout under test. Nothing in
it is edited or committed.

## Live workers

Cap **four live workers at once**. A qa-runner that needs a long-lived server starts and
stops it itself.

## Slice worktrees

Every frontier slice builds in its own worktree off the integration branch, on
branch `<slug>/slice-<n>`, so no two builders share a git index:

```bash
git -C <worktree> worktree add -b <slug>/slice-<n> <slice-worktree> <type>/<slug>
```

Merge in the gate directory, one slice at a time, re-gating after each so the
integration branch never carries an unverified merge:

```bash
git -C <worktree> merge --no-ff <slug>/slice-<n>
```

Resolve a trivial merge conflict (adjacent imports, list entries) yourself, keeping
both sides, commit the merge, and re-gate. Any other conflict is a plan defect,
not a builder failure: run `git -C <worktree> merge --abort`, stop
the second slice, add the missing blocked-by edge to `plan.md` yourself, and
rebuild the slice against the updated frontier. Remove a slice worktree
once its branch is merged.
