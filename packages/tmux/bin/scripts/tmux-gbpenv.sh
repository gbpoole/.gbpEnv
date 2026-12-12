#!/usr/bin/env bash
# vim:syntax=sh
# vim:filetype=sh

# The status line's gbpEnv item: whether the Login report would show
# anything, as a red cross in bold ('gbpEnv ✗'), or a tick when all is well
# ('gbpEnv ✓').  A click on it, or <prefix>-e, runs 'gbpenv fix' in a
# popup.
#
#     tmux-gbpenv.sh status          print the item, in tmux's style codes
#     tmux-gbpenv.sh popup <client>  open the popup on tmux client <client>
#     tmux-gbpenv.sh fix [<client>]  run 'gbpenv fix' (in the popup), then
#                                    redraw <client>'s status line
#
# tmux runs 'status' every status-interval, so it only reads files, as the
# Login report does, and never starts the update check.

# This script's real location, in the repo (bin/scripts links to it)
self=${BASH_SOURCE[0]}
while [ -L "$self" ]; do
    link=$(readlink "$self")
    case $link in
        /*) self=$link ;;
        *) self=$(dirname "$self")/$link ;;
    esac
done
self=$(cd "$(dirname "$self")" && pwd -P)/$(basename "$self")
repo=$(cd "$(dirname "$self")/../../../.." && pwd -P)
export GBP_HOME=${GBP_HOME:-$(dirname "$repo")}

case ${1:-} in
    status)
        # The Options, as .profile sets them, for the checks that read them
        [ -f "$GBP_HOME/.gbpenv-config.local" ] && . "$GBP_HOME/.gbpenv-config.local"
        . "$repo/packages/bash/.gbpenv-config"
        . "$repo/packages/bin/bin/lib/palette.sh"
        . "$repo/packages/bin/bin/lib/gbpenv-checks.sh"
        _gbpenv_init
        all_well=true
        for name in $gbpenv_checks; do
            gbpenv_check $name
            [ -z "$_gbpenv_msg" ] || { all_well=false; break; }
        done
        gbp_palette_glyphs
        for role in ok error text; do
            gbp_palette_hex $role
            eval "$role=\$(printf '%s' \"\$_gbp_hex\" | tr A-F a-f)"
        done
        if [ $all_well = true ]; then
            item="#[fg=$text]gbpEnv #[fg=$ok]$_gbp_g_ok"
        else
            item="#[fg=$text,bold]gbpEnv #[fg=$error]$_gbp_g_error#[nobold]"
        fi
        printf '%s\n' "$item"
        ;;
    popup)
        tmux display-popup -c "$2" -E -w 80% -h 70% -T ' gbpEnv ' "'$self' fix '$2'"
        ;;
    fix)
        "$repo/packages/bin/bin/gbpenv" fix
        printf '\nPress a key to close. '
        read -r -s -n 1
        [ -n "${2:-}" ] && tmux refresh-client -t "$2" -S
        ;;
    *)
        sed -n '5,16s/^# \{0,1\}//p' "$self"
        exit 2
        ;;
esac
