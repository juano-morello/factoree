#!/bin/sh
# Runs every tests/*_test.sh. Prints PASS or FAIL per file; exits non-zero on any failure.
cd "$(dirname "$0")/.." || exit 2
status=0
for t in tests/*_test.sh; do
  name=$(basename "$t" .sh)
  if sh "$t"; then
    echo "PASS $name"
  else
    echo "FAIL $name"
    status=1
  fi
done
exit $status
