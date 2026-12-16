# vim:syntax=sh
# vim:filetype=sh

# Run a command string with stdin/stdout on a pseudo-terminal and print its
# output with terminal artefacts removed.  Returns the command's exit status.
# BSD (macOS) and util-linux 'script' take different arguments.
on_tty() {
    local out status
    if script --version > /dev/null 2>&1; then
        out=$(script -qec "$1" /dev/null < /dev/null)
    else
        out=$(script -q /dev/null sh -c "$1" < /dev/null)
    fi
    status=$?
    # BSD script echoes "^D" plus two backspaces when stdin closes, and
    # macOS's bash 3.2 turns on the terminal's meta key (ESC[?1034h) as
    # readline starts
    printf '%s' "$out" | sed "s/^\^D//; s/$(printf '\033')\[?1034h//g" | tr -d '\r\004\b'
    return $status
}

# Like on_tty for command $2, with the keys in $1 typed into the terminal
# one at a time, as a person would after each prompt ('\r' for Return)
on_tty_keys() {
    local out status
    type_keys() {
        local keys i
        keys=$(printf '%b' "$1")
        for ((i = 0; i < ${#keys}; i++)); do
            sleep 0.4
            printf '%s' "${keys:i:1}"
        done
        sleep 0.4
    }
    if script --version > /dev/null 2>&1; then
        out=$(type_keys "$1" | script -qec "$2" /dev/null)
    else
        out=$(type_keys "$1" | script -q /dev/null sh -c "$2")
    fi
    status=$?
    printf '%s' "$out" | sed "s/^\^D//; s/$(printf '\033')\[?1034h//g" | tr -d '\r\004\b'
    return $status
}
