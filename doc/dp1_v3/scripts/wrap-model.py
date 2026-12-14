#!/usr/bin/env python3
"""Wrap the fitted DP1 FlexZBoost state with release provenance."""

import argparse
import pickle
from pathlib import Path

from rail.core.model import Model


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("raw", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()

    with args.raw.open("rb") as stream:
        loaded = pickle.load(stream)
    data = loaded.data if isinstance(loaded, Model) else loaded
    wrapped = Model(
        data=data,
        creation_class_name="rail.estimation.algos.flexzboost.FlexZBoostInformer",
        version=0,
        catalog_tag="lsst_gaap_1p0",
        provenance={
            "project": "dp1_v4",
            "flavor": "dp1_6band_matched_v4",
            "selection": "gold",
        },
    )
    wrapped.write(str(args.output))
    print(f"wrote: {args.output}")


if __name__ == "__main__":
    main()
