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

**Dependency**:
A tool or library gbpEnv uses but doesn't ship, in one of four tiers: Required (gbpEnv doesn't work without it), Core (the setup is built around it, so gbpEnv installs it), Optional (one feature needs it) or Research (libraries for research code).
_Avoid_: prerequisite, requirement, 3rd-party code

**Command**:
One of the things `gbpenv` does (`update`, `fix`, `deps`, ...): the way a person looks after an install, from any directory. Make targets are the plumbing behind Commands, not something a person is told to type.
_Avoid_: subcommand, target (for this meaning)

## Shell startup

**Environment file**:
A startup file that sets exported variables and search paths, meant to run once per login and be inherited by every shell and program started from it.
_Avoid_: profile, env script

**Interactive file**:
A startup file that configures a shell a person types into (aliases, prompt, completion, keybindings), run by every interactive shell and by no other.
_Avoid_: rc file (for this meaning)

**Cold start**:
The first shell started on an install whose zsh plugins are not yet present, such as just after installing or after they have been removed.
_Avoid_: first run, fresh start

**Login action**:
Something done once per login session rather than per shell, such as attaching to a tmux session.
_Avoid_: login hook

**Login report**:
A Login action that lists, in a line each, what about the install needs attention, and says nothing when all is well.
_Avoid_: status message, health check, motd

**Zsh plugin**:
A separately maintained piece of zsh code, such as the prompt or syntax highlighting, that every interactive zsh loads in a fixed order.
_Avoid_: bundle, module

**tmux plugin**:
A separately maintained piece of tmux configuration, such as moving between panes and Neovim's windows with the same keys, that every tmux server runs when it starts.
_Avoid_: tpm plugin

## Per-machine configuration

**Option**:
A named setting the configuration reads to decide its behaviour, listed with its default in one tracked catalogue.
_Avoid_: flag, switch, toggle

**Machine settings**:
The values of Options chosen for one machine, kept outside the repo and read before anything that uses them.
_Avoid_: local config, host config

**Local addition**:
Code appended to startup on one machine, by hand or by an installer, kept outside the repo and run after everything else.
_Avoid_: local config, override

**Pin**:
The exact version of a dependency that the repo records, so that every install uses the same one until the Pin is deliberately moved.
_Avoid_: lock, version (for this meaning)

**Migration**:
A step, safe to repeat, that brings an existing install up to date after a change to how the configuration is laid out.
_Avoid_: upgrade script

## Shell functions

**Shared function**:
A function loaded by both bash and zsh, so it must be valid in both.
_Avoid_: autoload function, bin function

**Zsh function**:
A function loaded only by zsh, free to use zsh-only syntax.
_Avoid_: autoload function

## Sessions

**Project**:
A directory the sessionizer offers to open a tmux session in, from those the `GBP_TMUX_SESSIONIZER_PATHS` Option names.
_Avoid_: repo (not every Project is one), workspace

**Project name**:
What a Project and its session are called: the shortest ending of its path that no other Project's path shares (`ADACS`, or `Projects/ADACS` beside `Work/ADACS`), unless the Option gives it one.
_Avoid_: session name (a session outside the Projects has one too), basename

## Look

**Palette**:
The named colours gbpEnv draws everything it colours from, each given a meaning (such as a warning, or something done well) so that the same meaning looks the same everywhere.
_Avoid_: theme, colour scheme (for this meaning)

## Editing

**Editor**:
Neovim as gbpEnv configures it: the program a person reads, edits and reviews files in.
_Avoid_: vim, IDE, nvim config

**Agent**:
An AI coding tool, such as Claude Code or opencode, that runs as a program of its own and changes files in the repo alongside the person using the Editor.
_Avoid_: assistant, AI, bot, copilot

**Agent window**:
The tmux window an Agent runs in, which the Editor and the person's shells share with it.
_Avoid_: Claude window, AI window, workspace

**Agent connection**:
The link through which an Agent sees what the Editor has open and selected, and shows the changes it proposes in the Editor for review; distinct from the Agent simply changing files on disk.
_Avoid_: IDE integration, bridge

**Review**:
Reading an Agent's changes in the Editor, as a diff of the working tree, before committing them.
_Avoid_: code review (for this meaning), diff check

**Edit approval**:
Accepting or rejecting one change an Agent proposes, shown in the Editor through the Agent connection before it is written.
_Avoid_: review (for this meaning), diff accept
