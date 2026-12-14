#!/usr/bin/env bash
# vim:syntax=sh
# vim:filetype=sh

# tmux-agent: go to an Agent (GLOSSARY) in this session, or start one.
# <prefix>-C (Claude Code) and <prefix>-O (opencode) run it with the current
# pane: it goes to the pane running that Agent (one in this window first),
# so a session has one of each; with none, it starts the Agent in an Agent
# window of its own, in the pane's directory.  (For a second one, run it in
# a shell.)
#
#     tmux-agent.sh <pane> claude|opencode

pane=${1:?usage: tmux-agent.sh <pane> claude|opencode}
agent=${2:?usage: tmux-agent.sh <pane> claude|opencode}
case $agent in
    claude) command='claude --ide' ;;
    # opencode's v1 serves the Editor only with --port
    opencode) command='opencode --port' ;;
    *) echo "tmux-agent.sh: no Agent '$agent'" >&2; exit 2 ;;
esac

find_agent() { awk -v a="$agent" '$1 == a { print $2; exit }'; }
found=$(tmux list-panes -t "$pane" -F '#{pane_current_command} #{pane_id}' | find_agent)
[ -n "$found" ] || found=$(tmux list-panes -s -t "$pane" -F '#{pane_current_command} #{pane_id}' | find_agent)

if [ -n "$found" ]; then
    tmux select-window -t "$found" \; select-pane -t "$found"
else
    dir=$(tmux display -p -t "$pane" '#{pane_current_path}')
    session=$(tmux display -p -t "$pane" '#{session_id}')
    tmux new-window -t "$session:" -c "$dir" -n "$agent" "$command"
fi
