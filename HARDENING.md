<!-- markdownlint-disable -->

# Hardening Report: Checkmarx--ast-github-action/2.3.47

> This file was generated automatically by the hardening agent.

**Policy SHA:** `374911c4be584df24e6da57af2d990570ef0f859`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **Checkmarx--ast-github-action/2.3.47** was hardened automatically. 6 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### script-injection (severity: high)

Docker action entrypoint scripts pass workflow-controlled input data to eval. The inputs global_params, scan_params and additional_params reach the container as env vars and are expanded inside eval: `eval "global_arr=(${GLOBAL_PARAMS})"`, `eval "scan_arr=(${SCAN_PARAMS})"` and `eval "scan_arr=(${ADDITIONAL_PARAMS})"`. Because eval re-parses the text, any $(...), backticks or ';' in the input run as shell commands inside the container, which also holds CX_CLIENT_SECRET and GITHUB_TOKEN. Fix: parse the list without eval, for example with an array assignment carrying a shellcheck SC2086/SC2206 directive.

Locations:

- `scripts/scan.sh:9`
- `scripts/scan.sh:16`
- `scripts/scan.sh:24`

### script-injection (severity: high)

Workflow-controlled input data is passed to eval in the results script: `eval "results_arr=(${RESULTS_PARAMS})"` (RESULTS_PARAMS comes from inputs.results_params). Shell metacharacters or command substitution in the value would run as commands.

Locations:

- `scripts/results.sh:10`

### script-injection (severity: high)

Workflow-controlled input data is passed to eval in the PR decoration script: `eval "utils_arr=(${UTILS_PARAMS})"` (UTILS_PARAMS comes from inputs.utils_params). Shell metacharacters or command substitution in the value would run as commands.

Locations:

- `scripts/pr_decoration.sh:9`

### prior-fix (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. The previous harden changed scripts/pr_decoration.sh without recording a finding for it, and this analysis reported nothing there. Re-apply its security changes unless the code no longer needs them. The previous patch:
```diff
diff --git a/scripts/pr_decoration.sh b/scripts/pr_decoration.sh
index 330f0ff..8695e16 100644
--- a/scripts/pr_decoration.sh
+++ b/scripts/pr_decoration.sh
@@ -5,10 +5,15 @@
 # ------------------------------------------------------
 
 # Parse utils-specific params
+utils_arr=()
 if [ -n "${UTILS_PARAMS}" ]; then
-  eval "utils_arr=(${UTILS_PARAMS})"
-else
-  utils_arr=()
+  # Quote-aware split without evaluation
+  if ! printf '%s' "${UTILS_PARAMS}" | xargs -r true >/dev/null 2>&1; then
+    echo "Error: unmatched quote in UTILS_PARAMS" >&2
+    exit 1
+  fi
+  while IFS= read -r -d '' t; do utils_arr+=("$t"); done \
+    < <(printf '%s' "${UTILS_PARAMS}" | xargs -r sh -c 'printf "%s\0" "$@"' sh)
 fi
 
 combined_utils_params=("${global_arr[@]}" "${utils_arr[@]}")

```

Locations:

- `scripts/pr_decoration.sh`

### prior-fix (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. The previous harden changed scripts/results.sh without recording a finding for it, and this analysis reported nothing there. Re-apply its security changes unless the code no longer needs them. The previous patch:
```diff
diff --git a/scripts/results.sh b/scripts/results.sh
index bd08575..8be439d 100644
--- a/scripts/results.sh
+++ b/scripts/results.sh
@@ -6,10 +6,15 @@
 
 if [ -n "$scanId" ]; then
   # Parse results-specific params
+  results_arr=()
   if [ -n "${RESULTS_PARAMS}" ]; then
-    eval "results_arr=(${RESULTS_PARAMS})"
-  else
-    results_arr=()
+    # Quote-aware split without evaluation
+    if ! printf '%s' "${RESULTS_PARAMS}" | xargs -r true >/dev/null 2>&1; then
+      echo "Error: unmatched quote in RESULTS_PARAMS" >&2
+      exit 1
+    fi
+    while IFS= read -r -d '' t; do results_arr+=("$t"); done \
+      < <(printf '%s' "${RESULTS_PARAMS}" | xargs -r sh -c 'printf "%s\0" "$@"' sh)
   fi
 
   # Combine global + results-specific params

```

Locations:

- `scripts/results.sh`

### prior-fix (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. The previous harden changed scripts/scan.sh without recording a finding for it, and this analysis reported nothing there. Re-apply its security changes unless the code no longer needs them. The previous patch:
```diff
diff --git a/scripts/scan.sh b/scripts/scan.sh
index c61a627..ccb72f7 100644
--- a/scripts/scan.sh
+++ b/scripts/scan.sh
@@ -4,24 +4,36 @@
 # Logic: Parse Params and Run Scan
 # ------------------------------------------------------
 
+# Quote-aware split of a parameter string into NUL-separated tokens, without
+# evaluating anything (no command substitution / variable expansion).
+split_params() {
+  if ! printf '%s' "$1" | xargs -r true >/dev/null 2>&1; then
+    echo "Error: unmatched quote in parameters" >&2
+    exit 1
+  fi
+  printf '%s' "$1" | xargs -r sh -c 'printf "%s\0" "$@"' sh
+}
+
 # Parse global params (applied to all commands)
+global_arr=()
 if [ -n "${GLOBAL_PARAMS}" ]; then
-  eval "global_arr=(${GLOBAL_PARAMS})"
-else
-  global_arr=()
+  split_params "${GLOBAL_PARAMS}" >/dev/null
+  while IFS= read -r -d '' t; do global_arr+=("$t"); done < <(split_params "${GLOBAL_PARAMS}")
 fi
 
 # Parse scan-specific params
+scan_arr=()
 if [ -n "${SCAN_PARAMS}" ]; then
-  eval "scan_arr=(${SCAN_PARAMS})"
-else
-  scan_arr=()
+  split_params "${SCAN_PARAMS}" >/dev/null
+  while IFS= read -r -d '' t; do scan_arr+=("$t"); done < <(split_params "${SCAN_PARAMS}")
 fi
 
 # Backward compatibility: Support ADDITIONAL_PARAMS
 if [ -n "${ADDITIONAL_PARAMS}" ] && [ -z "${SCAN_PARAMS}" ]; then
   echo "⚠️  ADDITIONAL_PARAMS is deprecated. Please use SCAN_PARAMS instead."
-  eval "scan_arr=(${ADDITIONAL_PARAMS})"
+  scan_arr=()
+  split_params "${ADDITIONAL_PARAMS}" >/dev/null
+  while IFS= read -r -d '' t; do scan_arr+=("$t"); done < <(split_params "${ADDITIONAL_PARAMS}")
 fi
 
 # Combine global + scan-specific params

```

Locations:

- `scripts/scan.sh`

## Iteration Notes

### Iteration 1

**Fixes applied:** script-injection, prior-fix

**Notes:**

I removed every `eval "arr=(${PARAMS})"` from scripts/scan.sh (GLOBAL_PARAMS, SCAN_PARAMS, ADDITIONAL_PARAMS), scripts/results.sh (RESULTS_PARAMS) and scripts/pr_decoration.sh (UTILS_PARAMS). This is the same change the previous harden made. Each value is now split into an array with the quote-aware xargs method, which honours quotes the way eval did but never runs anything: `$(...)`, backticks and `;` in a value are passed to the command as plain text. If a value has an unmatched quote, the script stops with an error instead of quietly dropping the arguments after it. An empty value gives an empty array. I didn't change the shebang: the scripts were already `#!/bin/bash` and are sourced from a bash entrypoint. I didn't run anything, so this is untested, and I haven't confirmed that the base image (checkmarx/ast-cli) includes xargs. If it doesn't, these steps will fail.

