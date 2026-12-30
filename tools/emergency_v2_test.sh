#!/usr/bin/env bash
# tools/emergency_test.sh aboard the Jerry-Rig v2, as a suite of its own for tools/run_tests.sh.
# Pass --latency=MS to run it with simulated delay.
exec "$(dirname "$0")/emergency_test.sh" --world=jerry_rig_v2 "$@"
