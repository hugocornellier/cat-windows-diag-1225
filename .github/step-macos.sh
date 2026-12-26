set -e
TEST_FILES=(
  cat_detector_integration_test.dart
  model_loading_integration_test.dart
  detect_error_test.dart
)
FAILED=()
for f in "${TEST_FILES[@]}"; do
  echo "========================================="
  echo "Running: $f"
  echo "========================================="
  pkill -9 -f "cat_detection_example" 2>/dev/null || true
  sleep 2
  if ! python3 ../.github/scripts/integration_test.py "integration_test/$f" -d macos; then
    FAILED+=("$f")
    echo "::error::FAILED: $f"
  fi
done
if [ ${#FAILED[@]} -gt 0 ]; then
  echo ""
  echo "========================================="
  echo "FAILED TESTS:"
  printf '  - %s\n' "${FAILED[@]}"
  echo "========================================="
  exit 1
fi
echo "All ${#TEST_FILES[@]} test files passed."
