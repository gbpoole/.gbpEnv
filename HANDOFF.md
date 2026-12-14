# HANDOFF

Use this file as the canonical handoff between sessions.

## Current Focus
- [x] `terminal-5`: startup split, content audit, startup time (PR #1, merged).
- [x] Phase 1 of `plugins-and-maintenance`: Zsh plugins as pinned submodules
  (ADR 0005), fzf-tab, generated make help, the Login report, `gbpenv`.
- [x] Its PR (#2), merged into `master`.
- [x] Phase 2: gbpPrompt rebuilt on current Pure.
- [x] Pure is now the plugin (pinned to upstream); gbpPrompt is `.zsh-config/gbpPrompt.zsh`.
- [x] Dependencies (ADR 0006, `docs/dependencies.md`).
- [x] `gbpenv` UX (grilled): Commands from one table, help, menu, completion, `cd`, `config`,
  quiet `update`/`deps install`; `fix` offers Migration notices' own fixes.
- [x] Both in PR #3 (branch `dependencies`), merged into `master`.
- [x] tmux audit and rework (grilled; ADR 0007), with the status line: PR #4, merged.
- [x] tmux reload notice on the status line: PR #5, merged.
- [x] Editor audit and plan (grilled 2026-12-13; ADR 0008; GLOSSARY "Editing").
- [ ] Editor PR 1: re-sync with upstream kickstart, fixes, plugin changes: fork PR #1,
  gbpEnv PR #6 (open as of 2026-12-14).  Fork branch `resync-vim-pack` (38be674, f5eb055);
  gbpEnv branch `nvim-audit`: tree-sitter (release build, >= 0.26.1, which treesitter `main`
  needs) and node are now Core; Neovim 0.13.0 is the Pin and the minimum (this Mac
  upgraded through Homebrew); a Migration offers to remove packer's and lazy's plugins
  (removed on this Mac).  packer's plugins load into every Neovim (pack/*/start) and
  break treesitter, so other machines must take that fix before using the new config.
  tree-sitter's release build needs glibc 2.39, so on Rocky 9 and older clusters its
  target builds it with cargo (installing Rust if needed; an old cargo, like 1.67, is
  too old for it); `gbpenv deps` now says "fails" for a Dependency whose `--version` fails.
  Linux tests (with deps) pass on Ubuntu 24.04 and Rocky 9.
  Differences from the plan: nvim-treesitter-textobjects stays, for its queries only (mini.ai
  needs them); flash moved to `<leader>j`/`J`; the format-on-save toggle is `<leader>tf`.
- [ ] tmux pane borders whole with two panes (`pane-border-indicators off`): PR #7.
- [ ] Editor PR 2: Agents (in progress; branches `agents` in the fork, from
  `resync-vim-pack`, and `editor-agents` here, from `nvim-audit`: rebase both once PR 1
  is merged).  claudecode.nvim (provider none) on `<leader>ac…`; opencode.nvim pinned to
  its v1 releases on `<leader>ao…`, because Homebrew's opencode is 1.19.6 (v1 serves the
  Editor only as `opencode --port`; move both to v2 together, then plain `opencode`).
  Reload on change in `lua/custom/reload.lua`; `:Review` opens diffview.  tmux: `C`
  `claude --ide`, `O` `opencode --port`, `E` `tmux-editor.sh` (toggles Agent and Editor; opens the Editor as a
  full-height right column at 60%, `main-vertical-mirrored`, the other panes stacked
  on the left; no layout restore when it closes, by choice; zoom on small screens); sessionist's new-session
  prompt moved from `C` to `N` (the sessionizer on `f` stays).  `autowrite` dropped: it
  would write, so accept, Claude's proposal buffer.
- [ ] Editor PR 3: cleanup, `:h gbp`, `test_nvim.sh`.

## Editor plan (agreed 2026-12-13)
Audit findings: treesitter was effectively off (opts passed to `master`'s argless setup;
textobjects on `main`); deprecated `sign_define`, `jump.float`, gitsigns calls; only
lua_ls/stylua; no handling of files changed on disk; legacy `.vim/` (coc, ale) still in
the repo; no tests.  How you work: the Agent is the main tool, and the Editor is spun out
beside it for Review (GLOSSARY: Editor, Agent, Agent connection, Review, Edit approval).
- PR 1 (fork, then pointer here):
  - **Upstream and versions:** rebase onto upstream kickstart (`vim.pack`, numbered
    sections, treesitter `main`), re-apply the six changes inside `init.lua`.  Neovim
    0.13 is the minimum and the 3rd_Party Pin; `tree-sitter` and node become Core.
  - **Plugins:**
    - Add vimtex (Skim on macOS), oil.nvim (replaces neo-tree, on `\`), grug-far,
      render-markdown (Markdown only), and diffview-plus (check the fork first; the
      fallback is fugitive + `:DiffTool`).
    - Drop lazy.nvim, nvim-lastplace (an autocmd replaces it), mbbill/undotree (the
      built-in `:Undotree`, still on `<leader>U`), noice, wilder, `disabled/`, and
      treesitter-textobjects (mini.ai treesitter specs replace it).
    - Keep Telescope; mini.nvim moves to `nvim-mini/`.
  - **Languages:** basedpyright, ruff, clangd, clang-format, fortls, texlab, bashls,
    shfmt, marksman, lua_ls and stylua, skipped silently when their runtime is missing.
    Format on save for Lua and Python only.
  - **Keymaps:** drop the `.`/`;` treesitter maps (use 0.12's selection); which-key groups
    for `<leader>c`, `<leader>x` and `<leader>a`; flash's `<leader>sj`/`sJ` out of Search;
    no arrow-key errors; a `desc` on every map.
  - **Options:** defer `clipboard`; signs via `vim.diagnostic.config`.
  - **Idiom:** a 0.12/0.13 built-in, then a mini module, then a plugin.
- PR 2:
  - Reload files changed on disk: `checktime` on FocusGained, BufEnter, CursorHold and
    TermLeave, plus about every 2 s while unfocused, with a notification.
  - claudecode.nvim (`provider="none"`) on `<leader>ac…`; `nickjvandyke/opencode.nvim`
    (no `--port`) on `<leader>ao…`.
  - tmux: `prefix C`/`prefix O` open a new window running that Agent in the current
    directory; `prefix E` focuses the Editor pane, or splits one opened on the Review.
- PR 3: retire `packages/vim/.vim`; a Migration with `notice_fix` for
  `~/.local/share/nvim/lazy`, the packer folder and `.vim/plugged`; `doc/gbp.txt`
  (`:h gbp`), opening with the Agent-first loop and then the keys by task; `test_nvim.sh`
  (silent start, treesitter attaches, no checkhealth errors from the config, every leader
  map has a `desc`), also in tests-linux.
- Follow-up: the live `~/.config/opencode/opencode.json` replaced the stowed link; move
  its machine-specific MCP server out of the repo and restow.

## Status
- Branch: `nvim-audit` (planning docs); `master` had PRs #1 and #2 merged 2026-12-10, #3 on 2026-12-11, #4 and #5 on 2026-12-12
- Last verified: 2026-12-12: suite green on macOS after PR #5; Ubuntu 24.04 and Rocky 9
  green for PR #4 (PR #5 changed nothing Linux-specific); tests-linux-deps green as of
  2026-12-10
- Owner: gbpoole

## Recently Completed
- tmux (audited, then agreed in a grilling round):
  - Plugins are submodules in `packages/tmux/.tmux-plugins` (vim-tmux-navigator,
    tmux-sessionist), run by `.tmux.conf`; tpm is gone, as a Dependency too (ADR 0007).
    sensible/yank/better-mouse-mode/vim-tmux/prefix-highlight dropped, what we used of
    them written into `.tmux.conf`.  Migration offers to remove `~/.tmux/plugins`.
  - Copying is OSC 52 (`set-clipboard on`), so remote copies reach the local clipboard;
    pbcopy too on macOS; xclip is no longer a Dependency.  The broken
    `@osx-clipboard`/reattach-to-user-namespace block (an error at every start) is gone.
  - `.tmux.conf` finds its files from its own directory (`@gbp_home`), and
    `gbp_tmux_attach` (now `new-session -A`) and the sessionizer pass `-f` where
    `GBP_HOME` isn't `$HOME`.  `display-popup` doesn't expand formats, so its binding is
    made through `run-shell`.
  - Look: `gbp_palette_tmux` and `gbp_palette_ghostty`, written by `gbpenv make
    palette-files` to `.tmux-theme.conf` and the new `ghostty` Package's
    `~/.config/ghostty/gbpenv-colours` (Ghostty's own config, outside the repo, includes
    it with `config-file`), so tmux's selected pane and Ghostty's windows share the
    `background` role (sumiInk0, to be tuned).  Unselected panes and their borders in
    `inactive`; borders heavy, in `border`, and the prompt's rule quieter
    (`prompt_rule`), so a pane's edge can't be mistaken for the line between prompts.
    New roles: background, text, surface, selection, inactive, border, prompt_rule.
  - Sessionizer rewritten (~170 lines, bash 3.2): sessions, then projects from the
    `GBP_TMUX_SESSIONIZER_PATHS` Option (this machine's paths moved to its
    `.gbpenv-config.local`), in a popup; goes back to a directory's session rather than
    making `name_1`.  `test_tmux.sh` covers it and loads `.tmux.conf` in its own server.
  - Status line (grilled): its own `bar` role (waveBlue1), apart from both kinds of pane,
    holding the windows (the current one a block in `background`).  Each end steps
    straight up to `bar_raised` (waveBlue2), then, with a Powerline arrow pointing out
    (UTF-8 clients only; they need a Nerd Font), to `accent`.  Left: user@host on
    `accent` (orange while the prefix is down), the session on `bar_raised`.  Right: the
    gbpEnv item on `bar_raised`, the time on `accent`.  Narrow clients drop user@host
    below 100 columns, the date below 80.  The gbpEnv item (`bin/scripts/tmux-gbpenv.sh
    status`, every status-interval, read-only, never starts the update check) is
    `gbpEnv ✓`, or `gbpEnv ✗` (bold, red cross) when the Login report has anything; a
    click on it or `<prefix> e` runs `gbpenv fix` in a popup.
  - `<prefix> R`'s "Reloaded the tmux config" is a notice (`@gbp_notice`, cleared after
    6 s), bold in the new `notice` role (carpYellow), on the bar before the gbpEnv item,
    not a tmux message: tmux's message area covers the line's start, and narrowing it
    (3.8's `message-style` width/align) would narrow its prompts too, which share it.
- `gbpenv` UX (agreed in a grilling round; GLOSSARY "Command"):
  - One table of Commands (`status update fix deps cd config package plugin test migrate
    make help`) drives help (grouped, on the Palette), `-h` on each, the menu, completion
    and errors.  Unknown words fail with a "did you mean" instead of reaching make;
    plumbing is `gbpenv make <target>` (`gbpenv help make` lists them).  `gbpenv install
    <pkg>` is now `gbpenv package install <pkg>`; the Login report's submodule fixes use
    `gbpenv make submodules-init`.
  - Menu: fzf (0.35 or later, now its minimum) in a bordered, grouped, aligned list with a
    preview of each Command's help, then second pickers (multi-select for Packages, tests,
    Dependencies); it echoes the command it runs.  Newer fzf options (gutter, ghost,
    footer, adaptive height) only where `fzf --help` lists them.  Numbered list otherwise.
  - Completion: `gbpenv __complete`, used by zsh's `_gbpenv` and `.bashrc`.
  - `gbpenv cd [<place>]` prints a path; the Shared function `gbpenv` does the `cd` at an
    interactive prompt only (bash scripts inherit it, so `$(gbpenv cd)` must still print).
  - `status` starts with the install's branch, commit, upstream state and last
    update/migrate (`make migrate` now records `last-migrate`).  `config` lists the
    Options with value and source (local, inherited, default); `config edit`.
  - `update` and `deps install` summarise, with logs in `.cache/gbpenv/logs`; `-v`
    streams (and `fix -v` passes it on).
- `gbpenv fix` never cleared Migration notices (its fix re-ran `migrate`, which by rule
  deletes nothing, so printed them again).  Steps now attach a command with `notice_fix`
  (a `  fix:` line under the notice); `fix` lists each notice, offers its command
  (default no), then re-runs the Migrations.  The antidote, zsh-async, gbpPrompt,
  juliaup and node notices have fixes.
- Dependencies (asked for: required/optional inventory, 3rd_Party targets, status checks):
  - `bin/lib/deps.sh` lists every one in four tiers (Required, Core, Optional, Research)
    with a probe, minimum version and make target; `docs/dependencies.md` describes them;
    `test_dependencies.sh` keeps the two and the targets in step.
  - `gbpenv deps` lists them and records versions; `gbpenv deps install [--force] [names]`
    installs the wanted ones missing or too old (skips any already there, e.g. Homebrew's).
    `make init` runs it (`deps-install`) unless `GBP_DEPS_INSTALL=false`;
    `GBP_DEPS_WANTED` adds Optional/Research ones per machine.
  - Login report: `deps` (installable, fix `gbpenv deps install ...`) and `deps_manual`.
  - 3rd_Party Makefile rewritten: pinned release builds (nvim, rg, fd, bat, uv; musl on
    Linux), fzf/tpm/pyenv at tags, tmux from source with its own libevent and ncurses;
    LSP, ag, libgit2, libsixel, openssl targets gone; poetry fixed, uv added; generated help.
  - Fixes: `cat` fell back to nothing when bat's theme cache was stale (gbp_cat/gbp_pager
    now fall back to cat); `ls` colour via `gls` on Apple Silicon; git's `core.editor`
    dropped (uses `$EDITOR`, now nvim first); tmux copies with pbcopy on macOS; tmux no
    longer clones tpm itself; Node.js on PATH from `3rd_Party/node` (Migration notice).
- Homebrew (grilled): not on Linux (no root, glibc, inode quotas on clusters; numbers in
  ADR 0006). On macOS `gbpenv deps install` uses `brew` where a Dependency has a formula
  (new column in deps.sh), and Homebrew comes before 3rd_Party on every search path (end
  of `.profile`; `test_startup_env.sh` checks). Update check lists newer releases of the
  pinned versions (`UPSTREAM-` lines, `make upstreams`; `deps_upstream` check).
  `GBP_DEPS_UNWANTED` leaves Core ones out; `gbpenv deps` shows inode counts.
- gbpPrompt folded into gbpEnv (ADR 0005 Update): Pure 1.28.5 is the plugin submodule,
  `.zsh-config/gbpPrompt.zsh` applies the look (from `scripts/prompt.zsh`), `plugins.zsh`
  keeps `PS4` across plugins; Migration notice for the old `plugins/gbpPrompt` checkout.
  `gbpoole/gbpPrompt` archived; the fork `gbpoole/pure` kept for fixes Pure hasn't taken.
- The prompt's look (grilled), on the Palette: gbpPrompt in Kanagawa colours with a rule
  above each prompt; the right-hand `vcs_info` prompt gone (~50 ms per line); plain
  venvs shown; global pyenv dimmed; plain `⇣⇡`; `PS4` left alone; bash's prompt and
  fzf on the Palette too.
- The Login report's look (grilled): drawn between rules in the Palette's colours
  (Kanagawa wave; `docs/palette.md`, GLOSSARY "Palette"), items marked by urgency, fix
  times learned from each fix's runs, messages naming `gbpenv` commands.
- Phase 2, gbpPrompt (agreed in a grilling round):
  - gbpPrompt was Pure plus `gbpPrompt.zsh` (same look: segments, colours, icons,
    presymbol). The zsh-async plugin is gone (Migration notice for its checkout).
  - `async.zsh` fix: `zpty -t` in Zsh <= 5.9 reads a character ahead, losing a waiting
    result; since Pure 1.28 that also reported the worker broken at most prompts (git
    info flickered, dirty marker never came). Jobs are now sent with `zpty -w` alone.
    Pure took the fix (sindresorhus/pure#731, Pure 1.28.5).
  - pyenv version read from the version files in zsh, not by running pyenv; per-prompt
    work ~24 ms -> under 1 ms; set up once; autosuggestions bind once (~9 ms).
  - `test_prompt.sh` drives a real interactive shell through zpty
    (`.test/lib/prompt_session.zsh`).
- Phase 1 of `plugins-and-maintenance` (agreed in a grilling session; terms in
  GLOSSARY: Cold start, Login report, Zsh plugin, Pin):
  - Zsh plugins are submodules in `.zsh-config/plugins`, loaded in `plugins-list`
    order; antidote, `k`, `zsh-fzy`, the `fzy` and `antibody` builds are gone; startup
    downloads nothing; without Pure there's a plain prompt. `make update` moves
    submodules to the pulled Pins.
  - fzf-tab, with `compinit` run at the list's `compinit` line (moved from `.zshrc`).
  - `make help` is generated from `#> usage | description` lines.
  - The Login report (`bin/lib/gbpenv-checks.sh`), its records in `.cache/gbpenv`, a
    daily background update check, five new Options.
  - `gbpenv` (status, fix, menu, make targets); `gbp_user_validate` returns 0 for yes
    (in bash it used to go ahead even after 'n').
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
- tmux look, to tune by eye: `background` (sumiInk0, shared with Ghostty) was "try this for
  now"; whether the current window's block in `background` stays (the alternative is
  plain text on the bar); whether the `✗` item is eye-catching enough.
- The prompt itself, if you want more: `.python-version` prefixes (e.g. `3.12`) show as
  written, not resolved; vi command mode is only coloured, not checked by a test.

## Later
- tmux's own messages (errors, plugins' `display-message`) still cover the status line's
  start; only gbpEnv's notices use `@gbp_notice`.  Two reloads within 6 s: the first's
  timer clears the second's notice early.
- tmux plugins' Pins have no make target or update check, as the Zsh plugins' do (ADR
  0007); move them with `git -C <submodule> pull` and a commit.
- Ubuntu's `/etc/zsh/zshrc` runs its own `compinit` before ours (a second full
  run); `skip_global_compinit=1` in `.zshenv` would stop it.
- `add2path` resolves symlinks, so `PATH` holds versioned Homebrew Cellar paths (e.g.
  llvm) that go stale in open shells after a `brew upgrade`.
- `plugins-list`'s header comment names plugins; `zsh-plugin-remove` leaves it stale.
- A fresh login still spends ~250 ms on one `pyenv sh-activate` (accepted for now;
  could set `VIRTUAL_ENV` directly in the simple case).
- Shared-account completeness: cargo/rustup, luarocks and vim plugins still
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
- `gbpenv install <pkg>` is now `gbpenv package install <pkg>`, and make targets need
  `gbpenv make`. zsh may not complete `gbpenv` on an install until its next full
  `compinit` (daily), or at once after removing `$GBP_HOME/.zcompdump`.
- A running tmux server keeps the old config until `<prefix> R` (or a new server); its
  old status bar file is gone after `gbpenv update`, so reload once there (twice to see
  the new reload notice: the first press runs the old binding).  The status line's arrows
  need a Nerd Font in the terminal; elsewhere they show as boxes (UTF-8) or spaces.
- An install that pulls this branch by hand, not with `make update`, has no Zsh
  plugins until `gbpenv fix` (or `gbpenv make submodules-init`) clones them; meanwhile the
  plain prompt stands in and the Login report says so. Until an install's first
  `make update` on this branch, the report also says there's no record of one.

## Notes
- Keep this file short and practical.
- Link long-lived technical decisions in `docs/adr/`.
- After an intended change to the login environment, review the diff from
  `test_startup_env.sh`, then re-run `make -f .test/Makefile env-baseline`.
