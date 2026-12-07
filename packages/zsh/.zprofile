#!/usr/bin/env zsh
# vim:syntax=zsh
# vim:filetype=zsh

# zsh login shells: load the Environment file (see ADR 0003).  This runs
# after /etc/zprofile, so macOS path_helper can't reorder what it sets.
#
# Sourced directly rather than under 'emulate sh': functions first run
# inside an emulation keep it, and .profile is where add2path first runs.
source ${GBP_HOME}/.profile
