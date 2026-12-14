# This makefile runs the .gbpEnv test suite (from the install directory).
# As in .gbpEnv/Makefile, '#> <usage> | <description>' lines document the
# targets meant to be run by hand.

.PHONY: tests clean

# This ensures that we use standard (what is used in interactive shells) version of echo.
ECHO = /bin/echo

# Generate a target for each test script
TEST_LIST=$(notdir $(wildcard .test/tests/*))
.PHONY: ${TEST_LIST}
#> <test>.sh | Run one test script from .test/tests
${TEST_LIST}:
	.test/tests/$@
#> tests | Run every test script
tests: ${TEST_LIST}
	@$(ECHO) tests processed

# Save the current login environment of each shell; test_startup_env.sh then
# reports any change to it.  Re-run after reviewing an intended change.
.PHONY: env-baseline
#> env-baseline | Save each shell's login environment for test_startup_env.sh to compare against
env-baseline:
	@bash -c '. .test/lib/on_tty.sh; . .test/lib/startup_env.sh; write_env_baselines'

# Run the whole suite in clean Linux containers (needs a running Docker daemon).
# Each image installs the current working tree of the repo from scratch.
LINUX_BASES = ubuntu:24.04 rockylinux/rockylinux:9
.PHONY: tests-linux
#> tests-linux | Run the suite in fresh Ubuntu and Rocky Linux containers (needs Docker)
tests-linux:
	@for base in $(LINUX_BASES); do \
	    tag=gbpenv-test:$$(echo $$base | sed 's|.*/||; s|:|-|'); \
	    $(ECHO) "=== $$base"; \
	    docker build -q -f .test/docker/Dockerfile --build-arg BASE=$$base -t $$tag .gbpEnv > /dev/null \
	        && docker run --rm $$tag || failed=1; \
	done; \
	exit $${failed:-0}

# Install the Core Dependencies from scratch in the same containers, as
# 'make init' does on a new machine, check that 'gbpenv deps' finds them
# all, then test the Editor, which installs its own plugins, parsers and
# tools (test_nvim.sh).  Slow: tmux, Python and the parsers are built.
.PHONY: tests-linux-deps
#> tests-linux-deps | Install the Core Dependencies in fresh Ubuntu and Rocky Linux containers, and test the Editor (needs Docker; slow)
tests-linux-deps:
	@for base in $(LINUX_BASES); do \
	    tag=gbpenv-test-deps:$$(echo $$base | sed 's|.*/||; s|:|-|'); \
	    $(ECHO) "=== $$base"; \
	    docker build -q -f .test/docker/Dockerfile --build-arg BASE=$$base --build-arg DEPS=true \
	        -t $$tag .gbpEnv > /dev/null \
	        && docker run --rm $$tag bash -lc '.gbpEnv/packages/bin/bin/gbpenv deps && make -f .test/Makefile test_nvim.sh' \
	        || failed=1; \
	done; \
	exit $${failed:-0}

# Clean-up (leftovers from the retired kcov coverage targets)
clean:
	@rm -rf .test/kcov.tgz .test/kcov-master .test/coverage
	@rm -rf .test/*.kcov.sh .test/.*.kcov.sh
