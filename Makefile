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

# Set-up Stow executable
export PATH := ${INSTALL_DIR}/3rd_Party/bin:$(PATH)
STOW = $(shell which stow)
check_stow:
ifeq (${STOW},)
	$(error No installation of 'Stow' detected.  Either install it with brew, apt-get, etc. or make it first by calling 'make stow')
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
submodules-init:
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
# (and new ones are cloned) first.
#> update | Pull this branch, move submodules to its Pins, reinstall the Packages and migrate
update: packages-uninstall pull
	@$(MAKE) --no-print-directory -f ${MAKEFILE_PATH} submodules-init packages-install migrate record-update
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

#######################
## Generic libraries ##
#######################
generic_libs = stow
.PHONY: $(generic_libs)
$(generic_libs): % : %-download %-config %-build %.install %-clean

###################
## Install stow  ##
###################
#> stow | Build GNU Stow into 3rd_Party, where no package manager provides it
.PHONY: stow
stow: stow-download stow-config stow-build stow.install
stow-download:
	@cd ${REPO_DIR};rm -rf stow
	@cd ${REPO_DIR};git clone https://git.savannah.gnu.org/git/stow.git
stow-config:
	@cd ${REPO_DIR}/stow;aclocal;automake --add-missing;autoconf;./configure --prefix=${INSTALL_DIR}/3rd_Party/ --with-pmdir=${INSTALL_DIR}/3rd_Party/perl
stow-build:
	@cd ${REPO_DIR}/stow;make -j 4
stow.install:
	@cd ${REPO_DIR}/stow;make install
stow-clean:
	@rm -rf ${REPO_DIR}/stow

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
