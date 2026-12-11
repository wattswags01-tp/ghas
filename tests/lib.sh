# shellcheck shell=bash
# Shared test helpers. Sourced by test.sh before each tests/*.sh file.
# Gives: $here (repo root), $tmp (fresh dir), fake gh on PATH (accounts alice, bob),
#        GHAS_MAP=$tmp/map, check <name> <got> <want>, repo <remote-url> (fresh repo at $tmp/r).
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin"
cat > "$tmp/bin/gh" <<'EOF'
#!/usr/bin/env bash
# fake gh: accounts alice and bob are logged in (any host); carol only on ghe.example.com
# gitlab.com: no gh account is logged in for that host at all
if [[ "$1 $2" == "auth token" ]]; then
  h="" prev=""
  for a in "$@"; do [[ "$prev" == -h ]] && h=$a; prev=$a; done
  if [[ "$h" == gitlab.com ]]; then exit 1; fi
fi
if [[ "$1 $2" == "auth token" ]]; then
  h="" u="" prev=""
  for a in "$@"; do
    [[ "$prev" == -h ]] && h=$a
    [[ "$prev" == -u ]] && u=$a
    prev=$a
  done
  if [[ "$h" == ghe.example.com && "$u" == carol ]]; then echo tok-carol-ghe; exit 0; fi
fi
if [[ "$1 $2" == "auth token" ]]; then
  for a in "$@"; do last=$a; done
  case "$last" in alice) echo tok-alice;; bob) echo tok-bob;; *) exit 1;; esac
  exit 0
fi
if [[ "$1" == "env-token" ]]; then echo "${GH_TOKEN:-}"; exit 0; fi
if [[ "$1 $2" == "auth status" ]]; then
  exit "${FAKE_GH_STATUS:-0}"
fi
if [[ "$1" == "--version" ]]; then
  echo "gh version ${FAKE_GH_VERSION:-2.60.0} (2025-01-01)"
  exit 0
fi
exit 1
EOF
chmod +x "$tmp/bin/gh"
export PATH="$tmp/bin:$PATH" GHAS_MAP="$tmp/map"
pass=0 fail=0
check() { if [[ "$2" == "$3" ]]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $1: got '$2' want '$3'"; fi; }
repo() { rm -rf "$tmp/r"; git init -q "$tmp/r"; git -C "$tmp/r" remote add origin "$1"; }
