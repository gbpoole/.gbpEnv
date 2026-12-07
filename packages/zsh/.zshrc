#!/usr/bin/env zsh
# vim:syntax=zsh
# vim:filetype=zsh

# Set this variable to '1' to perform profiling of zsh startup
export ZSH_PROFILE_MODE=0
if [ $ZSH_PROFILE_MODE -eq 1 ]; then
    zmodload zsh/zprof
fi

# If we're running tests, then exit with failure upon any error
if [ -n "$GBPENV_TEST" ] ; then 
    set -e
fi

# Leave TERM alone inside tmux, which sets its own (see .tmux.conf)
if [ -z "$TMUX" ]; then
    export TERM="xterm-256color"
fi

# It is possible to configure this environment somewhere
# other than the home directory.  This is useful when you
# want the configuration here to be applied in a shared-account
# situation.  Set the path to the install here.
if [ ! -f "${GBP_HOME}/.zshrc" ]; then
    if [ -f ${PWD}/.zshrc ]; then
       export GBP_HOME=${PWD}
    else
       export GBP_HOME=${HOME}
    fi
fi

# Source the bash config
#
# If we are starting-up an iterm session, then the config
# will be in the home directory.  If we are not, then we
# may be starting from an out-of-home position.
if [ -z "$ITERM_PROFILE" ]; then
    if [[ -s $PWD/.bashrc ]]; then
        source $PWD/.bashrc
    else
        source ${GBP_HOME}/.bashrc
    fi
else
    source ${GBP_HOME}/.bashrc
fi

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

# Keep Homebrew ahead of system directories on macOS
if [[ "$GBP_OS" = 'Mac' ]]; then
    add2path -q -f /usr/local/sbin
    add2path -q -f /usr/local/bin
    add2path -q -f /opt/homebrew/sbin
    add2path -q -f /opt/homebrew/bin
fi

add2path -q -f ${HOME}/.poetry/bin

# Final zsh dedupe pass after all init scripts mutate PATH
typeset -gU path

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
