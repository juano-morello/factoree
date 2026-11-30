#!/bin/sh
# Checks an onboarded fixture copy against expected/NAME.yaml.
#   check.sh DEST NAME
exec python3 "$(dirname "$0")/checks.py" "$@"
