# 0006: Dependencies in tiers, with the Core ones installed by gbpEnv

- Status: Accepted
- Date: 2026-12-10

## Context
gbpEnv relies on tools it doesn't ship: some it can't work without (git, make, Stow), some the setup is built around (fzf, Neovim, tmux, pyenv), and many that only one feature uses. Nothing said which was which. The 3rd_Party Makefile had targets for some, built from whatever was latest, several of them broken, and `make init` installed none (its `3rd_Party_required` list was empty). A missing tool only showed when something failed: `git commit` without Neovim, say, or `cat` printing nothing when bat's theme cache was stale.

## Decision
Every Dependency is listed in one place, `packages/bin/bin/lib/deps.sh`, with:
- its tier:
  - **Required**: gbpEnv doesn't work without it.
  - **Core**: the setup is built around it.
  - **Optional**: one feature needs it.
  - **Research**: libraries for research code.
- how to tell whether it's there (a command, a directory or a library), without starting anything;
- its minimum version, where one matters;
- the make target that installs it.

`docs/dependencies.md` describes each one.

- **Installing.** gbpEnv installs the Core Dependencies, and any Optional or Research ones a machine's `GBP_DEPS_WANTED` Option names. `make init` does so unless the `GBP_DEPS_INSTALL` Option is off; afterwards `gbpenv deps install` does. Anything already there at its minimum version is skipped, whoever installed it, so Homebrew's copies on macOS stand.
- **Pinning and building.** Targets pin their versions, as the Zsh plugins are pinned. They use the project's release builds where there are any (statically linked builds on Linux), and otherwise build from source, needing nothing but a C compiler (tmux brings its own libevent and ncurses).
- **Checking.** The Login report checks the Required and Core Dependencies, and the wanted Optional and Research ones. Versions come from what `gbpenv deps` last recorded, because finding a version means starting the tool.
- **Required ones.** Most come from the system's package manager, so gbpEnv only reports them missing.

## Consequences
- Positive:
  - A new machine gets the tools the setup is built around from `make init`, at known versions, without root.
  - What a machine is missing shows at login, with the command that fixes it.
  - Moving a version is a one-line change in `3rd_Party/Makefile`.
- Negative:
  - Pinned versions need moving by hand.
  - On macOS, a tool Homebrew has is ahead of `3rd_Party` on `PATH`, so a too-old Homebrew copy shadows the one gbpEnv installs.
  - Building tmux and Python from source takes minutes, and Python needs its libraries' headers from the package manager.

## Alternatives Considered
- **Package managers only** (Homebrew, apt, dnf): they need root on Linux, and the clusters gbpEnv runs on don't give it; their versions also vary between distributions.
- **Building everything from source:** slow, and Neovim's build alone needs cmake and more.
- **Checking only, installing nothing:** every new machine would start with a list of things to install by hand.

## References
- ADR 0003 (startup must not download or install), ADR 0004 (Options), ADR 0005 (Pins).
- `docs/dependencies.md`.
