import json
from uuid import uuid4

import pytest
from pydantic import TypeAdapter

from modules.inclusion.catalog import CATALOG, Category, validate_catalog

ROOT = "/api/v1/inclusion"
DRAFT = {
    "barrier_id": "classroom-setup",
    "alternative_id": "flexible-seating",
    "message": "Please provide adjustable seating for the sample workshop.",
}


@pytest.fixture
def owner(client):
    credentials = {"email": "sample@example.com", "password": "synthetic-only-pass"}
    assert client.post("/api/v1/identity/register", json=credentials).status_code == 201
    token = client.post("/api/v1/identity/login", json=credentials).json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


@pytest.fixture
def demo(client):
    token = client.post("/api/v1/identity/demo").json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


def test_catalog(client, demo):
    categories = client.get(ROOT + "/barriers", headers=demo).json()
    barriers = [b for category in categories for b in category["barriers"]]
    assert len(categories) == 6 and len(barriers) == 18
    assert len({a["id"] for b in barriers for a in b["alternatives"]}) == 36
    assert client.get(ROOT + "/barriers/mobility-access", headers=demo).json() == barriers[0]
    assert client.get(ROOT + "/barriers/unknown", headers=demo).status_code == 404
    assert client.get(ROOT + "/barriers/Bad_ID", headers=demo).status_code == 422


@pytest.mark.parametrize("problem", ["duplicate", "missing", "blank", "format"])
def test_invalid_catalog(problem):
    data = TypeAdapter(list[Category]).dump_python(CATALOG)
    item = data[0]["barriers"][0]
    if problem == "duplicate":
        item["id"] = data[1]["id"]
    elif problem == "missing":
        item["alternatives"].pop()
    elif problem == "blank":
        item["description"] = " "
    else:
        item["id"] = "Not valid"
    with pytest.raises(ValueError):
        validate_catalog(json.dumps(data).encode())


def test_authentication_required(client):
    for path in ("/barriers", "/selection", "/recommendations", "/requests"):
        assert client.get(ROOT + path).status_code == 401
    assert client.post(ROOT + "/requests", json=DRAFT).status_code == 401


def test_persistent_selection_and_recommendations(client, owner, demo):
    url = ROOT + "/selection"
    ids = ["classroom-setup", "exam-timing"]
    saved = client.put(url, headers=owner, json={"barrier_ids": ids[::-1]})
    assert saved.json() == {"barrier_ids": ids}
    for invalid in [["unknown"], ["exam-timing"] * 2, ["flexible-seating"], ["Bad_ID"]]:
        assert client.put(url, headers=owner, json={"barrier_ids": invalid}).status_code == 422
    assert client.get(url, headers=owner).json() == saved.json()
    assert client.get(url, headers=demo).json() == {"barrier_ids": []}
    rec = ROOT + "/recommendations"
    result = client.get(rec, headers=owner).json()
    assert result == client.get(rec, headers=owner).json()
    assert [b["id"] for b in result] == ids
    assert [a["id"] for a in result[0]["alternatives"]] == ["flexible-seating", "front-row-seating"]
    assert client.get(rec, headers=demo).json() == []
    client.put(url, headers=owner, json={"barrier_ids": []})
    assert client.get(rec, headers=owner).json() == []


def test_private_crud(client, owner, demo):
    url = ROOT + "/requests"
    created = client.post(url, headers=owner, json=DRAFT)
    assert created.status_code == 201
    assert created.headers["cache-control"] == "no-store"
    record = created.json()
    assert record == DRAFT | {"id": record["id"]}
    path = url + "/" + record["id"]
    assert client.get(path, headers=owner).json() == record
    assert client.get(url, headers=demo).json() == []
    missing = client.get(url + "/" + str(uuid4()), headers=demo)
    for method, payload in [("GET", None), ("PATCH", {"message": "Test"}), ("DELETE", None)]:
        result = client.request(method, path, headers=demo, json=payload)
        assert result.status_code == missing.status_code == 404
        assert result.json() == missing.json()
    assert client.get(url, headers=owner).json() == [record]
    for invalid in [{}, {"message": None}, {"message": " "}, {"user_id": "other"},
                    {"barrier_id": "exam-timing"}, {"alternative_id": "missing"}]:
        assert client.patch(path, headers=owner, json=invalid).status_code == 422
    edited = client.patch(path, headers=owner, json={"message": "Updated sample."})
    assert edited.json() == record | {"message": "Updated sample."}
    pair = {"barrier_id": "exam-timing", "alternative_id": "extended-exam-time"}
    assert client.patch(path, headers=owner, json=pair).json() == edited.json() | pair
    assert client.delete(path, headers=owner).status_code == 204
    assert client.get(path, headers=owner).status_code == 404
    assert client.get(url, headers=owner).json() == []


def test_private_validation(client, demo):
    url = ROOT + "/requests"
    for payload in [
        {"message": DRAFT["message"]}, DRAFT | {"alternative_id": "quiet-zones"},
        DRAFT | {"barrier_id": "unknown"}, DRAFT | {"user_id": "spoof"},
        DRAFT | {"message": DRAFT["message"] * 50},
    ]:
        response = client.post(url, headers=demo, json=payload)
        assert response.status_code == 422
        assert DRAFT["message"] not in response.text
    invalid = client.get(url + "/private-marker", headers=demo)
    assert invalid.status_code == 422 and "private-marker" not in invalid.text
    assert client.get(url, headers=demo).json() == []
