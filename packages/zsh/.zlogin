#!/usr/bin/env zsh
# vim:syntax=zsh
# vim:filetype=zsh

# Execute code in the background to not affect the current session
{
    # Compile zcompdump, if modified, to increase startup speed.
    zcompdump="${ZDOTDIR:-$HOME}/.zcompdump"
    if [[ -s "$zcompdump" && (! -s "${zcompdump}.zwc" || "$zcompdump" -nt "${zcompdump}.zwc") ]]; then
        zcompile "$zcompdump"
    fi
} &!

# End the GBPENV_DEBUG trace (see .zshenv)
if [[ -n $_gbp_debug ]]; then
    unsetopt xtrace
    unset _gbp_debug
fi

# Login action: the Login report, saying what about the install needs
# attention (bin/lib/gbpenv-checks.sh; the GBP_LOGIN_REPORT Option)
if [[ -o interactive && $GBP_LOGIN_REPORT == true && -f ${GBP_HOME}/bin/lib/gbpenv-checks.sh ]]; then
    source ${GBP_HOME}/bin/lib/gbpenv-checks.sh && gbpenv_report
fi

# Login action: run interactive logins to remote (non-Mac) hosts in tmux
if [[ -o interactive && $OSTYPE != darwin* ]]; then
    gbp_tmux_attach
fi
