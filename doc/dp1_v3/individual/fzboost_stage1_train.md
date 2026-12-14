# DP1 FlexZBoost Stage 1: train

First complete the [training-catalog preparation](../common/prepare_training_catalog.md).
Load the [Stage 1/2 environment](../setup.md) and submit the FlexZBoost training job.

```bash
export PZ_DP1_ROOT=${PZ_DP1_ROOT:-$PZ_RUN_ROOT/dp1-v3}
cd "$PZ_COMPUTE_DIR"
doc/dp1_v3/scripts/submit-training.sh
```

The launcher uses [`fzboost-train.yaml`](../config/fzboost-train.yaml) and
writes the wrapped production model to:

```text
$PZ_DP1_ROOT/fzboost/stage1/model/model_dp1_v4_fzboost_gaap1p0_6band.pickle
```

The defaults are 16 CPUs, 32 GiB, and 3 hours, matching the conservative DP1
v2 production request. Override them with `PZ_FZBOOST_TRAIN_CPUS`,
`PZ_FZBOOST_TRAIN_MEMORY`, and `PZ_FZBOOST_TRAIN_TIME` after profiling.

For comparison with the audited USDF reference, copy the trusted file with
checksum
`a9b11f298cb598a31016eaeefb12347007f4e00ac193d0cc5ae83ff5c7515814`
under `stage1/model/reference/model_inform_fzboost.pkl`. Never load an
untrusted pickle. The expected fitted reference has 50 bases, 11 features,
6,778 training rows, bases `0..34,40`, bump `0.062307692307692314`, and
sharpening `1.2310344827586208`.

After the job completes and the checksum has been verified, validate the
candidate and the optional reference:

```bash
"$PZ_PY" doc/dp1_v3/scripts/validate-model.py
```

Continue with [Stage 2](fzboost_stage2_estimate.md).
