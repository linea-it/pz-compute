#!/usr/bin/env bash
set -euo pipefail

: "${PZ_RUN_ROOT:?load the DP1 v3 Stage 1/2 environment first}"
: "${PZ_PY:?load the DP1 v3 Stage 1/2 environment first}"
: "${PZ_COMPUTE_DIR:?load the DP1 v3 Stage 1/2 environment first}"
command -v sbatch >/dev/null

scripts_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
doc_dir=$(cd "$scripts_dir/.." && pwd)
PZ_DP1_ROOT=${PZ_DP1_ROOT:-$PZ_RUN_ROOT/dp1-v3}
training_data=$PZ_DP1_ROOT/common/training/dp1_matched_v4_gaap1p0_fzboost.hdf5
config=$doc_dir/config/fzboost-train.yaml
stage=$PZ_DP1_ROOT/fzboost/stage1
model_dir=$stage/model
basename=model_dp1_v4_fzboost_gaap1p0_6band

test -f "$training_data" || { echo "Missing training data: $training_data" >&2; exit 1; }
mkdir -p "$model_dir" "$stage/log" "$stage/benchmark"
"$PZ_PY" -m pip freeze > "$stage/environment-freeze.txt"

job_id=$(sbatch --parsable \
  --job-name=dp1-train-fzboost --nodes=1 --ntasks=1 \
  --cpus-per-task="${PZ_FZBOOST_TRAIN_CPUS:-16}" \
  --mem="${PZ_FZBOOST_TRAIN_MEMORY:-32G}" \
  --time="${PZ_FZBOOST_TRAIN_TIME:-03:00:00}" \
  --output="$stage/log/train-fzboost-%j.out" \
  --error="$stage/log/train-fzboost-%j.err" \
  --export=ALL,PZ_TRAINING_DATA="$training_data",PZ_TRAIN_CONFIG="$config",PZ_RAW_MODEL="$model_dir/$basename.raw.pickle",PZ_MODEL="$model_dir/$basename.pickle",PZ_DP1_DOC_DIR="$doc_dir" \
  "$scripts_dir/run-one-train.sbatch")
job_id=${job_id%%;*}
printf '%s\tfzboost\t%s\n' "$(date --iso-8601=seconds)" "$job_id" >> "$stage/submitted-job-ids.tsv"
echo "fzboost: submitted training job $job_id"
