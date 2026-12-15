# HANDOFF

Use this file as the canonical handoff between sessions: what's in progress,
what's next, and what to watch.  What's done lives in git, the PRs, the ADRs
(`docs/adr/`) and CLAUDE.md, not here.

## Current Focus
- Nothing in progress.

## Status
- Branch: `master`
- Last verified: 2026-12-15: macOS suite and `tests-linux` green (Ubuntu 24.04, Rocky 9);
  `tests-linux-deps` (with `test_nvim.sh`) last green 2026-12-14
- Owner: gbpoole

## Recently Completed
One line each; the details are in the PRs and ADRs.
- Shell startup split (ADR 0003); Options and Machine settings (ADR 0004).
- Zsh plugins as submodules (ADR 0005); gbpPrompt on Pure; the Login report; `gbpenv`.
- Dependencies in tiers, Homebrew on macOS only (ADR 0006); `gbpenv deps` checks and
  upgrades the copy a shell runs (#9); release builds checked against SHA-256 hashes
  (#16, #17: `make checksums` after a version bump).
- tmux reworked, plugins as submodules (ADR 0007; `make tmux-plugins-update` moves their
  Pins); the pane mode (`prefix P`) and the key list (`prefix ?`) (#13).
- The Editor (ADR 0008, `:help gbp`): vim.pack, Agents (Claude Code, opencode) in tmux
  beside it (`prefix C`/`O`/`E`), the Review, `test_nvim.sh` (gbpEnv #6-#13, fork #1-#4).
- opencode's config: shared settings in `gbpenv.json` via `OPENCODE_CONFIG`;
  `opencode.json` is each machine's own (#15).
- Security audit (2026-12-14): repos public, history kept (what leaked is dead); secret
  scanning, push protection and `master` protection on both repos; `test_no_secrets.sh`;
  csh's host details gone (#16).
- Shell start time (2026-12-14): `gbp_pyenv_hook` activates an ordinary virtualenv
  itself, without `pyenv sh-activate` (~280 ms); a fresh login went from ~520 ms to
  ~150 ms (zsh) and ~135 ms (bash); a shell inheriting a login's environment starts in
  ~105 ms (zsh) or ~60 ms (bash).
- HANDOFF tidied (2026-12-14): Ubuntu's second `compinit` skipped; Homebrew's `opt/`
  paths kept unresolved on `PATH`; `CARGO_HOME`/`RUSTUP_HOME` under `$GBP_HOME`.
- OzSTAR brought up to date (2026-12-15), fixing what it showed: Stow found in
  `3rd_Party/bin` with any make, and built from GNU's tarball, checked (#23); zsh
  downloaded from SourceForge (#23); `update` relinks the Packages if a step fails (#24);
  gbpPrompt's `zle-line-finish` hook removed, which set autosuggestions recursing on zsh
  5.8 (#25; `test_prompt.sh` now checks the terminal for errors); tmux 3.5 or later (#26).

## Next Actions
- On each other machine: `gbpenv update`, then `gbpenv fix` (packer's plugins, which
  break treesitter, and other leftovers); the first Neovim start installs plugins,
  parsers and tools (minutes).  On older clusters tree-sitter builds with cargo, and an
  old Rust needs `rustup update` first.
- On OzSTAR: `GBP_QUEUE_TYPE=SLURM` in `.gbpenv-config.local`, if not done yet; tree-sitter
  needs `rustup update stable` (rustc 1.81 there; its cargo build needs 1.90), then
  `gbpenv deps install tree-sitter`.  Its login shell stays `/bin/zsh` 5.8 (fine since #25).
- This Mac, after moving the home directory between accounts with Time Machine: the
  stale links are fixed (2026-12-14; the live ones now relative, so they name no
  account).  Left: Dropbox's updater launch agent still names the old home (Dropbox
  rewrites it), and Claude Code's environment holds conda variables for the old home's
  miniconda (start it from a fresh shell).  `Projects/budget` and `Projects/hpcd` name
  removed pyenv envs: `pyenv virtualenv <version> <name>` if they're needed.
- Usernames: name no account in code; use `$HOME`, `$GBP_HOME`, `$USER` (the leak test
  already fails on `/Users/<name>` and `/home/<name>` paths in tracked files).
- When Homebrew's opencode reaches v2: move opencode.nvim off its v1 pin, and plain
  `opencode` (not `--port`) in `tmux-agent.sh` and `agents.lua`.

## Later
Decided, so not to reopen without a reason:
- zsh's remaining ~105 ms (`ZSH_PROFILE_MODE=1 zsh -ic exit` reports it): loading the
  plugins ~37 ms (syntax highlighting ~6), Pure's setup ~14, the Palette's hex
  conversions ~7 (23 calls to `gbp_palette_hex`), compinit ~3, fzf-tab ~3.  Each is a
  few ms; not worth more work unless it grows.
- luarocks' tree and Neovim's data stay under `$HOME` on a shared account: both tools fix
  those places, and moving Neovim's means `XDG_DATA_HOME`, which moves every XDG tool's.
- tmux's own messages cover the start of the status line, and two reloads within 6 s
  clear the second notice early: minor, left as they are.
- tmux inside tmux (e.g. OzSTAR's in a local pane): `C-s C-s` sends the prefix to the
  inner one.  A toggle key that switches the outer tmux off was offered and declined.

## Risks or Blockers
- A running tmux server keeps old bindings until `<prefix> R` or a new server.
- The full suite, online, downloads the release builds (~200 MB) to check their hashes.
- tmux isn't in the Linux test images, and csh has no tests.

## Notes
- Keep this file short and practical.
- Link long-lived technical decisions in `docs/adr/`.
- After an intended change to the login environment, review the diff from
  `test_startup_env.sh`, then re-run `make -f .test/Makefile env-baseline`.
