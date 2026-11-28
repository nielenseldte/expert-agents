#!/usr/bin/env bash
#
# check-all.sh — one local command replacing the retired GitHub Actions CI.
#
# Usage:
#   ./scripts/check-all.sh            # full suite (everything CI used to run)
#   ./scripts/check-all.sh --quick    # fast subset: catalogs, lint, conversion
#                                     # fixtures, Hermes plugin, shell syntax
#   ./scripts/check-all.sh --help
#
# No files are modified. Conversion output validation writes only to a temp
# directory. Checks that need optional Python dependencies are skipped with a
# clear message instead of failing the whole run.
#
# This fork keeps all 17 tool integrations; the checks below are the exact
# guards that kept tools.json, divisions.json, the converters and the installer
# in sync. Run the full suite before pushing anything that touches tooling.

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT" || exit 2

QUICK=0
case "${1:-}" in
  "") ;;
  --quick|-q) QUICK=1 ;;
  -h|--help)
    sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  *)
    echo "ERROR: unknown option '$1' (try --quick or --help)" >&2
    exit 2
    ;;
esac
[[ $# -le 1 ]] || { echo "ERROR: too many arguments" >&2; exit 2; }

if [[ -t 1 && -z "${NO_COLOR:-}" && "${TERM:-}" != "dumb" ]]; then
  OK=$'\033[0;32m'; BAD=$'\033[0;31m'; SKIP=$'\033[1;33m'
  HEAD=$'\033[1m'; RESET=$'\033[0m'
else
  OK=''; BAD=''; SKIP=''; HEAD=''; RESET=''
fi

failures=0
skips=0

section() {
  printf '\n%s=== %s ===%s\n' "$HEAD" "$1" "$RESET"
}

run() {
  local label="$1"; shift
  printf '\n--> %s\n' "$label"
  if "$@"; then
    printf '%s[OK]%s %s\n' "$OK" "$RESET" "$label"
  else
    printf '%s[FAIL]%s %s\n' "$BAD" "$RESET" "$label" >&2
    failures=$((failures + 1))
  fi
}

skip() {
  local label="$1"; shift
  printf '%s[SKIP]%s %s — %s\n' "$SKIP" "$RESET" "$label" "$*"
  skips=$((skips + 1))
}

have_py() { command -v python3 >/dev/null 2>&1; }
py_has()  { python3 -c "import $1" >/dev/null 2>&1; }

if ! have_py; then
  echo "ERROR: python3 is required for several checks" >&2
  exit 2
fi

# Optional dependencies used by the stricter validation scripts.
PY_YAML=0; PY_TOML=0
py_has yaml    && PY_YAML=1
py_has tomllib && PY_TOML=1

printf '%sGit check suite%s — %s\n' "$HEAD" "$RESET" "$ROOT"
if (( QUICK )); then
  echo "Mode: quick (fast checks only; run without --quick for the full suite)"
else
  echo "Mode: full"
fi

# ---------------------------------------------------------------------------
section "1. Catalog consistency"
# ---------------------------------------------------------------------------
run "divisions.json agrees with directories and scripts" bash scripts/check-divisions.sh
run "tools.json agrees with install.sh and convert.sh" bash scripts/check-tools.sh
run "runbook rosters reference real agent slugs" bash scripts/check-runbooks.sh

# ---------------------------------------------------------------------------
section "2. Agent files"
# ---------------------------------------------------------------------------
run "frontmatter and structure (whole roster)" bash scripts/lint-agents.sh
run "folded frontmatter fixtures" bash scripts/test-folded-frontmatter.sh
run "Qwen launch placeholders" bash scripts/test-lint-qwen-placeholders.sh
run "frontmatter closing fences" bash scripts/test-frontmatter-closing.sh
run "fenced code block nesting" bash scripts/test-lint-fences.sh

if (( QUICK )); then
  skip "agent originality audit (whole roster, ~15s)" "included in full mode"
else
  run "agent originality audit (whole roster)" bash scripts/check-agent-originality.sh
fi

# ---------------------------------------------------------------------------
section "3. Conversion correctness"
# ---------------------------------------------------------------------------
run "converted frontmatter is valid" bash scripts/test-convert-frontmatter.sh
run "no colliding agent slugs" bash scripts/test-convert-slug-collisions.sh
run "no symlinked conversion output dirs" bash scripts/test-convert-symlink-output.sh
if (( ! PY_YAML || ! PY_TOML )); then
  skip "indented code fences in outputs" \
       "needs PyYAML and tomllib (Python 3.11+); current Python: $(python3 --version 2>&1)"
else
  run "indented code fences in outputs" bash scripts/test-convert-fence-model.sh
fi

if (( QUICK )); then
  skip "converted outputs (round-trip, strict parse, drift)" "included in full mode"
elif (( ! PY_YAML || ! PY_TOML )); then
  skip "converted outputs (round-trip, strict parse, drift)" \
       "needs PyYAML and tomllib (Python 3.11+); current Python: $(python3 --version 2>&1)"
else
  run "converted outputs (round-trip, strict parse, drift)" bash scripts/test-convert-outputs.sh
fi

if (( QUICK )); then
  skip "parallel conversion failure handling" "included in full mode"
else
  run "parallel conversion failure handling" bash scripts/test-convert-parallel-failure.sh
fi

# ---------------------------------------------------------------------------
section "4. Installer behavior"
# ---------------------------------------------------------------------------
if (( QUICK )); then
  skip "installer behavior tests (11 scripts)" "included in full mode"
else
  run "installer behavior" bash scripts/test-install.sh
  run "agent selection (--agent / --agents-file)" bash scripts/test-agent-selection.sh
  run "CLI usage (unknown options, --help)" bash scripts/test-cli-usage.sh
  run "OpenClaw registration" bash scripts/test-install-openclaw-registration.sh
  run "link ownership" bash scripts/test-install-link-ownership.sh
  run "parallel install logs" bash scripts/test-install-parallel-logs.sh
  run "unrelated Hermes destinations are protected" bash scripts/test-install-hermes-destination.sh
  run "conversion failure leaves no partial install" bash scripts/test-install-conversion-failure.sh
  run "shared destinations for detected tools" bash scripts/test-install-all-path-collision.sh
  run "complete selected installs" bash scripts/test-install-selection-completeness.sh
  run "continue after one tool fails" bash scripts/test-install-continue-after-failure.sh
fi

# ---------------------------------------------------------------------------
section "5. Plugins and shell syntax"
# ---------------------------------------------------------------------------
run "Hermes router plugin contract" python3 scripts/check-hermes-plugin.py
if [[ -f integrations/hermes/agency-agents-router/__init__.py ]]; then
  run "Hermes router plugin unit tests" python3 scripts/test-hermes-plugin.py
else
  skip "Hermes router plugin unit tests" \
       "generated plugin not present — run ./scripts/convert.sh --tool hermes"
fi

if (( ! PY_YAML )); then
  skip "Hermes config rewrite regression" \
       "needs PyYAML; install it with: python3 -m pip install PyYAML"
else
  run "Hermes config rewrite regression" bash scripts/check-hermes-config-rewrite.sh
fi

run "bash syntax of every scripts/*.sh" \
  bash -c 'for f in scripts/*.sh; do bash -n "$f" || exit 1; done'

# ---------------------------------------------------------------------------
printf '\n%s=== Summary ===%s\n' "$HEAD" "$RESET"
printf 'Failures: %s\nSkipped:  %s\n' "$failures" "$skips"
if (( failures > 0 )); then
  printf '%sFAILED%s — fix the checks above before pushing.\n' "$BAD" "$RESET"
  exit 1
fi
printf '%sPASSED%s — this fork is internally consistent.\n' "$OK" "$RESET"
