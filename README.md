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
- Make sure that any old or default config files are moved out of the way (a pre-existing `.profile` or `.zshenv`, often written by installers, is kept automatically as `.profile.local` / `.zshenv.local`):
```bash
mkdir .default_config; mv .bashrc .bash_profile .zshrc .zprofile .zlogin .default_config
```
- Perform the install:
```bash
make -f .gbpEnv/Makefile
```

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
- System branching can be handled by the repository and it's install, reducing complexity.

Additional notes
----------------
- To configure Python, this system is set-up to work best when you do the following:
	- Install `pyenv` and create the default Python environment as follows:
```bash
cd INSTALL_PATH/3rd_Party ; make pyenv
```
Then exit and start a new shell, and run:
```bash
cd INSTALL_PATH/3rd_Party ; make pyenv-default
```
This installs the Python version set in that Makefile, creates a virtualenv named `default` from it and makes it the global default; new interactive shells activate it.  Shell startup never installs anything itself.
- Shell startup is split into an Environment file (`.profile`, run once per login and inherited), Interactive files (`.shrc` shared by bash and zsh, then `.bashrc` / `.zshrc`) and Login actions; see `docs/adr/0003-split-startup-into-environment-and-interactive-files.md`.  Put machine-specific additions in `~/.profile.local`, `~/.shrc.local` or `~/.zshenv.local`.  Set `GBPENV_DEBUG=1` before starting a shell to diagnose startup problems.

Session and architecture docs
-----------------------------
- Use `HANDOFF.md` for session handoff state (current focus, completed work, next actions, blockers).
- Use `docs/adr/` for Architecture Decision Records (long-lived decision history and tradeoffs).

___

Contact info: [Personal Homepage][1] | [Email Me][2]
  
[1]: http://www.astronomy.swin.edu.au/~gpoole/
[2]: mailto:gbpoole@gmail.com
