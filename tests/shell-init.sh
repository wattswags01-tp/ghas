# shellcheck shell=bash disable=SC2154
# shell-init: eval "$(ghas shell-init)" wraps git and gh so they route through ghas.
repo https://github.com/alice/thing.git
init=$(cd "$tmp/r" && "$here/ghas" shell-init bash)

# fake git: log the GH_TOKEN it was given, stub network subcommands, run the rest for real
realgit=$(command -v git)
export GHAS_TEST_GITLOG="$tmp/gitlog"
: > "$tmp/gitlog"
cat > "$tmp/bin/git" <<EOF
#!/usr/bin/env bash
echo "GH_TOKEN=\${GH_TOKEN:-none} args=\$*" >> "\$GHAS_TEST_GITLOG"
case \$1 in push|pull|fetch|ls-remote) exit 0;; esac
exec $realgit "\$@"
EOF
chmod +x "$tmp/bin/git"

out=$(cd "$tmp/r" && bash -c 'eval "$1"; gh env-token' _ "$init")
check "gh routes with alice token" "$out" "tok-alice"

out=$(cd "$tmp/r" && bash -c 'eval "$1"; git status >/dev/null 2>&1; echo "rc=$? tok=${GH_TOKEN:-none}"' _ "$init")
check "git status works unrouted" "$out" "rc=0 tok=none"
check "status saw no GH_TOKEN" "$(grep 'args=status' "$tmp/gitlog" | tail -1)" "GH_TOKEN=none args=status"

(cd "$tmp/r" && bash -c 'eval "$1"; git clone /nonexistent-src 2>/dev/null; true' _ "$init") || true
check "clone not routed" "$(grep 'args=clone' "$tmp/gitlog" | tail -1)" "GH_TOKEN=none args=clone /nonexistent-src"

for sub in push pull fetch ls-remote; do
  (cd "$tmp/r" && bash -c 'eval "$1"; git "$2" origin >/dev/null 2>&1' _ "$init" "$sub") || true
done
check "push routed" "$(grep 'args=push origin' "$tmp/gitlog" | tail -1)" "GH_TOKEN=tok-alice args=push origin"
check "pull routed" "$(grep 'args=pull origin' "$tmp/gitlog" | tail -1)" "GH_TOKEN=tok-alice args=pull origin"
check "fetch routed" "$(grep 'args=fetch origin' "$tmp/gitlog" | tail -1)" "GH_TOKEN=tok-alice args=fetch origin"
check "ls-remote routed" "$(grep 'args=ls-remote origin' "$tmp/gitlog" | tail -1)" "GH_TOKEN=tok-alice args=ls-remote origin"

check "routes exactly 4 subcommands" "$(printf '%s\n' "$init" | grep -c 'push|pull|fetch|ls-remote)')" "1"
check "clone not listed" "$(printf '%s\n' "$init" | grep -c clone || true)" "0"
check "bakes absolute ghas path" "$(printf '%s\n' "$init" | grep -c "command $here/ghas")" "2"

out=$(cd "$here" && bash ghas shell-init | grep 'command ' || true)
check "bare 'bash ghas' resolves path" "$(printf '%s' "$out" | grep -c "$here/ghas" || true)" "2"

"$here/ghas" shell-init fish >/dev/null 2>&1 && bad=1 || bad=0
check "rejects unknown shell" "$bad" "0"
out=$(SHELL=/usr/bin/fish "$here/ghas" shell-init)
check "unknown SHELL falls back" "$(printf '%s' "$out" | grep -c 'git()' || true)" "1"

if command -v zsh >/dev/null 2>&1; then
  out=$(cd "$tmp/r" && zsh -c 'eval "$1"; gh env-token' _ "$init")
  check "zsh: gh routes" "$out" "tok-alice"
  out=$(cd "$tmp/r" && zsh -c 'eval "$1"; git status >/dev/null 2>&1; echo "rc=$? tok=${GH_TOKEN:-none}"' _ "$init")
  check "zsh: git status unrouted" "$out" "rc=0 tok=none"
  (cd "$tmp/r" && zsh -c 'eval "$1"; git push origin >/dev/null 2>&1' _ "$init") || true
  check "zsh: push routed" "$(grep 'args=push origin' "$tmp/gitlog" | tail -1)" "GH_TOKEN=tok-alice args=push origin"
fi
