# ============================================================
#  Plants Routes
#  backend/routes/plants.py
#
#  Manages the plant catalog (system + custom plants).
#
#  Endpoints:
#    GET    /api/plants           – List all plants (with filters)
#    GET    /api/plants/<id>      – Get a single plant's details
#    POST   /api/plants           – Add a custom plant (auth required)
#    DELETE /api/plants/<id>      – Delete a custom plant (owner only)
# ============================================================

import json
from flask import Blueprint, request, jsonify
from models.db import get_db_connection
from models.auth_helper import token_required

plants_bp = Blueprint('plants', __name__)


def _format_plant(row: dict) -> dict:
    """
    Helper: convert a raw database plant row into the format
    the Flutter app expects (matching the Plant Dart model).

    Converts:
      - tips: JSON string → Python list
      - moisture_min/max → "60-80%" string
    """
    if row is None:
        return None

    # Parse tips from JSON string stored in DB
    tips = []
    if row.get('tips'):
        try:
            tips = json.loads(row['tips'])
        except (json.JSONDecodeError, TypeError):
            tips = [row['tips']]

    # Parse diseases from JSON string stored in DB
    diseases = []
    if row.get('diseases'):
        try:
            diseases = json.loads(row['diseases'])
        except (json.JSONDecodeError, TypeError):
            diseases = [row['diseases']]

    return {
        'id':               row['id'],
        'name':             row['name'],
        'scientific_name':  row.get('scientific_name', ''),
        'category':         row.get('category', 'Other'),
        'zone':             row.get('zone', 'wet'),
        'image_url':        row.get('image_url', ''),
        'moisture':         f"{int(row.get('moisture_min', 50))}-{int(row.get('moisture_max', 80))}%",
        'humidity':         f"{int(row.get('humidity_min', 60))}-{int(row.get('humidity_max', 85))}%",
        'temperature':      f"{row.get('temp_min', 20)}-{row.get('temp_max', 30)}°C",
        'sunlight':         row.get('sunlight', 'Partial'),
        'match_score':      row.get('match_score', 80),
        'tips':             tips,
        'diseases':         diseases,
        'is_custom':        bool(row.get('is_custom', False)),
        'moisture_min':     row.get('moisture_min', 50),
        'moisture_max':     row.get('moisture_max', 80),
        'humidity_min':     row.get('humidity_min', 60),
        'humidity_max':     row.get('humidity_max', 85),
        'temp_min':         row.get('temp_min', 20),
        'temp_max':         row.get('temp_max', 30),
    }


# ─────────────────────────────────────────────────
# GET /api/plants
# ─────────────────────────────────────────────────
@plants_bp.route('/', methods=['GET'])
def get_plants():
    """
    Return all plants. Supports optional filters:
      ?zone=wet          – filter by climate zone
      ?category=Herb     – filter by plant category
      ?search=gotukola   – search by name

    Returns:
        200: { "plants": [...], "count": N }
    """
    zone     = request.args.get('zone')
    category = request.args.get('category')
    search   = request.args.get('search')

    # Base SQL – only fetch non-custom (system) plants by default
    sql    = "SELECT * FROM plants WHERE (is_custom = 0 OR is_custom IS NULL)"
    params = []

    # Apply optional filters
    if zone:
        sql    += " AND zone LIKE %s"
        params.append(f'%{zone}%')

    if category:
        sql    += " AND category = %s"
        params.append(category)

    if search:
        sql    += " AND (name LIKE %s OR scientific_name LIKE %s)"
        params += [f'%{search}%', f'%{search}%']

    sql += " ORDER BY match_score DESC"

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(sql, params)
            rows   = cursor.fetchall()
            plants = [_format_plant(r) for r in rows]

            return jsonify({'plants': plants, 'count': len(plants)}), 200
    finally:
        conn.close()


# ─────────────────────────────────────────────────
# GET /api/plants/<id>
# ─────────────────────────────────────────────────
@plants_bp.route('/<int:plant_id>', methods=['GET'])
def get_plant(plant_id):
    """
    Return a single plant's full details by ID.

    Returns:
        200: { "plant": {...} }
        404: { "error": "Plant not found" }
    """
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("SELECT * FROM plants WHERE id = %s", (plant_id,))
            row = cursor.fetchone()

            if not row:
                return jsonify({'error': 'Plant not found'}), 404

            return jsonify({'plant': _format_plant(row)}), 200
    finally:
        conn.close()


# ─────────────────────────────────────────────────
# POST /api/plants  (Protected – requires auth token)
# ─────────────────────────────────────────────────
@plants_bp.route('/', methods=['POST'])
@token_required
def add_custom_plant(current_user):
    """
    Add a custom plant created by the logged-in user.
    Requires: Authorization: Bearer <token>

    Expected JSON body:
    {
        "name":     "My Plant",
        "image_url": "data:image/png;base64,...",
        "category": "Other",
        "zone":     "wet"
    }

    Returns:
        201: { "message": "...", "plant": {...} }
    """
    user_id = current_user['user_id']
    data    = request.get_json()

    name = data.get('name', '').strip()
    if not name:
        return jsonify({'error': 'Plant name is required'}), 400

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                """INSERT INTO plants
                   (name, scientific_name, category, zone, image_url,
                    moisture_min, moisture_max, humidity_min, humidity_max,
                    temp_min, temp_max, sunlight, match_score, tips, is_custom, created_by)
                   VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s)""",
                (
                    name,
                    data.get('scientific_name', 'Custom Plant'),
                    data.get('category', 'Other'),
                    data.get('zone', 'wet,dry,intermediate'),
                    data.get('image_url', ''),
                    data.get('moisture_min', 60),
                    data.get('moisture_max', 80),
                    data.get('humidity_min', 70),
                    data.get('humidity_max', 90),
                    data.get('temp_min', 22),
                    data.get('temp_max', 28),
                    data.get('sunlight', 'Partial'),
                    95,   # Custom plants get 95% match by default
                    json.dumps(data.get('tips', ['Keep in well-drained soil.'])),
                    True,
                    user_id,
                )
            )
            conn.commit()
            new_id = cursor.lastrowid

            # Return the newly created plant
            cursor.execute("SELECT * FROM plants WHERE id = %s", (new_id,))
            return jsonify({
                'message': f'{name} added successfully!',
                'plant':   _format_plant(cursor.fetchone())
            }), 201

    finally:
        conn.close()


# ─────────────────────────────────────────────────
# DELETE /api/plants/<id>  (Protected – owner only)
# ─────────────────────────────────────────────────
@plants_bp.route('/<int:plant_id>', methods=['DELETE'])
@token_required
def delete_custom_plant(current_user, plant_id):
    """
    Delete a custom plant (only the creator can delete it).
    Requires: Authorization: Bearer <token>

    Returns:
        200: { "message": "Plant deleted" }
        403: { "error": "Not authorized" }
        404: { "error": "Plant not found" }
    """
    user_id = current_user['user_id']

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                "SELECT id, created_by, is_custom FROM plants WHERE id = %s",
                (plant_id,)
            )
            plant = cursor.fetchone()

            if not plant:
                return jsonify({'error': 'Plant not found'}), 404

            if not plant['is_custom'] or plant['created_by'] != user_id:
                return jsonify({'error': 'Not authorized to delete this plant'}), 403

            cursor.execute("DELETE FROM plants WHERE id = %s", (plant_id,))
            conn.commit()
            return jsonify({'message': 'Plant deleted successfully'}), 200

    finally:
        conn.close()
