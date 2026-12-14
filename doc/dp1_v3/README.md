# DP1 v3: individual FlexZBoost production

This directory is the DP1 counterpart of `doc/dp2_v3`, deliberately reduced
to one algorithm and one execution route. It runs FlexZBoost individually;
there is no batch registry, `all` selection, custom workflow, BPZ, or DNF.

Run the stages in order:

1. [`common/prepare_training_catalog.md`](common/prepare_training_catalog.md)
2. [`individual/fzboost_stage1_train.md`](individual/fzboost_stage1_train.md)
3. [`common/prepare_estimation_manifest.md`](common/prepare_estimation_manifest.md)
4. [`individual/fzboost_stage2_estimate.md`](individual/fzboost_stage2_estimate.md)
5. [`individual/fzboost_stage3_build_hats.md`](individual/fzboost_stage3_build_hats.md)

Start with the [environment setup](setup.md). You can reuse the existing
DP2 v3 environments through their loaders or create dedicated DP1 v3
environments from scratch.

## Scientific contract

The configurations in `config/` encode the audited final Rubin DP1 setup from
the v2 documentation and the final `dp1_v4` model:

- 6,778 matched-v4 training objects, without filtering or reordering;
- six already-dereddened GAaP 1.0 magnitudes and their errors;
- 11 effective FlexZBoost inputs (`i`, five colors, five color errors);
- `include_mag_err: true`, 50 bases, 40 bump trials, 30 sharpening trials;
- 301 redshift samples over `[0, 3]`;
- LSSTComCam SFD coefficients `[4.81, 3.64, 2.70, 2.06, 1.58, 1.31]`.

Stage 2 derives `_sfd` magnitudes from the DP1 Object fluxes, retains
`i_gaap1p0Mag_sfd` and `refExtendedness`, and writes one HDF5 file per input
Parquet shard. The input catalog must therefore expose `refExtendedness` in
addition to the identity, coordinate, `ebv`, and GAaP flux columns.

## Final HATS schema

Stage 3 deliberately selects the same `rubin-dp2` scalar-summary contract and
nested PDF representation used by DP2 v3. The ordered top-level schema is:

```text
objectId
coord_ra
coord_dec
fzboost_z_mode
fzboost_z_mean
fzboost_z_median
fzboost_z_best
fzboost_z_err68_low
fzboost_z_err68_high
fzboost_z_err95_low
fzboost_z_err95_high
i_gaap1p0Mag_sfd
refExtendedness
fzboost_ens_interp
```

The eight point-estimate columns are `float32`. The nested
`fzboost_ens_interp` struct contains `xvals: list<float32>` and
`yvals: list<float32>`. Both lists have 301 entries, preserving the official
DP1 grid; the column names and Arrow types are otherwise identical to the DP2
v3 FlexZBoost product. No sibling `.pdf/` product is created.

The scalar definitions are also identical to DP2 v3: sampled mode,
piecewise-linear mean and quantiles, and the RAIL/Tanaka risk-minimizing
`z_best` with `gamma=0.15`. Invalid PDFs receive `NaN` summaries.

## Run layout

```text
$PZ_DP1_ROOT/                         # default: $PZ_RUN_ROOT/dp1-v3
├── common/{training,manifests,smoke}/
└── fzboost/
    ├── stage1/{model,log,benchmark}/
    ├── stage2/{output,log,smoke,benchmark}/
    └── stage3/{output,log,benchmark}/
```

Set the root after loading either environment:

```bash
export PZ_DP1_ROOT=${PZ_DP1_ROOT:-$PZ_RUN_ROOT/dp1-v3}
```
