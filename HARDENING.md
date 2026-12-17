<!-- markdownlint-disable -->

# Hardening Report: Checkmarx--ast-github-action/2.3.49

> This file was generated automatically by the hardening agent.

**Policy SHA:** `374911c4be584df24e6da57af2d990570ef0f859`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **Checkmarx--ast-github-action/2.3.49** was hardened automatically. 1 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### script-injection (severity: high)

The supporting scripts that the Docker entrypoint runs pass workflow-controlled input env vars to eval: `eval "global_arr=(${GLOBAL_PARAMS})"`, `eval "scan_arr=(${SCAN_PARAMS})"`, `eval "scan_arr=(${ADDITIONAL_PARAMS})"`, `eval "utils_arr=(${UTILS_PARAMS})"` and `eval "results_arr=(${RESULTS_PARAMS})"`. These variables are set from inputs.global_params, inputs.scan_params, inputs.additional_params, inputs.utils_params and inputs.results_params. Because eval runs the string as shell code, a value containing $(...), backticks or ';' gets executed. Rule (b): untrusted data is expanded unquoted and then evaluated. The SC2086/SC2206 array-assignment exemption does not apply because eval runs the value as code instead of just splitting it into words.

Locations:

- `scripts/scan.sh:9`
- `scripts/scan.sh:16`
- `scripts/scan.sh:24`
- `scripts/pr_decoration.sh:9`
- `scripts/results.sh:10`

## Iteration Notes

### Iteration 1

**Fixes applied:** script-injection

**Notes:**

I removed all five `eval "arr=(${PARAMS})"` calls from scripts/scan.sh, scripts/pr_decoration.sh and scripts/results.sh. The parsing now goes through a new helper, scripts/parse_params.sh. The Dockerfile already copies the whole scripts/ directory, so the helper ships with the image. Nothing was built or run, so this is untested. The helper splits each parameter string the way the old eval did, respecting quotes (xargs -r guarded by 'xargs -r true', then a NUL-delimited read loop through the shell's built-in printf). The difference is that the value is never run as code: $(...), backticks and ';' are passed to cx as plain text. The result lands in a global PARSED_PARAMS array, and each caller copies it into its own global_arr, scan_arr, utils_arr or results_arr, so the helper needs no eval either. The scripts stay bash, as upstream's were. One behaviour change: a value with an unmatched quote now prints an error and gives an empty parameter list. Before, eval would hit a syntax error and leave the array unset. In both cases the script carries on.

