# HANDOFF

Use this file as the canonical handoff between sessions.

## Current Focus
- [ ] Content audit of the startup files: the "Next audit" list below.

## Status
- Branch: `terminal-5` (not pushed; the PR to `master` waits until the audit is done)
- Last verified: 2026-12-08; suite green on macOS, Ubuntu 24.04, Rocky 9
- Owner: gbpoole

## Recently Completed
- Shell startup split into Environment file, Interactive files and Login actions
  (ADR 0003, merged from `startup-split`). Decisions worth knowing:
  - The `.zshenv` fallback loads `.profile` only in non-login zsh that is interactive or
    has `$SSH_CONNECTION`; other scripts get nothing, so it never overrides their caller.
  - `GBPENV_DEBUG=1`: bash reports failing startup commands; zsh can't (it ignores
    `ZERR` in startup files), so it traces startup instead.
  - tmux attaches only in interactive *login* shells off macOS, so the bash
    shared-account entry (`bash --rcfile .bashrc`) no longer attaches.
  - Shells still `pyenv activate` the default env (for `VIRTUAL_ENV`); creating it is
    `make pyenv-default` in `3rd_Party`, which also holds the Python version.
  - Slurm job scripts (`gbp_run.make_script`) source `.profile`, not `.bashrc`.

## Next audit (content, not placement)
- `~/miniconda3` has paths for user `gpoole` baked in (`CONDA_EXE` etc.); conda is
  really off now, so decide whether to remove or reinstall it.
- The conda block's `mkdir` created `packages/bin/bin/anaconda` inside the repo.
- `.zshrc` forces `TERM=xterm-256color` outside tmux.
- `.profile` sets `LC_ALL`, overriding every other locale variable; and
  `LANG=C.UTF-8` while every `LC_*` is `en_AU.UTF-8`.
- Stale macOS paths in `.profile`: mysql 5.7.19 Cellar, Intel `/usr/local` LLVM/TeX/Homebrew entries.
- Login environment exports a variable literally named `export`.
- `.shrc` exports environment (`GREP_COLOR`, `GBP_CAT`, `GBP_PAGER`, `RUNZ`) that
  belongs in `.profile`, defines `grep` twice, and has macOS-only aliases unguarded.
- `.profile`'s host detection sets `GBP_QUEUE_TYPE` unconditionally, overriding an inherited value.
- `.profile` assumes a full PATH: with a minimal one, `uname`/`grep`/`hostname` are
  missing and an empty `GBP_OS` breaks the unquoted `[ $GBP_OS = ... ]` tests.

## Risks or Blockers
- Every other install needs `make -f .gbpEnv/Makefile bash.reinstall zsh.reinstall`,
  which moves an old plain `~/.profile` / `~/.zshenv` to `*.local`; then check those
  for lines `.profile` now covers (cargo, juliaup) and run `juliaup config modifypath false`.
- `.shrc` must hold only what works in both bash and zsh.

## Notes
- Keep this file short and practical.
- Link long-lived technical decisions in `docs/adr/`.
- After an intended change to the login environment, review the diff from
  `test_startup_env.sh`, then re-run `make -f .test/Makefile env-baseline`.
