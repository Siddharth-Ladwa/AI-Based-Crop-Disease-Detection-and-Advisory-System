# -*- coding: utf-8 -*-
"""Authentication, session management, RBAC, and audit logging helpers."""

import hashlib
import secrets
from datetime import datetime, timedelta
from functools import wraps
from flask import request, jsonify
from werkzeug.security import generate_password_hash, check_password_hash
from itsdangerous import URLSafeTimedSerializer, BadSignature, SignatureExpired

from .db import SECRET_KEY, db_conn, fetch_one, fetch_all
from sqlalchemy import text

_serializer = URLSafeTimedSerializer(SECRET_KEY)
SESSION_TTL_DAYS = 7


def hash_password(password: str) -> str:
    return generate_password_hash(password, method="pbkdf2:sha256")


def verify_password(pw_hash: str, password: str) -> bool:
    return check_password_hash(pw_hash, password)


def _hash_token(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8")).hexdigest()


def create_session_token(conn, user_id: int, user_agent: str = ""):
    raw_token = secrets.token_urlsafe(32)
    expires_at = datetime.utcnow() + timedelta(days=SESSION_TTL_DAYS)
    conn.execute(
        text(
            "INSERT INTO user_sessions (user_id, token_hash, expires_at, user_agent) "
            "VALUES (:uid, :th, :exp, :ua)"
        ),
        {"uid": user_id, "th": _hash_token(raw_token), "exp": expires_at, "ua": (user_agent or "")[:250]},
    )
    return raw_token, expires_at


def create_reset_token(email: str) -> str:
    return _serializer.dumps({"email": email}, salt="krishi-reset")


def verify_reset_token(token: str, max_age: int = 3600):
    try:
        data = _serializer.loads(token, salt="krishi-reset", max_age=max_age)
        return data.get("email")
    except (BadSignature, SignatureExpired):
        return None


def _extract_token():
    auth_header = request.headers.get("Authorization", "")
    if auth_header.lower().startswith("bearer "):
        return auth_header[7:].strip()
    cookie_tok = request.cookies.get("krishi_session")
    return cookie_tok.strip() if cookie_tok else None


def get_current_user():
    token = _extract_token()
    if not token:
        return None
    th = _hash_token(token)
    try:
        with db_conn() as conn:
            sess = fetch_one(
                conn,
                """
                SELECT s.id AS session_id, u.id, u.full_name, u.email, u.phone, u.district, u.state, u.is_active
                FROM user_sessions s
                JOIN users u ON u.id = s.user_id
                WHERE s.token_hash = :th AND s.revoked_at IS NULL AND s.expires_at > UTC_TIMESTAMP()
                """,
                {"th": th},
            )
            if not sess or not sess["is_active"]:
                return None
            roles = fetch_all(
                conn,
                "SELECT r.name FROM user_roles ur JOIN roles r ON r.id = ur.role_id WHERE ur.user_id = :uid",
                {"uid": sess["id"]},
            )
            prefs = fetch_one(conn, "SELECT * FROM user_preferences WHERE user_id = :uid", {"uid": sess["id"]})
            sess["roles"] = [r["name"] for r in roles]
            sess["preferences"] = prefs or {
                "language": "en",
                "tts_rate": 1.0,
                "notifications_enabled": 1,
                "weather_alerts_enabled": 1,
                "default_district": sess["district"],
            }
            sess["raw_token_hash"] = th
            return sess
    except Exception:
        return None


def require_auth(fn):
    @wraps(fn)
    def wrapper(*args, **kwargs):
        user = get_current_user()
        if not user:
            return jsonify({"status": "error", "message": "Authentication required."}), 401
        request.current_user = user
        return fn(*args, **kwargs)
    return wrapper


def require_role(*allowed_roles):
    def decorator(fn):
        @wraps(fn)
        def wrapper(*args, **kwargs):
            user = get_current_user()
            if not user:
                return jsonify({"status": "error", "message": "Authentication required."}), 401
            user_roles = set(user.get("roles", []))
            if not user_roles.intersection(set(allowed_roles)):
                return jsonify({"status": "error", "message": "Insufficient permissions."}), 403
            request.current_user = user
            return fn(*args, **kwargs)
        return wrapper
    return decorator


def log_audit(conn, user_id, action, entity_type=None, entity_id=None, details=None):
    try:
        conn.execute(
            text(
                "INSERT INTO audit_logs (user_id, action, entity_type, entity_id, details, ip_address) "
                "VALUES (:uid, :act, :et, :ei, :det, :ip)"
            ),
            {
                "uid": user_id,
                "act": action,
                "et": entity_type,
                "ei": str(entity_id) if entity_id is not None else None,
                "det": details,
                "ip": request.remote_addr if request else None,
            },
        )
    except Exception:
        pass
