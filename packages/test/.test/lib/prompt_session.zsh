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
# PATTERN is literal text, or a zsh pattern after a leading '~'.  A COMMAND
# of '' types nothing.  The prompt is $PROMPT
# expanded, with
#   - colours as <colour> (<208>, <red>) and colour resets removed
#   - the directory (%~) as <dir>, and user@host (when shown) removed
#   - Nerd Font icons as [branch], [py], [down], [up], and the prompt
#     symbol gbpEnv sets as [U+F460]
# It works on bytes.  (zsh 5.8's 'print -v' leaves a prompt it expands
# metafied, so the prompt is captured with $(...).)
#   - the newline before the prompt line as ' | '
zmodload zsh/zpty zsh/datetime

local out=$1; shift
local ready=$'\e[?2004h' buffer=

# Read the terminal until ZLE starts reading a line (it turns bracketed
# paste on), so that nothing is typed before it can be read
wait_ready() {
    local chunk deadline=$(( EPOCHREALTIME + 20 ))
    while (( EPOCHREALTIME < deadline )); do
        while zpty -r -t s chunk 2> /dev/null; do
            buffer+=$chunk
        done
        if [[ $buffer == *$ready* ]]; then
            buffer=${buffer##*$ready}
            return 0
        fi
        sleep 0.05
    done
    return 1
}

# The query, defined in the shell as one line: write the expanded prompt
# (with $? still the previous command's), normalised, to $out/prompt
local -a q=(
    "_gbpenv_q() { local st=\$?; setopt localoptions extendedglob nomultibyte"
    "local p MATCH userhost=\${(%):-%n@%m}"
    "local -a match; p=\$(() { return \$st }; print -rP -- \"\$PROMPT\")"
    "local dir=\${(%):-%~}"
    "local -A names=(30 black 31 red 32 green 33 yellow 34 blue 35 magenta 36 cyan 37 white)"
    "p=\${p//\$'\\r'}"
    "p=\${p//\$'\\e[39m'}"
    "while [[ \$p =~ \$'\\e\\\\[38;5;([0-9]+)m' ]]; do p=\${p/\$MATCH/<\$match[1]>}; done"
    "while [[ \$p =~ \$'\\e\\\\[(3[0-7])m' ]]; do p=\${p/\$MATCH/<\$names[\$match[1]]>}; done"
    "p=\${p/ <[a-z0-9]##>\${userhost%%@*}<[a-z0-9]##>@\${userhost#*@}}"
    "p=\${p/\$dir/<dir>}"
    "p=\${p//\$'\\xEE\\x9C\\xA5'/[branch]}"
    "p=\${p//\$'\\xEE\\x9C\\xBC'/[py]}"
    "p=\${p//\$'\\xEF\\xB0\\xAC'/[down]}"
    "p=\${p//\$'\\xEF\\xB0\\xB5'/[up]}"
    "p=\${p//\$'\\xEF\\x91\\xA0'/[U+F460]}"
    "print -r -- \${p//\$'\\n'/ | } >| $out/prompt; }"
)

zpty -b s "TMUX=gbpenv-test GBP_LOGIN_REPORT=false zsh -il"
wait_ready || { print "no prompt"; zpty -d s; return 1 }
zpty -w s " ${(j:; :)q}"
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
