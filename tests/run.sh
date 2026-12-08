#!/usr/bin/env bash
# Run every tests/*/test-*.sh under one bash, so CI can prove the scripts on
# the bash 3.2 that macOS ships as well as on a modern bash.
#
#   tests/run.sh                    uses `bash` from PATH
#   BASH_BIN=/bin/bash tests/run.sh uses that bash
set -u
here=$(cd "$(dirname "$0")" && pwd)
bin="${BASH_BIN:-bash}"
"$bin" -c 'echo "bash under test: $BASH_VERSION"'
status=0
for t in "$here"/*/test-*.sh; do
  [ -f "$t" ] || continue
  printf '\n== %s\n' "${t#"$here"/}"
  "$bin" "$t" || status=1
done
[ "$status" -eq 0 ] && printf '\nALL TESTS PASSED\n' || printf '\nSOME TESTS FAILED\n'
exit "$status"
