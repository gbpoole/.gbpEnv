#!/usr/bin/env zsh
# vim:syntax=zsh
# vim:filetype=zsh

# Set this variable to '1' to perform profiling of zsh startup
export ZSH_PROFILE_MODE=0
if [ $ZSH_PROFILE_MODE -eq 1 ]; then
    zmodload zsh/zprof
fi

# Leave TERM alone inside tmux, which sets its own (see .tmux.conf)
if [ -z "$TMUX" ]; then
    export TERM="xterm-256color"
fi

# Load the Environment file if it wasn't inherited or loaded by .zshenv
# (e.g. when this file is sourced from a script), as .bashrc does
if [[ -z $GBP_ENV_LOADED ]]; then
    source ${GBP_HOME}/.profile
fi

# Aliases and other setup shared with bash (GBP_HOME is set by .zshenv)
source ${GBP_HOME}/.shrc

# Run initialisation script
export ZSHCONFIG=${GBP_HOME}/.zsh-config
export ZSH_INIT=${ZSHCONFIG}/_init.sh
if [[ -s ${ZSH_INIT} ]]; then
    source ${ZSH_INIT}
else
    echo "Could not find the zsh init script ${ZSH_INIT}"
fi

# https://gist.github.com/ctechols/ca1035271ad134841284
# https://carlosbecker.com/posts/speeding-up-zsh
# Do a full (checked) compinit at most once a day.  The glob qualifier
# (N.mh+24) matches the dump only if it is older than 24 hours; unlike
# 'stat', it is portable between macOS and Linux.
# compinit only rewrites the dump when it changes, so touch it after a
# full run; otherwise every startup after the first day would be a full run.
autoload -Uz compinit
_gbp_zcompdump=${GBP_HOME}/.zcompdump
_gbp_zcompdump_stale=( ${_gbp_zcompdump}(N.mh+24) )
if [[ ! -s $_gbp_zcompdump || -n $_gbp_zcompdump_stale ]]; then
    compinit -d $_gbp_zcompdump
    touch $_gbp_zcompdump
else
   compinit -C -d $_gbp_zcompdump
fi
unset _gbp_zcompdump _gbp_zcompdump_stale

# Report profiling (if activated)
if [ $ZSH_PROFILE_MODE -eq 1 ]; then
    zprof
fi

[ -f ${GBP_HOME}/.fzf.zsh ] && source ${GBP_HOME}/.fzf.zsh

# Final zsh dedupe pass after all init scripts mutate the paths
typeset -gU cdpath fpath path

# >>> juliaup initialize >>>

# !! Contents within this block are managed by juliaup !!

path=("${GBP_HOME}/.juliaup/bin" $path)
export PATH
# Tab completion for juliaup and julia channel selection
[ -f "${GBP_HOME}/.julia/juliaup/completions/zsh.zsh" ] && source "${GBP_HOME}/.julia/juliaup/completions/zsh.zsh"

# <<< juliaup initialize <<<

# The juliaup block above ends with a test that fails ($?=1) where juliaup
# isn't installed; return 0 instead.  Kept outside the block, which juliaup
# rewrites.
true

# End the GBPENV_DEBUG trace (see .zshenv; login shells end it in .zlogin)
if [[ -n $_gbp_debug && ! -o login ]]; then
    unsetopt xtrace
    unset _gbp_debug
fi
