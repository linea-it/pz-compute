# Prepare the DP1 Object manifest

Load the [Stage 1/2 environment](../setup.md).

```bash
export PZ_DP1_ROOT=${PZ_DP1_ROOT:-$PZ_RUN_ROOT/dp1-v3}
export PZ_DP1_INPUT_DATASET=/data/cl/lsst/dp1/primary/catalogs/object
cd "$PZ_COMPUTE_DIR"

doc/dp1_v3/scripts/prepare-estimation-manifest.sh
```

The script discovers `.parq`, `.parquet`, and `.pq` recursively and writes a
stable sorted manifest plus task metadata:

```text
$PZ_DP1_ROOT/common/manifests/input-parquet-files.txt
$PZ_DP1_ROOT/common/manifests/input-parquet-files.metadata.tsv
```

Each input must contain `objectId`, `coord_ra`, `coord_dec`, `ebv`,
`refExtendedness`, and all six GAaP 1.0 flux/error pairs. The smoke test checks
the projected scientific columns before a production array can be submitted.
