#!/usr/bin/env bash
# Every pre-merge check, one entry point, so a green run here is a green CI.
#
#   scripts/ci.sh                 run every step below
#   scripts/ci.sh <step>...       run only those steps (CI runs one per job)
#
# Steps: validate shellcheck actionlint tests version-bump plugin-validate
#   tests           runs under $BASH_BIN when set; otherwise under `bash` and,
#                   when present, the bash 3.2 at /bin/bash
#   version-bump    compares against $BASE_REF (default main)
#   plugin-validate needs the `claude` CLI
set -uo pipefail

# The tool versions CI installs. A different local version may disagree.
SHELLCHECK_VERSION=0.12.0
ACTIONLINT_VERSION=1.7.12
CLAUDE_CODE_VERSION=2.1.337

cd "$(dirname "$0")/.." || exit 2

step_validate() { python3 scripts/validate.py; }

step_shellcheck() {
  local have
  have=$(shellcheck --version 2>/dev/null | sed -n 's/^version: //p')
  [ -n "$have" ] || { echo "shellcheck not installed (CI uses $SHELLCHECK_VERSION)"; return 1; }
  [ "$have" = "$SHELLCHECK_VERSION" ] || echo "note: shellcheck $have here, $SHELLCHECK_VERSION in CI"
  # shellcheck disable=SC2046 # one argument per script, tracked or not yet added
  shellcheck -S warning $(git ls-files -co --exclude-standard '*.sh')
}

step_actionlint() {
  local have
  have=$(actionlint --version 2>/dev/null | head -1)
  [ -n "$have" ] || { echo "actionlint not installed (CI uses $ACTIONLINT_VERSION)"; return 1; }
  [ "$have" = "$ACTIONLINT_VERSION" ] || echo "note: actionlint $have here, $ACTIONLINT_VERSION in CI"
  actionlint
}

step_tests() {
  if [ -n "${BASH_BIN:-}" ]; then
    tests/run.sh
  else
    tests/run.sh || return 1
    # shellcheck disable=SC2016 # expanded by the bash under test
    if [ -x /bin/bash ] && [ "$(/bin/bash -c 'echo $BASH_VERSION')" != "$(bash -c 'echo $BASH_VERSION')" ]; then
      BASH_BIN=/bin/bash tests/run.sh
    fi
  fi
}

step_version_bump() { python3 scripts/check-version-bump.py "${BASE_REF:-main}"; }

step_plugin_validate() {
  command -v claude >/dev/null || { echo "claude CLI not installed (CI uses $CLAUDE_CODE_VERSION)"; return 1; }
  local have
  have=$(claude --version 2>/dev/null | awk '{print $1}')
  [ "$have" = "$CLAUDE_CODE_VERSION" ] || echo "note: claude $have here, $CLAUDE_CODE_VERSION in CI"
  # --strict: a warning fails, so an unrecognized manifest field cannot slip in.
  local p
  claude plugin validate --strict . || return 1
  for p in plugins/*/; do claude plugin validate --strict "$p" || return 1; done
}

all="validate shellcheck actionlint tests version-bump plugin-validate"
[ "$#" -gt 0 ] || set -- $all
failed=""
for step in "$@"; do
  case " $all " in *" $step "*) ;; *) echo "ci.sh: no step $step (steps: $all)" >&2; exit 2 ;; esac
  printf '\n### %s\n' "$step"
  "step_$(printf '%s' "$step" | tr - _)" || failed="$failed $step"
done
if [ -n "$failed" ]; then
  printf '\nFAILED:%s\n' "$failed"
  exit 1
fi
printf '\nALL STEPS PASSED\n'
