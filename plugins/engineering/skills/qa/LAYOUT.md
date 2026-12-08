# Layout

Where a `qa` run's work happens: the checkout under test and a gate pane.

## Checkout under test

Test the current checkout in place. For another branch or a PR, create a
worktree from the **repo root** and read the JSON it returns for the workspace
id, root pane id, and path:

```bash
repo=$(git rev-parse --show-toplevel)
# a PR: fetch its head without touching the user's checkout, then use that sha
git -C "$repo" fetch origin "pull/<n>/head" && target_ref=$(git -C "$repo" rev-parse FETCH_HEAD)
herdr worktree create --cwd "$repo" --branch qa/<slug> --base <target_ref> \
  --label qa-<slug> --trust-repository --no-focus
```

`--trust-repository` is not optional: without it the first worker stops on a
repository-trust dialog. Outside Herdr, `git worktree add -b qa/<slug> <path>
<target_ref>` does the same. Record `target_ref`, `base_ref`, `worktree`, and
the branch in `state.json`, then move `.qa/<slug>/` into the checkout under
test.

## Panes

| Pane | Holds | Notes |
|------|-------|-------|
| `gates` | a plain shell, never an agent | regression gates run here and only here; `--cwd <checkout under test>` |
| `app` | the running software, when the runner asks for a long-lived server | optional; the runner can launch inside its own pane instead |
| one pane per role | that role's agent | opened when its phase starts, closed when it ends |

```bash
herdr tab create --workspace <workspace> --cwd <checkout> --label gates --no-focus
herdr pane split <pane> --direction right --cwd <checkout> --no-focus
```

Two live agents at most: the planner and the runner never overlap.
