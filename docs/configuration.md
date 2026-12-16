---
title: Configuring a machine
nav_order: 5
---

# Configuring a machine
{: .no_toc }

1. TOC
{:toc}

The repo is the same on every machine and is public, so nothing about one machine goes in it. A machine's differences go in files in the Install directory that the repo doesn't track: its **Machine settings** (values for the Options) and its **Local additions** (code of its own).

## Options

Options are the settings gbpEnv lets each machine change. Each one, with its default and what it does, is listed in `.gbpEnv/packages/bash/.gbpenv-config`; a machine sets its values in `$INSTALL_PATH/.gbpenv-config.local`, which the install creates. `gbpenv config` shows each Option with this machine's value, and `gbpenv config edit` opens the file.

| Option | Default | What it's for |
|---|---|---|
| `GBP_QUEUE_TYPE` | `NONE` | the batch queue `gbp_run.submit` submits to: `NONE`, `SLURM` or `PBS` |
| `GBP_USE_CONDA` | `false` | load conda and activate its `default` environment in interactive shells |
| `GBP_CONDA_PATH` | an `anaconda3` module's, or `miniconda3` | the conda installation to use |
| `GBP_LOGIN_REPORT` | `true` | show the Login report at each login |
| `GBP_UPDATE_CHECK` | `true` | check for updates in the background (`false` where there's no network) |
| `GBP_UPDATE_DAYS` | `14` | days after an update before the report suggests another |
| `GBP_BREW_UPDATE_DAYS` | `7` | likewise for Homebrew (macOS) |
| `GBP_UPDATES_PINS` | `false` | this machine moves the plugins' Pins, so it's told of new upstream commits |
| `GBP_DEPS_WANTED` | | Optional and Research Dependencies to install and check here |
| `GBP_DEPS_UNWANTED` | | Core Dependencies to go without here |
| `GBP_DEPS_INSTALL` | `true` | whether the install installs the missing Core Dependencies |
| `GBP_TMUX_SESSIONIZER_PATHS` | `my_code`, gbpEnv and `3rd_Party` | the projects tmux's sessionizer offers (see `tmux-sessionizer.sh -h`) |

A value set in the environment before login wins over the default, and the file wins over both.

## Local additions

Code for one machine (loading a module, a tool's own setup) goes in one of these files in the Install directory, which run last:

| File | Runs | For |
|---|---|---|
| `.profile.local` | once per login, in bash and zsh | environment: exports, search paths |
| `.shrc.local` | in each interactive bash and zsh | aliases and functions |
| `.zshenv.local` | in every zsh, scripts included | the little zsh needs everywhere |

## How the shells start

Startup is split by job, so each setting has one place:

1. **The Environment file**, `.profile`, runs once per login and sets everything later shells inherit: the Options, `PATH` and the other search paths, and each tool's environment. It ends by running `.profile.local`.
2. **The Interactive files** run in each interactive shell: `.shrc` (shared by bash and zsh: aliases, functions, pyenv), then `.bashrc` or `.zshrc` (the prompt, completion, key bindings).
3. **The Login actions** end each interactive login: the Login report, then, off macOS, attaching to tmux.

Shell startup never installs, downloads or creates anything, and prints nothing unless something needs your attention. ADR [0003](adr/0003-split-startup-into-environment-and-interactive-files.md) has the details, and [0004](adr/0004-machine-settings-outside-the-repo.md) the reasons for the Options.

## When a shell misbehaves

Start one with `GBPENV_DEBUG=1`, e.g. `GBPENV_DEBUG=1 zsh -il`. bash reports each startup command that fails, with its file and line; zsh traces every startup line. Either way it stops once startup ends.

## Colours

Everything gbpEnv colours (the prompt, the Login report, tmux, the Editor) takes its colours from one [Palette](palette.md), the Kanagawa wave theme.
