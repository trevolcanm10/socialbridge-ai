from uuid import uuid4

import pytest
from pydantic import ValidationError
from sqlalchemy import inspect, select
from sqlalchemy.orm import Session

from modules.wellbeing.catalog import Answers, ITEMS, calculate
from modules.wellbeing.integrations import ordered_features
from modules.wellbeing.models import Assessment

ROOT = "/api/v1/wellbeing"
ANSWERS = {
    **{f"phq{i}": 1 for i in range(1, 10)},
    **{f"gad{i}": 2 for i in range(1, 8)},
    **{f"ind{i}": value for i, value in enumerate(
        [2, 4, 3, 5, 8, 3.75, 7, 12, 1, 9, 8, 6, 0], start=1
    )},
}
EXPECTED = {
    "PHQ9": 9, "GAD7": 14, "OnlineStress": 2, "FinancialStress": 4,
    "ExerciseFreq": 3, "SocialActivity": 5, "SleepHours": 8, "GPA": 3.75,
    "FamilySupport": 7, "ScreenTime": 12, "AcademicStress": 1, "DietQuality": 9,
    "SelfEfficacy": 8, "PeerRelationship": 6, "SleepQuality": 0,
}


def demo(client):
    token = client.post("/api/v1/identity/demo").json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


def submit(client, headers, answers):
    return client.post(ROOT + "/assessments", headers=headers, json={"answers": answers})


def test_catalog_and_authentication(client):
    for path in ("/catalog", "/history", f"/history/{uuid4()}"):
        assert client.get(ROOT + path).status_code == 401
    assert submit(client, {}, ANSWERS).status_code == 401
    catalog = client.get(ROOT + "/catalog", headers=demo(client)).json()
    assert len(catalog["items"]) == 29
    assert [item["name"] for item in catalog["indicators"]] == list(EXPECTED)
    assert [item["name"] for item in catalog["xgboost_features"]] == list(EXPECTED)[:7]
    assert ordered_features(calculate(Answers(**ANSWERS))) == (9, 14, 2, 4, 3, 5, 8)


@pytest.mark.parametrize("bound", ["min", "max"])
def test_bounds(bound):
    data = {key: item["range"][bound] for key, item in ITEMS.items()}
    scores = calculate(Answers(**data))
    assert (scores["PHQ9"], scores["GAD7"]) == ((0, 0) if bound == "min" else (27, 21))
    for key, value in data.items():
        with pytest.raises(ValidationError):
            Answers(**(data | {key: value + (-1 if bound == "min" else 1)}))


def test_invalid_data_is_private(client):
    owner = demo(client)
    missing = ANSWERS.copy()
    missing.pop("phq9")
    for payload in [
        {"answers": missing}, {"answers": ANSWERS, "user_id": "private-marker"},
        {"answers": ANSWERS | {"other": "private-marker"}},
        *({"answers": ANSWERS | {key: value}} for key, value in [
            ("phq9", "private-marker"), ("gad1", 1.0), ("ind6", True),
            ("ind6", "3.5"), ("ind6", 5.01), ("ind1", False), ("ind5", 3.5),
        ]),
    ]:
        response = client.post(ROOT + "/assessments", json=payload, headers=owner)
        assert response.status_code == 422
        assert response.json() == {"detail": "Invalid wellbeing request"}
        assert response.headers["cache-control"] == "no-store"
    assert client.get(ROOT + "/history", headers=owner).json() == []


@pytest.mark.parametrize("value", range(4))
def test_private_guidance_and_storage(client, engine, value, monkeypatch):
    monkeypatch.delenv("WELLBEING_ML_ENABLED", raising=False)
    owner = demo(client)
    response = submit(client, owner, ANSWERS | {"phq9": value})
    assert response.status_code == 201
    assert response.headers["cache-control"] == "no-store"
    result = response.json()
    assert result.pop("prediction") is None
    assert result.pop("report")["source"] == "local"
    assert result.pop("private_guidance") == (ITEMS["phq9"]["private_guidance"] if value else None)
    assert set(result) == {"id", "indicators", "catalog_version", "created_at"}
    assert result["indicators"] == EXPECTED | {"PHQ9": 8 + value}
    assert result["created_at"].endswith("+00:00")
    assert client.get(ROOT + "/history", headers=owner).json() == [result]
    assert {col["name"] for col in inspect(engine).get_columns("wellbeing_assessments")} == {
        "id", "user_id", "catalog_version", "created_at", "indicators"
    }
    with Session(engine) as db:
        assert db.scalar(select(Assessment)).indicators == result["indicators"]


def test_history_isolation_and_pagination(client):
    account = {"email": "sample@example.com", "password": "fictional-credentials"}
    client.post("/api/v1/identity/register", json=account)
    token = client.post("/api/v1/identity/login", json=account).json()["access_token"]
    owner = {"Authorization": f"Bearer {token}"}
    other = demo(client)
    first = submit(client, owner, ANSWERS).json()["id"]
    second = submit(client, owner, ANSWERS).json()["id"]
    url = ROOT + "/history"
    assert client.get(url, headers=other).json() == []
    for offset, expected in enumerate([second, first]):
        page = client.get(url, params={"limit": 1, "offset": offset}, headers=owner)
        assert page.headers["cache-control"] == "no-store"
        assert [record["id"] for record in page.json()] == [expected]
        assert client.get(f"{url}/{expected}", headers=owner).json() == page.json()[0]
    forbidden = client.get(f"{url}/{first}", headers=other)
    missing = client.get(f"{url}/{uuid4()}", headers=other)
    assert forbidden.status_code == missing.status_code == 404
    assert forbidden.json() == missing.json()
    assert client.get(url + "?limit=101", headers=owner).status_code == 422
