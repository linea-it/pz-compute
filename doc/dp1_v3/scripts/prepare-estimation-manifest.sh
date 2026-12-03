#!/usr/bin/env bash
set -euo pipefail

: "${PZ_RUN_ROOT:?load the DP1 v3 Stage 1/2 environment first}"
: "${PZ_PY:?load the DP1 v3 Stage 1/2 environment first}"
PZ_DP1_ROOT=${PZ_DP1_ROOT:-$PZ_RUN_ROOT/dp1-v3}
PZ_DP1_INPUT_DATASET=${PZ_DP1_INPUT_DATASET:-/data/cl/lsst/dp1/primary/catalogs/object}
scripts_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
repo_dir=$(cd "$scripts_dir/../../.." && pwd)
manifest_dir=$PZ_DP1_ROOT/common/manifests
manifest=$manifest_dir/input-parquet-files.txt
metadata=$manifest_dir/input-parquet-files.metadata.tsv

mkdir -p "$manifest_dir"
tmp=$(mktemp "$manifest_dir/input-parquet-files.tmp.XXXXXX")
find "$PZ_DP1_INPUT_DATASET" -type f \( -name '*.parq' -o -name '*.parquet' -o -name '*.pq' \) | LC_ALL=C sort > "$tmp"
test -s "$tmp" || { rm -f "$tmp"; echo "No parquet shards below $PZ_DP1_INPUT_DATASET" >&2; exit 1; }
mv "$tmp" "$manifest"
"$PZ_PY" "$repo_dir/performance/slurm/manifest-task-metadata" --parquet-rows "$manifest" "$metadata"
echo "manifest: $manifest ($(wc -l < "$manifest") files)"
