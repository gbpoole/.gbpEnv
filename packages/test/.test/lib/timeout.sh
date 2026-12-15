# vim:syntax=sh
# vim:filetype=sh

# timeout SECONDS COMMAND...: GNU's, where there is one; macOS has none
# without coreutils, so there Perl's alarm stands in (killing the command
# after SECONDS, with status 142 rather than GNU's 124).
if ! command -v timeout > /dev/null 2>&1; then
    timeout() { perl -e 'alarm shift; exec @ARGV or die "$ARGV[0]: $!\n"' "$@"; }
fi
