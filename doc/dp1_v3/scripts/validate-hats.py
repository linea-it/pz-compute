#!/usr/bin/env python3
"""Validate the DP1 v3 nested HATS product and DP2-compatible schema."""

import os
from pathlib import Path

import h5py
import lsdb
import numpy as np
import qp

SCIENCE = [
    "fzboost_z_mode", "fzboost_z_mean", "fzboost_z_median", "fzboost_z_best",
    "fzboost_z_err68_low", "fzboost_z_err68_high",
    "fzboost_z_err95_low", "fzboost_z_err95_high",
]
EXPECTED = [
    "objectId", "coord_ra", "coord_dec", *SCIENCE,
    "i_gaap1p0Mag_sfd", "refExtendedness", "fzboost_ens_interp",
]


def main() -> None:
    root = Path(os.environ["PZ_DP1_ROOT"])
    input_root = Path(os.environ.get("PZ_DP1_INPUT_DATASET", "/data/cl/lsst/dp1/primary/catalogs/object"))
    stage2 = root / "fzboost/stage2/output"
    hats = root / "fzboost/stage3/output/pz-fzboost-gaap1p0-dp1-hats"
    catalog = lsdb.open_catalog(hats, columns="all")
    assert list(catalog.columns) == EXPECTED, list(catalog.columns)
    assert "fzboost_ens_interp" in catalog.nested_columns
    expected_margin = float(os.environ.get("PZ_HATS_MARGIN_ARCSEC", "5"))
    assert catalog.margin is not None
    assert np.isclose(catalog.margin.hc_structure.catalog_info.margin_threshold, expected_margin)

    sample = catalog[["objectId", *SCIENCE, "fzboost_ens_interp"]].head(8)
    assert len(sample) > 0
    nested = sample["fzboost_ens_interp"]
    xvals = np.stack([np.asarray(item["xvals"]) for item in nested])
    yvals = np.stack([np.asarray(item["yvals"]) for item in nested])
    assert xvals.shape[1] == yvals.shape[1] == 301
    assert xvals.dtype == yvals.dtype == np.float32
    assert np.all(xvals == xvals[0]) and np.all(np.diff(xvals[0]) > 0)
    assert np.isfinite(yvals).all() and np.all(yvals >= 0) and np.all(yvals.sum(axis=1) > 0)
    ensemble = qp.Ensemble(qp.interp_gen, data={"xvals": xvals[0], "yvals": yvals})
    assert ensemble.shape == yvals.shape
    summaries = sample[SCIENCE].to_numpy(dtype=float)
    assert np.isfinite(summaries).all()
    assert np.all((summaries >= xvals[0, 0]) & (summaries <= xvals[0, -1]))

    hdf5_rows = 0
    manifest = root / "common/manifests/input-parquet-files.txt"
    for line in manifest.read_text().splitlines():
        if not line.strip():
            continue
        relative = Path(line).relative_to(input_root)
        with h5py.File(stage2 / relative.with_suffix(".hdf5"), "r") as handle:
            hdf5_rows += handle["data/yvals"].shape[0]
    assert hdf5_rows == len(catalog)
    assert not Path(f"{hats}.parquet_staging").exists()
    assert not Path(f"{hats}.pdf").exists()
    print(f"fzboost: compatible nested HATS (rows={hdf5_rows}, bins=301, margin={expected_margin:g} arcsec)")


if __name__ == "__main__":
    main()
