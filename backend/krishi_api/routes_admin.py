# -*- coding: utf-8 -*-
"""Analytics, Expert Review Queue, and Admin RBAC endpoints."""

import json
import os
from flask import Blueprint, request, jsonify
from sqlalchemy import text
from config import Config
from .db import db_conn, fetch_all, fetch_one, serialize_row, serialize_rows, check_db_health
from .auth import require_auth, require_role, log_audit

admin_bp = Blueprint("admin_bp", __name__, url_prefix="/api")


@admin_bp.route("/analytics/dashboard", methods=["GET"])
@require_auth
def dashboard_analytics():
    uid = request.current_user["id"]
    with db_conn() as conn:
        farms_cnt = fetch_one(conn, "SELECT COUNT(*) AS c FROM farms WHERE user_id = :uid AND deleted_at IS NULL", {"uid": uid})["c"]
        plots_cnt = fetch_one(
            conn,
            "SELECT COUNT(*) AS c FROM farm_plots p JOIN farms f ON f.id = p.farm_id WHERE f.user_id = :uid AND f.deleted_at IS NULL AND p.deleted_at IS NULL",
            {"uid": uid},
        )["c"]
        scan_stats = fetch_one(
            conn,
            """
            SELECT COUNT(*) AS total_scans,
                   SUM(CASE WHEN is_healthy = 1 THEN 1 ELSE 0 END) AS healthy_scans,
                   SUM(CASE WHEN is_healthy = 0 THEN 1 ELSE 0 END) AS diseased_scans
            FROM disease_scans WHERE user_id = :uid AND deleted_at IS NULL
            """,
            {"uid": uid},
        )
        total_scans = int(scan_stats["total_scans"] or 0)
        healthy_scans = int(scan_stats["healthy_scans"] or 0)
        diseased_scans = int(scan_stats["diseased_scans"] or 0)
        healthy_pct = round((healthy_scans / total_scans) * 100, 1) if total_scans > 0 else 0.0

        recent_scans = fetch_all(
            conn,
            """
            SELECT s.id, s.crop_name, s.disease_name, s.is_healthy, s.confidence_percentage,
                   s.confidence_tier, s.created_at, sr.infected_percentage, sr.severity_level
            FROM disease_scans s
            LEFT JOIN severity_reports sr ON sr.scan_id = s.id
            WHERE s.user_id = :uid AND s.deleted_at IS NULL
            ORDER BY s.created_at DESC LIMIT 6
            """,
            {"uid": uid},
        )
        upcoming_activities = fetch_all(
            conn,
            "SELECT * FROM farm_activities WHERE user_id = :uid AND status = 'pending' ORDER BY scheduled_date ASC LIMIT 5",
            {"uid": uid},
        )
        disease_dist = fetch_all(
            conn,
            """
            SELECT crop_name, disease_name, COUNT(*) AS count
            FROM disease_scans WHERE user_id = :uid AND deleted_at IS NULL
            GROUP BY crop_name, disease_name ORDER BY count DESC LIMIT 8
            """,
            {"uid": uid},
        )
        monthly = fetch_all(
            conn,
            """
            SELECT DATE_FORMAT(created_at, '%Y-%m') AS month,
                   COUNT(*) AS scans,
                   SUM(CASE WHEN is_healthy = 1 THEN 1 ELSE 0 END) AS healthy,
                   SUM(CASE WHEN is_healthy = 0 THEN 1 ELSE 0 END) AS diseased
            FROM disease_scans WHERE user_id = :uid AND deleted_at IS NULL
            GROUP BY month ORDER BY month ASC LIMIT 12
            """,
            {"uid": uid},
        )
        unread_alerts = fetch_one(
            conn,
            "SELECT COUNT(*) AS c FROM notifications WHERE user_id = :uid AND is_read = 0",
            {"uid": uid},
        )["c"]

    return jsonify({
        "status": "success",
        "metrics": {
            "total_farms": int(farms_cnt),
            "total_plots": int(plots_cnt),
            "total_scans": total_scans,
            "healthy_scans": healthy_scans,
            "diseased_scans": diseased_scans,
            "healthy_percentage": healthy_pct,
            "unread_notifications": int(unread_alerts),
        },
        "recent_scans": serialize_rows(recent_scans),
        "upcoming_activities": serialize_rows(upcoming_activities),
        "disease_distribution": serialize_rows(disease_dist),
        "monthly_activity": serialize_rows(monthly),
    }), 200


@admin_bp.route("/expert/reviews", methods=["GET"])
@require_role("expert", "admin")
def expert_review_queue():
    with db_conn() as conn:
        rows = fetch_all(
            conn,
            """
            SELECT f.*, s.raw_class, s.crop_name, s.disease_name, s.confidence_percentage,
                   s.image_path, u.full_name AS farmer_name
            FROM scan_feedback f
            JOIN disease_scans s ON s.id = f.scan_id
            LEFT JOIN users u ON u.id = f.user_id
            ORDER BY (f.review_status = 'pending') DESC, f.created_at DESC
            LIMIT 60
            """,
        )
    return jsonify({"status": "success", "reviews": serialize_rows(rows)}), 200


@admin_bp.route("/expert/reviews/<int:fb_id>", methods=["POST"])
@require_role("expert", "admin")
def expert_resolve_review(fb_id):
    reviewer_id = request.current_user["id"]
    d = request.get_json(silent=True) or {}
    decision = str(d.get("review_status", "verified")).strip()
    notes = str(d.get("expert_notes", "")).strip()
    with db_conn() as conn:
        fb = fetch_one(conn, "SELECT * FROM scan_feedback WHERE id = :id", {"id": fb_id})
        if not fb:
            return jsonify({"status": "error", "message": "Review item not found."}), 404
        conn.execute(
            text("UPDATE scan_feedback SET review_status=:rs, expert_notes=:en, reviewed_by=:rb, reviewed_at=UTC_TIMESTAMP() WHERE id=:id"),
            {"rs": decision, "en": notes, "rb": reviewer_id, "id": fb_id},
        )
        conn.execute(text("UPDATE disease_scans SET expert_status = 'verified' WHERE id = :sid"), {"sid": fb["scan_id"]})
        log_audit(conn, reviewer_id, "EXPERT_REVIEW", "scan_feedback", fb_id, decision)
    return jsonify({"status": "success", "message": "Review saved."}), 200


@admin_bp.route("/admin/overview", methods=["GET"])
@require_role("admin")
def admin_overview():
    db_ok, db_err = check_db_health()
    with db_conn() as conn:
        users_cnt = fetch_one(conn, "SELECT COUNT(*) AS c FROM users")["c"]
        farms_cnt = fetch_one(conn, "SELECT COUNT(*) AS c FROM farms WHERE deleted_at IS NULL")["c"]
        scans_cnt = fetch_one(conn, "SELECT COUNT(*) AS c FROM disease_scans WHERE deleted_at IS NULL")["c"]
        posts_cnt = fetch_one(conn, "SELECT COUNT(*) AS c FROM community_posts WHERE deleted_at IS NULL")["c"]
        reports_cnt = fetch_one(conn, "SELECT COUNT(*) AS c FROM content_reports WHERE status = 'open'")["c"]
    return jsonify({
        "status": "success",
        "db_healthy": db_ok,
        "db_error": db_err,
        "totals": {
            "users": int(users_cnt),
            "farms": int(farms_cnt),
            "scans": int(scans_cnt),
            "community_posts": int(posts_cnt),
            "open_reports": int(reports_cnt),
        },
    }), 200


@admin_bp.route("/admin/users", methods=["GET"])
@require_role("admin")
def admin_users():
    with db_conn() as conn:
        users = fetch_all(conn, "SELECT id, full_name, email, district, state, is_active, created_at FROM users ORDER BY created_at DESC LIMIT 100")
        for u in users:
            roles = fetch_all(conn, "SELECT r.name FROM user_roles ur JOIN roles r ON r.id = ur.role_id WHERE ur.user_id = :uid", {"uid": u["id"]})
            u["roles"] = [r["name"] for r in roles]
    return jsonify({"status": "success", "users": serialize_rows(users)}), 200


@admin_bp.route("/admin/users/<int:target_id>/role", methods=["PUT"])
@require_role("admin")
def admin_set_role(target_id):
    d = request.get_json(silent=True) or {}
    role_name = str(d.get("role", "farmer")).strip().lower()
    if role_name not in ("farmer", "expert", "admin"):
        return jsonify({"status": "error", "message": "Invalid role."}), 400
    with db_conn() as conn:
        r = fetch_one(conn, "SELECT id FROM roles WHERE name = :n", {"n": role_name})
        if not r:
            return jsonify({"status": "error", "message": "Role not found."}), 404
        conn.execute(text("INSERT IGNORE INTO user_roles (user_id, role_id) VALUES (:uid, :rid)"), {"uid": target_id, "rid": r["id"]})
        log_audit(conn, request.current_user["id"], "ROLE_ASSIGN", "user", target_id, role_name)
    return jsonify({"status": "success", "message": f"Role '{role_name}' assigned."}), 200


@admin_bp.route("/admin/audit-logs", methods=["GET"])
@require_role("admin")
def admin_audit_logs():
    with db_conn() as conn:
        rows = fetch_all(
            conn,
            "SELECT a.*, u.email AS user_email FROM audit_logs a LEFT JOIN users u ON u.id = a.user_id ORDER BY a.created_at DESC LIMIT 100",
        )
    return jsonify({"status": "success", "logs": serialize_rows(rows)}), 200


@admin_bp.route("/admin/model-performance", methods=["GET"])
def model_performance():
    eval_data = {}
    if os.path.exists(Config.EVALUATION_RESULTS_PATH):
        with open(Config.EVALUATION_RESULTS_PATH, "r", encoding="utf-8") as f:
            eval_data = json.load(f)
    return jsonify({
        "status": "success",
        "model_version": "mobilenetv2-pv38-v2",
        "evaluation": eval_data,
        "discrepancy_note": (
            "Earlier README/model_config.json cited an older 80-samples/class run (50.00% test accuracy). "
            "Current saved evaluation_results.json reflects fast_retrain.py (140 samples/class, 798 held-out test images, 92.86% test accuracy)."
        ),
    }), 200


@admin_bp.route("/admin/community/reports", methods=["GET"])
@require_role("expert", "admin")
def list_content_reports():
    with db_conn() as conn:
        rows = fetch_all(
            conn,
            """
            SELECT r.*, p.title AS post_title, u.email AS reporter_email
            FROM content_reports r
            JOIN community_posts p ON p.id = r.post_id
            JOIN users u ON u.id = r.reporter_id
            ORDER BY r.created_at DESC LIMIT 50
            """,
        )
    return jsonify({"status": "success", "reports": serialize_rows(rows)}), 200
