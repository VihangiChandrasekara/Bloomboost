# ============================================================
#  Garden Routes
#  backend/routes/garden.py
#
#  Manages a user's personal garden (their collection of plants).
#
#  Endpoints:
#    GET    /api/garden           – List all plants in user's garden
#    POST   /api/garden           – Add a plant to user's garden
#    DELETE /api/garden/<id>      – Remove a plant from garden
#    GET    /api/garden/<id>/health – AI health prediction for a plant
# ============================================================

import json
from datetime import datetime
from flask import Blueprint, request, jsonify
from models.db import get_db_connection
from models.auth_helper import token_required

garden_bp = Blueprint('garden', __name__)


def _compute_health(sensor: dict, plant: dict) -> dict:
    """
    Rule-based AI health prediction engine.

    Compares current sensor readings against the plant's
    ideal growing conditions and returns a health prediction.

    Args:
        sensor (dict): Latest sensor reading {moisture, humidity, temperature, light}
        plant  (dict): Plant data with ideal ranges

    Returns:
        dict: { status, confidence, label, advice, issues }
    """
    score  = 100.0
    issues = []

    # Check soil moisture
    if sensor['moisture'] < plant['moisture_min']:
        score -= 30
        issues.append(f"Soil moisture too low ({sensor['moisture']:.1f}% < {plant['moisture_min']}%)")
    elif sensor['moisture'] > plant['moisture_max']:
        score -= 15
        issues.append(f"Soil moisture too high ({sensor['moisture']:.1f}% > {plant['moisture_max']}%)")

    # Check humidity
    if sensor['humidity'] < plant['humidity_min']:
        score -= 25
        issues.append(f"Humidity too low ({sensor['humidity']:.1f}% < {plant['humidity_min']}%)")
    elif sensor['humidity'] > plant['humidity_max']:
        score -= 15
        issues.append(f"Humidity too high ({sensor['humidity']:.1f}% > {plant['humidity_max']}%)")

    # Check temperature
    if sensor['temperature'] < plant['temp_min']:
        score -= 25
        issues.append(f"Temperature too low ({sensor['temperature']:.1f}°C < {plant['temp_min']}°C)")
    elif sensor['temperature'] > plant['temp_max']:
        score -= 25
        issues.append(f"Temperature too high ({sensor['temperature']:.1f}°C > {plant['temp_max']}°C)")

    # Check sunlight for full-sun plants
    if plant.get('sunlight') == 'Full Sun' and sensor.get('light', 0) < 5000:
        score -= 15
        issues.append("Insufficient sunlight exposure (< 5000 lux)")

    score = max(0.0, min(100.0, score))

    # Map score to health status
    if score >= 75:
        return {
            'status':     'healthy',
            'confidence': round(0.75 + (score / 100) * 0.20, 2),
            'label':      'Healthy',
            'advice':     'Plant conditions are optimal. Keep up the good work!',
            'issues':     issues,
        }
    elif score >= 45:
        return {
            'status':     'warning',
            'confidence': round(0.60 + (score / 100) * 0.20, 2),
            'label':      'Needs Attention',
            'advice':     'Some conditions are outside optimal range. Review the issues below.',
            'issues':     issues,
        }
    else:
        return {
            'status':     'risk',
            'confidence': round(0.50 + (score / 100) * 0.20, 2),
            'label':      'At Risk',
            'advice':     'Multiple stress factors detected. Immediate action recommended.',
            'issues':     issues,
        }


# ─────────────────────────────────────────────────
# GET /api/garden  (Protected)
# ─────────────────────────────────────────────────
@garden_bp.route('/', methods=['GET'])
@token_required
def get_garden(current_user):
    """
    Return all plants in the logged-in user's garden.
    Requires: Authorization: Bearer <token>

    Returns:
        200: { "garden": [...], "count": N }
    """
    user_id = current_user['user_id']

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            # Join garden_plants with the plants table to get full plant info
            cursor.execute(
                """SELECT
                       gp.id            AS garden_id,
                       gp.nickname,
                       gp.location,
                       gp.added_date,
                       gp.health_status,
                       p.id             AS plant_id,
                       p.name,
                       p.scientific_name,
                       p.category,
                       p.zone,
                       p.image_url,
                       p.moisture_min, p.moisture_max,
                       p.humidity_min,  p.humidity_max,
                       p.temp_min,      p.temp_max,
                       p.sunlight,
                       p.match_score,
                       p.tips,
                       p.is_custom
                   FROM garden_plants gp
                   JOIN plants p ON gp.plant_id = p.id
                   WHERE gp.user_id = %s
                   ORDER BY gp.added_date DESC""",
                (user_id,)
            )
            rows = cursor.fetchall()

            garden = []
            for row in rows:
                tips = []
                try:
                    if row['tips']:
                        tips = json.loads(row['tips'])
                except Exception:
                    pass

                garden.append({
                    'garden_id':   row['garden_id'],
                    'nickname':    row['nickname'],
                    'location':    row['location'],
                    'added_date':  str(row['added_date']),
                    'health_status': row['health_status'],
                    'plant': {
                        'id':             row['plant_id'],
                        'name':           row['name'],
                        'scientific_name': row['scientific_name'],
                        'category':       row['category'],
                        'zone':           row['zone'],
                        'image_url':      row['image_url'],
                        'moisture':       f"{int(row['moisture_min'])}-{int(row['moisture_max'])}%",
                        'humidity':       f"{int(row['humidity_min'])}-{int(row['humidity_max'])}%",
                        'temperature':    f"{row['temp_min']}-{row['temp_max']}°C",
                        'sunlight':       row['sunlight'],
                        'match_score':    row['match_score'],
                        'tips':           tips,
                        'is_custom':      bool(row['is_custom']),
                        'moisture_min':   row['moisture_min'],
                        'moisture_max':   row['moisture_max'],
                        'humidity_min':   row['humidity_min'],
                        'humidity_max':   row['humidity_max'],
                        'temp_min':       row['temp_min'],
                        'temp_max':       row['temp_max'],
                    }
                })

            return jsonify({'garden': garden, 'count': len(garden)}), 200

    finally:
        conn.close()


# ─────────────────────────────────────────────────
# POST /api/garden  (Protected)
# ─────────────────────────────────────────────────
@garden_bp.route('/', methods=['POST'])
@token_required
def add_to_garden(current_user):
    """
    Add a plant to the user's garden.
    Requires: Authorization: Bearer <token>

    Expected JSON body:
    {
        "plant_id": 1,
        "nickname": "My Gotukola",
        "location": "Front Garden"
    }

    Returns:
        201: { "message": "...", "garden_id": N }
        409: { "error": "Already in garden" }
    """
    user_id = current_user['user_id']
    data    = request.get_json()

    plant_id = data.get('plant_id')
    if not plant_id:
        return jsonify({'error': 'plant_id is required'}), 400

    nickname = data.get('nickname', '')
    location = data.get('location', 'Front Garden')

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            # Check if plant is already in user's garden
            cursor.execute(
                "SELECT id FROM garden_plants WHERE user_id = %s AND plant_id = %s",
                (user_id, plant_id)
            )
            if cursor.fetchone():
                return jsonify({'error': 'Plant already in your garden'}), 409

            # Verify plant exists
            cursor.execute("SELECT name FROM plants WHERE id = %s", (plant_id,))
            plant = cursor.fetchone()
            if not plant:
                return jsonify({'error': 'Plant not found'}), 404

            # Add to garden
            cursor.execute(
                """INSERT INTO garden_plants (user_id, plant_id, nickname, location)
                   VALUES (%s, %s, %s, %s)""",
                (user_id, plant_id, nickname or plant['name'], location)
            )
            conn.commit()
            garden_id = cursor.lastrowid

            # Log user activity for AI recommendation learning
            cursor.execute(
                "INSERT INTO user_activity (user_id, plant_id, action) VALUES (%s, %s, 'add')",
                (user_id, plant_id)
            )
            conn.commit()

            return jsonify({
                'message':   f'{plant["name"]} added to your garden!',
                'garden_id': garden_id
            }), 201

    finally:
        conn.close()


# ─────────────────────────────────────────────────
# DELETE /api/garden/<garden_id>  (Protected)
# ─────────────────────────────────────────────────
@garden_bp.route('/<int:garden_id>', methods=['DELETE'])
@token_required
def remove_from_garden(current_user, garden_id):
    """
    Remove a plant from the user's garden.
    Requires: Authorization: Bearer <token>

    Returns:
        200: { "message": "Plant removed" }
        404: { "error": "Not found" }
    """
    user_id = current_user['user_id']

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                "SELECT id FROM garden_plants WHERE id = %s AND user_id = %s",
                (garden_id, user_id)
            )
            if not cursor.fetchone():
                return jsonify({'error': 'Garden entry not found'}), 404

            cursor.execute("DELETE FROM garden_plants WHERE id = %s", (garden_id,))
            conn.commit()
            return jsonify({'message': 'Plant removed from garden'}), 200

    finally:
        conn.close()


# ─────────────────────────────────────────────────
# GET /api/garden/<garden_id>/health  (Protected)
# ─────────────────────────────────────────────────
@garden_bp.route('/<int:garden_id>/health', methods=['GET'])
@token_required
def get_health_prediction(current_user, garden_id):
    """
    Get an AI health prediction for a specific garden plant,
    based on the latest sensor reading for this user.
    Requires: Authorization: Bearer <token>

    Returns:
        200: { "prediction": { status, confidence, label, advice, issues } }
    """
    user_id = current_user['user_id']

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            # Get the garden plant + its ideal conditions
            cursor.execute(
                """SELECT p.* FROM garden_plants gp
                   JOIN plants p ON gp.plant_id = p.id
                   WHERE gp.id = %s AND gp.user_id = %s""",
                (garden_id, user_id)
            )
            plant = cursor.fetchone()

            if not plant:
                return jsonify({'error': 'Garden plant not found'}), 404

            # Get the most recent sensor reading for this user
            cursor.execute(
                """SELECT moisture, humidity, temperature, light
                   FROM sensor_readings
                   WHERE user_id = %s
                   ORDER BY recorded_at DESC LIMIT 1""",
                (user_id,)
            )
            sensor = cursor.fetchone()

            if not sensor:
                # No sensor data yet – return default healthy
                return jsonify({
                    'prediction': {
                        'status':     'healthy',
                        'confidence': 0.70,
                        'label':      'No Sensor Data',
                        'advice':     'Connect your IoT sensor to get real predictions.',
                        'issues':     [],
                    }
                }), 200

            # Compute AI health prediction
            prediction = _compute_health(sensor, plant)

            # Update the garden plant's health status in DB
            cursor.execute(
                "UPDATE garden_plants SET health_status = %s WHERE id = %s",
                (prediction['status'], garden_id)
            )
            conn.commit()

            return jsonify({'prediction': prediction}), 200

    finally:
        conn.close()
