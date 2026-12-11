#!/usr/bin/env bash
# Tests for ghas, with a fake gh on PATH. Run: ./test.sh
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin"
cat > "$tmp/bin/gh" <<'EOF'
#!/usr/bin/env bash
# fake gh: accounts alice and bob are logged in
if [[ "$1 $2" == "auth token" ]]; then
  for a in "$@"; do last=$a; done
  case "$last" in alice) echo tok-alice;; bob) echo tok-bob;; *) exit 1;; esac
  exit 0
fi
exit 1
EOF
chmod +x "$tmp/bin/gh"
export PATH="$tmp/bin:$PATH" GHAS_MAP="$tmp/map"
pass=0 fail=0
check() { if [[ "$2" == "$3" ]]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $1: got '$2' want '$3'"; fi; }

repo() { rm -rf "$tmp/r"; git init -q "$tmp/r"; git -C "$tmp/r" remote add origin "$1"; }

repo https://github.com/alice/thing.git
check "https owner match" "$(cd "$tmp/r" && "$here/ghas" --which)" alice
check "token exported" "$(cd "$tmp/r" && "$here/ghas" sh -c 'echo $GH_TOKEN')" tok-alice

repo git@github.com:bob/thing
check "ssh owner match" "$(cd "$tmp/r" && "$here/ghas" --which)" bob

repo https://github.com/some-org/thing
check "unknown owner fails" "$(cd "$tmp/r" && "$here/ghas" --which 2>/dev/null || echo none)" none
check "unknown owner still runs cmd" "$(cd "$tmp/r" && "$here/ghas" echo ran 2>/dev/null)" ran
printf '# orgs\nsome-org bob\n' > "$tmp/map"
check "map file" "$(cd "$tmp/r" && "$here/ghas" --which)" bob
check "map token" "$(cd "$tmp/r" && "$here/ghas" sh -c 'echo $GH_TOKEN')" tok-bob
rm -f "$tmp/map"

mkdir -p "$tmp/plain"
check "no git repo runs cmd" "$(cd "$tmp/plain" && "$here/ghas" echo ok 2>/dev/null)" ok

echo "$pass passed, $fail failed"; [[ $fail -eq 0 ]]
