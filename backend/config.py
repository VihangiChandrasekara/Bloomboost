# ============================================================
#  BloomBoost Configuration File
#  backend/config.py
#
#  This file stores all settings for the Flask backend.
#  EDIT THIS FILE to match your XAMPP MySQL setup.
# ============================================================

import os


class Config:
    """
    Main configuration class.
    All settings are read from environment variables first,
    then fall back to the default values below.
    """

    # ─── Database Settings ───────────────────────────────────
    # These match default XAMPP MySQL installation.
    # Change DB_PASSWORD if you set a password in phpMyAdmin.


    DB_HOST     = 'aws-0-us-west-1.pooler.supabase.com'   #host
    DB_PORT     = 6543                                    #port
    DB_USER     = 'postgres.vcckbhxcnjddqfboxhpi'                              #username
    DB_PASSWORD = 'Viha5002#2005'                       # database password
    DB_NAME     = 'postgres'

    # ─── JWT Settings ─────────────────────────────────────────
    # JSON Web Token secret key – used to sign/verify auth tokens.
    # CHANGE this to a long random string in production!
    JWT_SECRET_KEY    = os.environ.get('JWT_SECRET_KEY', 'bloomboost-secret-key-2024')
    JWT_EXPIRY_HOURS  = 24   # Token expires after 24 hours

    # ─── Flask Settings ───────────────────────────────────────
    DEBUG = os.environ.get('DEBUG', 'True') == 'True'
    HOST  = os.environ.get('HOST', '0.0.0.0')   # Listen on all interfaces
    PORT  = int(os.environ.get('PORT', 5000))    # Flask runs on port 8000

    # ─── CORS Settings ────────────────────────────────────────
    # Allows the Flutter web app to call this API.
    # In development, we allow all origins (*).
    CORS_ORIGINS = ['*']


class ProductionConfig(Config):
    """Override settings for production deployment."""
    DEBUG = False
    CORS_ORIGINS = ['http://localhost:8080']  # Restrict in production
