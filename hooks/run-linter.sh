#!/usr/bin/env bash
# PostToolUse linter guard for Write|Edit tool calls.
# Reads hook JSON from stdin, extracts tool_input.file_path via jq,
# runs appropriate linter based on file extension.
# Always exits 0. Findings block through {"decision":"block","reason":...} on
# stdout, and the reason carries the findings: the model never sees stderr from
# an exit-0 PostToolUse hook.
#
# Supported: *.sh (shellcheck), *.json (jq),
#   *.ts|*.tsx (cognitive-complexity-ts preferred, lizard fallback),
#   *.py|*.js|*.jsx|*.go|*.java|*.c|*.cpp|*.h|*.hpp|*.rb|*.swift|*.rs (lizard)
# Graceful degradation: exits 0 if linter tool not installed.

# Backfill PATH for cron/launchd/GUI launches; appended so callers' resolution wins.
export PATH="${PATH:+$PATH:}/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin${HOME:+:$HOME/.local/bin}"

set -euo pipefail

input=$(cat)

# jq required to parse hook input
if ! command -v jq &>/dev/null; then exit 0; fi

# block_with_reason <summary> <findings> <command that prints all findings>
# Findings over MAX_FINDINGS_CHARS are cut at a line end, with a notice. They
# go to jq on stdin because long output can exceed the argument size limit.
MAX_FINDINGS_CHARS=4000
block_with_reason() {
  local json
  json=$(printf '%s' "$2" | jq -Rsc --arg summary "$1" --arg all "$3" --argjson max "$MAX_FINDINGS_CHARS" '
    (if length <= $max then .
     else (.[:$max] | sub("\n[^\n]*$"; ""))
       + "\n[Output cut: \(length) characters in total. Run `\($all)` to see all of it.]"
     end) as $findings
    | {decision:"block", reason:"\($summary)\n\($findings)"}')
  printf '%s\n' "$json"
  jq -r '.reason' <<< "$json" >&2
  exit 0
}

# Non-blocking findings. stderr from an exit-0 PostToolUse hook never reaches
# the model, so advisories are also collected and emitted as additionalContext.
ADVISORY=""
advise() {
  echo "$1" >&2
  ADVISORY+="$1"$'\n'
}

emit_advisory() {
  [[ -z "$ADVISORY" ]] && return 0
  jq -nc --arg ctx "$ADVISORY" \
    '{hookSpecificOutput:{hookEventName:"PostToolUse", additionalContext:$ctx}}'
}

# Count lizard duplicate blocks in one file (0 when lizard finds none).
dup_block_count() {
  lizard -Eduplicate "$1" 2>/dev/null | grep -c '^Duplicate block:' || true
}

# Print an advisory when an edit adds duplicated code blocks within the file,
# compared to git HEAD. Advisory only: duplicate detection has false positives,
# and test files legitimately repeat setup, so they are skipped. Prints rather
# than calling advise() because it runs in a background subshell.
check_duplication() {
  local target="$1"
  command -v lizard &>/dev/null || return 0
  case "$(basename "$target")" in
    test_*|*_test.*|*.test.*|*.spec.*) return 0 ;;
  esac
  local cur base=0 dir name tmp
  cur=$(dup_block_count "$target")
  [[ "$cur" -eq 0 ]] && return 0
  dir=$(dirname "$target")
  name=$(basename "$target")
  if git -C "$dir" rev-parse --is-inside-work-tree &>/dev/null; then
    tmp=$(mktemp -d)
    if git -C "$dir" show "HEAD:./$name" > "$tmp/$name" 2>/dev/null; then
      base=$(dup_block_count "$tmp/$name")
    fi
    rm -rf "$tmp"
  fi
  [[ "$cur" -le "$base" ]] && return 0
  echo "DUPLICATION WARNING: $target now has $cur duplicated code block(s) (was $base at HEAD). Extract the repeated logic into a shared helper instead of copying it; run \`lizard -Eduplicate $target\` to see the blocks."
}

file_path=$(echo "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)
[ -z "$file_path" ] && exit 0

# The duplication check is independent of the complexity linters, so it runs
# alongside them instead of after them. A block exits early; the trap stops it.
dup_pid="" dup_out=""
# shellcheck disable=SC2329  # invoked by the EXIT trap
stop_dup_check() {
  if [[ -n "$dup_pid" ]]; then kill "$dup_pid" 2>/dev/null || true; fi
  if [[ -n "$dup_out" ]]; then rm -f "$dup_out"; fi
}
case "$file_path" in
  *.ts|*.tsx|*.py|*.js|*.jsx|*.go|*.java|*.c|*.cpp|*.h|*.hpp|*.rb|*.swift|*.rs)
    if [[ -f "$file_path" ]] && command -v lizard &>/dev/null; then
      dup_out=$(mktemp)
      trap stop_dup_check EXIT
      check_duplication "$file_path" > "$dup_out" 2>/dev/null < /dev/null &
      dup_pid=$!
    fi
    ;;
esac

case "$file_path" in
  *.sh)
    command -v shellcheck &>/dev/null || exit 0
    if ! output=$(shellcheck -f gcc "$file_path" 2>&1); then
      block_with_reason "LINTER ERROR: shellcheck found issues in $file_path. Fix them before continuing:" \
        "$output" "shellcheck -f gcc $file_path"
    fi
    ;;
  *.json)
    if ! output=$(jq empty "$file_path" 2>&1); then
      block_with_reason "LINTER ERROR: JSON syntax error in $file_path. Fix it before continuing:" \
        "$output" "jq empty $file_path"
    fi
    ;;
  *.ts|*.tsx)
    if command -v ccts-json &>/dev/null; then
      # "count<TAB>max<TAB>sum" of function scores > 25 in ccts-json output
      ccts_stats_from() {
        local out="$1"
        if [[ -z "$out" ]]; then printf '0\t0\t0\n'; return; fi
        echo "$out" | jq -r \
          '[.. | objects | select(.kind == "function" and .score > 25) | .score]
           | "\(length)\t\(if length > 0 then max else 0 end)\t\(if length > 0 then add else 0 end)"' \
          2>/dev/null || printf '0\t0\t0\n'
      }
      ccts_over25_stats() {
        ccts_stats_from "$(ccts-json "$1" 2>/dev/null || true)"
      }
      # Cognitive complexity via ccts-json
      ccts_output=$(ccts-json "$file_path" 2>/dev/null) || true
      if [[ -n "$ccts_output" ]]; then
        # Block: cognitive complexity > 25 — ratchet: pre-existing debt is
        # tolerated; only edits that WORSEN the file (vs git HEAD) are blocked.
        violations_block=$(echo "$ccts_output" | jq -r \
          '.. | objects | select(.kind == "function" and .score > 25) | "\(.name)\t\(.line)\t\(.score)"' \
          2>/dev/null) || true
        if [[ -n "$violations_block" ]]; then
          IFS=$'\t' read -r cur_count cur_max cur_sum <<< "$(ccts_stats_from "$ccts_output")"
          base_count=-1 base_max=0 base_sum=0
          file_dir=$(dirname "$file_path")
          file_base=$(basename "$file_path")
          if git -C "$file_dir" rev-parse --is-inside-work-tree &>/dev/null; then
            tmp_dir=$(mktemp -d)
            if git -C "$file_dir" show "HEAD:./$file_base" > "$tmp_dir/$file_base" 2>/dev/null; then
              IFS=$'\t' read -r base_count base_max base_sum <<< "$(ccts_over25_stats "$tmp_dir/$file_base")"
            fi
            rm -rf "$tmp_dir"
          fi
          if [[ "$base_count" -ge 1 && "$cur_count" -le "$base_count" && "$cur_max" -le "$base_max" && "$cur_sum" -le "$base_sum" ]]; then
            advise "COMPLEXITY RATCHET: $file_path already exceeded the limit at HEAD (over-25 count ${base_count}, max ${base_max}); this edit does not worsen it (count ${cur_count}, max ${cur_max}) — allowed."
            advise "  Remaining functions with cognitive complexity > 25 (reduce when practical):"
            while IFS=$'\t' read -r fname fline fscore; do
              advise "  ${file_path}:${fline} — ${fname}() cognitive complexity = ${fscore}"
            done <<< "$violations_block"
          else
            findings=""
            if [[ "$base_count" -ge 0 ]]; then
              findings="This edit worsens the file vs HEAD (over-25 count ${base_count} -> ${cur_count}, max ${base_max} -> ${cur_max}, sum ${base_sum} -> ${cur_sum})."$'\n'
            fi
            while IFS=$'\t' read -r fname fline fscore; do
              findings+="${file_path}:${fline} — ${fname}() cognitive complexity = ${fscore}"$'\n'
            done <<< "$violations_block"
            block_with_reason "COMPLEXITY ERROR: critical cognitive complexity in $file_path. Decompose functions scoring above 25 (or at minimum do not add to a file already over the limit) before continuing:" \
              "$findings" "ccts-json $file_path"
          fi
        fi
        # Warn: cognitive complexity > 15
        violations_warn=$(echo "$ccts_output" | jq -r \
          '.. | objects | select(.kind == "function" and .score > 15) | "\(.name)\t\(.line)\t\(.score)"' \
          2>/dev/null) || true
        if [[ -n "$violations_warn" ]]; then
          advise "COMPLEXITY WARNING: functions exceed advisory cognitive complexity in $file_path"
          while IFS=$'\t' read -r fname fline fscore; do
            advise "  ${file_path}:${fline} — ${fname}() cognitive complexity = ${fscore}"
          done <<< "$violations_warn"
          advise "  Consider extracting nested logic into helper functions."
        fi
      fi
    else
      # Fallback: lizard for TS/TSX when ccts-json not installed
      if command -v lizard &>/dev/null; then
        block_output=$(lizard -C 15 -L 100 -w "$file_path" 2>/dev/null || true)
        if [[ -n "$block_output" ]]; then
          block_with_reason "COMPLEXITY ERROR: functions exceed critical thresholds in $file_path. Decompose CC>15 functions or split functions longer than 100 lines before continuing:" \
            "$block_output" "lizard -C 15 -L 100 -w $file_path"
        fi
        warn_output=$(lizard -C 10 -L 50 -w "$file_path" 2>/dev/null || true)
        if [[ -n "$warn_output" ]]; then
          advise "COMPLEXITY WARNING: functions exceed advisory thresholds in $file_path"
          advise "$warn_output"
          advise "Consider extracting branches into helper functions or splitting long functions."
        fi
      else
        echo "Tip: install cognitive-complexity-ts for TS complexity checking: npm install -g cognitive-complexity-ts" >&2
      fi
    fi
    ;;
  *.py|*.js|*.jsx|*.go|*.java|*.c|*.cpp|*.h|*.hpp|*.rb|*.swift|*.rs)
    if ! command -v lizard &>/dev/null; then
      echo "Tip: install lizard for complexity checking: pip install lizard" >&2
      exit 0
    fi
    # Pass 1: block on CC>15 or length>100
    block_output=$(lizard -C 15 -L 100 -w "$file_path" 2>/dev/null || true)
    if [[ -n "$block_output" ]]; then
      block_with_reason "COMPLEXITY ERROR: functions exceed critical thresholds in $file_path. Decompose CC>15 functions or split functions longer than 100 lines before continuing:" \
        "$block_output" "lizard -C 15 -L 100 -w $file_path"
    fi
    # Pass 2: warn on CC>10 or length>50
    warn_output=$(lizard -C 10 -L 50 -w "$file_path" 2>/dev/null || true)
    if [[ -n "$warn_output" ]]; then
      advise "COMPLEXITY WARNING: functions exceed advisory thresholds in $file_path"
      advise "$warn_output"
      advise "Consider extracting branches into helper functions or splitting long functions."
    fi
    ;;
esac

if [[ -n "$dup_pid" ]]; then
  wait "$dup_pid" 2>/dev/null || true
  dup_pid=""
  [[ -s "$dup_out" ]] && advise "$(cat "$dup_out")"
fi

emit_advisory
exit 0
