# gbpEnv

Personal shell and tool configuration, kept identical across macOS and Linux machines and installed by linking it into a single directory.

## Installation

**Install directory**:
The directory the configuration is installed into; the repo's parent, usually the user's home but not necessarily. Held at runtime in `GBP_HOME`.
_Avoid_: install path, home, `$HOME`

**Package**:
A directory under `packages/` that Stow links into the Install directory as a unit.
_Avoid_: module, dotfile set (and say "Homebrew package", "Python package", etc. for those meanings)

**Static directory**:
A directory copied once into the Install directory at install time, whose contents are deliberately kept out of the repo.
_Avoid_: static dir, scaffold

## Shell startup

**Environment file**:
A startup file that sets exported variables and search paths, meant to run once per login and be inherited by every shell and program started from it.
_Avoid_: profile, env script

**Interactive file**:
A startup file that configures a shell a person types into (aliases, prompt, completion, keybindings), run by every interactive shell and by no other.
_Avoid_: rc file (for this meaning)

**Login action**:
Something done once per login session rather than per shell, such as attaching to a tmux session.
_Avoid_: login hook

## Shell functions

**Shared function**:
A function loaded by both bash and zsh, so it must be valid in both.
_Avoid_: autoload function, bin function

**Zsh function**:
A function loaded only by zsh, free to use zsh-only syntax.
_Avoid_: autoload function
