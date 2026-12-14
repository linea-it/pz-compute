#!/usr/bin/env python3
"""Validate the DP1 v3 candidate and, when present, audited reference model."""

import json
import os
import pickle
from pathlib import Path

import numpy as np
from rail.core.model import Model


def load(path: Path):
    with path.open("rb") as stream:
        value = pickle.load(stream)
    return value.data if isinstance(value, Model) else value


def root_cover(model) -> float:
    dump = model.model.models.estimators_[1].get_booster().get_dump(
        dump_format="json", with_stats=True
    )[0]
    return float(json.loads(dump)["cover"])


def validate_state(path: Path, reference: bool) -> None:
    model = load(path)
    assert model.max_basis == 50
    assert model.basis_system == "cosine"
    assert model.z_min == 0.0 and model.z_max == 3.0
    assert model.model.models.n_features_in_ == 11
    assert len(model.model.models.estimators_) == 50
    assert np.isclose(root_cover(model), 6_778.0)
    assert model.model.params["max_depth"] == 8
    assert np.isclose(model.model.params["learning_rate"], 0.3)
    assert model.model.params["objective"] == "reg:squarederror"
    if reference:
        np.testing.assert_array_equal(model.best_basis, np.r_[0:35, 40])
        assert np.isclose(model.bump_threshold, 0.062307692307692314)
        assert np.isclose(model.sharpen_alpha, 1.2310344827586208)


def main() -> None:
    root = Path(os.environ["PZ_DP1_ROOT"])
    model_dir = root / "fzboost/stage1/model"
    candidate = model_dir / "model_dp1_v4_fzboost_gaap1p0_6band.pickle"
    with candidate.open("rb") as stream:
        wrapper = pickle.load(stream)
    assert isinstance(wrapper, Model)
    assert wrapper.creation_class_name == "rail.estimation.algos.flexzboost.FlexZBoostInformer"
    assert wrapper.catalog_tag == "lsst_gaap_1p0"
    assert wrapper.provenance == {
        "project": "dp1_v4",
        "flavor": "dp1_6band_matched_v4",
        "selection": "gold",
    }
    validate_state(candidate, reference=False)
    print(f"candidate: compatible ({candidate})")

    reference = model_dir / "reference/model_inform_fzboost.pkl"
    if reference.exists():
        validate_state(reference, reference=True)
        print(f"reference: compatible ({reference})")
    else:
        print(f"reference: not installed ({reference})")


if __name__ == "__main__":
    main()
