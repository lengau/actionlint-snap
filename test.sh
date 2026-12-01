#!/bin/bash
# Basic tests for the actionlint snap.

set -euo pipefail

export PATH="/snap/bin:$PATH"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "::group::Check actionlint version"
actionlint --version
echo "::endgroup::"

echo "::group::Lint repo workflows"
actionlint
echo "::endgroup::"

echo "::group::Lint valid workflows in spread/general/test-data/valid"
actionlint spread/general/test-data/valid/*.yaml
echo "::endgroup::"

for file in spread/general/test-data/invalid/*.yaml; do
  echo "::group::Check invalid workflow fails: $file"
  if actionlint "$file" 2>/dev/null; then
    echo "Expected actionlint to fail on $file, but it succeeded." >&2
    exit 1
  fi
  echo "Successfully caught expected error in $file"
  echo "::endgroup::"
done

echo "::group::Verify actionlint uses bundled shellcheck"
set +e
shellcheck_output="$(actionlint spread/general/test-data/invalid/shellcheck-error.yaml 2>&1)"
shellcheck_status=$?
set -e
echo "$shellcheck_output"
if [[ $shellcheck_status -eq 0 ]]; then
  echo "Expected actionlint to fail with a shellcheck error, but it succeeded." >&2
  exit 1
fi
if echo "$shellcheck_output" | grep -q 'Rule "shellcheck" was disabled'; then
  echo "Expected shellcheck to be enabled, but actionlint reported it was disabled." >&2
  exit 1
fi
if ! echo "$shellcheck_output" | grep -q '\[shellcheck\]' || ! echo "$shellcheck_output" | grep -q 'SC2086'; then
  echo "Expected actionlint output to include a shellcheck diagnostic (SC2086)." >&2
  exit 1
fi
echo "Verified actionlint successfully ran shellcheck."
echo "::endgroup::"

echo "::group::Verify actionlint uses bundled pyflakes"
set +e
pyflakes_output="$(actionlint test-data/invalid/pyflakes-error.yaml 2>&1)"
pyflakes_status=$?
set -e
echo "$pyflakes_output"
if [[ $pyflakes_status -eq 0 ]]; then
  echo "Expected actionlint to fail with a pyflakes error, but it succeeded." >&2
  exit 1
fi
if echo "$pyflakes_output" | grep -qE 'Rule "pyflakes" was disabled|did not run successfully'; then
  echo "Expected pyflakes to be enabled and runnable, but actionlint failed to run it." >&2
  exit 1
fi
if ! echo "$pyflakes_output" | grep -q '\[pyflakes\]'; then
  echo "Expected actionlint output to include a pyflakes diagnostic." >&2
  exit 1
fi
echo "Verified actionlint successfully ran pyflakes."
echo "::endgroup::"

echo "All tests passed successfully."
