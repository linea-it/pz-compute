#!/usr/bin/env bash
set -euo pipefail

: "${PZ_RUN_ROOT:?load the DP1 v3 Stage 1/2 environment first}"
: "${PZ_PY:?load the DP1 v3 Stage 1/2 environment first}"
: "${PZ_COMPUTE_DIR:?load the DP1 v3 Stage 1/2 environment first}"
command -v sbatch >/dev/null
scripts_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
doc_dir=$(cd "$scripts_dir/.." && pwd)
PZ_DP1_ROOT=${PZ_DP1_ROOT:-$PZ_RUN_ROOT/dp1-v3}
PZ_DP1_INPUT_DATASET=${PZ_DP1_INPUT_DATASET:-/data/cl/lsst/dp1/primary/catalogs/object}
manifest=${PZ_INPUT_MANIFEST:-$PZ_DP1_ROOT/common/manifests/input-parquet-files.txt}
PZ_DP1_ROOT="$PZ_DP1_ROOT" PZ_DP1_INPUT_DATASET="$PZ_DP1_INPUT_DATASET" "$scripts_dir/prepare-estimation-manifest.sh" >/dev/null
test -f "$manifest" || { echo "Missing manifest: $manifest" >&2; exit 1; }
nfiles=$(wc -l < "$manifest")
test "$nfiles" -gt 0

stage=$PZ_DP1_ROOT/fzboost/stage2
model=$PZ_DP1_ROOT/fzboost/stage1/model/model_dp1_v4_fzboost_gaap1p0_6band.pickle
config=$doc_dir/config/fzboost-estimate.yaml
sfd=$doc_dir/config/dp1-v3-sfd-comcam.yaml
ready=$stage/smoke/READY
test -f "$model" || { echo "Missing model: $model" >&2; exit 1; }
test -f "$ready" || { echo "Run smoke-estimate.sh first" >&2; exit 1; }
sha256sum --check --status "$ready" || { echo "Model or config changed; rerun smoke test" >&2; exit 1; }
mkdir -p "$stage/output" "$stage/log" "$stage/benchmark"
"$PZ_PY" -m pip freeze > "$stage/environment-freeze.txt"

job_id=$(cd "$stage" && sbatch --parsable \
  --job-name=dp1-fzboost --nodes=1 --ntasks=1 --cpus-per-task=1 \
  --mem="${PZ_FZBOOST_MEMORY:-40G}" --time="${PZ_FZBOOST_TIME:-12:00:00}" \
  --array="0-$((nfiles - 1))%${PZ_FZBOOST_MAX_CONCURRENT:-100}" \
  --export=ALL,PZ_DP1_INPUT_DATASET="$PZ_DP1_INPUT_DATASET",PZ_MODEL="$model",PZ_ESTIMATE_CONFIG="$config",PZ_SFD_CONFIG="$sfd",PZ_OUTPUT_DIR="$stage/output",PZ_FILE_LIST="$manifest",PZ_DP1_DOC_DIR="$doc_dir" \
  "$scripts_dir/run-one-estimate.sbatch")
job_id=${job_id%%;*}
printf '%s\tfzboost\t%s\n' "$(date --iso-8601=seconds)" "$job_id" >> "$stage/submitted-job-ids.tsv"
echo "fzboost: submitted array $job_id ($nfiles files)"
