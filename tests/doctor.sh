# shellcheck shell=bash disable=SC2154 # $here, $tmp and helpers come from tests/lib.sh
# ghas doctor: setup checks in text and --json modes.
repo https://github.com/alice/thing.git

rc=0; out=$(cd "$tmp/r" && "$here/ghas" doctor) || rc=$?
check "healthy exit 0" "$rc" 0
check "healthy: six ok lines" "$(printf '%s\n' "$out" | grep -c '^ok' || true)" 6
check "healthy: no FAIL" "$(printf '%s\n' "$out" | grep -c FAIL || true)" 0
check "healthy: picked account shown" "$(printf '%s\n' "$out" | grep 'account (alice)' || true)" "ok   account (alice)"

rc=0; out=$(cd "$tmp/r" && FAKE_GH_VERSION=2.39.0 "$here/ghas" doctor) || rc=$?
check "old gh exit 1" "$rc" 1
check "old gh: version FAIL" "$(printf '%s\n' "$out" | grep -c 'FAIL gh version' || true)" 1
check "old gh: fix upgrades gh" "$(printf '%s\n' "$out" | grep 'FAIL gh version' | grep -c 'brew upgrade gh' || true)" 1

printf 'some-org bob\nbroken\n' > "$tmp/map"
rc=0; out=$(cd "$tmp/r" && "$here/ghas" doctor) || rc=$?
check "bad map exit 1" "$rc" 1
check "bad map: map FAIL" "$(printf '%s\n' "$out" | grep -c 'FAIL map file' || true)" 1
check "bad map: line 2 reported" "$(printf '%s\n' "$out" | grep 'FAIL map file' | grep -c 'line 2' || true)" 1

printf 'some-org carol\n' > "$tmp/map"
rc=0; out=$(cd "$tmp/r" && "$here/ghas" doctor) || rc=$?
check "unknown acct exit 1" "$rc" 1
check "unknown acct: token FAIL" "$(printf '%s\n' "$out" | grep 'FAIL map file' | grep -c 'carol' || true)" 1
check "unknown acct: line 1" "$(printf '%s\n' "$out" | grep 'FAIL map file' | grep -c 'line 1' || true)" 1
rm -f "$tmp/map"

rc=0; out=$(cd "$tmp/r" && FAKE_GH_STATUS=1 "$here/ghas" doctor) || rc=$?
check "auth fail exit 1" "$rc" 1
check "auth fail: gh auth FAIL" "$(printf '%s\n' "$out" | grep -c 'FAIL gh auth' || true)" 1

mkdir -p "$tmp/plain"
rc=0; out=$(cd "$tmp/plain" && "$here/ghas" doctor) || rc=$?
check "no repo exit 0" "$rc" 0
check "no repo: account ok" "$(printf '%s\n' "$out" | grep -c '^ok   account' || true)" 1

jsoncount() { printf '%s' "$1" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert all(set(c)>={"check","ok","detail","fix"} for c in d); print(sum(1 for c in d if not c["ok"]), len(d))' || true; }
rc=0; out=$(cd "$tmp/r" && "$here/ghas" doctor --json) || rc=$?
check "json exit 0" "$rc" 0
check "json healthy: 0 fails of 6" "$(jsoncount "$out")" "0 6"

rc=0; out=$(cd "$tmp/r" && FAKE_GH_VERSION=2.39.0 "$here/ghas" doctor --json) || rc=$?
check "json old gh exit 1" "$rc" 1
check "json old gh: 1 fail of 6" "$(jsoncount "$out")" "1 6"

# jesc: a map path containing a tab and a double quote must still give valid JSON
mdir=$tmp/$'we"ird\tdir'
mkdir -p "$mdir"
printf 'broken\n' > "$mdir/map"
rc=0; out=$(cd "$tmp/r" && GHAS_MAP="$mdir/map" "$here/ghas" doctor --json) || rc=$?
check "json weird path exit 1" "$rc" 1
check "json weird path: 1 fail of 6" "$(jsoncount "$out")" "1 6"

# gitlab.com: gh has no account for that host, so ghas runs commands as-is and doctor stays ok
repo https://gitlab.com/alice/thing.git
rm -f "$tmp/map"
rc=0; out=$(cd "$tmp/r" && "$here/ghas" doctor) || rc=$?
check "gitlab no-token exit 0" "$rc" 0
check "gitlab: no FAIL" "$(printf '%s\n' "$out" | grep -c FAIL || true)" 0
check "gitlab: account runs as-is" "$(printf '%s\n' "$out" | grep '^ok   account' | grep -c 'no gh account for this host; commands run as-is' || true)" 1
check "gitlab --which fails" "$(cd "$tmp/r" && "$here/ghas" --which 2>/dev/null || echo none)" none
check "gitlab cmd runs as-is" "$(cd "$tmp/r" && "$here/ghas" echo ran 2>/dev/null)" ran
rc=0; out=$(cd "$tmp/r" && "$here/ghas" doctor --json) || rc=$?
check "gitlab json exit 0" "$rc" 0
check "gitlab json: 0 fails of 6" "$(jsoncount "$out")" "0 6"
