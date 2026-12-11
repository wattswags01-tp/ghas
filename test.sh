#!/usr/bin/env bash
# Runs every tests/*.sh file in its own shell with tests/lib.sh loaded. Run: ./test.sh
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
export here
total_fail=0
for f in "$here"/tests/*.sh; do
  [[ "$(basename "$f")" == lib.sh ]] && continue
  out=$(bash -c 'set -euo pipefail; source "$here/tests/lib.sh"; source "$1"; echo "$pass passed, $fail failed"; [[ $fail -eq 0 ]]' _ "$f") || total_fail=1
  printf '%s: %s\n' "$(basename "$f" .sh)" "$out"
done
exit $total_fail
