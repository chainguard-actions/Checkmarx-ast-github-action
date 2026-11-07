<!-- markdownlint-disable -->

# Hardening Report: Checkmarx--ast-github-action/2.3.47

> This file was generated automatically by the hardening agent.

**Policy SHA:** `d636be7e43ef829af6e853da6b3c7566db9f72fe`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **Checkmarx--ast-github-action/2.3.47** was hardened automatically. 3 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### script-injection (severity: high)

Rule (a)/(b), entrypoint script evaluating input data: scripts/scan.sh runs workflow-supplied inputs through eval. Lines: `eval "global_arr=(${GLOBAL_PARAMS})"` (line 9), `eval "scan_arr=(${SCAN_PARAMS})"` (line 16) and `eval "scan_arr=(${ADDITIONAL_PARAMS})"` (line 24). These env vars are filled straight from inputs.global_params, inputs.scan_params and inputs.additional_params. The shell evaluates any $(...), backticks, ; and similar metacharacters in those values, so arbitrary commands can run in the container.

Locations:

- `scripts/scan.sh:9`
- `scripts/scan.sh:16`
- `scripts/scan.sh:24`

### script-injection (severity: high)

Rule (a)/(b), entrypoint script evaluating input data: scripts/results.sh line 10 has `eval "results_arr=(${RESULTS_PARAMS})"`. RESULTS_PARAMS comes from inputs.results_params, and the shell evaluates any command substitution or metacharacters in it.

Locations:

- `scripts/results.sh:10`

### script-injection (severity: high)

Rule (a)/(b), entrypoint script evaluating input data: scripts/pr_decoration.sh line 9 has `eval "utils_arr=(${UTILS_PARAMS})"`. UTILS_PARAMS comes from inputs.utils_params, and the shell evaluates any command substitution or metacharacters in it.

Locations:

- `scripts/pr_decoration.sh:9`

## Iteration Notes

### Iteration 1

**Fixes applied:** script-injection

**Notes:**

Replaced `eval "arr=(${PARAMS})"` in scripts/scan.sh (GLOBAL_PARAMS, SCAN_PARAMS, ADDITIONAL_PARAMS), scripts/results.sh (RESULTS_PARAMS) and scripts/pr_decoration.sh (UTILS_PARAMS). The new code splits each value with xargs, which respects quotes (`printf '%s' "$VAR" | xargs -r sh -c 'printf "%s\0" "$@"' sh`), and reads the pieces into a bash array with a `while read -d ''` loop. Quoted arguments still come through as single arguments, as they did with eval, but `$(...)`, backticks, `;` and the like now reach the cx CLI as plain text instead of running. If a value has an unmatched quote, the script prints an error and exits 1 so arguments aren't silently dropped. Upstream's eval would have hit a syntax error and carried on, so this is stricter than upstream. The error message doesn't print the value, because these params may hold credentials. Bash is assumed to be in the image, since the entrypoint already runs under #!/bin/bash, so I left the shebangs and the Dockerfile alone. This hasn't been run or tested.

