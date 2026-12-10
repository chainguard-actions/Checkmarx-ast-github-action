#!/bin/bash

# ------------------------------------------------------
# Logic: Parse Params and Run Scan
# ------------------------------------------------------

# Parse global params (applied to all commands)
# Quote-aware split without eval: no command substitution or shell syntax is executed.
global_arr=()
if [ -n "${GLOBAL_PARAMS}" ]; then
  printf '%s' "${GLOBAL_PARAMS}" | xargs -r true >/dev/null || { echo "Invalid quoting in GLOBAL_PARAMS"; exit 1; }
  while IFS= read -r -d '' t; do global_arr+=("$t"); done \
    < <(printf '%s' "${GLOBAL_PARAMS}" | xargs -r sh -c 'printf "%s\0" "$@"' sh)
fi

# Parse scan-specific params
scan_arr=()
if [ -n "${SCAN_PARAMS}" ]; then
  printf '%s' "${SCAN_PARAMS}" | xargs -r true >/dev/null || { echo "Invalid quoting in SCAN_PARAMS"; exit 1; }
  while IFS= read -r -d '' t; do scan_arr+=("$t"); done \
    < <(printf '%s' "${SCAN_PARAMS}" | xargs -r sh -c 'printf "%s\0" "$@"' sh)
fi

# Backward compatibility: Support ADDITIONAL_PARAMS
if [ -n "${ADDITIONAL_PARAMS}" ] && [ -z "${SCAN_PARAMS}" ]; then
  echo "⚠️  ADDITIONAL_PARAMS is deprecated. Please use SCAN_PARAMS instead."
  scan_arr=()
  printf '%s' "${ADDITIONAL_PARAMS}" | xargs -r true >/dev/null || { echo "Invalid quoting in ADDITIONAL_PARAMS"; exit 1; }
  while IFS= read -r -d '' t; do scan_arr+=("$t"); done \
    < <(printf '%s' "${ADDITIONAL_PARAMS}" | xargs -r sh -c 'printf "%s\0" "$@"' sh)
fi

# Combine global + scan-specific params
combined_scan_params=("${global_arr[@]}" "${scan_arr[@]}")

# Execute Scan
/app/bin/cx scan create --project-name "${PROJECT_NAME}" -s "${SOURCE_DIR}" --branch "${BRANCH#refs/heads/}" --scan-info-format json --agent "Github Action" "${combined_scan_params[@]}" | tee -i "$output_file"
exitCode=${PIPESTATUS[0]}

# Extract Scan ID
scanId=(`grep -E '"(ID)":"((\\"|[^"])*)"' "$output_file" | cut -d',' -f1 | cut -d':' -f2 | tr -d '"'`)

# Output for GitHub Actions
echo "cxcli=$(cat "$output_file" | tr -d '\r\n')" >> $GITHUB_OUTPUT
