# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

Personal dotfiles ("gbpEnv") for macOS and Linux, installed with GNU Stow. Each directory under `packages/` is a Stow package whose contents mirror the layout of the install directory, which is the **parent of the repo** (normally `~`). On this machine `~/.zshrc`, `~/.bashrc`, `~/.zsh-config`, etc. are symlinks into `packages/`, so edits here take effect in new shells immediately.

## Commands

All Makefile targets are run from the install directory (the repo's parent), not from inside the repo:

```bash
cd ~
make -f .gbpEnv/Makefile                      # full init: submodules, static_dirs, stow all packages, required 3rd-party code
make -f .gbpEnv/Makefile <pkg>.reinstall      # restow one package (needed after adding/removing/renaming files in it)
make -f .gbpEnv/Makefile <pkg>.install        # also <pkg>.uninstall; packages-{install,uninstall,reinstall} for all
make -f .gbpEnv/Makefile submodules-update
```

Tests use assert.sh and are also run from the install directory (`~/.test` is the stowed `packages/test/.test`):

```bash
cd ~
make -f .test/Makefile tests                  # run every script in .test/tests/
make -f .test/Makefile test_bash_config.sh    # run a single test (target = script filename)
```

The tests check that the rc files source with exit status 0 **and produce no output**. Keep shell startup silent.

## Shell startup architecture

The load order spans several packages:

1. `packages/zsh/.zshrc` sets `GBP_HOME`, then sources `.bashrc`, so zsh and bash share one base config.
2. `packages/bash/.bashrc` loads `.env`, then autoloads every function in `~/bin/autoload` (`packages/bin/bin/autoload/`), then sources `.bashrc.system` (sets `GBP_OS` to `Mac`/`linux`, plus locale and other per-OS settings), then `.alias.bash`.
3. Back in `.zshrc`, `.zsh-config/_init.sh` autoloads zsh-only functions from `.zsh-config/autoloaded/`, loads plugins via `plugins.zsh`, and sources `.zsh-config/scripts/*.zsh`.

Points to keep in mind:

- **`packages/bin/bin/autoload/` functions must be valid in both bash and zsh.** zsh `autoload`s them, while bash sources each file and runs `export -f`. Put zsh-only functions in `packages/zsh/.zsh-config/autoloaded/`.
- **Use `add2path` / `del_path` to change `PATH`, not direct assignment.** `_init.sh` deliberately leaves `PATH` alone, and `.zshrc` runs a final dedupe pass.
- **`GBP_HOME` may differ from `$HOME`.** This supports installing to a non-home directory on shared accounts (see README). Reference config files via `${GBP_HOME}`.
- **`GBPENV_TEST`** puts the rc files in `set -e`, so any failing command breaks the tests.
- **zsh plugins are managed by antidote.** Edit `plugins-list.darwin` / `plugins-list.linux`. `plugins-list.zsh` is generated from them automatically whenever it's older than its source list.
- **Branch on OS** using `GBP_OS` in bash files, or `$OSTYPE` in zsh files.

## Other layout notes

- `static_dirs/` (`3rd_Party/`, `my_code/`, `.cache/`) is **copied**, not stowed, into the install directory, so whatever ends up in those directories stays out of the repo.
- `packages/3rd_Party/3rd_Party/Makefile` builds third-party tools (LSPs, lua, fzy, etc.) into `~/3rd_Party`. Run it as `cd ~/3rd_Party; make <target>`.
- Submodules: `packages/vim/.config/nvim` is a separate repo (`gbpoole/kickstart.nvim`). Commit Neovim changes there, then bump the pointer here. `packages/test/.test/assert` is assert.sh.

## Session and decision records

- `AGENT.md` holds session handoff state: current focus, completed work, next actions, and blockers. Update it at the end of a working session.
- `docs/adr/` holds the numbered Architecture Decision Records. Start new ones from `docs/adr/0000-template.md`.
