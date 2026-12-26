"""Wellbeing model inputs."""

from typing import Mapping

from modules.wellbeing.catalog import FEATURES


def ordered_features(indicators: Mapping[str, int | float]) -> tuple[int | float, ...]:
    return tuple(indicators[name] for name in FEATURES)
