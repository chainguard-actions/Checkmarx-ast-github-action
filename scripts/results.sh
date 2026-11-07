#!/bin/bash

# ------------------------------------------------------
# Logic: Generate Results/Report
# ------------------------------------------------------

if [ -n "$scanId" ]; then
  # Parse results-specific params
  results_arr=()
  if [ -n "${RESULTS_PARAMS}" ]; then
    # Quote-aware split without evaluation
    if ! printf '%s' "${RESULTS_PARAMS}" | xargs -r true >/dev/null 2>&1; then
      echo "Error: unmatched quote in RESULTS_PARAMS" >&2
      exit 1
    fi
    while IFS= read -r -d '' t; do results_arr+=("$t"); done \
      < <(printf '%s' "${RESULTS_PARAMS}" | xargs -r sh -c 'printf "%s\0" "$@"' sh)
  fi

  # Combine global + results-specific params
  combined_results_params=("${global_arr[@]}" "${results_arr[@]}")

  /app/bin/cx results show --scan-id "${scanId}" --report-format markdown "${combined_results_params[@]}"
  
  cat ./cx_result.md >$GITHUB_STEP_SUMMARY
  rm ./cx_result.md
  
  echo "cxScanID=$scanId" >> $GITHUB_OUTPUT
fi
