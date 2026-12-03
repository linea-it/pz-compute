# DP1 v3 environments

Use the same scientific environment for training and estimation (Stages 1
and 2) and a HATS environment for Stage 3. Slurm jobs inherit the selection
from the submission shell and use its `PZ_PY` interpreter.

## Reuse the DP2 v3 environments

For catalog preparation, training, smoke tests, and estimation:

```bash
source "/scripts/$(whoami)/ondemand/env-dp2-gaap1p0.sh"
```

For the HATS build and its validator:

```bash
source "/scripts/$(whoami)/ondemand/env-dp2-stage3-hats.sh"
```

These loaders use the existing `pz_compute_dp2_gaap1p0` and
`pz_compute_dp2_stage3_hats` prefixes. Reuse requires no package installation
or DP1-specific loader. Use the actual loader paths if your installation is
under a different shared directory.

## Create dedicated DP1 v3 environments

On Apollo, with Conda available, set these paths. For a local checkout,
substitute your own absolute paths.

```bash
export PZ_COMPUTE_DIR="/scripts/$(whoami)/pz-compute"
export PZ_INSTALL_ROOT="/scripts/$(whoami)/ondemand"
export PZ_RUN_ROOT="/scratch/users/$(whoami)/pz-compute-runs"
mkdir -p "$PZ_INSTALL_ROOT" "$PZ_RUN_ROOT"

if [ ! -d "$PZ_COMPUTE_DIR/.git" ]; then
    git clone https://github.com/linea-it/pz-compute "$PZ_COMPUTE_DIR"
fi

conda create -y --prefix "$PZ_INSTALL_ROOT/pz_compute_dp1_v3_gaap1p0" \
  --override-channels -c conda-forge python=3.14 pip \
  numpy pandas scipy pyarrow h5py tables-io pyyaml docopt pyxdg

"$PZ_INSTALL_ROOT/pz_compute_dp1_v3_gaap1p0/bin/python" -m pip install \
  --prefer-binary pz-rail-flexzboost flexcode

conda create -y --prefix "$PZ_INSTALL_ROOT/pz_compute_dp1_v3_stage3_hats" \
  --override-channels -c conda-forge python=3.14 pip numpy scipy \
  pyarrow h5py astropy distributed dask-jobqueue docopt pyyaml pyxdg

"$PZ_INSTALL_ROOT/pz_compute_dp1_v3_stage3_hats/bin/python" -m pip install \
  --prefer-binary lsdb hats-import hats nested-pandas qp-prob
```

With the path exports set in the current shell, select the environment for
Stages 1 and 2:

```bash
conda activate "$PZ_INSTALL_ROOT/pz_compute_dp1_v3_gaap1p0"
export PZ_PY="$CONDA_PREFIX/bin/python"
export PYTHONPATH="$PZ_COMPUTE_DIR/rail_scripts${PYTHONPATH:+:$PYTHONPATH}"
```

For Stage 3:

```bash
conda activate "$PZ_INSTALL_ROOT/pz_compute_dp1_v3_stage3_hats"
export PZ_PY="$CONDA_PREFIX/bin/python"
export PYTHONPATH="$PZ_COMPUTE_DIR/rail_scripts${PYTHONPATH:+:$PYTHONPATH}"
```

## Check the selected environments

For Stages 1 and 2, confirm the interpreter and the FlexZBoost classes:

```bash
"$PZ_PY" -c 'import sys, h5py, pyarrow, tables_io; from rail.estimation.algos.flexzboost import FlexZBoostInformer, FlexZBoostEstimator; print(sys.executable)'
```

For Stage 3, confirm the interpreter and the HATS dependencies:

```bash
"$PZ_PY" -c 'import sys, dask_jobqueue, hats_import, lsdb, nested_pandas, qp; from scipy.integrate import simpson; print(sys.executable)'
"$PZ_PY" "$PZ_COMPUTE_DIR/rail_scripts/pz-build-hats" --help
```

Both routes write DP1 run artifacts under `$PZ_RUN_ROOT/dp1-v3` by default.
Continue with [training catalog preparation](common/prepare_training_catalog.md).
