#!/bin/bash

# ------------------------------------------------------
# Helper: quote-aware split of a parameter string into the global
# array PARSED_PARAMS, without evaluating the value as shell code.
# Usage: parse_params "<value>"; my_arr=("${PARSED_PARAMS[@]}")
# ------------------------------------------------------
parse_params() {
  local __value="$1"
  local __t
  PARSED_PARAMS=()
  if [ -n "$__value" ]; then
    if ! printf '%s' "$__value" | xargs -r true >/dev/null; then
      echo "Error: unable to parse parameters (unmatched quote?)" >&2
      return 1
    fi
    while IFS= read -r -d '' __t; do PARSED_PARAMS+=("$__t"); done \
      < <(printf '%s' "$__value" | xargs -r sh -c 'printf "%s\0" "$@"' sh)
  fi
}
