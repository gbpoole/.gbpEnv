---
title: Dependencies
nav_order: 3
---

# Dependencies

The tools and libraries gbpEnv uses but doesn't ship. Each is in one of four tiers:

- **Required**: gbpEnv doesn't work without it. Most come from the system's package manager and must be there before installing.
- **Core**: the setup is built around it. gbpEnv installs it (`make init` does, unless the `GBP_DEPS_INSTALL` Option is off) and the Login report checks it.
- **Optional**: one feature needs it, and goes quietly without it.
- **Research**: libraries for research code.

Optional and research Dependencies are installed when asked for (`gbpenv deps install <name>`), or on any machine whose `GBP_DEPS_WANTED` Option names them, which then has them installed and checked like Core ones. A machine's `GBP_DEPS_UNWANTED` Option does the opposite for Core ones: those it names are neither installed nor checked there. A cluster whose Python comes from its modules might set `GBP_DEPS_UNWANTED=pyenv-default`, since a Python takes some 50,000 files out of an inode quota.

The list itself is `packages/bin/bin/lib/deps.sh`. For each Dependency it holds how to tell whether it's there, its minimum version, the make target that installs it and its Homebrew formula. `test_dependencies.sh` checks that it and this page agree, and that every target exists.

## By platform

gbpEnv gets its Dependencies differently on each platform:

- **macOS: Homebrew.** Anything with a Homebrew formula comes from Homebrew, and Homebrew keeps it up to date (`brew upgrade`). Homebrew comes first on every search path.
- **Linux: gbpEnv's own builds, in `3rd_Party`.** Each is pinned to a version that gbpEnv moves, and checked against its recorded SHA-256. Homebrew is never used on Linux (it needs root, or its own glibc and gcc, and some 15 times the files), so the same builds work on a cluster with no root and a quota on files.
- **Both: the system's package manager** for the Required Dependencies, which must be there before installing.

Whichever way, `gbpenv deps install` skips a Dependency that's already there at its minimum version, wherever it came from.

| Dependency | macOS | Linux |
|---|---|---|
| git, make, perl, curl, unzip, cc | Xcode's command line tools | package manager |
| bash | Homebrew (macOS's own is bash 3.2) | package manager |
| zsh (5.8 or later) | macOS's own | package manager, or built from source in `3rd_Party` |
| stow | Homebrew | package manager (EPEL on RHEL and Rocky), or built from GNU's release |
| fzf, nvim, rg, tmux, tree-sitter, node | Homebrew | `3rd_Party`: [release builds and source builds](#core) |
| pyenv, pyenv-default | `${GBP_HOME}/.pyenv`, from git (no formula) | the same |
| Optional and Research ones | Homebrew where there's a formula, else `3rd_Party` | `3rd_Party`, or the package manager where it has no target |

What differs on Linux, and catches out a new machine:

- **tmux and Python are built from source**, so they need a compiler, `bison` and Python's libraries' headers from the package manager ([below](#what-to-install-first)).
- **Release builds need recent system libraries.** tree-sitter's needs glibc 2.39, newer than most clusters and Rocky 9 have, so there it is built with cargo instead (installing Rust first). Node.js's needs `libatomic`, which a minimal RHEL or Rocky lacks; without it Node won't start, and the Editor can't install its npm tools (bash-language-server, markdownlint).
- **Files count.** Where a quota limits them, `gbpenv deps` shows how many each install takes, and `GBP_DEPS_UNWANTED` leaves out the big ones (a Python is some 50,000).

### What to install first

**macOS:** Xcode's command line tools and [Homebrew](https://brew.sh), then Homebrew's Stow and bash:

```bash
xcode-select --install
brew install stow bash
```

**Debian and Ubuntu:**

```bash
sudo apt-get install bash zsh stow git make gcc libc6-dev curl unzip \
    bison patch build-essential libssl-dev zlib1g-dev libbz2-dev libreadline-dev libsqlite3-dev libffi-dev liblzma-dev
```

**RHEL and Rocky:**

```bash
sudo dnf install epel-release
sudo dnf install bash zsh stow git make gcc tar unzip which findutils diffutils \
    bison patch openssl-devel zlib-devel bzip2-devel readline-devel sqlite-devel libffi-devel xz-devel libatomic
```

The second line of each is for the builds in `3rd_Party` (tmux, Python, Node.js). On a cluster, ask for whatever is missing, or build zsh and Stow with `gbpenv deps install zsh stow`.

## Commands

```sh
gbpenv deps                        # each Dependency, by tier: there, missing, too old or not running
gbpenv deps install                # install the wanted ones (Core, and GBP_DEPS_WANTED) missing or too old
gbpenv deps install tmux gsl       # install these (--force: even if they're there)
```

`gbpenv deps install` skips anything already there at its minimum version, wherever it came from. Otherwise:

- **On macOS with Homebrew**, it runs `brew install <formula>` (or `brew upgrade`), so Homebrew installs and updates it along with everything else (`brew upgrade`, which the Login report reminds you of). Only a Dependency with no formula (pyenv, FFTW 2, ...) comes from `3rd_Party`.
- **Everywhere else**, including all Linux machines, it runs the target in `3rd_Party/Makefile` (or, for Stow, `.gbpEnv/Makefile`). Run from `3rd_Party`, `make help` lists the targets with their pinned versions. Release builds are used where the project publishes them (most are statically linked, so they run on any distribution; see [By platform](#by-platform) for the exceptions). Everything else is built from source. Homebrew isn't used on Linux; ADR 0006 says why. In short: compute clusters give no root, Homebrew there needs its own glibc and gcc, and it takes some 15 times the files (inodes) gbpEnv's own builds do.

`gbpenv deps` ends with how many files (inodes) its installs take up (`3rd_Party`, `.pyenv`, `.fzf`, Rust), for machines with a quota on them.

### Search order

**On macOS, Homebrew comes before `3rd_Party` on every search path:** `PATH`, `LIBRARY_PATH`, `LD_LIBRARY_PATH`, `CPATH`, `INCLUDE` and `PKG_CONFIG_PATH`. So Homebrew's copy of a tool or library is the one used, and `3rd_Party` only fills in what Homebrew doesn't have. `.profile` puts Homebrew back in front at its end, after everything else that adds to those paths, and `test_startup_env.sh` checks the order. On Linux, `3rd_Party` comes before the system's own directories. `gbpenv` takes its search paths from `.profile` too, so the copy it checks is the one a shell runs, and it upgrades that copy with whatever installed it: `make` for one under `$GBP_HOME`, Homebrew for Homebrew's. `gbpenv deps` lists a copy gbpEnv installed that another comes before as unused, and on macOS `gbpenv fix` offers to remove those Homebrew has replaced. Since fzf 0.48 the shells take fzf's key bindings from the fzf they run.

### Pinned versions

The versions in `3rd_Party/Makefile` are moved by hand: edit the version there, then run `gbpenv make tests-linux-deps`. On the machine that moves the Pins (the `GBP_UPDATES_PINS` Option), the daily update check also looks up each pinned Dependency's latest release tag (its `UPSTREAM-` line there), and the Login report lists those with newer releases.

The Login report has two checks: Dependencies that `gbpenv deps install` can install (its fix), and those to install with the package manager. Versions come from what `gbpenv deps` (also run by `gbpenv status` and `gbpenv deps install`) last recorded, because checking one means starting it, and the report starts nothing.

## Required

| Name | Used by | Install |
|---|---|---|
| git | cloning, submodules, `gbpenv update`, the Login report | package manager |
| make | every gbpEnv command | package manager |
| perl | Stow | package manager |
| curl | the downloads in `3rd_Party` | package manager |
| unzip | Neovim's mason | package manager |
| cc | builds in `3rd_Party`; Neovim's treesitter and telescope-fzf-native | package manager (Xcode's command line tools on macOS) |
| bash | the shell, and gbpEnv's scripts | package manager |
| zsh (5.8 or later) | the shell | package manager, or `gbpenv deps install zsh` |
| stow | installing the Packages | package manager, or `gbpenv deps install stow` |

## Core

| Name | Used by | Without it | Installed as |
|---|---|---|---|
| fzf (0.35 or later) | fzf-tab completion, Ctrl-R history search, the `gbpenv` menu, `tmux-sessionizer` | zsh's own completion menu; a numbered `gbpenv` menu | `${GBP_HOME}/.fzf`, at a pinned tag |
| nvim (0.13 or later) | the editor (`EDITOR`, the `vi`/`vim` aliases, git) | vim or vi | release build |
| rg | Neovim's grep | no grep in Neovim | release build |
| tmux (3.5 or later: the Editor's `main-vertical-mirrored` layout; 3.3 for popup titles and styles, and `pane-border-indicators`) | attaching at login (off macOS), the sessionizer, popups | no tmux | built from source, with its own libevent and ncurses; needs yacc (`bison` from the package manager) |
| pyenv | the Python setup, the prompt's Python env | the system's Python | `${GBP_HOME}/.pyenv`, at a pinned tag, with pyenv-virtualenv |
| pyenv-default | the default environment shells activate | none activated | pyenv builds the Python version `3rd_Party/Makefile` names |
| tree-sitter (0.26.1 or later) | Neovim's treesitter, which builds its parsers with it | no syntax highlighting from treesitter in Neovim | release build, or built with cargo (installing Rust) where its glibc is too old |
| node | Neovim's language servers and linters from npm (bashls, markdownlint) | Neovim skips those tools | release build, which needs libatomic (the `libatomic` package on RHEL and Rocky; Ubuntu has it); a machine short of inodes can leave it out with `GBP_DEPS_UNWANTED=node` |

Building Python (`pyenv-default`) needs `patch` and its libraries' development headers. On Debian and Ubuntu: `patch build-essential libssl-dev zlib1g-dev libbz2-dev libreadline-dev libsqlite3-dev libffi-dev liblzma-dev`. On RHEL and Rocky: `patch gcc make openssl-devel zlib-devel bzip2-devel readline-devel sqlite-devel libffi-devel xz-devel`. On macOS, Xcode's command line tools are enough (they have `bison` for tmux too).

Not checked, because it lives in the terminal app: a [Nerd Font](https://www.nerdfonts.com/), for the icons in the prompt and Neovim.

## Optional

| Name | Used by | Install |
|---|---|---|
| bat | highlighting for `cat` and the pager (plain `cat` without it). Its Kanagawa theme needs `bat cache --build` after each new bat, which `gbpenv deps install bat` runs; `gbpenv deps` says when it's due | `gbpenv deps install bat` |
| fd | the `FP` alias; Neovim's file finder (faster) | `gbpenv deps install fd` |
| coreutils (macOS) | `ls` in colour (`gls`), dircolors | Homebrew |
| gsed (macOS) | `lsix` | Homebrew |
| rust | tools built with cargo (and tree-sitter, where its release build won't run) | `gbpenv deps install rust` |
| lua, luarocks | Lua code; `LUA_PATH` is set when luarocks is there | `gbpenv deps install lua luarocks` (also `bitop` in `3rd_Party`) |
| poetry, uv | Python projects | `gbpenv deps install poetry` / `uv` |
| imgcat | `imgls` | `gbpenv deps install imgcat` |
| imagemagick | `lsix` | package manager |
| gcc, cmake | building other code | package manager, or `gbpenv deps install gcc` / `cmake` |
| conda | `GBP_USE_CONDA`, `conda.load`, `conda.new` | its installer, at `GBP_CONDA_PATH` |
| juliaup | Julia, and its completions | its installer (`juliaup config modifypath false`) |
| colordiff, htop, ranger | the `diff`, `top` and `r` aliases | package manager |
| sshfs | the `sshfs.*` functions | package manager |
| ghostscript | the `compress_ps` alias | package manager |
| markdownlint | Neovim's Markdown linting | npm |
| docker | `tests-linux` (development only) | Docker Desktop / package manager |

Cluster tools (Slurm's `sbatch` and `srun`, PBS's `qsub`, for `gbp_run.submit`) come with the cluster and aren't listed.

## Research

| Name | What | Install |
|---|---|---|
| mpich | MPI | `gbpenv deps install mpich` |
| gsl | the GNU Scientific Library | `gbpenv deps install gsl` |
| cfitsio | FITS files | `gbpenv deps install cfitsio` |
| gd | images | `gbpenv deps install gd` |
| fftw2 | FFTW 2, with type prefixes, single and double precision, with and without MPI (so it needs mpich) | `gbpenv deps install fftw2` |
| fftw3 | FFTW 3, likewise | `gbpenv deps install fftw3` |

`make research`, run from `3rd_Party`, builds them all.

## Adding one

Add a line to `deps.sh` in its tier, and a row here. If gbpEnv should install it, add a target to `3rd_Party/Makefile`, pinned to a version, that installs into `3rd_Party` (or where the tool itself must live), with a `#>` line. A Required or Core Dependency that gbpEnv can't install must come from the package manager, so say which packages here.
