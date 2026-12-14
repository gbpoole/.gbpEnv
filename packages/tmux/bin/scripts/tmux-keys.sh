#!/usr/bin/env bash
# vim:syntax=sh
# vim:filetype=sh

# tmux-keys: tmux's keys, each with what it does: gbpEnv's first (its own,
# from the notes its bindings carry, and its plugins'), then tmux's own.
# <prefix>-? shows them in a popup.  Mouse bindings are left out.
#
#     tmux-keys.sh            print them, one per line
#     tmux-keys.sh --popup    pick from them with fzf (or page them, without)

# What the plugins' keys do (they're bound without notes), from their
# commands
plugin_note() {
    case $1 in
        "send-keys C-l") echo "Clear the screen" ;;
        *"select-pane -L"*) echo "Select the pane (or Editor window) on the left" ;;
        *"select-pane -D"*) echo "Select the pane (or Editor window) below" ;;
        *"select-pane -U"*) echo "Select the pane (or Editor window) above" ;;
        *"select-pane -R"*) echo "Select the pane (or Editor window) on the right" ;;
        *"select-pane -l"*) echo "Select the last pane (or Editor window)" ;;
        *goto_session.sh*) echo "Go to a session, by name" ;;
        "switch-client -l") echo "Go to the last session" ;;
        *new_session_prompt.sh*) echo "New session, named, in this directory" ;;
        *kill_session_prompt.sh*) echo "Kill this session" ;;
        *promote_pane.sh*) echo "Make the pane a session of its own" ;;
        *promote_window.sh*) echo "Make the window a session of its own" ;;
        *join_pane.sh*) echo "Join the marked pane (prefix m) here" ;;
    esac
}

# tmux's own keys, from a server with no config
defaults=$(tmux -L "gbp-keys-$$" -f /dev/null new-session -d \; \
    list-keys -F '#{key_table} #{key_string}|#{key_note}|#{key_command}' \; kill-server 2> /dev/null)
# (fields split on a unit separator: tabs, being whitespace to read, would
# run together around an empty note)
sep=$'\x1f'

list() {
    local table key note command label mine= theirs=
    while IFS=$sep read -r table key note command; do
        case $key in *Mouse*|*Wheel*|*Click*|*Drag*|Any) continue ;; esac
        # (the pane mode's way to its prefix: prefix P, below, says it)
        [ "$table $key" = "gbp-pane C-s" ] && continue
        case $table in
            prefix) label="prefix $key" ;;
            gbp-pane) label="pane mode $key" ;;
            root) label=$key ;;
            copy-mode-vi) label="copy mode $key" ;;
            *) continue ;;
        esac
        # One of tmux's own, as tmux has it: listed after gbpEnv's when it
        # has a note (prefix ones only), else left out
        if grep -qxF "$table $key|$note|$command" <<< "$defaults"; then
            [ "$table" = prefix ] && [ -n "$note" ] && printf -v theirs '%s%-18s %s (tmux)\n' "$theirs" "$label" "$note"
            continue
        fi
        [ -n "$note" ] || note=$(plugin_note "$command")
        printf -v mine '%s%-18s %s\n' "$mine" "$label" "${note:-(no description) $command}"
    done < <(for table in prefix gbp-pane root copy-mode-vi; do
        tmux list-keys -T $table -F "#{key_table}$sep#{key_string}$sep#{key_note}$sep#{key_command}" 2> /dev/null
    done)
    printf '%s%s' "$mine" "$theirs"
}

if [ "${1:-}" = --popup ]; then
    if command -v fzf > /dev/null 2>&1; then
        list | fzf --no-sort --layout reverse --prompt 'keys > ' \
            --header 'Type to search; Esc closes' --bind 'enter:ignore' > /dev/null
    else
        list | less
    fi
else
    list
fi
