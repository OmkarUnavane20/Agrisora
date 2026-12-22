import logging
import os
from flask import Flask, jsonify, request, send_from_directory
from flask_cors import CORS
from config import BASE_DIR, Config, UPLOAD_DIR
from database import db, init_db
from services.email_service import get_email_delivery_mode
from services.firebase_service import get_persistence_mode, init_firebase, is_mock_mode
from services.usb_bridge import start_usb_adb_watcher

# Import blueprint routes
from routes.crop import crop_bp
from routes.disease import disease_bp
from routes.price import price_bp
from routes.irrigation import irrigation_bp
from routes.weather import weather_bp
from routes.chatbot import chatbot_bp
from routes.auth import auth_bp, authenticate_request
from routes.expenses import expenses_bp
from routes.marketplace import marketplace_bp
from routes.notifications import notifications_bp

def create_app(config_override=None):
    app = Flask(__name__)
    app.config.from_object(Config)
    if config_override:
        app.config.update(config_override)

    # Validate critical production configuration before initializing services
    Config.validate_production_config(app.config)

    # Enable CORS for all routes (necessary for Flutter mobile app & web)
    CORS(app, resources={r"/api/*": {"origins": "*"}}, supports_credentials=True)

    # Initialize SQLite database & Firebase Admin SDK
    init_db(app)
    is_strict_prod = (
        str(app.config.get("FLASK_ENV", Config.FLASK_ENV)).strip().lower() == "production"
        and not app.config.get("TESTING")
    )
    init_firebase(strict_production=is_strict_prod)

    if not app.config.get("TESTING"):
        email_mode = get_email_delivery_mode()
        if email_mode == "dev_console_log":
            logging.getLogger(__name__).warning(
                "[SETUP NOTICE] Real OTP email delivery is OFF (backend/.env missing or SMTP_PASSWORD not set). "
                "OTPs will print only to this terminal and backend/.dev_otp.log. "
                "Copy backend/.env.example to backend/.env and configure SMTP_USER + SMTP_PASSWORD (or RESEND_API_KEY) for real inbox delivery."
            )

    # Register blueprints
    app.register_blueprint(crop_bp)
    app.register_blueprint(disease_bp)
    app.register_blueprint(price_bp)
    app.register_blueprint(irrigation_bp)
    app.register_blueprint(weather_bp)
    app.register_blueprint(chatbot_bp)
    app.register_blueprint(auth_bp)
    app.register_blueprint(expenses_bp)
    app.register_blueprint(marketplace_bp)
    app.register_blueprint(notifications_bp)

    @app.before_request
    def require_api_authentication():
        # Allow CORS preflight requests
        if request.method == "OPTIONS":
            return None
        # Public auth / OTP / health / static upload routes remain reachable without prior session
        if (
            request.path
            in {
                "/api/auth/register",
                "/api/auth/otp/send",
                "/api/auth/otp/verify",
                "/api/legal/policies",
                "/api/health",
            }
            or request.path.startswith("/uploads/")
        ):
            return None
        if request.path.startswith("/api/"):
            return authenticate_request()
        return None

    # Static file route for uploaded leaves/images
    @app.route("/uploads/<path:filename>")
    def serve_upload(filename):
        return send_from_directory(str(UPLOAD_DIR), filename)

    # Health check endpoint
    @app.route("/api/health", methods=["GET"])
    def health_check():
        fast = str(request.args.get("fast", "")).strip().lower() in {"1", "true", "yes"}
        if fast:
            return jsonify({
                "success": True,
                "status": "healthy",
                "app_name": "Agrisora API",
                "version": "1.0.0",
                "persistence_mode": get_persistence_mode(),
                "firebase_connected": not is_mock_mode(),
                "email_delivery_mode": get_email_delivery_mode(),
                "error": None,
            })

        from routes.crop import get_crop_model
        from routes.disease import load_classifier
        from routes.price import get_price_resources
        
        crop_m, _ = get_crop_model()
        dis_m, _ = load_classifier()
        pr_m, _ = get_price_resources()
        
        return jsonify({
            "success": True,
            "status": "healthy",
            "app_name": "Agrisora API",
            "version": "1.0.0",
            "persistence_mode": get_persistence_mode(),
            "firebase_connected": not is_mock_mode(),
            "email_delivery_mode": get_email_delivery_mode(),
            "modules": {
                "crop_recommendation": crop_m is not None,
                "plant_disease_detection": dis_m is not None,
                "price_trend_prediction": pr_m is not None,
                "irrigation_assistance": True,
                "weather_service": True,
                "ai_chatbot": True
            },
            "error": None
        })

    # Global Error Handlers
    @app.errorhandler(400)
    def bad_request(e):
        return jsonify({
        "success": False,
        "data": None,
        "error": str(e.description if hasattr(e, 'description') else "Bad request")
    }), 400
    @app.errorhandler(404)
    def not_found(e):
        return jsonify({"success": False, "data": None, "error": "Requested API route not found"}), 404

    @app.errorhandler(413)
    def file_too_large(e):
        return jsonify({"success": False, "data": None, "error": "Uploaded file exceeds the maximum 5 MB limit"}), 413

    @app.errorhandler(500)
    def server_error(e):
        return jsonify({"success": False, "data": None, "error": "Internal server error occurred"}), 500

    return app

app = create_app()

if __name__ == "__main__":
    if (Config.FLASK_ENV or "").strip().lower() != "production":
        # In Werkzeug debug mode, only run watcher in the active child reloader process
        if not Config.DEBUG or os.getenv("WERKZEUG_RUN_MAIN") == "true":
            start_usb_adb_watcher(port=Config.PORT)
    print(f"Starting Agrisora Backend on 0.0.0.0:{Config.PORT}...")
    app.run(host="0.0.0.0", port=Config.PORT, debug=Config.DEBUG)
