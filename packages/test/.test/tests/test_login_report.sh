#!/bin/bash

. .test/assert/assert.sh
. .test/lib/on_tty.sh

# The Login report (bin/lib/gbpenv-checks.sh), in bash and zsh: silent for
# a healthy install, one line per problem otherwise, then how to fix them.
# Each check is driven by a scratch install whose upstream and plugin are
# local repos, so the update check works offline.
lib=$(cd .gbpEnv/packages/bin/bin/lib && pwd -P)/gbpenv-checks.sh
tmp=$(cd -P $(mktemp -d) && pwd)
home=$tmp/home
repo=$home/.gbpEnv
plugins=packages/zsh/.zsh-config/plugins
git() { command git -c user.name=test -c user.email=test@test -c init.defaultBranch=main \
    -c protocol.file.allow=always "$@"; }

# A plugin with two commits, and an install pinned to the first that
# tracks a bare upstream
git init -q $tmp/p1
git -C $tmp/p1 commit -q --allow-empty -m one
git -C $tmp/p1 commit -q --allow-empty -m two
git init -q --bare $tmp/upstream.git
git clone -q $tmp/upstream.git $repo 2> /dev/null
mkdir -p $repo/packages/zsh/.zsh-config
printf 'p1\ncompinit\n' > $repo/packages/zsh/.zsh-config/plugins-list
git -C $repo submodule add -q $tmp/p1 $plugins/p1
git -C $repo/$plugins/p1 checkout -q HEAD~1
git -C $repo add -A
git -C $repo commit -q -m install
git -C $repo push -q -u origin main 2> /dev/null
mkdir -p $home/.cache/gbpenv

# A pinned Dependency (in a copy of 3rd_Party/Makefile, with only it to look
# up) whose upstream has tagged newer releases, a release candidate and a
# date
git init -q $tmp/tagged
git -C $tmp/tagged commit -q --allow-empty -m one
for tag in v1.0 v1.2 v1.10 v2.0-rc1 v20200101.1 nightly; do git -C $tmp/tagged tag $tag; done
mkdir -p $repo/packages/3rd_Party/3rd_Party
sed '/^UPSTREAM-/d' .gbpEnv/packages/3rd_Party/3rd_Party/Makefile > $repo/packages/3rd_Party/3rd_Party/Makefile
printf 'VERSION-fake = 1.2\nUPSTREAM-fake = %s v\n' $tmp/tagged >> $repo/packages/3rd_Party/3rd_Party/Makefile

# A minimal PATH with git (and bash, for the background update check)
testpath=$(dirname $(command -v git)):/usr/bin:/bin:/usr/sbin:/sbin

# A healthy state: updated now, no Migration notices, no update check
healthy() {
    date +%s > $home/.cache/gbpenv/last-update
    rm -f $home/.cache/gbpenv/migrate-notices $home/.cache/gbpenv/status
}

# The Dependencies (deps.sh) the checks see: by default only one that is
# always there
deps='sh required any cmd:sh - -'

# Run commands $2 in shell $1 with the library loaded and only the
# Options in $3 set beyond these
run() {
    env -i HOME=$home PATH=$testpath GBP_HOME=$home GBP_OS=linux GBP_UPDATE_CHECK=false \
        GBP_BREW_UPDATE_DAYS=100000 GBPENV_DEPS="$deps" $3 $(command -v $1) -c ". $lib; $2"
}
report() { run $1 gbpenv_report "$2"; }
# Just the problems: the item lines, without their markers and times
problems() { report $1 "$2" | sed -n -E '/^  [!-] /{s/^  [!-] //; s/ +~[0-9]+ (s|min)$//; p;}'; }
# Items' markers: ! to act now, - when convenient (ASCII without UTF-8)
markers() { report $1 "$2" | sed -n 's/^  \([!-]\) .*/\1/p' | tr -d '\n'; }

one_problem="-- gbpEnv -- 1 thing needs attention -----------------------------------
  - No gbpenv update on record for this machine                   ~2 min
-- gbpenv fix to deal with them ----------------------------------------"

for sh in bash zsh; do
    healthy
    assert "report $sh" ""

    # One problem: a title rule, the line with how long its fix takes, a
    # rule saying how to fix it, 72 columns wide with no terminal
    rm $home/.cache/gbpenv/last-update
    assert "report $sh" "$one_problem"

    # Two, plurals agreeing
    echo $(( $(date +%s) - 20 * 86400 )) > $home/.cache/gbpenv/last-update
    printf 'notice one\nnotice two\n' > $home/.cache/gbpenv/migrate-notices
    assert "report $sh | head -n 1 | sed 's/ -*\$//'" "-- gbpEnv -- 2 things need attention"
    assert "problems $sh" "Last gbpenv update was 20 days ago
2 Migration notices to act on"
    assert "problems $sh GBP_UPDATE_DAYS=30" "2 Migration notices to act on"
    echo notice > $home/.cache/gbpenv/migrate-notices
    assert "problems $sh GBP_UPDATE_DAYS=30" "1 Migration notice to act on"
    # ... a notice's further lines, and its fix, being part of it
    printf 'gbpEnv migrate: one\ngbpEnv migrate:   more of one\ngbpEnv migrate:   fix: rm -rf x\ngbpEnv migrate: two\n' \
        > $home/.cache/gbpenv/migrate-notices
    assert "problems $sh GBP_UPDATE_DAYS=30" "2 Migration notices to act on"
    assert "run $sh '_gbpenv_init; _gbpenv_read_notices; printf %s \"\$_gbpenv_notices\"' | tr '\t' '|'" "one more of one|rm -rf x
two|"
    echo notice > $home/.cache/gbpenv/migrate-notices

    # Dependencies: the wanted ones missing, by whether gbpEnv installs
    # them, and those too old as of the versions 'gbpenv deps' recorded;
    # optional ones only when GBP_DEPS_WANTED names them, and each only on
    # its os
    healthy
    rm -f $home/.cache/gbpenv/deps
    deps='sh required any cmd:sh - -
nosuch required any cmd:nosuchtool - -
fakecore core any cmd:fakecoretool - 3rd_Party/fakecore
oldtool core any cmd:sh 2.0 3rd_Party/oldtool
tpmlike core any dir:$HOME/tpm - 3rd_Party/tpm
fakeopt optional any cmd:fakeopttool - 3rd_Party/fakeopt
maconly core mac cmd:nosuchtool - -'
    assert "problems $sh" "Dependencies to install with the package manager: nosuch
Dependencies to install: fakecore, tpmlike"
    assert "markers $sh" "!!"
    assert "run $sh 'gbpenv_check deps; echo \$_gbpenv_fix'" "gbpenv deps install fakecore tpmlike"
    echo "oldtool 1.5" > $home/.cache/gbpenv/deps
    mkdir $home/tpm
    assert "problems $sh" "Dependencies to install with the package manager: nosuch
Dependencies to install: fakecore, oldtool 1.5 (needs 2.0)"
    assert "problems $sh 'GBP_DEPS_WANTED=fakeopt GBP_OS=Mac'" "Dependencies to install with the package manager: nosuch, maconly
Dependencies to install: fakecore, oldtool 1.5 (needs 2.0), fakeopt"
    echo "oldtool 2.1" > $home/.cache/gbpenv/deps
    assert "problems $sh" "Dependencies to install with the package manager: nosuch
Dependencies to install: fakecore"
    assert "problems $sh GBP_DEPS_UNWANTED=fakecore" "Dependencies to install with the package manager: nosuch"
    # On macOS with Homebrew, one with a formula is one gbpEnv installs
    mkdir -p $tmp/brewbin
    printf '#!/bin/sh\n' > $tmp/brewbin/brew
    chmod +x $tmp/brewbin/brew
    deps="$deps
nosuchbrewed required any cmd:nosuchtool - - nosuch-formula"
    assert "problems $sh 'GBP_OS=Mac PATH=$tmp/brewbin:$testpath'" "Dependencies to install with the package manager: nosuch, maconly
Dependencies to install: fakecore, nosuchbrewed"
    assert "problems $sh" "Dependencies to install with the package manager: nosuch, nosuchbrewed
Dependencies to install: fakecore"
    rm -rf $home/tpm $home/.cache/gbpenv/deps
    deps='sh required any cmd:sh - -'
    # (back to one problem, which has a fix that takes a while)
    echo $(( $(date +%s) - 20 * 86400 )) > $home/.cache/gbpenv/last-update

    # As wide as the terminal, up to 72 columns
    assert "report $sh COLUMNS=50 | awk '{ print length }' | sort -u" "50"
    assert "report $sh COLUMNS=200 | head -n 1 | awk '{ print length }'" "72"

    # Fix times are guesses until a fix has run, then the median of its
    # last runs here
    assert "report $sh | grep -o '~.*'" "~2 min"
    run $sh 'gbpenv_record_duration update 100; gbpenv_record_duration update 300; gbpenv_record_duration update 30'
    assert "report $sh | grep -o '~.*'" "~2 min"
    run $sh 'for t in 1 2 3 4 5 6; do gbpenv_record_duration update 40; done'
    assert "cat $home/.cache/gbpenv/durations" "update 40 40 40 40 40"
    assert "report $sh | grep -o '~.*'" "~40 s"
    rm $home/.cache/gbpenv/durations
    # Migration notices have no time: only a person can act on them
    echo notice > $home/.cache/gbpenv/migrate-notices
    assert "report $sh GBP_UPDATE_DAYS=30 | grep -c '~'" "0"
    healthy

    # Zsh plugins missing
    printf 'p1\nmissing\n' > $repo/packages/zsh/.zsh-config/plugins-list
    assert "problems $sh" "Zsh plugins missing: missing"
    # ... which needs acting on now
    assert "markers $sh" "!"
    printf 'p1\ncompinit\n' > $repo/packages/zsh/.zsh-config/plugins-list

    # A submodule off its Pin, unless a branch is checked out in it
    git -C $repo/$plugins/p1 checkout -q --detach main
    assert "problems $sh" "Submodules not at their Pins: p1"
    git -C $repo/$plugins/p1 checkout -q main
    assert "problems $sh" ""
    git -C $repo/$plugins/p1 checkout -q --detach HEAD~1
    assert "problems $sh" ""

    # ... using the saved Pins while the commit they were saved for is
    # checked out, and git's once it isn't
    run $sh gbpenv_save_pins
    git -C $repo/$plugins/p1 checkout -q --detach main
    assert "problems $sh" "Submodules not at their Pins: p1"
    git -C $repo commit -q -a -m "move the Pin"
    assert "problems $sh" ""
    git -C $repo reset -q --hard HEAD~1
    git -C $repo/$plugins/p1 checkout -q --detach HEAD~1
    assert "problems $sh" ""

    # Homebrew not updated for a while (macOS only; elsewhere the tests set
    # a limit no Homebrew reaches, so the machine's own isn't reported)
    mkdir -p $tmp/brew/.git
    touch $tmp/brew/.git/FETCH_HEAD
    assert "problems $sh 'GBP_OS=Mac HOMEBREW_REPOSITORY=$tmp/brew GBP_BREW_UPDATE_DAYS=7'" ""
    touch -t $(date -r $(( $(date +%s) - 10 * 86400 )) +%Y%m%d%H%M 2> /dev/null \
        || date -d @$(( $(date +%s) - 10 * 86400 )) +%Y%m%d%H%M) $tmp/brew/.git/FETCH_HEAD
    assert "problems $sh 'GBP_OS=Mac HOMEBREW_REPOSITORY=$tmp/brew GBP_BREW_UPDATE_DAYS=7'" "Homebrew not updated for over 7 days"
    assert "problems $sh 'GBP_OS=linux HOMEBREW_REPOSITORY=$tmp/brew GBP_BREW_UPDATE_DAYS=7'" ""

    # The update check: up to date, behind, diverged
    run $sh gbpenv_refresh
    assert "problems $sh" ""
    git clone -q $tmp/upstream.git $tmp/other 2> /dev/null
    git -C $tmp/other commit -q --allow-empty -m upstream
    git -C $tmp/other push -q 2> /dev/null
    assert "problems $sh" ""
    run $sh gbpenv_refresh
    assert "problems $sh" "gbpEnv update available: 1 new commit on origin/main"
    git -C $repo commit -q --allow-empty -m local
    assert "problems $sh" ""
    run $sh gbpenv_refresh
    assert "problems $sh" "gbpEnv has diverged from origin/main (1 local commit, 1 upstream commit); merge it by hand"
    # (which has no fix, so no time)
    assert "report $sh | sed -n 2p" "  ! gbpEnv has diverged from origin/main (1 local commit, 1 upstream commit); merge it by hand"
    git -C $repo reset -q --hard origin/main
    run $sh gbpenv_refresh
    assert "problems $sh" ""
    rm -rf $tmp/other

    # A failing update check is reported once none has worked for a week
    # (the last one that did was just now)
    git -C $repo remote set-url origin $tmp/nowhere.git
    run $sh gbpenv_refresh
    assert "grep error= $home/.cache/gbpenv/status" "error=git fetch from origin failed"
    assert "problems $sh GBP_UPDATE_CHECK=true" ""
    sed -i.bak "s/^last_ok=.*/last_ok=$(( $(date +%s) - 8 * 86400 ))/" $home/.cache/gbpenv/status
    assert "problems $sh GBP_UPDATE_CHECK=true" "No check for gbpEnv updates has worked for 8 days (git fetch from origin failed)"
    assert "problems $sh GBP_UPDATE_CHECK=false" ""
    sed -i.bak "s/^last_ok=.*/last_ok=/" $home/.cache/gbpenv/status
    assert "problems $sh GBP_UPDATE_CHECK=true" "No check for gbpEnv updates has worked yet (git fetch from origin failed)"
    git -C $repo remote set-url origin $tmp/upstream.git
    healthy

    # Plugins with newer upstream commits, where this machine moves the Pins
    # (p1's upstream is at 'two'; the Pin is 'one')
    # ... and pinned Dependencies with newer releases (1.10, the highest
    # release: not the candidate or the date)
    run $sh gbpenv_refresh GBP_UPDATES_PINS=true
    assert "problems $sh GBP_UPDATES_PINS=true" "Zsh plugins with newer upstream commits: p1
Newer releases of pinned Dependencies: fake 1.10"
    assert "problems $sh GBP_UPDATES_PINS=false" ""
    healthy

    # A login starts the update check in the background when one is due
    run $sh gbpenv_report GBP_UPDATE_CHECK=true > /dev/null
    for i in 1 2 3 4 5 6 7 8 9 10; do
        [ -f $home/.cache/gbpenv/status ] && break
        sleep 0.5
    done
    assert "grep -c '^checked=' $home/.cache/gbpenv/status" "1"
    # ... but not again within a day
    sed -i.bak "s/^upstream=.*/upstream=marker/" $home/.cache/gbpenv/status
    run $sh gbpenv_report GBP_UPDATE_CHECK=true > /dev/null
    sleep 1
    assert "grep '^upstream=' $home/.cache/gbpenv/status" "upstream=marker"
    healthy

    # Quick enough for every login: under 50 ms a run
    assert_raises "run $sh 'n=10; s=\$(perl -MTime::HiRes=time -e \"printf q(%d), time*1000\"); \
        for i in 1 2 3 4 5 6 7 8 9 10; do gbpenv_report; done; \
        e=\$(perl -MTime::HiRes=time -e \"printf q(%d), time*1000\"); \
        [ \$(( (e - s) / n )) -lt 50 ]'" 0
done

# The Login action: interactive login shells of an installed copy show the
# report when the GBP_LOGIN_REPORT Option is on, and say nothing when off
shared=$tmp/shared
mkdir -p $shared/.gbpEnv/packages
cp -R .gbpEnv/packages/bash .gbpEnv/packages/zsh .gbpEnv/packages/bin $shared/.gbpEnv/packages
stow -d $shared/.gbpEnv/packages -t $shared bash zsh bin
login() {
    cd $shared && on_tty "env -i HOME=$shared USER='$USER' TERM=xterm-256color TMUX=gbpenv-test \
PATH=/usr/bin:/bin:/usr/sbin:/sbin GBP_UPDATE_CHECK=false GBP_BREW_UPDATE_DAYS=100000 GBPENV_DEPS='$deps' ZDOTDIR=$shared $2 \
$(command -v $1) $3 -c true" | grep -v "^$"
}
# ... its text, without colour and with the UTF-8 glyphs as ASCII
login_text() { login $1 "NO_COLOR=1 $2" "$3" | sed 's/─/-/g; s/•/-/g'; }
report_text=$one_problem
for sh in bash zsh; do
    if [ $sh = bash ]; then opts="--login -i"; else opts="-il"; fi
    assert "login_text $sh GBP_LOGIN_REPORT=true '$opts'" "$report_text"
    assert "login $sh GBP_LOGIN_REPORT=false '$opts'" ""
    assert "login $sh GBP_LOGIN_REPORT=true -i" ""
    # On a terminal it is in the Palette's colours: the marker for something
    # to do when convenient is Kanagawa's dragonBlue (256-colour 66)
    assert "login $sh GBP_LOGIN_REPORT=true '$opts' | grep -c \"$(printf '\033')\[38;5;66m\"" "1"
done

rm -rf $tmp

# end of test suite
assert_end login_report_tests
