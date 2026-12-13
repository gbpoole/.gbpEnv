#!/usr/bin/env bash
# vim:syntax=sh
# vim:filetype=sh

# tmux-editor: go to the Editor beside an Agent (GLOSSARY).  <prefix>-E runs
# it with the current pane: it selects the pane in that window running
# Neovim, or, with none, splits one off to the right, in the pane's
# directory, opened on the Review (:Review).
#
#     tmux-editor.sh <pane>

pane=${1:?usage: tmux-editor.sh <pane>}
editor=$(tmux list-panes -t "$pane" -F '#{pane_current_command} #{pane_id}' | awk '$1 == "nvim" { print $2; exit }')
if [ -n "$editor" ]; then
    tmux select-pane -t "$editor"
else
    tmux split-window -h -t "$pane" -c '#{pane_current_path}' 'nvim +Review'
fi
