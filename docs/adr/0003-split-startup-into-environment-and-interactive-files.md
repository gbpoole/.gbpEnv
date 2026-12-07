# 0003: Split shell startup into Environment and Interactive files

- Status: Proposed
- Date: 2026-12-07

## Context
Almost all startup configuration lives in `.bashrc`, and zsh gets it by sourcing
`.bashrc` from `.zshrc`. `.bashrc` mixes three kinds of content: environment (exports,
`PATH` and other search paths), interactive setup (aliases, prompt, completion), and
side effects (tmux auto-attach, installing a pyenv Python, creating directories).

Consequences of that layout:

- Non-interactive shells (`zsh -c`, scripts) get none of the environment.
- The environment is rebuilt in every interactive shell, and some search paths are
  prepended directly, so nested shells accumulate duplicate entries.
- Shell startup can download and install software.
- Installers (cargo, juliaup) write into untracked `~/.profile` / `~/.zshenv` and into
  the tracked rc files, so the same setup runs several times from several places.
- `GBP_HOME` is inferred from `$PWD`, which picks the wrong directory whenever a shell
  starts in a directory that happens to hold a `.bashrc` / `.zshrc`.

The shared-account use case must keep working: the configuration is installed in a
non-home directory and entered with `ssh -t host "cd INSTALL_PATH; bash --rcfile .bashrc"`,
which runs no login files.

## Decision
Adopt the conventional split, using the terms in `GLOSSARY.md`:

| File | Role | Contents |
|---|---|---|
| `.zshenv` (tracked, minimal) | every zsh | find `GBP_HOME`; set `ZDOTDIR` when it differs from `$HOME`; in non-login shells only, `.profile` if `GBP_ENV_LOADED` is unset; sources `~/.zshenv.local` last |
| `.profile` (tracked) | Environment file | OS / locale / host detection (absorbs `.bashrc.system`), all search paths, per-tool environment (cargo, juliaup, pyenv root and shims, Perl, node, luarocks, Homebrew); sets `GBP_ENV_LOADED`; sources `~/.profile.local` last |
| `.shrc` (tracked) | shared Interactive file | aliases (from `.alias.bash`), Shared function loader; sources `~/.shrc.local` last |
| `.bash_profile` | bash login | `.profile`, then `.bashrc`, then the tmux Login action |
| `.bashrc` | bash Interactive file | `.profile` if `GBP_ENV_LOADED` is unset; then return early if non-interactive; `.shrc`; bash-only prompt, completion, fzf, `pyenv init` |
| `.zprofile` | zsh login | `emulate sh -c '. .profile'` |
| `.zshrc` | zsh Interactive file | `.profile` if `GBP_ENV_LOADED` is unset; `.shrc`; `_init.sh`, compinit, fzf, `pyenv init`. No longer sources `.bashrc` |
| `.zlogin` | zsh login, last | zcompile of the completion dump; the tmux Login action |

Rules:

- The Environment file is idempotent: every path-like variable (`PATH`,
  `LD_LIBRARY_PATH`, `CPATH`, `INCLUDE`, `PKG_CONFIG_PATH`, `PERL5LIB`) is changed only
  through `add2path` or a sibling helper. This is what makes the `GBP_ENV_LOADED`
  fallback in the Interactive files safe.
- Remote commands (`ssh host cmd`) start non-interactive, non-login shells, which
  read only `.zshenv` (zsh) or `.bashrc` (bash, as built by Linux distributions).
  Both therefore load the Environment file when it isn't inherited: `.bashrc` before
  its non-interactive early return, `.zshenv` only in non-login shells, since login
  shells load it from `.zprofile` after macOS `path_helper` has run.
- Shared functions are loaded by one idempotent loader called from both `.profile`
  (it needs `add2path`) and `.shrc` (zsh does not inherit functions).
- Startup files have no side effects: no installing, downloading or creating files.
  The pyenv default environment is created by a `pyenv-default` Makefile target and
  selected with `pyenv global`.
- Tools are installed with `--no-modify-path`; their setup is written explicitly and
  guarded in the tracked files.
- `GBP_HOME` resolution: keep an inherited value if `${GBP_HOME}/.gbpEnv` exists;
  otherwise resolve the entry file's symlink and take the repo's parent; otherwise
  `$HOME`. `$PWD` is no longer consulted.
- Shared-account entry: `cd INSTALL_PATH; bash --rcfile .bashrc` (unchanged) and
  `cd INSTALL_PATH && ZDOTDIR=$PWD exec zsh -l`.
- The `bash` / `zsh` install targets move a pre-existing non-symlink `~/.profile` or
  `~/.zshenv` to `*.local` before stowing.

## Consequences
- Positive:
  - Scripts and `zsh -c` see the same environment as interactive shells.
  - Nested shells no longer grow duplicate path entries.
  - Each file has one job; zsh no longer runs bash code wholesale.
  - Shell startup is quiet and cannot install things behind your back.
  - `GBP_HOME` no longer depends on the current directory.
- Negative:
  - More files, and `.shrc` must stay valid in bash, zsh and POSIX sh.
  - Every existing install needs the `~/.profile` / `~/.zshenv` migration.
  - Long-running login sessions keep a stale environment until re-login (or the
    Environment file is re-sourced) after changes to `.profile`.

## Alternatives Considered
- Keep zsh sourcing `.bashrc`: smallest change, but keeps bash-isms in zsh and leaves
  the environment bound to interactive shells.
- Environment in `.zshenv`: reaches every zsh, but macOS `/etc/zprofile`
  (`path_helper`) reorders `PATH` afterwards, and it slows every script.
- A gbpEnv-specific name (e.g. `.config/gbpEnv/env.sh`) for the Environment file:
  avoids clashing with installers, but `.profile` is the conventional file that `sh`
  login shells already read.
- Keep inferring `GBP_HOME` from `$PWD`: works for the documented shared-account
  command, but misfires whenever a shell starts in an unrelated dotfiles directory.

## References
- `GLOSSARY.md` (Environment file, Interactive file, Login action)
- `HANDOFF.md` (implementation steps and progress)
- zsh manual, "Startup/Shutdown Files"; bash manual, "Bash Startup Files"
