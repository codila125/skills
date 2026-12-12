#!/usr/bin/env bash
# Block destructive git in a worker's shell. The orchestrator is the only agent
# that pushes, merges, or rewrites anything.
#
#   guard-git.sh "<command>"                                  argv form
#   echo '{"tool_input":{"command":"…"}}' | guard-git.sh      harness hook form
#
# Exit 2 blocks, which is how hook harnesses read a refusal.
#
# A rule matches the git subcommand itself, called as `git` or by path
# (`/usr/bin/git`), after any global options (`-C <dir>`, `-c <key>=<value>`,
# `--git-dir <dir>`, `--work-tree <dir>`, `--opt=value`, `--no-pager`),
# anywhere in a compound command, a multi-line one included. `git merge-base`
# and a commit message that mentions "push" stay allowed.
set -uo pipefail

target="$*"
stdin_text=""
if [ "$#" -eq 0 ]; then stdin_text=$(cat); fi
# A hook's JSON keeps newlines and tabs escaped: a newline ends a command like
# ";", and a tab is a space.
haystack=$(printf '%s %s\n' "$target" "$stdin_text" | sed -e 's/\\[nr]/; /g' -e 's/\\t/ /g')

valued='-[Cc]|--git-dir|--work-tree|--namespace|--super-prefix|--config-env|--exec-path'
git_cmd='(^|[[:space:];&|(`"'"'"'])([^[:space:];&|(`"'"'"']*/)?git([[:space:]]+(('"$valued"')[[:space:]]+[^[:space:]]+|-[a-zA-Z]|--[a-z-]+(=[^[:space:]]+)?))*[[:space:]]+'
args='([[:space:]]+[^;&|]*)?'   # the subcommand's other arguments, up to the next command
end='([[:space:]"'"'"';&|)]|$)'

block() {
  printf 'BLOCKED: this command runs "%s". The orchestrator owns push, merge, and history.\n' "$1" >&2
  exit 2
}

rules=(
  "push${end}"                                             "git push"
  "rebase${end}"                                           "git rebase"
  "merge${end}"                                            "git merge"
  "commit${args}[[:space:]]--amend${end}"                  "git commit --amend"
  "reset${args}[[:space:]]--hard${end}"                    "git reset --hard"
  "clean${args}[[:space:]](-[a-zA-Z]*f[a-zA-Z]*|--force)${end}" "git clean -f"
  "checkout${args}[[:space:]](-f|--force|--|\\.)${end}"    "git checkout -f / -- / ."
  "switch${args}[[:space:]](-f|--force|--discard-changes)${end}" "git switch --discard-changes"
  "stash[[:space:]]+(drop|clear)${end}"                    "git stash drop / clear"
  "(filter-branch|filter-repo)${end}"                      "git filter-branch"
  "update-ref[[:space:]]+-d${end}"                         "git update-ref -d"
  "reflog[[:space:]]+expire${end}"                         "git reflog expire"
)

i=0
while [ "$i" -lt "${#rules[@]}" ]; do
  grep -qE "${git_cmd}${rules[$i]}" <<< "$haystack" && block "${rules[$((i + 1))]}"
  i=$((i + 2))
done

# calls <subcommand>: each call of it, from the subcommand to the next command.
calls() { grep -oE "${git_cmd}$1([[:space:]\"';&|)][^;&|]*|\$)" <<< "$haystack"; }
# has <call> <short letter> <long option>: the call passes that option.
has() { grep -qE "[[:space:]](-[a-zA-Z]*$2[a-zA-Z]*|$3)([[:space:]=\"']|\$)" <<< "$1"; }

# restore touches the work tree unless it only unstages: --staged without
# --worktree.
while read -r call; do
  [ -n "$call" ] || continue
  if has "$call" W --worktree || ! has "$call" S --staged; then block "git restore (work tree)"; fi
done < <(calls restore)

# branch -D, or a delete forced any other way (-df, -d -f, --delete --force).
while read -r call; do
  [ -n "$call" ] || continue
  if has "$call" D '--delete[[:space:]]+--force' || { has "$call" d --delete && has "$call" f --force; }; then
    block "git branch -D"
  fi
done < <(calls branch)

exit 0
