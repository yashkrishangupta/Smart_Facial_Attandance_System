"""
backend/app.py
Smart Attendance System – Flask entry point.

Run:
    python app.py
    or
    flask --app app run --host 0.0.0.0 --port 5000
"""

import os
from flask import Flask
from flask_cors import CORS

from database.db import init_db
from routes.register   import register_bp
from routes.train      import train_bp
from routes.recognize  import recognize_bp
from routes.attendance import attendance_bp


def create_app():
    app = Flask(__name__)
    CORS(app)   # Allow requests from the Flutter app

    # ── Folder config ─────────────────────────────────────────────────────────
    base = os.path.dirname(os.path.abspath(__file__))
    app.config['UPLOAD_FOLDER']  = os.path.join(base, '..', 'dataset')
    app.config['MODELS_FOLDER']  = os.path.join(base, '..', 'models_weights')
    app.config['MAX_CONTENT_LENGTH'] = 20 * 1024 * 1024   # 20 MB

    os.makedirs(app.config['UPLOAD_FOLDER'], exist_ok=True)
    os.makedirs(app.config['MODELS_FOLDER'], exist_ok=True)

    # ── DB ────────────────────────────────────────────────────────────────────
    init_db()

    # ── Blueprints ────────────────────────────────────────────────────────────
    app.register_blueprint(register_bp)
    app.register_blueprint(train_bp)
    app.register_blueprint(recognize_bp)
    app.register_blueprint(attendance_bp)

    # ── Health check ──────────────────────────────────────────────────────────
    @app.route('/health')
    def health():
        return {'status': 'ok', 'service': 'Smart Attendance API'}, 200

    return app


if __name__ == '__main__':
    app = create_app()
    app.run(host='0.0.0.0', port=5000, debug=True)
