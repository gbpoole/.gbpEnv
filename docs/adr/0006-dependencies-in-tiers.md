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
- **On macOS, Homebrew** (amended 2026-12-10). Where Homebrew is there, `gbpenv deps install` uses it (each Dependency has its formula), and Homebrew comes before `3rd_Party` on every search path, so `brew upgrade` keeps them up to date. `3rd_Party` only fills in what Homebrew lacks.
- **Keeping the pins current.** On the machine that moves the Pins, the daily update check compares each pinned version with its project's latest release tag, and the Login report lists the newer ones.
- **Per machine.** The `GBP_DEPS_UNWANTED` Option leaves Core Dependencies out, e.g. Python on a cluster with an inode quota. `gbpenv deps` shows how many files the installs take up.

## Consequences
- Positive:
  - A new machine gets the tools the setup is built around from `make init`, at known versions, without root.
  - What a machine is missing shows at login, with the command that fixes it.
  - Moving a version is a one-line change in `3rd_Party/Makefile`.
- Negative:
  - Pinned versions need moving by hand.
  - On macOS, Homebrew's copies follow Homebrew's versions, not the pins, and come first wherever both are installed (deliberately: `brew upgrade` is how a Mac stays current).
  - Building tmux and Python from source takes minutes, and Python needs its libraries' headers from the package manager.

## Alternatives Considered
- **Package managers only** (apt, dnf): they need root on Linux, and the clusters gbpEnv runs on don't give it; their versions also vary between distributions.
- **Homebrew on Linux** (considered 2026-12-10), which would have managed updates and secondary dependencies.
  - Its default prefix, `/home/linuxbrew/.linuxbrew`, needs root. Any other prefix must be no longer than that, which an install directory on a cluster's project filesystem often isn't, and Homebrew calls that support "new and may not yet be fully stable". Its build tools need root to install once.
  - Full support needs glibc 2.39 or later (Ubuntu 24.04). RHEL and Rocky 8 and 9 clusters (glibc 2.28 and 2.34) get Homebrew's own glibc and gcc, and are "not fully supported".
  - Clusters limit inodes. Homebrew itself is 35,522 files before any formula. Neovim with its libraries is about 5,500, and tmux with its libraries about 4,400. gbpEnv's own builds of nvim, rg, fd, bat, uv and tmux are 2,239 together.
  - `brew upgrade` moves everything to the latest version, against the Pins.
- **Building everything from source:** slow, and Neovim's build alone needs cmake and more.
- **Checking only, installing nothing:** every new machine would start with a list of things to install by hand.

## References
- ADR 0003 (startup must not download or install), ADR 0004 (Options), ADR 0005 (Pins).
- `docs/dependencies.md`.
