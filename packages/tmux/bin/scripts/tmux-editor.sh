#!/usr/bin/env bash
# vim:syntax=sh
# vim:filetype=sh

# tmux-editor: go between the Agent and the Editor in an Agent window
# (GLOSSARY).  <prefix>-e runs it with the current pane:
#
#   - in the Editor, it goes to the Agent (the pane running claude or
#     opencode; with none, the last pane);
#   - elsewhere, it goes to the window's Editor, leaving the layout alone;
#   - with no Editor, it opens one on the Review (:Review), in the pane's
#     directory, as a full-height column on the right, 60% of the window, and
#     stacks the other panes in the column on the left.  (In a small window,
#     <prefix>-z zooms the Editor.)
#
#     tmux-editor.sh <pane>

pane=${1:?usage: tmux-editor.sh <pane>}
panes=$(tmux list-panes -t "$pane" -F '#{pane_current_command} #{pane_id}')
command=$(awk -v p="$pane" '$2 == p { print $1 }' <<< "$panes")
editor=$(awk '$1 == "nvim" { print $2; exit }' <<< "$panes")

if [ "$command" = nvim ]; then
    agent=$(awk '$1 == "claude" || $1 == "opencode" { print $2; exit }' <<< "$panes")
    if [ -n "$agent" ]; then
        tmux select-pane -t "$agent"
    else
        tmux last-pane -t "$pane"
    fi
elif [ -n "$editor" ]; then
    tmux select-pane -t "$editor"
else
    # Made before the window's first pane, so it's the pane main-vertical-mirrored
    # puts on the right, and the others keep their order on the left
    first=$(awk 'NR == 1 { print $2 }' <<< "$panes")
    dir=$(tmux display -p -t "$pane" '#{pane_current_path}')
    editor=$(tmux split-window -b -h -P -F '#{pane_id}' -t "$first" -c "$dir" 'nvim +Review')
    tmux set-option -w -t "$editor" main-pane-width 60% \; \
        select-layout -t "$editor" main-vertical-mirrored \; \
        select-pane -t "$editor"
fi
