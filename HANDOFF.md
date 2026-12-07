# HANDOFF

Use this file as the canonical handoff between sessions.

## Current Focus
- [ ] Content audit of the startup files, planned below (decisions in ADR 0004).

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

## Next Actions
One commit per step; macOS and Linux suites green after each.

1. Small content fixes:
   - Locale: export only `LANG` (en_AU.UTF-8 where installed, else C.UTF-8); unset
     `LC_ALL` and the individual `LC_*`.
   - `TERM`: drop the `.zshrc` override; in `.shrc`, fall back to `xterm-256color`
     only when `infocmp "$TERM"` fails.
   - Quote the `[ $GBP_OS = ... ]` / `[ -n $GBP_HOSTNAME ]` tests in `.profile`.
   - Remove dead macOS paths (mysql 5.7.19, `/usr/local/opt/llvm`, texlive x86_64,
     MacGPG2, `/opt/X11`, modules-tcl, runz) and the g2 / sstar host entries and aliases.
   - `.shrc`: `GREP_COLORS='mt=0;33'` in `.profile` instead of `GREP_COLOR`; one
     `grep`/`egrep`/`G` definition using `grep -E`; `GBP_CAT`/`GBP_PAGER` not
     exported; macOS-only aliases inside the `GBP_OS = Mac` guard.
2. Machine settings (ADR 0004): tracked `packages/bash/.gbpenv-config` catalogue;
   `.profile` sources `${GBP_HOME}/.gbpenv-config.local` then the catalogue, first;
   hostname table replaced by `GBP_QUEUE_TYPE`, `GBP_CUDA_ENABLED`, `GBP_CONDA_PATH`.
3. conda as an Option: `GBP_USE_CONDA` in the catalogue; `.shrc` sources `conda.sh`
   and runs `conda.load default` when on; drop the tox wrapper generator; `conda.load`
   just activates; remove `packages/bin/bin/anaconda`. Tests for off / on.
4. `${GBP_HOME}` everywhere gbpEnv owns the path: 3rd_Party `cmake` prefixes,
   `HISTFILE`, `tmux-sessionizer.conf`, `.tmux.conf` reload / sessionizer / TPM.
   Delete `~/.poetry/bin`, the zsh `update` function, the vimrc miniconda comment.
   Keep `~` (with a comment why) in `.ssh/config`, luarocks, the vimrc plugin bootstrap.
5. `migrate` Makefile target, run by `init` and `update`: create a header-only
   `.gbpenv-config.local`; notice for cargo/juliaup lines left in `*.local`; notice
   for Options a cluster install used to get from its hostname. `update` pulls the
   current branch's upstream, not `master`.
6. Test: fail when `packages/` has untracked files or empty directories (machine
   content written through a folded Stow link).
7. Docs: CLAUDE.md (Options, Machine settings vs Local additions, `${GBP_HOME}` rule,
   `migrate`), README, ADR 0004 → Accepted.

## Later
- Shared-account completeness: cargo/rustup, luarocks, TPM and vim plugins still
  install under `$HOME` when `GBP_HOME` differs.
- Delete `~/miniconda3` and `~/.condarc` on this Mac if conda isn't needed here.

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
