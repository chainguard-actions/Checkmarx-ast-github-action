#!/bin/bash

# ------------------------------------------------------
# Safe, quote-aware tokenizer for list-style parameters.
# Replaces the previous `eval "arr=(${VAR})"`, which executed any
# $(...), backticks, ';' or '|' found in workflow-controlled inputs.
# Quotes in the value are still honored ('--x "a b"' -> --x, a b),
# but nothing is evaluated or expanded.
#
# Usage: parse_params "<value>"; result is in the PARSED_PARAMS array.
# ------------------------------------------------------
parse_params() {
  local value="$1"
  local t
  PARSED_PARAMS=()
  if [ -n "$value" ]; then
    if ! printf '%s' "$value" | xargs -r true >/dev/null; then
      echo "Error: unmatched quote in parameters: $value" >&2
      exit 1
    fi
    while IFS= read -r -d '' t; do
      PARSED_PARAMS+=("$t")
    done < <(printf '%s' "$value" | xargs -r sh -c 'printf "%s\0" "$@"' sh)
  fi
}
