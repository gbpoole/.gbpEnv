# HANDOFF

Use this file as the canonical handoff between sessions: what's in progress,
what's next, and what to watch.  What's done lives in git, the PRs, the ADRs
(`docs/adr/`) and CLAUDE.md, not here.

## Current Focus
- [ ] Shell start time: a fresh login takes ~500 ms, about 280 ms of it one
  `pyenv sh-activate`.  Plan (agreed 2026-12-14): in the common case (the directory's
  version an ordinary pyenv virtualenv) set `VIRTUAL_ENV` and `PATH` from the version
  files, as the prompt already reads them, and run pyenv only otherwise; then profile
  why a shell that inherits the environment still takes ~600 ms.  Aim: a fresh login
  well under 300 ms.  Guarded by the startup tests and `test_startup_env.sh`.

## Status
- Branch: `master`
- Last verified: 2026-12-14: macOS suite green; `tests-linux` and `tests-linux-deps`
  (with `test_nvim.sh`) green on Ubuntu 24.04 and Rocky 9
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
- HANDOFF tidied (2026-12-14): Ubuntu's second `compinit` skipped; Homebrew's `opt/`
  paths kept unresolved on `PATH`; `CARGO_HOME`/`RUSTUP_HOME` under `$GBP_HOME`.

## Next Actions
- On each other machine: `gbpenv update`, then `gbpenv fix` (packer's plugins, which
  break treesitter, and other leftovers); the first Neovim start installs plugins,
  parsers and tools (minutes).  On older clusters tree-sitter builds with cargo, and an
  old Rust needs `rustup update` first.
- On OzSTAR: `GBP_QUEUE_TYPE=SLURM` in `.gbpenv-config.local`.
- tmux: swap `prefix e` and `prefix E`, so `e` goes between the Agent and the Editor
  (`tmux-editor.sh`) and `E` opens `gbpenv fix` in a popup (with their notes, `:h gbp`,
  the README and `test_tmux.sh`).
- This Mac's stale links into `/Users/gpoole` (left from moving the home directory
  between accounts with Time Machine; all broken):
  - repoint `~/Dropbox` and `~/OneDrive - Swinburne University` to the copies in
    `~/Library/CloudStorage`, and `Projects/{WiggleZ/fit_Vr,m_sigma}/Makefile` to
    `~/my_code/gbpCode/Makefile`;
  - remove the 25 dead pyenv envs in `~/.pyenv/versions`, recreating the two that
    projects still name (`budget` in `Projects/budget`, `hpcd` in `Projects/hpcd`);
  - remove the dead `~/.swiftpm/{configuration,cache}`, `~/.claude/debug/latest` and
    `~/temnp/bin/python3.11` links; Dropbox's updater launch agent still names
    `/Users/gpoole` (let Dropbox rewrite it);
  - Claude Code's own environment holds conda variables for `/Users/gpoole/miniconda3`
    (not from gbpEnv: a fresh login has none); start it from a fresh shell.
- Usernames: name no account in code; use `$HOME`, `$GBP_HOME`, `$USER` (the leak test
  already fails on `/Users/<name>` and `/home/<name>` paths in tracked files).
- When Homebrew's opencode reaches v2: move opencode.nvim off its v1 pin, and plain
  `opencode` (not `--port`) in `tmux-agent.sh` and `agents.lua`.

## Later
Decided, so not to reopen without a reason:
- luarocks' tree and Neovim's data stay under `$HOME` on a shared account: both tools fix
  those places, and moving Neovim's means `XDG_DATA_HOME`, which moves every XDG tool's.
- tmux's own messages cover the start of the status line, and two reloads within 6 s
  clear the second notice early: minor, left as they are.

## Risks or Blockers
- A running tmux server keeps old bindings until `<prefix> R` or a new server.
- The full suite, online, downloads the release builds (~200 MB) to check their hashes.
- tmux isn't in the Linux test images, and csh has no tests.

## Notes
- Keep this file short and practical.
- Link long-lived technical decisions in `docs/adr/`.
- After an intended change to the login environment, review the diff from
  `test_startup_env.sh`, then re-run `make -f .test/Makefile env-baseline`.
