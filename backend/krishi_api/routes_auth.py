# -*- coding: utf-8 -*-
"""Authentication, profile, password, and preferences endpoints."""

from flask import Blueprint, request, jsonify, make_response
from sqlalchemy import text
from .db import db_conn, fetch_one, fetch_all, serialize_row
from .auth import (
    hash_password,
    verify_password,
    create_session_token,
    create_reset_token,
    verify_reset_token,
    get_current_user,
    require_auth,
    log_audit,
)

auth_bp = Blueprint("auth_bp", __name__, url_prefix="/api/auth")


def _build_user_payload(conn, user_id):
    u = fetch_one(
        conn,
        "SELECT id, full_name, email, phone, district, state, is_active, created_at FROM users WHERE id = :uid",
        {"uid": user_id},
    )
    roles = fetch_all(
        conn,
        "SELECT r.name FROM user_roles ur JOIN roles r ON r.id = ur.role_id WHERE ur.user_id = :uid",
        {"uid": user_id},
    )
    prefs = fetch_one(conn, "SELECT * FROM user_preferences WHERE user_id = :uid", {"uid": user_id})
    u = serialize_row(u)
    u["roles"] = [r["name"] for r in roles]
    u["preferences"] = serialize_row(prefs) if prefs else {"language": "en", "tts_rate": 1.0, "default_district": "bengaluru"}
    return u


@auth_bp.route("/register", methods=["POST"])
def register():
    data = request.get_json(silent=True) or {}
    full_name = str(data.get("full_name", "")).strip()
    email = str(data.get("email", "")).strip().lower()
    password = str(data.get("password", ""))
    phone = str(data.get("phone", "")).strip() or None
    district = str(data.get("district", "bengaluru")).strip().lower() or "bengaluru"
    state = str(data.get("state", "Karnataka")).strip() or "Karnataka"
    language = str(data.get("language", "en")).lower()
    if language not in ("en", "kn"):
        language = "en"

    if len(full_name) < 2 or "@" not in email or len(password) < 6:
        return jsonify({
            "status": "error",
            "message": "Provide a valid full name, email address, and password (min 6 characters).",
        }), 400

    with db_conn() as conn:
        existing = fetch_one(conn, "SELECT id FROM users WHERE email = :em", {"em": email})
        if existing:
            return jsonify({"status": "error", "message": "An account with this email already exists."}), 409

        res = conn.execute(
            text(
                "INSERT INTO users (full_name, email, phone, password_hash, district, state) "
                "VALUES (:fn, :em, :ph, :pw, :dist, :st)"
            ),
            {"fn": full_name, "em": email, "ph": phone, "pw": hash_password(password), "dist": district, "st": state},
        )
        user_id = res.lastrowid

        role_row = fetch_one(conn, "SELECT id FROM roles WHERE name = 'farmer'")
        if role_row:
            conn.execute(
                text("INSERT INTO user_roles (user_id, role_id) VALUES (:uid, :rid)"),
                {"uid": user_id, "rid": role_row["id"]},
            )
        conn.execute(
            text(
                "INSERT INTO user_preferences (user_id, language, default_district) VALUES (:uid, :lang, :dist)"
            ),
            {"uid": user_id, "lang": language, "dist": district},
        )
        conn.execute(
            text(
                "INSERT INTO notifications (user_id, title, message, category) "
                "VALUES (:uid, :t, :m, 'welcome')"
            ),
            {
                "uid": user_id,
                "t": "Welcome to KrishiRaksha 2.0",
                "m": "Add your first farm and scan a leaf to begin tracking crop health.",
            },
        )
        token, _ = create_session_token(conn, user_id, request.headers.get("User-Agent", ""))
        log_audit(conn, user_id, "USER_REGISTER", "user", user_id, f"Registered {email}")
        user_payload = _build_user_payload(conn, user_id)

    resp = make_response(jsonify({"status": "success", "token": token, "user": user_payload}), 201)
    resp.set_cookie("krishi_session", token, httponly=True, samesite="Lax", max_age=7 * 86400)
    return resp


@auth_bp.route("/login", methods=["POST"])
def login():
    data = request.get_json(silent=True) or {}
    email = str(data.get("email", "")).strip().lower()
    password = str(data.get("password", ""))
    if not email or not password:
        return jsonify({"status": "error", "message": "Email and password are required."}), 400

    with db_conn() as conn:
        user = fetch_one(conn, "SELECT * FROM users WHERE email = :em", {"em": email})
        if not user or not verify_password(user["password_hash"], password):
            return jsonify({"status": "error", "message": "Invalid email or password."}), 401
        if not user["is_active"]:
            return jsonify({"status": "error", "message": "Account is deactivated."}), 403
        token, _ = create_session_token(conn, user["id"], request.headers.get("User-Agent", ""))
        log_audit(conn, user["id"], "USER_LOGIN", "user", user["id"])
        user_payload = _build_user_payload(conn, user["id"])

    resp = make_response(jsonify({"status": "success", "token": token, "user": user_payload}), 200)
    resp.set_cookie("krishi_session", token, httponly=True, samesite="Lax", max_age=7 * 86400)
    return resp


@auth_bp.route("/logout", methods=["POST"])
def logout():
    user = get_current_user()
    if user:
        with db_conn() as conn:
            conn.execute(
                text("UPDATE user_sessions SET revoked_at = UTC_TIMESTAMP() WHERE token_hash = :th"),
                {"th": user["raw_token_hash"]},
            )
            log_audit(conn, user["id"], "USER_LOGOUT", "user", user["id"])
    resp = make_response(jsonify({"status": "success", "message": "Logged out."}), 200)
    resp.delete_cookie("krishi_session")
    return resp


@auth_bp.route("/forgot-password", methods=["POST"])
def forgot_password():
    data = request.get_json(silent=True) or {}
    email = str(data.get("email", "")).strip().lower()
    if "@" not in email:
        return jsonify({"status": "error", "message": "Enter a valid email address."}), 400
    reset_token = None
    with db_conn() as conn:
        user = fetch_one(conn, "SELECT id FROM users WHERE email = :em", {"em": email})
        if user:
            reset_token = create_reset_token(email)
            log_audit(conn, user["id"], "PASSWORD_RESET_REQUEST", "user", user["id"])
    return jsonify({
        "status": "success",
        "message": "If an account exists for this email, a reset token has been generated. (SMTP not configured in local dev.)",
        "dev_reset_token": reset_token,
    }), 200


@auth_bp.route("/reset-password", methods=["POST"])
def reset_password():
    data = request.get_json(silent=True) or {}
    token = str(data.get("token", ""))
    new_password = str(data.get("new_password", ""))
    if len(new_password) < 6:
        return jsonify({"status": "error", "message": "Password must be at least 6 characters."}), 400
    email = verify_reset_token(token)
    if not email:
        return jsonify({"status": "error", "message": "Invalid or expired reset token."}), 400
    with db_conn() as conn:
        conn.execute(
            text("UPDATE users SET password_hash = :pw WHERE email = :em"),
            {"pw": hash_password(new_password), "em": email},
        )
    return jsonify({"status": "success", "message": "Password updated successfully."}), 200


@auth_bp.route("/me", methods=["GET"])
@require_auth
def me():
    with db_conn() as conn:
        payload = _build_user_payload(conn, request.current_user["id"])
    return jsonify({"status": "success", "user": payload}), 200


@auth_bp.route("/profile", methods=["PUT"])
@require_auth
def update_profile():
    data = request.get_json(silent=True) or {}
    uid = request.current_user["id"]
    full_name = str(data.get("full_name", request.current_user["full_name"])).strip()
    phone = str(data.get("phone", request.current_user.get("phone") or "")).strip() or None
    district = str(data.get("district", request.current_user.get("district") or "bengaluru")).strip().lower()
    state = str(data.get("state", request.current_user.get("state") or "Karnataka")).strip()
    with db_conn() as conn:
        conn.execute(
            text("UPDATE users SET full_name=:fn, phone=:ph, district=:dist, state=:st WHERE id=:uid"),
            {"fn": full_name, "ph": phone, "dist": district, "st": state, "uid": uid},
        )
        log_audit(conn, uid, "PROFILE_UPDATE", "user", uid)
        payload = _build_user_payload(conn, uid)
    return jsonify({"status": "success", "user": payload}), 200


@auth_bp.route("/password", methods=["PUT"])
@require_auth
def change_password():
    data = request.get_json(silent=True) or {}
    cur_pw = str(data.get("current_password", ""))
    new_pw = str(data.get("new_password", ""))
    uid = request.current_user["id"]
    if len(new_pw) < 6:
        return jsonify({"status": "error", "message": "New password must be at least 6 characters."}), 400
    with db_conn() as conn:
        u = fetch_one(conn, "SELECT password_hash FROM users WHERE id = :uid", {"uid": uid})
        if not u or not verify_password(u["password_hash"], cur_pw):
            return jsonify({"status": "error", "message": "Current password is incorrect."}), 400
        conn.execute(text("UPDATE users SET password_hash = :pw WHERE id = :uid"), {"pw": hash_password(new_pw), "uid": uid})
        log_audit(conn, uid, "PASSWORD_CHANGE", "user", uid)
    return jsonify({"status": "success", "message": "Password changed successfully."}), 200


@auth_bp.route("/preferences", methods=["PUT"])
@require_auth
def update_preferences():
    data = request.get_json(silent=True) or {}
    uid = request.current_user["id"]
    lang = str(data.get("language", "en")).lower()
    if lang not in ("en", "kn"):
        lang = "en"
    tts_rate = max(0.5, min(2.0, float(data.get("tts_rate", 1.0))))
    notif = 1 if data.get("notifications_enabled", True) else 0
    weather_alert = 1 if data.get("weather_alerts_enabled", True) else 0
    dist = str(data.get("default_district", "bengaluru")).strip().lower()
    with db_conn() as conn:
        conn.execute(
            text(
                "INSERT INTO user_preferences (user_id, language, tts_rate, notifications_enabled, weather_alerts_enabled, default_district) "
                "VALUES (:uid, :l, :r, :n, :w, :d) "
                "ON DUPLICATE KEY UPDATE language=:l, tts_rate=:r, notifications_enabled=:n, weather_alerts_enabled=:w, default_district=:d"
            ),
            {"uid": uid, "l": lang, "r": tts_rate, "n": notif, "w": weather_alert, "d": dist},
        )
        payload = _build_user_payload(conn, uid)
    return jsonify({"status": "success", "user": payload}), 200
