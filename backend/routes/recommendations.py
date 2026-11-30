# ============================================================
#  Recommendations Routes
#  backend/routes/recommendations.py
#
#  Endpoints:
#    GET /api/recommendations  – AI-powered plant recommendations
#    POST /api/recommendations/activity – Log user activity
# ============================================================

import json
from flask import Blueprint, request, jsonify
from models.db import get_db_connection
from models.auth_helper import token_required

recommendations_bp = Blueprint('recommendations', __name__)

# The recommender is passed in from app.py to avoid re-training on each request
_recommender = None

def set_recommender(recommender):
    """Called from app.py to inject the trained recommender instance."""
    global _recommender
    _recommender = recommender


@recommendations_bp.route('/', methods=['GET'])
@token_required
def get_recommendations(current_user):
    """
    Return AI-powered plant recommendations for the logged-in user.
    Requires: Authorization: Bearer <token>

    Query params:
      ?limit=8   – max recommendations to return

    Returns:
        200: { "recommendations": [...], "count": N }
    """
    user_id = current_user['user_id']
    limit   = min(int(request.args.get('limit', 8)), 20)

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            # Get user's zone for environmental matching
            cursor.execute("SELECT zone FROM users WHERE id = %s", (user_id,))
            user = cursor.fetchone()
            user_zone = user['zone'] if user else 'wet'

            # Get latest sensor reading (or use defaults if no IoT device yet)
            cursor.execute(
                """SELECT moisture, humidity, temperature, light
                   FROM sensor_readings WHERE user_id = %s
                   ORDER BY recorded_at DESC LIMIT 1""",
                (user_id,)
            )
            sensor_row = cursor.fetchone()

            # Use real sensor data or default values for recommendation
            sensor = sensor_row if sensor_row else {
                'moisture':    65.0,
                'humidity':    75.0,
                'temperature': 27.0,
                'light':       15000.0,
            }

    finally:
        conn.close()

    # Run the AI recommendation engine
    if _recommender is None:
        return jsonify({'error': 'Recommendation engine not initialized'}), 500

    recs = _recommender.recommend(
        user_id=user_id,
        user_zone=user_zone,
        sensor=sensor,
        limit=limit,
    )

    # Format for Flutter frontend
    formatted = []
    for rec in recs:
        plant = rec['plant']
        tips  = []
        try:
            if plant.get('tips'):
                tips = json.loads(plant['tips'])
        except Exception:
            pass

        formatted.append({
            'plant': {
                'id':             plant['id'],
                'name':           plant['name'],
                'scientific_name': plant.get('scientific_name', ''),
                'category':       plant.get('category', 'Other'),
                'zone':           plant.get('zone', ''),
                'image_url':      plant.get('image_url', ''),
                'moisture':       f"{int(plant.get('moisture_min',50))}-{int(plant.get('moisture_max',80))}%",
                'humidity':       f"{int(plant.get('humidity_min',60))}-{int(plant.get('humidity_max',85))}%",
                'temperature':    f"{plant.get('temp_min',20)}-{plant.get('temp_max',30)}°C",
                'sunlight':       plant.get('sunlight', 'Partial'),
                'match_score':    plant.get('match_score', 80),
                'tips':           tips,
                'is_custom':      False,
            },
            'score':       rec['score'],       # 0.0–1.0 combined AI score
            'rule_score':  rec['rule_score'],  # Environmental match component
            'sim_score':   rec['sim_score'],   # Content similarity component
            'pref_score':  rec['pref_score'],  # User preference component
            'reason':      rec['reason'],      # Human-readable reason text
        })

    return jsonify({
        'recommendations': formatted,
        'count':           len(formatted),
        'sensor_used':     sensor,   # Let frontend show what sensor data was used
        'user_zone':       user_zone,
    }), 200


@recommendations_bp.route('/activity', methods=['POST'])
@token_required
def log_activity(current_user):
    """
    Log a user's interaction with a plant (view/search/add/remove).
    This data is used to improve recommendation personalization.
    Requires: Authorization: Bearer <token>

    Expected JSON body:
    {
        "plant_id": 1,
        "action": "view"    // "view" | "add" | "search" | "remove"
    }
    """
    user_id  = current_user['user_id']
    data     = request.get_json()
    plant_id = data.get('plant_id')
    action   = data.get('action', 'view')

    if not plant_id:
        return jsonify({'error': 'plant_id is required'}), 400

    valid_actions = ['view', 'add', 'search', 'remove']
    if action not in valid_actions:
        return jsonify({'error': f'action must be one of {valid_actions}'}), 400

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                "INSERT INTO user_activity (user_id, plant_id, action) VALUES (%s, %s, %s)",
                (user_id, plant_id, action)
            )
            conn.commit()
            return jsonify({'message': 'Activity logged'}), 201
    finally:
        conn.close()
