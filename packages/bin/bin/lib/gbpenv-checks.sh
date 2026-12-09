# vim:syntax=sh
# vim:filetype=sh

# The checks behind the Login report and 'gbpenv fix': what about this
# install needs attention.  Sourced by bash and zsh, so valid in both.
#
# Each check is a function _gbpenv_check_<name> which, when it finds a
# problem, sets
#     _gbpenv_msg   the report line
#     _gbpenv_fix   shell code that fixes it, run from ${GBP_HOME} (empty
#                   when it must be dealt with by hand)
#     _gbpenv_est   roughly how long the fix takes
#     _gbpenv_slow  1 when the fix is slow enough to skip unless asked for
# and otherwise leaves _gbpenv_msg empty.  The checks read only files (and
# 'git ls-tree'), so the report is quick and works offline.  What needs the
# network, whether gbpEnv or a Pin is behind its upstream, comes from the
# status file that gbpenv_refresh writes in the background, at most once a
# day, when the GBP_UPDATE_CHECK Option is on.
gbpenv_checks="plugins pins update update_check update_age migrate brew plugins_upstream"

# This file, for running gbpenv_refresh in the background
if [ -n "$ZSH_VERSION" ]; then
    eval '_gbpenv_lib=${${(%):-%x}:A}'
else
    _gbpenv_lib=${BASH_SOURCE[0]}
fi

# Set the paths and the time, and read the status file
_gbpenv_init() {
    _gbpenv_repo=${GBP_HOME}/.gbpEnv
    _gbpenv_cache=${GBP_HOME}/.cache/gbpenv
    _gbpenv_zsh=${_gbpenv_repo}/packages/zsh/.zsh-config
    if [ -n "$ZSH_VERSION" ]; then
        zmodload -F zsh/datetime p:EPOCHSECONDS 2> /dev/null
    fi
    _gbpenv_now=${EPOCHSECONDS:-$(date +%s)}
    _gbpenv_s_checked= _gbpenv_s_head= _gbpenv_s_upstream= _gbpenv_s_ahead=0
    _gbpenv_s_behind=0 _gbpenv_s_plugins_behind= _gbpenv_s_error= _gbpenv_s_last_ok=
    [ -f "$_gbpenv_cache/status" ] || return 0
    local key value
    while IFS='=' read -r key value; do
        case $key in
            checked|head|upstream|ahead|behind|plugins_behind|error|last_ok)
                eval "_gbpenv_s_$key=\$value" ;;
        esac
    done < "$_gbpenv_cache/status"
}

# Set _gbpenv_head_sha to the commit checked out in the repo, from git's files
_gbpenv_head() {
    local ref sha name
    _gbpenv_head_sha=
    [ -f "$_gbpenv_repo/.git/HEAD" ] || return 0
    read -r ref < "$_gbpenv_repo/.git/HEAD"
    case $ref in
        "ref: "*)
            ref=${ref#ref: }
            if [ -f "$_gbpenv_repo/.git/$ref" ]; then
                read -r _gbpenv_head_sha < "$_gbpenv_repo/.git/$ref"
            elif [ -f "$_gbpenv_repo/.git/packed-refs" ]; then
                while read -r sha name; do
                    if [ "$name" = "$ref" ]; then
                        _gbpenv_head_sha=$sha
                        break
                    fi
                done < "$_gbpenv_repo/.git/packed-refs"
            fi ;;
        *) _gbpenv_head_sha=$ref ;;
    esac
}

# Set _gbpenv_days to the whole days since epoch time $1
_gbpenv_days_since() { _gbpenv_days=$(( (_gbpenv_now - $1) / 86400 )); }

# Set _gbpenv_pins to the Pins of the submodules at the commit checked out,
# a line '<commit> <path>' each.  They are read from the copy that
# gbpenv_save_pins keeps for that commit, so that the report needn't start
# git; just after the commit changes, they come from git itself.
_gbpenv_read_pins() {
    [ -n "$ZSH_VERSION" ] && setopt local_options sh_word_split
    local key eq sub subs= line saved=
    _gbpenv_pins=
    _gbpenv_head
    if [ -n "$_gbpenv_head_sha" ] && [ -f "$_gbpenv_cache/pins" ]; then
        while read -r line; do
            if [ -z "$saved" ]; then
                [ "$line" = "head $_gbpenv_head_sha" ] || break
                saved=1
            else
                _gbpenv_pins="$_gbpenv_pins$line
"
            fi
        done < "$_gbpenv_cache/pins"
        [ -n "$saved" ] && return 0
    fi
    [ -f "$_gbpenv_repo/.gitmodules" ] || return 0
    while read -r key eq sub; do
        [ "$key" = path ] && subs="$subs $sub"
    done < "$_gbpenv_repo/.gitmodules"
    _gbpenv_pins=$(git -C "$_gbpenv_repo" ls-tree HEAD -- $subs 2> /dev/null \
        | while read -r mode type sha sub; do
              [ "$type" = commit ] && echo "$sha $sub"
          done)
}

# Keep a copy of the Pins at the commit checked out, for the report.  Run
# by the update check and by 'make init' and 'make update'.
gbpenv_save_pins() {
    _gbpenv_init
    mkdir -p "$_gbpenv_cache" || return 1
    rm -f "$_gbpenv_cache/pins"
    _gbpenv_read_pins
    [ -n "$_gbpenv_head_sha" ] || return 0
    { echo "head $_gbpenv_head_sha"; printf '%s\n' "$_gbpenv_pins"; } > "$_gbpenv_cache/pins.tmp" \
        && mv "$_gbpenv_cache/pins.tmp" "$_gbpenv_cache/pins"
}

# Zsh plugins whose submodules aren't initialised
_gbpenv_check_plugins() {
    local name missing=
    [ -f "$_gbpenv_zsh/plugins-list" ] || return 0
    while read -r name; do
        name=${name%%[#]*}
        name=${name//[[:space:]]/}
        case $name in ''|compinit) continue ;; esac
        [ -e "$_gbpenv_zsh/plugins/$name/.git" ] || missing="$missing $name"
    done < "$_gbpenv_zsh/plugins-list"
    [ -n "$missing" ] || return 0
    _gbpenv_msg="Zsh plugins missing:$missing"
    _gbpenv_fix="make -f .gbpEnv/Makefile submodules-init"
    _gbpenv_est="~1 min"
}

# Other submodules missing, or not at their Pins (e.g. after a 'git pull'
# without 'make update').  One with a branch checked out is being worked
# on, so it is left alone.
_gbpenv_check_pins() {
    local sha sub gitdir head off= offpaths=
    _gbpenv_read_pins
    while read -r sha sub; do
        [ -n "$sub" ] || continue
        if [ -f "$_gbpenv_repo/$sub/.git" ]; then
            read -r gitdir < "$_gbpenv_repo/$sub/.git"
            gitdir=${gitdir#gitdir: }
            case $gitdir in
                /*) ;;
                *) gitdir=$_gbpenv_repo/$sub/$gitdir ;;
            esac
            head=
            [ -f "$gitdir/HEAD" ] && read -r head < "$gitdir/HEAD"
            case $head in "ref: "*|"$sha") continue ;; esac
        else
            # Zsh plugins have their own check
            case $sub in packages/zsh/.zsh-config/plugins/*) continue ;; esac
        fi
        off="$off ${sub##*/}"
        offpaths="$offpaths $sub"
    done <<EOF
$_gbpenv_pins
EOF
    [ -n "$off" ] || return 0
    _gbpenv_msg="Submodules not at their Pins:$off"
    _gbpenv_fix="git -C .gbpEnv submodule update --init --recursive --$offpaths"
    _gbpenv_est="~1 min"
}

# gbpEnv behind (or diverged from) its upstream, as of the last update check
# against the commit still checked out
_gbpenv_check_update() {
    [ -n "$_gbpenv_s_upstream" ] || return 0
    _gbpenv_head
    [ "$_gbpenv_head_sha" = "$_gbpenv_s_head" ] || return 0
    [ "${_gbpenv_s_behind:-0}" -gt 0 ] || return 0
    if [ "${_gbpenv_s_ahead:-0}" -gt 0 ]; then
        _gbpenv_msg="gbpEnv has diverged from $_gbpenv_s_upstream ($_gbpenv_s_ahead local, $_gbpenv_s_behind upstream commits); merge it by hand"
    else
        _gbpenv_msg="gbpEnv update available: $_gbpenv_s_behind new commit(s) on $_gbpenv_s_upstream"
        _gbpenv_fix="make -f .gbpEnv/Makefile update"
        _gbpenv_est="~2 min"
    fi
}

# The update check hasn't succeeded for a week
_gbpenv_check_update_check() {
    local since
    [ "$GBP_UPDATE_CHECK" = true ] || return 0
    [ -n "$_gbpenv_s_error" ] || return 0
    since=${_gbpenv_s_last_ok:-0}
    _gbpenv_days_since "$since"
    [ "$_gbpenv_days" -ge 7 ] || return 0
    if [ "$since" -gt 0 ]; then
        _gbpenv_msg="No check for gbpEnv updates has worked for $_gbpenv_days days ($_gbpenv_s_error)"
    else
        _gbpenv_msg="No check for gbpEnv updates has worked yet ($_gbpenv_s_error)"
    fi
    _gbpenv_fix="gbpenv_refresh"
    _gbpenv_est="~10 s"
}

# Time since the last 'make update' (or 'make init')
_gbpenv_check_update_age() {
    local last=
    [ -f "$_gbpenv_cache/last-update" ] && read -r last < "$_gbpenv_cache/last-update"
    if [ -z "$last" ]; then
        _gbpenv_msg="No record of a 'make update' on this machine"
    else
        _gbpenv_days_since "$last"
        [ "$_gbpenv_days" -ge "${GBP_UPDATE_DAYS:-14}" ] || return 0
        _gbpenv_msg="Last 'make update' was $_gbpenv_days days ago"
    fi
    _gbpenv_fix="make -f .gbpEnv/Makefile update"
    _gbpenv_est="~2 min"
}

# Notices from the last Migration run, which only a person can act on
_gbpenv_check_migrate() {
    local n=0 line
    [ -s "$_gbpenv_cache/migrate-notices" ] || return 0
    while read -r line; do
        n=$((n + 1))
    done < "$_gbpenv_cache/migrate-notices"
    _gbpenv_msg="$n Migration notice(s) to act on"
    _gbpenv_fix="make -f .gbpEnv/Makefile migrate"
    _gbpenv_est="~5 s"
}

# Time since Homebrew last fetched its updates (macOS)
_gbpenv_check_brew() {
    local repo fetched=
    [ "$GBP_OS" = Mac ] || return 0
    for repo in "$HOMEBREW_REPOSITORY" /opt/homebrew /usr/local/Homebrew; do
        if [ -n "$repo" ] && [ -f "$repo/.git/FETCH_HEAD" ]; then
            fetched=$repo/.git/FETCH_HEAD
            break
        fi
    done
    [ -n "$fetched" ] || return 0
    # zsh reads the time itself; bash asks find
    if [ -n "$ZSH_VERSION" ] && zmodload -F zsh/stat b:zstat 2> /dev/null; then
        local -a mtime
        zstat -A mtime +mtime "$fetched" || return 0
        _gbpenv_days_since "${mtime[1]}"
        [ "$_gbpenv_days" -gt "${GBP_BREW_UPDATE_DAYS:-7}" ] || return 0
    else
        [ -n "$(find "$fetched" -mtime +"${GBP_BREW_UPDATE_DAYS:-7}" 2> /dev/null)" ] || return 0
    fi
    _gbpenv_msg="Homebrew not updated for over ${GBP_BREW_UPDATE_DAYS:-7} days"
    _gbpenv_fix="brew update && brew upgrade"
    _gbpenv_est="~10 min"
    _gbpenv_slow=1
}

# Zsh plugins whose upstreams have moved past their Pins, on the machine
# that moves the Pins, unless it has local commits not yet pushed
_gbpenv_check_plugins_upstream() {
    [ "$GBP_UPDATES_PINS" = true ] || return 0
    [ -n "$_gbpenv_s_plugins_behind" ] || return 0
    [ "${_gbpenv_s_ahead:-0}" -eq 0 ] || return 0
    _gbpenv_head
    [ "$_gbpenv_head_sha" = "$_gbpenv_s_head" ] || return 0
    _gbpenv_msg="Zsh plugins with newer upstream commits: ${_gbpenv_s_plugins_behind#,}"
    _gbpenv_fix="make -f .gbpEnv/Makefile zsh-plugins-update"
    _gbpenv_est="~3 min"
}

# Run check $1, setting the _gbpenv_* results
gbpenv_check() {
    _gbpenv_msg= _gbpenv_fix= _gbpenv_est= _gbpenv_slow=
    _gbpenv_check_$1
}

# The Login report: one line per problem, then how to fix them; nothing
# when all is well.  Starts a background update check when one is due.
gbpenv_report() {
    [ -n "$ZSH_VERSION" ] && setopt local_options sh_word_split
    local name n=0 lines=
    _gbpenv_init
    _gbpenv_start_refresh
    for name in $gbpenv_checks; do
        gbpenv_check $name
        [ -n "$_gbpenv_msg" ] || continue
        n=$((n + 1))
        lines="$lines  - $_gbpenv_msg
"
    done
    [ $n -gt 0 ] || return 0
    if [ $n -eq 1 ]; then
        echo "gbpEnv: 1 thing needs attention"
    else
        echo "gbpEnv: $n things need attention"
    fi
    printf '%s' "$lines"
    echo "  Run 'gbpenv fix' to deal with them."
}

# Start an update check in the background, unless one ran in the last day
# or is running
_gbpenv_start_refresh() {
    [ "$GBP_UPDATE_CHECK" = true ] || return 0
    command -v git > /dev/null 2>&1 || return 0
    if [ -n "$_gbpenv_s_checked" ] && [ $((_gbpenv_now - _gbpenv_s_checked)) -lt 86400 ]; then
        return 0
    fi
    [ -d "$_gbpenv_cache/refresh.lock" ] && return 0
    ( bash -c '. "$1" && gbpenv_refresh' gbpenv_refresh "$_gbpenv_lib" \
        > /dev/null 2>&1 < /dev/null & )
}

# git, failing rather than prompting or hanging when the network or the
# credentials aren't there
_gbpenv_git() {
    GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND='ssh -o BatchMode=yes -o ConnectTimeout=10' \
        git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=10 "$@"
}

# The update check: fetch gbpEnv's upstream and count the commits each side
# has, and, where GBP_UPDATES_PINS is on, ask each Zsh plugin's upstream for
# its latest commit.  Writes the status file the report reads.
gbpenv_refresh() {
    [ -n "$ZSH_VERSION" ] && setopt local_options sh_word_split
    local lock upstream counts ahead=0 behind=0 error= last_ok listing mode type sha sub latest
    local plugins_behind=
    _gbpenv_init
    lock=$_gbpenv_cache/refresh.lock
    mkdir -p "$_gbpenv_cache" || return 1
    if ! mkdir "$lock" 2> /dev/null; then
        # Another check is running, or one died: give up on it after an hour
        [ -n "$(find "$lock" -prune -mmin +60 2> /dev/null)" ] || return 0
    fi
    last_ok=$_gbpenv_s_last_ok
    upstream=$(git -C "$_gbpenv_repo" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2> /dev/null)
    if [ -n "$upstream" ]; then
        if _gbpenv_git -C "$_gbpenv_repo" fetch -q --no-recurse-submodules "${upstream%%/*}" > /dev/null 2>&1; then
            last_ok=$_gbpenv_now
            counts=$(git -C "$_gbpenv_repo" rev-list --left-right --count 'HEAD...@{u}' 2> /dev/null)
            ahead=${counts%%[[:space:]]*}
            behind=${counts##*[[:space:]]}
        else
            error="git fetch from ${upstream%%/*} failed"
        fi
    fi
    if [ "$GBP_UPDATES_PINS" = true ]; then
        listing=$(git -C "$_gbpenv_repo" ls-tree HEAD -- packages/zsh/.zsh-config/plugins/ 2> /dev/null)
        while read -r mode type sha sub; do
            [ "$type" = commit ] && [ -e "$_gbpenv_repo/$sub/.git" ] || continue
            latest=$(_gbpenv_git -C "$_gbpenv_repo/$sub" ls-remote origin HEAD 2> /dev/null)
            latest=${latest%%[[:space:]]*}
            if [ -z "$latest" ]; then
                error="${error:+$error; }no answer from ${sub##*/}'s upstream"
            elif [ "$latest" != "$sha" ]; then
                plugins_behind="$plugins_behind,${sub##*/}"
            fi
        done <<EOF
$listing
EOF
    fi
    gbpenv_save_pins
    printf 'checked=%s\nhead=%s\nupstream=%s\nahead=%s\nbehind=%s\nplugins_behind=%s\nerror=%s\nlast_ok=%s\n' \
        "$_gbpenv_now" "$_gbpenv_head_sha" "$upstream" "$ahead" "$behind" "$plugins_behind" \
        "$error" "$last_ok" > "$_gbpenv_cache/status.tmp" \
        && mv "$_gbpenv_cache/status.tmp" "$_gbpenv_cache/status"
    rmdir "$lock" 2> /dev/null
    return 0
}
