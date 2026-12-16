---
title: Home
nav_order: 1
---

# gbpEnv

gbpEnv is a personal shell, terminal and editor setup, kept the same on every machine its author uses: Macs, Linux workstations and compute clusters. It is a set of dotfiles, installed with [GNU Stow](https://www.gnu.org/software/stow/), plus the tools those dotfiles need, at pinned versions.

What you get:

- **zsh and bash**, started the same way on every machine, with the [Pure](https://github.com/sindresorhus/pure) prompt and fzf completion. zsh is the main shell; bash works on its own too.
- **tmux**, with a sessionizer for projects and a status line that says when the install needs attention.
- **The Editor**: Neovim, with language servers, treesitter and formatters that it installs for itself.
- **The Agents**: Claude Code and opencode, each in a tmux window, with the Editor beside them to review their changes.
- **`gbpenv`**, one command to update, check and fix the install.

It is installed into a directory (normally your home directory) as links into the repo, so the repo stays the one copy, and nothing about a particular machine is ever written to it: the repo is public.

## Where to go next

| To... | Read |
|---|---|
| set up a new machine | [Installing](install.md) |
| see what gbpEnv needs on each platform, and what it installs | [Dependencies](dependencies.md) |
| learn the day-to-day commands and keys | [Using gbpEnv](using.md) |
| change how a machine behaves | [Configuring a machine](configuration.md) |
| see why things are the way they are | [Decisions](adr/README.md) |

The project's terms (Package, Option, Login report, Pin, ...) are defined in its [glossary](https://github.com/gbpoole/.gbpEnv/blob/main/GLOSSARY.md).
