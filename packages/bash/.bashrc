#!/bin/bash
# vim:syntax=sh
# vim:filetype=sh

# The bash Interactive file (see ADR 0003).  zsh also sources this, from
# .zshrc, until the shared parts move to .shrc.

# GBPENV_DEBUG=1: report each failing startup command, and carry on.  The
# first startup file to run owns the trap and removes it when it finishes.
if [ -n "$BASH_VERSION" ] && [ -n "$GBPENV_DEBUG" ] && [ -z "$_gbp_debug" ]; then
    _gbp_debug=.bashrc
    trap 'echo "gbpEnv: status $? from \"$BASH_COMMAND\" at ${BASH_SOURCE[0]}:$LINENO" >&2' ERR
fi

# Load the Environment file unless this shell inherited it.  ssh reads this
# file for remote commands, so this must come before anything interactive.
if [ -n "$BASH_VERSION" ] && [ -z "$GBP_ENV_LOADED" ]; then
    . "$(dirname "${BASH_SOURCE[0]}")/.profile"
fi

# Shared functions: loaded by .profile, and inherited by child bash shells,
# but not by child zsh shells
if ! type add2path > /dev/null 2>&1; then
    my_autoload_path=${GBP_HOME}/bin/autoload
    fpath=($my_autoload_path $fpath)
    if [[ -d "$my_autoload_path" ]]; then
        for func in $my_autoload_path/*; do
            # zsh does things this way
            if [ -n "$ZSH_VERSION" ]; then
                autoload -Uz ${func:t}
            # autoload is not available under bash.  Do this instead.
            else
                func_filename=`basename $func`
                . $func
                export -f $func_filename
            fi
        done
    fi
    unset my_autoload_path
fi

# Run all remote interactive shells in tmux
  if [[ ! $GBP_OS = 'Mac' ]]; then
      TMUX_CMD="tmux"
      TMUX_DEFAULT_SESSION="default"
      if command -v tmux &> /dev/null && [ -n "$PS1" ] && [[ ! "$TERM" =~ screen ]] && [[ ! "$TERM" =~ tmux ]] && [ -z "$TMUX" ]; then
          if tmux has-session -t $TMUX_DEFAULT_SESSION 2>/dev/null; then
              ${TMUX_CMD} -2 attach-session -t $TMUX_DEFAULT_SESSION
          else
              ${TMUX_CMD} -2 new-session -s $TMUX_DEFAULT_SESSION
          fi
      fi
  fi

# pyenv shell integration (search paths are set in .profile; leave them be)
if type pyenv > /dev/null 2>&1; then
   default_pyenv_env_link="${PYENV_ROOT}/versions/${GBP_PYENV_DEFAULT_ENV}"
   eval "$(pyenv init - --no-push-path)"
   eval "$(pyenv virtualenv-init - | grep -v '^export PATH=')"
   if ! pyenv prefix ${GBP_PYENV_DEFAULT_ENV} >/dev/null 2>&1; then
      echo "Default Python environment ("${GBP_PYENV_DEFAULT_ENV}") not found ... initializing ..."
      pyenv install -s ${GBP_PYENV_DEFAULT_VERSION}
      pyenv virtualenv ${GBP_PYENV_DEFAULT_VERSION} ${GBP_PYENV_DEFAULT_ENV}
      if ! pyenv prefix ${GBP_PYENV_DEFAULT_ENV} >/dev/null 2>&1; then
         if [[ -L "${default_pyenv_env_link}" && ! -e "${default_pyenv_env_link}" ]]; then
            rm "${default_pyenv_env_link}"
            pyenv virtualenv ${GBP_PYENV_DEFAULT_VERSION} ${GBP_PYENV_DEFAULT_ENV}
         fi
      fi
      pyenv global ${GBP_PYENV_DEFAULT_ENV}
   fi
   pyenv activate ${GBP_PYENV_DEFAULT_ENV} 2>/dev/null
fi
unset PYENV_VERSION
unset default_pyenv_env_link

# Create aliases
source ${GBP_HOME}/.alias.bash

# Set the prompt (if setprompt is defined; generally not if we're not in zsh)
# 'setprompt' is set as an alias in .alias.bash
if [ -n "$ZSH_VERSION" ]; then
    if [ ! `alias | grep "setprompt" | wc -l` = 0 ]; then
        setprompt
    fi
else
    if [ `type -t setprompt` ]; then
        setprompt
    fi
fi

# Configure Fuzzy Finder (fzf)
if [ -n "$ZSH_VERSION" ]; then
    [ -f ${GBP_HOME}/.fzf.zsh ] && source ${GBP_HOME}/.fzf.zsh
else
    [ -f ${GBP_HOME}/.fzf.bash ] && source ${GBP_HOME}/.fzf.bash
fi

# Tab completion for juliaup and julia channel selection
if [ -n "${BASH_VERSION:-}" ] && [ -f "${GBP_HOME}/.julia/juliaup/completions/bash.sh" ]; then
    source "${GBP_HOME}/.julia/juliaup/completions/bash.sh"
fi

# Eliminate duplicates in paths
if [ -n "$ZSH_VERSION" ]; then
   typeset -aU cdpath fpath path
fi

if [ "$_gbp_debug" = .bashrc ]; then
    trap - ERR
    unset _gbp_debug
fi
