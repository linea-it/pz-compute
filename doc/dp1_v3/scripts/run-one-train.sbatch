#!/usr/bin/env bash
#SBATCH --partition=cpu_photoz
#SBATCH --account=hpc-photoz
set -euo pipefail

: "${PZ_PY:?}" "${PZ_COMPUTE_DIR:?}"
: "${PZ_TRAINING_DATA:?}" "${PZ_TRAIN_CONFIG:?}" "${PZ_RAW_MODEL:?}" "${PZ_MODEL:?}" "${PZ_DP1_DOC_DIR:?}"
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 NUMEXPR_NUM_THREADS=1

"$PZ_PY" "$PZ_COMPUTE_DIR/rail_scripts/rail-train" \
  "$PZ_TRAINING_DATA" "$PZ_RAW_MODEL" \
  --algorithm=fzboost --bins=301 \
  --column-template='{band}_gaap1p0Mag' \
  --column-template-error='{band}_gaap1p0MagErr' \
  --param-file="$PZ_TRAIN_CONFIG"
"$PZ_PY" "$PZ_DP1_DOC_DIR/scripts/wrap-model.py" "$PZ_RAW_MODEL" "$PZ_MODEL"
