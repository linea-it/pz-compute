#!/usr/bin/env python3
"""Validate DP1 v3 FlexZBoost HDF5 outputs without loading whole PDFs."""

import argparse
import os
from pathlib import Path

import h5py
import numpy as np
import yaml

DEFAULT_INPUT = Path("/data/cl/lsst/dp1/primary/catalogs/object")


def inputs(path: Path) -> list[Path]:
    result = [Path(line) for line in path.read_text().splitlines() if line.strip()]
    if not result or len(result) != len(set(result)):
        raise ValueError(f"empty or duplicate manifest: {path}")
    return result


def validate_file(path: Path, expected_sfd: dict[str, float]) -> int:
    with h5py.File(path, "r") as handle:
        rows, bins = handle["data/yvals"].shape
        if bins != 301 or handle["meta/xvals"].shape[-1] != 301:
            raise ValueError("PDF grid is not the DP1 301-bin grid")
        for name in ("i_gaap1p0Mag_sfd", "refExtendedness"):
            if handle[f"ancillary/{name}"].shape != (rows,):
                raise ValueError(f"ancillary/{name} does not match PDF rows")
        marker = handle["pz_compute"].attrs
        if not bool(marker.get("complete", False)) or int(marker.get("row_count", -1)) != rows:
            raise ValueError("completion marker is absent or inconsistent")
        if marker.get("row_id_column") != "objectId" or not marker.get("row_id_fingerprint"):
            raise ValueError("objectId fingerprint is absent")
        if marker.get("sfd_bands", "") != "ugrizy":
            raise ValueError("SFD band marker is not ugrizy")
        if not np.array_equal(marker.get("sfd_a_ebv", []), [expected_sfd[b] for b in "ugrizy"]):
            raise ValueError("SFD coefficients differ from the DP1 contract")
    return rows


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--manifest", type=Path)
    group.add_argument("--file", type=Path)
    parser.add_argument("--sfd-config", type=Path)
    args = parser.parse_args()
    sfd_path = args.sfd_config or Path(__file__).resolve().parent.parent / "config/dp1-v3-sfd-comcam.yaml"
    expected_sfd = yaml.safe_load(sfd_path.read_text())["sfd_a_ebv"]

    if args.file:
        try:
            rows = validate_file(args.file, expected_sfd)
        except (KeyError, OSError, TypeError, ValueError) as error:
            raise SystemExit(f"invalid: {args.file}: {error}") from error
        print(f"valid: {args.file} ({rows} rows)")
        return

    root = Path(os.environ["PZ_DP1_ROOT"])
    input_root = Path(os.environ.get("PZ_DP1_INPUT_DATASET", DEFAULT_INPUT))
    manifest = args.manifest or root / "common/manifests/input-parquet-files.txt"
    output_root = root / "fzboost/stage2/output"
    expected_outputs = set()
    failures = []
    rows = 0
    for input_path in inputs(manifest):
        try:
            relative = input_path.relative_to(input_root)
            output = output_root / relative.with_suffix(".hdf5")
            expected_outputs.add(output)
            rows += validate_file(output, expected_sfd)
        except (KeyError, OSError, TypeError, ValueError) as error:
            failures.append((input_path, str(error)))
    unexpected = set(output_root.glob("**/*.hdf5")) - expected_outputs
    print(f"expected outputs: {len(expected_outputs)}; rows: {rows}; failures: {len(failures)}; unexpected: {len(unexpected)}")
    for path, detail in failures[:20]:
        print(f"invalid: {path}: {detail}")
    for path in sorted(unexpected)[:20]:
        print(f"unexpected: {path}")
    if failures or unexpected:
        raise SystemExit(1)
    print("fzboost: all DP1 Stage 2 outputs are structurally complete")


if __name__ == "__main__":
    main()
