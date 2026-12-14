#!/bin/bash
# vim:syntax=sh
# vim:filetype=sh

# The bash Interactive file (see ADR 0003).  ssh also runs it for remote
# commands, and job scripts may source it, so it loads the Environment file
# before returning early from non-interactive shells.

# GBPENV_DEBUG=1: report each failing startup command, and carry on.  The
# first startup file to run owns the trap and removes it when it finishes.
if [ -n "$GBPENV_DEBUG" ] && [ -z "$_gbp_debug" ]; then
    _gbp_debug=.bashrc
    trap 'echo "gbpEnv: status $? from \"$BASH_COMMAND\" at ${BASH_SOURCE[0]}:$LINENO" >&2' ERR
fi

# Load the Environment file unless this shell inherited it
if [ -z "$GBP_ENV_LOADED" ]; then
    . "$(dirname "${BASH_SOURCE[0]}")/.profile"
fi

# The rest is for interactive shells only
case $- in
    *i*) ;;
    *)
        if [ "$_gbp_debug" = .bashrc ]; then
            trap - ERR
            unset _gbp_debug
        fi
        return 0
        ;;
esac

# Aliases and other setup shared with zsh
. "${GBP_HOME}/.shrc"

# The prompt, in the Palette's colours (docs/palette.md): host, directory,
# then a symbol, red after a failed command; the user too on accounts
# gbpEnv doesn't own (shared accounts).  The host is in the 'info' colour
# inside gbpEnv's Docker environment.  Plain where the terminal is 'dumb'.
if [ -n "$TERM" ] && [ "$TERM" != "dumb" ] && [ -f "${GBP_HOME}/bin/lib/palette.sh" ]; then
    . "${GBP_HOME}/bin/lib/palette.sh"
    gbp_palette_colours always
    gbp_palette_glyphs
    if [ "$_gbp_g_ok" = ok ]; then _gbp_ps1_symbol='>'; else _gbp_ps1_symbol='❯'; fi
    if [ "$GBPDOCKER_ENV" = "ON" ]; then _gbp_ps1_host=$_gbp_c_info; else _gbp_ps1_host=$_gbp_c_prompt_host; fi
    # The symbol's colour, set from the last command's status before each prompt
    _gbp_ps1_status() {
        if [ $? -eq 0 ]; then _gbp_ps1_colour=$_gbp_c_ok; else _gbp_ps1_colour=$_gbp_c_error; fi
    }
    case ";${PROMPT_COMMAND:-};" in
        *";_gbp_ps1_status;"*) ;;
        *) PROMPT_COMMAND="_gbp_ps1_status${PROMPT_COMMAND:+;$PROMPT_COMMAND}" ;;
    esac
    PS1="\[$_gbp_ps1_host\]\h\[$_gbp_c_reset\] \[$_gbp_c_prompt_path\]\W\[$_gbp_c_reset\] "
    PS1+='\[$_gbp_ps1_colour\]'"$_gbp_ps1_symbol"'\[$_gbp_c_reset\] '
    if [ "$GBP_HOME" != "$HOME" ]; then
        PS1="\[$_gbp_c_prompt_user\]\u\[$_gbp_c_reset\]@$PS1"
    fi
fi

# Timestamps in history, coloured from the Palette where the prompt is
export HISTTIMEFORMAT="${_gbp_c_dim:-}%d/%m/%y ${_gbp_c_accent:-}%T${_gbp_c_reset:-} "
# A command typed with a leading space (' export TOKEN=...') stays out of the
# history, as zsh's HIST_IGNORE_SPACE does
case ":${HISTCONTROL:-}:" in
    *:ignorespace:* | *:ignoreboth:*) ;;
    *) HISTCONTROL=${HISTCONTROL:+$HISTCONTROL:}ignorespace ;;
esac

# Fuzzy Finder (fzf)'s key bindings and completion, from the fzf on PATH
# (0.48 and later print their own), so they match it; an older one's come
# from the file its installer wrote
if command -v fzf > /dev/null 2>&1 && _gbp_fzf=$(fzf --bash 2> /dev/null); then
    eval "$_gbp_fzf"
elif [ -f ${GBP_HOME}/.fzf.bash ]; then
    source ${GBP_HOME}/.fzf.bash
fi
unset _gbp_fzf

# Tab completion for gbpenv: the script lists the candidates for the word
# after those already typed, each '<word>:<description>'
_gbpenv_complete() {
    # (the words before IFS changes: bash 3.2 joins a slice with it)
    local -a before=("${COMP_WORDS[@]:1:COMP_CWORD-1}")
    local IFS=$'\n' line words=
    for line in $(command gbpenv __complete "${before[@]}" 2> /dev/null); do
        words+=${line%%:*}$'\n'
    done
    COMPREPLY=($(compgen -W "$words" -- "${COMP_WORDS[COMP_CWORD]}"))
}
complete -F _gbpenv_complete gbpenv

# Tab completion for juliaup and julia channel selection
if [ -f "${GBP_HOME}/.julia/juliaup/completions/bash.sh" ]; then
    source "${GBP_HOME}/.julia/juliaup/completions/bash.sh"
fi

if [ "$_gbp_debug" = .bashrc ]; then
    trap - ERR
    unset _gbp_debug
fi
