# HANDOFF

Use this file as the canonical handoff between sessions.

## Current Focus
- [ ] Restructure shell startup into Environment and Interactive files (ADR 0003).

## Status
- Branch: `startup-split` (from `terminal-5`)
- Last verified: 2026-12-07, steps 1–3 done; suite green on macOS, Ubuntu 24.04, Rocky 9
- Owner: gbpoole

## Completed This Session
- Startup-file audit planned; decisions recorded in `docs/adr/0003-split-startup-into-environment-and-interactive-files.md`.
- Added Environment file / Interactive file / Login action to `GLOSSARY.md`.

## Next Actions
One commit per step; tests green after each (`make -f .test/Makefile tests` from `$GBP_HOME`).

1. ~~Characterization tests~~ (done: `.test/tests/test_startup_env.sh`). Each later
   step removes the `pending` prefix from the assertions it makes true, and
   re-runs `make -f .test/Makefile env-baseline` after reviewing any intended
   change to the login environment.
2. ~~`GBP_HOME` resolution and tracked minimal `.zshenv`~~ (done). The `.zshenv` half of
   step 9 came with it: `LOCAL_FILES_<pkg>` in the Makefile.
3. ~~Make environment setup idempotent~~ (done: `add2path -v VAR`; all prepends forced;
   bash's juliaup block replaced early, since it reordered PATH; zsh's is left for step 6).
4. Create `.profile` from the environment parts of `.bashrc` and all of `.bashrc.system`;
   add `.zprofile`; `GBP_ENV_LOADED` fallback in `.bashrc` (before the non-interactive
   return), `.zshrc`, and `.zshenv` (non-login shells only).  Replace `GBPENV_TEST` with
   an opt-in `GBPENV_DEBUG` that reports each failing startup command (bash ERR trap,
   zsh `TRAPZERR`) and carries on, removed again when startup ends.
5. Create `.shrc` from `.alias.bash`; split `.bashrc` / `.zshrc` (zsh stops sourcing `.bashrc`).
6. Per-tool split (pyenv, fzf, completions, juliaup, cargo, luarocks, Perl, node, Homebrew);
   remove juliaup-managed blocks.
7. Move tmux auto-attach to `.zlogin` and the end of `.bash_profile`.
8. `pyenv-default` Makefile target; remove the bootstrap from startup.
9. Add `.profile` to the Makefile's `LOCAL_FILES_bash` (`.zshenv` is already handled).
10. Docs: ADR 0003 → Accepted, CLAUDE.md "Shell startup architecture", README
    shared-account commands (bash and `ZDOTDIR=$PWD exec zsh -l`).
11. `make -f .test/Makefile tests-linux`.

## Deferred to the next audit (content, not placement)
- `~/miniconda3` has paths for user `gpoole` baked in (`CONDA_EXE` etc.); conda is now
  really off (`GBP_USE_CONDA` check fixed in step 3), so decide whether to remove or reinstall it.
- The conda block's `mkdir` created `packages/bin/bin/anaconda` inside the repo.
- `.zshrc` forces `TERM=xterm-256color` outside tmux.
- `.bashrc.system` sets `LC_ALL`, overriding every other locale variable.
- Stale macOS paths: mysql 5.7.19 Cellar, Intel `/usr/local` LLVM/TeX/Homebrew entries.
- Duplicated setup: cargo env (4 places), fzf (twice in zsh), Homebrew and
  `3rd_Party` / `my_code` bin dirs (twice each). Most disappear with steps 4–6.
- Login environment exports a variable literally named `export`.
- `LANG=C.UTF-8` while every `LC_*` is `en_AU.UTF-8`.

## Risks or Blockers
- Every existing install needs the step 9 migration before restowing.
- `.shrc` must stay valid in bash, zsh and POSIX sh.

## Notes
- Keep this file short and practical.
- Link long-lived technical decisions in `docs/adr/`.
