# shellcheck shell=bash disable=SC2154
# tests/install.sh: install.sh — local install, rerun overwrite, PATH warning, syntax.
check "sh -n install.sh" "$(sh -n "$here/install.sh" && echo ok)" "ok"

GHAS_SRC="$here/ghas" GHAS_BIN_DIR="$tmp/bin2" sh "$here/install.sh" >"$tmp/out" 2>&1 || true
check "install creates executable" "$([ -x "$tmp/bin2/ghas" ] && echo yes)" "yes"
check "installed --version" "$("$tmp/bin2/ghas" --version 2>/dev/null)" "ghas 0.2.0"

printf '#!/usr/bin/env bash\necho marker-v2\n' > "$tmp/src2"
GHAS_SRC="$tmp/src2" GHAS_BIN_DIR="$tmp/bin2" sh "$here/install.sh" >"$tmp/out2" 2>&1 || true
check "rerun overwrites" "$("$tmp/bin2/ghas" 2>/dev/null)" "marker-v2"

GHAS_SRC="$here/ghas" GHAS_BIN_DIR="$tmp/bin3" sh "$here/install.sh" >"$tmp/out3" 2>&1 || true
check "not-on-PATH warning" "$(grep -F "export PATH=" "$tmp/out3" | head -n 1)" "export PATH=\"$tmp/bin3:\$PATH\""

# gh-missing case: PATH with only the external commands install.sh uses (no gh anywhere).
nogh="$tmp/nogh"; mkdir -p "$nogh"
for c in mkdir mktemp rm cp curl chmod mv; do
  p=$(command -v "$c" 2>/dev/null) || continue
  case "$p" in /*) ln -s "$p" "$nogh/$c" ;; esac
done
GHAS_SRC="$here/ghas" GHAS_BIN_DIR="$tmp/bin4" PATH="$nogh" /bin/sh "$here/install.sh" >"$tmp/out4" 2>&1 || true
check "gh-missing warning" "$(grep -cF "'gh' not found" "$tmp/out4")" "1"
