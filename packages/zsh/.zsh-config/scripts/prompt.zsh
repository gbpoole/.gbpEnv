#!/usr/bin/env zsh
# vim:syntax=zsh
# vim:filetype=zsh

# gbpPrompt sets the prompt when its plugin loads (plugins.zsh).  Without
# it (its plugin missing), a plain prompt: the directory, then % (or #), red
# after a failed command.
if (( ! $+functions[prompt_gbpPrompt_setup] )); then
    PROMPT='%F{blue}%~%f %(?.%F{magenta}.%F{red})%#%f '
fi

# Load the theme system, for 'prompt'
autoload -U promptinit && promptinit

# -----------------------------------------------
# for dynamic named directories
setopt prompt_subst
setopt auto_name_dirs

export CLICOLOR=1

# precmd is called just before the prompt is printed
precmd () {
  # Draw an underlined blank line
  local fg_cyan=%{$'\e[0;36m'%}
  local reset_color=%{$'\e[00m'%}
  print -Pn "${fg_cyan}%U${(r:$COLUMNS:: :)}%u%{$reset_color%}"
}

# preexec is called just before any command line is executed
preexec () {

  # Draw a blank line
  print 
}

# Prompt symbol
export GBPPROMPT_PROMPT_PRESYMBOL="╰"
export PURE_PROMPT_SYMBOL=""

# or use pre_cmd, see man zshcontrib
autoload -Uz vcs_info
vcs_info_wrapper() {
  vcs_info
  echo 
  if [ -n "$vcs_info_msg_0_" ]; then
    echo "%{$fg[grey]%}${vcs_info_msg_0_}%{$reset_color%}$del"
  fi
}

# prompt for vi mode
function zle-line-init zle-keymap-select {
    RPROMPT=""
    VIM_PROMPT="%{$fg_bold[yellow]%} [% NORMAL]% %{$reset_color%}"
    RPROMPT="${${KEYMAP/vicmd/$VIM_PROMPT}/(main|viins)/} $(vcs_info_wrapper) $EPS1"
    zle reset-prompt
}
zle -N zle-line-init
zle -N zle-keymap-select

# Set colours with zstyle :prompt:pure:<name> color <colour>, e.g.
#     zstyle :prompt:pure:pyenv:global color red
# gbpPrompt's defaults differ from Pure's for: conda 35, execution_time red,
# git:arrow 226, git:branch 208, git:branch:cached 172, git:dirty 226,
# host 75, path 218, prompt:preprompt 218, prompt:success green, pyenv 47,
# pyenv:global red, user 81, user:root 198.  Pure's readme lists the others.
