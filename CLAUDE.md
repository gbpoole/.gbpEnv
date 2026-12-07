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
```

Tests use assert.sh and are also run from the Install directory (`$GBP_HOME/.test` is the stowed `packages/test/.test`):

```bash
cd "$GBP_HOME"
make -f .test/Makefile tests                  # run every script in .test/tests/
make -f .test/Makefile test_bash_config.sh    # run a single test (target = script filename)
```

The config tests check that the rc files source with exit status 0 **and produce no output**. Keep shell startup silent. Shared functions with regression tests (`test_gbp_cat.sh`, `test_gbp_run_submit.sh`) are exercised in both bash and zsh; set `GBPENV_FN_DIR=<dir>` to point them at other copies of the functions, e.g. to confirm a test fails on the pre-fix version.

There is no CI (the old Travis/Codecov setup was removed); tests run locally only.

### Verifying a shell-config change

A broken rc file breaks every new shell, so before reporting a shell change as done:

1. Run `make -f .test/Makefile tests` from `$GBP_HOME`. This covers non-interactive, interactive and login startup for both shells. The interactive tests run under `script` via `.test/lib/on_tty.sh`; interactive shells started without a pseudo-terminal print spurious `can't change option: zle` and job-control warnings.
2. If you added or removed a file in a Package, restow it first (`make -f .gbpEnv/Makefile <pkg>.reinstall`), because the interactive tests use the installed files in `$HOME`.
3. `test_startup_env.sh` compares each shell's login environment with a baseline saved by `make -f .test/Makefile env-baseline` (in `$GBP_HOME/.cache/gbpenv-test`, untracked). After an intended change to the environment, review the reported diff, then re-run that target. Assertions prefixed with `pending` describe planned behaviour (ADR 0003) and only run with `GBPENV_RUN_PENDING=1`.
4. For anything that could affect Linux, also run `make -f .test/Makefile tests-linux` from `$GBP_HOME`. It needs a running Docker daemon. It installs the current working tree from scratch in Ubuntu 24.04 and Rocky 9 containers (`.test/docker/Dockerfile`) and runs the same suite. If Docker isn't available, say the Linux side is unverified.

## Shell startup architecture

The load order spans several packages:

1. `packages/zsh/.zshrc` sets `GBP_HOME`, then sources `.bashrc`, so zsh and bash share one base config. Bash login shells start at `packages/bash/.bash_profile`, which sources the machine-local (untracked) `~/.profile` and then `.bashrc`.
2. `packages/bash/.bashrc` loads `.env`, then autoloads every function in `~/bin/autoload` (`packages/bin/bin/autoload/`), then sources `.bashrc.system` (sets `GBP_OS` to `Mac`/`linux`, plus locale and other per-OS settings), then `.alias.bash`.
3. Back in `.zshrc`, `.zsh-config/_init.sh` autoloads zsh-only functions from `.zsh-config/autoloaded/`, loads plugins via `plugins.zsh`, and sources `.zsh-config/scripts/*.zsh`.

Points to keep in mind:

- **Shared functions (`packages/bin/bin/autoload/`) must be valid in both bash and zsh.** zsh `autoload`s them, while bash sources each file and runs `export -f`. Put Zsh functions (zsh-only syntax) in `packages/zsh/.zsh-config/autoloaded/`.
- **Use `add2path` / `del_path` to change `PATH`, not direct assignment,** and `add2path -v VAR` for other search paths (`LD_LIBRARY_PATH`, `CPATH`, ...). Startup re-runs in nested shells, so prepends use `-f`: mixing forced and unforced prepends reorders the path each time. `_init.sh` deliberately leaves `PATH` alone, and `.zshrc` runs a final dedupe pass.
- **`GBP_HOME` may differ from `$HOME`.** This supports installing to a non-home directory on shared accounts (see README). Reference config files via `${GBP_HOME}`.
- **`GBPENV_DEBUG=1`** diagnoses startup, e.g. `GBPENV_DEBUG=1 zsh -il`. bash reports each failing startup command with its file:line and carries on; zsh can't trap failures in startup files, so it traces every startup line as `+file:line> command` instead. Either way it stops once startup ends.
- **zsh plugins are managed by antidote.** Edit `plugins-list.darwin` / `plugins-list.linux`. `plugins-list.zsh` is generated from them automatically whenever it's older than its source list.
- **Branch on OS** using `GBP_OS` in bash files, or `$OSTYPE` in zsh files.

## Other layout notes

- `static_dirs/` holds the Static directories (`3rd_Party/`, `my_code/`, `.cache/`). They are **copied**, not stowed, into the Install directory, so whatever ends up in them stays out of the repo.
- `packages/3rd_Party/3rd_Party/Makefile` builds third-party tools (LSPs, lua, fzy, etc.) into `$GBP_HOME/3rd_Party`. Run it as `cd "$GBP_HOME/3rd_Party"; make <target>`.
- `packages/ssh/.ssh/config` holds only generic defaults. Host entries live in `~/.ssh/config.local`, which is deliberately outside the repo (the repo is public) and is pulled in by an `Include` that must stay at the top, because ssh uses the first value it finds. Never add hosts, usernames or forwarding details to the repo's config.
- Submodules: `packages/vim/.config/nvim` is a separate repo (`gbpoole/kickstart.nvim`). Commit Neovim changes there, then bump the pointer here. `packages/test/.test/assert` is assert.sh.

## Session and decision records

- `HANDOFF.md` holds session handoff state: current focus, completed work, next actions, and blockers. Update it at the end of a working session.
- `docs/adr/` holds the numbered Architecture Decision Records. Start new ones from `docs/adr/0000-template.md`.
