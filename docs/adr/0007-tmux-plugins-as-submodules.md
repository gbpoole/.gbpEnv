# 0007: Pin tmux plugins as git submodules, not with tpm

- Status: Accepted
- Date: 2026-12-12

## Context
tpm installed tmux's plugins. `gbpenv deps install tpm` cloned tpm at a pinned tag, but tpm
then cloned each plugin `.tmux.conf` named at whatever its default branch held, so machines
ran different, unreviewed plugin versions, unlike the Zsh plugins (ADR 0005). tpm and its
plugins lived in `~/.tmux/plugins`, outside the Install directory, and were a Dependency of
their own (with a make target, a probe and a Login report check). Of the seven plugins named,
three (tmux-sensible, tmux-yank, tmux-better-mouse-mode) set a handful of options or keys
that `.tmux.conf` can set itself, vim-tmux only gave Vim syntax for `.tmux.conf` (Neovim has
its own), and tmux-prefix-highlight's one use is a format (`#{client_prefix}`). Three more,
no longer named, were still cloned on this machine.

## Decision
The two plugins kept, vim-tmux-navigator and tmux-sessionist, are git submodules under
`packages/tmux/.tmux-plugins/<name>`, pinned like the Zsh plugins and moved to their Pins by
`gbpenv update`. `.tmux.conf` runs each present plugin's `*.tmux` file itself, from the
directory it is in (`#{d:current_file}`), skipping a missing one. tpm is dropped, as a
Dependency too; the settings the other plugins gave are written into `.tmux.conf`, and the
status line's prefix marker uses `#{client_prefix}`. A Migration offers to remove
`~/.tmux/plugins`.

## Consequences
- Positive:
  - Every machine runs the same, reviewed plugin versions; an update is a reviewed commit.
  - Plugins come with the repo (`make init` clones submodules), within the Install
    directory, so shared-account installs and offline machines get them.
  - One fewer Dependency, and no plugin manager at tmux's start.
- Negative:
  - Moving a tmux plugin's Pin is `git -C <submodule> pull` and a commit by hand; there is
    no make target for it as there is for the Zsh plugins, and the daily update check
    doesn't look at their upstreams.
  - Adding a plugin means a submodule, not a line in `.tmux.conf`.

## Alternatives Considered
- Keep tpm, pinning each plugin with tpm's `branch` syntax: tpm can only follow a branch,
  not a commit, so this doesn't pin anything; and it keeps a Dependency under `$HOME`.
- Vendor the plugins' files into the repo: no upstream history to update from.

## References
- ADR 0005 (Zsh plugins as submodules), ADR 0006 (Dependencies).
