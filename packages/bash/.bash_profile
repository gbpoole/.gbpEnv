# vim:syntax=sh
# vim:filetype=sh

# Login shells read this file instead of .bashrc (bash only falls back to
# ~/.profile when no .bash_profile exists).  Load the machine-local
# ~/.profile (installer additions such as cargo or juliaup), then the
# gbpEnv configuration.
if [ -f "$HOME/.profile" ]; then
    . "$HOME/.profile"
fi
if [ -f "${GBP_HOME:-$HOME}/.bashrc" ]; then
    . "${GBP_HOME:-$HOME}/.bashrc"
fi
