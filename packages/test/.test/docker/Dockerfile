# Clean Linux environment for running the gbpEnv test suite.
# Built by 'make -f .test/Makefile tests-linux' (from the install directory),
# with the repo as the build context and BASE set to each distro under test.
ARG BASE=ubuntu:24.04
FROM ${BASE}

# Tools the install and the tests need (stow comes from EPEL on RHEL clones)
RUN if command -v apt-get > /dev/null; then \
        apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
            bash zsh stow git make gcc libc6-dev ca-certificates bsdutils hostname procps \
        && rm -rf /var/lib/apt/lists/*; \
    else \
        dnf install -y epel-release && dnf install -y \
            bash zsh stow git make gcc util-linux hostname which findutils procps-ng diffutils tar \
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
# a generated plugins-list.zsh with macOS paths) so this matches a fresh clone
RUN git -C .gbpEnv clean -fdqX \
    && rm -f .bashrc .bash_profile .bash_logout .profile .zshrc \
    && make -f .gbpEnv/Makefile

# First zsh start clones antidote and the plugins; do it now, while the
# build has network access, so test runs don't need it
RUN zsh -i -c exit > /dev/null 2>&1 || true

# -k: run every test script and report all failures, not just the first
CMD ["make", "-k", "-f", ".test/Makefile", "tests"]
