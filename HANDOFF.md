# HANDOFF

Use this file as the canonical handoff between sessions.

## Current Focus
- [x] Restructure shell startup into Environment and Interactive files (ADR 0003).
- [ ] Next: the content audit in "Deferred to the next audit" below.

## Status
- Branch: `startup-split` (from `terminal-5`)
- Last verified: 2026-12-08, all 11 steps done; suite green on macOS, Ubuntu 24.04, Rocky 9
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
4. ~~Create `.profile`; add `.zprofile`; `GBP_ENV_LOADED` fallbacks; `GBPENV_DEBUG`~~
   (done). `.bashrc.system` merged into `.profile`. The `.zshenv` fallback covers
   only non-login shells that are interactive or remote commands, so other scripts
   aren't touched; `.zshrc` keeps its own for when it's sourced by hand. zsh ignores `ZERR` in startup files, so its
   `GBPENV_DEBUG` traces (`xtrace`) instead of reporting failures.
   Step 5 must keep the `.bashrc` fallback and the debug trap ahead of the
   non-interactive early return.
5. ~~Create `.shrc` from `.alias.bash`; split `.bashrc` / `.zshrc`~~ (done). `pyenv init`
   stays in `.shrc`.
   Slurm job scripts (`gbp_run.make_script`) now source `.profile`, not `.bashrc`.
6. ~~Per-tool split~~ (done). Most of it came with step 4; this step removed the
   juliaup block from `.zshrc`, the second fzf load (`z-custom.zsh`), and duplicate
   Homebrew prepends; fzf's bin dir moved to `.profile`; the 3rd_Party Makefile
   installs fzf and rustup without editing rc files.
   On this Mac, `~/.profile.local` / `~/.zshenv.local` (only cargo and juliaup lines)
   were removed and `juliaup config modifypath false` set; bash and zsh now have
   identical login PATHs.
7. ~~Move tmux auto-attach to `.zlogin` and the end of `.bash_profile`~~ (done: the
   `gbp_tmux_attach` Shared function). Only interactive *login* shells attach now, so
   the bash shared-account entry (`bash --rcfile .bashrc`) no longer does.
8. ~~`pyenv-default` Makefile target; remove the bootstrap from startup~~ (done: in the
   3rd_Party Makefile, which now holds the Python version; shells still activate the env).
9. ~~Add `.profile` to the Makefile's `LOCAL_FILES_bash`~~ (done in step 4).
10. ~~Docs: ADR 0003 → Accepted, CLAUDE.md "Shell startup architecture", README~~ (done).
11. ~~`make -f .test/Makefile tests-linux`~~ (done; green after every step).

## Deferred to the next audit (content, not placement)
- `~/miniconda3` has paths for user `gpoole` baked in (`CONDA_EXE` etc.); conda is now
  really off (`GBP_USE_CONDA` check fixed in step 3), so decide whether to remove or reinstall it.
- The conda block's `mkdir` created `packages/bin/bin/anaconda` inside the repo.
- `.zshrc` forces `TERM=xterm-256color` outside tmux.
- `.bashrc.system` sets `LC_ALL`, overriding every other locale variable.
- Stale macOS paths: mysql 5.7.19 Cellar, Intel `/usr/local` LLVM/TeX/Homebrew entries.
- Login environment exports a variable literally named `export`.
- `LANG=C.UTF-8` while every `LC_*` is `en_AU.UTF-8`.
- `.shrc` exports environment (`GREP_COLOR`, `GBP_CAT`, `GBP_PAGER`, `RUNZ`) that
  belongs in `.profile`, defines `grep` twice, and has macOS-only aliases unguarded.
- `.profile`'s host detection sets `GBP_QUEUE_TYPE` unconditionally, overriding an inherited value.
- `.profile` assumes a full PATH: with a minimal one, `uname`/`grep`/`hostname` are
  missing and an empty `GBP_OS` breaks the unquoted `[ $GBP_OS = ... ]` tests.

## Risks or Blockers
- Every existing install needs the `*.local` migration (`bash.reinstall` / `zsh.reinstall` do it).
- `.shrc` must hold only what works in both bash and zsh.

## Notes
- Keep this file short and practical.
- Link long-lived technical decisions in `docs/adr/`.
