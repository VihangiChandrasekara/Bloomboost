# ============================================================
#  Sensor Routes
#  backend/routes/sensors.py
#
#  Handles IoT sensor data from ESP32/Arduino devices.
#
#  Endpoints:
#    GET  /api/sensors/latest   – Latest sensor reading for user
#    GET  /api/sensors/history  – Last 7 readings (for charts)
#    POST /api/sensors/reading  – IoT device pushes new reading
# ============================================================

from datetime import datetime
from flask import Blueprint, request, jsonify
from models.db import get_db_connection
from models.auth_helper import token_required

sensors_bp = Blueprint('sensors', __name__)


# ─────────────────────────────────────────────────
# GET /api/sensors/latest  (Protected)
# ─────────────────────────────────────────────────
@sensors_bp.route('/latest', methods=['GET'])
@token_required
def get_latest_reading(current_user):
    """
    Return the most recent sensor reading for the logged-in user.
    Requires: Authorization: Bearer <token>

    Returns:
        200: { "reading": { moisture, humidity, temperature, light, recorded_at } }
        404: { "error": "No sensor data yet" }
    """
    user_id = current_user['user_id']

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                """SELECT moisture, humidity, temperature, light, recorded_at
                   FROM sensor_readings
                   WHERE user_id = %s
                   ORDER BY recorded_at DESC
                   LIMIT 1""",
                (user_id,)
            )
            reading = cursor.fetchone()

            if not reading:
                return jsonify({'error': 'No sensor data available yet'}), 404

            # Convert datetime to ISO string for Flutter's json parsing
            reading['recorded_at'] = str(reading['recorded_at'])
            return jsonify({'reading': reading}), 200

    finally:
        conn.close()


# ─────────────────────────────────────────────────
# GET /api/sensors/history  (Protected)
# ─────────────────────────────────────────────────
@sensors_bp.route('/history', methods=['GET'])
@token_required
def get_sensor_history(current_user):
    """
    Return the last N sensor readings (default: 7) for chart display.
    Requires: Authorization: Bearer <token>

    Query params:
      ?limit=7   – number of readings to return (default 7, max 50)

    Returns:
        200: { "history": [...], "count": N }
    """
    user_id = current_user['user_id']
    limit   = min(int(request.args.get('limit', 7)), 50)

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                """SELECT moisture, humidity, temperature, light, recorded_at
                   FROM sensor_readings
                   WHERE user_id = %s
                   ORDER BY recorded_at DESC
                   LIMIT %s""",
                (user_id, limit)
            )
            rows = cursor.fetchall()

            # Reverse to get chronological order (oldest first, for chart)
            history = list(reversed(rows))
            for row in history:
                row['recorded_at'] = str(row['recorded_at'])

            return jsonify({'history': history, 'count': len(history)}), 200

    finally:
        conn.close()


# ─────────────────────────────────────────────────
# POST /api/sensors/reading  (IoT Device or Protected)
# ─────────────────────────────────────────────────
@sensors_bp.route('/reading', methods=['POST'])
@token_required
def add_sensor_reading(current_user):
    """
    Accept a new sensor reading pushed by an IoT device (ESP32/Arduino)
    or posted by the Flutter app for testing.
    Requires: Authorization: Bearer <token>

    Expected JSON body:
    {
        "moisture":    62.5,
        "humidity":    74.0,
        "temperature": 27.5,
        "light":       18400.0
    }

    Returns:
        201: { "message": "Reading saved", "id": N }
        400: { "error": "Missing sensor fields" }
    """
    user_id = current_user['user_id']
    data    = request.get_json()

    # Validate all required fields
    required_fields = ['moisture', 'humidity', 'temperature', 'light']
    for field in required_fields:
        if field not in data:
            return jsonify({'error': f'Missing field: {field}'}), 400

    try:
        moisture    = float(data['moisture'])
        humidity    = float(data['humidity'])
        temperature = float(data['temperature'])
        light       = float(data['light'])
    except (ValueError, TypeError) as e:
        return jsonify({'error': f'Invalid sensor values: {e}'}), 400

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                """INSERT INTO sensor_readings (user_id, moisture, humidity, temperature, light)
                   VALUES (%s, %s, %s, %s, %s)""",
                (user_id, moisture, humidity, temperature, light)
            )
            conn.commit()
            reading_id = cursor.lastrowid

            # Auto-generate alerts if readings are critical
            _check_and_create_alerts(conn, user_id, moisture, humidity, temperature)

            return jsonify({'message': 'Sensor reading saved', 'id': reading_id}), 201

    finally:
        conn.close()


def _check_and_create_alerts(conn, user_id: int,
                              moisture: float, humidity: float, temperature: float):
    """
    Auto-create alerts when sensor readings hit critical thresholds.
    This mimics the real-time alert system from the Flutter frontend.
    """
    with conn.cursor() as cursor:
        alerts = []

        if moisture < 35:
            alerts.append(('Critical: Low Moisture',
                f'Soil moisture at {moisture:.1f}% – water immediately!',
                'critical'))

        if moisture > 90:
            alerts.append(('Warning: Overwatering Risk',
                f'Soil moisture at {moisture:.1f}% – reduce watering.',
                'warning'))

        if humidity > 95:
            alerts.append(('Humidity Spike',
                f'Humidity at {humidity:.1f}% – fungal risk. Improve air circulation.',
                'critical'))

        if temperature > 38:
            alerts.append(('Heat Stress Alert',
                f'Temperature at {temperature:.1f}°C – provide shade immediately.',
                'critical'))

        if temperature < 15:
            alerts.append(('Cold Stress Alert',
                f'Temperature at {temperature:.1f}°C – protect plants from cold.',
                'warning'))

        for title, message, severity in alerts:
            cursor.execute(
                """INSERT INTO alerts (user_id, title, message, severity)
                   VALUES (%s, %s, %s, %s)""",
                (user_id, title, message, severity)
            )

        if alerts:
            conn.commit()
