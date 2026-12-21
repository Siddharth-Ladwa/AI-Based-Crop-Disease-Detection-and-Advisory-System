# -*- coding: utf-8 -*-
"""Advisories, calculations, weather history, calendar, notifications, assistant, market, community."""

import os
import json
import urllib.request
from flask import Blueprint, request, jsonify
from sqlalchemy import text
from .db import db_conn, fetch_all, fetch_one, serialize_row, serialize_rows
from .auth import require_auth, get_current_user, log_audit
from . import gemini_service
from advisory.advisory_data import ADVISORY_DB, get_advisory_for_class
from utils.agritech import calculate_spray_dosage, get_weather_outbreak_risk

modules_bp = Blueprint("modules_bp", __name__, url_prefix="/api")


# ---------- ADVISORIES ----------
@modules_bp.route("/advisories", methods=["GET"])
def list_advisories():
    lang = request.args.get("lang", "en").lower()
    q = request.args.get("q", "").strip().lower()
    crop_filter = request.args.get("crop", "").strip().lower()
    status_filter = request.args.get("status", "").strip().lower()

    items = []
    for raw_cls in sorted(ADVISORY_DB.keys()):
        adv = get_advisory_for_class(raw_cls, lang=lang)
        species = raw_cls.split("___")[0].replace("_", " ").strip()
        if crop_filter and crop_filter not in species.lower() and crop_filter not in adv["crop"].lower():
            continue
        if status_filter == "healthy" and not adv["is_healthy"]:
            continue
        if status_filter == "diseased" and adv["is_healthy"]:
            continue
        if q and q not in adv["crop"].lower() and q not in adv["disease"].lower() and q not in raw_cls.lower():
            continue
        items.append({"raw_class": raw_cls, "species": species, **adv})
    return jsonify({"status": "success", "total": len(items), "advisories": items}), 200


@modules_bp.route("/advisories/<path:raw_class>", methods=["GET"])
def get_advisory_detail(raw_class):
    lang = request.args.get("lang", "en").lower()
    if raw_class not in ADVISORY_DB:
        return jsonify({"status": "error", "message": "Disease class not found."}), 404
    adv = get_advisory_for_class(raw_class, lang=lang)
    species = raw_class.split("___")[0].replace("_", " ").strip()
    related = [
        {"raw_class": rc, "disease": get_advisory_for_class(rc, lang=lang)["disease"], "is_healthy": get_advisory_for_class(rc, lang=lang)["is_healthy"]}
        for rc in ADVISORY_DB.keys()
        if rc.startswith(raw_class.split("___")[0] + "___") and rc != raw_class
    ]
    return jsonify({"status": "success", "advisory": {"raw_class": raw_class, "species": species, **adv}, "related": related}), 200


# ---------- SPRAY CALCULATIONS ----------
@modules_bp.route("/calculations", methods=["GET"])
@require_auth
def list_calculations():
    uid = request.current_user["id"]
    with db_conn() as conn:
        rows = fetch_all(
            conn,
            "SELECT c.*, p.name AS plot_name FROM spray_calculations c LEFT JOIN farm_plots p ON p.id = c.plot_id WHERE c.user_id = :uid ORDER BY c.created_at DESC LIMIT 40",
            {"uid": uid},
        )
    return jsonify({"status": "success", "calculations": serialize_rows(rows)}), 200


@modules_bp.route("/calculations", methods=["POST"])
@require_auth
def save_calculation():
    uid = request.current_user["id"]
    d = request.get_json(silent=True) or {}
    lang = str(d.get("language", "en")).lower()
    res = calculate_spray_dosage(
        is_healthy=bool(d.get("is_healthy", False)),
        severity_level=str(d.get("severity_level", "moderate")),
        area_value=float(d.get("area_value", 1.0)),
        area_unit=str(d.get("area_unit", "acre")),
        tank_liters=float(d.get("tank_liters", 15.0)),
        lang=lang,
    )
    with db_conn() as conn:
        cur = conn.execute(
            text(
                """
                INSERT INTO spray_calculations
                (user_id, plot_id, is_healthy, severity_level, area_value, area_unit, acres_equivalent,
                 tank_liters, total_water_liters, tanks_needed, per_tank_dose_ml, total_formulation_ml, product_guidance, estimated_cost_inr)
                VALUES (:uid, :pid, :ih, :sl, :av, :au, :ae, :tl, :tw, :tn, :pt, :tf, :pg, :ec)
                """
            ),
            {
                "uid": uid,
                "pid": d.get("plot_id") or None,
                "ih": 1 if d.get("is_healthy") else 0,
                "sl": str(d.get("severity_level", "moderate")),
                "av": float(d.get("area_value", 1.0)),
                "au": str(d.get("area_unit", "acre")),
                "ae": res["acres_equivalent"],
                "tl": res["tank_liters"],
                "tw": res["total_water_liters"],
                "tn": res["tanks_needed"],
                "pt": res["per_tank_dose_ml"],
                "tf": res["total_formulation_ml"],
                "pg": res["product_guidance"],
                "ec": res["estimated_cost_inr"],
            },
        )
        row = fetch_one(conn, "SELECT * FROM spray_calculations WHERE id = :id", {"id": cur.lastrowid})
    return jsonify({"status": "success", "calculation": serialize_row(row), **res}), 201


@modules_bp.route("/calculations/<int:calc_id>", methods=["DELETE"])
@require_auth
def delete_calculation(calc_id):
    uid = request.current_user["id"]
    with db_conn() as conn:
        conn.execute(text("DELETE FROM spray_calculations WHERE id = :id AND user_id = :uid"), {"id": calc_id, "uid": uid})
    return jsonify({"status": "success"}), 200


# ---------- WEATHER HISTORY ----------
@modules_bp.route("/weather/history", methods=["GET"])
def weather_history():
    district = request.args.get("district", "").strip().lower()
    with db_conn() as conn:
        if district:
            rows = fetch_all(
                conn,
                "SELECT * FROM weather_records WHERE LOWER(district) = :d ORDER BY recorded_at DESC LIMIT 30",
                {"d": district},
            )
        else:
            rows = fetch_all(conn, "SELECT * FROM weather_records ORDER BY recorded_at DESC LIMIT 30")
    return jsonify({"status": "success", "records": serialize_rows(rows)}), 200


# ---------- CALENDAR / ACTIVITIES ----------
@modules_bp.route("/activities", methods=["GET"])
@require_auth
def list_activities():
    uid = request.current_user["id"]
    with db_conn() as conn:
        rows = fetch_all(
            conn,
            """
            SELECT a.*, f.name AS farm_name, p.name AS plot_name
            FROM farm_activities a
            LEFT JOIN farms f ON f.id = a.farm_id
            LEFT JOIN farm_plots p ON p.id = a.plot_id
            WHERE a.user_id = :uid
            ORDER BY a.scheduled_date ASC, a.id DESC
            """,
            {"uid": uid},
        )
    return jsonify({"status": "success", "activities": serialize_rows(rows)}), 200


@modules_bp.route("/activities", methods=["POST"])
@require_auth
def create_activity():
    uid = request.current_user["id"]
    d = request.get_json(silent=True) or {}
    title = str(d.get("title", "")).strip()
    sched_date = d.get("scheduled_date")
    if not title or not sched_date:
        return jsonify({"status": "error", "message": "Title and scheduled date are required."}), 400
    with db_conn() as conn:
        res = conn.execute(
            text(
                "INSERT INTO farm_activities (user_id, farm_id, plot_id, title, activity_type, scheduled_date, scheduled_time, status, notes) "
                "VALUES (:uid, :fid, :pid, :t, :at, :sd, :st, :stat, :nt)"
            ),
            {
                "uid": uid,
                "fid": d.get("farm_id") or None,
                "pid": d.get("plot_id") or None,
                "t": title,
                "at": d.get("activity_type", "inspection"),
                "sd": sched_date,
                "st": d.get("scheduled_time") or None,
                "stat": d.get("status", "pending"),
                "nt": d.get("notes"),
            },
        )
        row = fetch_one(conn, "SELECT * FROM farm_activities WHERE id = :id", {"id": res.lastrowid})
    return jsonify({"status": "success", "activity": serialize_row(row)}), 201


@modules_bp.route("/activities/<int:act_id>", methods=["PUT"])
@require_auth
def update_activity(act_id):
    uid = request.current_user["id"]
    d = request.get_json(silent=True) or {}
    with db_conn() as conn:
        row = fetch_one(conn, "SELECT * FROM farm_activities WHERE id = :id AND user_id = :uid", {"id": act_id, "uid": uid})
        if not row:
            return jsonify({"status": "error", "message": "Activity not found."}), 404
        conn.execute(
            text(
                "UPDATE farm_activities SET title=:t, activity_type=:at, scheduled_date=:sd, status=:st, notes=:nt WHERE id=:id"
            ),
            {
                "id": act_id,
                "t": d.get("title", row["title"]),
                "at": d.get("activity_type", row["activity_type"]),
                "sd": d.get("scheduled_date", row["scheduled_date"]),
                "st": d.get("status", row["status"]),
                "nt": d.get("notes", row["notes"]),
            },
        )
        updated = fetch_one(conn, "SELECT * FROM farm_activities WHERE id = :id", {"id": act_id})
    return jsonify({"status": "success", "activity": serialize_row(updated)}), 200


@modules_bp.route("/activities/<int:act_id>", methods=["DELETE"])
@require_auth
def delete_activity(act_id):
    uid = request.current_user["id"]
    with db_conn() as conn:
        conn.execute(text("DELETE FROM farm_activities WHERE id = :id AND user_id = :uid"), {"id": act_id, "uid": uid})
    return jsonify({"status": "success"}), 200


# ---------- NOTIFICATIONS ----------
@modules_bp.route("/notifications", methods=["GET"])
@require_auth
def list_notifications():
    uid = request.current_user["id"]
    with db_conn() as conn:
        rows = fetch_all(conn, "SELECT * FROM notifications WHERE user_id = :uid ORDER BY created_at DESC LIMIT 50", {"uid": uid})
    unread = sum(1 for r in rows if not r["is_read"])
    return jsonify({"status": "success", "unread_count": unread, "notifications": serialize_rows(rows)}), 200


@modules_bp.route("/notifications/<int:nid>/read", methods=["PUT"])
@require_auth
def mark_notification_read(nid):
    uid = request.current_user["id"]
    with db_conn() as conn:
        conn.execute(text("UPDATE notifications SET is_read = 1 WHERE id = :id AND user_id = :uid"), {"id": nid, "uid": uid})
    return jsonify({"status": "success"}), 200


@modules_bp.route("/notifications/read-all", methods=["PUT"])
@require_auth
def mark_all_read():
    uid = request.current_user["id"]
    with db_conn() as conn:
        conn.execute(text("UPDATE notifications SET is_read = 1 WHERE user_id = :uid"), {"uid": uid})
    return jsonify({"status": "success"}), 200


# ---------- SMART ADVISORY ASSISTANT ----------
def _kb_assistant_reply(question: str, lang: str, crop_context: str = ""):
    q_low = (question + " " + crop_context).lower()
    is_kn = lang == "kn"
    best_match = None
    best_score = 0
    for rc in ADVISORY_DB.keys():
        tokens = [t.lower() for t in rc.replace("___", " ").replace("_", " ").split() if len(t) > 2]
        score = sum(1 for t in tokens if t in q_low)
        if score > best_score:
            best_score = score
            best_match = rc

    if best_match and best_score > 0:
        adv = get_advisory_for_class(best_match, lang=lang)
        if is_kn:
            return (
                f"**{adv['crop']} — {adv['disease']}** (ಪರಿಶೀಲಿತ ಕೃಷಿ ಜ್ಞಾನಕೋಶ):\n\n"
                f"**ಲಕ್ಷಣಗಳು:** {adv['symptoms']}\n\n"
                f"**ತಡೆಗಟ್ಟುವಿಕೆ:** {adv['prevention']}\n\n"
                f"**ಚಿಕಿತ್ಸೆ:** {adv['treatment']}\n\n"
                "ಸೂಚನೆ: ಗಂಭೀರ ಪ್ರಕರಣಗಳಲ್ಲಿ ಸ್ಥಳೀಯ ಕೃಷಿ ಅಧಿಕಾರಿಯನ್ನು ಸಂಪರ್ಕಿಸಿ.",
                best_match,
            )
        return (
            f"**{adv['crop']} — {adv['disease']}** (Verified Advisory Knowledge Base):\n\n"
            f"**Symptoms:** {adv['symptoms']}\n\n"
            f"**Prevention:** {adv['prevention']}\n\n"
            f"**Treatment:** {adv['treatment']}\n\n"
            "Note: Always follow product label instructions and consult your local agricultural extension office (KVK) for severe outbreaks.",
            best_match,
        )

    if is_kn:
        return (
            "ಬೆಳೆ ರೋಗಗಳ ಬಗ್ಗೆ ನಿಖರವಾದ ಸಲಹೆ ಪಡೆಯಲು ದಯವಿಟ್ಟು ಬೆಳೆಯ ಹೆಸರು (ಉದಾ: ಟೊಮ್ಯಾಟೊ, ಆಲೂಗಡ್ಡೆ, ದ್ರಾಕ್ಷಿ, ಮೆಕ್ಕೆಜೋಳ, ಸೇಬು) ಮತ್ತು ಲಕ್ಷಣಗಳನ್ನು ತಿಳಿಸಿ, ಅಥವಾ AI ಸ್ಕ್ಯಾನರ್‌ನಲ್ಲಿ ಎಲೆಯ ಫೋಟೋ ಅಪ್‌ಲೋಡ್ ಮಾಡಿ.",
            None,
        )
    return (
        "Please mention a supported crop (e.g., Tomato, Potato, Apple, Grape, Corn, Strawberry, Pepper, Peach, Cherry, Orange, Squash) and the symptoms you observe—or upload a leaf photo in the AI Disease Scanner for a visual diagnosis.",
        None,
    )


@modules_bp.route("/assistant/conversations", methods=["GET"])
@require_auth
def list_conversations():
    uid = request.current_user["id"]
    with db_conn() as conn:
        rows = fetch_all(conn, "SELECT * FROM assistant_conversations WHERE user_id = :uid ORDER BY created_at DESC LIMIT 20", {"uid": uid})
    return jsonify({"status": "success", "conversations": serialize_rows(rows)}), 200


@modules_bp.route("/assistant/conversations/<int:conv_id>", methods=["GET"])
@require_auth
def get_conversation(conv_id):
    uid = request.current_user["id"]
    with db_conn() as conn:
        conv = fetch_one(conn, "SELECT * FROM assistant_conversations WHERE id = :id AND user_id = :uid", {"id": conv_id, "uid": uid})
        if not conv:
            return jsonify({"status": "error", "message": "Conversation not found."}), 404
        msgs = fetch_all(conn, "SELECT * FROM assistant_messages WHERE conversation_id = :cid ORDER BY created_at ASC", {"cid": conv_id})
    return jsonify({"status": "success", "conversation": serialize_row(conv), "messages": serialize_rows(msgs)}), 200


@modules_bp.route("/assistant/chat", methods=["POST"])
def assistant_chat():
    d = request.get_json(silent=True) or {}
    message = str(d.get("message", "")).strip()
    lang = str(d.get("language", "en")).lower()
    crop_context = str(d.get("crop_context", "")).strip()
    conv_id = d.get("conversation_id")
    if not message:
        return jsonify({"status": "error", "message": "Message cannot be empty."}), 400

    provider = "advisory_kb"
    reply, matched_class = _kb_assistant_reply(message, lang, crop_context)
    active_user = get_current_user()
    active_role = "farmer"
    if active_user:
        uroles = set(active_user.get("roles", []))
        if "admin" in uroles:
            active_role = "admin"
        elif "expert" in uroles:
            active_role = "expert"

    # Primary AI provider: Gemini Free Tier (env: GEMINI_API_KEY)
    if gemini_service.is_configured():
        gem_reply, gem_provider = gemini_service.generate_chat_reply(
            message, lang=lang, crop_context=crop_context, role=active_role
        )
        if gem_reply:
            reply = gem_reply
            provider = gem_provider

    api_key = os.environ.get("OPENAI_API_KEY", "").strip()
    if provider == "advisory_kb" and api_key:
        try:
            body = json.dumps({
                "model": "gpt-4o-mini",
                "messages": [
                    {
                        "role": "system",
                        "content": (
                            f"You are KrishiRaksha agricultural advisor. Reply in {'Kannada' if lang == 'kn' else 'English'}. "
                            "Never invent pesticide dosages or unverified prescriptions. Distinguish verified guidance from general advice."
                        ),
                    },
                    {"role": "user", "content": f"{crop_context}\n{message}".strip()},
                ],
                "max_tokens": 450,
            }).encode("utf-8")
            req = urllib.request.Request(
                "https://api.openai.com/v1/chat/completions",
                data=body,
                headers={"Authorization": f"Bearer {api_key}", "Content-Type": "application/json"},
            )
            with urllib.request.urlopen(req, timeout=12) as resp:
                payload = json.loads(resp.read().decode("utf-8"))
            reply = payload["choices"][0]["message"]["content"]
            provider = "openai"
        except Exception:
            provider = "advisory_kb"

    user = get_current_user()
    if user:
        with db_conn() as conn:
            if not conv_id:
                cur = conn.execute(
                    text("INSERT INTO assistant_conversations (user_id, title, crop_context, language) VALUES (:uid, :t, :cc, :l)"),
                    {"uid": user["id"], "t": message[:80], "cc": crop_context or None, "l": lang},
                )
                conv_id = cur.lastrowid
            conn.execute(
                text("INSERT INTO assistant_messages (conversation_id, sender, content, provider) VALUES (:cid, 'user', :c, 'user')"),
                {"cid": conv_id, "c": message},
            )
            conn.execute(
                text("INSERT INTO assistant_messages (conversation_id, sender, content, provider) VALUES (:cid, 'assistant', :c, :p)"),
                {"cid": conv_id, "c": reply, "p": provider},
            )

    return jsonify({
        "status": "success",
        "conversation_id": conv_id,
        "reply": reply,
        "provider": provider,
        "matched_class": matched_class,
        "suggestions": (
            ["ಟೊಮ್ಯಾಟೊ ಎಲೆ ಚುಕ್ಕೆ ತಡೆಗಟ್ಟುವುದು ಹೇಗೆ?", "ಆಲೂಗಡ್ಡೆ ಬ್ಲೈಟ್ ಲಕ್ಷಣಗಳು ಯಾವುವು?", "ದ್ರಾಕ್ಷಿ ಬೂದಿ ರೋಗಕ್ಕೆ ಚಿಕಿತ್ಸೆ ಏನು?"]
            if lang == "kn"
            else ["How to prevent Tomato Early Blight?", "Symptoms of Potato Late Blight?", "How to manage Grape Powdery Mildew / Black Rot?"]
        ),
    }), 200


# ---------- MARKET INTELLIGENCE (TRUTHFUL SOURCE REPORTING) ----------
@modules_bp.route("/market/prices", methods=["GET"])
def market_prices():
    crop = request.args.get("crop", "").strip().lower()
    district = request.args.get("district", "").strip().lower()
    live_configured = bool(os.environ.get("AGMARKNET_API_KEY", "").strip())

    with db_conn() as conn:
        where = []
        params = {}
        if crop:
            where.append("LOWER(mp.crop_name) LIKE :crop")
            params["crop"] = f"%{crop}%"
        if district:
            where.append("LOWER(mp.district) LIKE :dist")
            params["dist"] = f"%{district}%"
        cond = f"WHERE {' AND '.join(where)}" if where else ""
        rows = fetch_all(
            conn,
            f"""
            SELECT mp.*, ms.name AS source_name, ms.is_live
            FROM market_prices mp
            JOIN market_data_sources ms ON ms.id = mp.source_id
            {cond}
            ORDER BY mp.recorded_date DESC, mp.crop_name ASC
            LIMIT 100
            """,
            params,
        )

    return jsonify({
        "status": "success",
        "is_live_configured": live_configured,
        "data_notice": (
            "Live AGMARKNET feed enabled."
            if live_configured
            else "Live AGMARKNET API key is not configured in .env. No fabricated live prices are displayed—configure AGMARKNET_API_KEY to enable real-time mandi rates."
        ),
        "prices": serialize_rows(rows),
    }), 200


# ---------- COMMUNITY & EXPERT ASSISTANCE ----------
@modules_bp.route("/community/posts", methods=["GET"])
def list_posts():
    with db_conn() as conn:
        posts = fetch_all(
            conn,
            """
            SELECT p.*, u.full_name AS author_name,
                   (SELECT COUNT(*) FROM community_comments c WHERE c.post_id = p.id) AS comments_count
            FROM community_posts p
            JOIN users u ON u.id = p.user_id
            WHERE p.deleted_at IS NULL
            ORDER BY p.created_at DESC
            LIMIT 50
            """,
        )
        for p in posts:
            p["comments"] = serialize_rows(
                fetch_all(
                    conn,
                    """
                    SELECT c.*, u.full_name AS author_name
                    FROM community_comments c
                    JOIN users u ON u.id = c.user_id
                    WHERE c.post_id = :pid
                    ORDER BY c.created_at ASC
                    """,
                    {"pid": p["id"]},
                )
            )
    return jsonify({"status": "success", "posts": serialize_rows(posts)}), 200


@modules_bp.route("/community/posts", methods=["POST"])
@require_auth
def create_post():
    uid = request.current_user["id"]
    d = request.get_json(silent=True) or {}
    title = str(d.get("title", "")).strip()
    body = str(d.get("body", "")).strip()
    if not title or not body:
        return jsonify({"status": "error", "message": "Title and question body are required."}), 400
    with db_conn() as conn:
        res = conn.execute(
            text("INSERT INTO community_posts (user_id, title, body, crop_tag) VALUES (:uid, :t, :b, :ct)"),
            {"uid": uid, "t": title, "b": body, "ct": d.get("crop_tag")},
        )
        post = fetch_one(conn, "SELECT * FROM community_posts WHERE id = :id", {"id": res.lastrowid})
    return jsonify({"status": "success", "post": serialize_row(post)}), 201


@modules_bp.route("/community/posts/<int:post_id>/comments", methods=["POST"])
@require_auth
def add_comment(post_id):
    uid = request.current_user["id"]
    roles = set(request.current_user.get("roles", []))
    is_expert = 1 if roles.intersection({"expert", "admin"}) else 0
    d = request.get_json(silent=True) or {}
    body = str(d.get("body", "")).strip()
    if not body:
        return jsonify({"status": "error", "message": "Comment cannot be empty."}), 400
    with db_conn() as conn:
        conn.execute(
            text("INSERT INTO community_comments (post_id, user_id, body, is_expert_reply) VALUES (:pid, :uid, :b, :ie)"),
            {"pid": post_id, "uid": uid, "b": body, "ie": is_expert},
        )
        if is_expert:
            conn.execute(text("UPDATE community_posts SET is_expert_verified = 1 WHERE id = :pid"), {"pid": post_id})
    return jsonify({"status": "success", "message": "Reply posted."}), 201


@modules_bp.route("/community/posts/<int:post_id>/vote", methods=["POST"])
@require_auth
def vote_post(post_id):
    with db_conn() as conn:
        conn.execute(text("UPDATE community_posts SET upvotes = upvotes + 1 WHERE id = :pid"), {"pid": post_id})
    return jsonify({"status": "success"}), 200


@modules_bp.route("/assistant/status", methods=["GET"])
def assistant_status():
    return jsonify({
        "status": "success",
        "gemini_configured": gemini_service.is_configured(),
        "openai_configured": bool(os.environ.get("OPENAI_API_KEY", "").strip()),
        "fallback": "advisory_kb",
    }), 200


@modules_bp.route("/assistant/action-plan", methods=["POST"])
def assistant_action_plan():
    d = request.get_json(silent=True) or {}
    crop = str(d.get("crop", "Crop")).strip()
    disease = str(d.get("disease", "Condition")).strip()
    severity_pct = float(d.get("severity_percentage", 0.0))
    district = str(d.get("district", "bengaluru")).strip()
    lang = str(d.get("language", "en")).lower()

    w = get_weather_outbreak_risk(district=district, is_healthy=("healthy" in disease.lower()), lang=lang)
    weather_summary = f"{w['district']}: {w['temperature_c']}°C, {w['humidity_pct']}% humidity, rain prob {w['rain_prob_24h']}%, {w['risk_label']}. {w['spray_window_advice']}"

    if gemini_service.is_configured():
        plan_text, prov = gemini_service.generate_action_plan(crop, disease, severity_pct, weather_summary, lang=lang)
        if plan_text:
            return jsonify({"status": "success", "provider": prov, "weather": w, "action_plan": plan_text}), 200

    fallback = (
        f"1. ಹವಾಮಾನ: {w['risk_label']} ({w['spray_window_advice']})\n2. ಸೋಂಕಿತ ಭಾಗ: {severity_pct}%.\n3. ಶಿಫಾರಸು ಮಾಡಿದ ತಡೆಗಟ್ಟುವಿಕೆ ಮತ್ತು ಚಿಕಿತ್ಸಾ ಕ್ರಮಗಳನ್ನು ಅನುಸರಿಸಿ.\n4. ಗಂಭೀರವಾಗಿದ್ದರೆ ಕೃಷಿ ಕೇಂದ್ರವನ್ನು ಸಂಪರ್ಕಿಸಿ."
        if lang == "kn"
        else f"1. Weather: {w['risk_label']} — {w['spray_window_advice']}\n2. Estimated severity: {severity_pct}% leaf area.\n3. Follow the advisory prevention & treatment steps carefully.\n4. Re-scan in 5–7 days to monitor recovery."
    )
    return jsonify({"status": "success", "provider": "advisory_kb", "weather": w, "action_plan": fallback}), 200


@modules_bp.route("/community/posts/<int:post_id>/ai-hint", methods=["POST"])
def community_ai_hint(post_id):
    lang = str((request.get_json(silent=True) or {}).get("language", "en")).lower()
    with db_conn() as conn:
        post = fetch_one(conn, "SELECT title, body, crop_tag FROM community_posts WHERE id = :pid AND deleted_at IS NULL", {"pid": post_id})
    if not post:
        return jsonify({"status": "error", "message": "Post not found."}), 404
    if gemini_service.is_configured():
        hint, prov = gemini_service.generate_community_hint(post["title"], post["body"], post.get("crop_tag") or "", lang=lang)
        if hint:
            return jsonify({
                "status": "success",
                "provider": prov,
                "is_expert_verified": False,
                "hint": hint,
            }), 200
    kb_reply, _ = _kb_assistant_reply(f"{post['title']} {post['body']}", lang, post.get("crop_tag") or "")
    return jsonify({"status": "success", "provider": "advisory_kb", "is_expert_verified": False, "hint": kb_reply}), 200


@modules_bp.route("/community/posts/<int:post_id>/report", methods=["POST"])
@require_auth
def report_post(post_id):
    uid = request.current_user["id"]
    d = request.get_json(silent=True) or {}
    reason = str(d.get("reason", "Inappropriate content")).strip()[:240]
    with db_conn() as conn:
        conn.execute(
            text("INSERT INTO content_reports (post_id, reporter_id, reason) VALUES (:pid, :uid, :r)"),
            {"pid": post_id, "uid": uid, "r": reason},
        )
    return jsonify({"status": "success", "message": "Report submitted."}), 201
