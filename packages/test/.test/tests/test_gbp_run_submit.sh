#!/bin/bash

. .test/assert/assert.sh

# Regression tests for the gbp_run.submit Shared function: each
# GBP_QUEUE_TYPE must reach the right submitter, and with no queue the
# job must run without replacing the calling shell.
fn_dir=${GBPENV_FN_DIR:-bin/autoload}
tmp=$(mktemp -d)

# Stub schedulers and a job that reports it ran and exits non-zero
printf '#!/bin/sh\necho "sbatch $1"\n' > $tmp/sbatch
printf '#!/bin/sh\necho "qsub $1"\n' > $tmp/qsub
printf '#!/bin/sh\necho "job ran"\nexit 3\n' > $tmp/job.sh
chmod +x $tmp/sbatch $tmp/qsub $tmp/job.sh

# Submit job.sh under a given shell and queue type, then report the
# return code (which only prints if the calling shell survived)
run_submit() {
    PATH=$tmp:$PATH GBP_QUEUE_TYPE=$2 $1 -c \
        "source $fn_dir/gbp_run.submit; gbp_run.submit $tmp/job.sh; echo rc=\$?" 2>&1
}

for sh in bash zsh; do
    assert "run_submit $sh SLURM" "sbatch $tmp/job.sh\nrc=0"
    assert "run_submit $sh slurm" "sbatch $tmp/job.sh\nrc=0"
    assert "run_submit $sh PBS"   "qsub $tmp/job.sh\nrc=0"
    assert "run_submit $sh NONE"  "job ran\nrc=3"
    assert_raises "run_submit $sh bogus | grep -q 'Unknown queue set by GBP_QUEUE_TYPE: bogus'" 0
    assert "run_submit $sh bogus | tail -1" "rc=1"
done

# end of test suite
assert_end gbp_run_submit_tests
rm -rf $tmp
