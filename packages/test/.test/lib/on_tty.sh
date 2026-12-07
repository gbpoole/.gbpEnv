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
    # BSD script echoes "^D" plus two backspaces when stdin closes
    printf '%s' "$out" | sed 's/^\^D//' | tr -d '\r\004\b'
    return $status
}
