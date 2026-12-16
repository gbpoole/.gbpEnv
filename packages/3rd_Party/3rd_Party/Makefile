########################################################################
# Builds and installs the tools and libraries gbpEnv depends on that a #
# machine may be missing, into this directory (${GBP_HOME}/3rd_Party), #
# whose bin/, lib/ and include/ .profile puts on the search paths.     #
########################################################################
# Run it from here ('make <target>'), or let 'gbpenv deps install [<name>]'
# run it, which skips what is already installed.  docs/dependencies.md lists
# what gbpEnv depends on and which target installs each.  On macOS, 'gbpenv
# deps install' uses Homebrew instead where it has the Dependency, and
# Homebrew comes before this directory on every search path there (see the
# end of .profile); on Linux, this is where they come from.  Each target meant
# to be run by hand has a line '#> <usage> | <description>' above it, which
# 'make help' lists.  Versions are pinned, as the Zsh plugins' are; move one
# by editing it here.

.PHONY: default
default: help

# The standard echo (as interactive shells use)
ECHO = /bin/echo

# Number of cores to compile with
N_CORES = 4

# This directory (where the Makefile is linked, not the repo), and the
# Install directory above it
MAKEFILE_PATH = $(abspath $(lastword $(MAKEFILE_LIST)))
INSTALL_DIR = $(patsubst %/,%,$(dir $(MAKEFILE_PATH)))
GBP_HOME ?= $(abspath $(INSTALL_DIR)/..)
PYENV_ROOT ?= $(GBP_HOME)/.pyenv
export PATH := $(INSTALL_DIR)/bin:$(PYENV_ROOT)/bin:$(PATH)

# Downloads and builds happen here, and are removed once installed
BUILD = $(INSTALL_DIR)/build
FETCH = curl -fsSL --retry 3

##################
## The platform ##
##################
OS := $(shell uname -s)
ARM := $(filter arm64 aarch64,$(shell uname -m))
ifeq ($(OS),Darwin)
    # Rust-style target triple, as release builds name them
    TRIPLE = $(if $(ARM),aarch64,x86_64)-apple-darwin
    NVIM_PLATFORM = macos-$(if $(ARM),arm64,x86_64)
    NODE_PLATFORM = darwin-$(if $(ARM),arm64,x64)
    TS_PLATFORM = macos-$(if $(ARM),arm64,x64)
    HASH_PLATFORM = macos-$(if $(ARM),arm64,x64)
else
    # (statically linked, so they run whatever the distribution)
    TRIPLE = $(if $(ARM),aarch64,x86_64)-unknown-linux-musl
    NVIM_PLATFORM = linux-$(if $(ARM),arm64,x86_64)
    NODE_PLATFORM = linux-$(if $(ARM),arm64,x64)
    TS_PLATFORM = linux-$(if $(ARM),arm64,x64)
    HASH_PLATFORM = linux-$(if $(ARM),arm64,x64)
    FZF_PLATFORM = linux_$(if $(ARM),arm64,amd64)
endif

##############
## Versions ##
##############
# After changing the version of a release build (neovim, tree-sitter, node,
# fzf, ripgrep, bat, fd), run 'make checksums' and paste what it prints over
# the SHA256- lines under Hashes, below; installs check them.
VERSION-neovim = 0.13.0
VERSION-fzf = 0.75.0
VERSION-ripgrep = 16.0.0
VERSION-fd = 10.5.2
VERSION-bat = 0.27.0
VERSION-tmux = 3.8a
VERSION-libevent = 2.1.13-stable
VERSION-ncurses = 6.5
VERSION-pyenv = v2.9.0
VERSION-pyenv-virtualenv = v1.4.1
VERSION-pyenv-default = 3.14.3
VERSION-uv = 0.13.13
VERSION-poetry = 2.5.3
VERSION-node = 25.4.0
VERSION-tree-sitter = 0.27.2
VERSION-zsh = 5.9
VERSION-lua = 5.4.4
VERSION-luarocks = 3.9.2
VERSION-bitop = 1.0.2
VERSION-gcc = 7.3.0
VERSION-cmake = 3.24.0
VERSION-mpich = 3.2
VERSION-gsl = 2.4
VERSION-gd = 2.2.5
VERSION-cfitsio = 3450
VERSION-fftw2 = 2.1.5
VERSION-fftw3 = 3.3.10

# Where newer releases of those are tagged: the git repo, and the prefix of
# its release tags.  On the machine that moves the Pins (GBP_UPDATES_PINS),
# the daily update check compares them ('make upstreams' lists them), and
# the Login report names the newer ones.
UPSTREAM-neovim = https://github.com/neovim/neovim.git v
UPSTREAM-fzf = https://github.com/junegunn/fzf.git v
UPSTREAM-ripgrep = https://github.com/BurntSushi/ripgrep.git
UPSTREAM-fd = https://github.com/sharkdp/fd.git v
UPSTREAM-bat = https://github.com/sharkdp/bat.git v
UPSTREAM-tmux = https://github.com/tmux/tmux.git
UPSTREAM-pyenv = https://github.com/pyenv/pyenv.git v
UPSTREAM-pyenv-virtualenv = https://github.com/pyenv/pyenv-virtualenv.git v
UPSTREAM-uv = https://github.com/astral-sh/uv.git
UPSTREAM-poetry = https://github.com/python-poetry/poetry.git
UPSTREAM-node = https://github.com/nodejs/node.git v
UPSTREAM-tree-sitter = https://github.com/tree-sitter/tree-sitter.git v

############
## Hashes ##
############
# SHA-256 of each release build gbpEnv downloads, for Linux (see verify,
# below), at the versions above; fzf's is of its binary.  'make checksums'
# prints them anew after a version bump (and is how these were made, checked
# against the checksum files upstream publishes, where there are any).

SHA256-neovim-linux-x64 = c5729f72f4e1928b5a986237f6b9e0751471724734389c3d6110dab857a805a0
SHA256-tree-sitter-linux-x64 = 7ed56d152c52437397b9fcaa43cf341f49933cecc1ca291843f0d347c6e2cb3a
SHA256-node-linux-x64 = 5951a889ab65b3a73cc88e6d412d70499f523a89fe553b5349471af7586f2be2
SHA256-fzf-linux-x64 = 2d70610518863239656b5cafdeea3c1af93e3a0bb8d584aeb1bb090157eec27b
SHA256-ripgrep-linux-x64 = 54268ab4643c00a290a29b0086066d64b3f56236dd805ec64629a86f9bd29fd0
SHA256-bat-linux-x64 = 350b244087c555d316f82c3c2ee45e3273b4dac2530890be892452eb8aa3d22c
SHA256-fd-linux-x64 = 7e2d07fa2b8807642aaec67b7e2972a9fbe4db26fcb340a7372392db42b26694
SHA256-neovim-linux-arm64 = 2b7008f7f7dbf794b5d9e9a21422d629b4e46df98954b67eca1e0700c21f98b8
SHA256-tree-sitter-linux-arm64 = 34fcc5c4fa7bdd2058a2a45a03b6eb9a49b03a93b6d52ec750f99b1516d98d33
SHA256-node-linux-arm64 = b059f504162053f4a5d71e85f3d1d89032a7c14eb1a7223c76ef2ff9ce34612c
SHA256-fzf-linux-arm64 = 85d0838527dc99fe2e73057e7940fb166cd513ac28c49a878eccc323c46b5446
SHA256-ripgrep-linux-arm64 = 374f1886be881e8e8683d7107278f7af1b6017fda75eb97de71f5783f42b0110
SHA256-bat-linux-arm64 = 4a071fc6bcf3cd6eca70981b172cf0f0e25ba8caa286daddaf4303576172f9bd
SHA256-fd-linux-arm64 = 63ea52cb31586e6d98efa2f06d73d542f16c7d0c4af0f07b579aaf9714cf907a

#############
## Helpers ##
#############
# Install release build $(2) of tool $(1), whose tarball holds a directory
# of the same name and has SHA-256 hash $(4) (see verify): copy its binary
# $(3) into bin/ and its man pages into share/man/man1/
define release
	@mkdir -p $(BUILD) $(INSTALL_DIR)/bin $(INSTALL_DIR)/share/man/man1
	cd $(BUILD) && $(FETCH) -o $(2).tar.gz $(1)/$(2).tar.gz
	$(call verify,$(BUILD)/$(2).tar.gz,$(4))
	cd $(BUILD) && tar xzf $(2).tar.gz
	cp $(BUILD)/$(2)/$(3) $(INSTALL_DIR)/bin/
	find $(BUILD)/$(2) -name '*.1' -exec cp {} $(INSTALL_DIR)/share/man/man1/ \;
	rm -rf $(BUILD)/$(2) $(BUILD)/$(2).tar.gz
endef

# Check that file $(1) has SHA-256 hash $(2), the SHA256-<name>-<platform>
# recorded below for this platform; one that doesn't is deleted and the
# install stops.  Hashes are recorded for Linux only (macOS gets these from
# Homebrew), so elsewhere it says the file isn't verified.  After a version
# bump, 'make checksums' prints the new lines.
define verify
	@if [ -z "$(2)" ]; then \
	    echo "$(notdir $(1)): no SHA-256 recorded for $(HASH_PLATFORM), so not verified"; \
	else \
	    got=$$( (sha256sum $(1) 2> /dev/null || shasum -a 256 $(1)) | cut -d' ' -f1); \
	    if [ "$$got" != "$(2)" ]; then \
	        echo "$(notdir $(1)): SHA-256 $$got, not the $(2) recorded: not installing it" >&2; \
	        rm -f $(1); exit 1; \
	    fi; \
	fi
endef

# Check out tag $(2) of git repo $(1) in directory $(3), making that a
# clone of it if it isn't one yet
define git_tag
	if [ ! -d $(3)/.git ]; then git init -q $(3) && git -C $(3) remote add origin $(1); fi
	git -C $(3) fetch -q --depth 1 origin tag $(2) \
	    && git -C $(3) -c advice.detachedHead=false checkout -q $(2)
endef

# Each release build's name and URL for this platform (its OS and ARM may be
# given, as checksums does), and 'bin' where the hash is of the binary inside
.PHONY: print-downloads
print-downloads:
	@echo "neovim https://github.com/neovim/neovim/releases/download/v$(VERSION-neovim)/nvim-$(NVIM_PLATFORM).tar.gz"
	@echo "tree-sitter https://github.com/tree-sitter/tree-sitter/releases/download/v$(VERSION-tree-sitter)/tree-sitter-$(TS_PLATFORM).gz"
	@echo "node https://nodejs.org/dist/v$(VERSION-node)/node-v$(VERSION-node)-$(NODE_PLATFORM).tar.gz"
	@echo "fzf https://github.com/junegunn/fzf/releases/download/v$(VERSION-fzf)/fzf-$(VERSION-fzf)-$(FZF_PLATFORM).tar.gz bin"
	@echo "ripgrep https://github.com/BurntSushi/ripgrep/releases/download/$(VERSION-ripgrep)/ripgrep-$(VERSION-ripgrep)-$(TRIPLE).tar.gz"
	@echo "bat https://github.com/sharkdp/bat/releases/download/v$(VERSION-bat)/bat-v$(VERSION-bat)-$(TRIPLE).tar.gz"
	@echo "fd https://github.com/sharkdp/fd/releases/download/v$(VERSION-fd)/fd-v$(VERSION-fd)-$(TRIPLE).tar.gz"

#> checksums | Print the SHA-256 lines for the release builds at their versions (Linux x64 and arm64), to paste in after a version bump
.PHONY: checksums
checksums:
	@tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT; \
	for arm in '' aarch64; do \
	    platform=linux-$$([ -n "$$arm" ] && echo arm64 || echo x64); \
	    make -s -f $(MAKEFILE_PATH) print-downloads OS=Linux ARM=$$arm | while read -r name url kind; do \
	        $(FETCH) -o "$$tmp/download" "$$url" || { echo "can't fetch $$url" >&2; exit 1; }; \
	        file=$$tmp/download; \
	        if [ "$$kind" = bin ]; then tar xzf "$$tmp/download" -C "$$tmp" && file=$$tmp/$$name; fi; \
	        echo "SHA256-$$name-$$platform = $$( (sha256sum "$$file" 2> /dev/null || shasum -a 256 "$$file") | cut -d' ' -f1)"; \
	        rm -f "$$file" "$$tmp/download"; \
	    done; \
	done

######################
## Core Dependencies #
######################
#> neovim | Neovim (nvim), a release build
.PHONY: neovim
neovim:
	@mkdir -p $(BUILD)
	cd $(BUILD) && $(FETCH) -o nvim.tar.gz \
	    https://github.com/neovim/neovim/releases/download/v$(VERSION-neovim)/nvim-$(NVIM_PLATFORM).tar.gz
	$(call verify,$(BUILD)/nvim.tar.gz,$(SHA256-neovim-$(HASH_PLATFORM)))
	cd $(BUILD) && tar xzf nvim.tar.gz
	@# (the old runtime goes first, so none of its files outlive it)
	rm -rf $(INSTALL_DIR)/share/nvim/runtime $(INSTALL_DIR)/lib/nvim
	cp -R $(BUILD)/nvim-$(NVIM_PLATFORM)/. $(INSTALL_DIR)/
	rm -rf $(BUILD)/nvim.tar.gz $(BUILD)/nvim-$(NVIM_PLATFORM)

# fzf's install script fetches the release build for this platform, and
# writes the shell setup that .bashrc and .zshrc source
#> fzf | fzf, in ${GBP_HOME}/.fzf
.PHONY: fzf
fzf:
	$(call git_tag,https://github.com/junegunn/fzf.git,v$(VERSION-fzf),$(GBP_HOME)/.fzf)
	cd $(GBP_HOME)/.fzf && ./install --key-bindings --completion --no-update-rc --no-fish
	@# (its installer downloads the binary, so that's what's checked)
	$(call verify,$(GBP_HOME)/.fzf/bin/fzf,$(SHA256-fzf-$(HASH_PLATFORM)))

#> ripgrep | ripgrep (rg), a release build
.PHONY: ripgrep
ripgrep:
	$(call release,https://github.com/BurntSushi/ripgrep/releases/download/$(VERSION-ripgrep),ripgrep-$(VERSION-ripgrep)-$(TRIPLE),rg,$(SHA256-ripgrep-$(HASH_PLATFORM)))

# tmux has no release builds: build it, with its own libevent and ncurses
# linked in (built in $(BUILD), not installed), so that it needs nothing
# from the system but a C compiler and yacc (bison or byacc), for its
# parser.  ncurses installs no terminfo database
# of its own: tmux reads the system's.
TMUX_DEPS = $(BUILD)/tmux-deps
#> tmux | tmux, built from source
.PHONY: tmux
tmux:
	@command -v yacc > /dev/null 2>&1 || command -v bison > /dev/null 2>&1 || command -v byacc > /dev/null 2>&1 \
	    || { $(ECHO) "tmux: building it needs yacc; install bison (or byacc) with the package manager" >&2; exit 1; }
	@mkdir -p $(BUILD)
	cd $(BUILD) && $(FETCH) -o libevent.tar.gz \
	    https://github.com/libevent/libevent/releases/download/release-$(VERSION-libevent)/libevent-$(VERSION-libevent).tar.gz \
	    && tar xzf libevent.tar.gz
	cd $(BUILD)/libevent-$(VERSION-libevent) && ./configure -q --prefix=$(TMUX_DEPS) \
	    --disable-shared --disable-openssl --disable-samples --disable-libevent-regress \
	    && make -s -j $(N_CORES) && make -s install
	cd $(BUILD) && $(FETCH) -o ncurses.tar.gz https://ftp.gnu.org/gnu/ncurses/ncurses-$(VERSION-ncurses).tar.gz \
	    && tar xzf ncurses.tar.gz
	cd $(BUILD)/ncurses-$(VERSION-ncurses) && ./configure -q --prefix=$(TMUX_DEPS) \
	    --without-shared --without-cxx --without-cxx-binding --without-ada --without-manpages \
	    --without-progs --without-tests --without-debug --enable-widec --disable-db-install \
	    --with-default-terminfo-dir=/usr/share/terminfo \
	    --with-terminfo-dirs=/etc/terminfo:/lib/terminfo:/usr/share/terminfo:/usr/lib/terminfo \
	    && make -s -j $(N_CORES) && make -s install
	cd $(BUILD) && $(FETCH) -o tmux.tar.gz \
	    https://github.com/tmux/tmux/releases/download/$(VERSION-tmux)/tmux-$(VERSION-tmux).tar.gz \
	    && tar xzf tmux.tar.gz
	cd $(BUILD)/tmux-$(VERSION-tmux) && PKG_CONFIG=false ./configure -q --prefix=$(INSTALL_DIR) --disable-jemalloc \
	    CPPFLAGS="-I$(TMUX_DEPS)/include -I$(TMUX_DEPS)/include/ncursesw" LDFLAGS="-L$(TMUX_DEPS)/lib" \
	    LIBEVENT_CORE_CFLAGS="-I$(TMUX_DEPS)/include" LIBEVENT_CORE_LIBS="-L$(TMUX_DEPS)/lib -levent_core" \
	    LIBTINFO_CFLAGS="-I$(TMUX_DEPS)/include/ncursesw" LIBTINFO_LIBS="-L$(TMUX_DEPS)/lib -lncursesw" \
	    && make -s -j $(N_CORES) && make -s install
	rm -rf $(BUILD)/libevent* $(BUILD)/ncurses* $(BUILD)/tmux* $(TMUX_DEPS)

# pyenv and its virtualenv plugin, cloned at their tags if not there yet; an
# existing pyenv is left as it is (its pyenv-update plugin moves it)
#> pyenv | pyenv, with pyenv-virtualenv and pyenv-update, in ${GBP_HOME}/.pyenv
.PHONY: pyenv
pyenv:
	@if [ -d $(PYENV_ROOT)/.git ]; then \
	    $(ECHO) "pyenv: $(PYENV_ROOT) is there already; 'pyenv update' moves it"; \
	else \
	    git clone -q --depth 1 --branch $(VERSION-pyenv) -c advice.detachedHead=false \
	        https://github.com/pyenv/pyenv.git $(PYENV_ROOT) \
	    && git clone -q --depth 1 --branch $(VERSION-pyenv-virtualenv) -c advice.detachedHead=false \
	        https://github.com/pyenv/pyenv-virtualenv.git $(PYENV_ROOT)/plugins/pyenv-virtualenv \
	    && git clone -q https://github.com/pyenv/pyenv-update.git $(PYENV_ROOT)/plugins/pyenv-update; \
	fi

# The default Python environment that interactive shells activate (named by
# GBP_PYENV_DEFAULT_ENV in .profile); also made the 'pyenv global' version.
# Safe to re-run, e.g. after changing VERSION-pyenv-default.  Building
# Python needs the development headers of its libraries (see
# docs/dependencies.md).
# (pyenv by its path: macOS make 3.81 runs a plain command with the PATH make
# started with, which lacks a pyenv cloned in the same run)
PYENV = $(PYENV_ROOT)/bin/pyenv
PYENV_DEFAULT_ENV = $(or ${GBP_PYENV_DEFAULT_ENV},default)
#> pyenv-default | Build Python $(VERSION-pyenv-default) and make it the default environment
.PHONY: pyenv-default
pyenv-default:
	$(PYENV) install -s ${VERSION-pyenv-default}
	@link="$(PYENV_ROOT)/versions/${PYENV_DEFAULT_ENV}"; \
	    if [ -L "$$link" ] && [ ! -e "$$link" ]; then rm "$$link"; fi
	$(PYENV) prefix ${PYENV_DEFAULT_ENV} > /dev/null 2>&1 || \
	    $(PYENV) virtualenv ${VERSION-pyenv-default} ${PYENV_DEFAULT_ENV}
	$(PYENV) global ${PYENV_DEFAULT_ENV}

# The release build needs libatomic, which a minimal RHEL or Rocky lacks
# (Ubuntu's gcc brings it), so one that won't run says which libraries are
# missing.
#> node | Node.js, a release build
.PHONY: node
node:
	cd $(INSTALL_DIR) && $(FETCH) -o node.tar.gz \
	    https://nodejs.org/dist/v$(VERSION-node)/node-v$(VERSION-node)-$(NODE_PLATFORM).tar.gz
	$(call verify,$(INSTALL_DIR)/node.tar.gz,$(SHA256-node-$(HASH_PLATFORM)))
	cd $(INSTALL_DIR) && tar xzf node.tar.gz && rm node.tar.gz
	cd $(INSTALL_DIR) && ln -sfn node-v$(VERSION-node)-$(NODE_PLATFORM) node
	@$(INSTALL_DIR)/node/bin/node --version > /dev/null 2>&1 || { \
	    echo "node won't run here; it needs these libraries (libatomic is in the 'libatomic' package):"; \
	    ldd $(INSTALL_DIR)/node/bin/node | grep 'not found'; exit 1; }

# The release build needs a recent glibc (2.39 for 0.27), which clusters
# and Rocky 9 don't have, so where it won't run it is built with cargo
# instead (installing Rust first, if it isn't there).
#> tree-sitter | The tree-sitter CLI, a release build (or built with cargo where that won't run)
.PHONY: tree-sitter
tree-sitter:
	@mkdir -p $(BUILD) $(INSTALL_DIR)/bin
	cd $(BUILD) && $(FETCH) -o tree-sitter.gz \
	    https://github.com/tree-sitter/tree-sitter/releases/download/v$(VERSION-tree-sitter)/tree-sitter-$(TS_PLATFORM).gz
	$(call verify,$(BUILD)/tree-sitter.gz,$(SHA256-tree-sitter-$(HASH_PLATFORM)))
	cd $(BUILD) && gunzip -f tree-sitter.gz && chmod +x tree-sitter
	@if $(BUILD)/tree-sitter --version > /dev/null 2>&1; then \
	    mv $(BUILD)/tree-sitter $(INSTALL_DIR)/bin/; \
	else \
	    rm -f $(BUILD)/tree-sitter; \
	    echo "tree-sitter's release build won't run here: building it with cargo"; \
	    cargo=$$(command -v cargo || echo $(GBP_HOME)/.cargo/bin/cargo); \
	    [ -x "$$cargo" ] || make -f $(MAKEFILE_PATH) rust || exit 1; \
	    $$cargo install --locked --quiet --force tree-sitter-cli --version $(VERSION-tree-sitter) --root $(INSTALL_DIR); \
	fi

##########################
## Optional Dependencies #
##########################
# bat's themes, Kanagawa's included, are read from a cache that each new
# version of bat must rebuild
#> bat | bat, a release build, and its theme cache
.PHONY: bat
bat:
	$(call release,https://github.com/sharkdp/bat/releases/download/v$(VERSION-bat),bat-v$(VERSION-bat)-$(TRIPLE),bat,$(SHA256-bat-$(HASH_PLATFORM)))
	$(INSTALL_DIR)/bin/bat cache --build

#> fd | fd, a release build
.PHONY: fd
fd:
	$(call release,https://github.com/sharkdp/fd/releases/download/v$(VERSION-fd),fd-v$(VERSION-fd)-$(TRIPLE),fd,$(SHA256-fd-$(HASH_PLATFORM)))

#> uv | uv (and uvx), a release build
.PHONY: uv
uv:
	@mkdir -p $(BUILD) $(INSTALL_DIR)/bin
	cd $(BUILD) && $(FETCH) -o uv.tar.gz \
	    https://github.com/astral-sh/uv/releases/download/$(VERSION-uv)/uv-$(TRIPLE).tar.gz \
	    && tar xzf uv.tar.gz
	cp $(BUILD)/uv-$(TRIPLE)/uv $(BUILD)/uv-$(TRIPLE)/uvx $(INSTALL_DIR)/bin/
	rm -rf $(BUILD)/uv.tar.gz $(BUILD)/uv-$(TRIPLE)

# Poetry's installer, into its own directory (it needs python3)
#> poetry | Poetry, in 3rd_Party/poetry
.PHONY: poetry
poetry:
	@mkdir -p $(INSTALL_DIR)/bin
	$(FETCH) https://install.python-poetry.org \
	    | POETRY_HOME=$(INSTALL_DIR)/poetry POETRY_VERSION=$(VERSION-poetry) python3 -
	ln -sf ../poetry/bin/poetry $(INSTALL_DIR)/bin/poetry

# Node, linked as 3rd_Party/node, which .profile puts on PATH
# Rust, with rustup, in ${GBP_HOME}/.cargo (whose env .profile sources)
#> rust | Rust (cargo, rustup), in ${GBP_HOME}/.cargo
.PHONY: rust
rust:
	$(FETCH) https://sh.rustup.rs | CARGO_HOME=$(GBP_HOME)/.cargo RUSTUP_HOME=$(GBP_HOME)/.rustup \
	    sh -s -- -y -q --no-modify-path

# (from SourceForge, which keeps every release; zsh.org moves old ones)
#> zsh | zsh $(VERSION-zsh), built from source
.PHONY: zsh
zsh:
	@mkdir -p $(BUILD)
	cd $(BUILD) && $(FETCH) -o zsh.tar.xz https://downloads.sourceforge.net/project/zsh/zsh/$(VERSION-zsh)/zsh-$(VERSION-zsh).tar.xz \
	    && tar xJf zsh.tar.xz
	cd $(BUILD)/zsh-$(VERSION-zsh) && ./configure -q --prefix=$(INSTALL_DIR) \
	    && make -s -j $(N_CORES) && make -s install
	rm -rf $(BUILD)/zsh.tar.xz $(BUILD)/zsh-$(VERSION-zsh)

# The targets below build in steps: <name>-download, -config, -build,
# -install and -clean
generic_libs = lua luarocks bitop imgcat gcc cmake mpich gsl cfitsio gd fftw2 fftw3
.PHONY: $(generic_libs)
$(generic_libs): % : %-download %-config %-build %-install %-clean

#> lua | Lua $(VERSION-lua)
lua-download:
	@mkdir -p $(BUILD)
	cd $(BUILD) && $(FETCH) -o lua.tar.gz https://www.lua.org/ftp/lua-$(VERSION-lua).tar.gz && tar xzf lua.tar.gz
lua-config:
lua-build:
	cd $(BUILD)/lua-$(VERSION-lua) && make all test
lua-install:
	cd $(BUILD)/lua-$(VERSION-lua) && make install INSTALL_TOP=$(INSTALL_DIR)
lua-clean:
	rm -rf $(BUILD)/lua.tar.gz $(BUILD)/lua-$(VERSION-lua)

#> luarocks | LuaRocks $(VERSION-luarocks), Lua's package manager
luarocks-download:
	@mkdir -p $(BUILD)
	cd $(BUILD) && $(FETCH) -o luarocks.tar.gz \
	    https://luarocks.github.io/luarocks/releases/luarocks-$(VERSION-luarocks).tar.gz && tar xzf luarocks.tar.gz
luarocks-config:
	cd $(BUILD)/luarocks-$(VERSION-luarocks) && ./configure --prefix=$(INSTALL_DIR)
luarocks-build:
	cd $(BUILD)/luarocks-$(VERSION-luarocks) && make -j $(N_CORES)
luarocks-install:
	cd $(BUILD)/luarocks-$(VERSION-luarocks) && make install
luarocks-clean:
	rm -rf $(BUILD)/luarocks.tar.gz $(BUILD)/luarocks-$(VERSION-luarocks)

#> bitop | LuaBitOp $(VERSION-bitop), bitwise operations for Lua
bitop-download:
	@mkdir -p $(BUILD)
	cd $(BUILD) && $(FETCH) -o bitop.tar.gz http://bitop.luajit.org/download/LuaBitOp-$(VERSION-bitop).tar.gz \
	    && tar xzf bitop.tar.gz
bitop-config:
bitop-build:
	cd $(BUILD)/LuaBitOp-$(VERSION-bitop) && make $(if $(filter Darwin,$(OS)),macosx,)
bitop-install:
	cd $(BUILD)/LuaBitOp-$(VERSION-bitop) && make install
bitop-clean:
	rm -rf $(BUILD)/bitop.tar.gz $(BUILD)/LuaBitOp-$(VERSION-bitop)

#> imgcat | imgcat, which shows images in the terminal
imgcat-download:
	@mkdir -p $(BUILD)
	cd $(BUILD) && git clone -q https://github.com/eddieantonio/imgcat
imgcat-config:
	cd $(BUILD)/imgcat && autoconf && ./configure
imgcat-build:
	cd $(BUILD)/imgcat && make -j $(N_CORES)
imgcat-install:
	cd $(BUILD)/imgcat && make install PREFIX=$(INSTALL_DIR)
imgcat-clean:
	rm -rf $(BUILD)/imgcat

#> gcc | GCC $(VERSION-gcc), C and C++ (takes about 2 hours)
gcc-download:
	@mkdir -p $(BUILD)
	cd $(BUILD) && $(FETCH) -o gcc.tar.gz https://ftp.gnu.org/gnu/gcc/gcc-$(VERSION-gcc)/gcc-$(VERSION-gcc).tar.gz \
	    && tar xzf gcc.tar.gz
	cd $(BUILD)/gcc-$(VERSION-gcc) && ./contrib/download_prerequisites
gcc-config:
	mkdir -p $(BUILD)/build-gcc
	cd $(BUILD)/build-gcc && ../gcc-$(VERSION-gcc)/configure --prefix=$(INSTALL_DIR) \
	    --enable-languages=c,c++ --disable-multilib
gcc-build:
	cd $(BUILD)/build-gcc && make -j $(N_CORES)
gcc-install:
	cd $(BUILD)/build-gcc && make install
gcc-clean:
	rm -rf $(BUILD)/build-gcc $(BUILD)/gcc.tar.gz $(BUILD)/gcc-$(VERSION-gcc)

#> cmake | CMake $(VERSION-cmake)
cmake-download:
	@mkdir -p $(BUILD)
	cd $(BUILD) && $(FETCH) -o cmake.tar.gz \
	    https://cmake.org/files/v$(basename $(VERSION-cmake))/cmake-$(VERSION-cmake).tar.gz && tar xzf cmake.tar.gz
cmake-config:
	mkdir -p $(BUILD)/build-cmake
	cd $(BUILD)/build-cmake && ../cmake-$(VERSION-cmake)/bootstrap --prefix=$(INSTALL_DIR) --parallel=$(N_CORES)
cmake-build:
	cd $(BUILD)/build-cmake && make -j $(N_CORES)
cmake-install:
	cd $(BUILD)/build-cmake && make install
cmake-clean:
	rm -rf $(BUILD)/build-cmake $(BUILD)/cmake.tar.gz $(BUILD)/cmake-$(VERSION-cmake)

##########################
## Research Dependencies #
##########################
#> research | Every research library below
.PHONY: research
research: mpich gsl cfitsio gd fftw2 fftw3

#> mpich | MPICH $(VERSION-mpich), MPI (takes about 2 hours)
mpich-download:
	@mkdir -p $(BUILD)
	cd $(BUILD) && $(FETCH) -o mpich.tar.gz \
	    https://www.mpich.org/static/downloads/$(VERSION-mpich)/mpich-$(VERSION-mpich).tar.gz && tar xzf mpich.tar.gz
mpich-config:
	mkdir -p $(BUILD)/build-mpich
	cd $(BUILD)/build-mpich && ../mpich-$(VERSION-mpich)/configure \
	    --prefix=$(INSTALL_DIR) \
	    --enable-static=false \
	    --enable-alloca=true \
	    --disable-long-double \
	    --enable-threads=single \
	    --enable-fortran=no \
	    --enable-fast=all \
	    --enable-g=none \
	    --enable-timing=none
mpich-build:
	cd $(BUILD)/build-mpich && make -j $(N_CORES)
mpich-install:
	cd $(BUILD)/build-mpich && make install
mpich-clean:
	rm -rf $(BUILD)/build-mpich $(BUILD)/mpich.tar.gz $(BUILD)/mpich-$(VERSION-mpich)

#> gsl | GSL $(VERSION-gsl), the GNU Scientific Library
gsl-download:
	@mkdir -p $(BUILD)
	cd $(BUILD) && $(FETCH) -o gsl.tar.gz https://ftp.gnu.org/gnu/gsl/gsl-$(VERSION-gsl).tar.gz && tar xzf gsl.tar.gz
gsl-config:
	mkdir -p $(BUILD)/build-gsl
	cd $(BUILD)/build-gsl && ../gsl-$(VERSION-gsl)/configure --prefix=$(INSTALL_DIR)
gsl-build:
	cd $(BUILD)/build-gsl && make -j $(N_CORES)
gsl-install:
	cd $(BUILD)/build-gsl && make install
gsl-clean:
	rm -rf $(BUILD)/build-gsl $(BUILD)/gsl.tar.gz $(BUILD)/gsl-$(VERSION-gsl)

# (out-of-source builds of cfitsio are broken, in 3450 at least, so it is
# built in its own directory)
#> cfitsio | CFITSIO $(VERSION-cfitsio), FITS files
cfitsio-download:
	@mkdir -p $(BUILD)
	cd $(BUILD) && $(FETCH) -o cfitsio.tar.gz \
	    https://heasarc.gsfc.nasa.gov/FTP/software/fitsio/c/cfitsio$(VERSION-cfitsio).tar.gz && tar xzf cfitsio.tar.gz
cfitsio-config:
	cd $(BUILD)/cfitsio && ./configure --prefix=$(INSTALL_DIR)
cfitsio-build:
	cd $(BUILD)/cfitsio && make -j $(N_CORES)
cfitsio-install:
	cd $(BUILD)/cfitsio && make install
cfitsio-clean:
	rm -rf $(BUILD)/cfitsio $(BUILD)/cfitsio.tar.gz

#> gd | libgd $(VERSION-gd), images
gd-download:
	@mkdir -p $(BUILD)
	cd $(BUILD) && $(FETCH) -o gd.tar.gz \
	    https://github.com/libgd/libgd/releases/download/gd-$(VERSION-gd)/libgd-$(VERSION-gd).tar.gz && tar xzf gd.tar.gz
gd-config:
	mkdir -p $(BUILD)/build-gd
	cd $(BUILD)/build-gd && ../libgd-$(VERSION-gd)/configure --prefix=$(INSTALL_DIR)
gd-build:
	cd $(BUILD)/build-gd && make -j $(N_CORES)
gd-install:
	cd $(BUILD)/build-gd && make install
gd-clean:
	rm -rf $(BUILD)/build-gd $(BUILD)/gd.tar.gz $(BUILD)/libgd-$(VERSION-gd)

# FFTW 2 and 3 are each built in four variants: single and double
# precision, with and without MPI (so they need mpich)
FFTW_VARIANTS = sp dp sp-mpi dp-mpi
fftw_flags_sp = --enable-float
fftw_flags_dp =
fftw_flags_sp-mpi = --enable-mpi --enable-float
fftw_flags_dp-mpi = --enable-mpi

#> fftw2 | FFTW $(VERSION-fftw2), with type prefixes, single and double precision, with and without MPI
fftw2-download:
	@mkdir -p $(BUILD)
	cd $(BUILD) && $(FETCH) -o fftw2.tar.gz https://www.fftw.org/fftw-$(VERSION-fftw2).tar.gz && tar xzf fftw2.tar.gz
fftw2-config:
	for v in $(FFTW_VARIANTS); do \
	    mkdir -p $(BUILD)/build-fftw2-$$v; \
	done
	$(foreach v,$(FFTW_VARIANTS),cd $(BUILD)/build-fftw2-$(v) && ../fftw-$(VERSION-fftw2)/configure \
	    --enable-type-prefix --prefix=$(INSTALL_DIR) $(fftw_flags_$(v)) &&) true
fftw2-build:
	$(foreach v,$(FFTW_VARIANTS),cd $(BUILD)/build-fftw2-$(v) && make -j $(N_CORES) &&) true
fftw2-install:
	$(foreach v,$(FFTW_VARIANTS),cd $(BUILD)/build-fftw2-$(v) && make install &&) true
fftw2-clean:
	rm -rf $(BUILD)/build-fftw2-* $(BUILD)/fftw2.tar.gz $(BUILD)/fftw-$(VERSION-fftw2)

#> fftw3 | FFTW $(VERSION-fftw3), threaded, single and double precision, with and without MPI
fftw3-download:
	@mkdir -p $(BUILD)
	cd $(BUILD) && $(FETCH) -o fftw3.tar.gz https://www.fftw.org/fftw-$(VERSION-fftw3).tar.gz && tar xzf fftw3.tar.gz
fftw3-config:
	for v in $(FFTW_VARIANTS); do \
	    mkdir -p $(BUILD)/build-fftw3-$$v; \
	done
	$(foreach v,$(FFTW_VARIANTS),cd $(BUILD)/build-fftw3-$(v) && ../fftw-$(VERSION-fftw3)/configure \
	    --prefix=$(INSTALL_DIR) --enable-threads $(fftw_flags_$(v)) &&) true
fftw3-build:
	$(foreach v,$(FFTW_VARIANTS),cd $(BUILD)/build-fftw3-$(v) && make -j $(N_CORES) &&) true
fftw3-install:
	$(foreach v,$(FFTW_VARIANTS),cd $(BUILD)/build-fftw3-$(v) && make install &&) true
fftw3-clean:
	rm -rf $(BUILD)/build-fftw3-* $(BUILD)/fftw3.tar.gz $(BUILD)/fftw-$(VERSION-fftw3)

# '<name> <pinned version> <repo> [<tag prefix>]' for each UPSTREAM- above
# (the pinned version without the tag prefix, e.g. fzf's v0.75.0 as 0.75.0)
.PHONY: upstreams
upstreams:
	@$(foreach n,$(patsubst UPSTREAM-%,%,$(filter UPSTREAM-%,$(.VARIABLES))),\
	    $(ECHO) "$(n) $(patsubst $(word 2,$(UPSTREAM-$(n)))%,%,$(VERSION-$(n))) $(UPSTREAM-$(n))";)

##############
# Print help #
##############
#> help | List these targets
.PHONY: help
help:
	@$(ECHO) "Targets (run from ${INSTALL_DIR}: make <target>; 'gbpenv deps install <name>' runs these too):"
	@sed -n 's/^#> //p' $(MAKEFILE_PATH) $(foreach v,$(filter VERSION-%,$(.VARIABLES)),| sed 's/$$($(v))/$($(v))/g') \
	    | awk -F' [|] ' '{ printf "    %-16s %s\n", $$1, $$2 }'
