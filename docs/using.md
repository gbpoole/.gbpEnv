---
title: Using gbpEnv
nav_order: 4
---

# Using gbpEnv
{: .no_toc }

1. TOC
{:toc}

## The `gbpenv` command

`gbpenv` looks after the install, from any directory:

| Command | What it does |
|---|---|
| `gbpenv` | shows its Commands in a menu |
| `gbpenv status` | the install's branch, how it stands against GitHub, and the Login report |
| `gbpenv update` | pulls, relinks and migrates (see [Installing](install.md#keeping-it-up-to-date)) |
| `gbpenv fix` | offers to fix each thing the Login report lists |
| `gbpenv deps` | each Dependency, whether it's there, and what's missing ([Dependencies](dependencies.md)) |
| `gbpenv config` | the Options, with this machine's values (`gbpenv config edit` changes them) |
| `gbpenv cd [<place>]` | goes to the repo, a Package, `3rd_Party`, the cache or the Install directory |
| `gbpenv help` | lists every Command; `gbpenv <command> -h` explains one |

Tab completes Commands, and the Package, test, Dependency and plugin names they take, in bash and zsh. The make targets behind them are plumbing: `gbpenv help make` lists them and `gbpenv make <target>` runs one.

## The Login report

Each login ends with a short list of anything about the install that needs attention: an update waiting, a Dependency missing or out of date, a Migration's notice, Homebrew due an upgrade. When all is well it says nothing. Each item is marked `!` (act now) or `•` (when convenient), with roughly how long its fix takes on that machine. `gbpenv fix` offers to fix each one, asking first.

The report only reads files, so logins stay quick; the update check behind it runs in the background, at most once a day. Options turn the report or its update check off, or change how often it nags ([Configuring a machine](configuration.md)).

## tmux

The prefix is `C-s`. Logins to Linux machines attach to a tmux session called `default`.

| Keys | What they do |
|---|---|
| `<prefix> f`, or `t` in a shell | the sessionizer: pick a session or Project to go to (made if it isn't running) |
| `<prefix> Tab` (or `<prefix> S`) | straight back to the last session |
| `C-h` `C-j` `C-k` `C-l` | move between tmux's panes and Neovim's windows alike |
| `<prefix> H` `J` `K` `L` | resize the pane |
| `<prefix> P` | pane mode, below |
| `<prefix> E`, or click `gbpEnv ✗` | run `gbpenv fix` in a popup |
| `<prefix> ?` | every key, gbpEnv's first, to search |

In pane mode (the status line shows `PANE`), with no prefix: `h`/`j`/`k`/`l` pick another pane, `C-h`…`C-l` move it, `H`/`J`/`K`/`L` resize it, `o`/`O` rotate the panes, `=` spreads them evenly, `t` turns a pane and its partner between stacked and side by side, and `|`/`-` lay them all side by side or stacked. `<prefix> P` again, or `Esc`, leaves it.

The sessionizer lists the open sessions first, the one you were in last at the top, so Return goes back to it; then the Projects with no session yet; then the session you're in. Each row is a name, then its directory. The Projects are the directories the `GBP_TMUX_SESSIONIZER_PATHS` Option names (it reads your `.gbpenv-config.local` each time it opens, so an edit there counts at once), and each one's session is named after the shortest ending of its path that no other Project's path shares: `ADACS`, or `Projects/ADACS` beside `Work/ADACS`. Copying (with the mouse, or `v` and `y` in copy mode) sets the clipboard of the terminal tmux runs in, so a copy on a remote machine reaches your local clipboard. Running tmux inside tmux on another machine, press the prefix twice (`C-s C-s`) to reach the inner one.

The status line shows where you are on the left, and the time on the right after `gbpEnv ✓`, or `gbpEnv ✗` when the Login report has something to show. Its arrows need a [Nerd Font](https://www.nerdfonts.com/) in the terminal.

## The Agents and the Editor

An Agent (Claude Code or opencode) runs in a tmux window of its own: `<prefix> C` goes to Claude Code and `<prefix> O` to opencode, starting it in the current directory if the session isn't running it yet. `<prefix> e` opens the Editor (Neovim) beside it, on a Review of the Agent's changes, and goes back and forth between the two.

In the Editor, `:help gbp` (or `<Space>H`) is the guide: the review loop, and the keys by task. `<Space>?` lists every key, to search.

## Python

The install builds a default Python environment with pyenv: the version `3rd_Party/Makefile` names, and a virtualenv called `default` made from it, which new interactive shells activate. The prompt shows the active environment. On a cluster whose Python comes from its modules, set `GBP_DEPS_UNWANTED=pyenv-default` to go without it (a Python takes some 50,000 files out of an inode quota).

## Zsh plugins

The plugins are git submodules, loaded in the order of `plugins-list` in `.gbpEnv/packages/zsh/.zsh-config/plugins/`:

```bash
gbpenv plugin add https://github.com/owner/plugin.git   # added last; move its line in plugins-list if needed
gbpenv plugin remove plugin
gbpenv plugin update     # move every plugin to its latest commit and run the tests; review and commit
```

Other machines pick up the change with `gbpenv update`.
