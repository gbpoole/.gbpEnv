[![CI](https://github.com/gbpoole/.gbpEnv/actions/workflows/ci.yml/badge.svg)](https://github.com/gbpoole/.gbpEnv/actions/workflows/ci.yml)

# gbpEnv

My shell, terminal and editor setup, kept the same on every machine I use: Macs, Linux workstations and compute clusters.

It's a set of dotfiles (zsh and bash, tmux, git, ssh, and Neovim as the Editor, set up to work alongside AI coding agents), installed as links with GNU Stow, plus the tools they need at pinned versions: from Homebrew on macOS, and built into the install itself on Linux, so it works on a cluster without root. A `gbpenv` command updates, checks and fixes the install, and each login says when something needs attention. Nothing about any one machine goes in the repo.

**Documentation: <https://gbpoole.github.io/.gbpEnv/>**

- [Installing](https://gbpoole.github.io/.gbpEnv/install.html): setting up a new machine, and keeping it up to date
- [Dependencies](https://gbpoole.github.io/.gbpEnv/dependencies.html): what gbpEnv needs on macOS and on Linux, and what it installs
- [Using gbpEnv](https://gbpoole.github.io/.gbpEnv/using.html): the `gbpenv` command, the Login report, tmux, the Agents and the Editor
- [Configuring a machine](https://gbpoole.github.io/.gbpEnv/configuration.html): Options and Local additions

## Quick start

With the [system packages](https://gbpoole.github.io/.gbpEnv/dependencies.html#what-to-install-first) installed, and the machine's own `.bashrc`, `.zshrc` and the like moved aside:

```bash
cd ~
git clone https://github.com/gbpoole/.gbpEnv.git
make -f .gbpEnv/Makefile
```

Then log in again. `gbpenv update` keeps it up to date.

## Working on it

`CLAUDE.md` describes the code for anyone (or any agent) changing it, `GLOSSARY.md` defines its terms, `docs/adr/` records its decisions, and `HANDOFF.md` holds the state between working sessions. The tests run with `make -f .test/Makefile tests` from the Install directory, and on every pull request in CI. The documentation site is built from `docs/`.

___

Contact info: [Personal Homepage][1] | [Email Me][2]

[1]: http://www.astronomy.swin.edu.au/~gpoole/
[2]: mailto:gbpoole@gmail.com
