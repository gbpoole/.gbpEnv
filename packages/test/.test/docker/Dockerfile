# Clean Linux environment for running the gbpEnv test suite.
# Built by 'make -f .test/Makefile tests-linux' (from the install directory),
# with the repo as the build context and BASE set to each distro under test.
# DEPS=true also installs the Core Dependencies (docs/dependencies.md), as
# 'make init' does on a new machine, with what building tmux and Python
# needs; 'tests-linux-deps' uses that.
ARG BASE=ubuntu:24.04
FROM ${BASE}
ARG DEPS=false

# The Required Dependencies, and what the tests need (stow comes from EPEL
# on RHEL clones, whose curl is there already)
RUN if command -v apt-get > /dev/null; then \
        apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
            bash zsh stow git make gcc libc6-dev ca-certificates curl unzip bsdutils hostname procps \
            $([ "$DEPS" = true ] && echo bison patch libssl-dev zlib1g-dev libbz2-dev libreadline-dev libsqlite3-dev \
                libffi-dev liblzma-dev) \
        && rm -rf /var/lib/apt/lists/*; \
    else \
        dnf install -y epel-release && dnf install -y \
            bash zsh stow git make gcc util-linux hostname which findutils procps-ng diffutils tar unzip \
            $([ "$DEPS" = true ] && echo bison patch openssl-devel zlib-devel bzip2-devel readline-devel sqlite-devel \
                libffi-devel xz-devel) \
        && dnf clean all; \
    fi

# Submodule URLs use ssh; there are no keys in the container
RUN git config --system url."https://github.com/".insteadOf git@github.com:

RUN useradd -m tester
USER tester
WORKDIR /home/tester

# Install as the README describes: clear the distro's default dotfiles, then
# run the full install from the install directory (the repo's parent)
COPY --chown=tester . /home/tester/.gbpEnv
# The build context is the host's working tree; drop git-ignored files (e.g.
# what antidote left in an older install) so this matches a fresh clone.
# The install initialises the submodules, Zsh plugins included.
RUN git -C .gbpEnv clean -fdqX \
    && rm -f .bashrc .bash_profile .bash_logout .profile .zshrc \
    && GBP_DEPS_INSTALL=$DEPS make -f .gbpEnv/Makefile

# -k: run every test script and report all failures, not just the first
CMD ["make", "-k", "-f", ".test/Makefile", "tests"]
