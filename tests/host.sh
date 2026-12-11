# shellcheck shell=bash disable=SC2154
# shellcheck disable=SC2016 # single-quoted $VARS are meant for the inner sh to expand
# Non-github.com hosts (GitHub Enterprise etc): host+owner from the remote,
# host-qualified map keys, -h on gh calls, host-scoped credential key.
repo https://ghe.example.com/carol/thing.git
check "ghe https" "$(cd "$tmp/r" && "$here/ghas" --which)" carol
check "ghe https token" "$(cd "$tmp/r" && "$here/ghas" sh -c 'echo $GH_TOKEN')" tok-carol-ghe
check "ghe https cred key" "$(cd "$tmp/r" && "$here/ghas" sh -c 'echo $GIT_CONFIG_KEY_1')" "credential.https://ghe.example.com.helper"

repo https://user@ghe.example.com/carol/thing
check "ghe https user@" "$(cd "$tmp/r" && "$here/ghas" --which)" carol

repo https://ghe.example.com:8443/carol/thing.git
check "ghe https port" "$(cd "$tmp/r" && "$here/ghas" --which)" carol

repo git@ghe.example.com:carol/thing.git
check "ghe scp" "$(cd "$tmp/r" && "$here/ghas" --which)" carol
check "ghe scp cred key" "$(cd "$tmp/r" && "$here/ghas" sh -c 'echo $GIT_CONFIG_KEY_1')" "credential.https://ghe.example.com.helper"

repo ssh://git@ghe.example.com/carol/thing.git
check "ghe ssh" "$(cd "$tmp/r" && "$here/ghas" --which)" carol

repo ssh://git@ghe.example.com:2222/carol/thing.git
check "ghe ssh port" "$(cd "$tmp/r" && "$here/ghas" --which)" carol

# map: "HOST/owner" beats bare "owner" regardless of order
repo https://ghe.example.com/carol/thing.git
printf 'carol alice\nghe.example.com/carol bob\n' > "$tmp/map"
check "qualified beats bare" "$(cd "$tmp/r" && "$here/ghas" --which)" bob
check "qualified token" "$(cd "$tmp/r" && "$here/ghas" sh -c 'echo $GH_TOKEN')" tok-bob
printf 'ghe.example.com/carol bob\ncarol alice\n' > "$tmp/map"
check "qualified beats bare reversed" "$(cd "$tmp/r" && "$here/ghas" --which)" bob

# a HOST/owner key for a different host does not match; bare owner still does
printf 'other.example.com/carol alice\n' > "$tmp/map"
check "other host qualified ignored" "$(cd "$tmp/r" && "$here/ghas" --which)" carol
printf 'carol alice\n' > "$tmp/map"
check "bare map on ghe" "$(cd "$tmp/r" && "$here/ghas" --which)" alice
rm -f "$tmp/map"

# github.com still uses github.com everywhere
repo https://github.com/alice/thing.git
check "github cred key" "$(cd "$tmp/r" && "$here/ghas" sh -c 'echo $GIT_CONFIG_KEY_1')" "credential.https://github.com.helper"

# unknown owner on a ghe host runs the command as-is
repo https://ghe.example.com/nobody/thing.git
check "ghe unknown owner runs as-is" "$(cd "$tmp/r" && "$here/ghas" echo ran 2>/dev/null)" ran

# a map account with no gh token on that host: warn and run as-is; --which fails
repo https://gitlab.com/dave/x.git
echo "dave dave" > "$tmp/map"
check "no token runs as-is" "$(cd "$tmp/r" && "$here/ghas" echo ran 2>/dev/null)" ran
rc=0; (cd "$tmp/r" && "$here/ghas" echo ran >/dev/null 2>&1) || rc=$?
check "no token exit code" "$rc" 0
check "no token --which fails" "$(cd "$tmp/r" && "$here/ghas" --which 2>/dev/null || echo none)" none
rm -f "$tmp/map"
