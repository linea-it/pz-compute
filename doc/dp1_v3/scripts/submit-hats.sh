#!/usr/bin/env bash
set -euo pipefail

: "${PZ_RUN_ROOT:?load the DP1 v3 Stage 3 environment first}"
: "${PZ_PY:?load the DP1 v3 Stage 3 environment first}"
: "${PZ_COMPUTE_DIR:?load the DP1 v3 Stage 3 environment first}"
command -v sbatch >/dev/null
scripts_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
PZ_DP1_ROOT=${PZ_DP1_ROOT:-$PZ_RUN_ROOT/dp1-v3}
PZ_DP1_INPUT_DATASET=${PZ_DP1_INPUT_DATASET:-/data/cl/lsst/dp1/primary/catalogs/object}
PZ_HATS_MIN_WORKERS=${PZ_HATS_MIN_WORKERS:-1}
PZ_HATS_MAX_WORKERS=${PZ_HATS_MAX_WORKERS:-64}
PZ_HATS_SCALE_DOWN_DELAY=${PZ_HATS_SCALE_DOWN_DELAY:-180}
PZ_HATS_MARGIN_ARCSEC=${PZ_HATS_MARGIN_ARCSEC:-5}
PZ_HATS_WORKER_TIME=${PZ_HATS_WORKER_TIME:-12:00:00}
PZ_HATS_DRIVER_TIME=${PZ_HATS_DRIVER_TIME:-1-00:00:00}
PZ_HATS_DRIVER_MEMORY=${PZ_HATS_DRIVER_MEMORY:-12G}
for value in "$PZ_HATS_MIN_WORKERS" "$PZ_HATS_MAX_WORKERS" "$PZ_HATS_SCALE_DOWN_DELAY"; do
  case "$value" in ''|*[!0-9]*) echo "Worker counts and delay must be integers" >&2; exit 2;; esac
done
test "$PZ_HATS_MIN_WORKERS" -ge 1 && test "$PZ_HATS_MIN_WORKERS" -le "$PZ_HATS_MAX_WORKERS"
awk -v v="$PZ_HATS_MARGIN_ARCSEC" 'BEGIN {exit !(v > 0)}' || { echo "Margin must be positive" >&2; exit 2; }

manifest=$PZ_DP1_ROOT/common/manifests/input-parquet-files.txt
test -s "$manifest" || { echo "Missing manifest: $manifest" >&2; exit 1; }
input_count=$(wc -l < "$manifest")
output_count=$(find "$PZ_DP1_ROOT/fzboost/stage2/output" -type f -name '*.hdf5' | wc -l)
test "$input_count" -eq "$output_count" || { echo "Expected $input_count outputs, found $output_count" >&2; exit 1; }
PZ_DP1_ROOT="$PZ_DP1_ROOT" PZ_DP1_INPUT_DATASET="$PZ_DP1_INPUT_DATASET" "$PZ_PY" "$scripts_dir/validate-stage2.py"

revision=$(git -C "$PZ_COMPUTE_DIR" rev-parse HEAD)
stage=$PZ_DP1_ROOT/fzboost/stage3
run_tag=production-$(date -u +%Y%m%dT%H%M%SZ)
driver_logs=$stage/log/driver-$run_tag
mkdir -p "$driver_logs" "$stage/output" "$stage/benchmark"
"$PZ_PY" -m pip freeze > "$stage/environment-freeze.txt"
job_id=$(sbatch --parsable \
  --job-name=dp1-hats-fzboost --partition=cpu_photoz --account=hpc-photoz \
  --nodes=1 --ntasks=1 --cpus-per-task=2 --mem="$PZ_HATS_DRIVER_MEMORY" --time="$PZ_HATS_DRIVER_TIME" \
  --output="$driver_logs/slurm-%j.out" --error="$driver_logs/slurm-%j.err" \
  --export=ALL,PZ_DP1_ROOT="$PZ_DP1_ROOT",PZ_DP1_INPUT_DATASET="$PZ_DP1_INPUT_DATASET",PZ_STAGE3_RUN_TAG="$run_tag",PZ_HATS_MIN_WORKERS="$PZ_HATS_MIN_WORKERS",PZ_HATS_MAX_WORKERS="$PZ_HATS_MAX_WORKERS",PZ_HATS_SCALE_DOWN_DELAY="$PZ_HATS_SCALE_DOWN_DELAY",PZ_HATS_MARGIN_ARCSEC="$PZ_HATS_MARGIN_ARCSEC",PZ_HATS_WORKER_TIME="$PZ_HATS_WORKER_TIME",PZ_COMPUTE_REVISION="$revision" \
  "$scripts_dir/run-one-hats.sbatch")
job_id=${job_id%%;*}
printf '%s\tfzboost\t%s\t%s\n' "$(date --iso-8601=seconds)" "$job_id" "$run_tag" >> "$stage/submitted-job-ids.tsv"
echo "fzboost: submitted Stage 3 driver $job_id ($run_tag)"
