# DP1 FlexZBoost Stage 3: build nested HATS

Load the [Stage 3 HATS environment](../setup.md) and submit the FlexZBoost HATS build.

```bash
export PZ_DP1_ROOT=${PZ_DP1_ROOT:-$PZ_RUN_ROOT/dp1-v3}
export PZ_DP1_INPUT_DATASET=/data/cl/lsst/dp1/primary/catalogs/object
cd "$PZ_COMPUTE_DIR"

PZ_HATS_MAX_WORKERS=64 \
PZ_HATS_WORKER_TIME=12:00:00 \
PZ_HATS_DRIVER_TIME=1-00:00:00 \
  doc/dp1_v3/scripts/submit-hats.sh
```

The driver uses `--summary-schema=rubin-dp2`, `--summary-prefix=fzboost`, and
`--pdf-layout=nested`. This is what makes the ordered scalar columns and the
`fzboost_ens_interp` Arrow struct identical to DP2 v3. Only the list length is
DP1-specific: each `xvals` and `yvals` list contains 301 `float32` values.

Workers use 2 CPUs and 40 GiB each, scale adaptively from 1 to the configured
maximum, and build a default 5-arcsecond margin catalog. The driver defaults
to 2 CPUs, 12 GiB, and one day. Override the `PZ_HATS_*` variables only after
measuring this DP1 production shape.

After the driver succeeds, validate row counts, margin, exact ordered schema,
nested dtype/shape, PDF reconstruction, and absence of staging/companion PDF:

```bash
"$PZ_PY" doc/dp1_v3/scripts/validate-hats.py
```

The final collection is:

```text
$PZ_DP1_ROOT/fzboost/stage3/output/pz-fzboost-gaap1p0-dp1-hats/
```

Stage 2 HDF5 files are retained. The temporary `.parquet_staging/` directory
is deleted after success, and no duplicate `.pdf/` sibling is produced.
