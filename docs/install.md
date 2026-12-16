---
title: Installing
nav_order: 2
---

# Installing
{: .no_toc }

1. TOC
{:toc}

## Before you start

gbpEnv installs into one directory, the Install directory: usually your home directory, though it doesn't have to be (see [A shared account](#a-shared-account)). Below, `$INSTALL_PATH` is that directory.

First install the system packages it needs. The [Dependencies page](dependencies.md#what-to-install-first) lists them for macOS, Debian and Ubuntu, and RHEL and Rocky. On a cluster, where you can't install packages, most will be there already; gbpEnv can build zsh and Stow itself if they aren't.

## A new machine

Clone the repo into the Install directory:

```bash
export INSTALL_PATH=$HOME
cd $INSTALL_PATH
git clone https://github.com/gbpoole/.gbpEnv.git
```

Move any startup files the machine came with out of the way, as Stow won't replace them (a `.profile` or `.zshenv` already there is kept for you, as `.profile.local` or `.zshenv.local`):

```bash
mkdir .default_config
mv .bashrc .bash_profile .zshrc .zprofile .zlogin .default_config
```

Then install:

```bash
make -f .gbpEnv/Makefile
```

This clones the submodules (the zsh and tmux plugins, and the Editor), links every Package into the Install directory, and installs the Core Dependencies the machine is missing: on macOS with Homebrew, on Linux as pinned builds in `$INSTALL_PATH/3rd_Party`. Building tmux and Python from source on Linux takes a while. Where the tools come from elsewhere, set `GBP_DEPS_INSTALL=false` in `.gbpenv-config.local` (below) first.

Log out and back in. The first time you start Neovim, it installs its plugins, parsers and language tools, which takes a few minutes.

## Configure the machine

The install creates `$INSTALL_PATH/.gbpenv-config.local`. It isn't part of the repo, and holds this machine's values for the Options. On a cluster, for example:

```bash
GBP_QUEUE_TYPE=SLURM
GBP_USE_CONDA=true
```

[Configuring a machine](configuration.md) covers the Options, and where to put code for one machine.

## Keeping it up to date

```bash
gbpenv update
```

This pulls the repo, moves the submodules to the versions it pins, relinks every Package and runs the Migrations, which bring an existing install up to date and say if anything needs doing by hand. It shows the new commits and anything moved; make's own output goes to a log (`gbpenv update -v` shows it as it goes). If an update fails partway, it links the Packages again, so the shells still start.

You don't need to remember to run it: each login says when an update is waiting (see [the Login report](using.md#the-login-report)).

## A shared account

Where you share an account with others, install into a directory of your own instead of the home directory, and start your shell from there when you log in. With zsh:

```bash
ssh -t SHARED_LOGIN@HOST "cd INSTALL_PATH && ZDOTDIR=\$PWD exec zsh -l"
```

or with bash:

```bash
ssh -t SHARED_LOGIN@HOST "cd INSTALL_PATH; bash --rcfile .bashrc"
```

Everything gbpEnv installs or writes stays under that directory, apart from what a tool insists on keeping under the real home directory (Neovim's data, for one).

## Why it's built this way

- Your home directory isn't a git repo, so tools that watch the current directory's repo (the prompt, for one) aren't slowed down everywhere.
- Every file that comes from the repo is a link, so it's clear which files are gbpEnv's and which are the machine's.
- Stow installs each Package on its own, so a machine can leave some out.
- Differences between machines go in each machine's own untracked settings, so nothing about them is published.
