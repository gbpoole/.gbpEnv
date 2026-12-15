# vim:syntax=zsh
# vim:filetype=zsh

# Drive an interactive zsh login shell on a pseudo-terminal (zsh/zpty) and
# report what its prompt shows.  For test_prompt.sh:
#
#     zsh prompt_session.zsh OUT_DIR COMMAND PATTERN [COMMAND PATTERN ...]
#
# Each COMMAND is typed at the prompt.  Then, until the prompt is PATTERN
# (its async jobs may take a moment) or 10 s pass, the prompt is read back;
# the line printed is PATTERN if it matched, else the last prompt read.
# Everything the terminal shows is kept in OUT_DIR/terminal.
# PATTERN is literal text, or a zsh pattern after a leading '~'.  A COMMAND
# of '' types nothing.  The prompt is $PROMPT
# expanded, with
#   - colours as <colour>: a Palette colour by its Kanagawa name
#     (<oniViolet>), else <208>, <red>, <1;2;3>; colour resets removed
#   - the rule across the terminal as [rule]
#   - the directory (%~) as <dir>, and user@host (when shown) removed
#   - Nerd Font icons as [branch], [py], [down], [up], and the prompt
#     symbol gbpEnv sets as [U+F460]
# It works on the prompt's bytes, once expanded.  (zsh 5.8's 'print -v'
# leaves a prompt it expands metafied, so the prompt is captured with $(...).)
#   - the newline before the prompt line as ' | '
zmodload zsh/zpty zsh/datetime

# The Palette's colours, '<r>;<g>;<b>' to Kanagawa name, for the query
source $PWD/.gbpEnv/packages/bin/bin/lib/palette.sh
local -a kanagawa
local v hex
for v in ${(M)${(k)parameters}:#_gbp_kanagawa_*}; do
    hex=${${(P)v}%% *}
    kanagawa+=("'$((16#${hex[1,2]}));$((16#${hex[3,4]}));$((16#${hex[5,6]}))'" ${v#_gbp_kanagawa_})
done

local out=$1; shift
local ready=$'\e[?2004h' buffer=

# Read the terminal until ZLE starts reading a line (it turns bracketed
# paste on), so that nothing is typed before it can be read
wait_ready() {
    local chunk deadline=$(( EPOCHREALTIME + 20 ))
    while (( EPOCHREALTIME < deadline )); do
        while zpty -r -t s chunk 2> /dev/null; do
            buffer+=$chunk
            print -rn -- $chunk >> $out/terminal
        done
        if [[ $buffer == *$ready* ]]; then
            buffer=${buffer##*$ready}
            return 0
        fi
        sleep 0.05
    done
    return 1
}

# The query, a function defined in the shell: write the expanded prompt
# (with $? still the previous command's), normalised, to $out/prompt
local -a q=(
    "_gbpenv_q() { local st=\$?; setopt localoptions extendedglob"
    "local p userhost=\${(%):-%n@%m}"
    "local -a match mbegin mend; p=\$(() { return \$st }; print -rP -- \"\$PROMPT\")"
    "setopt nomultibyte"
    "local dir=\${(%):-%~}"
    "local -A names=(30 black 31 red 32 green 33 yellow 34 blue 35 magenta 36 cyan 37 white)"
    "local -A kanagawa=(${kanagawa[*]})"
    "p=\${p//\$'\\r'}"
    "p=\${p//\$'\\e[39m'}"
    "p=\${p//(#b)\$'\\e['38;5;([0-9]##)m/<\$match[1]>}"
    "p=\${p//(#b)\$'\\e['38;2;([0-9]##;[0-9]##;[0-9]##)m/<\${kanagawa[\$match[1]]:-\$match[1]}>}"
    "p=\${p//(\$'\\xE2\\x94\\x80')##/[rule]}"
    "p=\${p//(#b)\$'\\e['(3[0-7])m/<\$names[\$match[1]]>}"
    "p=\${p/ <[A-Za-z0-9;]##>\${userhost%%@*}<[A-Za-z0-9;]##>@\${userhost#*@}}"
    "p=\${p/\$dir/<dir>}"
    "p=\${p//\$'\\xEE\\x9C\\xA5'/[branch]}"
    "p=\${p//\$'\\xEE\\x9C\\xBC'/[py]}"
    "p=\${p//\$'\\xEF\\xB0\\xAC'/[down]}"
    "p=\${p//\$'\\xEF\\xB0\\xB5'/[up]}"
    "p=\${p//\$'\\xEF\\x91\\xA0'/[U+F460]}"
    "print -r -- \${p//\$'\\n'/ | } >| $out/prompt; }"
)

zpty -b s "TMUX=gbpenv-test GBP_LOGIN_REPORT=false COLORTERM=truecolor zsh -il"
wait_ready || { print "no prompt"; zpty -d s; return 1 }
# (sourced from a file: typed, a line this long can overrun the terminal's
# input buffer)
print -r -- "${(j:; :)q}" >| $out/query.zsh
zpty -w s " source $out/query.zsh"
wait_ready

local cmd pattern last deadline
while (( $# >= 2 )); do
    cmd=$1 pattern=$2; shift 2
    if [[ -n $cmd ]]; then
        zpty -w s " $cmd"
        wait_ready
    fi
    deadline=$(( EPOCHREALTIME + 10 ))
    while :; do
        rm -f $out/prompt
        zpty -w s " _gbpenv_q"
        wait_ready
        last=$(<$out/prompt)
        if [[ $pattern == \~* && $last == ${~pattern#\~} || $last == $pattern ]]; then
            last=$pattern
            break
        fi
        (( EPOCHREALTIME < deadline )) || break
        sleep 0.3
    done
    print -r -- $last
done

zpty -w s " exit"
sleep 0.2
zpty -d s
