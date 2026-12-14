#!/usr/bin/env bash
set -euo pipefail
set -o pipefail

: "${PZ_DP1_ROOT:?}" "${PZ_DP1_INPUT_DATASET:?}" "${PZ_STAGE3_RUN_TAG:?}"
: "${PZ_PY:?}" "${PZ_COMPUTE_DIR:?}"
: "${PZ_HATS_MIN_WORKERS:?}" "${PZ_HATS_MAX_WORKERS:?}" "${PZ_HATS_SCALE_DOWN_DELAY:?}"
: "${PZ_HATS_MARGIN_ARCSEC:?}" "${PZ_HATS_WORKER_TIME:?}" "${PZ_COMPUTE_REVISION:?}"
stage2=$PZ_DP1_ROOT/fzboost/stage2/output
stage3=$PZ_DP1_ROOT/fzboost/stage3
hats=$stage3/output/pz-fzboost-gaap1p0-dp1-hats
benchmark=$stage3/benchmark/$PZ_STAGE3_RUN_TAG
worker_logs=$stage3/log/dask-$PZ_STAGE3_RUN_TAG
driver_logs=$stage3/log/driver-$PZ_STAGE3_RUN_TAG
worker_name=pz3-dp1-fzboost-$PZ_STAGE3_RUN_TAG
mkdir -p "$benchmark" "$worker_logs" "$driver_logs" "$stage3/output"
{
  printf 'driver_start_time=%s\n' "$(date -u +%Y-%m-%dT%H:%M:%S)"
  printf 'git_commit=%s\n' "$PZ_COMPUTE_REVISION"
  printf 'margin_threshold_arcsec=%s\n' "$PZ_HATS_MARGIN_ARCSEC"
} > "$benchmark/run-context.log"
printf '%s\n' "$worker_name" > "$benchmark/worker-job-name.txt"

start=$(date --iso-8601=seconds)
status=0
TIMEFORMAT=$'wall_seconds=%R\nuser_cpu_seconds=%U\nsystem_cpu_seconds=%S'
set +e
{
  time "$PZ_PY" "$PZ_COMPUTE_DIR/rail_scripts/pz-build-hats" \
    --overwrite --require-complete-marker \
    --pdf-layout=nested --pdf-column=fzboost_ens_interp --pdf-dtype=float32 \
    --summary-schema=rubin-dp2 --summary-prefix=fzboost \
    --margin-threshold="$PZ_HATS_MARGIN_ARCSEC" \
    --fast-path-size-mb=0 --use-hats-import --dask-cluster=slurm \
    --slurm-queue=cpu_photoz --slurm-account=hpc-photoz \
    --slurm-cores=2 --slurm-processes=1 --slurm-memory=40GiB \
    --slurm-walltime="$PZ_HATS_WORKER_TIME" \
    --slurm-minimum-jobs="$PZ_HATS_MIN_WORKERS" \
    --slurm-maximum-jobs="$PZ_HATS_MAX_WORKERS" \
    --slurm-scale-down-delay="$PZ_HATS_SCALE_DOWN_DELAY" \
    --slurm-log-dir="$worker_logs" --slurm-job-name="$worker_name" \
    "$PZ_DP1_INPUT_DATASET" "$stage2" "$hats" 2>&1 | tee "$driver_logs/driver.log"
  status=${PIPESTATUS[0]}
} 2> "$driver_logs/driver-resource-usage.log"
set -e
{
  printf 'start_time=%s\n' "$start"
  printf 'end_time=%s\n' "$(date --iso-8601=seconds)"
  printf 'driver_exit_code=%s\n' "$status"
} >> "$driver_logs/driver-resource-usage.log"
printf '%s\n' "$status" > "$driver_logs/driver-exit-code.txt"
exit "$status"
