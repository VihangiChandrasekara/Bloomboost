# ============================================================
#  BloomBoost Database Connection Helper
#  backend/models/db.py
#
#  This module provides a helper function get_db_connection()
#  that returns a connected MySQL connection using PyMySQL.
#  Every API route calls this to talk to the database.
# ============================================================

import psycopg2
import psycopg2.extras
import sys
import os

# Add the parent directory to path so we can import config
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from config import Config


def get_db_connection():
    try:
        connection = psycopg2.connect(
            host     = Config.DB_HOST,
            port     = Config.DB_PORT,
            user     = Config.DB_USER,
            password = Config.DB_PASSWORD,
            dbname   = Config.DB_NAME,
            cursor_factory = psycopg2.extras.RealDictCursor # Makes results behave like dictionaries
        )
        connection.autocommit = True
        return connection
    except psycopg2.Error as e:
        print(f"\n❌ Database Connection Error: {e}")
        raise



def execute_query(sql, params=None, fetchone=False, fetchall=False):
    """
    Convenience helper to run a SQL query and return results.

    Args:
        sql (str):      The SQL query string (use %s for parameters).
        params (tuple): Parameters to safely inject into the query.
        fetchone (bool): Return only the first result row.
        fetchall (bool): Return all result rows.

    Returns:
        dict | list | None: Query result depending on fetch mode.
    """
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(sql, params or ())
            if fetchone:
                return cursor.fetchone()
            if fetchall:
                return cursor.fetchall()
            conn.commit()
            return cursor.lastrowid  # For INSERT queries
    finally:
        conn.close()
