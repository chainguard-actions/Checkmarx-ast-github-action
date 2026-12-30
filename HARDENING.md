<!-- markdownlint-disable -->

# Hardening Report: Checkmarx--ast-github-action/2.3.50

> This file was generated automatically by the hardening agent.

**Policy SHA:** `374911c4be584df24e6da57af2d990570ef0f859`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **Checkmarx--ast-github-action/2.3.50** was hardened automatically. 3 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### script-injection (severity: high)

The action's entrypoint sources scripts/scan.sh, which passes workflow-controlled inputs to eval: `eval "global_arr=(${GLOBAL_PARAMS})"` (line 9), `eval "scan_arr=(${SCAN_PARAMS})"` (line 16) and `eval "scan_arr=(${ADDITIONAL_PARAMS})"` (line 24). These env vars come from inputs.global_params, inputs.scan_params and inputs.additional_params. eval runs any $(...), backticks, ';' or '|' in the value as shell commands inside the container. That makes this command injection, not just word splitting. Fix: parse the list without eval, for example `read -ra` or a safe tokenizer.

Locations:

- `scripts/scan.sh:9`
- `scripts/scan.sh:16`
- `scripts/scan.sh:24`

### script-injection (severity: high)

scripts/pr_decoration.sh line 9: `eval "utils_arr=(${UTILS_PARAMS})"`. UTILS_PARAMS comes from inputs.utils_params. eval runs any $(...), backticks or other shell syntax in the value as commands.

Locations:

- `scripts/pr_decoration.sh:9`

### script-injection (severity: high)

scripts/results.sh line 10: `eval "results_arr=(${RESULTS_PARAMS})"`. RESULTS_PARAMS comes from inputs.results_params. eval runs any $(...), backticks or other shell syntax in the value as commands.

Locations:

- `scripts/results.sh:10`

## Iteration Notes

### Iteration 1

**Fixes applied:** script-injection

**Notes:**

Removed all four `eval "arr=(${VAR})"` uses in scripts/scan.sh (GLOBAL_PARAMS, SCAN_PARAMS, ADDITIONAL_PARAMS), scripts/pr_decoration.sh (UTILS_PARAMS) and scripts/results.sh (RESULTS_PARAMS). They now call a new helper, scripts/parse_params.sh, which the Dockerfile's existing `COPY scripts /app/scripts/` already puts in the image. The helper splits the value with xargs, which still honours quotes the way eval did, so '--x "a b"' still comes out as two arguments. It doesn't run or expand anything, so $(...), backticks, ';' and '|' reach the cx CLI as plain text. If a value has an unmatched quote, the helper prints an error and exits 1 instead of quietly dropping arguments; under upstream's eval that was a syntax error. One behaviour change: upstream's eval also expanded $VARIABLES written inside these inputs, and the new parser passes them through as literal text. Nothing was run to test this. I left action.yml, the Dockerfile and the entrypoint unchanged; the scripts already run under bash in the ast-cli image.

