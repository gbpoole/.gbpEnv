# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

Personal dotfiles ("gbpEnv") installed with GNU Stow. Each Package (a directory under `packages/`) mirrors the layout of the Install directory, which is the **parent of the repo** and is held at runtime in `GBP_HOME` (normally `~`). On this machine `~/.zshrc`, `~/.bashrc`, `~/.zsh-config`, etc. are symlinks into `packages/`, so edits here take effect in new shells immediately. See `GLOSSARY.md` for project terms.

Targets:

- **OS:** macOS is primary, but Linux is used extensively, and both must keep working. Guard anything OS-specific (Homebrew, iTerm, `sys.*` functions) with `GBP_OS` / `$OSTYPE`.
- **Shells:** zsh is the primary shell. bash must keep working both standalone and as zsh's base config. csh is legacy: don't break it, but don't extend it.

## Commands

All Makefile targets are run from the Install directory, not from inside the repo:

```bash
cd "$GBP_HOME"
make -f .gbpEnv/Makefile                      # full init: submodules, static_dirs, stow all packages, required 3rd-party code
make -f .gbpEnv/Makefile <pkg>.reinstall      # restow one package (needed after adding/removing/renaming files in it)
make -f .gbpEnv/Makefile <pkg>.install        # also <pkg>.uninstall; packages-{install,uninstall,reinstall} for all
make -f .gbpEnv/Makefile submodules-update
make -f .gbpEnv/Makefile update               # pull this branch, reinstall all packages, then migrate
make -f .gbpEnv/Makefile migrate              # bring an existing install up to date (init and update run it)
```

`gbpenv` (`packages/bin/bin/gbpenv`, on `PATH`) wraps these from any directory as Commands (GLOSSARY): `status`, `update`, `fix`, `deps`, `cd`, `config`, `package`, `plugin`, `test`, `migrate`, `make <target>` and `help`; with no arguments it shows a menu (fzf, or a numbered list). One table at the top of the script drives its help, menu, completion (`gbpenv __complete`, used by `.zsh-config/autoloaded/_gbpenv` and `.bashrc`) and error messages, so add a Command there, with a `details` entry and a `cmd_<name>` function. Words that aren't Commands are errors, not make targets: plumbing goes through `gbpenv make`. `update` and `deps install` put make's output in logs in `${GBP_HOME}/.cache/gbpenv/logs` unless `-v`. `gbpenv cd` only prints a path; the Shared function `gbpenv` (`bin/autoload/gbpenv`) does the `cd` at an interactive prompt and passes everything else to the script. `make -f .gbpEnv/Makefile help` lists every target. It is generated from the `#> <usage> | <description>` line above each target meant to be run by hand (in `.test/Makefile` too), so give a new target one; `test_make_help.sh` checks that each documented target exists.

**Migrations** live in `migrate.sh` (repo root). When a change alters how an existing install must be laid out (a renamed or new untracked file, a setting moved out of the repo, an installer that must stop editing rc files), add a step there in the same commit, headed with the date and the change it supports. Steps must be safe to repeat, act or print a notice only when their condition holds, and never delete or overwrite a file. Where a command would deal with a notice (removing a leftover, say), print it with `notice_fix "<notice>" "<command>"`: `gbpenv fix` lists each notice and offers its command, default no, then re-runs the Migrations. `test_migrate.sh` runs them against a scratch directory.

Tests use assert.sh and are also run from the Install directory (`$GBP_HOME/.test` is the stowed `packages/test/.test`):

```bash
cd "$GBP_HOME"
make -f .test/Makefile tests                  # run every script in .test/tests/
make -f .test/Makefile test_bash_config.sh    # run a single test (target = script filename)
```

The config tests check that the rc files source with exit status 0 **and produce no output**. `test_packages_clean.sh` fails if `packages/` holds untracked files or empty directories: a tool wrote through a folded Stow link, so move that content out of the repo (or `git add` a file you meant to add). Keep shell startup silent. Shared functions with regression tests (`test_gbp_cat.sh`, `test_gbp_run_submit.sh`) are exercised in both bash and zsh; set `GBPENV_FN_DIR=<dir>` to point them at other copies of the functions, e.g. to confirm a test fails on the pre-fix version.

There is no CI (the old Travis/Codecov setup was removed); tests run locally only.

### Verifying a shell-config change

A broken rc file breaks every new shell, so before reporting a shell change as done:

1. Run `make -f .test/Makefile tests` from `$GBP_HOME`. This covers non-interactive, interactive and login startup for both shells. The interactive tests run under `script` via `.test/lib/on_tty.sh`; interactive shells started without a pseudo-terminal print spurious `can't change option: zle` and job-control warnings.
2. If you added or removed a file in a Package, restow it first (`make -f .gbpEnv/Makefile <pkg>.reinstall`), because the interactive tests use the installed files in `$HOME`.
3. `test_startup_env.sh` compares each shell's login environment with a baseline saved by `make -f .test/Makefile env-baseline` (in `$GBP_HOME/.cache/gbpenv-test`, untracked). After an intended change to the environment, review the reported diff, then re-run that target. Assertions prefixed with `pending` describe planned behaviour and only run with `GBPENV_RUN_PENDING=1`.
4. For anything that could affect Linux, also run `make -f .test/Makefile tests-linux` from `$GBP_HOME` (and, after changing a Dependency's target, the slow `tests-linux-deps`, which installs the Core Dependencies from scratch and tests the Editor with them). It needs a running Docker daemon. It installs the current working tree from scratch in Ubuntu 24.04 and Rocky 9 containers (`.test/docker/Dockerfile`) and runs the same suite. If Docker isn't available, say the Linux side is unverified.

## Shell startup architecture

Startup is split by job (ADR 0003; terms in `GLOSSARY.md`):

1. **Environment file, `packages/bash/.profile`.** Exports and search paths: the Machine settings and Options (below), `.env`, the Shared function loader, OS detection (`GBP_OS`, locale), every `PATH`-like variable, and per-tool environment (Homebrew, pyenv, cargo, node, Perl, luarocks, juliaup, fzf). It runs once per login, from `.bash_profile` or `.zprofile` (after macOS `path_helper`), and everything started from that login inherits it. It sets `GBP_ENV_LOADED`, and sources `${GBP_HOME}/.profile.local` last.
2. **Fallbacks.** A shell that didn't inherit the environment loads `.profile` itself: `.bashrc` does so before returning early from non-interactive shells (this covers `ssh host cmd` and `bash --rcfile .bashrc`); `.zshenv` does so in non-login zsh that is interactive or has `$SSH_CONNECTION`; `.zshrc` does so when sourced by hand. Other scripts get nothing, so `.profile` never overrides what their caller set.
3. **Interactive files.** `packages/bash/.shrc` holds what bash and zsh share: the function loader again (zsh can't inherit functions), aliases, and `pyenv init`/`activate`; it sources `${GBP_HOME}/.shrc.local` last. `.bashrc` adds the bash prompt, fzf and completions. `.zshrc` sources `.shrc`, then `.zsh-config/_init.sh` (zsh-only functions from `.zsh-config/autoloaded/`, plugins via `plugins.zsh`, `.zsh-config/scripts/*.zsh`), compinit, fzf and completions. zsh does not source `.bashrc`.
4. **Login actions.** At the end of `.bash_profile` and `.zlogin`, interactive logins show the Login report (`bin/lib/gbpenv-checks.sh`: one line per thing about the install that needs attention, nothing when all is well; the `GBP_LOGIN_REPORT` Option), then, off macOS, attach to tmux (`gbp_tmux_attach`). The report only reads files, using records that `make init`/`update`/`migrate` keep in `${GBP_HOME}/.cache/gbpenv`, and the status file of an update check (`git fetch`, never prompting) that it starts in the background at most once a day. Keep it quick (`test_login_report.sh` holds it under 50 ms) and add each new check there, as a `_gbpenv_check_<name>` function, so `gbpenv fix` can fix it too. The test harnesses turn the report off.
5. **`packages/zsh/.zshenv`** runs in every zsh, scripts included, so keep it minimal. It finds `GBP_HOME` from its own symlink, sets `ZDOTDIR` when `GBP_HOME` isn't `$HOME`, runs the fallback above, and sources `${GBP_HOME}/.zshenv.local` last.

Points to keep in mind:

- **Nothing machine-specific goes in tracked files.** The repo is public: no hostnames, usernames, host tests or per-machine paths. `test_no_secrets.sh` fails on keys, tokens, IP addresses, institutional hostnames, home paths and email addresses in the tracked files (gbpEnv's and the Editor fork's); a deliberate exception goes in its allowlist. GitHub's push protection rejects a push holding a known kind of token. Per-machine behaviour is an Option (ADR 0004): `packages/bash/.gbpenv-config` lists every Option with a comment and a default written as `: ${VAR:=default}`, and a machine's values (its Machine settings) go in the untracked `${GBP_HOME}/.gbpenv-config.local`. `.profile` sources that file first, then the catalogue, so precedence is that file, then an inherited value, then the default. To add an Option, add it to the catalogue and read it where needed; if existing installs must set it, add a Migration that says so. Code (not values) for one machine is a Local addition, below.
- **Put each new setting where it belongs:** environment in `.profile`, interactive setup for both shells in `.shrc`, shell-specific interactive setup in `.bashrc` / `.zshrc`, once-per-login actions in `.bash_profile` / `.zlogin`. Shell startup must not install, download or create anything (the Editor is an application, not shell startup, and may install its own plugins when it starts: ADR 0008). Install tools so they don't edit rc files (`--no-modify-path`, `--no-update-rc`, `juliaup config modifypath false`), and write their setup into the tracked files instead. Local additions (machine-specific code) go in the untracked `${GBP_HOME}/.profile.local`, `.shrc.local` or `.zshenv.local`, which run last; `make -f .gbpEnv/Makefile bash.install` / `zsh.install` move a pre-existing plain `.profile` / `.zshenv` in the Install directory there.
- **Shared functions (`packages/bin/bin/autoload/`) must be valid in both bash and zsh.** zsh `autoload`s them, while bash sources each file and runs `export -f`. Put Zsh functions (zsh-only syntax) in `packages/zsh/.zsh-config/autoloaded/`.
- **Use `add2path` / `del_path` to change `PATH`, not direct assignment,** and `add2path -v VAR` for other search paths (`LD_LIBRARY_PATH`, `CPATH`, ...). Startup re-runs in nested shells, so prepends use `-f`: mixing forced and unforced prepends reorders the path each time. `_init.sh` deliberately leaves `PATH` alone, and `.zshrc` runs a final dedupe pass.
- **`GBP_HOME` may differ from `$HOME`.** This supports installing to a non-home directory on shared accounts (see README). It is an inherited value if that holds `.gbpEnv`, else the parent of the repo the startup file is linked from, else `$HOME`; `$PWD` is never consulted. Use `${GBP_HOME}` for every path gbpEnv installs or owns (config files, `3rd_Party`, `.fzf`, history, scripts), never `~` or `$HOME`. Use `~`/`$HOME` only where the tool itself fixes the location (ssh's `config.local`, luarocks' tree, Neovim's data directory), and say so in a comment. tmux only reads `~/.tmux.conf`, so where `GBP_HOME` isn't `$HOME` whatever starts tmux passes `-f "$GBP_HOME/.tmux.conf"`, and `.tmux.conf` finds its own files from its directory (`@gbp_home`), never from the environment.
- **`GBPENV_DEBUG=1`** diagnoses startup, e.g. `GBPENV_DEBUG=1 zsh -il`. bash reports each failing startup command with its file:line and carries on; zsh can't trap failures in startup files, so it traces every startup line as `+file:line> command` instead. Either way it stops once startup ends.
- **Zsh plugins are git submodules** in `packages/zsh/.zsh-config/plugins/` (ADR 0005), loaded by `plugins.zsh` in the order of `plugins-list`, whose `compinit` line marks where completion is initialised; a missing one is skipped, and without Pure `scripts/prompt.zsh` sets a plain prompt. Add or remove them with `make -f .gbpEnv/Makefile zsh-plugin-add URL=...` / `zsh-plugin-remove NAME=...`, and move their Pins with `zsh-plugins-update`, which runs the tests and leaves the commit to you.
- **tmux plugins are git submodules** in `packages/tmux/.tmux-plugins/` (ADR 0007), run by the last line of `.tmux.conf`; there is no tpm. Settings a plugin would give go in `.tmux.conf` itself. `test_tmux.sh` loads `.tmux.conf` in a tmux server of its own and checks it gives no message (tmux's errors show as messages), and tests the sessionizer (`tmux-sessionizer.sh`, whose projects are the `GBP_TMUX_SESSIONIZER_PATHS` Option) against a stub tmux. The status line's gbpEnv item (`tmux-gbpenv.sh status`) runs the Login report's checks every `status-interval`, another reason they must stay read-only and quick.
- **Branch on OS** using `GBP_OS` in bash files, or `$OSTYPE` in zsh files.
- **Colours come from the Palette** (`docs/palette.md`): Kanagawa wave, used through roles (`ok`, `warning`, `error`, `info`, `accent`, `dim`, `rule`) that `packages/bin/bin/lib/palette.sh` defines. Never write raw colour codes or pick colours of your own; add a role there if one is missing. tmux, which reads no shell, gets its look from `gbp_palette_tmux`, written to `packages/tmux/.tmux-theme.conf` by `gbpenv make palette-files` (run it after changing the roles; `test_palette.sh` fails while the two differ). Output must still read correctly without colour (off a terminal, or with `NO_COLOR`).
- **User-facing text names `gbpenv` commands** (`gbpenv update`, `gbpenv migrate`, `gbpenv fix`), not the make targets behind them.

## Other layout notes

- `static_dirs/` holds the Static directories (`3rd_Party/`, `my_code/`, `.cache/`). They are **copied**, not stowed, into the Install directory, so whatever ends up in them stays out of the repo.
- **Dependencies** (ADR 0006, `docs/dependencies.md`): every tool or library the config uses but doesn't ship is a line in `packages/bin/bin/lib/deps.sh`, with its tier (required, core, optional, research), how to tell it's there (without starting anything), any minimum version, and the make target that installs it. Give a new one a line there and a row in `docs/dependencies.md` (`test_dependencies.sh` checks they agree), and guard its use so a shell without it still starts silently. `packages/3rd_Party/3rd_Party/Makefile` installs them into `$GBP_HOME/3rd_Party`, at pinned versions (release builds where there are any); run it as `cd "$GBP_HOME/3rd_Party"; make <target>`, or let `gbpenv deps install <name>` run it. Release builds are checked against the `SHA256-<name>-<platform>` lines beside their versions (Linux; macOS uses Homebrew): after bumping a version, run `make checksums` there and paste in what it prints (`test_dependencies.sh`, when online, fails until you do). On macOS, `gbpenv deps install` uses Homebrew instead where a Dependency has a formula, and **Homebrew comes before `3rd_Party` on every search path there** (`PATH`, the library, header and pkg-config paths); keep that block at the end of `.profile`. Never use Homebrew on Linux: it is installed on compute clusters, with no root and inode quotas (ADR 0006). `make init` installs the Core ones; the Login report checks the wanted ones.
- `packages/ssh/.ssh/config` holds only generic defaults. Host entries live in `~/.ssh/config.local`, which is deliberately outside the repo (the repo is public) and is pulled in by an `Include` that must stay at the top, because ssh uses the first value it finds. Never add hosts, usernames or forwarding details to the repo's config.
- Submodules: `packages/vim/.config/nvim` (the Editor; `:help gbp` is its guide) is a separate repo (`gbpoole/kickstart.nvim`). Commit changes there (check out a branch first: submodules start on a detached HEAD), push, then bump the pointer here. `packages/test/.test/assert` is assert.sh. `make update` moves every submodule to the pulled Pins.
- The prompt is [Pure](https://github.com/sindresorhus/pure), an ordinary Zsh plugin pinned to upstream, with gbpEnv's look, gbpPrompt (`packages/zsh/.zsh-config/gbpPrompt.zsh`: segments, Kanagawa colours, the Python env, an optional rule), applied on top of it by `scripts/prompt.zsh`, which also sets its colours from the Palette roles and turns the rule on. Never edit Pure's files: change the look in `gbpPrompt.zsh`, and send fixes to Pure upstream. To carry a fix before Pure takes it, push a branch to the fork `gbpoole/pure` (made from Pure's latest), point the submodule at it, and move the Pin back to Pure once Pure has the fix; run Pure's tests in its directory with `zsh tests/test.zsh`. `test_prompt.sh` here draws the prompt in a real interactive shell (`.test/lib/prompt_session.zsh`) and holds the prompt's own per-prompt work under 5 ms.

## Session and decision records

- `HANDOFF.md` holds session handoff state: current focus, completed work, next actions, and blockers. Update it at the end of a working session.
- `docs/adr/` holds the numbered Architecture Decision Records. Start new ones from `docs/adr/0000-template.md`.
