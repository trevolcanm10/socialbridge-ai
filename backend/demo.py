import json
from urllib.error import HTTPError
from urllib.request import Request, urlopen


def post(url, payload=None, headers=None):
    data = None if payload is None else json.dumps(payload).encode()
    request_headers = dict(headers or {})
    if data is not None:
        request_headers["Content-Type"] = "application/json"
    request = Request(url, data=data, headers=request_headers, method="POST")
    try:
        with urlopen(request) as response:
            return response.status, response.read().decode()
    except HTTPError as error:
        return error.code, error.read().decode()


status, body = post("http://127.0.0.1:8000/api/v1/identity/demo")
if status == 200:
    token_response = json.loads(body)
    print("Demo token response:", status, token_response)
    token = token_response.get("access_token")
else:
    print("Demo token response:", status, body)
    token = None

if token:
    headers = {"Authorization": f"Bearer {token}"}
    sample = {"demo_scenario": "exam_week"}
    status, body = post(
        "http://127.0.0.1:8000/api/v1/wellbeing/assessments",
        sample,
        headers,
    )
    print("Assessment response:", status)
    if status == 201:
        data = json.loads(body)
        print("Report source:", data.get("report", {}).get("source"))
        print("Report:", json.dumps(data.get("report"), indent=2))
        print("Prediction:", json.dumps(data.get("prediction"), indent=2)[:200])
    else:
        print(body)
else:
    print("No token obtained")