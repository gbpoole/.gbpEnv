#!/bin/bash

. .test/assert/assert.sh

# gbpPrompt in an interactive login shell: each segment of the preprompt in
# its colour as the git, pyenv and conda state changes, the prompt symbol
# after a failed command, and how long the prompt's own work takes at each
# prompt (its git checks run in the background).  prompt_session.zsh types
# the commands and reads the prompt back; see it for how the prompt is
# written here (<colour>, <dir>, [branch] for the branch icon, etc.).
tmp=$(cd -P $(mktemp -d) && pwd)
git() { command git -c user.name=test -c user.email=test@test -c init.defaultBranch=main "$@"; }

# A repo one commit behind its upstream, and a pyenv whose global version
# is 3.12.1
git init -q --bare $tmp/upstream.git
git clone -q $tmp/upstream.git $tmp/repo 2> /dev/null
git -C $tmp/repo commit -q --allow-empty -m one
git -C $tmp/repo push -q -u origin main 2> /dev/null
git clone -q $tmp/upstream.git $tmp/other 2> /dev/null
git -C $tmp/other commit -q --allow-empty -m two
git -C $tmp/other push -q 2> /dev/null
git -C $tmp/repo fetch -q
mkdir -p $tmp/pyenv
echo 3.12.1 > $tmp/pyenv/version

# In the shell: a stand-in pyenv (none of gbpEnv's pyenv hook), no conda,
# no background git fetch
setup="precmd_functions=(\${precmd_functions:#gbp_pyenv_hook}); pyenv() { :; }; \
export PYENV_ROOT=$tmp/pyenv; unset PYENV_VERSION PYENV_DIR CONDA_DEFAULT_ENV VIRTUAL_ENV; PURE_GIT_PULL=0; \
cd $tmp/repo"
commit="git -c user.name=test -c user.email=test@test commit -q --allow-empty -m three"
timing="() { local s=\$EPOCHREALTIME; repeat 20 { prompt_gbpPrompt_precmd; prompt_pure_precmd } > /dev/null; \
print \$(( (EPOCHREALTIME - s) * 50 )) > $tmp/ms }"

# (In the Palette's colours, by Kanagawa name; a rule above each prompt)
path_seg="<sumiInk5>[rule] | <crystalBlue><dir>"
line=" | <sumiInk5>╰<springGreen>[U+F460] "
global="<fujiGray>[py]3.12.1"
behind="<oniViolet>[branch]main<carpYellow>⇣"
both="<oniViolet>[branch]main<carpYellow>⇣⇡"
# (a pattern: 1 or 2 seconds)
run_time='~*<fujiGray>\[py\]3.12.1 <surimiOrange>[12]s \| <sumiInk5>╰<springGreen>\[U+F460\] '
zsh .test/lib/prompt_session.zsh $tmp \
    "$setup" "$path_seg $behind $global$line" \
    "touch x" "$path_seg <oniViolet>[branch]main<carpYellow>*<carpYellow>⇣ $global$line" \
    "rm x; $commit" "$path_seg $both $global$line" \
    "printf '# a comment\\n\\n3.11 x\\nproj\\n' > $tmp/.python-version" "$path_seg $both <springGreen>[py]3.11:proj$line" \
    "export PYENV_VERSION=python-3.10" "$path_seg $both <springGreen>[py]3.10$line" \
    "unset PYENV_VERSION; rm $tmp/.python-version; export CONDA_DEFAULT_ENV=myenv" \
        "$path_seg $both $global <waveAqua2>[py]myenv$line" \
    "unset CONDA_DEFAULT_ENV; PURE_CMD_MAX_EXEC_TIME=0; sleep 1" "$run_time" \
    "PURE_CMD_MAX_EXEC_TIME=5; false" "$path_seg $both $global | <sumiInk5>╰<samuraiRed>[U+F460] " \
    "export VIRTUAL_ENV=$tmp/venvs/myvenv" "$path_seg $both <springGreen>[py]myvenv$line" \
    "unset VIRTUAL_ENV; $timing" "~*" \
    > $tmp/prompts 2>&1
prompt() { sed -n "$1p" $tmp/prompts; }

# The branch, with the arrows for being behind its upstream; the global
# pyenv version, dimmed
assert "prompt 1" "$path_seg $behind $global$line"
# A dirty marker
assert "prompt 2" "$path_seg <oniViolet>[branch]main<carpYellow>*<carpYellow>⇣ $global$line"
# Ahead too
assert "prompt 3" "$path_seg $both $global$line"
# A .python-version above the directory: comments and blank lines skipped,
# its first word on each line, joined with ':'
assert "prompt 4" "$path_seg $both <springGreen>[py]3.11:proj$line"
# PYENV_VERSION, without a 'python-' prefix
assert "prompt 5" "$path_seg $both <springGreen>[py]3.10$line"
# The conda env
assert "prompt 6" "$path_seg $both $global <waveAqua2>[py]myenv$line"
# The run time of the last command
assert "prompt 7" "$run_time"
# The prompt symbol after a failed command
assert "prompt 8" "$path_seg $both $global | <sumiInk5>╰<samuraiRed>[U+F460] "
# A virtualenv pyenv didn't make, by its name
assert "prompt 9" "$path_seg $both <springGreen>[py]myvenv$line"

# The line editor's hooks and the plugins' widgets give no errors as lines
# are entered (before zsh 5.9, a third zle-line-finish hook set
# zsh-autosuggestions recursing: "maximum nested function level reached")
assert "grep -a -c -e 'nested function level' -e 'command not found' -e ':[0-9]*: ' $tmp/terminal" "0"

# The prompt's own work at each prompt takes under 5 ms
assert "prompt 10" "~*"
ms=$(cat $tmp/ms)
assert_raises "awk 'BEGIN { exit !($ms < 5) }'"

# bash's prompt: host, directory and a symbol coloured by the last status,
# from the Palette (the host in Kanagawa springViolet1, 256-colour 103)
. .test/lib/on_tty.sh
bash_ps1() { on_tty "TMUX=gbpenv-test GBP_LOGIN_REPORT=false TERM=xterm-256color COLORTERM= $(command -v bash) -i -c 'printf %s \"\$PS1\"'"; }
assert "bash_ps1 | grep -c 'h.*W.*_gbp_ps1_colour'" "1"
assert "bash_ps1 | grep -c \"$(printf '\033')\\[38;5;103m\"" "1"

rm -rf $tmp

# end of test suite
assert_end prompt_tests
