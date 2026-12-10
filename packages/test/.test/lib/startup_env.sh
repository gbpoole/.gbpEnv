# vim:syntax=sh
# vim:filetype=sh

# Helpers for testing what the startup files put in the environment.
# Source after on_tty.sh, from the install directory.

# Variables that change from run to run, or that the tests set themselves
GBPENV_VOLATILE_VARS='PWD OLDPWD SHLVL _ TMUX'

# Search-path variables, with their separators
GBPENV_COLON_PATHS='PATH LD_LIBRARY_PATH LIBRARY_PATH CPATH INCLUDE PKG_CONFIG_PATH PERL5LIB FPATH MANPATH INFOPATH'
GBPENV_SEMICOLON_PATHS='LUA_PATH LUA_CPATH'

# Where 'make -f .test/Makefile env-baseline' saves the environment to compare against
GBPENV_BASELINE_DIR=${GBPENV_BASELINE_DIR:-.cache/gbpenv-test}

# Run command $3 in shell $1 started with options $2, from an empty environment
# (as a fresh login would be) plus any assignments in $4, on a pseudo-terminal.
# TMUX is set to skip the tmux auto-attach, and the Login report is off.
clean_shell() {
    on_tty "env -i HOME='$HOME' USER='$USER' LOGNAME='$USER' SHELL=$(command -v $1) \
TERM=xterm-256color TMUX=gbpenv-test GBP_LOGIN_REPORT=false PATH=/usr/bin:/bin:/usr/sbin:/sbin $4 \
$(command -v $1) $2 -c '$3'"
}

# Save the environment of a fresh shell ($1 started with options $2) to file $3
dump_env() { clean_shell "$1" "$2" "env > $3" > /dev/null; }

# Print the variables in env(1) output file $1 one per line, sorted, without
# exported bash functions or volatile variables, and with repeated entries
# dropped from search paths (keeping the first).
normalise_env() {
    awk -v volatile="$GBPENV_VOLATILE_VARS" \
        -v colon="$GBPENV_COLON_PATHS" -v semicolon="$GBPENV_SEMICOLON_PATHS" '
        BEGIN {
            n = split(volatile, v, " ");  for (i = 1; i <= n; i++) skip[v[i]] = 1
            n = split(colon, v, " ");     for (i = 1; i <= n; i++) sep[v[i]] = ":"
            n = split(semicolon, v, " "); for (i = 1; i <= n; i++) sep[v[i]] = ";"
        }
        /^BASH_FUNC_/ { in_func = 1 }
        in_func { if ($0 == "}") in_func = 0; next }
        !/^[A-Za-z_][A-Za-z0-9_]*=/ { next }
        {
            name = substr($0, 1, index($0, "=") - 1)
            value = substr($0, index($0, "=") + 1)
            if (name in skip) next
            if (name in sep) {
                n = split(value, parts, sep[name]); value = ""
                delete seen
                for (i = 1; i <= n; i++) {
                    if (parts[i] == "" || parts[i] in seen) continue
                    seen[parts[i]] = 1
                    value = value (value == "" ? "" : sep[name]) parts[i]
                }
            }
            print name "=" value
        }' "$1" | sort
}

# Print the search-path variables in env(1) output file $1 exactly as set
raw_paths() {
    grep -E "^($(echo $GBPENV_COLON_PATHS $GBPENV_SEMICOLON_PATHS | tr ' ' '|'))=" "$1" | sort
}

# Save the login environment of each shell as the baseline for test_startup_env.sh
write_env_baselines() {
    local sh tmp
    mkdir -p "$GBPENV_BASELINE_DIR"
    tmp=$(mktemp)
    for sh in bash zsh; do
        dump_env $sh -il "$tmp"
        normalise_env "$tmp" > "$GBPENV_BASELINE_DIR/env-$sh.txt"
        echo "wrote $GBPENV_BASELINE_DIR/env-$sh.txt"
    done
    rm -f "$tmp"
}

# Run an assertion that describes behaviour the startup files don't have yet.
# Skipped unless GBPENV_RUN_PENDING is set.
pending() {
    [ -z "$GBPENV_RUN_PENDING" ] || "$@"
}
