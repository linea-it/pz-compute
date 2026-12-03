#!/usr/bin/env bash
#SBATCH --partition=cpu_photoz
#SBATCH --account=hpc-photoz
#SBATCH --output=log/slurm-%A_%a.out
#SBATCH --error=log/slurm-%A_%a.err
set -euo pipefail

: "${PZ_PY:?}" "${PZ_COMPUTE_DIR:?}"
: "${PZ_DP1_INPUT_DATASET:?}" "${PZ_MODEL:?}" "${PZ_ESTIMATE_CONFIG:?}" "${PZ_SFD_CONFIG:?}" "${PZ_OUTPUT_DIR:?}" "${PZ_FILE_LIST:?}" "${PZ_DP1_DOC_DIR:?}"
input=$(sed -n "$((SLURM_ARRAY_TASK_ID + 1))p" "$PZ_FILE_LIST")
test -n "$input" || { echo "No input for task $SLURM_ARRAY_TASK_ID" >&2; exit 1; }
relative=${input#"$PZ_DP1_INPUT_DATASET"/}
output=$PZ_OUTPUT_DIR/${relative%.*}.hdf5
mkdir -p "$(dirname "$output")"
if [ -f "$output" ]; then
  if "$PZ_PY" "$PZ_DP1_DOC_DIR/scripts/validate-stage2.py" --file "$output" --sfd-config "$PZ_SFD_CONFIG"; then
    echo "Complete output already exists: $output"; exit 0
  fi
  mv "$output" "$output.rejected-${SLURM_JOB_ID}-${SLURM_ARRAY_TASK_ID}"
fi
"$PZ_PY" "$PZ_COMPUTE_DIR/rail_scripts/rail-estimate" "$input" "$output" \
  --algorithm=fzboost --calibration-file="$PZ_MODEL" --bins=301 \
  --param-file="$PZ_ESTIMATE_CONFIG" --sfd-deredden \
  --sfd-coefficients-file="$PZ_SFD_CONFIG" \
  --column-template='{band}_gaap1p0Mag_sfd' \
  --column-template-error='{band}_gaap1p0MagErr_sfd' \
  --row-id-column=objectId \
  --output-columns=i_gaap1p0Mag_sfd,refExtendedness
