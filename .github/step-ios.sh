set +e
cold_build_timeout=1800
attempt_timeout=900
max=3
# flutter_tools finds the app's VM service only through a simulator
# log stream that it starts together with `simctl launch`, and waits
# for it with no timeout. An app that prints the URL before the
# stream connects leaves `flutter test` silent forever. This xcrun
# stand-in holds the launch until the stream is connected.
launch_gate="$GITHUB_WORKSPACE/.github/scripts/ios_simulator_launch"
export IOS_LAUNCH_GATE_LOG="$RUNNER_TEMP/ios-launch-gate.log"
first=1
for f in pose_detector_integration_test.dart model_loading_integration_test.dart bad_image_test.dart; do
ok=0
for attempt in $(seq 1 "$max"); do
  limit="$attempt_timeout"
  [ "$first" -eq 1 ] && limit="$cold_build_timeout"
  first=0
  rm -f "$IOS_LAUNCH_GATE_LOG"
  echo "::group::iOS integration tests: $f (attempt $attempt/$max, limit ${limit}s)"
  PATH="$launch_gate:$PATH" python3 ../.github/scripts/integration_test.py --limit="$limit" \
    "integration_test/$f" \
    -d "$SIMULATOR_UDID" --timeout 600s
  rc=$?
  cat "$IOS_LAUNCH_GATE_LOG" 2>/dev/null
  echo "::endgroup::"
  if [ "$rc" -eq 0 ]; then echo "iOS integration tests ($f) passed on attempt $attempt"; ok=1; break; fi
  if [ "$rc" -eq 1 ]; then echo "::error::iOS real test failure in $f on attempt $attempt"; exit 1; fi
  # The app did not start, or died before its tests had finished.
  echo "::warning::iOS attempt $attempt of $f did not finish; retrying with a fresh simulator"
  if [ "$attempt" -lt "$max" ]; then
    # The kill above reaches only flutter; a leftover xcodebuild
    # keeps the build database locked for the retry.
    pkill -9 xcodebuild 2>/dev/null || true
    pkill -9 -f XCBBuildService 2>/dev/null || true
    xcrun simctl shutdown "$SIMULATOR_UDID" 2>/dev/null || true
    xcrun simctl erase "$SIMULATOR_UDID" 2>/dev/null || true
    xcrun simctl boot "$SIMULATOR_UDID" 2>/dev/null || true
    xcrun simctl bootstatus "$SIMULATOR_UDID" -b
  fi
done
if [ "$ok" -ne 1 ]; then echo "::error::iOS integration tests ($f) failed after $max attempts"; exit 1; fi
done
