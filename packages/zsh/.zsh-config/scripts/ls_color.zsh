#!/usr/bin/env zsh
# vim:syntax=sh
# vim:filetype=sh

# Add colors to ls command, with GNU's dircolors (gdircolors from coreutils on
# macOS, an optional Dependency); without either, ls keeps its own colours.
# Startup stays silent either way.
if command -v gdircolors &> /dev/null; then
   eval $( gdircolors -b ${ZSHCONFIG}/scripts/dircolors-custom )
elif command -v dircolors &> /dev/null; then
   eval $( dircolors -b ${ZSHCONFIG}/scripts/dircolors-custom )
fi
