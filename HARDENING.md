<!-- markdownlint-disable -->

# Hardening Report: Checkmarx--ast-github-action/2.3.48

> This file was generated automatically by the hardening agent.

**Policy SHA:** `d636be7e43ef829af6e853da6b3c7566db9f72fe`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **Checkmarx--ast-github-action/2.3.48** was hardened automatically. 1 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### script-injection (severity: high)

The Docker action's entrypoint (/app/entrypoint.sh) sources scripts that run action inputs through eval. The inputs are global_params, scan_params, additional_params, utils_params and results_params, passed in as the env vars GLOBAL_PARAMS, SCAN_PARAMS, ADDITIONAL_PARAMS, UTILS_PARAMS and RESULTS_PARAMS. The offending lines are `eval "global_arr=(${GLOBAL_PARAMS})"`, `eval "scan_arr=(${SCAN_PARAMS})"`, `eval "scan_arr=(${ADDITIONAL_PARAMS})"`, `eval "utils_arr=(${UTILS_PARAMS})"` and `eval "results_arr=(${RESULTS_PARAMS})"`. Because eval re-parses the expanded value as shell code, a value containing $(...), backticks, ';' or ')' runs arbitrary commands inside the container, where CX_CLIENT_SECRET and GITHUB_TOKEN are available. To fix this, parse the values without eval. For example, use a plain unquoted array assignment with a shellcheck SC2206 disable directive, or a safe tokenizer.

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

Removed all five `eval "<arr>=(${..._PARAMS})"` lines from scripts/scan.sh, scripts/pr_decoration.sh and scripts/results.sh, so these inputs are no longer run as shell code. They now go through a new tokenizer, cx_split_params, in scripts/parse_params.sh. It is written in pure bash, so it doesn't depend on xargs being in the checkmarx/ast-cli image. The Dockerfile already copies the scripts/ directory into the image. Upstream's eval honoured quotes, and so does the tokenizer: spaces, tabs and newlines separate words, single and double quotes group text, and backslash escapes the next character. Nothing is expanded or run: $(...), backticks, ${...}, ';' and ')' are passed through as literal text. Two behaviour differences: an unquoted wildcard such as * is no longer expanded into file names, and an unmatched quote prints an error and leaves that parameter list empty, where upstream's eval failed with a syntax error and also left it empty. Nothing was run or tested here.

