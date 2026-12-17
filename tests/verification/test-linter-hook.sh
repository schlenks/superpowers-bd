#!/usr/bin/env bash
# Unit tests for hooks/run-linter.sh
# Pipes JSON directly to the hook script — no Claude Code session needed.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
HOOK="$SCRIPT_DIR/../../hooks/run-linter.sh"
TEST_DIR=$(mktemp -d)
trap 'rm -rf "$TEST_DIR"' EXIT

pass=0
fail=0

# The model only sees the JSON a blocking PostToolUse hook prints, so findings
# are asserted in .reason, never on stderr. Prints what is wrong, or nothing
# when stdout is one JSON block decision whose .reason has every expected text.
block_reason_problem() {
  local stdout_file="$1" want
  shift
  if ! jq -es 'length == 1 and .[0].decision == "block" and (.[0].reason | type == "string")' \
      "$stdout_file" >/dev/null 2>&1; then
    echo "stdout is not a JSON block decision with a reason"
    return
  fi
  for want in "$@"; do
    if ! jq -e --arg want "$want" '.reason | contains($want)' "$stdout_file" >/dev/null; then
      echo ".reason does not contain: $want"
      return
    fi
  done
}

# run_block_test <name> <file> <expected .reason text>...
# Set HOOK_PATH to run the hook with a different PATH (to hide a tool from it).
run_block_test() {
  local name="$1" file="$2" stdout_file="$TEST_DIR/block_stdout" actual_exit=0 problem
  shift 2
  echo "{\"tool_input\":{\"file_path\":\"$file\"}}" \
    | env PATH="${HOOK_PATH:-$PATH}" "$HOOK" >"$stdout_file" 2>/dev/null || actual_exit=$?
  problem=$(block_reason_problem "$stdout_file" "$@")
  if [[ "$actual_exit" -eq 0 && -z "$problem" ]]; then
    echo "PASS: $name"
    pass=$((pass + 1))
  else
    echo "FAIL: $name — exit $actual_exit; $problem"
    echo "  stdout: $(head -c 600 "$stdout_file")"
    fail=$((fail + 1))
  fi
}

run_test() {
  local name="$1"
  local input="$2"
  local expected_exit="$3"
  local expected_stderr_pattern="${4:-}"

  local stderr_file="$TEST_DIR/stderr"
  local stdout_file="$TEST_DIR/stdout"
  local actual_exit=0
  echo "$input" | "$HOOK" >"$stdout_file" 2>"$stderr_file" || actual_exit=$?

  if [[ "$actual_exit" -ne "$expected_exit" ]]; then
    echo "FAIL: $name — expected exit $expected_exit, got $actual_exit"
    if [[ -s "$stderr_file" ]]; then
      echo "  stderr: $(cat "$stderr_file")"
    fi
    fail=$((fail + 1))
    return
  fi

  if [[ -n "$expected_stderr_pattern" ]]; then
    if ! grep -q "$expected_stderr_pattern" "$stderr_file" 2>/dev/null; then
      echo "FAIL: $name — stderr missing pattern: $expected_stderr_pattern"
      echo "  stderr: $(cat "$stderr_file")"
      fail=$((fail + 1))
      return
    fi
  fi

  echo "PASS: $name"
  pass=$((pass + 1))
}

# --- Test fixtures ---

# Valid shell script
cat > "$TEST_DIR/valid.sh" << 'SHELL'
#!/usr/bin/env bash
set -euo pipefail
echo "hello"
SHELL
chmod +x "$TEST_DIR/valid.sh"

# Invalid shell script (unquoted variable)
cat > "$TEST_DIR/invalid.sh" << 'SHELL'
#!/usr/bin/env bash
echo $unquoted_var
files=$(ls *.txt)
SHELL
chmod +x "$TEST_DIR/invalid.sh"

# Valid JSON
echo '{"key": "value", "list": [1, 2, 3]}' > "$TEST_DIR/valid.json"

# Invalid JSON (missing closing brace)
echo '{"key": "value"' > "$TEST_DIR/invalid.json"

# Python file (simple, no functions)
echo 'print("hello")' > "$TEST_DIR/script.py"

# Python file with low complexity (CC=4, well below threshold)
cat > "$TEST_DIR/cc_low.py" << 'PYEOF'
def simple_check(x, y, z):
    if x > 0:
        print("positive")
    elif y > 0:
        print("y positive")
    elif z > 0:
        print("z positive")
    else:
        print("all non-positive")
    return x + y + z
PYEOF

# Python file with medium complexity (CC=12, warn but not block)
cat > "$TEST_DIR/cc_warn.py" << 'PYEOF'
def complex_validator(data, mode, strict):
    result = []
    if not data:
        return result
    if mode == "alpha":
        if strict:
            result.append("strict_alpha")
        else:
            result.append("alpha")
    elif mode == "beta":
        if strict:
            result.append("strict_beta")
        else:
            result.append("beta")
    elif mode == "gamma":
        result.append("gamma")
    elif mode == "delta":
        result.append("delta")
    for item in data:
        if item > 100:
            result.append("large")
        elif item > 50:
            result.append("medium")
        elif item > 10:
            result.append("small")
        else:
            result.append("tiny")
    return result
PYEOF

# Python file with high complexity (CC=18, must block)
cat > "$TEST_DIR/cc_block.py" << 'PYEOF'
def overly_complex(data, mode, level, strict, verbose):
    result = []
    if not data:
        return result
    if mode == "alpha":
        if strict:
            if level > 5:
                result.append("high_strict_alpha")
            else:
                result.append("low_strict_alpha")
        else:
            result.append("alpha")
    elif mode == "beta":
        if strict:
            result.append("strict_beta")
        elif verbose:
            result.append("verbose_beta")
        else:
            result.append("beta")
    elif mode == "gamma":
        if level > 10:
            result.append("high_gamma")
        else:
            result.append("low_gamma")
    elif mode == "delta":
        result.append("delta")
    for item in data:
        if item > 100:
            if verbose:
                result.append("very_large")
            else:
                result.append("large")
        elif item > 50:
            result.append("medium")
        elif item > 25:
            result.append("small")
        else:
            result.append("tiny")
    if strict and verbose:
        result.append("audit")
    return result
PYEOF

# Python file with very long function (105 NLOC, CC=1)
cat > "$TEST_DIR/long_func.py" << 'PYEOF'
def very_long_function(x):
    a = x + 1
    b = x + 2
    c = x + 3
    d = x + 4
    e = x + 5
    f = x + 6
    g = x + 7
    h = x + 8
    i = x + 9
    j = x + 10
    k = x + 11
    l = x + 12
    m = x + 13
    n = x + 14
    o = x + 15
    p = x + 16
    q = x + 17
    r = x + 18
    s = x + 19
    t = x + 20
    u = x + 21
    v = x + 22
    w = x + 23
    y = x + 24
    z = x + 25
    aa = x + 26
    ab = x + 27
    ac = x + 28
    ad = x + 29
    ae = x + 30
    af = x + 31
    ag = x + 32
    ah = x + 33
    ai = x + 34
    aj = x + 35
    ak = x + 36
    al = x + 37
    am = x + 38
    an = x + 39
    ao = x + 40
    ap = x + 41
    aq = x + 42
    ar = x + 43
    as_ = x + 44
    at = x + 45
    au = x + 46
    av = x + 47
    aw = x + 48
    ax = x + 49
    ay = x + 50
    az = x + 51
    ba = x + 52
    bb = x + 53
    bc = x + 54
    bd = x + 55
    be = x + 56
    bf = x + 57
    bg = x + 58
    bh = x + 59
    bi = x + 60
    bj = x + 61
    bk = x + 62
    bl = x + 63
    bm = x + 64
    bn = x + 65
    bo = x + 66
    bp = x + 67
    bq = x + 68
    br = x + 69
    bs = x + 70
    bt = x + 71
    bu = x + 72
    bv = x + 73
    bw = x + 74
    bx = x + 75
    by = x + 76
    bz = x + 77
    ca = x + 78
    cb = x + 79
    cc = x + 80
    cd = x + 81
    ce = x + 82
    cf = x + 83
    cg = x + 84
    ch = x + 85
    ci = x + 86
    cj = x + 87
    ck = x + 88
    cl = x + 89
    cm = x + 90
    cn = x + 91
    co = x + 92
    cp = x + 93
    cq = x + 94
    cr = x + 95
    cs = x + 96
    ct = x + 97
    cu = x + 98
    cv = x + 99
    cw = x + 100
    cx = x + 101
    cy = x + 102
    cz = x + 103
    return a + b + c + d + e
PYEOF

# TypeScript file with low cognitive complexity (score=4, well below 15)
cat > "$TEST_DIR/cc_low.ts" << 'TSEOF'
function simpleCheck(x: number, y: number, z: number): string {
    if (x > 0) {
        return "positive";
    } else if (y > 0) {
        return "y positive";
    } else if (z > 0) {
        return "z positive";
    } else {
        return "all non-positive";
    }
}
TSEOF

# TypeScript file with medium cognitive complexity (score=22, warn but not block)
cat > "$TEST_DIR/cc_warn.ts" << 'TSEOF'
function complexValidator(
    data: number[],
    mode: string,
    strict: boolean,
    level: number
): string[] {
    const result: string[] = [];
    if (!data) {
        return result;
    }
    if (mode === "alpha") {
        if (strict) {
            if (level > 5) {
                result.push("high_strict");
            } else {
                result.push("low_strict");
            }
        } else {
            result.push("alpha");
        }
    } else if (mode === "beta") {
        if (strict) {
            if (level > 5) {
                result.push("strict_beta_high");
            } else {
                result.push("strict_beta_low");
            }
        } else {
            result.push("beta");
        }
    } else if (mode === "gamma") {
        result.push("gamma");
    }
    for (const item of data) {
        if (item > 100) {
            result.push("large");
        } else if (item > 50) {
            result.push("medium");
        }
    }
    return result;
}
TSEOF

# TypeScript file with high cognitive complexity (score=31, must block)
cat > "$TEST_DIR/cc_block.ts" << 'TSEOF'
function overlyComplex(data: number[], mode: string, strict: boolean, level: number): string[] {
    const result: string[] = [];
    if (!data) {
        return result;
    }
    if (mode === "alpha") {
        if (strict) {
            if (level > 5) {
                if (level > 10) {
                    result.push("very_high");
                } else {
                    result.push("high");
                }
            } else {
                result.push("low");
            }
        } else {
            result.push("alpha");
        }
    } else if (mode === "beta") {
        if (strict) {
            if (level > 5) {
                result.push("strict_beta_high");
            } else {
                result.push("strict_beta_low");
            }
        } else {
            result.push("beta");
        }
    } else if (mode === "gamma") {
        result.push("gamma");
    }
    for (const item of data) {
        if (item > 100) {
            if (strict) {
                result.push("strict_large");
            } else {
                result.push("large");
            }
        } else if (item > 50) {
            result.push("medium");
        }
    }
    return result;
}
TSEOF

# TypeScript long function (105+ NLOC, low cognitive complexity)
{
  echo 'function veryLongFunction(x: number): number {'
  for i in $(seq 1 103); do
    printf '    const v%d = x + %d;\n' "$i" "$i"
  done
  echo '    return v1 + v2 + v3;'
  echo '}'
} > "$TEST_DIR/long_func.ts"

# Simple TSX file (verify .tsx extension matching)
cat > "$TEST_DIR/simple.tsx" << 'TSEOF'
function SimpleComponent({ name }: { name: string }) {
    return <div>{name}</div>;
}
TSEOF

# --- Tests ---

echo "=== run-linter.sh unit tests ==="
echo ""

# 1. Valid .sh file
run_test "Valid .sh file" \
  "{\"tool_input\":{\"file_path\":\"$TEST_DIR/valid.sh\"}}" \
  0

# 2. Invalid .sh file
run_block_test "Invalid .sh file (shellcheck findings in .reason)" "$TEST_DIR/invalid.sh" \
  "$TEST_DIR/invalid.sh:2:6:" "[SC2086]" "$TEST_DIR/invalid.sh:3:"

# 2b. Long output is cut on a line end, and the reason says so and how to see
# the rest. The stub prints about 2 MB, more than fits in a command argument.
mkdir -p "$TEST_DIR/stub-bin"
cat > "$TEST_DIR/stub-bin/shellcheck" << 'STUB'
#!/usr/bin/env bash
awk 'BEGIN { for (i = 1; i <= 50000; i++) print "stub.sh:" i ":1: warning: finding number " i }'
exit 1
STUB
chmod +x "$TEST_DIR/stub-bin/shellcheck"
HOOK_PATH="$TEST_DIR/stub-bin:$PATH" run_block_test "Long shellcheck output is cut, with a notice" \
  "$TEST_DIR/valid.sh" "stub.sh:1:1: warning: finding number 1" $'\n[Output cut: ' \
  "shellcheck -f gcc $TEST_DIR/valid.sh"
reason_length=$(jq -r '.reason | length' "$TEST_DIR/block_stdout")
if [[ "$reason_length" -le 5000 ]]; then
  echo "PASS: cut .reason stays within 5000 characters ($reason_length)"
  pass=$((pass + 1))
else
  echo "FAIL: cut .reason is $reason_length characters"
  fail=$((fail + 1))
fi

# 3. Valid .json file
run_test "Valid .json file" \
  "{\"tool_input\":{\"file_path\":\"$TEST_DIR/valid.json\"}}" \
  0

# 4. Invalid .json file
run_block_test "Invalid .json file (parse error in .reason)" "$TEST_DIR/invalid.json" \
  "$TEST_DIR/invalid.json" "Unfinished JSON term" "line 2, column 0"

# 5. .py file (simple, no functions for lizard to analyze)
run_test ".py file — simple, no functions" \
  "{\"tool_input\":{\"file_path\":\"$TEST_DIR/script.py\"}}" \
  0

# 6. Missing file_path field
run_test "Missing file_path field" \
  "{\"tool_input\":{}}" \
  0

# 7. Empty JSON input
run_test "Empty JSON input" \
  "{}" \
  0

# 8. Non-existent .json file
run_block_test "Non-existent .json file" "$TEST_DIR/does-not-exist.json" \
  "No such file or directory"

# 9. Python file with low complexity (CC=4, clean)
run_test ".py file — low complexity (CC=4, clean)" \
  "{\"tool_input\":{\"file_path\":\"$TEST_DIR/cc_low.py\"}}" \
  0

# 10. Python file with medium complexity (CC=12, warn but pass)
run_test ".py file — medium complexity (CC=12, warning)" \
  "{\"tool_input\":{\"file_path\":\"$TEST_DIR/cc_warn.py\"}}" \
  0 \
  "COMPLEXITY WARNING"

# 11. Python file with high complexity (CC=18, must block)
run_block_test ".py file — high complexity (CC=18, blocked)" "$TEST_DIR/cc_block.py" \
  "$TEST_DIR/cc_block.py:1:" "overly_complex has" "18 CCN"

# 12. Python file with very long function (105 NLOC, must block)
run_block_test ".py file — long function (105 NLOC, blocked)" "$TEST_DIR/long_func.py" \
  "very_long_function has 105 NLOC"

# --- TypeScript / cognitive-complexity-ts tests ---

# 13. TS file with low cognitive complexity (clean)
run_test ".ts file — low cognitive complexity (clean)" \
  "{\"tool_input\":{\"file_path\":\"$TEST_DIR/cc_low.ts\"}}" \
  0

# 14. TS file with medium cognitive complexity (warn but pass)
run_test ".ts file — medium cognitive complexity (warning)" \
  "{\"tool_input\":{\"file_path\":\"$TEST_DIR/cc_warn.ts\"}}" \
  0 \
  "COMPLEXITY WARNING"

# 15. TS file with high cognitive complexity (must block)
run_block_test ".ts file — high cognitive complexity (blocked)" "$TEST_DIR/cc_block.ts" \
  "$TEST_DIR/cc_block.ts:1 " "overlyComplex() cognitive complexity = 31"

# 16. TS file with very long function (low cognitive complexity — passes)
run_test ".ts file — long function (low cognitive complexity, clean)" \
  "{\"tool_input\":{\"file_path\":\"$TEST_DIR/long_func.ts\"}}" \
  0

# 17. TSX extension matching (clean file)
run_test ".tsx file — extension matching (clean)" \
  "{\"tool_input\":{\"file_path\":\"$TEST_DIR/simple.tsx\"}}" \
  0

# 18. TS fallback to lizard when ccts-json unavailable
no_ccts_path=""
while IFS= read -r -d: p || [[ -n "$p" ]]; do
  if [[ -n "$p" ]] && ! [[ -x "$p/ccts-json" ]]; then
    no_ccts_path="${no_ccts_path:+$no_ccts_path:}$p"
  fi
done <<< "$PATH:"
_test_ts_fallback() {
  local stderr_file="$TEST_DIR/stderr_fallback"
  local actual_exit=0
  echo "{\"tool_input\":{\"file_path\":\"$TEST_DIR/cc_low.ts\"}}" \
    | env PATH="$no_ccts_path" "$HOOK" 2>"$stderr_file" || actual_exit=$?
  if [[ "$actual_exit" -eq 0 ]]; then
    echo "PASS: .ts file — fallback to lizard (ccts-json unavailable)"
    pass=$((pass + 1))
  else
    echo "FAIL: .ts file — fallback to lizard — expected exit 0, got $actual_exit"
    [[ -s "$stderr_file" ]] && echo "  stderr: $(cat "$stderr_file")"
    fail=$((fail + 1))
  fi
}
_test_ts_fallback

# 18b. The lizard fallback names the function it blocks on
if command -v lizard &>/dev/null; then
  HOOK_PATH="$no_ccts_path" run_block_test ".ts file — lizard fallback blocks (long function)" \
    "$TEST_DIR/long_func.ts" "$TEST_DIR/long_func.ts:1:" "veryLongFunction has 106 NLOC"
else
  echo "SKIP: .ts lizard fallback block test (lizard not installed)"
fi

# --- Advisory output (additionalContext) and duplication tests ---

# Asserts whether stdout carries a PostToolUse additionalContext JSON payload
# containing a pattern. present=1 expects it; present=0 expects no match.
run_advisory_test() {
  local name="$1" file="$2" pattern="$3" present="$4"
  local stdout_file="$TEST_DIR/adv_stdout" actual_exit=0 found=0
  echo "{\"tool_input\":{\"file_path\":\"$file\"}}" \
    | "$HOOK" >"$stdout_file" 2>/dev/null || actual_exit=$?
  if [[ -s "$stdout_file" ]] && jq -e --arg p "$pattern" \
      '.hookSpecificOutput.hookEventName == "PostToolUse" and (.hookSpecificOutput.additionalContext | contains($p))' \
      "$stdout_file" >/dev/null 2>&1; then
    found=1
  fi
  if [[ "$actual_exit" -eq 0 && "$found" -eq "$present" ]]; then
    echo "PASS: $name"
    pass=$((pass + 1))
  else
    echo "FAIL: $name — exit $actual_exit, expected pattern '$pattern' present=$present, found=$found"
    echo "  stdout: $(cat "$stdout_file")"
    fail=$((fail + 1))
  fi
}

write_duplicated_py() {
  local out="$1" fn
  : > "$out"
  for fn in export_csv export_tsv export_psv; do
    cat >> "$out" << PY
def ${fn}(rows, path):
    headers = list(rows[0].keys()) if rows else []
    lines = [",".join(headers)]
    for row in rows:
        values = []
        for h in headers:
            v = row.get(h)
            if v is None:
                v = ""
            elif isinstance(v, float):
                v = f"{v:.2f}"
            else:
                v = str(v)
            values.append(v)
        lines.append(",".join(values))
    with open(path, "w") as f:
        f.write("\n".join(lines) + "\n")


PY
  done
}

# 19. Advisory warnings reach the model via additionalContext, not only stderr
run_advisory_test ".py file — warning emitted as additionalContext" \
  "$TEST_DIR/cc_warn.py" "COMPLEXITY WARNING" 1

# 20. Clean file emits no advisory payload
run_advisory_test ".py file — clean file emits no additionalContext" \
  "$TEST_DIR/cc_low.py" "WARNING" 0

if command -v lizard &>/dev/null; then
  # 21. New (untracked) file with copy-pasted blocks gets a duplication advisory
  write_duplicated_py "$TEST_DIR/dup_new.py"
  run_advisory_test ".py file — new duplicated blocks advised" \
    "$TEST_DIR/dup_new.py" "DUPLICATION WARNING" 1

  # 22. Ratchet: duplication already present at HEAD and not worsened is quiet
  mkdir -p "$TEST_DIR/duprepo"
  write_duplicated_py "$TEST_DIR/duprepo/report.py"
  git -C "$TEST_DIR/duprepo" init -q
  git -C "$TEST_DIR/duprepo" add report.py
  git -C "$TEST_DIR/duprepo" -c user.name=t -c user.email=t@example.com commit -qm init
  run_advisory_test ".py file — pre-existing duplication not worsened is quiet" \
    "$TEST_DIR/duprepo/report.py" "DUPLICATION WARNING" 0

  # 23. Test files are exempt from duplication advisories
  write_duplicated_py "$TEST_DIR/test_dup.py"
  run_advisory_test ".py test file — duplication advisory skipped" \
    "$TEST_DIR/test_dup.py" "DUPLICATION WARNING" 0
else
  echo "SKIP: duplication tests (lizard not installed)"
fi

# --- TypeScript complexity ratchet (ccts-json) ---

# A function scoring well over 25, built from repeated nested loops.
write_tangled_ts() {
  local out="$1" loops="$2" i
  {
    echo 'export function tangled(a: number[], b: boolean, c: string): number {'
    echo '  let t = 0;'
    for ((i = 1; i <= loops; i++)); do
      echo "  for (const x of a) { if (b) { if (x > $i) { for (const y of a) { if (y && c) { t += $i; } else if (y > x) { t -= 1; } } } } }"
    done
    echo '  return t;'
    echo '}'
  } > "$out"
}

# Run the hook with ccts-json wrapped so each invocation is counted.
# Prints "<exit> <ccts calls>"; stdout goes to $TEST_DIR/ts_stdout.
run_counted_ts() {
  local file="$1" calls="$TEST_DIR/ccts.calls" real_ccts exit_code=0
  real_ccts="$(command -v ccts-json)"
  mkdir -p "$TEST_DIR/ccts-bin"
  cat > "$TEST_DIR/ccts-bin/ccts-json" <<WRAP
#!/usr/bin/env bash
printf 'x' >> "$calls"
exec "$real_ccts" "\$@"
WRAP
  chmod +x "$TEST_DIR/ccts-bin/ccts-json"
  : > "$calls"
  echo "{\"tool_input\":{\"file_path\":\"$file\"}}" \
    | env PATH="$TEST_DIR/ccts-bin:$PATH" "$HOOK" >"$TEST_DIR/ts_stdout" 2>/dev/null || exit_code=$?
  printf '%s %s' "$exit_code" "$(wc -c < "$calls" | tr -d ' ')"
}

if command -v ccts-json &>/dev/null; then
  mkdir -p "$TEST_DIR/tsrepo"
  write_tangled_ts "$TEST_DIR/tsrepo/tangled.ts" 4
  git -C "$TEST_DIR/tsrepo" init -q
  git -C "$TEST_DIR/tsrepo" add tangled.ts
  git -C "$TEST_DIR/tsrepo" -c user.name=t -c user.email=t@example.com commit -qm init

  # 24. Pre-existing over-25 debt that the edit does not worsen is allowed, and
  # the edited file is scored once (plus once for HEAD), not re-scored.
  result=$(run_counted_ts "$TEST_DIR/tsrepo/tangled.ts")
  if [[ "$result" == "0 2" ]] && ! jq -e '.decision == "block"' "$TEST_DIR/ts_stdout" >/dev/null 2>&1 \
    && jq -e '.hookSpecificOutput.additionalContext | contains("COMPLEXITY RATCHET")' "$TEST_DIR/ts_stdout" >/dev/null 2>&1; then
    echo "PASS: .ts ratchet — unchanged over-25 debt allowed, ccts-json ran twice"
    pass=$((pass + 1))
  else
    echo "FAIL: .ts ratchet — expected exit 0, 2 ccts-json calls, RATCHET advisory; got '$result'"
    echo "  stdout: $(cat "$TEST_DIR/ts_stdout")"
    fail=$((fail + 1))
  fi

  # 25. Worsening the over-25 function versus HEAD blocks, and the reason says
  # how it compares with HEAD.
  ts_max_score() { ccts-json "$1" | jq '[.. | objects | select(.kind == "function") | .score] | max'; }
  head_score=$(ts_max_score "$TEST_DIR/tsrepo/tangled.ts")
  write_tangled_ts "$TEST_DIR/tsrepo/tangled.ts" 6
  new_score=$(ts_max_score "$TEST_DIR/tsrepo/tangled.ts")
  result=$(run_counted_ts "$TEST_DIR/tsrepo/tangled.ts")
  problem=$(block_reason_problem "$TEST_DIR/ts_stdout" "tangled() cognitive complexity = $new_score" \
    "worsens the file vs HEAD" "max $head_score -> $new_score")
  if [[ "${result%% *}" == "0" && -z "$problem" ]]; then
    echo "PASS: .ts ratchet — worsened over-25 debt blocked"
    pass=$((pass + 1))
  else
    echo "FAIL: .ts ratchet — expected a block for worsened debt; got '$result'; $problem"
    echo "  stdout: $(cat "$TEST_DIR/ts_stdout")"
    fail=$((fail + 1))
  fi
  git -C "$TEST_DIR/tsrepo" checkout -q -- tangled.ts

  # 26. Complexity and duplication advisories both arrive when the duplication
  # check runs alongside ccts-json.
  if command -v lizard &>/dev/null; then
    {
      for fn in exportCsv exportTsv exportPsv; do
        cat << TS
export function ${fn}(rows: Record<string, unknown>[]): string {
  const headers = rows.length ? Object.keys(rows[0]) : [];
  const lines = [headers.join(",")];
  for (const row of rows) {
    const values: string[] = [];
    for (const h of headers) {
      const v = row[h];
      if (v === null || v === undefined) {
        values.push("");
      } else if (typeof v === "number") {
        values.push(v.toFixed(2));
      } else {
        values.push(String(v));
      }
    }
    lines.push(values.join(","));
  }
  return lines.join("\\n");
}

TS
      done
      cat << 'TS'
export function nested(a: number[], b: boolean, c: string): number {
  let t = 0;
  for (const x of a) { if (b) { if (x > 1) { for (const y of a) { if (y && c) { t += 1; } else if (y > x) { t -= 1; } } } } }
  return t;
}
TS
    } > "$TEST_DIR/both.ts"
    run_advisory_test ".ts file — complexity advisory present with duplication running in parallel" \
      "$TEST_DIR/both.ts" "COMPLEXITY WARNING" 1
    run_advisory_test ".ts file — duplication advisory present with complexity running in parallel" \
      "$TEST_DIR/both.ts" "DUPLICATION WARNING" 1
  else
    echo "SKIP: parallel advisory test (lizard not installed)"
  fi
else
  echo "SKIP: TypeScript ratchet tests (ccts-json not installed)"
fi

# --- Summary ---
echo ""
echo "=== Results: $pass passed, $fail failed ($(( pass + fail )) total) ==="

if [[ "$fail" -gt 0 ]]; then
  exit 1
fi
