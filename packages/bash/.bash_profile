# vim:syntax=sh
# vim:filetype=sh

# Login shells read this file instead of .bashrc (bash only falls back to
# ~/.profile when no .bash_profile exists).  Load the Environment file, then
# the Interactive file (see ADR 0003); both sit beside this file.

# GBPENV_DEBUG=1: report each failing startup command (see .bashrc)
if [ -n "$GBPENV_DEBUG" ] && [ -z "$_gbp_debug" ]; then
    _gbp_debug=.bash_profile
    trap 'echo "gbpEnv: status $? from \"$BASH_COMMAND\" at ${BASH_SOURCE[0]}:$LINENO" >&2' ERR
fi

_gbp_login_dir=$(dirname "${BASH_SOURCE[0]}")
. "$_gbp_login_dir/.profile"
. "$_gbp_login_dir/.bashrc"
unset _gbp_login_dir

if [ "$_gbp_debug" = .bash_profile ]; then
    trap - ERR
    unset _gbp_debug
fi

# Login action: run interactive logins to remote (non-Mac) hosts in tmux
if [[ $- == *i* && $GBP_OS != Mac ]]; then
    gbp_tmux_attach
fi
