<!-- markdownlint-disable -->

# Hardening Report: Checkmarx--ast-github-action/2.3.46

> This file was generated automatically by the hardening agent.

**Policy SHA:** `374911c4be584df24e6da57af2d990570ef0f859`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **Checkmarx--ast-github-action/2.3.46** was hardened automatically. 6 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### script-injection (severity: high)

The Docker action's entrypoint.sh sources scan.sh, which builds argument arrays with eval on env vars set from inputs. The lines are: `eval "global_arr=(${GLOBAL_PARAMS})"` (line 9), `eval "scan_arr=(${SCAN_PARAMS})"` (line 16) and `eval "scan_arr=(${ADDITIONAL_PARAMS})"` (line 24). GLOBAL_PARAMS, SCAN_PARAMS and ADDITIONAL_PARAMS come from inputs.global_params, inputs.scan_params and inputs.additional_params. Because eval re-parses the value, any $(...), backticks, ';' or '|' in it run as shell commands inside the container. Fix: split the value without eval, for example with read -ra or a quote-aware parser.

Locations:

- `scripts/scan.sh:9`
- `scripts/scan.sh:16`
- `scripts/scan.sh:24`

### script-injection (severity: high)

pr_decoration.sh, sourced by entrypoint.sh, runs `eval "utils_arr=(${UTILS_PARAMS})"`. UTILS_PARAMS comes from inputs.utils_params, and eval runs any shell syntax in it, such as command substitution or ';'.

Locations:

- `scripts/pr_decoration.sh:9`

### script-injection (severity: high)

results.sh, sourced by entrypoint.sh, runs `eval "results_arr=(${RESULTS_PARAMS})"`. RESULTS_PARAMS comes from inputs.results_params, and eval runs any shell syntax in it, such as command substitution or ';'.

Locations:

- `scripts/results.sh:10`

### prior-fix (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. The previous harden changed scripts/pr_decoration.sh without recording a finding for it, and this analysis reported nothing there. Re-apply its security changes unless the code no longer needs them. The previous patch:
```diff
diff --git a/scripts/pr_decoration.sh b/scripts/pr_decoration.sh
index 330f0ff..83c322b 100644
--- a/scripts/pr_decoration.sh
+++ b/scripts/pr_decoration.sh
@@ -5,10 +5,10 @@
 # ------------------------------------------------------
 
 # Parse utils-specific params
+utils_arr=()
 if [ -n "${UTILS_PARAMS}" ]; then
-  eval "utils_arr=(${UTILS_PARAMS})"
-else
-  utils_arr=()
+  while IFS= read -r -d '' t; do utils_arr+=("$t"); done \
+    < <(printf '%s' "${UTILS_PARAMS}" | xargs printf '%s\0')
 fi
 
 combined_utils_params=("${global_arr[@]}" "${utils_arr[@]}")

```

Locations:

- `scripts/pr_decoration.sh`

### prior-fix (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. The previous harden changed scripts/results.sh without recording a finding for it, and this analysis reported nothing there. Re-apply its security changes unless the code no longer needs them. The previous patch:
```diff
diff --git a/scripts/results.sh b/scripts/results.sh
index bd08575..6aa772e 100644
--- a/scripts/results.sh
+++ b/scripts/results.sh
@@ -6,10 +6,10 @@
 
 if [ -n "$scanId" ]; then
   # Parse results-specific params
+  results_arr=()
   if [ -n "${RESULTS_PARAMS}" ]; then
-    eval "results_arr=(${RESULTS_PARAMS})"
-  else
-    results_arr=()
+    while IFS= read -r -d '' t; do results_arr+=("$t"); done \
+      < <(printf '%s' "${RESULTS_PARAMS}" | xargs printf '%s\0')
   fi
 
   # Combine global + results-specific params

```

Locations:

- `scripts/results.sh`

### prior-fix (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. The previous harden changed scripts/scan.sh without recording a finding for it, and this analysis reported nothing there. Re-apply its security changes unless the code no longer needs them. The previous patch:
```diff
diff --git a/scripts/scan.sh b/scripts/scan.sh
index c61a627..2aa79c9 100644
--- a/scripts/scan.sh
+++ b/scripts/scan.sh
@@ -5,23 +5,25 @@
 # ------------------------------------------------------
 
 # Parse global params (applied to all commands)
+global_arr=()
 if [ -n "${GLOBAL_PARAMS}" ]; then
-  eval "global_arr=(${GLOBAL_PARAMS})"
-else
-  global_arr=()
+  while IFS= read -r -d '' t; do global_arr+=("$t"); done \
+    < <(printf '%s' "${GLOBAL_PARAMS}" | xargs printf '%s\0')
 fi
 
 # Parse scan-specific params
+scan_arr=()
 if [ -n "${SCAN_PARAMS}" ]; then
-  eval "scan_arr=(${SCAN_PARAMS})"
-else
-  scan_arr=()
+  while IFS= read -r -d '' t; do scan_arr+=("$t"); done \
+    < <(printf '%s' "${SCAN_PARAMS}" | xargs printf '%s\0')
 fi
 
 # Backward compatibility: Support ADDITIONAL_PARAMS
 if [ -n "${ADDITIONAL_PARAMS}" ] && [ -z "${SCAN_PARAMS}" ]; then
   echo "⚠️  ADDITIONAL_PARAMS is deprecated. Please use SCAN_PARAMS instead."
-  eval "scan_arr=(${ADDITIONAL_PARAMS})"
+  scan_arr=()
+  while IFS= read -r -d '' t; do scan_arr+=("$t"); done \
+    < <(printf '%s' "${ADDITIONAL_PARAMS}" | xargs printf '%s\0')
 fi
 
 # Combine global + scan-specific params

```

Locations:

- `scripts/scan.sh`

## Iteration Notes

### Iteration 1

**Fixes applied:** script-injection, prior-fix

**Notes:**

I removed every `eval "arr=(${PARAMS})"` from scripts/scan.sh (GLOBAL_PARAMS, SCAN_PARAMS, ADDITIONAL_PARAMS), scripts/pr_decoration.sh (UTILS_PARAMS) and scripts/results.sh (RESULTS_PARAMS). Each one now uses the quote-aware xargs split, with an `[ -n ]` guard, `xargs -r`, and the shell's built-in printf run through `sh -c ... sh`. Quoted arguments still split the way they did under eval, but `$(...)`, backticks, `;` and `|` are now passed through as literal text instead of being run. One behaviour change: eval also expanded variables written inside a value (for example `$GITHUB_REF`), and that no longer happens. A value with an unmatched quote now stops the script with an explicit error, where eval would have raised a parse error and carried on. This re-applies the earlier harden's fix in a stronger form: `xargs -r`, the built-in printf, and the unmatched-quote check are new. The Docker image already runs these scripts with bash (entrypoint `#!/bin/bash`), so the bash array syntax works. Nothing was run or tested.

