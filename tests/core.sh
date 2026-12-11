# shellcheck shell=bash disable=SC2154
# Sourced by test.sh after tests/lib.sh, which provides tmp, here, check and repo.
# Core behaviour: picking the account from the remote and the map file.
repo https://github.com/alice/thing.git
check "https owner match" "$(cd "$tmp/r" && "$here/ghas" --which)" alice
# shellcheck disable=SC2016  # $GH_TOKEN is expanded by the inner sh -c, not here
check "token exported" "$(cd "$tmp/r" && "$here/ghas" sh -c 'echo $GH_TOKEN')" tok-alice

repo git@github.com:bob/thing
check "ssh owner match" "$(cd "$tmp/r" && "$here/ghas" --which)" bob

repo https://github.com/some-org/thing
check "unknown owner fails" "$(cd "$tmp/r" && "$here/ghas" --which 2>/dev/null || echo none)" none
check "unknown owner still runs cmd" "$(cd "$tmp/r" && "$here/ghas" echo ran 2>/dev/null)" ran
printf '# orgs\nsome-org bob\n' > "$tmp/map"
check "map file" "$(cd "$tmp/r" && "$here/ghas" --which)" bob
# shellcheck disable=SC2016  # $GH_TOKEN is expanded by the inner sh -c, not here
check "map token" "$(cd "$tmp/r" && "$here/ghas" sh -c 'echo $GH_TOKEN')" tok-bob
rm -f "$tmp/map"

mkdir -p "$tmp/plain"
check "no git repo runs cmd" "$(cd "$tmp/plain" && "$here/ghas" echo ok 2>/dev/null)" ok

