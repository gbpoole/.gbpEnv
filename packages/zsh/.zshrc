#!/usr/bin/env zsh
# vim:syntax=zsh
# vim:filetype=zsh

# Set this variable to '1' to perform profiling of zsh startup
export ZSH_PROFILE_MODE=${ZSH_PROFILE_MODE:-0}  # 1: report where startup spends its time (zprof)
if [ $ZSH_PROFILE_MODE -eq 1 ]; then
    zmodload zsh/zprof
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

# (Completion is initialised while the plugins load; see plugins.zsh.)

# Report profiling (if activated)
if [ $ZSH_PROFILE_MODE -eq 1 ]; then
    zprof
fi

# Fuzzy Finder (fzf)'s key bindings and completion, from the fzf on PATH
# (0.48 and later print their own), so they match it; an older one's come
# from the file its installer wrote
if (( $+commands[fzf] )) && _gbp_fzf=$(fzf --zsh 2> /dev/null); then
    eval "$_gbp_fzf"
elif [[ -f ${GBP_HOME}/.fzf.zsh ]]; then
    source ${GBP_HOME}/.fzf.zsh
fi
unset _gbp_fzf

# Tab completion for juliaup and julia channel selection (juliaup's bin dir
# is put on PATH by .profile; keep juliaup from editing this file with
# 'juliaup config modifypath false')
if [[ -f ${GBP_HOME}/.julia/juliaup/completions/zsh.zsh ]]; then
    source ${GBP_HOME}/.julia/juliaup/completions/zsh.zsh
fi

# Final zsh dedupe pass after all init scripts mutate the paths
typeset -gU cdpath fpath path

# End the GBPENV_DEBUG trace (see .zshenv; login shells end it in .zlogin)
if [[ -n $_gbp_debug && ! -o login ]]; then
    unsetopt xtrace
    unset _gbp_debug
fi
