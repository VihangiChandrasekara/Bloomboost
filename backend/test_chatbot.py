import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from app import create_app

def test_chatbot_suite():
    app = create_app()
    client = app.test_client()

    print("\n--- Test 1: Plant Suitability ('is carrot suitable for my garden') ---")
    payload1 = {
        "user_id": 1,
        "message": "is carrot suitable for my garden",
        "district": "Colombo",
    }
    res1 = client.post('/api/chat', json=payload1)
    print("Status:", res1.status_code)
    data1 = res1.get_json()
    print("Reply length:", len(data1.get("reply", "")))
    print("Reply preview:", data1.get("reply", "")[:120].encode('ascii', 'ignore').decode())
    assert res1.status_code == 200

    print("\n--- Test 2: Live IoT Sensor Query ('should i water now?') ---")
    payload2 = {
        "user_id": 1,
        "message": "should i water my plants now?",
        "district": "Colombo",
        "sensor_data": {"soil_moisture": 32.5, "humidity": 75, "temperature": 29}
    }
    res2 = client.post('/api/chat', json=payload2)
    print("Status:", res2.status_code)
    data2 = res2.get_json()
    print("Reply preview:", data2.get("reply", "")[:120].encode('ascii', 'ignore').decode())
    assert res2.status_code == 200

    print("\n--- Test 3: Get History from Database ---")
    res3 = client.get('/api/chat/history/1')
    data3 = res3.get_json()
    print("Saved Message Count in DB:", data3.get("message_count"))
    assert res3.status_code == 200

    print("\n✓ ALL TESTS PASSED SUCCESSFULLY!")

if __name__ == "__main__":
    test_chatbot_suite()
