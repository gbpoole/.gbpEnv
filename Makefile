#########################################################################
# Use this makefile to install gbpEnv.  See README.md for instructions. #
#########################################################################

# Set the default target to 'init', which performs a full install ('make help' lists targets).
# Each target meant to be run by hand has a line '#> <usage> | <description>' above it;
# 'make help' and the gbpenv command list them from those lines.
.PHONY: default static_dirs devenv_libs
default: init

# Makefile path & directory
MAKEFILE_PATH = $(abspath $(lastword $(MAKEFILE_LIST)))
MAKEFILE_DIR = $(dir $(MAKEFILE_PATH))

# Location of the repository
REPO_DIR = ${MAKEFILE_DIR}

# Root into which we will install everything (parent dir of REPO_DIR)
INSTALL_DIR = $(abspath ${REPO_DIR}/../)

# This ensures that we use standard (what is used in interactive shells) version of echo.
ECHO = /bin/echo

# Makes sure Homebrew is in the path (obviously: not set yet if this is a fresh install!)
export PATH := $(PATH):/opt/homebrew/bin

# Set-up Stow executable: 3rd_Party's build (make stow) first, then PATH's.
# It's looked for by path, since make before 4.4 doesn't give $(shell) the
# PATH exported here.
export PATH := ${INSTALL_DIR}/3rd_Party/bin:$(PATH)
STOW = $(firstword $(wildcard ${INSTALL_DIR}/3rd_Party/bin/stow) $(shell which stow 2> /dev/null))
check_stow:
ifeq (${STOW},)
	$(error No installation of 'Stow' detected.  Either install it with brew, apt-get, etc. or build it with 'make -f .gbpEnv/Makefile stow' from the Install directory)
endif

# Init (default) builds the following targets
#> init | Install from scratch: submodules, Static directories, Packages, Migrations, Dependencies (the default)
init: check_stow submodules-init static_dirs packages-install migrate record-update deps-install

######################################################
## These directories are installed directly because ##
## we don't want their eventual contents to ever be ##
## part of this repository.                         ##
######################################################
#> static_dirs | Copy the Static directories into the Install directory
static_dirs:
	@cp -r ${REPO_DIR}/static_dirs/* ${INSTALL_DIR}

###################################################
## Create list of packages to be managed by Stow ##
###################################################
PACKAGE_LIST=$(notdir $(wildcard ${REPO_DIR}/packages/*))

##################################
## Initialize/update submodules ##
##################################
#> submodules-init [PATHS=...] | Clone missing submodules and move them to their Pins (all, or those in PATHS)
submodules-init: move-to-main
	@cd ${REPO_DIR};git submodule update --init --recursive -- ${PATHS}
#> submodules-update | Move existing submodules to their Pins
submodules-update:
	@cd ${REPO_DIR};git submodule update --recursive

############################################################
## Startup files a package tracks that may already exist  ##
## as plain files (written by an installer, or predating  ##
## the package).  Stow won't link over them, so they are  ##
## moved to <file>.local, which the package sources.      ##
############################################################
LOCAL_FILES_bash = .profile
LOCAL_FILES_zsh = .zshenv
define move_local_files
	@for f in $(LOCAL_FILES_$(1)); do \
	    if [ -f ${INSTALL_DIR}/$$f ] && [ ! -L ${INSTALL_DIR}/$$f ]; then \
	        if [ -e ${INSTALL_DIR}/$$f.local ]; then \
	            $(ECHO) "${INSTALL_DIR}/$$f and $$f.local both exist; merge them into $$f.local and remove $$f"; exit 1; \
	        fi; \
	        mv ${INSTALL_DIR}/$$f ${INSTALL_DIR}/$$f.local; \
	        $(ECHO) "Moved ${INSTALL_DIR}/$$f to $$f.local"; \
	    fi; \
	done
endef

#################################
### Install packages with Stow ##
#################################
.PHONY: $(addsuffix .install,$(PACKAGE_LIST)) packages-install
#> <pkg>.install | Install one Package with Stow
$(addsuffix .install,$(PACKAGE_LIST)):
	$(call move_local_files,$(basename $@))
	@$(ECHO) -n Installing $(basename $@)...
	@${STOW} -t ${INSTALL_DIR} -d ${REPO_DIR}/packages $(basename $@)
	@$(ECHO) Done.
#> packages-install | Install every Package with Stow
packages-install: check_stow $(addsuffix .install,$(PACKAGE_LIST))

##################################
### Unnstall packages with Stow ##
##################################
.PHONY: $(addsuffix .uninstall,$(PACKAGE_LIST)) packages-uninstall
#> <pkg>.uninstall | Uninstall one Package
$(addsuffix .uninstall,$(PACKAGE_LIST)):
	@$(ECHO) -n Uninstalling $(basename $@)...
	@${STOW} -t ${INSTALL_DIR} -d ${REPO_DIR}/packages -D $(basename $@)
	@$(ECHO) Done.
#> packages-uninstall | Uninstall every Package
packages-uninstall: check_stow $(addsuffix .uninstall,$(PACKAGE_LIST))

###################################
### Reinstall packages with Stow ##
###################################
.PHONY: $(addsuffix .reinstall,$(PACKAGE_LIST)) packages-reinstall
#> <pkg>.reinstall | Reinstall one Package (after adding, removing or renaming files in it)
$(addsuffix .reinstall,$(PACKAGE_LIST)):
	$(call move_local_files,$(basename $@))
	@$(ECHO) -n Reinstalling $(basename $@)...
	@${STOW} -t ${INSTALL_DIR} -d ${REPO_DIR}/packages -R $(basename $@)
	@$(ECHO) Done.
#> packages-reinstall | Reinstall every Package
packages-reinstall: check_stow $(addsuffix .reinstall,$(PACKAGE_LIST))

################
## Migrations ##
################
# Bring an existing install up to date after a change to how the
# configuration is laid out.  The steps are in migrate.sh (see the notes
# there on writing one); 'init' and 'update' run them.
.PHONY: migrate
#> migrate | Bring an existing install up to date (run by init and update)
# Their notices are kept in the Login report's records (see record-update).
migrate:
	@mkdir -p ${REPORT_DIR}
	@sh ${REPO_DIR}/migrate.sh ${INSTALL_DIR} | tee ${REPORT_DIR}/migrate-notices
	@date +%s > ${REPORT_DIR}/last-migrate

##########
# Update #
##########
.PHONY: pull update
# Pull the checked-out branch's upstream.  Git's own config is unlinked by
# then, so link it for the pull.
#> pull | Pull this branch's upstream (fast-forward only)
pull: git.install _do_pull git.uninstall
_do_pull: git.install
	@cd ${REPO_DIR};git pull --ff-only
# The install and migrations run in a fresh make, so that packages and
# Migrations added by the pull are seen.  Submodules move to the pulled Pins
# (and new ones are cloned) first.  The Packages are unlinked before the
# pull, so files it removes leave no dead links; if any step fails, every
# Package that can be is linked again, so a failed update never leaves the
# Install directory without its startup files.
#> update | Pull this branch, move submodules to its Pins, reinstall the Packages and migrate
update: check_stow
	@$(MAKE) --no-print-directory -f ${MAKEFILE_PATH} packages-uninstall pull \
	    && $(MAKE) --no-print-directory -f ${MAKEFILE_PATH} submodules-init packages-install migrate record-update \
	    || { $(ECHO) "Update failed; linking the Packages again"; \
	         $(MAKE) --no-print-directory -k -f ${MAKEFILE_PATH} packages-install; exit 1; }
# gbpEnv's branch was renamed from master to main (2026-12-16).  A clone
# still on master pulls it (GitHub keeps a master frozen at the rename, with
# this step), then moves here to main, tracking origin/main, and pulls that.
# It runs before submodules-init, which update's second half (the pulled
# Makefile) runs whatever version of update started it.  Remove this, and
# the frozen master, once every machine has moved.
.PHONY: move-to-main
move-to-main:
	@cd ${REPO_DIR}; \
	if [ "$$(git symbolic-ref --short -q HEAD)" = master ] \
	    && git ls-remote --exit-code --heads origin main > /dev/null 2>&1; then \
	    git fetch -q origin main \
	        && git branch -m master main \
	        && git branch -q -u origin/main main \
	        && git pull -q --ff-only \
	        && $(ECHO) "gbpEnv's branch is now main (it was master)"; \
	fi
# The Login report (bin/lib/gbpenv-checks.sh) reads its records from
# REPORT_DIR: when the install was last updated, the submodules' Pins at
# that commit, and the last Migration notices.
REPORT_DIR = ${INSTALL_DIR}/.cache/gbpenv
.PHONY: record-update
record-update:
	@mkdir -p ${REPORT_DIR}
	@date +%s > ${REPORT_DIR}/last-update
	@GBP_HOME=${INSTALL_DIR} bash -c '. "$$1" && gbpenv_save_pins' gbpenv_save_pins \
	    ${REPO_DIR}/packages/bin/bin/lib/gbpenv-checks.sh

###################
## Palette files ##
###################
# tmux and Ghostty read no shell, so their colours are written out from the
# Palette
PALETTE_SH = ${REPO_DIR}/packages/bin/bin/lib/palette.sh
.PHONY: palette-files
#> palette-files | Write tmux's and Ghostty's colours from the Palette into their Packages (after changing palette.sh)
palette-files:
	@bash -c '. "$$1" && gbp_palette_tmux' _ ${PALETTE_SH} > ${REPO_DIR}/packages/tmux/.tmux-theme.conf
	@bash -c '. "$$1" && gbp_palette_ghostty' _ ${PALETTE_SH} > ${REPO_DIR}/packages/ghostty/.config/ghostty/gbpenv-colours

#################
## Zsh plugins ##
#################
# Zsh plugins are submodules in ZSH_PLUGINS_DIR, loaded in the order of
# ZSH_PLUGINS_LIST (ADR 0005).
ZSH_PLUGINS_DIR = packages/zsh/.zsh-config/plugins
ZSH_PLUGINS_LIST = packages/zsh/.zsh-config/plugins-list
.PHONY: zsh-plugin-add zsh-plugin-remove zsh-plugins-update
#> zsh-plugin-add URL=<git url> | Add a Zsh plugin as a submodule, last in the load order (NAME= to rename)
zsh-plugin-add:
	@test -n "$(URL)" || { $(ECHO) "Usage: make -f .gbpEnv/Makefile zsh-plugin-add URL=<git url> [NAME=<name>]"; exit 1; }
	@cd ${REPO_DIR} \
	    && git submodule add $(URL) $(ZSH_PLUGINS_DIR)/$(_plugin_name) \
	    && $(ECHO) $(_plugin_name) >> $(ZSH_PLUGINS_LIST) \
	    && $(ECHO) "Added $(_plugin_name), last in $(ZSH_PLUGINS_LIST); move it if it must load earlier, then commit."
_plugin_name = $(or $(NAME),$(basename $(notdir $(URL))))
#> zsh-plugin-remove NAME=<name> | Remove a Zsh plugin and its submodule
zsh-plugin-remove:
	@test -n "$(NAME)" || { $(ECHO) "Usage: make -f .gbpEnv/Makefile zsh-plugin-remove NAME=<name>"; exit 1; }
	@cd ${REPO_DIR} \
	    && git submodule deinit -q -f $(ZSH_PLUGINS_DIR)/$(NAME) \
	    && git rm -q -f $(ZSH_PLUGINS_DIR)/$(NAME) \
	    && rm -rf "$$(git rev-parse --git-dir)/modules/$(ZSH_PLUGINS_DIR)/$(NAME)" \
	    && grep -v -x '$(NAME)' $(ZSH_PLUGINS_LIST) > $(ZSH_PLUGINS_LIST).tmp \
	    && mv $(ZSH_PLUGINS_LIST).tmp $(ZSH_PLUGINS_LIST) \
	    && $(ECHO) "Removed $(NAME); commit the change."
# Move every plugin's Pin to its upstream's latest commit and run the tests.
# The new Pins are left for you to review (git diff --submodule) and commit.
#> zsh-plugins-update | Move the Zsh plugins' Pins to their latest commits and run the tests
zsh-plugins-update:
	@cd ${REPO_DIR} && git submodule update --remote $(ZSH_PLUGINS_DIR)
	@cd ${INSTALL_DIR} && $(MAKE) --no-print-directory -k -f .test/Makefile tests
	@cd ${REPO_DIR} && git diff --submodule=log --stat -- $(ZSH_PLUGINS_DIR)

# Move the tmux plugins' Pins (ADR 0007) to their latest commits, as
# zsh-plugins-update does the Zsh plugins'; the new Pins are left for you to
# review (git diff --submodule) and commit.
TMUX_PLUGINS_DIR = packages/tmux/.tmux-plugins
.PHONY: tmux-plugins-update
#> tmux-plugins-update | Move the tmux plugins' Pins to their latest commits and run the tests
tmux-plugins-update:
	@cd ${REPO_DIR} && git submodule update --remote $(TMUX_PLUGINS_DIR)
	@cd ${INSTALL_DIR} && $(MAKE) --no-print-directory -k -f .test/Makefile tests
	@cd ${REPO_DIR} && git diff --submodule=log --stat -- $(TMUX_PLUGINS_DIR)

###################
## Install stow  ##
###################
# From GNU's release tarball, which needs only Perl (a git checkout needs
# autotools), checked against its SHA-256 (as Homebrew's formula records it).
# ftpmirror.gnu.org sends the download to a nearby mirror.
STOW_VERSION = 2.4.1
STOW_SHA256 = 2a671e75fc207303bfe86a9a7223169c7669df0a8108ebdf1a7fe8cd2b88780b
STOW_BUILD = ${INSTALL_DIR}/.cache/stow-build
#> stow | Build GNU Stow into 3rd_Party, where no package manager provides it
.PHONY: stow
stow:
	@rm -rf ${STOW_BUILD} && mkdir -p ${STOW_BUILD}
	@cd ${STOW_BUILD} && curl -fsSL -o stow.tar.gz https://ftpmirror.gnu.org/stow/stow-${STOW_VERSION}.tar.gz
	@cd ${STOW_BUILD} && got=$$( (sha256sum stow.tar.gz 2> /dev/null || shasum -a 256 stow.tar.gz) | cut -d' ' -f1); \
	    if [ "$$got" != "${STOW_SHA256}" ]; then \
	        echo "stow-${STOW_VERSION}.tar.gz: SHA-256 $$got, not the ${STOW_SHA256} recorded: not installing it" >&2; \
	        rm -rf ${STOW_BUILD}; exit 1; \
	    fi
	@cd ${STOW_BUILD} && tar xzf stow.tar.gz && cd stow-${STOW_VERSION} \
	    && ./configure -q --prefix=${INSTALL_DIR}/3rd_Party --with-pmdir=${INSTALL_DIR}/3rd_Party/perl \
	    && make install
	@rm -rf ${STOW_BUILD}

##################
## Dependencies ##
##################
# The tools gbpEnv depends on (docs/dependencies.md): install the Core ones
# and those the GBP_DEPS_WANTED Option names that are missing, unless the
# GBP_DEPS_INSTALL Option is off.  A failure doesn't stop 'init': the
# Login report lists what is still missing.
.PHONY: deps-install
#> deps-install | Install the missing Core Dependencies, and those GBP_DEPS_WANTED names
deps-install:
	-@GBP_HOME=${INSTALL_DIR} bash ${REPO_DIR}/packages/bin/bin/gbpenv deps install --init

##############
# Print help #
##############
#> help | List these targets
.PHONY: help
help:
	@$(ECHO) "Targets (run from the Install directory: make -f .gbpEnv/Makefile <target>):"
	@sed -n 's/^#> //p' ${MAKEFILE_PATH} | awk -F' [|] ' '{ printf "    %-34s %s\n", $$1, $$2 }'
