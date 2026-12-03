#!/usr/bin/env bash
set -euo pipefail

: "${PZ_RUN_ROOT:?load the DP1 v3 Stage 1/2 environment first}"
: "${PZ_COMPUTE_DIR:?load the DP1 v3 Stage 1/2 environment first}"
: "${PZ_PY:?load the DP1 v3 Stage 1/2 environment first}"
scripts_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
doc_dir=$(cd "$scripts_dir/.." && pwd)
PZ_DP1_ROOT=${PZ_DP1_ROOT:-$PZ_RUN_ROOT/dp1-v3}
PZ_DP1_INPUT_DATASET=${PZ_DP1_INPUT_DATASET:-/data/cl/lsst/dp1/primary/catalogs/object}
PZ_SMOKE_ROWS=${PZ_SMOKE_ROWS:-10000}
case "$PZ_SMOKE_ROWS" in ''|*[!0-9]*|0) echo "PZ_SMOKE_ROWS must be positive" >&2; exit 2;; esac

PZ_DP1_ROOT="$PZ_DP1_ROOT" PZ_DP1_INPUT_DATASET="$PZ_DP1_INPUT_DATASET" "$scripts_dir/prepare-estimation-manifest.sh" >/dev/null
manifest=$PZ_DP1_ROOT/common/manifests/input-parquet-files.txt
smoke_dir=$PZ_DP1_ROOT/fzboost/stage2/smoke
input=$PZ_DP1_ROOT/common/smoke/smoke-input.parquet
output=$smoke_dir/smoke-test.hdf5
model=$PZ_DP1_ROOT/fzboost/stage1/model/model_dp1_v4_fzboost_gaap1p0_6band.pickle
estimate_config=$doc_dir/config/fzboost-estimate.yaml
sfd_config=$doc_dir/config/dp1-v3-sfd-comcam.yaml
test -f "$model" || { echo "Missing model: $model" >&2; exit 1; }
mkdir -p "$(dirname "$input")" "$smoke_dir"
tmp=$(mktemp "$(dirname "$input")/smoke-input.tmp.XXXXXX")
trap 'rm -f "$tmp"' EXIT

"$PZ_PY" - "$manifest" "$tmp" "$PZ_SMOKE_ROWS" <<'PY'
import sys
from pathlib import Path
import pyarrow as pa
import pyarrow.parquet as pq
from rail_scripts.photometry import projected_input_columns

manifest, destination, limit = Path(sys.argv[1]), sys.argv[2], int(sys.argv[3])
source = None
for candidate in manifest.read_text().splitlines():
    if candidate and pq.read_metadata(candidate).num_rows > 0:
        source = candidate
        break
if source is None:
    raise RuntimeError(f"no non-empty DP1 shard in {manifest}")
parquet = pq.ParquetFile(source)
required = [f"{b}_gaap1p0Mag_sfd" for b in "ugrizy"]
required += [f"{b}_gaap1p0MagErr_sfd" for b in "ugrizy"]
columns = projected_input_columns(parquet.schema_arrow.names, required, "ebv")
for name in ("objectId", "refExtendedness"):
    if name not in parquet.schema_arrow.names:
        raise RuntimeError(f"{name} is missing from DP1 input: {source}")
    if name not in columns:
        columns.append(name)
try:
    batch = next(parquet.iter_batches(batch_size=limit, columns=columns))
except StopIteration as error:
    raise RuntimeError(f"empty smoke-test shard: {source}") from error
pq.write_table(pa.Table.from_batches([batch]).slice(0, limit), destination, compression="zstd")
PY
mv "$tmp" "$input"
trap - EXIT
test ! -e "$output" || mv "$output" "$output.before-$(date +%s)"

"$PZ_PY" "$PZ_COMPUTE_DIR/rail_scripts/rail-estimate" "$input" "$output" \
  --algorithm=fzboost --calibration-file="$model" --bins=301 \
  --param-file="$estimate_config" --sfd-deredden \
  --sfd-coefficients-file="$sfd_config" \
  --column-template='{band}_gaap1p0Mag_sfd' \
  --column-template-error='{band}_gaap1p0MagErr_sfd' \
  --row-id-column=objectId \
  --output-columns=i_gaap1p0Mag_sfd,refExtendedness
"$PZ_PY" "$scripts_dir/validate-stage2.py" --file "$output" --sfd-config "$sfd_config"
sha256sum "$model" "$estimate_config" "$sfd_config" > "$smoke_dir/READY"
