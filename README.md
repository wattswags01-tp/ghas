# ghas

[![CI](https://github.com/wattswags01-tp/ghas/actions/workflows/ci.yml/badge.svg)](https://github.com/wattswags01-tp/ghas/actions/workflows/ci.yml)

Run a command as the GitHub account that owns the repo you're in, without switching `gh`'s active account.

If you're signed in to more than one account with `gh auth login`, only one is active at a time. Switch it to push to a side project and every other terminal (and every script or agent) now pushes as that account too. `ghas` picks the right account per command instead:

```sh
cd ~/code/side-project        # origin: github.com/my-side-account/side-project
ghas git push                 # pushes as my-side-account
ghas gh pr create --fill      # opens the PR as my-side-account
gh auth status                # active account is unchanged
```

## How it picks

1. The owner of `origin` (`github.com/<owner>/...`, https or ssh).
2. A line `<owner> <account>` in `~/.config/ghas/map`, for orgs and other owners whose name differs from the account name:
   ```
   # owner     account
   acme-corp   my-work-account
   ```
3. Otherwise a `gh` account named the same as the owner.
4. Nothing matches: the command runs unchanged, with a note on stderr.

`ghas --which` prints the account it would use. `GHAS_REMOTE=upstream` reads a different remote.

It sets `GH_TOKEN` from `gh auth token -h <host> -u <account>` and points git's credential helper for that host at `gh` for that one command. Nothing is written to your git or gh config.

## Other GitHub hosts

GitHub Enterprise and other `gh` hosts work too: the host is read from the remote and used for `gh auth token -h` and the credential helper. It understands `https://HOST/owner/repo`, `https://user@HOST/owner/repo`, `git@HOST:owner/repo` and `ssh://git@HOST[:port]/owner/repo`.

In the map file, prefix a key with the host to scope it to that host: `ghe.example.com/acme-corp my-work-account` applies only there, while a bare `acme-corp my-work-account` applies on every host. The host-qualified line wins over a bare one for the same owner.

## Shell integration

`eval "$(ghas shell-init)"` in your shell rc wraps `git` and `gh` so they route through ghas automatically — `git push`, `git pull`, `git fetch` and `git ls-remote` go through ghas, every other git subcommand calls git directly with no overhead, and all `gh` calls go through ghas. Works in bash and zsh (`ghas shell-init zsh`); use `command git` / `command gh` to bypass.

## Doctor

`ghas doctor` checks the setup: git and gh on PATH, gh 2.40+, at least one logged-in account, every map file line well-formed with a token, and which account ghas would pick in the current repo. Each check prints `ok` or `FAIL <check>: <detail> -> fix: <cmd>`; the exit code is 1 when any check fails. `ghas doctor --json` prints the same checks as a JSON array for scripts. It makes no network calls and never changes anything.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/wattswags01-tp/ghas/main/install.sh | sh
```

Installs `ghas` to `~/.local/bin` (set `GHAS_BIN_DIR` to change the directory). Make sure that directory is on your `PATH`.

Manual install:

```sh
curl -fsSL https://raw.githubusercontent.com/wattswags01-tp/ghas/main/ghas -o ~/.local/bin/ghas
chmod +x ~/.local/bin/ghas
```

Needs bash, git and [gh](https://cli.github.com) 2.40+ (multi-account support).

Tip: `alias gp='ghas git push'`.

## Test

```sh
./test.sh
```

## License

MIT
