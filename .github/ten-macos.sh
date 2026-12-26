#!/usr/bin/env bash
bad=0
for round in 1 2 3 4 5 6 7 8 9 10; do
  rm -f "$RUNNER_TEMP/integration_test_stops.json"
  bash -eo pipefail ../.github/step-macos.sh > "$RUNNER_TEMP/round.log" 2>&1; rc=$?
  cat "$RUNNER_TEMP/round.log"
  echo "ROUND $round on macos exit $rc: $(grep -aE ' tests declared, ' "$RUNNER_TEMP/round.log" | tr '\n' ' ')" | tee -a "$RUNNER_TEMP/rounds.txt"
  [ "$rc" -eq 0 ] || bad=$((bad+1))
done
# Then two canaries through the same step: the model_loading file runs all its real
# tests, then one more that fails, or that ends the app with exit code 0
f=integration_test/model_loading_integration_test.dart
mv "$f" integration_test/canary_real.dart
for kind in 'expect(1, 2)' 'exit(0)'; do
  printf '%s\n' "import 'dart:io';" "import 'package:flutter_test/flutter_test.dart';" "import 'package:integration_test/integration_test.dart';" "import 'canary_real.dart' as real;" 'void main() {' '  IntegrationTestWidgetsFlutterBinding.ensureInitialized();' '  real.main();' "  test('canary', () => $kind);" '}' > "$f"
  rm -f "$RUNNER_TEMP/integration_test_stops.json"
  bash -eo pipefail ../.github/step-macos.sh > "$RUNNER_TEMP/round.log" 2>&1; rc=$?
  cat "$RUNNER_TEMP/round.log"
  echo "CANARY $kind in the real step on macos exit $rc (must not be 0): $(grep -aE ' tests declared, ' "$RUNNER_TEMP/round.log" | tr '\n' ' ')" | tee -a "$RUNNER_TEMP/rounds.txt"
  [ "$rc" -ne 0 ] || bad=$((bad+1))
done
cat "$RUNNER_TEMP/rounds.txt"
echo "ROUNDS failed on macos: $bad of 10 and 2 canaries"; [ "$bad" -eq 0 ]
