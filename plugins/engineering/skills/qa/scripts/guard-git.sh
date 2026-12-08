#!/usr/bin/env bash
# Block destructive git in a worker's shell. The orchestrator is the only agent
# that pushes, merges, or rewrites anything.
#
#   guard-git.sh "<command>"                                  argv form
#   echo '{"tool_input":{"command":"…"}}' | guard-git.sh      harness hook form
#
# Exit 2 blocks, which is how hook harnesses read a refusal.
#
# A rule matches the git subcommand itself, after any global options
# (`git -C <dir>`, `git -c <key>=<value>`, `--no-pager`), anywhere in a
# compound command. `git merge-base` and a commit message that mentions "push"
# stay allowed.
set -uo pipefail

target="$*"
stdin_text=""
if [ "$#" -eq 0 ]; then stdin_text=$(cat); fi
haystack="$target $stdin_text"

git_cmd='(^|[[:space:];&|(`"'"'"'])git([[:space:]]+(-[Cc][[:space:]]+[^[:space:]]+|--[a-z-]+(=[^[:space:]]+)?))*[[:space:]]+'
args='([[:space:]]+[^;&|]*)?'   # the subcommand's other arguments, up to the next command
end='([[:space:]"'"'"';&|)]|$)'

rules=(
  "push${end}"                                             "git push"
  "rebase${end}"                                           "git rebase"
  "merge${end}"                                            "git merge"
  "commit${args}[[:space:]]--amend${end}"                  "git commit --amend"
  "reset${args}[[:space:]]--hard${end}"                    "git reset --hard"
  "clean${args}[[:space:]](-[a-zA-Z]*f[a-zA-Z]*|--force)${end}" "git clean -f"
  "branch${args}[[:space:]](-D|--delete[[:space:]]+--force)${end}" "git branch -D"
  "checkout${args}[[:space:]](-f|--force|--|\\.)${end}"    "git checkout -f / -- / ."
  "switch${args}[[:space:]](-f|--force|--discard-changes)${end}" "git switch --discard-changes"
  "restore${args}[[:space:]]\\.${end}"                     "git restore ."
  "stash[[:space:]]+(drop|clear)${end}"                    "git stash drop / clear"
  "(filter-branch|filter-repo)${end}"                      "git filter-branch"
  "update-ref[[:space:]]+-d${end}"                         "git update-ref -d"
  "reflog[[:space:]]+expire${end}"                         "git reflog expire"
)

i=0
while [ "$i" -lt "${#rules[@]}" ]; do
  if grep -qE "${git_cmd}${rules[$i]}" <<< "$haystack"; then
    printf 'BLOCKED: this command runs "%s". The orchestrator owns push, merge, and history.\n' "${rules[$((i + 1))]}" >&2
    exit 2
  fi
  i=$((i + 2))
done

exit 0
