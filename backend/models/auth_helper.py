# ============================================================
#  Auth Middleware Helper
#  backend/models/auth_helper.py
#
#  JWT token creation and verification helpers.
#  Used by auth routes to issue tokens, and by protected
#  routes to verify the user is logged in.
# ============================================================

import jwt
import bcrypt
from datetime import datetime, timedelta
from functools import wraps
from flask import request, jsonify
import sys, os

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from config import Config


# ─────────────────────────────────────────────────
# PASSWORD HASHING
# ─────────────────────────────────────────────────

def hash_password(plain_password: str) -> str:
    """
    Hash a plain-text password using bcrypt.
    The result is stored in the database — NEVER store plain passwords!

    Args:
        plain_password (str): The user's raw password.

    Returns:
        str: Bcrypt hash string.
    """
    return bcrypt.hashpw(
        plain_password.encode('utf-8'),
        bcrypt.gensalt()
    ).decode('utf-8')


def check_password(plain_password: str, hashed: str) -> bool:
    """
    Verify a plain password against a stored bcrypt hash.

    Args:
        plain_password (str): Password entered by user.
        hashed (str): Stored hash from database.

    Returns:
        bool: True if password matches.
    """
    return bcrypt.checkpw(
        plain_password.encode('utf-8'),
        hashed.encode('utf-8')
    )


# ─────────────────────────────────────────────────
# JWT TOKEN MANAGEMENT
# ─────────────────────────────────────────────────

def generate_token(user_id: int, email: str) -> str:
    """
    Create a signed JWT token for an authenticated user.
    The token embeds the user's ID and expires after JWT_EXPIRY_HOURS.

    Args:
        user_id (int): The user's database ID.
        email (str):   The user's email address.

    Returns:
        str: Encoded JWT token string.
    """
    payload = {
        'user_id':  user_id,
        'email':    email,
        'exp':      datetime.utcnow() + timedelta(hours=Config.JWT_EXPIRY_HOURS),
        'iat':      datetime.utcnow(),
    }
    return jwt.encode(payload, Config.JWT_SECRET_KEY, algorithm='HS256')


def decode_token(token: str) -> dict:
    """
    Decode and verify a JWT token.

    Args:
        token (str): The JWT token from the Authorization header.

    Returns:
        dict: Payload containing user_id, email, exp.

    Raises:
        jwt.ExpiredSignatureError: If token has expired.
        jwt.InvalidTokenError:     If token is invalid/tampered.
    """
    return jwt.decode(token, Config.JWT_SECRET_KEY, algorithms=['HS256'])


# ─────────────────────────────────────────────────
# ROUTE PROTECTION DECORATOR
# ─────────────────────────────────────────────────

def token_required(f):
    """
    Decorator to protect API routes that require authentication.

    Usage:
        @app.route('/api/garden')
        @token_required
        def get_garden(current_user):
            # current_user is the decoded token payload
            return jsonify(current_user)

    The Flutter app must send:
        Authorization: Bearer <token>
    in the request headers.
    """
    @wraps(f)
    def decorated(*args, **kwargs):
        # Extract token from Authorization header
        auth_header = request.headers.get('Authorization', '')

        if not auth_header.startswith('Bearer '):
            return jsonify({'error': 'Authorization token missing'}), 401

        token = auth_header.split(' ')[1]

        try:
            # Decode and validate the token
            payload = decode_token(token)
            return f(payload, *args, **kwargs)

        except jwt.ExpiredSignatureError:
            return jsonify({'error': 'Token expired. Please log in again.'}), 401
        except jwt.InvalidTokenError:
            return jsonify({'error': 'Invalid token.'}), 401

    return decorated
