# ============================================================
#  BloomBoost Flask Application Entry Point
#  backend/app.py
#
#  HOW TO RUN:
#    1. Open a terminal/Command Prompt
#    2. cd to this backend folder:
#       cd "C:\...\bloomboost\backend"
#    3. Install dependencies:
#       pip install -r requirements.txt
#    4. Make sure XAMPP MySQL is running
#    5. Run the server:
#       python app.py
#    6. API is now available at: http://localhost:5000
# ============================================================

from flask import Flask, jsonify
from flask_cors import CORS
import sys, os

# Add current directory to path for imports
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

# Built-in zero-dependency .env loader
_env_file = os.path.join(os.path.dirname(os.path.abspath(__file__)), '.env')
if os.path.exists(_env_file):
    with open(_env_file, 'r', encoding='utf-8') as _f:
        for _line in _f:
            _line = _line.strip()
            if _line and not _line.startswith('#') and '=' in _line:
                _k, _v = _line.split('=', 1)
                _k, _v = _k.strip(), _v.strip().strip('"\'')
                if _k and _k not in os.environ:
                    os.environ[_k] = _v

from config import Config

# ── Import route blueprints ───────────────────────────────────
from routes.auth            import auth_bp
from routes.plants          import plants_bp
from routes.garden          import garden_bp
from routes.sensors         import sensors_bp
from routes.alerts          import alerts_bp
from routes.recommendations import recommendations_bp, set_recommender
from routes.chatbot         import chatbot_bp          # ← AI Chatbot

# ── Import and initialize AI engine ──────────────────────────
from ai.recommender import PlantRecommender


def create_app():
    """
    Flask application factory.
    Creates and configures the Flask app, registers all blueprints,
    and initializes the AI recommendation engine.
    """
    app = Flask(__name__)

    # ─── Enable CORS ──────────────────────────────────────────
    # This allows the Flutter web app (localhost:8080, random ports, etc.)
    # to call this API from the browser without CORS errors.
    CORS(app, resources={r"/*": {"origins": "*"}}, supports_credentials=True)

    # ─── Register all route blueprints ────────────────────────
    # Each blueprint handles a group of related API endpoints.
    # The url_prefix adds /api/auth, /api/plants, etc. to routes.
    app.register_blueprint(auth_bp,            url_prefix='/api/auth')
    app.register_blueprint(plants_bp,          url_prefix='/api/plants')
    app.register_blueprint(garden_bp,          url_prefix='/api/garden')
    app.register_blueprint(sensors_bp,         url_prefix='/api/sensors')
    app.register_blueprint(alerts_bp,          url_prefix='/api/alerts')
    app.register_blueprint(recommendations_bp, url_prefix='/api/recommendations')
    app.register_blueprint(chatbot_bp,         url_prefix='/api')  # → /api/chat

    # ─── Health check endpoint ────────────────────────────────
    # Visit http://localhost:5000/api/health to verify the server is running
    @app.route('/api/health', methods=['GET'])
    def health_check():
        return jsonify({
            'status':  'ok',
            'message': 'BloomBoost API is running',
            'version': '1.0.0',
        }), 200

    # ─── Error handlers ───────────────────────────────────────
    @app.errorhandler(404)
    def not_found(e):
        return jsonify({'error': 'Endpoint not found'}), 404

    @app.errorhandler(500)
    def server_error(e):
        return jsonify({'error': 'Internal server error', 'details': str(e)}), 500

    return app


# ─────────────────────────────────────────────────────────────
# MAIN ENTRY POINT
# ─────────────────────────────────────────────────────────────
if __name__ == '__main__':
    print("\n" + "="*55)
    print("   BloomBoost API Server")
    print("="*55)
    print(f"  Database: {Config.DB_NAME} @ {Config.DB_HOST}:{Config.DB_PORT}")
    print(f"  API URL:  http://localhost:{Config.PORT}")
    print("="*55 + "\n")

    # ── Initialize AI recommendation engine at startup ────────
    # This trains the TF-IDF model from plant data in the DB.
    # It only runs once when the server starts.
    print("[AI] Initializing AI Plant Recommender...")
    recommender = PlantRecommender()
    recommender.train()

    # Inject recommender into recommendations route
    set_recommender(recommender)

    # ── Start Flask server ────────────────────────────────────
    app = create_app()
    app.run(
        host  = Config.HOST,
        port  = Config.PORT,
        debug = Config.DEBUG,
        use_reloader = False,  # Prevents double training on debug reload
    )
