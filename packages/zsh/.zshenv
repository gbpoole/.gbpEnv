#!/usr/bin/env zsh
# vim:syntax=zsh
# vim:filetype=zsh

# Read by every zsh, including scripts, so keep this minimal (see ADR 0003).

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

# Machine-local additions (e.g. from an installer), kept out of the repo
if [[ -f $GBP_HOME/.zshenv.local ]]; then
    source $GBP_HOME/.zshenv.local
fi
