#!/usr/bin/env zsh
# vim:syntax=zsh
# vim:filetype=zsh

# The prompt: gbpPrompt, which its plugin sets up (plugins.zsh), in the
# Palette's colours (docs/palette.md), with a rule above each prompt.
# Without it (its plugin missing), a plain prompt: the directory, then %
# (or #), red after a failed command.
source ${GBP_HOME}/bin/lib/palette.sh
if (( $+functions[prompt_gbpPrompt_setup] )); then
    () {
        local key role
        # gbpPrompt's (Pure's) colour names, and the Palette role each takes
        for key role in \
            path prompt_path   git:branch prompt_branch   git:branch:cached dim \
            git:dirty prompt_git_status   git:arrow prompt_git_status \
            git:action warning   git:stash info   pyenv prompt_env \
            pyenv:global prompt_env_global   conda prompt_conda \
            execution_time prompt_time   user prompt_user   host prompt_host \
            user:root error   suspended_jobs error   prompt:success ok \
            prompt:error error   prompt:vicmd prompt_vicmd   prompt:preprompt rule \
            prompt:continuation dim   rule rule   custom:prefix dim   custom:suffix dim; do
            gbp_palette_hex $role && zstyle :prompt:pure:$key color $_gbp_hex
        done
    }
    zstyle :prompt:gbpPrompt:rule show yes
else
    gbp_palette_hex prompt_path; PROMPT="%F{$_gbp_hex}%~%f "
    gbp_palette_hex ok; PROMPT+="%(?.%F{$_gbp_hex}."
    gbp_palette_hex error; PROMPT+="%F{$_gbp_hex})%#%f "
fi

# Prompt symbols
export GBPPROMPT_PROMPT_PRESYMBOL="╰"
export PURE_PROMPT_SYMBOL=$''

# Load the theme system, for 'prompt'
autoload -U promptinit && promptinit

# For dynamic named directories
setopt prompt_subst
setopt auto_name_dirs

export CLICOLOR=1
