# ============================================================
#  Alerts Routes
#  backend/routes/alerts.py
#
#  Endpoints:
#    GET    /api/alerts          – Get all alerts for user
#    PUT    /api/alerts/<id>/read – Mark alert as read
#    DELETE /api/alerts/<id>     – Delete an alert
# ============================================================

from flask import Blueprint, jsonify, request
from models.db import get_db_connection
from models.auth_helper import token_required

alerts_bp = Blueprint('alerts', __name__)


@alerts_bp.route('/', methods=['GET'])
@token_required
def get_alerts(current_user):
    """
    Return all alerts for the logged-in user, newest first.
    Optionally filter to unread only: ?unread=true

    Returns:
        200: { "alerts": [...], "count": N, "unread_count": N }
    """
    user_id    = current_user['user_id']
    unread_only = request.args.get('unread', 'false').lower() == 'true'

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            sql = "SELECT * FROM alerts WHERE user_id = %s"
            if unread_only:
                sql += " AND is_read = 0"
            sql += " ORDER BY created_at DESC LIMIT 50"

            cursor.execute(sql, (user_id,))
            rows = cursor.fetchall()

            # Convert datetimes to strings
            for row in rows:
                row['created_at'] = str(row['created_at'])

            # Count unread
            cursor.execute(
                "SELECT COUNT(*) AS cnt FROM alerts WHERE user_id = %s AND is_read = 0",
                (user_id,)
            )
            unread_count = cursor.fetchone()['cnt']

            return jsonify({
                'alerts':       rows,
                'count':        len(rows),
                'unread_count': unread_count,
            }), 200

    finally:
        conn.close()


@alerts_bp.route('/<int:alert_id>/read', methods=['PUT'])
@token_required
def mark_read(current_user, alert_id):
    """Mark a single alert as read."""
    user_id = current_user['user_id']

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                "UPDATE alerts SET is_read = 1 WHERE id = %s AND user_id = %s",
                (alert_id, user_id)
            )
            conn.commit()
            return jsonify({'message': 'Alert marked as read'}), 200
    finally:
        conn.close()


@alerts_bp.route('/<int:alert_id>', methods=['DELETE'])
@token_required
def delete_alert(current_user, alert_id):
    """Delete an alert."""
    user_id = current_user['user_id']

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                "DELETE FROM alerts WHERE id = %s AND user_id = %s",
                (alert_id, user_id)
            )
            conn.commit()
            return jsonify({'message': 'Alert deleted'}), 200
    finally:
        conn.close()
