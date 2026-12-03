# This makefile runs the .gbpEnv test suite (from the install directory)

.PHONY: tests clean

# This ensures that we use standard (what is used in interactive shells) version of echo.
ECHO = /bin/echo

# Generate a target for each test script
TEST_LIST=$(notdir $(wildcard .test/tests/*))
.PHONY: ${TEST_LIST}
${TEST_LIST}:
	.test/tests/$@
tests: ${TEST_LIST}
	@$(ECHO) tests processed

# Clean-up (leftovers from the retired kcov coverage targets)
clean:
	@rm -rf .test/kcov.tgz .test/kcov-master .test/coverage
	@rm -rf .test/*.kcov.sh .test/.*.kcov.sh
