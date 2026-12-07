#!/usr/bin/env bash
set -euo pipefail

mode=${1:---write}
if [[ $# -gt 1 || ( $mode != --write && $mode != --check ) ]]; then
    echo "Usage: bash scripts/artifacts.sh [--write | --check]" >&2
    exit 2
fi

cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

export LC_ALL=C QT_QPA_PLATFORM=xcb QT_SCALE_FACTOR=1
export LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe
pwsh -NoProfile -File scripts/export.ps1 -OutputDirectory "$tmp/stl"
xvfb-run -a pwsh -NoProfile -File scripts/render.ps1 -OutputDirectory "$tmp/renders"

if [[ $mode == --check ]]; then
    stale=0
    for directory in stl renders; do
        diff -qr "$directory" "$tmp/$directory" || stale=1
    done
    if (( stale )); then
        echo "CAD artifacts differ. Run 'bash scripts/artifacts.sh' on Ubuntu 22.04 and commit the updated files." >&2
        exit 1
    fi
else
    mkdir -p stl renders
    cp -- "$tmp/stl/"*.stl stl/
    cp -- "$tmp/renders/"*.png renders/
fi
