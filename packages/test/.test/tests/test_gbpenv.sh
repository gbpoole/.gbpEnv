#!/bin/bash

. .test/assert/assert.sh
. .test/lib/on_tty.sh

# The gbpenv command, and gbp_user_validate, which it asks with.  gbpenv
# runs against a scratch install whose problems are known, with make and
# brew replaced by stubs that log how they were called.
bin=$(cd .gbpEnv/packages/bin/bin && pwd -P)
validate=$bin/autoload/gbp_user_validate
tmp=$(cd -P $(mktemp -d) && pwd)
home=$tmp/home
cache=$home/.cache/gbpenv
sha=0123456789012345678901234567890123456789
mkdir -p $home/.gbpEnv/.git $cache $tmp/stubs $tmp/brew/.git
echo $sha > $home/.gbpEnv/.git/HEAD
for cmd in make brew; do
    printf '#!/bin/sh\necho "%s $*" >> %s/log\n' $cmd $tmp > $tmp/stubs/$cmd
    chmod +x $tmp/stubs/$cmd
done

# Problems: an update available, no 'make update' on record (both fixed by
# make update), Migration notices (one to deal with by hand, one with a
# fix that removes a leftover directory), Homebrew out of date (a slow fix)
problems() {
    rm -f $tmp/log $cache/last-update
    printf 'checked=%s\nhead=%s\nupstream=origin/main\nahead=0\nbehind=2\n' $(date +%s) $sha \
        > $cache/status
    printf '%s\n' "gbpEnv migrate: a notice" "gbpEnv migrate: leftover is left over." \
        "gbpEnv migrate:   fix: rm -rf leftover" > $cache/migrate-notices
    mkdir -p $home/leftover
    touch -t 202001010000 $tmp/brew/.git/FETCH_HEAD
}
# No problems
healthy() {
    rm -f $tmp/log $cache/status $cache/migrate-notices
    date +%s > $cache/last-update
    touch $tmp/brew/.git/FETCH_HEAD
}
env_vars="HOME=$home GBP_HOME=$home GBP_OS=Mac GBP_UPDATE_CHECK=false HOMEBREW_REPOSITORY=$tmp/brew \
PATH=$tmp/stubs:/usr/bin:/bin"
# The Dependencies (deps.sh) gbpenv sees: by default only one that is
# always there
deps='sh required any cmd:sh - -'
gbpenv() { env -i $env_vars GBPENV_DEPS="$deps" $bin/gbpenv "$@"; }
calls() { cat $tmp/log 2> /dev/null; }

# gbp_user_validate: 0 for yes, 1 for no; Return gives the default, and
# end of input the default or no; other keys are ignored
for sh in bash zsh; do
    ask() { printf "$2" | $sh -c ". $validate; gbp_user_validate $1 Q > /dev/null"; }
    assert_raises "ask '' y" 0
    assert_raises "ask '' Y" 0
    assert_raises "ask '' n" 1
    assert_raises "ask '' xy" 0
    assert_raises "ask '' ''" 1
    assert_raises "ask '-d y' '\n'" 0
    assert_raises "ask '-d n' '\n'" 1
    assert_raises "ask '-d y' ''" 0
    assert "printf y | $sh -c '. $validate; gbp_user_validate -d n Proceed'" "Proceed [y/N]? Yes"
    # ... and on a terminal, a key at a time
    assert "on_tty_keys n '$sh -c \". $validate; gbp_user_validate Go; echo \\\$?\"'" "Go (y/n)? No
1"
    assert "on_tty_keys '\r' '$sh -c \". $validate; gbp_user_validate -d y Go; echo \\\$?\"'" "Go [Y/n]? Yes
0"
done

all_well="-- gbpEnv -- ok all is well --------------------------------------------"

# fix -n lists the problems and their fixes, and runs nothing
problems
assert "gbpenv fix -n" "-- gbpEnv -- 5 things to fix -------------------------------------------
  1. ! gbpEnv update available: 2 new commits on origin/main      ~2 min
       gbpenv update  [update]
  2. - No gbpenv update on record for this machine                ~2 min
       gbpenv update  [update_age]
  3. - a notice
       deal with this by hand  [migrate]
  4. - leftover is left over.
       rm -rf leftover  [migrate]
  5. - Homebrew not updated for over 7 days                      ~10 min
       brew update && brew upgrade  [brew]"
assert "calls" ""
assert_raises "test -d $home/leftover"

# fix -y runs every fix once, from the Install directory, then the
# Migrations again once a notice's fix has run, to drop it from the record
problems
gbpenv fix -y > /dev/null
assert "calls" "make -f .gbpEnv/Makefile update
brew update
brew upgrade
make -f .gbpEnv/Makefile migrate"
assert_raises "test -e $home/leftover" 1

# ... recording how long each took, for the Login report's estimates
assert "cut -d' ' -f1 $cache/durations | sort | tr '\n' ' '" "brew update "
rm $cache/durations
# and so do the commands those fixes are
healthy
gbpenv update > /dev/null
gbpenv migrate > /dev/null
gbpenv plugin update > /dev/null
assert "cut -d' ' -f1 $cache/durations | tr '\n' ' '" "update migrate plugins_update "
rm $cache/durations

# --only and --skip choose checks by name
problems
gbpenv fix -y --only migrate,brew > /dev/null
assert "calls" "brew update
brew upgrade
make -f .gbpEnv/Makefile migrate"
problems
gbpenv fix -y --skip update,update_age,brew > /dev/null
assert "calls" "make -f .gbpEnv/Makefile migrate"
problems
gbpenv fix -y --skip migrate > /dev/null
assert_raises "test -d $home/leftover"

# Asked in turn: y for the update, n for the notice's fix, Return for
# Homebrew (whose slow fix defaults to no)
problems
on_tty_keys 'yn\r' "env -i $env_vars GBPENV_DEPS='$deps' $bin/gbpenv fix" > /dev/null
assert "calls" "make -f .gbpEnv/Makefile update"
assert_raises "test -d $home/leftover"
# Return for each takes the defaults: yes, then no for the notice's fix
# (it removes files) and for Homebrew
problems
on_tty_keys '\r\r\r' "env -i $env_vars GBPENV_DEPS='$deps' $bin/gbpenv fix" > /dev/null
assert "calls" "make -f .gbpEnv/Makefile update"
assert_raises "test -d $home/leftover"
# ... and the notice's fix is shown in its question (no to both updates,
# yes to it, no to Homebrew)
problems
assert "on_tty_keys 'nnyn' 'env -i $env_vars GBPENV_DEPS=\"$deps\" $bin/gbpenv fix' | grep '^Run:'" \
    "Run: rm -rf leftover [y/N]? Yes"
assert_raises "test -e $home/leftover" 1
assert "calls" "make -f .gbpEnv/Makefile migrate"

# Without a terminal it won't ask
problems
assert_raises "gbpenv fix < /dev/null" 2
assert "calls" ""

# Nothing to fix
healthy
assert "gbpenv fix" "$all_well"

# status shows the install, checks for updates now, then reports (nothing
# to fetch here; the scratch repo is at a detached commit)
healthy
assert "gbpenv status" "-- gbpEnv -- detached @ 0123456 ----------------------------------------
  ~/.gbpEnv   not on a branch (detached HEAD)
  updated today
-- ok all is well ------------------------------------------------------"
# ... and on a branch that's only here (not pushed), says so
mkdir -p $home/.gbpEnv/.git/refs/heads
echo $sha > $home/.gbpEnv/.git/refs/heads/mine
echo 'ref: refs/heads/mine' > $home/.gbpEnv/.git/HEAD
healthy
assert "gbpenv status | sed -n 2p" "  ~/.gbpEnv   branch mine is local only; no remote equivalent"
echo $sha > $home/.gbpEnv/.git/HEAD
problems
assert "gbpenv status | sed -n 4p | sed 's/ -*\$//'" "-- 3 things need attention"
healthy
date +%s > $cache/last-migrate
assert "gbpenv status | sed -n 3p" "  updated today · migrated today"
rm $cache/last-migrate

# update shows a summary, with make's output in a log, or as it goes with -v
healthy
assert "gbpenv update | sed -n 4p" "  no new commits"
assert "cat $cache/logs/update.log" ""
assert "calls" "make -f .gbpEnv/Makefile update"
echo "gbpEnv migrate: do this" > $cache/migrate-notices
assert "gbpenv update | sed -n '5,6p'" "  Migration notices:
    gbpEnv migrate: do this"
# ... and when make fails, the end of the log
printf '#!/bin/sh\necho "it broke"\nexit 3\n' > $tmp/stubs/make
assert "gbpenv update 2>&1" "x gbpenv update failed; the end of its log (~/.cache/gbpenv/logs/update.log):
    it broke"
assert_raises "gbpenv update" 3
assert "gbpenv update -v 2>&1" "it broke"
printf '#!/bin/sh\necho "%s $*" >> %s/log\n' make $tmp > $tmp/stubs/make

# Commands run make targets from the Install directory; 'gbpenv make' runs
# any target, from the Makefile it's in
healthy
for args in "migrate" "package install bash zsh" "package reinstall bin" \
        "plugin add https://x/y.git" "plugin add https://x/y.git z" "plugin remove z" \
        "plugin update" "test" "test login_report" "test test_gbpenv.sh" \
        "make zsh-plugins-update" "make tests-linux" "make test_gbpenv.sh" \
        "make submodules-init PATHS=a"; do
    (cd / && gbpenv $args) > /dev/null
done
assert "calls" "make -f .gbpEnv/Makefile migrate
make -f .gbpEnv/Makefile bash.install
make -f .gbpEnv/Makefile zsh.install
make -f .gbpEnv/Makefile bin.reinstall
make -f .gbpEnv/Makefile zsh-plugin-add URL=https://x/y.git
make -f .gbpEnv/Makefile zsh-plugin-add URL=https://x/y.git NAME=z
make -f .gbpEnv/Makefile zsh-plugin-remove NAME=z
make -f .gbpEnv/Makefile zsh-plugins-update
make -f .test/Makefile tests
make -f .test/Makefile test_login_report.sh
make -f .test/Makefile test_gbpenv.sh
make -f .gbpEnv/Makefile zsh-plugins-update
make -f .test/Makefile tests-linux
make -f .test/Makefile test_gbpenv.sh
make -f .gbpEnv/Makefile submodules-init PATHS=a"
# ... and fail on what they don't know, running nothing
healthy
for args in "plugin" "plugin remove" "package" "package install" "package frob bash" \
        "package install nosuchpkg" "test nosuchtest" "status now" "migrate now" \
        "cd a b" "config frob" "deps frob" "deps install --frob" "fix --frob"; do
    assert_raises "gbpenv $args" 2
done
assert "calls" ""
assert "gbpenv plugin 2>&1" "Usage: gbpenv plugin add <url> [<name>] | remove <name> | update
gbpenv plugin -h for more"

# Words that aren't Commands fail, suggesting what was probably meant
assert_raises "gbpenv frobnicate" 2
assert "gbpenv frobnicate 2>&1 | head -n 1" "gbpenv: no Command called 'frobnicate'"
assert "gbpenv install bash 2>&1 | head -n 1" \
    "gbpenv: no Command called 'install'; did you mean 'gbpenv package install'?"
assert "gbpenv tests-linux 2>&1 | head -n 1" \
    "gbpenv: no Command called 'tests-linux'; did you mean 'gbpenv make tests-linux'?"
assert "gbpenv stat 2>&1 | head -n 1" "gbpenv: no Command called 'stat'; did you mean 'gbpenv status'?"
assert "calls" ""

# help lists the Commands by group, and every Command has its own (-h)
assert "gbpenv help | grep -c '^ \{2\}[a-z]'" "12"
assert "gbpenv help | grep '^[A-Z]'" "Everyday
Configure
Develop"
for cmd in status update fix deps cd config package plugin test migrate make help; do
    assert "gbpenv $cmd -h | head -n 1 | cut -d' ' -f1-3" "Usage: gbpenv $cmd"
    # ('help make' lists the make targets)
    [ $cmd = help ] || [ $cmd = make ] || assert "gbpenv help $cmd" "$(gbpenv $cmd --help)"
done
assert "gbpenv test -h | head -n 1" "Usage: gbpenv test [<name>...]"
assert "calls" ""
assert_raises "gbpenv help frob" 2
# ... and help make, every documented make target
assert "gbpenv help make | grep -c 'zsh-plugin-add URL=<git url>'" "1"
assert "gbpenv help make | grep -c 'tests-linux-deps '" "1"
assert "gbpenv make | grep -c 'tests-linux-deps '" "1"

# cd prints the path of a place (the gbpenv function goes there)
assert "gbpenv cd" "$(cd .gbpEnv && pwd -P)"
assert "gbpenv ." "$(cd .gbpEnv && pwd -P)"
assert "gbpenv cd home" "$home"
assert "gbpenv cd 3rd_Party" "$home/3rd_Party"
assert "gbpenv cd zsh" "$(cd .gbpEnv && pwd -P)/packages/zsh"
assert_raises "gbpenv cd nowhere" 2

# config lists every Option in the catalogue: its value and where it comes
# from (this machine's file, the environment, or the default)
catalogue=.gbpEnv/packages/bash/.gbpenv-config
assert "gbpenv config | grep -c '^ \{2\}GBP_'" "$(grep -c '^: \${GBP_' $catalogue)"
assert "gbpenv config | grep '^ \{2\}GBP_UPDATE_DAYS' | tr -s ' '" " GBP_UPDATE_DAYS 14 default"
echo "GBP_UPDATE_DAYS=3" > $home/.gbpenv-config.local
assert "gbpenv config | grep '^ \{2\}GBP_UPDATE_DAYS' | tr -s ' '" " GBP_UPDATE_DAYS 3 local"
assert "env_vars=\"\$env_vars GBP_BREW_UPDATE_DAYS=9\" gbpenv config | grep '^ \{2\}GBP_BREW' | tr -s ' '" \
    " GBP_BREW_UPDATE_DAYS 9 inherited"
# ... the first sentence of each Option's comment, not stopping at 'e.g.'
comment() { gbpenv config | sed -n "/^ \{2\}$1 /,/^ \{2\}$2 /p" | sed '1d; $d' | tr -s ' \n' ' '; }
assert "comment GBP_UPDATE_DAYS GBP_BREW_UPDATE_DAYS" \
    " Days after a 'gbpenv update' before the Login report suggests another "
assert "comment GBP_DEPS_WANTED GBP_DEPS_UNWANTED" \
    " Optional and research Dependencies this machine wants (names from docs/dependencies.md, space-separated, e.g. 'conda sshfs gsl'): 'gbpenv deps install' installs them and the Login report checks them, as it does the Core ones "
rm $home/.gbpenv-config.local
# ... and config edit opens that file, starting it first
env_vars="$env_vars EDITOR=true" gbpenv config edit
assert "head -n 1 $home/.gbpenv-config.local" \
    "# Machine settings for this machine (ADR 0004): values for the Options that"
rm $home/.gbpenv-config.local

# Completion: the candidates after the words typed, '<word>:<description>'
complete() { gbpenv __complete "$@" | cut -d: -f1 | tr '\n' ' '; }
assert "complete" "status update fix deps cd config package plugin test migrate make help "
assert "complete package" "install uninstall reinstall "
assert "complete package install | grep -c ' zsh '" "1"
assert "complete fix --only" "$(echo $(.gbpEnv/packages/bin/bin/gbpenv fix -h | sed -n 's/^Checks: //p')) "
assert "complete deps install | cut -d' ' -f1-3" "--force -v sh"
assert "complete cd | cut -d' ' -f1-5" "repo home 3rd_Party cache packages"
assert "complete test | grep -c ' gbpenv '" "1"
assert "complete help | grep -c ' make '" "1"
assert "complete make | cut -d' ' -f1" "init"
assert "complete status" ""

# ... which bash's and zsh's completion functions offer
ln -s $bin/gbpenv $tmp/stubs/gbpenv
# (each run from a file, as the functions are full of quotes)
sed -n '/^_gbpenv_complete()/,/^}/p' .gbpEnv/packages/bash/.bashrc > $tmp/complete.bash
cat >> $tmp/complete.bash << 'EOF'
COMP_WORDS=(gbpenv package install z); COMP_CWORD=3; _gbpenv_complete; echo "${COMPREPLY[*]}"
COMP_WORDS=(gbpenv pa); COMP_CWORD=1; _gbpenv_complete; echo "${COMPREPLY[*]}"
EOF
cat > $tmp/complete.zsh << 'EOF'
_describe() { print -l -- ${(P)${@[-1]}}; }
words=(gbpenv package install z); CURRENT=4
EOF
echo ". $(cd .gbpEnv/packages/zsh/.zsh-config/autoloaded && pwd -P)/_gbpenv" >> $tmp/complete.zsh
assert "env -i $env_vars bash --norc $tmp/complete.bash" "zsh
package"
assert "env -i $env_vars zsh -f $tmp/complete.zsh | grep '^zsh'" "zsh:Package"

# At an interactive prompt, the gbpenv function goes where 'gbpenv cd' says
# ('cd -' comes back); in \$(...) and in a script (bash's inherit the
# function) the path is printed
cat > $tmp/cd.sh << EOF
. $bin/autoload/gbpenv
[ -n "\$BASH_VERSION" ] && export -f gbpenv
cd /
gbpenv cd home; pwd
cd - > /dev/null; pwd
echo "\$(gbpenv cd 3rd_Party)"; pwd
bash -c 'gbpenv cd cache'; pwd
EOF
for sh in bash zsh; do
    case $sh in bash) opts=--norc ;; zsh) opts=-f ;; esac
    assert "on_tty 'env -i $env_vars TERM=dumb $sh $opts -i $tmp/cd.sh 2> /dev/null'" "$home
/
$home/3rd_Party
/
$home/.cache/gbpenv
/"
done

# The menu (a numbered list without fzf): 'status' is first
healthy
assert "on_tty_keys '1\r' 'env -i $env_vars GBPENV_DEPS=\"$deps\" NO_COLOR=1 $bin/gbpenv' | tail -n 2" "  updated today
-- ok all is well ------------------------------------------------------"
# ... echoing the command it runs; a second list for what a Command needs
assert "on_tty_keys '7\r2\r2 3\r' 'env -i $env_vars GBPENV_DEPS=\"$deps\" NO_COLOR=1 $bin/gbpenv' | grep '==>'" \
    "==> gbpenv package reinstall bash bat"
assert "calls" "make -f .gbpEnv/Makefile bash.reinstall
make -f .gbpEnv/Makefile bat.reinstall"
# ... and Return leaves it
assert_raises "on_tty_keys '\r' 'env -i $env_vars GBPENV_DEPS=\"$deps\" NO_COLOR=1 $bin/gbpenv'" 1

# gbpenv deps lists the Dependencies by tier, marking the wanted ones that
# are missing or too old; keeps their versions for the Login report; and
# fails while a wanted one is missing or too old
mkdir -p $home/3rd_Party
touch $home/3rd_Party/Makefile
printf '#!/bin/sh\necho "oldtool 1.5"\n' > $tmp/stubs/oldtool
chmod +x $tmp/stubs/oldtool
deps='sh required any cmd:sh - -
nosuch required any cmd:nosuchtool - -
fakecore core any cmd:fakecoretool - 3rd_Party/fakecore
oldtool core any cmd:oldtool 2.0 3rd_Party/oldtool
fakeopt optional any cmd:fakeopttool - 3rd_Party/fakeopt
linuxonly optional linux cmd:sh - -
fakeres research any lib:fakeres - 3rd_Party/fakeres'
healthy
assert "gbpenv deps" "-- gbpEnv -- dependencies ----------------------------------------------
Required: gbpEnv doesn't work without these
  ok sh
  ! nosuch         missing   install it with the package manager
Core: installed by gbpEnv
  ! fakecore       missing   gbpenv deps install fakecore
  ! oldtool        1.5       needs 2.0: gbpenv deps install oldtool
Optional: GBP_DEPS_WANTED adds them to the checks
  - fakeopt        missing   gbpenv deps install fakeopt
Research: GBP_DEPS_WANTED adds them to the checks
  - fakeres        missing   gbpenv deps install fakeres
Files (inodes): ~/3rd_Party 2"
assert_raises "gbpenv deps" 1
# GBP_DEPS_UNWANTED leaves a Core one out
assert "env_vars=\"\$env_vars GBP_DEPS_UNWANTED=fakecore\" gbpenv deps | grep fakecore" \
    "  - fakecore       missing   left out by GBP_DEPS_UNWANTED"
assert "cat $cache/deps" "oldtool 1.5"
assert "env_vars=\"\$env_vars GBP_DEPS_WANTED=fakeopt\" gbpenv deps | grep fakeopt" \
    "  ! fakeopt        missing   gbpenv deps install fakeopt"

# deps install runs the 3rd_Party targets of the wanted ones missing or too
# old, in the list's order, and fails over one it can't install; or of
# those named, skipping one already there (the times made 0, as a run can
# cross a second)
secs() { "$@" 2>&1 | sed 's/([0-9]* s)$/(0 s)/'; }
healthy
assert "secs gbpenv deps install" "  x nosuch: install it with the package manager (see docs/dependencies.md)
  ok fakecore (0 s)
  ok oldtool (0 s)
gbpenv deps: some installs failed"
assert "calls" "make -C $home/3rd_Party fakecore GBP_HOME=$home PYENV_ROOT=$home/.pyenv
make -C $home/3rd_Party oldtool GBP_HOME=$home PYENV_ROOT=$home/.pyenv"
assert_raises "gbpenv deps install" 1
healthy
assert "secs gbpenv deps install fakeres sh" "  ok sh: installed already (--force installs it again)
  ok fakeres (0 s)"
assert "calls" "make -C $home/3rd_Party fakeres GBP_HOME=$home PYENV_ROOT=$home/.pyenv"
assert_raises "gbpenv deps install nonesuch" 2
# On macOS, one with a Homebrew formula comes from Homebrew (whose stub says
# it has it already, so upgrades it)
deps="$deps
brewed core any cmd:brewedtool - 3rd_Party/brewed brewed-formula"
healthy
gbpenv deps install brewed > /dev/null
assert "calls" "brew list --versions brewed-formula
brew upgrade brewed-formula"
healthy
env_vars="$env_vars GBP_OS=linux" gbpenv deps install brewed > /dev/null
assert "calls" "make -C $home/3rd_Party brewed GBP_HOME=$home PYENV_ROOT=$home/.pyenv"
# ... but where the copy in use is one 3rd_Party installed, from its target,
# so that it's that copy that changes
mkdir -p $home/3rd_Party/bin $tmp/other
printf '#!/bin/sh\necho "brewedtool 1.0"\n' > $home/3rd_Party/bin/brewedtool
cp $home/3rd_Party/bin/brewedtool $tmp/other/brewedtool
chmod +x $home/3rd_Party/bin/brewedtool $tmp/other/brewedtool
healthy
env_vars="$env_vars PATH=$home/3rd_Party/bin:$tmp/stubs:/usr/bin:/bin" gbpenv deps install --force brewed > /dev/null
assert "calls" "make -C $home/3rd_Party brewed GBP_HOME=$home PYENV_ROOT=$home/.pyenv"
# ... and a copy gbpEnv installed that another comes before is listed, unused
assert "env_vars=\"\$env_vars PATH=$tmp/other:$home/3rd_Party/bin:$tmp/stubs:/usr/bin:/bin\" gbpenv deps | grep -A1 brewed | head -n 2" \
    "  ok brewed
    1.0 at ~/3rd_Party/bin/brewedtool, unused"
rm -r $home/3rd_Party/bin $tmp/other
# with --init (from 'make init'), nothing when the GBP_DEPS_INSTALL Option is off
healthy
env_vars="$env_vars GBP_DEPS_INSTALL=false" gbpenv deps install --init > /dev/null 2>&1
assert "calls" ""
deps='sh required any cmd:sh - -'
rm -rf $tmp

# end of test suite
assert_end gbpenv_tests
