#!/usr/bin/env bash
# Five rounds of the test on the running emulator; shard 1 also checks that the old code fails it.
set -u
one() { timeout -k 10 1800 flutter test -r expanded integration_test/detect_error_test.dart -d emulator-5554 > out.txt 2>&1; }
ok=0
for i in 1 2 3 4 5; do
  if one && grep -q "All tests passed" out.txt; then ok=$((ok+1)); echo "ROUND $i ok"; else echo "ROUND $i FAILED"; tail -60 out.txt; fi
done
echo "TOTAL $ok of 5"; [ "$ok" = 5 ] || exit 1
if [ "$1" = 1 ]; then
  git checkout -q HEAD -- ../lib
  one && { echo "OLD CODE PASSED"; exit 1; }
  grep -q "Expected: throws" out.txt || { tail -60 out.txt; echo "OLD CODE FAILED FOR ANOTHER REASON"; exit 1; }
  echo "OLD CODE FAILED AS IT SHOULD"
fi
