#!/bin/bash

# ------------------------------------------------------
# Safe, quote-aware parameter tokenizer (no eval).
# Splits a string into words the way the shell would for
# an array assignment: whitespace separates words, single
# and double quotes group text, backslash escapes the next
# character. Nothing is evaluated: $(...), backticks, ${...},
# ';', '|' etc. are kept as literal text.
# Result is stored in the global array _parsed.
# ------------------------------------------------------
cx_split_params() {
  local s="$1"
  local n=${#s}
  local i=0 c nc tok="" have=0 q=""
  _parsed=()
  while [ "$i" -lt "$n" ]; do
    c="${s:i:1}"
    if [ "$q" = "'" ]; then
      if [ "$c" = "'" ]; then q=""; else tok+="$c"; fi
    elif [ "$q" = '"' ]; then
      if [ "$c" = '"' ]; then
        q=""
      elif [ "$c" = '\' ] && [ $((i + 1)) -lt "$n" ]; then
        nc="${s:i+1:1}"
        case "$nc" in
          '"'|'\'|'$'|'`') tok+="$nc"; i=$((i + 1)) ;;
          $'\n') i=$((i + 1)) ;;
          *) tok+="$c" ;;
        esac
      else
        tok+="$c"
      fi
    else
      case "$c" in
        ' '|$'\t'|$'\n'|$'\r')
          if [ "$have" -eq 1 ]; then _parsed+=("$tok"); tok=""; have=0; fi
          ;;
        "'"|'"')
          q="$c"; have=1
          ;;
        '\')
          i=$((i + 1))
          if [ "$i" -lt "$n" ]; then
            nc="${s:i:1}"
            if [ "$nc" != $'\n' ]; then tok+="$nc"; fi
          fi
          have=1
          ;;
        *)
          tok+="$c"; have=1
          ;;
      esac
    fi
    i=$((i + 1))
  done
  if [ -n "$q" ]; then
    echo "Error: unmatched quote in parameters" >&2
    _parsed=()
    return 1
  fi
  if [ "$have" -eq 1 ]; then _parsed+=("$tok"); fi
  return 0
}
