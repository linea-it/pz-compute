# DP1 FlexZBoost Stage 2: estimate

Prepare the [input manifest](../common/prepare_estimation_manifest.md) and
load the [Stage 1/2 environment](../setup.md) used for training. Run the
projected 10,000-row smoke test.

```bash
export PZ_DP1_ROOT=${PZ_DP1_ROOT:-$PZ_RUN_ROOT/dp1-v3}
export PZ_DP1_INPUT_DATASET=/data/cl/lsst/dp1/primary/catalogs/object
cd "$PZ_COMPUTE_DIR"
doc/dp1_v3/scripts/smoke-estimate.sh
```

This verifies the model, the official DP1 SFD coefficients, the 301-bin grid,
and both retained ancillary fields. It fails if `refExtendedness` is absent.

Submit the complete catalog:

```bash
doc/dp1_v3/scripts/submit-estimates.sh
```

Each array task processes one manifest entry. Outputs preserve relative paths
while replacing any supported Parquet suffix with `.hdf5`. Complete validated
outputs are skipped on resubmission; incompatible files are renamed with a
`.rejected-*` suffix before retry. Defaults are 100 concurrent tasks, 40 GiB,
and 12 hours, overridable with `PZ_FZBOOST_MAX_CONCURRENT`,
`PZ_FZBOOST_MEMORY`, and `PZ_FZBOOST_TIME`.

After the array completes, validate all files:

```bash
export PZ_DP1_ROOT=${PZ_DP1_ROOT:-$PZ_RUN_ROOT/dp1-v3}
"$PZ_PY" doc/dp1_v3/scripts/validate-stage2.py
```

Continue with [Stage 3](fzboost_stage3_build_hats.md).
