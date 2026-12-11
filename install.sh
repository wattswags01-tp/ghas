#!/bin/sh
# install.sh: install ghas. Safe to pipe: curl -fsSL <raw-url>/install.sh | sh
# Env: GHAS_SRC (URL or local file; default: ghas from main), GHAS_BIN_DIR (default: ~/.local/bin)
set -eu

src=${GHAS_SRC:-https://raw.githubusercontent.com/wattswags01-tp/ghas/main/ghas}
bin_dir=${GHAS_BIN_DIR:-$HOME/.local/bin}
bin=$bin_dir/ghas

mkdir -p "$bin_dir" || { echo "ghas: cannot create $bin_dir" >&2; exit 1; }
tmp=$(mktemp "$bin_dir/.ghas.XXXXXX") || { echo "ghas: mktemp failed in $bin_dir" >&2; exit 1; }
trap 'rm -f "$tmp"' EXIT
trap 'exit 1' HUP INT TERM

if [ -f "$src" ]; then
  cp "$src" "$tmp" || { echo "ghas: cannot read $src" >&2; exit 1; }
else
  curl -fsSL "$src" -o "$tmp" || { echo "ghas: download failed: $src" >&2; exit 1; }
fi

chmod +x "$tmp"
mv "$tmp" "$bin"
echo "ghas: installed $bin"

command -v gh >/dev/null 2>&1 || \
  echo "ghas: warning: 'gh' not found; install it from https://cli.github.com" >&2
case ":$PATH:" in
  *":$bin_dir:"*) ;;
  *) echo "ghas: warning: $bin_dir is not on your PATH; add this line to your shell config:" >&2
     echo "export PATH=\"$bin_dir:\$PATH\"" >&2 ;;
esac
