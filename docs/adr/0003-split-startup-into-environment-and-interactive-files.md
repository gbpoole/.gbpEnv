# 0003: Split shell startup into Environment and Interactive files

- Status: Accepted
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
| `.zshenv` (tracked, minimal) | every zsh | find `GBP_HOME`; set `ZDOTDIR` when it differs from `$HOME`; `.profile` if `GBP_ENV_LOADED` is unset in a non-login shell that is interactive or a remote command (`$SSH_CONNECTION` set); sources `~/.zshenv.local` last |
| `.profile` (tracked) | Environment file | Shared function loader; OS / locale / host detection (absorbs `.bashrc.system`), all search paths, per-tool environment (cargo, juliaup, pyenv root and shims, Perl, node, luarocks, Homebrew); sets `GBP_ENV_LOADED`; sources `~/.profile.local` last |
| `.shrc` (tracked) | shared Interactive file | returns at once in shells other than bash and zsh; Shared function loader, aliases (from `.alias.bash`), `pyenv init` (pyenv picks the shell itself); sources `~/.shrc.local` last |
| `.bash_profile` | bash login | `.profile`, then `.bashrc`, then the tmux Login action |
| `.bashrc` | bash Interactive file | `.profile` if `GBP_ENV_LOADED` is unset; then return early if non-interactive; `.shrc`; bash-only prompt, completion, fzf |
| `.zprofile` | zsh login | `source .profile` (not under `emulate sh`: functions first run inside an emulation keep it, and `.profile` is where `add2path` first runs) |
| `.zshrc` | zsh Interactive file | `.profile` if `GBP_ENV_LOADED` is unset (when sourced by hand); `.shrc`; `_init.sh`, compinit, fzf, completions. No longer sources `.bashrc` |
| `.zlogin` | zsh login, last | zcompile of the completion dump; the tmux Login action |

Rules:

- The Environment file is idempotent: every path-like variable (`PATH`,
  `LD_LIBRARY_PATH`, `CPATH`, `INCLUDE`, `PKG_CONFIG_PATH`, `PERL5LIB`) is changed only
  through `add2path` or a sibling helper. This is what makes the `GBP_ENV_LOADED`
  fallbacks safe.
- Remote commands (`ssh host cmd`) start non-interactive, non-login shells, which
  read only `.zshenv` (zsh) or `.bashrc` (bash, as built by Linux distributions).
  Both therefore load the Environment file when it isn't inherited: `.bashrc` before
  its non-interactive early return, `.zshenv` only in non-login shells, since login
  shells load it from `.zprofile` after macOS `path_helper` has run. `.zshenv` limits
  this to interactive shells and remote commands, as bash's reading of `.bashrc`
  does; other scripts (cron, launchd, editors, test harnesses) run as before, so the
  Environment file never overrides variables their caller set.
- Shared functions are loaded by one idempotent loader called from both `.profile`
  (it needs `add2path`) and the Interactive files, guarded by whether `add2path` is
  already defined (zsh does not inherit functions).
- `GBPENV_DEBUG=1` diagnoses startup and stops when startup ends. bash reports each
  failing command with its file and line (an `ERR` trap) and carries on. zsh ignores
  `ZERR` traps and `ERR_EXIT` while reading startup files, so it traces every line
  instead (`xtrace` with a `file:line` `PS4`).
- Startup files have no side effects: no installing, downloading or creating files.
  The pyenv default environment is created by a `pyenv-default` target in the
  3rd_Party Makefile and selected with `pyenv global`. Interactive shells still
  `pyenv activate` it, since tools such as uv and poetry look for `VIRTUAL_ENV`.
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
  - Remote commands see the same environment as interactive shells.
  - Nested shells no longer grow duplicate path entries.
  - Each file has one job; zsh no longer runs bash code wholesale.
  - Shell startup is quiet and cannot install things behind your back.
  - `GBP_HOME` no longer depends on the current directory.
- Negative:
  - More files, and `.shrc` must hold only what works in both bash and zsh.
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
