# Prepare the DP1 matched-v4 training catalog

Load the [Stage 1/2 environment](../setup.md) and create the common directory.

```bash
export PZ_DP1_ROOT=${PZ_DP1_ROOT:-$PZ_RUN_ROOT/dp1-v3}
mkdir -p "$PZ_DP1_ROOT/common/training"
cd "$PZ_DP1_ROOT"
```

Download the PZ Server product
[`training_v4 match_ecdfs`](https://pzserver.linea.org.br/product/83_training_v4_match_ecdfs_sitcomtn154)
to `common/training/dp1_matched_v4_train.hdf5`, then verify it:

```bash
printf '%s  %s\n' \
  bacd50771ccf2589c9910b6d45dcf95b768833a8f2767011879af26b88520439 \
  common/training/dp1_matched_v4_train.hdf5 | sha256sum --check
```

Copy exactly the columns needed by FlexZBoost, preserving every row and its
order. The input magnitudes are already dereddened.

```bash
"$PZ_PY" - <<'PY'
from pathlib import Path
import numpy as np
import pandas as pd
import tables_io

source = Path("common/training/dp1_matched_v4_train.hdf5")
target = Path("common/training/dp1_matched_v4_gaap1p0_fzboost.hdf5")
columns = ["redshift"]
columns += [f"{band}_gaap1p0Mag" for band in "ugrizy"]
columns += [f"{band}_gaap1p0MagErr" for band in "ugrizy"]
raw = tables_io.read(str(source))
missing = [name for name in columns if name not in raw]
assert not missing, missing
data = pd.DataFrame({name: raw[name] for name in columns})
assert len(data) == 6_778
assert np.isclose(data.redshift.min(), 0.0)
assert np.isclose(data.redshift.max(), 4.705)
assert int((data.redshift > 3.0).sum()) == 125
assert np.isfinite(data.to_numpy()).all()
tables_io.write(data, str(target))
print("wrote:", target, data.shape)
PY

"$PZ_PY" -m pip freeze > common/training/environment-freeze.txt
```

Do not discard the 125 objects above redshift 3. The interval in the YAML is
the FlexCode basis/PDF grid, not a training-row selection.
