import json
from pathlib import Path

from pydantic import ConfigDict, Field, create_model

CATALOG = json.loads(Path(__file__).with_suffix(".json").read_text(encoding="utf-8"))
ITEMS = {item["id"]: item for item in CATALOG["items"]}
INDICATORS = CATALOG["indicators"]
FEATURES = tuple(feature["name"] for feature in CATALOG["xgboost_features"])


def validate_catalog() -> None:
    sources = [key for spec in INDICATORS for key in spec["item_ids"]]
    names = [spec["name"] for spec in INDICATORS]
    if (
        len(ITEMS) != 29 or len(CATALOG["items"]) != 29
        or len(INDICATORS) != 15 or len(set(names)) != 15
        or sorted(sources) != sorted(ITEMS)
        or FEATURES != tuple(names[:7])
        or not ITEMS["phq9"].get("private_guidance")
    ):
        raise ValueError("Invalid wellbeing catalog structure")
    for spec in INDICATORS:
        keys = spec["item_ids"]
        if not keys or spec["aggregation"] != ("direct" if len(keys) == 1 else "sum"):
            raise ValueError("Invalid indicator aggregation")
        for bound in ("min", "max"):
            if sum(ITEMS[key]["range"][bound] for key in keys) != spec["range"][bound]:
                raise ValueError("Inconsistent indicator range")


validate_catalog()

# Generate the request schema from the same bounds exposed to clients.
Answers = create_model(
    "WellbeingAnswers",
    __config__=ConfigDict(extra="forbid", strict=True, allow_inf_nan=False),
    **{
        key: (
            {"integer": int, "number": float}[item["type"]],
            Field(ge=item["range"]["min"], le=item["range"]["max"]),
        )
        for key, item in ITEMS.items()
    },
)


def calculate(answers: Answers) -> dict[str, int | float]:
    values = answers.model_dump()
    results = {}
    for spec in INDICATORS:
        keys = spec["item_ids"]
        if spec["aggregation"] == "sum":
            results[spec["name"]] = sum(values[key] for key in keys)
        else:
            results[spec["name"]] = values[keys[0]]
    return results
