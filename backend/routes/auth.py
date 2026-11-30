# ============================================================
#  Auth Routes
#  backend/routes/auth.py
#
#  Handles user registration, login, and profile operations.
#
#  Endpoints:
#    POST /api/auth/register  – Create new account
#    POST /api/auth/login     – Login and get JWT token
#    GET  /api/auth/profile   – Get logged-in user's profile
#    PUT  /api/auth/profile   – Update user profile
# ============================================================

from flask import Blueprint, request, jsonify
from models.db import get_db_connection
from models.auth_helper import hash_password, check_password, generate_token, token_required

# Create a Blueprint (sub-application) for auth routes
auth_bp = Blueprint('auth', __name__)


def determine_zone_from_location(loc_str):
    if not loc_str:
        return 'wet'
    l = loc_str.lower().strip()
    
    # Wet zone districts / areas
    wet_keywords = [
        'colombo', 'gampaha', 'kalutara', 'kandy', 'nuwara eliya', 'galle',
        'matara', 'ratnapura', 'kegalle', 'wet'
    ]
    for w in wet_keywords:
        if w in l:
            return 'wet'
            
    # Intermediate zone districts / areas
    intermediate_keywords = [
        'kurunegala', 'badulla', 'matale', 'intermediate'
    ]
    for w in intermediate_keywords:
        if w in l:
            return 'intermediate'
            
    # Dry zone districts / areas
    dry_keywords = [
        'jaffna', 'kilinochchi', 'mannar', 'mullaitivu', 'vavuniya', 'puttalam',
        'anuradhapura', 'polonnaruwa', 'trincomalee', 'batticaloa', 'ampara',
        'hambantota', 'moneragala', 'dry'
    ]
    for w in dry_keywords:
        if w in l:
            return 'dry'
            
    return 'wet'

# ─────────────────────────────────────────────────
# POST /api/auth/register
# ─────────────────────────────────────────────────
@auth_bp.route('/register', methods=['POST'])
def register():
    """
    Register a new user account.

    Expected JSON body:
    {
        "name":     "Vihangi Chandrasekara",
        "email":    "vihangi@gmail.com",
        "password": "mypassword",
        "location": "Kurunegala"
    }

    Returns:
        201: { "message": "...", "token": "...", "user": {...} }
        400: { "error": "..." } if validation fails
        409: { "error": "Email already registered" }
    """
    data = request.get_json()

    # Validate required fields
    required = ['name', 'email', 'password']
    for field in required:
        if not data.get(field):
            return jsonify({'error': f'Field "{field}" is required'}), 400

    email    = data['email'].lower().strip()
    name     = data['name'].strip()
    password = data['password']
    location = data.get('location', 'Sri Lanka')
    
    # Automatically determine climate zone from district/location if not provided
    zone     = data.get('zone')
    if not zone or zone not in ['wet', 'dry', 'intermediate']:
        zone = determine_zone_from_location(location)

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            # Check if email already exists
            cursor.execute("SELECT id FROM users WHERE email = %s", (email,))
            if cursor.fetchone():
                return jsonify({'error': 'Email already registered. Please log in.'}), 409

            # Hash the password before storing
            hashed = hash_password(password)

            # Insert new user into database
            cursor.execute(
                """INSERT INTO users (name, email, password, location, zone)
                   VALUES (%s, %s, %s, %s, %s)""",
                (name, email, hashed, location, zone)
            )
            conn.commit()
            user_id = cursor.lastrowid

            # Generate a JWT token for immediate login after registration
            token = generate_token(user_id, email)

            return jsonify({
                'message': f'Welcome to BloomBoost, {name}!',
                'token':   token,
                'user': {
                    'id':       user_id,
                    'name':     name,
                    'email':    email,
                    'location': location,
                    'zone':     zone,
                }
            }), 201

    finally:
        conn.close()


# ─────────────────────────────────────────────────
# POST /api/auth/login
# ─────────────────────────────────────────────────
@auth_bp.route('/login', methods=['POST'])
def login():
    """
    Authenticate a user and return a JWT token.

    Expected JSON body:
    {
        "email":    "vihangi@gmail.com",
        "password": "mypassword"
    }

    Returns:
        200: { "token": "...", "user": {...} }
        401: { "error": "Invalid email or password" }
    """
    data = request.get_json()

    email    = data.get('email', '').lower().strip()
    password = data.get('password', '')

    if not email or not password:
        return jsonify({'error': 'Email and password are required'}), 400

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            # Look up user by email
            cursor.execute(
                "SELECT id, name, email, password, location, zone FROM users WHERE email = %s",
                (email,)
            )
            user = cursor.fetchone()

            # Verify password against stored hash
            if not user or not check_password(password, user['password']):
                return jsonify({'error': 'Invalid email or password'}), 401

            # Generate JWT token
            token = generate_token(user['id'], user['email'])

            return jsonify({
                'token': token,
                'user': {
                    'id':       user['id'],
                    'name':     user['name'],
                    'email':    user['email'],
                    'location': user['location'],
                    'zone':     user['zone'],
                }
            }), 200

    finally:
        conn.close()


# ─────────────────────────────────────────────────
# GET /api/auth/profile  (Protected – requires token)
# ─────────────────────────────────────────────────
@auth_bp.route('/profile', methods=['GET'])
@token_required
def get_profile(current_user):
    """
    Get the currently logged-in user's profile.
    Requires: Authorization: Bearer <token>

    Returns:
        200: { "user": {...} }
    """
    user_id = current_user['user_id']

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                "SELECT id, name, email, location, zone, created_at FROM users WHERE id = %s",
                (user_id,)
            )
            user = cursor.fetchone()

            if not user:
                return jsonify({'error': 'User not found'}), 404

            return jsonify({'user': user}), 200

    finally:
        conn.close()


# ─────────────────────────────────────────────────
# PUT /api/auth/profile  (Protected – requires token)
# ─────────────────────────────────────────────────
@auth_bp.route('/profile', methods=['PUT'])
@token_required
def update_profile(current_user):
    """
    Update the logged-in user's profile information.
    Requires: Authorization: Bearer <token>

    Expected JSON body (all fields optional):
    {
        "name":     "New Name",
        "location": "Colombo",
        "zone":     "intermediate"
    }

    Returns:
        200: { "message": "Profile updated", "user": {...} }
    """
    user_id = current_user['user_id']
    data    = request.get_json()

    # Only update fields that were provided
    updates = {}
    if 'name'     in data: updates['name']     = data['name']
    if 'location' in data: updates['location'] = data['location']
    if 'zone'     in data: updates['zone']     = data['zone']

    if not updates:
        return jsonify({'error': 'No fields to update'}), 400

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            # Build the SET clause dynamically
            set_clause = ', '.join([f"{k} = %s" for k in updates])
            values     = list(updates.values()) + [user_id]

            cursor.execute(
                f"UPDATE users SET {set_clause} WHERE id = %s",
                values
            )
            conn.commit()

            # Return updated user
            cursor.execute(
                "SELECT id, name, email, location, zone FROM users WHERE id = %s",
                (user_id,)
            )
            return jsonify({'message': 'Profile updated', 'user': cursor.fetchone()}), 200

    finally:
        conn.close()


# ─────────────────────────────────────────────────
# POST /api/auth/reset-password
# ─────────────────────────────────────────────────
@auth_bp.route('/reset-password', methods=['POST'])
def reset_password():
    """
    Reset a user's password using their registered email.

    Expected JSON body:
    {
        "email":        "vihangi@gmail.com",
        "new_password": "newpassword123"
    }

    Returns:
        200: { "message": "Password reset successfully" }
        400: { "error": "..." }
        404: { "error": "No account found with this email" }
    """
    data = request.get_json()

    email        = data.get('email', '').lower().strip()
    new_password = data.get('new_password', '')

    if not email or not new_password:
        return jsonify({'error': 'Email and new password are required'}), 400

    if len(new_password) < 8:
        return jsonify({'error': 'New password must be at least 8 characters'}), 400

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("SELECT id FROM users WHERE email = %s", (email,))
            user = cursor.fetchone()

            if not user:
                return jsonify({'error': 'No account found with this email address.'}), 404

            hashed = hash_password(new_password)
            cursor.execute(
                "UPDATE users SET password = %s WHERE id = %s",
                (hashed, user['id'])
            )
            conn.commit()

            return jsonify({'message': 'Password has been reset successfully. You can now log in.'}), 200

    finally:
        conn.close()

