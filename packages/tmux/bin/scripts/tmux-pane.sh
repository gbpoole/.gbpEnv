#!/usr/bin/env bash
# vim:syntax=sh
# vim:filetype=sh

# tmux-pane: what the pane mode (<prefix>-P) does that one tmux command
# can't.
#
#     tmux-pane.sh turn <pane>
#         turn the pane and its partner (the neighbour that spans the same
#         column, above or below it, or the same row, beside it): stacked
#         ones go side by side, and side by side ones stack.  The rest of
#         the window is left alone.  (Panes are named by id, so that a
#         marked pane, which move-pane would take instead, doesn't matter.)

usage="usage: tmux-pane.sh turn <pane>"
[ "${1:-}" = turn ] || { echo "$usage" >&2; exit 2; }
pane=${2:?$usage}

# '<how> <partner>': -h for one above or below (to go beside it), -v for
# one beside it (to stack)
partner=$(tmux list-panes -t "$pane" -F '#{pane_id} #{pane_left} #{pane_top} #{pane_width} #{pane_height}' |
    awk -v me="$pane" '
        { id[NR] = $1; l[NR] = $2; t[NR] = $3; w[NR] = $4; h[NR] = $5; if ($1 == me) m = NR }
        END {
            if (!m) exit
            for (i = 1; i <= NR; i++) {
                if (i == m) continue
                if (l[i] == l[m] && w[i] == w[m] && (t[i] + h[i] + 1 == t[m] || t[m] + h[m] + 1 == t[i])) { print "-h " id[i]; exit }
            }
            for (i = 1; i <= NR; i++) {
                if (i == m) continue
                if (t[i] == t[m] && h[i] == h[m] && (l[i] + w[i] + 1 == l[m] || l[m] + w[m] + 1 == l[i])) { print "-v " id[i]; exit }
            }
        }')
[ -n "$partner" ] || exit 0
tmux move-pane ${partner% *} -s "$pane" -t "${partner#* }" \; select-pane -t "$pane"
