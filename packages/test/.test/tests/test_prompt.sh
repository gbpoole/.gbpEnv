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
export PYENV_ROOT=$tmp/pyenv; unset PYENV_VERSION PYENV_DIR CONDA_DEFAULT_ENV; PURE_GIT_PULL=0; \
cd $tmp/repo"
commit="git -c user.name=test -c user.email=test@test commit -q --allow-empty -m three"
timing="() { local s=\$EPOCHREALTIME; repeat 20 { prompt_gbpPrompt_precmd; prompt_pure_precmd } > /dev/null; \
print \$(( (EPOCHREALTIME - s) * 50 )) > $tmp/ms }"

path_seg="<218><dir>"
line=" | <218>╰<green>[U+F460] "
global="<red>[py]3.12.1"
behind="<208>[branch]main<226>[down]"
both="<208>[branch]main<226>[down][up]"
# (a pattern: 1 or 2 seconds)
run_time='~*<red>\[py\]3.12.1 <red>[12]s \| <218>╰<green>\[U+F460\] '
zsh .test/lib/prompt_session.zsh $tmp \
    "$setup" "$path_seg $behind $global$line" \
    "touch x" "$path_seg <208>[branch]main<226>*<226>[down] $global$line" \
    "rm x; $commit" "$path_seg $both $global$line" \
    "printf '# a comment\\n\\n3.11 x\\nproj\\n' > $tmp/.python-version" "$path_seg $both <47>[py]3.11:proj$line" \
    "export PYENV_VERSION=python-3.10" "$path_seg $both <47>[py]3.10$line" \
    "unset PYENV_VERSION; rm $tmp/.python-version; export CONDA_DEFAULT_ENV=myenv" \
        "$path_seg $both $global <35>[py]myenv$line" \
    "unset CONDA_DEFAULT_ENV; PURE_CMD_MAX_EXEC_TIME=0; sleep 1" "$run_time" \
    "PURE_CMD_MAX_EXEC_TIME=5; false" "$path_seg $both $global | <218>╰<red>[U+F460] " \
    "$timing" "~*" \
    > $tmp/prompts 2>&1
prompt() { sed -n "$1p" $tmp/prompts; }

# The branch, with the arrows for being behind its upstream; the global
# pyenv version in its own colour
assert "prompt 1" "$path_seg $behind $global$line"
# A dirty marker
assert "prompt 2" "$path_seg <208>[branch]main<226>*<226>[down] $global$line"
# Ahead too
assert "prompt 3" "$path_seg $both $global$line"
# A .python-version above the directory: comments and blank lines skipped,
# its first word on each line, joined with ':'
assert "prompt 4" "$path_seg $both <47>[py]3.11:proj$line"
# PYENV_VERSION, without a 'python-' prefix
assert "prompt 5" "$path_seg $both <47>[py]3.10$line"
# The conda env
assert "prompt 6" "$path_seg $both $global <35>[py]myenv$line"
# The run time of the last command
assert "prompt 7" "$run_time"
# The prompt symbol after a failed command
assert "prompt 8" "$path_seg $both $global | <218>╰<red>[U+F460] "

# The prompt's own work at each prompt takes under 5 ms
assert "prompt 9" "~*"
ms=$(cat $tmp/ms)
assert_raises "awk 'BEGIN { exit !($ms < 5) }'"

rm -rf $tmp

# end of test suite
assert_end prompt_tests
