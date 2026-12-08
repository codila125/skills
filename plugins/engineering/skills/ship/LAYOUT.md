# Layout

Where a run's work happens. `ship` and `ship-mini` build in an integration
worktree with one worktree per slice; `qa` and `code-review` work in the
checkout under test. A run that runs gates has a gate pane. Outside Herdr, `git worktree`
does the same and the gate pane is the directory you run gates from.

## Integration worktree

Create the branch and the worktree from the **repo root**, wherever the session
started, then read the JSON it returns for the workspace id, root pane id, and
path:

```bash
repo=$(git rev-parse --show-toplevel)
herdr worktree create --cwd "$repo" --branch <type>/<slug> --base <base_ref> \
  --label <slug> --trust-repository --no-focus
```

`--trust-repository` is not optional: without it the first worker stops on a
repository-trust dialog. Record `base_ref`, `merge_base`
(`git -C <worktree> merge-base <base_ref> HEAD`), `worktree`, and `branch` in
`state.json`, then move `.ship/<slug>/` into the worktree. The user's checkout
stays untouched.

## Checkout under test

`qa` and `code-review` work on the current checkout in place. For another branch
or a PR, create a worktree from the **repo root** on branch `<runs name>/<slug>`
(`qa/<slug>`, `code-review/<slug>`):

```bash
repo=$(git rev-parse --show-toplevel)
# a PR: fetch its head without touching the user's checkout, then use that sha
git -C "$repo" fetch origin "pull/<n>/head" && target_ref=$(git -C "$repo" rev-parse FETCH_HEAD)
herdr worktree create --cwd "$repo" --branch <runs name>/<slug> --base <target_ref> \
  --label <runs name>-<slug> --trust-repository --no-focus
```

Outside Herdr, `git worktree add -b <runs name>/<slug> <path> <target_ref>` does
the same. Record `target_ref`, `base_ref`, `merge_base`
(`git -C <checkout> merge-base <base_ref> HEAD`, for a change), and `worktree` in
`state.json`, then move the run folder into the checkout under test. Nothing in
it is edited or committed.

## Panes

| Pane | Holds | Notes |
|------|-------|-------|
| `gates` | a plain shell, never an agent | gates and merges run here and only here; `--cwd` the integration worktree or the checkout under test |
| `app` | the running software, when a qa-runner asks for a long-lived server | optional; the runner can launch inside its own pane instead |
| one pane per role | that role's agent | opened when its phase starts, closed when it ends |

```bash
herdr tab create --workspace <workspace> --cwd <checkout> --label gates --no-focus
herdr pane split <pane> --direction right --cwd <checkout> --no-focus
```

A tab holds four panes; open another tab when it is full. Cap **four live
agents at once** — panes are cheap, rate limits and metered budgets are not.

## Slice worktrees

Every frontier slice builds in its own worktree off the integration branch, on
branch `<slug>/slice-<n>`, so no two builders share a git index:

```bash
herdr worktree create --workspace <workspace> --branch <slug>/slice-<n> \
  --base <type>/<slug> --label slice-<n> --trust-repository --no-focus
herdr pane split <pane> --direction down --cwd <slice-worktree> --no-focus
```

Merge in the gate pane, one slice at a time, re-gating after each so the
integration branch never carries an unverified merge:

```bash
herdr pane run <gate_pane> "git merge --no-ff <slug>/slice-<n>"
```

A merge conflict is a plan defect, not a builder failure: two slices that touch
the same file were not parallel work. Stop the second slice, add the edge to
`plan.md`, and rebuild it against the updated frontier. Remove a slice worktree
once its branch is merged.
