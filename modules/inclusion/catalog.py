from pathlib import Path
from typing import Annotated

from pydantic import BaseModel, ConfigDict, Field, StringConstraints, TypeAdapter

Text = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1)]
CatalogID = Annotated[str, Field(pattern=r"^[a-z0-9]+(-[a-z0-9]+)*$")]


class Entry(BaseModel):
    model_config = ConfigDict(extra="forbid")
    id: CatalogID
    name: Text


class Alternative(Entry):
    description: Text


class Barrier(Entry):
    description: Text
    alternatives: list[Alternative] = Field(min_length=2, max_length=2)


class Category(Entry):
    barriers: list[Barrier] = Field(min_length=3, max_length=3)


def validate_catalog(data: bytes) -> list[Category]:
    schema = TypeAdapter(Annotated[list[Category], Field(min_length=6, max_length=6)])
    categories = schema.validate_json(data)
    entries = list(categories)
    for category in categories:
        entries.extend(category.barriers)
        for barrier in category.barriers:
            entries.extend(barrier.alternatives)
    if len({entry.id for entry in entries}) != len(entries):
        raise ValueError("Catalog IDs must be unique")
    return categories


CATALOG = validate_catalog(Path(__file__).with_suffix(".json").read_bytes())
BARRIERS = {item.id: item for category in CATALOG for item in category.barriers}
