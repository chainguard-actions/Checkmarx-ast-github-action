#!/bin/bash

# ------------------------------------------------------
# Safe, quote-aware parameter splitting (replaces eval).
# Splits a string into words the way the shell would for literal text:
#   - unquoted whitespace (space, tab, newline) separates words
#   - '...' keeps everything literally
#   - "..." keeps text, with backslash escaping only $ ` " \ and newline
#   - unquoted backslash escapes the next character
# Nothing is evaluated: $(...), backticks, ${...}, ;, |, & stay literal text.
# Result is placed in the global array _parsed.
# ------------------------------------------------------
cx_split_params() {
  local s="$1"
  local len=${#s}
  local i=0 c n word="" have_word=0 state="none"
  _parsed=()

  while [ "$i" -lt "$len" ]; do
    c="${s:$i:1}"
    case "$state" in
      none)
        case "$c" in
          ' '|$'\t'|$'\n'|$'\r')
            if [ "$have_word" -eq 1 ]; then
              _parsed+=("$word")
              word=""
              have_word=0
            fi
            ;;
          "'")
            state="single"; have_word=1
            ;;
          '"')
            state="double"; have_word=1
            ;;
          '\')
            i=$((i + 1))
            if [ "$i" -lt "$len" ]; then
              n="${s:$i:1}"
              if [ "$n" != $'\n' ]; then
                word+="$n"; have_word=1
              fi
            fi
            ;;
          *)
            word+="$c"; have_word=1
            ;;
        esac
        ;;
      single)
        if [ "$c" = "'" ]; then
          state="none"
        else
          word+="$c"
        fi
        ;;
      double)
        case "$c" in
          '"')
            state="none"
            ;;
          '\')
            n="${s:$((i + 1)):1}"
            case "$n" in
              '$'|'`'|'"'|'\')
                word+="$n"; i=$((i + 1))
                ;;
              $'\n')
                i=$((i + 1))
                ;;
              *)
                word+="$c"
                ;;
            esac
            ;;
          *)
            word+="$c"
            ;;
        esac
        ;;
    esac
    i=$((i + 1))
  done

  if [ "$state" != "none" ]; then
    echo "Error: unmatched quote in parameters: $s" >&2
    exit 1
  fi
  if [ "$have_word" -eq 1 ]; then
    _parsed+=("$word")
  fi
}
