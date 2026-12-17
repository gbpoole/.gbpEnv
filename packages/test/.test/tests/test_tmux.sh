#!/bin/bash

. .test/assert/assert.sh
. .test/lib/timeout.sh

# tmux: .tmux.conf loads cleanly, with its plugins and the Palette's look,
# and the sessionizer lists and opens sessions.  The sessionizer runs
# against a stub tmux that logs how it was called.
tmux_pkg=$(cd .gbpEnv/packages/tmux && pwd -P)
sessionizer=$tmux_pkg/bin/scripts/tmux-sessionizer.sh
tmp=$(cd -P $(mktemp -d) && pwd)

# .tmux.conf, in a tmux server of its own (where there's a tmux)
if command -v tmux > /dev/null 2>&1; then
    t() { timeout 10 tmux -L gbpenv-test-$$ -f $tmux_pkg/.tmux.conf "$@" < /dev/null 2> /dev/null; }
    t new-session -d -s main -x 100 -y 30 > /dev/null
    sleep 1
    # It loads without a message (an error shows as one)
    assert "t show-messages | grep -v 'command:'" ""
    # ... finds its own files next to it
    assert "t show -gv @gbp_home" "$tmux_pkg"
    assert "t show -gv prefix" "C-s"
    # ... runs its plugins: vim-tmux-navigator's keys, sessionist's
    assert "t list-keys -T root | grep -cE 'root +C-[hjkl] '" "4"
    assert "t list-keys -T prefix | grep -c 'tmux-sessionist/scripts/goto_session.sh'" "1"
    # ... binds the sessionizer's popup to its script
    assert "t list-keys -T prefix | grep -c \"display-popup.*$tmux_pkg/bin/scripts/tmux-sessionizer.sh\"" "1"
    # ... and Tab to the last session
    assert "t list-keys -T prefix Tab | grep -c 'switch-client -l'" "1"
    # ... names a session it would number (as plain 'tmux' starts) after its
    # directory, and leaves a named one alone
    mkdir -p $tmp/proj
    (cd $tmp/proj && t new-session -d)
    t new-session -d -s named -c $tmp/proj
    sleep 1
    assert "t list-sessions -F '#S' | sort | tr '\n' ' '" "main named proj "
    # ... copies to the terminal's clipboard (OSC 52)
    assert "t show -sv set-clipboard" "on"
    # ... and takes its look from the Palette
    assert "t show -gv pane-active-border-style" \
        "$(sed -n 's/^set -g pane-active-border-style "\(.*\)"$/\1/p' $tmux_pkg/.tmux-theme.conf)"
    # ... whose styles survive tmux expanding them as formats, as it does
    # (#{E:mode-style} is copy mode's selection): '#D' or '#F' in a colour
    # would be garbled, and the selection not drawn
    for style in $(sed -n 's/^set -g \([a-z-]*-style\) .*/\1/p' $tmux_pkg/.tmux-theme.conf); do
        assert "t display -p '#{E:$style}'" "$(t show -gv $style)"
    done
    # ... with the status line apart from both kinds of pane
    bg() { t show -gv $1 | sed -n 's/.*bg=\(#[0-9a-f]*\).*/\1/p'; }
    assert_raises "[ '$(bg status-style)' != '$(bg window-style)' ] && [ '$(bg status-style)' != '$(bg window-active-style)' ]"
    # ... and its gbpEnv item, whose script <prefix>-E and a click on the
    # item run (a click elsewhere goes where tmux's own binding goes)
    assert "t show -gv status-right | grep -c \"range=user|gbpenv\]#('#{@gbp_home}/bin/scripts/tmux-gbpenv.sh' status)\"" "1"
    assert "t list-keys -T prefix E | grep -c \"tmux-gbpenv.sh' popup\"" "1"
    assert "t list-keys -T root MouseDown1Status | grep -c \"mouse_status_range},gbpenv}.*tmux-gbpenv.sh' popup.*switch-client -t =\"" "1"
    # ... the Agents' keys: a window for each Agent, and the Editor beside it
    assert "t list-keys -T prefix C | grep -c \"tmux-agent.sh' '#{pane_id}' claude\"" "1"
    assert "t list-keys -T prefix O | grep -c \"tmux-agent.sh' '#{pane_id}' opencode\"" "1"
    assert "t list-keys -T prefix e | grep -c \"tmux-editor.sh' '#{pane_id}'\"" "1"
    # ... with sessionist's new-session prompt moved from C to N
    assert "t list-keys -T prefix N | grep -c 'tmux-sessionist/scripts/new_session_prompt.sh'" "1"
    # ... and <prefix>-R's notice, on the status line before the gbpEnv item
    assert "t list-keys -T prefix R | grep -c 'set-option -g @gbp_notice .Reloaded the tmux config'" "1"
    t set -g @gbp_notice 'A notice'
    assert "t display -p '#{T:status-right}' | sed 's/#\\[[^]]*\\]//g' | grep -c '^A notice  '" "1"
    # ... and <prefix>-? lists the keys, each with what it does: every one of
    # gbpEnv's (from its note or, for a plugin's, the script) before tmux's own
    # (with the path made at load: display-popup doesn't expand #{@gbp_home})
    assert "t list-keys -T prefix ? | grep -c \"display-popup.*$tmux_pkg/bin/scripts/tmux-keys.sh --popup\"" "1"
    t run-shell "$tmux_pkg/bin/scripts/tmux-keys.sh > $tmp/keys"
    assert "grep -c '(no description)' $tmp/keys" "0"
    assert "grep -cE '^prefix C +Claude Code|^pane mode C-h +Swap|^C-h +Select the pane \\(or Editor|^prefix g +Go to a session' $tmp/keys" "4"
    assert "grep -n '(tmux)' $tmp/keys | head -n 1 | cut -d: -f1" "$(($(grep -vc '(tmux)' $tmp/keys) + 1))"
    t kill-server
    # The pane mode (<prefix>-P), driven by keys from an attached client
    # (send-keys -K: tmux 3.4 and later): C-h swaps the pane leftwards, focus
    # with it, and the status line says PANE; <prefix>-P again turns it off,
    # as Esc and any other key do, and the prefix works again after
    if tmux -V | awk '{ split($2, v, "."); exit !(v[1] > 3 || (v[1] == 3 && v[2] + 0 >= 4)) }'; then
        t new-session -d -x 100 -y 30 'sleep 60'
        sleep 0.5
        left=$(t display -p '#{pane_id}')
        right=$(t split-window -h -P -F '#{pane_id}' 'sleep 60')
        # (a terminal tmux can draw on, whatever runs the tests: CI has none)
        (TERM=xterm-256color script -q /dev/null tmux -L gbpenv-test-$$ attach > /dev/null 2>&1 &)
        client=
        for i in 1 2 3 4 5 6 7 8 9 10; do
            client=$(t list-clients -F '#{client_name}' | head -n 1)
            [ -n "$client" ] && break
            sleep 0.5
        done
        keys() { t send-keys -K -c "$client" "$@"; sleep 0.3; }
        table() { t display -p -c "$client" '#{client_key_table}'; }
        keys C-s P
        assert "table" "gbp-pane"
        assert "t display -p -c '$client' '#{T:status-left}' | sed 's/#\[[^]]*\]//g' | grep -c PANE" "1"
        keys C-h
        assert "t list-panes -F '#{pane_id}#{?pane_active,*,}' | tr '\n' ' '" "$right* $left "
        # ... and l selects the pane on the right
        keys l
        assert "t list-panes -F '#{pane_id}#{?pane_active,*,}' | tr '\n' ' '" "$right $left* "
        keys h
        # ... t turns the pair to stacked, and back
        keys t
        assert "t list-panes -F '#{pane_left}' | sort -u | wc -l | tr -d ' '" "1"
        keys t
        assert "t list-panes -F '#{pane_top}' | sort -u | wc -l | tr -d ' '" "1"
        keys C-s P
        assert "table" "root"
        assert "t show -v prefix" ""
        keys C-s P x
        assert "table" "root"
        keys C-s P Escape
        assert "table" "root"
        t kill-server
    fi
else
    echo "test_tmux.sh: no tmux here, so .tmux.conf isn't loaded" >&2
fi

# The sessionizer.  Projects: git repos (a, b/c), a plain directory, a
# hidden one, and one with a name.  The stub tmux has sessions 'other'
# (elsewhere, attached last) and 'a' (in $tmp/p/a), and logs what else it
# is asked.
mkdir -p $tmp/p/a/.git $tmp/p/b/c/.git $tmp/p/plain $tmp/p/.hidden "$tmp/my notes" $tmp/stubs
cat > $tmp/stubs/tmux << EOF
#!/bin/sh
[ "\$1" = -f ] && { echo "tmux -f \$2" >> $tmp/log; shift 2; }
case "\$*" in
    "list-sessions "*) printf '100\ta\t$tmp/p/a\n200\tother\t/elsewhere\n' ;;
    "has-session -t ="[a0-9]|"has-session -t =other") exit 0 ;;
    "has-session "*) exit 1 ;;
    "display-message -p -t =a: "*) echo $tmp/p/a ;;
    "display-message -p -t =other: "*) echo /elsewhere ;;
    "display-message -p -t =0: "*) echo $tmp ;;
    "display-message -p -t =1: "*) echo $tmp/p/a ;;
    "display-message -p #S") echo other ;;
    "display-message -p #{session_path}") echo /elsewhere ;;
    display-message*) exit 1 ;;
    *) echo "tmux \$*" >> $tmp/log ;;
esac
EOF
chmod +x $tmp/stubs/tmux
run() {
    env -i HOME=$tmp GBP_HOME=$tmp PATH=$tmp/stubs:/usr/bin:/bin "$@"
}
list() { run GBP_TMUX_SESSIONIZER_PATHS="$1" $sessionizer --list | cut -f1; }

# Sessions first, the last attached at the top, then the Projects without
# one (a has one), by name: depth N the repos up to N levels down, -N every
# directory too (not hidden ones), 0 the directory itself (named); each
# name, then its directory, aligned, with ~ for the home directory
assert "list '~/p:1'" "● other  /elsewhere
● a      ~/p/a"
assert "list '~/p:2'" "● other  /elsewhere
● a      ~/p/a
  c      ~/p/b/c"
assert "list '$tmp/p:-1'" "● other  /elsewhere
● a      ~/p/a
  b      ~/p/b
  plain  ~/p/plain"
assert "list '~/my notes:0:Notes'" "● other  /elsewhere
● a      ~/p/a
  Notes  ~/my notes"
# ... and ';' between entries, '!' leaving a directory out
assert "list '~/p:-1;!~/p/plain;~/p/b:1' | tail -n +3" "  b      ~/p/b
  c      ~/p/b/c"
# ... inside tmux, this session last, marked, so Return goes to the one
# before it
assert "run TMUX=x GBP_TMUX_SESSIONIZER_PATHS= $sessionizer --list | cut -f1" "● a      ~/p/a
· other  /elsewhere (this one)"
# The Machine settings are read each time, over an inherited value (one
# from before an edit), which still wins over the default
echo "GBP_TMUX_SESSIONIZER_PATHS='~/my notes:0:Notes'" > $tmp/.gbpenv-config.local
assert "list '~/p:2' | tail -n +3" "  Notes  ~/my notes"
rm $tmp/.gbpenv-config.local
assert "list '~/p:2' | tail -n +3" "  c      ~/p/b/c"

# A Project's name is the shortest ending of its path no other Project's
# shares, and its session gets that name
mkdir -p $tmp/w/Projects/ADACS $tmp/w/Work/ADACS $tmp/w/Work/solo
assert "run GBP_TMUX_SESSIONIZER_PATHS='~/w:-2' $sessionizer --list | cut -f3 | tail -n +3" "Projects
Projects/ADACS
solo
Work
Work/ADACS"
run GBP_TMUX_SESSIONIZER_PATHS='~/w:-2' $sessionizer $tmp/w/Work/ADACS
assert "head -n 1 $tmp/log" "tmux new-session -d -s Work/ADACS -c $tmp/w/Work/ADACS"
rm $tmp/log

# Going to a directory makes its session there, named after it ('.' and
# spaces made '_'), then attaches; or switches, inside tmux
mkdir -p $tmp/p/x.y
run $sessionizer $tmp/p/x.y
assert "cat $tmp/log" "tmux new-session -d -s x_y -c $tmp/p/x.y
tmux attach-session -t =x_y"
rm $tmp/log
run TMUX=x $sessionizer "$tmp/my notes"
assert "cat $tmp/log" "tmux new-session -d -s my_notes -c $tmp/my notes
tmux switch-client -t =my_notes"
rm $tmp/log
# ... goes back to its session when it has one
run $sessionizer $tmp/p/a
assert "cat $tmp/log" "tmux attach-session -t =a"
rm $tmp/log
# ... or numbers the name when one called that is somewhere else
mkdir -p $tmp/q/other
run $sessionizer $tmp/q/other
assert "cat $tmp/log" "tmux new-session -d -s other_2 -c $tmp/q/other
tmux attach-session -t =other_2"
rm $tmp/log
# ... and a new session sources the project's .tmux-sessionizer.sh
touch $tmp/p/plain/.tmux-sessionizer.sh
run $sessionizer $tmp/p/plain
assert "sed -n 2p $tmp/log" "tmux send-keys -t =plain: source '$tmp/p/plain/.tmux-sessionizer.sh' C-m"
rm $tmp/log
# Where GBP_HOME isn't HOME, tmux gets that install's .tmux.conf
run GBP_HOME=$tmp/shared $sessionizer $tmp/p/a
assert "sort -u $tmp/log" "tmux -f $tmp/shared/.tmux.conf
tmux attach-session -t =a"
rm $tmp/log
assert_raises "run $sessionizer $tmp/nowhere" 2

# A session tmux numbered is renamed to after its directory: 'home' for the
# home directory, and numbered when the name is taken (session 'a' is)
run $sessionizer --name-session 0
assert "cat $tmp/log" "tmux rename-session -t =0 home"
rm $tmp/log
run $sessionizer --name-session 1
assert "cat $tmp/log" "tmux rename-session -t =1 a_2"
rm $tmp/log

# <prefix>-e's script, run in pane $2 (against a stub tmux whose window has
# the panes in $1): from the Agent it selects the Editor, or opens one on
# the Review, as a column on the right; from the Editor, it goes back
cat > $tmp/stubs/tmux << 'EOF'
#!/bin/sh
echo "tmux $*" >> "$LOG"
case $1 in
    list-panes) printf '%b' "$PANES" ;;
    display) echo /some/dir ;;
    split-window) echo %9 ;;
esac
exit 0
EOF
editor() { env -i LOG=$tmp/log PATH=$tmp/stubs:/usr/bin:/bin PANES="$1" $tmux_pkg/bin/scripts/tmux-editor.sh $2; }
editor 'zsh %3\nclaude %1\nnvim %2\n' %1
assert "cat $tmp/log | tail -n 1" "tmux select-pane -t %2"
rm $tmp/log
editor 'zsh %3\nopencode %1\nnvim %2\n' %2
assert "cat $tmp/log | tail -n 1" "tmux select-pane -t %1"
rm $tmp/log
editor 'zsh %3\nnvim %2\n' %2
assert "cat $tmp/log | tail -n 1" "tmux last-pane -t %2"
rm $tmp/log
editor 'zsh %3\nclaude %1\n' %1
assert "cat $tmp/log | tail -n 3" "tmux display -p -t %1 #{pane_current_path}
tmux split-window -b -h -P -F #{pane_id} -t %3 -c /some/dir nvim +Review
tmux set-option -w -t %9 main-pane-width 60% ; select-layout -t %9 main-vertical-mirrored ; select-pane -t %9"
rm $tmp/log

# <prefix>-C and -O's script: it goes to the Agent running in this window, or
# else in this session, or starts it in a new window (the stub lists $PANES
# for the window, $SESSION_PANES for the session)
cat > $tmp/stubs/tmux << 'EOF'
#!/bin/sh
echo "tmux $*" >> "$LOG"
case "$1 $2" in
    "list-panes -s") printf '%b' "$SESSION_PANES" ;;
    "list-panes -t") printf '%b' "$PANES" ;;
    "display -p") case $* in *session_id*) echo '$1' ;; *) echo /some/dir ;; esac ;;
esac
exit 0
EOF
agent() { env -i LOG=$tmp/log PATH=$tmp/stubs:/usr/bin:/bin PANES="$1" SESSION_PANES="$2" $tmux_pkg/bin/scripts/tmux-agent.sh %1 $3; }
agent 'zsh %1\nnvim %2\n' 'claude %5\nzsh %1\nnvim %2\nclaude %7\n' claude
assert "tail -n 1 $tmp/log" "tmux select-window -t %5 ; select-pane -t %5"
rm $tmp/log
agent 'nvim %1\nclaude %2\n' 'claude %5\nnvim %1\nclaude %2\n' claude
assert "tail -n 1 $tmp/log" "tmux select-window -t %2 ; select-pane -t %2"
rm $tmp/log
agent 'claude %1\n' 'claude %1\n' opencode
assert "tail -n 1 $tmp/log" "tmux new-window -t \$1: -c /some/dir -n opencode opencode --port"
rm $tmp/log
assert_raises "agent 'zsh %1\n' 'zsh %1\n' vim" 2

rm -rf $tmp

# The gbpEnv item: a cross when the Login report shows anything, as it
# does for an install with nothing on record, else a tick
tmp=$(cd -P $(mktemp -d) && pwd)
ln -s $(cd .gbpEnv && pwd -P) $tmp/.gbpEnv
item() {
    env -i HOME=$tmp GBP_HOME=$tmp "PATH=$PATH" LANG=en_US.UTF-8 "$@"
}
report=$(item GBPENV_COLOUR=never bash -c '. .gbpEnv/packages/bin/bin/lib/palette.sh; . .gbpEnv/packages/bin/bin/lib/gbpenv-checks.sh; gbpenv_report')
expected="gbpEnv ✓"
[ -n "$report" ] && expected="gbpEnv ✗"
assert "item $tmp/.gbpEnv/packages/tmux/bin/scripts/tmux-gbpenv.sh status | sed 's/#\\[[^]]*\\]//g'" "$expected"
# ... and it never starts the update check
assert_raises "[ ! -e $tmp/.cache/gbpenv/refresh.lock ] && [ ! -e $tmp/.cache/gbpenv/status ]"
rm -rf $tmp

# end of test suite
assert_end tmux_tests
