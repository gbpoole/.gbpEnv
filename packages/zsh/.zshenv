#!/usr/bin/env zsh
# vim:syntax=zsh
# vim:filetype=zsh

# Read by every zsh, including scripts, so keep this minimal (see ADR 0003).

# GBPENV_DEBUG=1: trace startup, each line prefixed with its file:line.
# (zsh ignores ZERR traps while reading startup files, so it can't report
# just the failing commands as bash does.)  The trace stops where startup
# finishes: at the end of this file for scripts, of .zshrc for other
# non-login shells, of .zlogin for login ones.  It's stopped inline there,
# since zsh restores xtrace when a function returns.
if [[ -n $GBPENV_DEBUG && -z $_gbp_debug ]]; then
    _gbp_debug=zsh
    PS4='+%N:%i> '
    setopt xtrace
fi

# Find the Install directory: keep an inherited GBP_HOME if it is one,
# otherwise use the parent of the repo this file is linked from.  This lets
# gbpEnv be installed somewhere other than $HOME on a shared account.
if [[ -z $GBP_HOME || ! -d $GBP_HOME/.gbpEnv ]]; then
    GBP_HOME=${${(%):-%x}:A:h:h:h:h}
    [[ -d $GBP_HOME/.gbpEnv ]] || GBP_HOME=$HOME
fi
export GBP_HOME

# zsh looks for its other startup files in ZDOTDIR (default $HOME)
if [[ $GBP_HOME != $HOME ]]; then
    export ZDOTDIR=$GBP_HOME
fi

# Load the Environment file in interactive shells and remote commands ('ssh
# host cmd') that didn't inherit it, as bash does from .bashrc.  Other
# scripts are left alone, so it never overrides what their caller set.
# Login shells load it from .zprofile instead, after /etc/zprofile.
if [[ -z $GBP_ENV_LOADED && ! -o login ]] \
    && [[ -o interactive || -n $SSH_CONNECTION ]]; then
    source $GBP_HOME/.profile
fi

# Debian and Ubuntu's /etc/zsh/zshrc runs compinit itself, which .zshrc does
# (at plugins-list's compinit line); this stops theirs, a second full run
skip_global_compinit=1

# Machine-local additions (e.g. from an installer), kept out of the repo
if [[ -f $GBP_HOME/.zshenv.local ]]; then
    source $GBP_HOME/.zshenv.local
fi

if [[ -n $_gbp_debug ]] && [[ ! -o interactive && ! -o login ]]; then
    unsetopt xtrace
    unset _gbp_debug
fi
