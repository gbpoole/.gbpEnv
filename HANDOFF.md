# HANDOFF

Use this file as the canonical handoff between sessions.

## Current Focus
- [x] Content audit of the startup files (decisions in ADR 0004, Accepted).
- [x] Startup time: zsh login 1040 -> 480 ms, bash 1320 -> 530 ms, nested interactive
  zsh ~90 ms; pyenv's per-prompt cost 290 -> 0.08 ms.
- [ ] Open the PR from `terminal-5` to `master`.

## Status
- Branch: `terminal-5` (not pushed yet)
- Last verified: 2026-12-08; suite green on macOS, Ubuntu 24.04, Rocky 9
- Owner: gbpoole

## Recently Completed
- Startup time (profiled with a timestamped xtrace, PS4 with `$EPOCHREALTIME`):
  - `gbp_pyenv_hook` replaces pyenv-virtualenv's prompt hook: it asks pyenv only when
    the applicable version file, its contents, `PYENV_VERSION`/`PYENV_DIR` or the
    active env change, and exports that state so child shells skip it too.
  - `pyenv init`/`virtualenv-init` output is written into `.shrc`, without the
    startup `pyenv rehash`.
  - `LUA_PATH`/`LUA_CPATH` are built as Lua's defaults (`;;`) plus `~/.luarocks`,
    not by running `luarocks path` (~200 ms).
  - `add2path` and the bash function loader no longer fork.
- Shell startup split into Environment file, Interactive files and Login actions
  (ADR 0003, merged from `startup-split`). Decisions worth knowing:
  - The `.zshenv` fallback loads `.profile` only in non-login zsh that is interactive or
    has `$SSH_CONNECTION`; other scripts get nothing, so it never overrides their caller.
  - `GBPENV_DEBUG=1`: bash reports failing startup commands; zsh can't (it ignores
    `ZERR` in startup files), so it traces startup instead.
  - tmux attaches only in interactive *login* shells off macOS, so the bash
    shared-account entry (`bash --rcfile .bashrc`) no longer attaches.
  - Shells activate the env for the current directory at startup (normally the
    default env, for `VIRTUAL_ENV`); creating it is `make pyenv-default` in `3rd_Party`,
    which makes it the global version and also holds the Python version.
  - Slurm job scripts (`gbp_run.make_script`) source `.profile`, not `.bashrc`.

## Next Actions
One commit per step; macOS and Linux suites green after each.

1. ~~Small content fixes~~ (done: locale is just `LANG`; `TERM` replaced only without
   terminfo; quoted tests; dead macOS paths and g2/sstar gone; `.shrc` tidied, plus
   `squeue_me` uses `$USER` and the Spotlight restart alias names `mds` correctly).
2. ~~Machine settings~~ (done: `.gbpenv-config` catalogue with `GBP_QUEUE_TYPE` and
   `GBP_CONDA_PATH`; no hostnames left in `.profile`; `GBP_CUDA_ENABLED` and
   `GBP_HOSTNAME` dropped as unused. The `go_*` host aliases moved from `.shrc` to
   `~/.ssh/config.local` on this Mac, with X11 forwarding as `-Y` gave).
3. ~~conda as an Option~~ (done: `GBP_USE_CONDA`, default false; `.shrc` loads
   `conda.sh` and `conda.load default` when on; tox wrapper generator and the empty
   `packages/bin/bin/anaconda` gone; `conda.load` just activates).
4. ~~`${GBP_HOME}` where gbpEnv owns the path~~ (done: 3rd_Party `cmake` prefixes,
   `HISTFILE`, sessionizer config and script, `.tmux.conf` sessionizer binding, vimrc
   fzf dir (whose plugin now runs fzf's `install --bin`, not `--all`). `~` kept, with a
   comment, for `.ssh/config`, luarocks, `.tmux.conf` reload and TPM, vim-plug.
   Deleted `~/.poetry/bin`, the zsh `update` function, the vimrc conda comment.
   Username scan: prompt names the user only when `GBP_HOME` isn't `$HOME`;
   `sshfs.mount` leaves the user to ssh config; `.gitconfig` excludesfile uses `~`).
5. ~~`migrate` target~~ (done: steps in `migrate.sh`, run by `init` and `update`,
   tested by `test_migrate.sh`; `update` pulls the current branch with `--ff-only`, then
   installs and migrates in a fresh `make` so it sees what the pull added).
6. ~~Test: fail when `packages/` has untracked files or empty directories~~ (done:
   `test_packages_clean.sh`; ignored paths and submodules are skipped).
7. ~~Docs~~ (done: CLAUDE.md rule against machine content in tracked files, Options
   vs Local additions, the `${GBP_HOME}` rule; README configure and update sections;
   ADR 0004 Accepted).

## Later
- A fresh login still spends ~250 ms on one `pyenv sh-activate` (accepted for now;
  could set `VIRTUAL_ENV` directly in the simple case).
- Shared-account completeness: cargo/rustup, luarocks, TPM and vim plugins still
  install under `$HOME` when `GBP_HOME` differs.
- Delete `~/miniconda3` and `~/.condarc` on this Mac if conda isn't needed here.
- `~/.ssh/config.local` on this Mac still has the retired GSTAR (g2/sstar/tao02) hosts.
- On OzSTAR, set `GBP_QUEUE_TYPE=SLURM` in `.gbpenv-config.local` (`make update` there
  creates the file and says so).
- csh (legacy): `.alias.csh` still publishes host aliases and a `gpoole@baker` sshuttle
  line; `.system.csh` hard-codes `/Users/gpoole/3rd_Party/pgplot`. Awaiting a decision.
- `.profile` installs node as `darwin-x64` on Apple Silicon (only matters if the
  3rd_Party node is installed; it isn't on this Mac).

## Risks or Blockers
- Every other install needs `make -f .gbpEnv/Makefile update` once this is on its
  branch. That moves an old plain `.profile` / `.zshenv` to `*.local` and runs the
  Migrations; act on what they print (Machine settings, cargo/juliaup lines, juliaup's
  `modifypath`). Clusters lose their hostname-based queue type until they set it.
- `.shrc` must hold only what works in both bash and zsh.

## Notes
- Keep this file short and practical.
- Link long-lived technical decisions in `docs/adr/`.
- After an intended change to the login environment, review the diff from
  `test_startup_env.sh`, then re-run `make -f .test/Makefile env-baseline`.
