#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

FAILED=0

fail() {
    echo "ERROR: $1" >&2
    FAILED=1
}

# 1. Fail if any dev-only files or directories exist in the repo index or working tree.
FORBIDDEN_PATH_REGEX='(^|/)(Dev|MageFarm_Dev)(/|$)|\.dev\.lua$|_dev\.lua$|DevMode|DevPanel'

if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    BAD_TRACKED="$(git ls-files | grep -E "$FORBIDDEN_PATH_REGEX" || true)"
    if [[ -n "$BAD_TRACKED" ]]; then
        fail "Forbidden dev files are tracked by git:"
        echo "$BAD_TRACKED" >&2
    fi
fi

# 2. Check MageFarm.toc exists and verify its listed Lua files match disk.
TOC_FILE="MageFarm.toc"
if [[ ! -f "$TOC_FILE" ]]; then
    fail "Missing $TOC_FILE at repository root."
else
    # Normalize CRLF -> LF and strip comments/blank lines
    mapfile -t TOC_FILES < <(
        sed 's/\r$//' "$TOC_FILE" \
            | grep -Ev '^[[:space:]]*(#|$)' \
            | sed 's/\\/\//g' \
            | sed 's/^[[:space:]]*//;s/[[:space:]]*$//'
    )

    for rel in "${TOC_FILES[@]}"; do
        if [[ ! -f "$rel" ]]; then
            fail "File listed in $TOC_FILE does not exist: $rel"
        fi
        if echo "$rel" | grep -Eq "$FORBIDDEN_PATH_REGEX"; then
            fail "Forbidden dev file referenced in $TOC_FILE: $rel"
        fi
    done

    # Check every .lua file in the repo is listed in MageFarm.toc (no stray dev/test scripts).
    while IFS= read -r lua_file; do
        rel="${lua_file#./}"
        found=0
        for entry in "${TOC_FILES[@]}"; do
            if [[ "$entry" == "$rel" ]]; then
                found=1
                break
            fi
        done
        if [[ "$found" -eq 0 ]]; then
            fail "Unlisted .lua file present in addon (not in $TOC_FILE): $rel"
        fi
    done < <(find . -path './.git' -prune -o -name '*.lua' -type f -print | sort)
fi

# 3. Scan all .lua and .toc files for forbidden dev markers / dev addon references.
MARKER_REGEX='\b(MageFarm_Dev|MageFarmDevDB|MageFarmDevCharDB|DEV_MODE|IS_DEV|DEV_ONLY|NO_SHIP)\b|DO NOT SHIP|#@debug@|#@end-debug@'
BAD_MARKERS="$(grep -rnE --include='*.lua' --include='*.toc' "$MARKER_REGEX" . || true)"
if [[ -n "$BAD_MARKERS" ]]; then
    fail "Forbidden dev markers found in addon source:"
    echo "$BAD_MARKERS" >&2
fi

if [[ "$FAILED" -ne 0 ]]; then
    echo "MageFarm release safety check FAILED." >&2
    exit 1
fi

echo "MageFarm release safety check passed (no dev files or markers detected)."
