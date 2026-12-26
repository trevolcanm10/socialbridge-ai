from datetime import date, datetime, timedelta
from uuid import uuid4

import pytest

from modules.planner import workload as wl
from modules.planner.models import Activity

ROOT = "/api/v1/planner"
URL = ROOT + "/activities"
LOAD = ROOT + "/weekly-load"
MONDAY = date(2026, 12, 7)
BODY = {"title": "Fictional assignment", "kind": "assignment", "due_date": MONDAY.isoformat()}


def login(client):
    token = client.post("/api/v1/identity/demo").json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


def test_private_calendar(client):
    a, b = login(client), login(client)
    for url in (URL, LOAD):
        assert client.get(url).status_code == 401
    assert client.post(URL, json=BODY).status_code == 401
    response = client.post(URL, headers=a, json=BODY)
    assert response.status_code == 201
    row = response.json()
    assert row["duration_hours"] is None and "user_id" not in row
    path = URL + "/" + row["id"]
    assert client.get(path, headers=a).json() == row
    assert client.get(URL, headers=b).json() == []
    missing = client.get(URL + "/" + str(uuid4()), headers=b)
    for method in ("GET", "PUT", "DELETE"):
        denied = client.request(method, path, headers=b, json=BODY if method == "PUT" else None)
        assert denied.status_code == missing.status_code == 404
        assert denied.json() == missing.json()
    week = LOAD + "?week_of=2026-12-13"
    assert client.get(week, headers=b).json()["features"]["num_actividades"] == 0
    assert client.get(week, headers=a).json()["features"]["num_actividades"] == 1
    changed = client.put(path, headers=a, json={**BODY, "completed": True, "duration_hours": 1.25})
    assert changed.json()["completed"] and changed.json()["duration_hours"] == 1.25
    result = client.get(week, headers=a)
    assert result.headers["Cache-Control"] == "no-store"
    assert result.json()["completed_count"] == 1
    assert result.json()["features"]["num_actividades"] == 0
    assert client.delete(path, headers=a).status_code == 204
    assert client.get(path, headers=a).status_code == 404


@pytest.mark.parametrize("change", [
    {"title": " "}, {"kind": "unknown"}, {"duration_hours": -1}, {"duration_hours": True},
    {"due_date": "2026-02-29"}, {"completed": "false"}, {"user_id": "other"}, {"PHQ9": 4},
])
def test_invalid(client, change):
    response = client.post(URL, headers=login(client), json={**BODY, **change})
    assert response.status_code == 422
    assert response.json() == {"detail": "Invalid planner request"}


def test_week_boundaries_and_pagination(client):
    auth = login(client)
    for day in (6, 7, 13, 14):
        data = {**BODY, "due_date": f"2026-12-{day:02}", "duration_hours": 0}
        assert client.post(URL, headers=auth, json=data).status_code == 201
    results = client.get(URL + "?start=2026-12-07&end=2026-12-13&limit=1&offset=1", headers=auth)
    assert [r["due_date"] for r in results.json()] == ["2026-12-13"]
    assert client.get(URL + "?start=2026-12-12&end=2026-12-11", headers=auth).status_code == 422
    weekly = client.get(LOAD + "?week_of=2026-12-10", headers=auth).json()
    assert (weekly["week_start"], weekly["week_end"]) == ("2026-12-07", "2026-12-13")
    assert weekly["features"]["num_actividades"] == 2
    assert weekly["features"]["num_sin_duracion"] == 0
    assert weekly["features"]["concentracion_3dias"] == 0


def activity(day, hours, kind="event"):
    return Activity(due_date=MONDAY + timedelta(days=day), duration_hours=hours,
                    kind=kind, priority="high" if day == 0 else "medium", completed=False)


def test_reference_calendar_features():
    tasks = [activity(0, 1, "exam"), activity(1, None, "assignment"),
             activity(2, 2, "project"), activity(2, 1), activity(3, 4), activity(4, 2)]
    now = datetime(2026, 12, 7, tzinfo=wl.LOCAL)
    values = wl.features(tasks, now)
    assert list(values.model_dump().values()) == [10, 6, 1, 2, 2, 1, 5, 4, 0.9, 1]
    assert wl.features(tasks, now + timedelta(seconds=1)).num_urgentes_48h == 4
    assert wl.features(tasks, now + timedelta(days=1)).num_urgentes_48h == 3
    assert wl.features([], now).max_horas_dia == 0


@pytest.mark.parametrize(("hours", "level"), [(9, "light"), (10, "moderate"), (20, "moderate"), (21, "intense")])
def test_fallback_before_deserialization(monkeypatch, tmp_path, hours, level):
    path = tmp_path / "invalid.joblib"
    monkeypatch.setattr(wl, "MODEL_PATH", path)
    values = wl.features([activity(0, hours)], datetime.now(wl.LOCAL))
    assert wl.classify(values) == (level, None)
    path.write_bytes(b"invalid")
    with pytest.raises(ValueError, match="Unexpected Planner artifact"):
        wl.load_model(path.read_bytes())
    result = wl.summarize(MONDAY, [activity(0, hours)], datetime.now(wl.LOCAL))
    assert (result.source, result.level, result.probabilities) == ("hours_fallback", level, None)


@pytest.mark.skipif(not wl.MODEL_PATH.exists(), reason="Local Planner artifact required")
def test_original_model():
    pytest.importorskip("sklearn")
    pd = pytest.importorskip("pandas")
    model = wl.load_model(wl.MODEL_PATH.read_bytes())
    seen = set()
    for count in (0, 3, 6, 30):
        values = wl.features([activity(i % 7, 4) for i in range(count)],
                             datetime(2026, 12, 14, tzinfo=wl.LOCAL))
        level, probs = wl.classify(values)
        seen.add(level)
        raw = model.predict_proba(pd.DataFrame([values.model_dump()]))[0]
        assert probs == pytest.approx({"intense": raw[0], "light": raw[1], "moderate": raw[2]})
        assert level == max(probs, key=probs.get)
    assert seen == {"light", "moderate", "intense"}
