#!/usr/bin/env bash
# Runs the whole suite, or only the files given.
#   tool/test.sh                       everything
#   tool/test.sh test/app_test.dart    one file
# SHOTS=folder also writes a PNG of each screen. JOBS=n changes how many files
# run at once.
#
# Keep this to a single `flutter test`. Each one starts its own compiler, which
# needs over a gigabyte; several at once can use up all the memory. If a run is
# killed and the next one eats memory, delete build/test_cache.
set -eu
cd "$(dirname "$0")/.."
exec flutter test --no-pub -j "${JOBS:-5}" "$@"
