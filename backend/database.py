from datetime import datetime, timezone
import json
from flask_sqlalchemy import SQLAlchemy

db = SQLAlchemy()

class User(db.Model):
    __tablename__ = "users"
    id = db.Column(db.String(100), primary_key=True)
    # Nullable for compatibility with records created by older device-only builds.
    full_name = db.Column(db.String(120), nullable=True)
    email = db.Column(db.String(254), nullable=True)
    mobile_number = db.Column(db.String(20), nullable=True)
    password_hash = db.Column(db.String(255), nullable=True)
    preferred_language = db.Column(db.String(10), default="en", nullable=False)
    created_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))

    def to_dict(self):
        return {
            "id": self.id,
            "full_name": self.full_name,
            "email": self.email,
            "mobile_number": self.mobile_number,
            "preferred_language": self.preferred_language,
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }

class DiseaseHistory(db.Model):
    __tablename__ = "disease_history"
    id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    user_id = db.Column(db.String(128), nullable=True, index=True)
    device_id = db.Column(db.String(100), nullable=True, index=True)
    image_filename = db.Column(db.String(255), nullable=True)
    predicted_class = db.Column(db.String(100), nullable=False)
    confidence = db.Column(db.Float, nullable=False)
    disease_name_en = db.Column(db.String(100), nullable=False)
    disease_name_localized = db.Column(db.String(100), nullable=True)
    is_healthy = db.Column(db.Boolean, default=False)
    created_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))

    def to_dict(self):
        return {
            "id": self.id,
            "user_id": self.user_id,
            "device_id": self.device_id,
            "image_filename": self.image_filename,
            "predicted_class": self.predicted_class,
            "confidence": self.confidence,
            "disease_name_en": self.disease_name_en,
            "disease_name_localized": self.disease_name_localized,
            "is_healthy": self.is_healthy,
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }

class CropHistory(db.Model):
    __tablename__ = "crop_history"
    id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    user_id = db.Column(db.String(128), nullable=True, index=True)
    device_id = db.Column(db.String(100), nullable=True, index=True)
    n = db.Column(db.Float, nullable=False)
    p = db.Column(db.Float, nullable=False)
    k = db.Column(db.Float, nullable=False)
    temperature = db.Column(db.Float, nullable=False)
    humidity = db.Column(db.Float, nullable=False)
    ph = db.Column(db.Float, nullable=False)
    rainfall = db.Column(db.Float, nullable=False)
    top_crops_json = db.Column(db.Text, nullable=False)
    created_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))

    def to_dict(self):
        return {
            "id": self.id,
            "user_id": self.user_id,
            "device_id": self.device_id,
            "n": self.n,
            "p": self.p,
            "k": self.k,
            "temperature": self.temperature,
            "humidity": self.humidity,
            "ph": self.ph,
            "rainfall": self.rainfall,
            "top_crops": json.loads(self.top_crops_json) if self.top_crops_json else [],
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }

class ChatHistory(db.Model):
    __tablename__ = "chat_history"
    id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    user_id = db.Column(db.String(128), nullable=True, index=True)
    device_id = db.Column(db.String(100), nullable=True, index=True)
    role = db.Column(db.String(20), nullable=False)  # 'user' or 'model'
    message = db.Column(db.Text, nullable=False)
    lang = db.Column(db.String(10), default="en")
    timestamp = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))

    def to_dict(self):
        return {
            "id": self.id,
            "user_id": self.user_id,
            "device_id": self.device_id,
            "role": self.role,
            "message": self.message,
            "lang": self.lang,
            "timestamp": self.timestamp.isoformat() if self.timestamp else None,
        }


class SavedCrop(db.Model):
    __tablename__ = "saved_crops"
    id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    user_id = db.Column(db.String(128), nullable=False, index=True)
    crop_key = db.Column(db.String(64), nullable=False)
    crop_name = db.Column(db.String(120), nullable=False)
    season = db.Column(db.String(64), default="Kharif", nullable=False)
    area_acres = db.Column(db.Float, default=1.0, nullable=False)
    soil_type = db.Column(db.String(80), default="", nullable=False)
    planting_date = db.Column(db.String(32), default="", nullable=False)
    notes = db.Column(db.Text, default="", nullable=False)
    status = db.Column(db.String(32), default="active", nullable=False)
    created_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))
    updated_at = db.Column(
        db.DateTime,
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
    )

    def to_dict(self):
        return {
            "id": self.id,
            "user_id": self.user_id,
            "crop_key": self.crop_key,
            "crop_name": self.crop_name,
            "season": self.season,
            "area_acres": self.area_acres,
            "soil_type": self.soil_type,
            "planting_date": self.planting_date,
            "notes": self.notes,
            "status": self.status,
            "created_at": self.created_at.isoformat() if self.created_at else None,
            "updated_at": self.updated_at.isoformat() if self.updated_at else None,
        }


class WateringSchedule(db.Model):
    __tablename__ = "watering_schedules"
    id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    user_id = db.Column(db.String(128), nullable=False, index=True)
    crop_name = db.Column(db.String(120), nullable=False)
    scheduled_date = db.Column(db.String(32), nullable=False)  # YYYY-MM-DD
    scheduled_time = db.Column(db.String(16), nullable=False)  # HH:MM
    frequency_days = db.Column(db.Integer, default=3, nullable=False)
    duration_minutes = db.Column(db.Integer, default=30, nullable=False)
    notes = db.Column(db.Text, default="", nullable=False)
    is_completed = db.Column(db.Boolean, default=False, nullable=False)
    created_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))

    def to_dict(self):
        return {
            "id": self.id,
            "user_id": self.user_id,
            "crop_name": self.crop_name,
            "scheduled_date": self.scheduled_date,
            "scheduled_time": self.scheduled_time,
            "frequency_days": self.frequency_days,
            "duration_minutes": self.duration_minutes,
            "notes": self.notes,
            "is_completed": self.is_completed,
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }


class FarmExpense(db.Model):
    __tablename__ = "farm_expenses"
    id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    user_id = db.Column(db.String(128), nullable=False, index=True)
    title = db.Column(db.String(160), nullable=False)
    category = db.Column(db.String(64), nullable=False)
    crop_name = db.Column(db.String(120), default="", nullable=False)
    amount_inr = db.Column(db.Float, nullable=False)
    expense_date = db.Column(db.String(32), nullable=False)
    notes = db.Column(db.Text, default="", nullable=False)
    created_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))

    def to_dict(self):
        return {
            "id": self.id,
            "user_id": self.user_id,
            "title": self.title,
            "category": self.category,
            "crop_name": self.crop_name,
            "amount_inr": round(float(self.amount_inr), 2),
            "expense_date": self.expense_date,
            "notes": self.notes,
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }


class MarketplaceProduct(db.Model):
    __tablename__ = "marketplace_products"
    id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    farmer_uid = db.Column(db.String(128), nullable=False, index=True)
    farmer_name = db.Column(db.String(120), nullable=False)
    farmer_mobile = db.Column(db.String(24), default="", nullable=False)
    farmer_location = db.Column(db.String(200), default="", nullable=False)
    title = db.Column(db.String(160), nullable=False)
    category = db.Column(db.String(64), nullable=False)
    quantity = db.Column(db.Float, nullable=False)
    unit = db.Column(db.String(32), default="Quintal", nullable=False)
    price_per_unit_inr = db.Column(db.Float, nullable=False)
    description = db.Column(db.Text, default="", nullable=False)
    image_filename = db.Column(db.String(255), nullable=True)
    is_available = db.Column(db.Boolean, default=True, nullable=False)
    created_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))

    def to_dict(self):
        return {
            "id": self.id,
            "farmer_uid": self.farmer_uid,
            "farmer_name": self.farmer_name,
            "farmer_mobile": self.farmer_mobile,
            "farmer_location": self.farmer_location,
            "title": self.title,
            "category": self.category,
            "quantity": round(float(self.quantity), 2),
            "unit": self.unit,
            "price_per_unit_inr": round(float(self.price_per_unit_inr), 2),
            "description": self.description,
            "image_filename": self.image_filename,
            "is_available": self.is_available,
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }


class AppNotification(db.Model):
    __tablename__ = "app_notifications"
    id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    user_id = db.Column(db.String(128), nullable=False, index=True)
    title = db.Column(db.String(160), nullable=False)
    body = db.Column(db.Text, nullable=False)
    category = db.Column(db.String(40), default="general", nullable=False)
    is_read = db.Column(db.Boolean, default=False, nullable=False)
    created_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))

    def to_dict(self):
        return {
            "id": self.id,
            "user_id": self.user_id,
            "title": self.title,
            "body": self.body,
            "category": self.category,
            "is_read": self.is_read,
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }

class EmailOTPChallenge(db.Model):
    __tablename__ = "email_otp_challenges"
    id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    email = db.Column(db.String(254), nullable=False, index=True)
    otp_hash = db.Column(db.String(128), nullable=False)
    salt = db.Column(db.String(64), nullable=False)
    attempts = db.Column(db.Integer, default=0, nullable=False)
    max_attempts = db.Column(db.Integer, default=5, nullable=False)
    expires_at = db.Column(db.DateTime, nullable=False)
    resend_available_at = db.Column(db.DateTime, nullable=False)
    consumed = db.Column(db.Boolean, default=False, nullable=False)
    created_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc), nullable=False)


class LegalPolicy(db.Model):
    __tablename__ = "legal_policies"
    id = db.Column(db.String(64), primary_key=True)
    title = db.Column(db.String(160), nullable=False)
    content = db.Column(db.Text, nullable=False)
    version = db.Column(db.String(32), nullable=False, default="1.0")
    effective_date = db.Column(db.String(32), nullable=False)
    is_active = db.Column(db.Boolean, default=True, nullable=False)
    updated_at = db.Column(
        db.DateTime,
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
        nullable=False,
    )

    def to_dict(self):
        return {
            "policyId": self.id,
            "title": self.title,
            "content": self.content,
            "version": self.version,
            "effectiveDate": self.effective_date,
            "isActive": self.is_active,
            "updatedAt": self.updated_at.isoformat() if self.updated_at else None,
        }


class FarmerConsent(db.Model):
    __tablename__ = "farmer_consents"
    id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    consent_id = db.Column(db.String(64), unique=True, nullable=False, index=True)
    user_id = db.Column(db.String(128), nullable=False, index=True)
    terms_version = db.Column(db.String(32), nullable=False)
    privacy_policy_version = db.Column(db.String(32), nullable=False)
    terms_accepted = db.Column(db.Boolean, nullable=False, default=True)
    privacy_accepted = db.Column(db.Boolean, nullable=False, default=True)
    consent_status = db.Column(db.String(32), nullable=False, default="accepted")
    accepted_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc), nullable=False)

    def to_dict(self):
        return {
            "consentId": self.consent_id,
            "uid": self.user_id,
            "termsVersion": self.terms_version,
            "privacyPolicyVersion": self.privacy_policy_version,
            "termsAccepted": self.terms_accepted,
            "privacyAccepted": self.privacy_accepted,
            "consentStatus": self.consent_status,
            "acceptedAt": self.accepted_at.isoformat() if self.accepted_at else None,
        }


class DataDeletionRequest(db.Model):
    __tablename__ = "data_deletion_requests"
    id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    request_id = db.Column(db.String(64), unique=True, nullable=False, index=True)
    user_id_hash = db.Column(db.String(128), nullable=False, index=True)
    reason = db.Column(db.Text, default="", nullable=False)
    request_type = db.Column(db.String(32), default="erasure_request", nullable=False)
    status = db.Column(db.String(32), default="pending", nullable=False)
    requested_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc), nullable=False)
    processed_at = db.Column(db.DateTime, nullable=True)

    def to_dict(self):
        return {
            "requestId": self.request_id,
            "requestType": self.request_type,
            "status": self.status,
            "reason": self.reason,
            "requestedAt": self.requested_at.isoformat() if self.requested_at else None,
            "processedAt": self.processed_at.isoformat() if self.processed_at else None,
        }


class WeatherCache(db.Model):
    __tablename__ = "weather_cache"
    id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    cache_key = db.Column(db.String(100), unique=True, nullable=False, index=True)
    lat = db.Column(db.Float, nullable=False)
    lon = db.Column(db.Float, nullable=False)
    weather_data_json = db.Column(db.Text, nullable=False)
    updated_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))

    def to_dict(self):
        return {
            "cache_key": self.cache_key,
            "lat": self.lat,
            "lon": self.lon,
            "data": json.loads(self.weather_data_json) if self.weather_data_json else None,
            "updated_at": self.updated_at.isoformat() if self.updated_at else None,
        }

def init_db(app):
    db.init_app(app)
    with app.app_context():
        db.create_all()
        # create_all does not add columns to an existing SQLite table. Keep existing
        # device records and migrate the current users table in place.
        if db.engine.dialect.name == "sqlite":
            from sqlalchemy import inspect, text

            inspector = inspect(db.engine)
            columns = {column["name"] for column in inspector.get_columns("users")}
            additions = {
                "full_name": "VARCHAR(120)",
                "email": "VARCHAR(254)",
                "mobile_number": "VARCHAR(20)",
                "password_hash": "VARCHAR(255)",
            }
            history_tables = ("disease_history", "crop_history", "chat_history")
            history_missing = {
                tbl: "user_id" not in {col["name"] for col in inspector.get_columns(tbl)}
                for tbl in history_tables
            }
            with db.engine.begin() as connection:
                for name, column_type in additions.items():
                    if name not in columns:
                        connection.execute(text(f"ALTER TABLE users ADD COLUMN {name} {column_type}"))
                connection.execute(
                    text("CREATE UNIQUE INDEX IF NOT EXISTS uq_users_email ON users (email)")
                )
                for tbl, missing in history_missing.items():
                    if missing:
                        connection.execute(text(f"ALTER TABLE {tbl} ADD COLUMN user_id VARCHAR(128)"))
                    connection.execute(
                        text(f"CREATE INDEX IF NOT EXISTS ix_{tbl}_user_id ON {tbl} (user_id)")
                    )
