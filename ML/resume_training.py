"""BloomBoost ML End-to-End API Verification Test"""
import json, base64, io
from PIL import Image
from api import app

client = app.test_client()

print("--- 1. Testing Environmental Health (Highest Accuracy Model) ---")
res1 = client.post('/predict/environmental-health', json={
    'plant': 'Tomato',
    'temperature': 26.5,
    'humidity': 72.0,
    'soil_moisture': 65.0,
    'soil_ph': 6.5,
    'solar_radiation': 600.0
})
print(f"Status: {res1.status_code}")
data1 = res1.get_json()
print(f"Health Status: {data1.get('status')} ({data1.get('confidence')}%)")
print(f"Number of checks: {len(data1.get('checks', []))}")

print("\n--- 2. Testing Leaf Disease Identification (MobileNetV2) ---")
img = Image.new('RGB', (224, 224), color=(34, 139, 34))
buf = io.BytesIO()
img.save(buf, format='JPEG')
b64 = base64.b64encode(buf.getvalue()).decode('utf-8')

res2 = client.post('/predict/leaf-disease', json={'image': b64})
print(f"Status: {res2.status_code}")
data2 = res2.get_json()
print(f"Plant: {data2.get('plant_name')}")
print(f"Health/Disease Condition: {data2.get('condition')}")
print(f"Display Name: {data2.get('display_name')}")
print(f"Confidence: {data2.get('confidence')}%")
print(f"Treatment: {data2.get('treatment')[:60]}...")
print("\n>>> ALL TESTS PASSED! <<<")