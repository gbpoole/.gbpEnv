[![Codacy Badge](https://api.codacy.com/project/badge/Grade/75e7e351b3f447d1925bfbc5f0d35b96)](https://www.codacy.com/app/gbpoole/.gbpEnv?utm_source=github.com&amp;utm_medium=referral&amp;utm_content=gbpoole/.gbpEnv&amp;utm_campaign=Badge_Grade)

.gbpENV
=======
This project packages all of my Linux/OSX configuration files which I want to stay constant across all environments.

Instructions for configuring an account:
----------------------------------------
- Identify a directory into which you want to install this home directory configuration (let's call it $INSTALL_PATH; usually ~, or $HOME ... although it does not need to be; see below). For example (assuming you are using `bash` or `zsh`):
```bash
export INSTALL_PATH=$HOME
```
- Clone the repo (n.b.: you may need to make sure that your ssh keys are in order before executing these lines):
```bash
cd $INSTALL_PATH
git clone https://github.com/gbpoole/.gbpEnv.git
```
The zsh plugins (including the prompt) are git submodules, which the install clones; shells never download anything.
- Make sure that any old or default config files are moved out of the way (a pre-existing `.profile` or `.zshenv`, often written by installers, is kept automatically as `.profile.local` / `.zshenv.local`):
```bash
mkdir .default_config; mv .bashrc .bash_profile .zshrc .zprofile .zlogin .default_config
```
- Make sure the Required Dependencies are there: git, make, perl, curl, unzip, a C compiler, bash, zsh and GNU Stow (`docs/dependencies.md`; Stow can also be built with `make -f .gbpEnv/Makefile stow`).  Building tmux needs `bison`, and building Python needs `patch` and its libraries' development headers (listed there).
- Perform the install:
```bash
make -f .gbpEnv/Makefile
```
This also installs the Core Dependencies a machine is missing (fzf, Neovim, ripgrep, tmux, pyenv and the default Python environment; tmux's plugins come with the repo, as submodules), at pinned versions, into `$INSTALL_PATH/3rd_Party` and the places those tools expect.  Set `GBP_DEPS_INSTALL=false` in `.gbpenv-config.local` (below) where they come from elsewhere.
- Configure this machine.  The install creates `$INSTALL_PATH/.gbpenv-config.local`, which is not part of the repo: set this machine's values there for any of the Options listed (with their defaults) in `.gbpEnv/packages/bash/.gbpenv-config`.  For example, on a cluster:
```bash
GBP_QUEUE_TYPE=SLURM
GBP_USE_CONDA=true
```
Never put anything specific to one machine (hostnames, usernames, paths) in the repo's files; it is public.

Updating an install:
--------------------
```bash
gbpenv update        # or: cd $INSTALL_PATH; make -f .gbpEnv/Makefile update
```
This pulls the current branch, moves the submodules (zsh plugins, Neovim config) to the versions the repo pins, reinstalls every package and runs the Migrations in `.gbpEnv/migrate.sh`, which bring an existing install up to date (e.g. creating `.gbpenv-config.local`) and print what, if anything, needs doing by hand.  It shows the new commits, the Pins that moved and any Migration notices; make's own output goes to `.cache/gbpenv/logs/update.log` (`gbpenv update -v` shows it as it goes).  Run `gbpenv migrate` on its own after pulling by hand.

Each login shell ends with a short report of anything about the install that needs attention (an update available, plugins missing, Migration notices, Homebrew out of date, ...), and says nothing when all is well.  Each item is marked `!` (act now) or `•` (when convenient), with roughly how long its fix takes, learned from the fix's last few runs on that machine.  `gbpenv fix` offers to fix each item, and `gbpenv status` shows the install's branch and how it stands against its upstream, checks for updates there and then, and shows the report.  The Options in `.gbpenv-config` turn the report and its update check off, or change how often it nags; `gbpenv config` lists them with this machine's values, and `gbpenv config edit` changes those.

The `gbpenv` command:
---------------------
`gbpenv help` lists its Commands, `gbpenv <command> -h` explains one, and `gbpenv` on its own shows them in a menu.  Tab completes them in bash and zsh, along with Package, test, Dependency and plugin names.  `gbpenv cd [<place>]` goes to the repo, or to a Package, `3rd_Party`, the cache or the Install directory (`cd -` comes back); in a script it prints the path instead.  Make targets are plumbing: `gbpenv help make` lists them and `gbpenv make <target>` runs one.

Zsh plugins:
------------
Plugins are submodules in `.gbpEnv/packages/zsh/.zsh-config/plugins/`, loaded in the order of `plugins-list` there.
```bash
gbpenv plugin add https://github.com/owner/plugin.git   # added last; move its line in plugins-list if needed
gbpenv plugin remove plugin
gbpenv plugin update     # move every plugin to its latest commit and run the tests; review and commit the result
```
Other machines pick up added, removed or updated plugins with `gbpenv update`.

tmux:
-----
The prefix is `C-s`.  `<prefix> f` opens the sessionizer, a popup listing tmux's sessions and your projects (the directories the `GBP_TMUX_SESSIONIZER_PATHS` Option names; see `tmux-sessionizer.sh -h`): pick one to go to its session, made in that directory if there isn't one.  `t` does the same from a shell.  Copying (with the mouse, or `v` and `y` in copy mode) sets the clipboard of the terminal tmux runs in, so a copy on a remote machine reaches your local clipboard.  `C-h`/`C-j`/`C-k`/`C-l` move between tmux's panes and Neovim's windows alike.  `<prefix> P` turns on the pane mode, where `h`/`j`/`k`/`l` pick another pane, `C-h`…`C-l` move the pane (swapping it with its neighbour), `H`/`J`/`K`/`L` resize it, `o`/`O` rotate the panes, `=` spreads them evenly, `t` turns the pane and its partner between stacked and side by side, and `|`/`-` lay them all side by side or stacked, with no prefix; `<prefix> P` again or `Esc` leaves it (the status line shows `PANE` meanwhile).  Outside it, `<prefix> H`/`J`/`K`/`L` resize too.  `<prefix> ?` lists every key, gbpEnv's first, to search.  Logins to Linux machines attach to a tmux session called `default`.  The status line shows where you are on the left (user@host, the session) and the time on the right, after `gbpEnv ✓`, or `gbpEnv ✗` when the Login report has something to show: click it, or press `<prefix> E`, to run `gbpenv fix` in a popup.  Its arrows need a Nerd Font in the terminal.

Agents and the Editor:
----------------------
An Agent (Claude Code or opencode) runs in a tmux window of its own: `<prefix> C` goes to Claude Code and `<prefix> O` to opencode, starting it in the current directory if the session isn't running it yet.  `<prefix> e` opens the Editor (Neovim) beside it on the Review of the Agent's changes, and goes back and forth between the two.  In the Editor, `:help gbp` (or `<Space>H`) is the guide: the loop, and the keys by task; `<Space>?` lists every key, to search, as `<prefix> ?` does in tmux.

Some advantages of this setup:
------------------------------
- In instances where you are sharing an account (eg. SHARED_LOGIN) with someone else on a system (eg. IP_ADDRESS), you can have your own configuration somewhere other than $HOME and have your own defaults by logging in like this, with bash:
```bash
ssh -t -Y -l SHARED_LOGIN IP_ADDRESS "cd INSTALL_PATH; bash --rcfile .bashrc"
```
or with zsh:
```bash
ssh -t -Y -l SHARED_LOGIN IP_ADDRESS "cd INSTALL_PATH && ZDOTDIR=\$PWD exec zsh -l"
```
- You don't have your home directory managed by git, which can create unnecessary overhead with tools (like zsh) which monitor the current directory's repository status
- Clear separation of files which are part of this repository (all indicated as links) and those which are not.
- When managing dot files with Stow, you have more fine-grained control over your install.  You can install different applications to different systems.
- Differences between systems are handled by the repository (by OS) and by each machine's own `.gbpenv-config.local` (everything else), so no machine's details are published.

Additional notes
----------------
- Dependencies: `gbpenv deps` lists every tool gbpEnv uses, by tier (Required, Core, Optional, Research), whether each is there, and how many files (inodes) its installs take up; `gbpenv deps install [<name>...]` installs them; the Login report says what's missing.  Optional and Research ones a machine wants go in its `GBP_DEPS_WANTED` Option, and Core ones it does without in `GBP_DEPS_UNWANTED`.  On macOS they come from Homebrew where it has them, and Homebrew comes before `3rd_Party` on every search path; on Linux (Homebrew isn't used there) they are pinned builds in `3rd_Party`.  See `docs/dependencies.md`.
- Python: the install builds pyenv's default environment (`gbpenv deps install pyenv pyenv-default` does it later): the Python version set in `3rd_Party/Makefile`, a virtualenv named `default` made from it, and the global default; new interactive shells activate it.  Shell startup never installs anything itself.
- Shell startup is split into an Environment file (`.profile`, run once per login and inherited), Interactive files (`.shrc` shared by bash and zsh, then `.bashrc` / `.zshrc`) and Login actions; see `docs/adr/0003-split-startup-into-environment-and-interactive-files.md`.  Option values go in `.gbpenv-config.local` (above); machine-specific code goes in `.profile.local`, `.shrc.local` or `.zshenv.local` in the install directory, which run last; see `docs/adr/0004-machine-settings-outside-the-repo.md`.  Set `GBPENV_DEBUG=1` before starting a shell to diagnose startup problems.
- Colours (the Login report, `gbpenv`) come from one Palette, the Kanagawa wave theme that Neovim uses here; see `docs/palette.md`.

Session and architecture docs
-----------------------------
- Use `HANDOFF.md` for session handoff state (current focus, completed work, next actions, blockers).
- Use `docs/adr/` for Architecture Decision Records (long-lived decision history and tradeoffs).

___

Contact info: [Personal Homepage][1] | [Email Me][2]
  
[1]: http://www.astronomy.swin.edu.au/~gpoole/
[2]: mailto:gbpoole@gmail.com
