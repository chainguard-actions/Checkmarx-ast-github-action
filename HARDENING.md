<!-- markdownlint-disable -->

# Hardening Report: Checkmarx--ast-github-action/2.3.48

> This file was generated automatically by the hardening agent.

**Policy SHA:** `374911c4be584df24e6da57af2d990570ef0f859`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **Checkmarx--ast-github-action/2.3.48** was hardened automatically. 4 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### script-injection (severity: high)

The Docker action's entrypoint scripts take input-derived env vars and pass them to eval. The vars are GLOBAL_PARAMS, SCAN_PARAMS, ADDITIONAL_PARAMS, UTILS_PARAMS and RESULTS_PARAMS, set from inputs.global_params, inputs.scan_params, inputs.additional_params, inputs.utils_params and inputs.results_params. The lines are: scripts/scan.sh:9 `eval "global_arr=(${GLOBAL_PARAMS})"`, scripts/scan.sh:16 `eval "scan_arr=(${SCAN_PARAMS})"`, scripts/scan.sh:24 `eval "scan_arr=(${ADDITIONAL_PARAMS})"`, scripts/pr_decoration.sh:9 `eval "utils_arr=(${UTILS_PARAMS})"` and scripts/results.sh:10 `eval "results_arr=(${RESULTS_PARAMS})"`. The value is inserted into the string before eval runs it, so `$(...)`, backticks, `;`, `|` or `&` in an input become shell code inside the container. That code can reach the client secret and the GitHub token, which are in its environment. This is rule (b), unquoted expansion of untrusted data through a shell. The fix is to parse the values without eval, for example by splitting on whitespace with `# shellcheck disable=SC2206` and `arr=(${VAR})`.

Locations:

- `scripts/scan.sh:9`
- `scripts/scan.sh:16`
- `scripts/scan.sh:24`
- `scripts/pr_decoration.sh:9`
- `scripts/results.sh:10`

### prior-fix (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. The previous harden changed scripts/pr_decoration.sh without recording a finding for it, and this analysis reported nothing there. Re-apply its security changes unless the code no longer needs them. The previous patch:
```diff
diff --git a/scripts/pr_decoration.sh b/scripts/pr_decoration.sh
index 330f0ff..96c8b65 100644
--- a/scripts/pr_decoration.sh
+++ b/scripts/pr_decoration.sh
@@ -6,7 +6,9 @@
 
 # Parse utils-specific params
 if [ -n "${UTILS_PARAMS}" ]; then
-  eval "utils_arr=(${UTILS_PARAMS})"
+  source /app/scripts/parse_params.sh
+  cx_split_params "${UTILS_PARAMS}"
+  utils_arr=("${_parsed[@]}")
 else
   utils_arr=()
 fi

```

Locations:

- `scripts/pr_decoration.sh`

### prior-fix (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. The previous harden changed scripts/results.sh without recording a finding for it, and this analysis reported nothing there. Re-apply its security changes unless the code no longer needs them. The previous patch:
```diff
diff --git a/scripts/results.sh b/scripts/results.sh
index bd08575..883e33c 100644
--- a/scripts/results.sh
+++ b/scripts/results.sh
@@ -7,7 +7,9 @@
 if [ -n "$scanId" ]; then
   # Parse results-specific params
   if [ -n "${RESULTS_PARAMS}" ]; then
-    eval "results_arr=(${RESULTS_PARAMS})"
+    source /app/scripts/parse_params.sh
+    cx_split_params "${RESULTS_PARAMS}"
+    results_arr=("${_parsed[@]}")
   else
     results_arr=()
   fi

```

Locations:

- `scripts/results.sh`

### prior-fix (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. The previous harden changed scripts/scan.sh without recording a finding for it, and this analysis reported nothing there. Re-apply its security changes unless the code no longer needs them. The previous patch:
```diff
diff --git a/scripts/scan.sh b/scripts/scan.sh
index c61a627..b35f137 100644
--- a/scripts/scan.sh
+++ b/scripts/scan.sh
@@ -4,16 +4,20 @@
 # Logic: Parse Params and Run Scan
 # ------------------------------------------------------
 
+source /app/scripts/parse_params.sh
+
 # Parse global params (applied to all commands)
 if [ -n "${GLOBAL_PARAMS}" ]; then
-  eval "global_arr=(${GLOBAL_PARAMS})"
+  cx_split_params "${GLOBAL_PARAMS}"
+  global_arr=("${_parsed[@]}")
 else
   global_arr=()
 fi
 
 # Parse scan-specific params
 if [ -n "${SCAN_PARAMS}" ]; then
-  eval "scan_arr=(${SCAN_PARAMS})"
+  cx_split_params "${SCAN_PARAMS}"
+  scan_arr=("${_parsed[@]}")
 else
   scan_arr=()
 fi
@@ -21,7 +25,8 @@ fi
 # Backward compatibility: Support ADDITIONAL_PARAMS
 if [ -n "${ADDITIONAL_PARAMS}" ] && [ -z "${SCAN_PARAMS}" ]; then
   echo "⚠️  ADDITIONAL_PARAMS is deprecated. Please use SCAN_PARAMS instead."
-  eval "scan_arr=(${ADDITIONAL_PARAMS})"
+  cx_split_params "${ADDITIONAL_PARAMS}"
+  scan_arr=("${_parsed[@]}")
 fi
 
 # Combine global + scan-specific params

```

Locations:

- `scripts/scan.sh`

## Iteration Notes

### Iteration 1

**Fixes applied:** script-injection, prior-fix

**Notes:**

I removed all five `eval "arr=(${VAR})"` lines (scan.sh for GLOBAL_PARAMS, SCAN_PARAMS and ADDITIONAL_PARAMS, pr_decoration.sh for UTILS_PARAMS, results.sh for RESULTS_PARAMS). They now call cx_split_params, a function in a new file, scripts/parse_params.sh, which I wrote in plain bash. This matches the previous harden's patches. It splits a value into words the way upstream's eval did: single quotes, double quotes and backslash escapes still group words. Nothing in the value is run, so $(...), backticks, ${...}, ;, | and & are passed on as plain text. An unmatched quote stops the script with an error instead of quietly dropping arguments. The Dockerfile already copies the whole scripts/ directory into /app/scripts, and the image already runs bash (upstream's scripts rely on bash arrays), so no other changes were needed. I couldn't test this in the container. Two behaviours change from upstream: variables written inside a param value (e.g. $HOME) are no longer expanded, and unquoted * patterns are no longer matched against files. Both came from eval running the value as shell code.

