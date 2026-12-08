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

# Set the prompt, unless the terminal is 'dumb'
if [ -n "$TERM" ] && [ "$TERM" != "dumb" ]; then
    # Set control sequences for prompt
    # pmt_black=$(tput setaf   0)
    pmt_red=$(tput setaf     1)
    pmt_green=$(tput setaf   2)
    pmt_blue=$(tput setaf    4)
    pmt_magenta=$(tput setaf 5)
    pmt_cyan=$(tput setaf    6)
    pmt_reset=$(tput sgr0)
    pmt_hst=$(hostname -s)
    pmt_usr=$(whoami)

    # Set terminal prompt color
    if [ "$GBPDOCKER_ENV" = "ON" ]; then
        export pmt_colour=$pmt_cyan
        export usr_colour=$pmt_blue
    else
        export pmt_colour=$pmt_red
        export usr_colour=$pmt_magenta
    fi

    # Define the CLI prompt
    # Name the user only on accounts gbpEnv doesn't own (shared accounts)
    if [ "$GBP_HOME" = "$HOME" ]; then
        alias setprompt='export PS1="${pmt_colour}[${pmt_hst}: \W] > ${pmt_reset}"'
    else
        alias setprompt='export PS1="${pmt_colour}[${usr_colour}${pmt_usr}${pmt_colour}@${pmt_hst}: \W] > ${pmt_reset}"'
    fi
fi
# (in a separate command: bash reads a whole 'if' before running it, so an
# alias defined inside one isn't expanded there)
if alias setprompt > /dev/null 2>&1; then
    setprompt
fi

# Colour the timestamps in history
export HISTTIMEFORMAT="$pmt_green%d/%m/%y $pmt_blue%T$pmt_reset "

# Configure Fuzzy Finder (fzf); its bin dir is put on PATH by .profile
if [ -f ${GBP_HOME}/.fzf.bash ]; then
    source ${GBP_HOME}/.fzf.bash
fi

# Tab completion for juliaup and julia channel selection
if [ -f "${GBP_HOME}/.julia/juliaup/completions/bash.sh" ]; then
    source "${GBP_HOME}/.julia/juliaup/completions/bash.sh"
fi

if [ "$_gbp_debug" = .bashrc ]; then
    trap - ERR
    unset _gbp_debug
fi
