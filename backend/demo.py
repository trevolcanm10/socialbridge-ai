import requests
import json

# First, get demo token
r = requests.post('http://127.0.0.1:8000/api/v1/identity/demo')
print('Demo token response:', r.status_code, r.json() if r.status_code == 200 else r.text)
token = r.json().get('access_token') if r.status_code == 200 else None

if token:
    headers = {'Authorization': f'Bearer {token}'}
    # Exam week sample
    sample = {'demo_scenario': 'exam_week'}
    r2 = requests.post('http://127.0.0.1:8000/api/v1/wellbeing/assessments', headers=headers, json=sample)
    print('Assessment response:', r2.status_code)
    if r2.status_code == 201:
        data = r2.json()
        print('Report source:', data.get('report', {}).get('source'))
        print('Report:', json.dumps(data.get('report'), indent=2))
        print('Prediction:', json.dumps(data.get('prediction'), indent=2)[:200])
    else:
        print(r2.text)
else:
    print('No token obtained')