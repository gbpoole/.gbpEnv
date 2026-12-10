# vim:syntax=sh
# vim:filetype=sh

# The checks behind the Login report and 'gbpenv fix': what about this
# install needs attention.  Sourced by bash and zsh, so valid in both.
#
# Each check is a function _gbpenv_check_<name> which, when it finds a
# problem, sets
#     _gbpenv_msg    the report line
#     _gbpenv_level  'warning' (act now) or 'info' (when convenient)
#     _gbpenv_fix    shell code that fixes it, run from ${GBP_HOME} (empty
#                    when it must be dealt with by hand)
#     _gbpenv_job    what the fix does, by the name its run times are kept
#                    under, then a space and a guess in seconds for before
#                    it has run (see _gbpenv_estimate)
#     _gbpenv_slow   1 when the fix is slow enough to skip unless asked for
# and otherwise leaves _gbpenv_msg empty.  The checks read only files (and
# 'git ls-tree'), so the report is quick and works offline.  What needs the
# network, whether gbpEnv or a Pin is behind its upstream, comes from the
# status file that gbpenv_refresh writes in the background, at most once a
# day, when the GBP_UPDATE_CHECK Option is on, and, on the machine that
# moves the Pins, whether newer releases of the pinned Dependencies exist.
gbpenv_checks="deps_manual deps plugins pins update update_check update_age migrate brew plugins_upstream deps_upstream"

# This file, for running gbpenv_refresh in the background
if [ -n "$ZSH_VERSION" ]; then
    eval '_gbpenv_lib=${${(%):-%x}:A}'
else
    _gbpenv_lib=${BASH_SOURCE[0]}
fi
. "${_gbpenv_lib%/*}/palette.sh"
. "${_gbpenv_lib%/*}/deps.sh"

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
    _gbpenv_s_behind=0 _gbpenv_s_plugins_behind= _gbpenv_s_deps_behind= _gbpenv_s_error= _gbpenv_s_last_ok=
    local key value
    # How long each fix's job took, its last few runs: '<job> <seconds>...'
    if [ -f "$_gbpenv_cache/durations" ]; then
        while read -r key value; do
            case $key in
                *[!a-z_]*|'') ;;
                *) eval "_gbpenv_d_$key=\$value" ;;
            esac
        done < "$_gbpenv_cache/durations"
    fi
    [ -f "$_gbpenv_cache/status" ] || return 0
    while IFS='=' read -r key value; do
        case $key in
            checked|head|upstream|ahead|behind|plugins_behind|deps_behind|error|last_ok)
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

# Set _gbpenv_w to '$1 $2', with $2 made plural ($3, or $2 plus 's') unless
# $1 is 1
_gbpenv_count() {
    if [ "$1" -eq 1 ]; then
        _gbpenv_w="$1 $2"
    else
        _gbpenv_w="$1 ${3:-${2}s}"
    fi
}

# Set _gbpenv_est to roughly how long job $1 takes ('~2 min'): the median
# of its last few runs on this machine, or guess $2 (seconds) before any
_gbpenv_estimate() {
    [ -n "$ZSH_VERSION" ] && setopt local_options sh_word_split
    local times x y lt le k=0 n=0 secs=$2
    eval "times=\${_gbpenv_d_$1:-}"
    if [ -n "$times" ]; then
        for x in $times; do n=$((n + 1)); done
        k=$(( (n - 1) / 2 ))
        for x in $times; do
            lt=0 le=0
            for y in $times; do
                [ "$y" -lt "$x" ] && lt=$((lt + 1))
                [ "$y" -le "$x" ] && le=$((le + 1))
            done
            if [ $lt -le $k ] && [ $k -lt $le ]; then
                secs=$x
                break
            fi
        done
    fi
    if [ "$secs" -lt 60 ]; then
        _gbpenv_est="~$(( secs < 1 ? 1 : secs )) s"
    else
        _gbpenv_est="~$(( (secs + 30) / 60 )) min"
    fi
}

# Record that job $1 just took $2 seconds, keeping its last 5 runs
gbpenv_record_duration() {
    [ -n "$ZSH_VERSION" ] && setopt local_options sh_word_split
    local job=$1 secs=$2 key times out=
    _gbpenv_init
    mkdir -p "$_gbpenv_cache" || return 1
    eval "times=\${_gbpenv_d_$job:-}"
    set -- $times $secs
    while [ $# -gt 5 ]; do shift; done
    if [ -f "$_gbpenv_cache/durations" ]; then
        while read -r key times; do
            [ "$key" = "$job" ] || out="$out$key $times
"
        done < "$_gbpenv_cache/durations"
    fi
    printf '%s%s %s\n' "$out" "$job" "$*" > "$_gbpenv_cache/durations.tmp" \
        && mv "$_gbpenv_cache/durations.tmp" "$_gbpenv_cache/durations"
}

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

# Set _gbpenv_deps_missing to the wanted Dependencies (deps.sh) that are
# missing or, as of the versions 'gbpenv deps' last recorded, too old, each
# as '<name>' or '<name> <version> (needs <minimum>)', comma-separated: those
# 'gbpenv deps install' can install when $1 is 'target', else the rest.
# Set _gbpenv_deps_names to their names, space-separated.
_gbpenv_deps_scan() {
    [ -n "$ZSH_VERSION" ] && setopt local_options sh_word_split
    local name tier os probe min target formula key value version
    _gbpenv_deps_missing= _gbpenv_deps_names=
    while read -r name tier os probe min target formula; do
        [ -n "$name" ] || continue
        if gbp_deps_installable "$target" "$formula"; then
            [ "$1" = target ] || continue
        else
            [ "$1" = target ] && continue
        fi
        gbp_deps_wanted "$name" "$tier" "$os" || continue
        if ! gbp_deps_present "$probe"; then
            _gbpenv_deps_missing="$_gbpenv_deps_missing, $name"
        elif [ "$min" != - ] && [ -f "$_gbpenv_cache/deps" ]; then
            version=
            while read -r key value; do
                [ "$key" = "$name" ] && version=$value
            done < "$_gbpenv_cache/deps"
            [ -n "$version" ] && gbp_deps_version_lt "$version" "$min" || continue
            _gbpenv_deps_missing="$_gbpenv_deps_missing, $name $version (needs $min)"
        else
            continue
        fi
        _gbpenv_deps_names="$_gbpenv_deps_names $name"
    done <<EOF
$gbp_deps
EOF
    _gbpenv_deps_missing=${_gbpenv_deps_missing#, }
    _gbpenv_deps_names=${_gbpenv_deps_names# }
}

# Dependencies missing or too old that gbpEnv can install
_gbpenv_check_deps() {
    _gbpenv_deps_scan target
    [ -n "$_gbpenv_deps_missing" ] || return 0
    _gbpenv_msg="Dependencies to install: $_gbpenv_deps_missing"
    _gbpenv_level=warning
    _gbpenv_fix="gbpenv deps install $_gbpenv_deps_names"
    _gbpenv_job="deps 300"
}

# Dependencies missing or too old that come from the system's package manager
_gbpenv_check_deps_manual() {
    _gbpenv_deps_scan
    [ -n "$_gbpenv_deps_missing" ] || return 0
    _gbpenv_msg="Dependencies to install with the package manager: $_gbpenv_deps_missing"
    _gbpenv_level=warning
}

# Zsh plugins whose submodules aren't initialised
_gbpenv_check_plugins() {
    local name missing= paths=
    [ -f "$_gbpenv_zsh/plugins-list" ] || return 0
    while read -r name; do
        name=${name%%[#]*}
        name=${name//[[:space:]]/}
        case $name in ''|compinit) continue ;; esac
        if [ ! -e "$_gbpenv_zsh/plugins/$name/.git" ]; then
            missing="$missing, $name"
            paths="$paths packages/zsh/.zsh-config/plugins/$name"
        fi
    done < "$_gbpenv_zsh/plugins-list"
    [ -n "$missing" ] || return 0
    _gbpenv_msg="Zsh plugins missing: ${missing#, }"
    _gbpenv_level=warning
    _gbpenv_fix="gbpenv make submodules-init PATHS='${paths# }'"
    _gbpenv_job="submodules 60"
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
        off="$off, ${sub##*/}"
        offpaths="$offpaths $sub"
    done <<EOF
$_gbpenv_pins
EOF
    [ -n "$off" ] || return 0
    _gbpenv_msg="Submodules not at their Pins: ${off#, }"
    _gbpenv_level=warning
    _gbpenv_fix="gbpenv make submodules-init PATHS='${offpaths# }'"
    _gbpenv_job="submodules 60"
}

# gbpEnv behind (or diverged from) its upstream, as of the last update check
# against the commit still checked out
_gbpenv_check_update() {
    [ -n "$_gbpenv_s_upstream" ] || return 0
    _gbpenv_head
    [ "$_gbpenv_head_sha" = "$_gbpenv_s_head" ] || return 0
    [ "${_gbpenv_s_behind:-0}" -gt 0 ] || return 0
    _gbpenv_level=warning
    if [ "${_gbpenv_s_ahead:-0}" -gt 0 ]; then
        _gbpenv_count "$_gbpenv_s_ahead" "local commit"
        _gbpenv_msg="gbpEnv has diverged from $_gbpenv_s_upstream ($_gbpenv_w"
        _gbpenv_count "$_gbpenv_s_behind" "upstream commit"
        _gbpenv_msg="$_gbpenv_msg, $_gbpenv_w); merge it by hand"
    else
        _gbpenv_count "$_gbpenv_s_behind" "new commit"
        _gbpenv_msg="gbpEnv update available: $_gbpenv_w on $_gbpenv_s_upstream"
        _gbpenv_fix="gbpenv update"
        _gbpenv_job="update 120"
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
    _gbpenv_level=warning
    _gbpenv_fix="gbpenv status"
    _gbpenv_job="status 10"
}

# Time since the last 'gbpenv update' (or 'make init')
_gbpenv_check_update_age() {
    local last=
    [ -f "$_gbpenv_cache/last-update" ] && read -r last < "$_gbpenv_cache/last-update"
    if [ -z "$last" ]; then
        _gbpenv_msg="No gbpenv update on record for this machine"
    else
        _gbpenv_days_since "$last"
        [ "$_gbpenv_days" -ge "${GBP_UPDATE_DAYS:-14}" ] || return 0
        _gbpenv_msg="Last gbpenv update was $_gbpenv_days days ago"
    fi
    _gbpenv_level=info
    _gbpenv_fix="gbpenv update"
    _gbpenv_job="update 120"
}

# Set _gbpenv_notices to the last Migration run's notices, a line
# '<notice><tab><fix>' each, where the fix is the shell code a step gave
# with notice_fix (empty for one to deal with by hand), and
# _gbpenv_notices_n to how many there are.  In the record, a notice's
# further lines are indented, and its fix is one of them ('  fix: ...').
_gbpenv_read_notices() {
    local line text= fix= tab='	'
    _gbpenv_notices= _gbpenv_notices_n=0
    [ -s "$_gbpenv_cache/migrate-notices" ] || return 0
    while IFS= read -r line || [ -n "$line" ]; do
        line=${line#"gbpEnv migrate: "}
        case $line in
            '') continue ;;
            "  fix: "*) fix=${line#"  fix: "}; continue ;;
            " "*) text="$text ${line#"${line%%[! ]*}"}"; continue ;;
        esac
        if [ -n "$text" ]; then
            _gbpenv_notices="$_gbpenv_notices$text$tab$fix
"
            _gbpenv_notices_n=$((_gbpenv_notices_n + 1))
        fi
        text=$line fix=
    done < "$_gbpenv_cache/migrate-notices"
    if [ -n "$text" ]; then
        _gbpenv_notices="$_gbpenv_notices$text$tab$fix
"
        _gbpenv_notices_n=$((_gbpenv_notices_n + 1))
    fi
}

# Notices from the last Migration run, which a person must act on: 'gbpenv
# fix' lists each, offering the fixes that come with them
_gbpenv_check_migrate() {
    _gbpenv_read_notices
    [ "$_gbpenv_notices_n" -gt 0 ] || return 0
    _gbpenv_count $_gbpenv_notices_n "Migration notice"
    _gbpenv_msg="$_gbpenv_w to act on"
    _gbpenv_level=info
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
    _gbpenv_level=info
    _gbpenv_fix="brew update && brew upgrade"
    _gbpenv_job="brew 600"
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
    _gbpenv_w=${_gbpenv_s_plugins_behind#,}
    _gbpenv_msg="Zsh plugins with newer upstream commits: ${_gbpenv_w//,/, }"
    _gbpenv_level=info
    _gbpenv_fix="gbpenv plugin update"
    _gbpenv_job="plugins_update 180"
}

# Dependencies with newer releases than 3rd_Party/Makefile pins, on the
# machine that moves the Pins (moved by hand: edit the version there, then
# run 'gbpenv make tests-linux-deps')
_gbpenv_check_deps_upstream() {
    [ "$GBP_UPDATES_PINS" = true ] || return 0
    [ -n "$_gbpenv_s_deps_behind" ] || return 0
    _gbpenv_head
    [ "$_gbpenv_head_sha" = "$_gbpenv_s_head" ] || return 0
    _gbpenv_w=${_gbpenv_s_deps_behind#,}
    _gbpenv_msg="Newer releases of pinned Dependencies: ${_gbpenv_w//,/, }"
    _gbpenv_level=info
}

# Run check $1, setting the _gbpenv_* results, and _gbpenv_est to roughly
# how long its fix takes
gbpenv_check() {
    _gbpenv_msg= _gbpenv_level=info _gbpenv_fix= _gbpenv_job= _gbpenv_est= _gbpenv_slow=
    _gbpenv_check_$1
    [ -n "$_gbpenv_job" ] && _gbpenv_estimate ${_gbpenv_job% *} ${_gbpenv_job#* }
    return 0
}

# Drawing the report, in the Palette's colours (docs/palette.md) when
# standard output is a terminal: GBPENV_COLOUR=always or never overrides
# that.  Lines are as wide as the terminal, up to 72 columns.
_gbpenv_style() {
    gbp_palette_colours "${GBPENV_COLOUR:-auto}"
    gbp_palette_glyphs
    # (no terminal: zsh's COLUMNS is 0 or so; take 72)
    _gbpenv_width=${COLUMNS:-0}
    case $_gbpenv_width in *[!0-9]*|'') _gbpenv_width=0 ;; esac
    if [ "$_gbpenv_width" -lt 20 ] || [ "$_gbpenv_width" -gt 72 ]; then
        _gbpenv_width=72
    elif [ "$_gbpenv_width" -lt 40 ]; then
        _gbpenv_width=40
    fi
}

# Print a rule across the width with title $1 in it ($2: the title as
# shown, coloured; $1 is used for its length)
_gbpenv_rule() {
    local fill r=$_gbp_g_rule
    fill=$(( _gbpenv_width - ${#1} - 4 ))
    [ $fill -ge 2 ] || fill=2
    printf -v fill '%*s' $fill ''
    printf '%s\n' "$_gbp_c_rule$r$r$_gbp_c_reset ${2:-$1} $_gbp_c_rule${fill// /$r}$_gbp_c_reset"
}

# Print the title rule: 'gbpEnv', then $1; just $1 when _gbpenv_continued
# is set (under another title, as in 'gbpenv status')
_gbpenv_title() {
    local r=$_gbp_g_rule
    if [ -n "${_gbpenv_continued:-}" ]; then
        _gbpenv_rule "$1" "${2:-$1}"
        return
    fi
    _gbpenv_rule "gbpEnv $r$r $1" \
        "$_gbp_c_accent$_gbp_c_bold""gbpEnv$_gbp_c_reset $_gbp_c_rule$r$r$_gbp_c_reset ${2:-$1}"
}

# Set _gbpenv_line to an item: marker for level $2, message $1, and time $3
# at the right; $4 goes before the marker (e.g. a number)
_gbpenv_item() {
    local msg=$1 level=$2 est=$3 lead=${4:-} glyph colour pad
    if [ "$level" = warning ]; then
        glyph=$_gbp_g_warning colour=$_gbp_c_warning
    else
        glyph=$_gbp_g_info colour=$_gbp_c_info
    fi
    pad=$(( _gbpenv_width - 3 - ${#lead} - ${#glyph} - ${#msg} - ${#est} ))
    [ $pad -ge 2 ] || pad=2
    [ -n "$est" ] || pad=0
    if [ "$level" = warning ]; then
        printf -v _gbpenv_line '  %s%s%s %s%s%*s%s%s%s' "$lead" "$colour" "$glyph" "$msg" "$_gbp_c_reset" \
            $pad '' "$_gbp_c_dim" "$est" "$_gbp_c_reset"
    else
        printf -v _gbpenv_line '  %s%s%s%s %s%*s%s%s%s' "$lead" "$colour" "$glyph" "$_gbp_c_reset" "$msg" \
            $pad '' "$_gbp_c_dim" "$est" "$_gbp_c_reset"
    fi
}

# Print the line for nothing to report
gbpenv_report_ok() {
    _gbpenv_style
    _gbpenv_title "$_gbp_g_ok all is well" "$_gbp_c_ok$_gbp_g_ok$_gbp_c_reset all is well"
}

# The Login report: a title rule, one line per thing that needs attention
# (marked by how urgent it is, with roughly how long its fix takes), then a
# rule saying how to fix them; nothing when all is well.  Sets _gbpenv_n
# to how many things there are.  Starts a background update check when one
# is due.
gbpenv_report() {
    [ -n "$ZSH_VERSION" ] && setopt local_options sh_word_split
    local name items=
    _gbpenv_n=0
    _gbpenv_init
    _gbpenv_start_refresh
    _gbpenv_style
    for name in $gbpenv_checks; do
        gbpenv_check $name
        [ -n "$_gbpenv_msg" ] || continue
        _gbpenv_n=$((_gbpenv_n + 1))
        _gbpenv_item "$_gbpenv_msg" "$_gbpenv_level" "$_gbpenv_est"
        items="$items$_gbpenv_line
"
    done
    [ $_gbpenv_n -gt 0 ] || return 0
    _gbpenv_count $_gbpenv_n thing
    if [ $_gbpenv_n -eq 1 ]; then
        _gbpenv_title "$_gbpenv_w needs attention"
    else
        _gbpenv_title "$_gbpenv_w need attention"
    fi
    printf '%s' "$items"
    _gbpenv_rule "gbpenv fix to deal with them" "$_gbp_c_dim""gbpenv fix to deal with them$_gbp_c_reset"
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

# Set _gbpenv_latest to the highest release tagged in git repo $1 with tag
# prefix $2 (without the prefix; releases only, e.g. 1.2.3 or 3.8a, not
# release candidates or dates); fails when the repo doesn't answer
_gbpenv_latest_tag() {
    local listing sha tag v w
    _gbpenv_latest=
    listing=$(_gbpenv_git ls-remote --tags --refs "$1" 2> /dev/null) || return 1
    while read -r sha tag; do
        v=${tag#refs/tags/}
        case $v in "$2"[0-9]*) v=${v#"$2"} ;; *) continue ;; esac
        w=${v%[a-z]}
        case $w in *[!0-9.]*|*..*|*.) continue ;; *.*) ;; *) continue ;; esac
        # (a date, as in v20140110.1)
        case ${w%%.*} in ?????*) continue ;; esac
        if [ -z "$_gbpenv_latest" ] || gbp_deps_version_lt "$_gbpenv_latest" "$v"; then
            _gbpenv_latest=$v
        fi
    done <<EOF
$listing
EOF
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
    local plugins_behind= deps_behind= upstreams name pinned url prefix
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
        # ... and each pinned Dependency's latest release
        upstreams=$(make -s -f "$_gbpenv_repo/packages/3rd_Party/3rd_Party/Makefile" upstreams 2> /dev/null)
        while read -r name pinned url prefix; do
            [ -n "$url" ] || continue
            if ! _gbpenv_latest_tag "$url" "$prefix"; then
                error="${error:+$error; }no answer from $name's upstream"
            elif [ -n "$_gbpenv_latest" ] && gbp_deps_version_lt "$pinned" "$_gbpenv_latest"; then
                deps_behind="$deps_behind,$name $_gbpenv_latest"
            fi
        done <<EOF
$upstreams
EOF
    fi
    gbpenv_save_pins
    printf 'checked=%s\nhead=%s\nupstream=%s\nahead=%s\nbehind=%s\nplugins_behind=%s\ndeps_behind=%s\nerror=%s\nlast_ok=%s\n' \
        "$_gbpenv_now" "$_gbpenv_head_sha" "$upstream" "$ahead" "$behind" "$plugins_behind" \
        "$deps_behind" "$error" "$last_ok" > "$_gbpenv_cache/status.tmp" \
        && mv "$_gbpenv_cache/status.tmp" "$_gbpenv_cache/status"
    rmdir "$lock" 2> /dev/null
    return 0
}
