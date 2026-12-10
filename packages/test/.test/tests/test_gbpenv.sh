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
# make update), Migration notices, Homebrew out of date (a slow fix)
problems() {
    rm -f $tmp/log $cache/last-update
    printf 'checked=%s\nhead=%s\nupstream=origin/main\nahead=0\nbehind=2\n' $(date +%s) $sha \
        > $cache/status
    echo "a notice" > $cache/migrate-notices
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
assert "gbpenv fix -n" "-- gbpEnv -- 4 things to fix -------------------------------------------
  1. ! gbpEnv update available: 2 new commits on origin/main      ~2 min
       gbpenv update  [update]
  2. - No gbpenv update on record for this machine                ~2 min
       gbpenv update  [update_age]
  3. - 1 Migration notice to act on                                 ~5 s
       gbpenv migrate  [migrate]
  4. - Homebrew not updated for over 7 days                      ~10 min
       brew update && brew upgrade  [brew]"
assert "calls" ""

# fix -y runs every fix once, from the Install directory
problems
gbpenv fix -y > /dev/null
assert "calls" "make -f .gbpEnv/Makefile update
make -f .gbpEnv/Makefile migrate
brew update
brew upgrade"

# ... recording how long each took, for the Login report's estimates
assert "cut -d' ' -f1 $cache/durations | sort | tr '\n' ' '" "brew migrate update "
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
assert "calls" "make -f .gbpEnv/Makefile migrate
brew update
brew upgrade"
problems
gbpenv fix -y --skip update,update_age,brew > /dev/null
assert "calls" "make -f .gbpEnv/Makefile migrate"

# Asked in turn: y for the update, n for the notices, Return for Homebrew
# (whose slow fix defaults to no)
problems
on_tty_keys 'yn\r' "env -i $env_vars GBPENV_DEPS='$deps' $bin/gbpenv fix" > /dev/null
assert "calls" "make -f .gbpEnv/Makefile update"
# Return for each takes the defaults: yes, yes, no
problems
on_tty_keys '\r\r\r' "env -i $env_vars GBPENV_DEPS='$deps' $bin/gbpenv fix" > /dev/null
assert "calls" "make -f .gbpEnv/Makefile update
make -f .gbpEnv/Makefile migrate"

# Without a terminal it won't ask
problems
assert_raises "gbpenv fix < /dev/null" 2
assert "calls" ""

# Nothing to fix
healthy
assert "gbpenv fix" "$all_well"

# status checks for updates now, then reports (nothing to fetch here)
healthy
assert "gbpenv status" "Checking for gbpEnv updates...
$all_well"
problems
assert "gbpenv status | sed -n 2p | sed 's/ -*\$//'" "-- gbpEnv -- 3 things need attention"

# Make targets run from the Install directory, by name or through the
# shorthands
healthy
for args in "update" "migrate" "zsh-plugins-update" "install bash zsh" "reinstall bin" \
        "plugin add https://x/y.git" "plugin add https://x/y.git z" "plugin remove z" \
        "plugin update" "test" "test login_report" "test test_gbpenv.sh" "tests-linux"; do
    (cd / && gbpenv $args) > /dev/null
done
assert "calls" "make -f .gbpEnv/Makefile update
make -f .gbpEnv/Makefile migrate
make -f .gbpEnv/Makefile zsh-plugins-update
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
make -f .test/Makefile tests-linux"
assert_raises "gbpenv plugin" 2
assert_raises "gbpenv install" 2

# help lists the subcommands and every documented make target
assert "gbpenv help | grep -c '^ *gbpenv '" "11"
assert "gbpenv help | grep -c 'zsh-plugin-add URL=<git url>'" "1"
assert "gbpenv help | grep -c 'tests-linux '" "1"
assert "gbpenv help | grep -c 'tests-linux-deps '" "1"

# The menu (a numbered list without fzf): 'status' is first
healthy
assert "on_tty_keys '1\r' 'env -i $env_vars GBPENV_DEPS=\"$deps\" NO_COLOR=1 $bin/gbpenv' | tail -n 2" "Checking for gbpEnv updates...
$all_well"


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
# those named, skipping one already there
healthy
assert "gbpenv deps install 2>&1 | grep -v '==>'" "nosuch: install it with the package manager (see docs/dependencies.md)
gbpenv deps: some installs failed"
assert "calls" "make -C $home/3rd_Party fakecore GBP_HOME=$home PYENV_ROOT=$home/.pyenv
make -C $home/3rd_Party oldtool GBP_HOME=$home PYENV_ROOT=$home/.pyenv"
assert_raises "gbpenv deps install" 1
healthy
assert "gbpenv deps install fakeres sh | grep -v '==>'" "sh: installed already (--force installs it again)"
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
# with --init (from 'make init'), nothing when the GBP_DEPS_INSTALL Option is off
healthy
env_vars="$env_vars GBP_DEPS_INSTALL=false" gbpenv deps install --init > /dev/null 2>&1
assert "calls" ""
deps='sh required any cmd:sh - -'
rm -rf $tmp

# end of test suite
assert_end gbpenv_tests
