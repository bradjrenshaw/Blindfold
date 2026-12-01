#!/bin/bash
# fetch_loadstar.sh — clone Loadstar at the commit Blindfold bundles.
#
# Usage: scripts/fetch_loadstar.sh <dir> [ref]
# Without a ref, checks out the commit named in src/lib/LOADSTAR_VERSION.

set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dir="${1:?usage: fetch_loadstar.sh <dir> [ref]}"
ref="${2:-}"
[ -n "$ref" ] || ref="$(tr -d ' \r\n' < "$repo/src/lib/LOADSTAR_VERSION")"

case "$ref" in
    *-dirty)
        echo "src/lib/LOADSTAR_VERSION says $ref: the bundled library was built from uncommitted Loadstar changes. Commit and push them, then rerun scripts/build_loadstar.sh." >&2
        exit 1 ;;
esac

git clone -q https://github.com/bradjrenshaw/loadstar.git "$dir"
git -C "$dir" checkout -q "$ref" || {
    echo "Loadstar has no $ref on GitHub; push it first." >&2
    exit 1
}
echo "Loadstar $(git -C "$dir" rev-parse --short HEAD)"
