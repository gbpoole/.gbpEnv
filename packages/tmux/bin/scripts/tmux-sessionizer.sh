#!/usr/bin/env bash
# vim:syntax=sh
# vim:filetype=sh

# tmux-sessionizer: pick a project and go to its tmux session, making one
# (in that directory) if there isn't one.  <prefix>-f runs it in a popup,
# the 't' alias from a shell.  (After ThePrimeagen's tmux-sessionizer.)
#
#     tmux-sessionizer.sh            pick from tmux's sessions and the projects
#     tmux-sessionizer.sh <dir>      go to <dir>'s session without asking
#     tmux-sessionizer.sh --list     print the list it picks from
#     tmux-sessionizer.sh --name-session <session>
#                                    rename a session to after its directory
#                                    (tmux runs it for one it has numbered)
#
# The projects are the directories the GBP_TMUX_SESSIONIZER_PATHS Option
# names, in entries separated by ';':
#
#     <dir>:<depth>[:<name>]
#         depth 0    <dir> itself (its session called <name>, if given)
#         depth N    the git repos in <dir>, up to N levels down
#         depth -N   every directory in <dir> up to N levels down, and repos
#     !<dir>         leave <dir> out
#
# A leading ~ is the home directory, and an entry with no depth has depth 1.
# A new session sources the project's .tmux-sessionizer.sh, if it has one,
# or else ${GBP_HOME}/.tmux-sessionizer.sh.

# This script's real location, in the repo (bin/scripts links to it)
self=${BASH_SOURCE[0]}
while [ -L "$self" ]; do
    link=$(readlink "$self")
    case $link in
        /*) self=$link ;;
        *) self=$(dirname "$self")/$link ;;
    esac
done
repo=$(cd "$(dirname "$self")/../../../.." && pwd -P)
GBP_HOME=${GBP_HOME:-$(dirname "$repo")}

# The Option, as .profile would set it, when the tmux server didn't inherit it
if [ -z "${GBP_TMUX_SESSIONIZER_PATHS+x}" ]; then
    [ -f "$GBP_HOME/.gbpenv-config.local" ] && . "$GBP_HOME/.gbpenv-config.local"
    [ -f "$repo/packages/bash/.gbpenv-config" ] && . "$repo/packages/bash/.gbpenv-config"
fi

# tmux, with this install's config where tmux wouldn't find it
tm() {
    if [ "$GBP_HOME" != "$HOME" ]; then
        tmux -f "$GBP_HOME/.tmux.conf" "$@"
    else
        tmux "$@"
    fi
}

# The directories entry $1 names, a line each, and with $2 'name' the
# session name it gives them (for depth 0), after a tab
entry_dirs() {
    local entry=$1 dir depth=1 name= rest
    dir=${entry%%:*}
    if [ "$dir" != "$entry" ]; then
        rest=${entry#*:}
        depth=${rest%%:*}
        [ "$depth" != "$rest" ] && name=${rest#*:}
    fi
    case $dir in "~") dir=$HOME ;; "~/"*) dir=$HOME/${dir#"~/"} ;; esac
    [ "$dir" = / ] || dir=${dir%/}
    [ -d "$dir" ] || return 0
    case $depth in
        0) printf '%s\t%s\n' "$dir" "$name"; return ;;
        -*)
            find "$dir" -mindepth 1 -maxdepth "${depth#-}" -name '.*' -prune -o -type d -print 2> /dev/null ;;
    esac
    # git repos: their .git up to one level further down
    find "$dir" -maxdepth "$(( ${depth#-} + 1 ))" -name .git 2> /dev/null | sed 's|/\.git$||'
}

# The list to pick from: '<shown>\t<session or dir>\t<name>' a line, tmux's
# sessions first, then the projects
list() {
    local entry dir name excludes= current= shown tilde='~' IFS=';'
    [ -n "${TMUX:-}" ] && current=$(tm display-message -p '#S' 2> /dev/null)
    tm list-sessions -F '#{session_name}' 2> /dev/null | while IFS= read -r name; do
        shown="$_c_accent$name$_c_reset"
        [ "$name" = "$current" ] && shown="$shown $_c_dim(this one)$_c_reset"
        printf '%s\tsession:%s\t%s\n' "$shown" "$name" "$name"
    done
    for entry in $GBP_TMUX_SESSIONIZER_PATHS; do
        case $entry in
            '!'*) dir=${entry#!}; dir=${dir%%:*}
                  case $dir in "~") dir=$HOME ;; "~/"*) dir=$HOME/${dir#"~/"} ;; esac
                  excludes="$excludes${dir%/}"$'\n' ;;
        esac
    done
    for entry in $GBP_TMUX_SESSIONIZER_PATHS; do
        case $entry in '!'*|'') continue ;; esac
        entry_dirs "$entry"
    done | sort -t $'\t' -k1,1 -u | while IFS=$'\t' read -r dir name; do
        grep -qxF -- "$dir" <<< "$excludes" && continue
        shown=${dir/#$HOME/$tilde}
        [ -n "$name" ] && shown="$_c_accent$name$_c_reset $shown"
        printf '%s\tdir:%s\t%s\n' "$shown" "$dir" "$name"
    done
}

# A tmux session name for directory $1 (named $2, if given): its name, or
# 'home' for the home directory, with what tmux won't take in a name ('.'
# and ':') and spaces made '_'
session_name() {
    local name=${2:-${1##*/}}
    [ -z "${2:-}" ] && [ "$1" = "$HOME" ] && name=home
    name=$(printf '%s' "$name" | tr -c 'A-Za-z0-9_-' '_')
    echo "${name:-session}"
}

# Whether there is a session called $1 (has-session: display-message
# falls back to the current session for one that isn't there)
has_session() { tm has-session -t "=$1" 2> /dev/null; }

# Rename session $1 to after its directory (as a new session from here
# would be called), numbered if that's taken
name_session() {
    local path base name n=1
    path=$(tm display-message -p -t "=$1:" '#{session_path}' 2> /dev/null) || return
    base=$(session_name "$path")
    name=$base
    while has_session "$name"; do
        n=$((n + 1))
        name=${base}_$n
    done
    tm rename-session -t "=$1" "$name"
}

# Go to session $1: switch this client to it inside tmux, else attach
go_to() {
    if [ -n "${TMUX:-}" ]; then
        tm switch-client -t "=$1"
    else
        tm attach-session -t "=$1"
    fi
}

# Go to directory $1's session (named $2, if given), making it if needed.
# A session of that name in another directory gets a number added.
open_dir() {
    local dir=$1 base name n=1 path
    base=$(session_name "$dir" "${2:-}")
    name=$base
    while has_session "$name"; do
        path=$(tm display-message -p -t "=$name:" '#{session_path}' 2> /dev/null)
        [ "$path" = "$dir" ] && { go_to "$name"; return; }
        n=$((n + 1))
        name=${base}_$n
    done
    tm new-session -d -s "$name" -c "$dir" || return
    if [ -f "$dir/.tmux-sessionizer.sh" ]; then
        tm send-keys -t "=$name:" "source '$dir/.tmux-sessionizer.sh'" C-m
    elif [ -f "$GBP_HOME/.tmux-sessionizer.sh" ]; then
        tm send-keys -t "=$name:" "source '$GBP_HOME/.tmux-sessionizer.sh'" C-m
    fi
    go_to "$name"
}

# The Palette's colours for the list, and fzf's
_c_accent= _c_dim= _c_reset= fzf_colours=
if [ -f "$repo/packages/bin/bin/lib/palette.sh" ]; then
    . "$repo/packages/bin/bin/lib/palette.sh"
    gbp_palette_colours "${GBPENV_COLOUR:-auto}"
    _c_accent=$_gbp_c_accent _c_dim=$_gbp_c_dim _c_reset=$_gbp_c_reset
    fzf_colours=$gbp_palette_fzf
fi

case ${1:-} in
    -h|--help) sed -n '/^# tmux-sessionizer:/,/^$/p' "$self" | sed 's/^# \{0,1\}//'; exit 0 ;;
    --list) list; exit ;;
    --name-session) name_session "${2:?usage: tmux-sessionizer.sh --name-session <session>}"; exit ;;
    '') ;;
    *)
        [ -d "$1" ] || { echo "tmux-sessionizer: no directory $1" >&2; exit 2; }
        open_dir "$(cd "$1" && pwd)"
        exit ;;
esac

command -v fzf > /dev/null 2>&1 || { echo "tmux-sessionizer: needs fzf" >&2; exit 1; }
# (the list is shown in colour whatever fzf's output is)
_c_accent= _c_dim= _c_reset=
if [ -n "$fzf_colours" ]; then
    gbp_palette_colours always
    _c_accent=$_gbp_c_accent _c_dim=$_gbp_c_dim _c_reset=$_gbp_c_reset
fi
# (newer fzf's options only where it lists them, as the gbpenv menu does)
opts=(--ansi --delimiter=$'\t' --with-nth=1 --layout=reverse --no-multi --info=hidden
      --prompt='session ❯ ' --pointer='▸')
[ -n "$fzf_colours" ] && opts+=("$fzf_colours")
help=$(fzf --help 2> /dev/null)
case $help in *--gutter=*) opts+=(--gutter=' ') ;; esac
case $help in *--no-separator*) opts+=(--no-separator) ;; esac
case $help in *--ghost=*) opts+=(--ghost='a session, or a project to start one in') ;; esac
picked=$(list | fzf "${opts[@]}") || exit 0
target=$(cut -d$'\t' -f2 <<< "$picked")
name=$(cut -d$'\t' -f3 <<< "$picked")
case $target in
    session:*) go_to "${target#session:}" ;;
    dir:*) open_dir "${target#dir:}" "$name" ;;
esac
