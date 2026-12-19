# -*- coding: utf-8 -*-
"""Scan persistence, history, feedback, recovery tracking, and bilingual report generation."""

import base64
import json
import os
import uuid
import html as html_mod
from flask import Blueprint, request, jsonify, Response
from sqlalchemy import text
from .db import STORAGE_DIR, db_conn, fetch_all, fetch_one, serialize_row, serialize_rows
from .auth import require_auth, get_current_user, log_audit
from advisory.advisory_data import get_advisory_for_class

scans_bp = Blueprint("scans_bp", __name__, url_prefix="/api")


def persist_scan_to_db(result_dict, raw_image_bytes, filename="upload.jpg", plot_id=None, crop_cycle_id=None):
    """
    Saves a completed AI diagnosis into MySQL + managed storage.
    Works for authenticated users (and skips silently if DB is unavailable).
    Returns scan_id or None.
    """
    user = get_current_user()
    if not user:
        return None

    uid = user["id"]
    ext = os.path.splitext(filename)[1].lower()
    if ext not in (".jpg", ".jpeg", ".png", ".webp"):
        ext = ".jpg"

    scan_rel_path = f"scans/{uuid.uuid4().hex}{ext}"
    with open(os.path.join(STORAGE_DIR, scan_rel_path), "wb") as f:
        f.write(raw_image_bytes)

    grad_rel_path = None
    grad_uri = result_dict.get("gradcam_image")
    if grad_uri and "," in grad_uri:
        try:
            grad_bytes = base64.b64decode(grad_uri.split(",", 1)[1])
            grad_rel_path = f"gradcam/{uuid.uuid4().hex}.jpg"
            with open(os.path.join(STORAGE_DIR, grad_rel_path), "wb") as f:
                f.write(grad_bytes)
        except Exception:
            grad_rel_path = None

    try:
        with db_conn() as conn:
            farm_id = None
            if plot_id:
                prow = fetch_one(
                    conn,
                    "SELECT p.id, p.farm_id FROM farm_plots p JOIN farms f ON f.id = p.farm_id WHERE p.id = :pid AND f.user_id = :uid AND p.deleted_at IS NULL",
                    {"pid": int(plot_id), "uid": uid},
                )
                if prow:
                    farm_id = prow["farm_id"]
                else:
                    plot_id = None

            cls_row = fetch_one(conn, "SELECT id FROM disease_classes WHERE raw_class = :rc", {"rc": result_dict["raw_class"]})
            res = conn.execute(
                text(
                    """
                    INSERT INTO disease_scans
                    (user_id, farm_id, plot_id, crop_cycle_id, disease_class_id, raw_class, crop_name, disease_name,
                     is_healthy, confidence, confidence_percentage, confidence_tier, is_low_confidence, language, image_path)
                    VALUES (:uid, :fid, :pid, :cid, :dcid, :rc, :crop, :dis, :ih, :conf, :cp, :tier, :ilc, :lang, :ip)
                    """
                ),
                {
                    "uid": uid,
                    "fid": farm_id,
                    "pid": int(plot_id) if plot_id else None,
                    "cid": int(crop_cycle_id) if crop_cycle_id else None,
                    "dcid": cls_row["id"] if cls_row else None,
                    "rc": result_dict["raw_class"],
                    "crop": result_dict["crop"],
                    "dis": result_dict["disease"],
                    "ih": 1 if result_dict["is_healthy"] else 0,
                    "conf": float(result_dict["confidence"]),
                    "cp": float(result_dict["confidence_percentage"]),
                    "tier": result_dict.get("confidence_tier", "moderate"),
                    "ilc": 1 if result_dict.get("is_low_confidence") else 0,
                    "lang": result_dict.get("language", "en"),
                    "ip": scan_rel_path,
                },
            )
            scan_id = res.lastrowid

            for idx, alt in enumerate(result_dict.get("top_predictions", []), start=1):
                conn.execute(
                    text(
                        "INSERT INTO scan_predictions (scan_id, rank_order, raw_class, crop_name, disease_name, confidence_percentage) "
                        "VALUES (:sid, :rk, :rc, :crop, :dis, :cp)"
                    ),
                    {
                        "sid": scan_id,
                        "rk": idx,
                        "rc": alt["class_name"],
                        "crop": alt["crop"],
                        "dis": alt["disease"],
                        "cp": float(alt["confidence_percentage"]),
                    },
                )

            qual = result_dict.get("quality") or {}
            qm = qual.get("metrics") or {}
            conn.execute(
                text(
                    "INSERT INTO image_quality_reports (scan_id, quality_score, sharpness, brightness, foliage_ratio, width, height, warnings_json) "
                    "VALUES (:sid, :qs, :sh, :br, :fr, :w, :h, :wj)"
                ),
                {
                    "sid": scan_id,
                    "qs": int(qual.get("quality_score", 0)),
                    "sh": qm.get("sharpness"),
                    "br": qm.get("brightness"),
                    "fr": qm.get("foliage_ratio"),
                    "w": qm.get("width"),
                    "h": qm.get("height"),
                    "wj": json.dumps(qual.get("warnings", []), ensure_ascii=False),
                },
            )

            sev = result_dict.get("severity") or {}
            conn.execute(
                text(
                    "INSERT INTO severity_reports (scan_id, infected_percentage, severity_level, severity_label) "
                    "VALUES (:sid, :ip, :sl, :lab)"
                ),
                {
                    "sid": scan_id,
                    "ip": float(sev.get("infected_percentage", 0.0)),
                    "sl": sev.get("severity_level", "unknown"),
                    "lab": sev.get("severity_label", ""),
                },
            )

            if grad_rel_path:
                conn.execute(
                    text("INSERT INTO gradcam_assets (scan_id, image_path) VALUES (:sid, :ip)"),
                    {"sid": scan_id, "ip": grad_rel_path},
                )

            # Create alert notification for severe/low-confidence detections
            if (not result_dict["is_healthy"]) and float(sev.get("infected_percentage", 0)) >= 25.0:
                conn.execute(
                    text(
                        "INSERT INTO notifications (user_id, title, message, category) VALUES (:uid, :t, :m, 'alert')"
                    ),
                    {
                        "uid": uid,
                        "t": f"Disease Alert: {result_dict['crop']}",
                        "m": f"{result_dict['disease']} detected with {sev.get('infected_percentage')}% affected leaf area. Review treatment guidance promptly.",
                    },
                )

            log_audit(conn, uid, "SCAN_CREATED", "disease_scan", scan_id, result_dict["raw_class"])
            return scan_id
    except Exception:
        return None


@scans_bp.route("/scans", methods=["GET"])
@require_auth
def list_scans():
    uid = request.current_user["id"]
    crop = request.args.get("crop", "").strip()
    status = request.args.get("status", "").strip().lower()
    limit = min(100, max(1, request.args.get("limit", 50, type=int)))

    where = ["s.user_id = :uid", "s.deleted_at IS NULL"]
    params = {"uid": uid, "lim": limit}
    if crop:
        where.append("s.crop_name LIKE :crop")
        params["crop"] = f"%{crop}%"
    if status == "healthy":
        where.append("s.is_healthy = 1")
    elif status == "diseased":
        where.append("s.is_healthy = 0")

    sql = f"""
        SELECT s.*,
               sr.infected_percentage, sr.severity_level, sr.severity_label,
               iq.quality_score,
               ga.image_path AS gradcam_path,
               f.name AS farm_name,
               p.name AS plot_name
        FROM disease_scans s
        LEFT JOIN severity_reports sr ON sr.scan_id = s.id
        LEFT JOIN image_quality_reports iq ON iq.scan_id = s.id
        LEFT JOIN gradcam_assets ga ON ga.scan_id = s.id
        LEFT JOIN farms f ON f.id = s.farm_id
        LEFT JOIN farm_plots p ON p.id = s.plot_id
        WHERE {' AND '.join(where)}
        ORDER BY s.created_at DESC
        LIMIT :lim
    """
    with db_conn() as conn:
        rows = fetch_all(conn, sql, params)
    return jsonify({"status": "success", "scans": serialize_rows(rows)}), 200


@scans_bp.route("/scans/<int:scan_id>", methods=["GET"])
@require_auth
def get_scan(scan_id):
    uid = request.current_user["id"]
    roles = set(request.current_user.get("roles", []))
    lang = request.args.get("lang", "en").lower()
    with db_conn() as conn:
        scan = fetch_one(
            conn,
            """
            SELECT s.*, sr.infected_percentage, sr.severity_level, sr.severity_label,
                   iq.quality_score, iq.sharpness, iq.brightness, iq.foliage_ratio,
                   ga.image_path AS gradcam_path, f.name AS farm_name, p.name AS plot_name
            FROM disease_scans s
            LEFT JOIN severity_reports sr ON sr.scan_id = s.id
            LEFT JOIN image_quality_reports iq ON iq.scan_id = s.id
            LEFT JOIN gradcam_assets ga ON ga.scan_id = s.id
            LEFT JOIN farms f ON f.id = s.farm_id
            LEFT JOIN farm_plots p ON p.id = s.plot_id
            WHERE s.id = :sid AND s.deleted_at IS NULL
            """,
            {"sid": scan_id},
        )
        if not scan:
            return jsonify({"status": "error", "message": "Scan not found."}), 404
        if scan["user_id"] != uid and not roles.intersection({"expert", "admin"}):
            return jsonify({"status": "error", "message": "Forbidden."}), 403
        preds = fetch_all(conn, "SELECT * FROM scan_predictions WHERE scan_id = :sid ORDER BY rank_order", {"sid": scan_id})
        fb = fetch_all(conn, "SELECT * FROM scan_feedback WHERE scan_id = :sid ORDER BY created_at DESC", {"sid": scan_id})

    payload = serialize_row(scan)
    payload["top_predictions"] = serialize_rows(preds)
    payload["feedback"] = serialize_rows(fb)
    payload["advisory"] = get_advisory_for_class(scan["raw_class"], lang=lang)
    return jsonify({"status": "success", "scan": payload}), 200


@scans_bp.route("/scans/<int:scan_id>", methods=["DELETE"])
@require_auth
def delete_scan(scan_id):
    uid = request.current_user["id"]
    with db_conn() as conn:
        res = conn.execute(
            text("UPDATE disease_scans SET deleted_at = UTC_TIMESTAMP() WHERE id = :sid AND user_id = :uid AND deleted_at IS NULL"),
            {"sid": scan_id, "uid": uid},
        )
        if res.rowcount == 0:
            return jsonify({"status": "error", "message": "Scan not found."}), 404
        log_audit(conn, uid, "SCAN_DELETE", "disease_scan", scan_id)
    return jsonify({"status": "success", "message": "Scan deleted."}), 200


@scans_bp.route("/scans/<int:scan_id>/feedback", methods=["POST"])
@require_auth
def submit_feedback(scan_id):
    uid = request.current_user["id"]
    d = request.get_json(silent=True) or {}
    corrected_class = str(d.get("corrected_class", "")).strip() or None
    comment = str(d.get("comment", "")).strip() or None
    with db_conn() as conn:
        scan = fetch_one(conn, "SELECT id FROM disease_scans WHERE id = :sid AND user_id = :uid AND deleted_at IS NULL", {"sid": scan_id, "uid": uid})
        if not scan:
            return jsonify({"status": "error", "message": "Scan not found."}), 404
        conn.execute(
            text("INSERT INTO scan_feedback (scan_id, user_id, corrected_class, comment) VALUES (:sid, :uid, :cc, :cm)"),
            {"sid": scan_id, "uid": uid, "cc": corrected_class, "cm": comment},
        )
        conn.execute(text("UPDATE disease_scans SET expert_status = 'flagged' WHERE id = :sid"), {"sid": scan_id})
        log_audit(conn, uid, "SCAN_FEEDBACK", "disease_scan", scan_id, corrected_class or comment)
    return jsonify({"status": "success", "message": "Feedback submitted for expert review."}), 201


@scans_bp.route("/recovery", methods=["GET"])
@require_auth
def get_recovery():
    """Groups compatible scans (same plot/crop) to compute truthful severity progression."""
    uid = request.current_user["id"]
    with db_conn() as conn:
        scans = fetch_all(
            conn,
            """
            SELECT s.id, s.crop_name, s.disease_name, s.raw_class, s.is_healthy,
                   s.plot_id, COALESCE(p.name, 'Unassigned Plot') AS plot_name,
                   COALESCE(sr.infected_percentage, 0) AS severity_pct,
                   s.created_at
            FROM disease_scans s
            LEFT JOIN severity_reports sr ON sr.scan_id = s.id
            LEFT JOIN farm_plots p ON p.id = s.plot_id
            WHERE s.user_id = :uid AND s.deleted_at IS NULL
            ORDER BY s.created_at ASC
            """,
            {"uid": uid},
        )
        manual_obs = fetch_all(
            conn,
            "SELECT * FROM recovery_records WHERE user_id = :uid ORDER BY observed_at DESC",
            {"uid": uid},
        )

    groups = {}
    for s in scans:
        key = f"{s['plot_name']}::{s['crop_name']}"
        groups.setdefault(key, []).append(serialize_row(s))

    timelines = []
    for key, items in groups.items():
        plot_name, crop_name = key.split("::", 1)
        baseline = items[0]
        latest = items[-1]
        delta = round(float(latest["severity_pct"]) - float(baseline["severity_pct"]), 1)
        if len(items) < 2:
            trend = "baseline"
        elif delta <= -2.0:
            trend = "improving"
        elif delta >= 2.0:
            trend = "worsening"
        else:
            trend = "stable"
        timelines.append({
            "plot_name": plot_name,
            "crop_name": crop_name,
            "scans_count": len(items),
            "baseline_severity": float(baseline["severity_pct"]),
            "latest_severity": float(latest["severity_pct"]),
            "severity_delta": delta,
            "trend": trend,
            "points": items,
        })

    return jsonify({
        "status": "success",
        "timelines": timelines,
        "observations": serialize_rows(manual_obs),
    }), 200


@scans_bp.route("/recovery/observations", methods=["POST"])
@require_auth
def add_recovery_observation():
    uid = request.current_user["id"]
    d = request.get_json(silent=True) or {}
    with db_conn() as conn:
        res = conn.execute(
            text(
                "INSERT INTO recovery_records (user_id, plot_id, crop_name, disease_name, severity_pct, status, notes) "
                "VALUES (:uid, :pid, :cn, :dn, :sp, :st, :nt)"
            ),
            {
                "uid": uid,
                "pid": d.get("plot_id") or None,
                "cn": str(d.get("crop_name", "Crop")).strip(),
                "dn": str(d.get("disease_name", "Monitoring")).strip(),
                "sp": float(d.get("severity_pct", 0.0)),
                "st": str(d.get("status", "monitoring")),
                "nt": d.get("notes"),
            },
        )
        row = fetch_one(conn, "SELECT * FROM recovery_records WHERE id = :id", {"id": res.lastrowid})
    return jsonify({"status": "success", "observation": serialize_row(row)}), 201


@scans_bp.route("/reports/generate", methods=["POST"])
def generate_report():
    """Generates a printable bilingual HTML diagnosis report (supports browser Save-as-PDF with full Kannada Unicode)."""
    d = request.get_json(silent=True) or {}
    lang = str(d.get("language", "en")).lower()
    is_kn = lang == "kn"
    crop = html_mod.escape(str(d.get("crop", "Unknown")))
    disease = html_mod.escape(str(d.get("disease", "Unknown")))
    conf = html_mod.escape(str(d.get("confidence_percentage", 0)))
    sev = html_mod.escape(str(d.get("severity_percentage", 0)))
    sev_label = html_mod.escape(str(d.get("severity_label", "")))
    adv = d.get("advisory") or {}
    ref = f"KR-{uuid.uuid4().hex[:8].upper()}"

    def esc(val):
        return html_mod.escape(str(val or "")).replace("\n", "<br/>")

    orig_img = d.get("original_image") or ""
    grad_img = d.get("gradcam_image") or ""
    img_block = ""
    if orig_img.startswith("data:image/"):
        img_block += f'<div><h4>{"ಮೂಲ ಎಲೆಯ ಚಿತ್ರ" if is_kn else "Original Leaf Photo"}</h4><img src="{orig_img}" style="max-height:220px;border-radius:10px;border:1px solid #d7e2d9"/></div>'
    if grad_img.startswith("data:image/"):
        img_block += f'<div><h4>{"AI ಹೀಟ್‌ಮ್ಯಾಪ್ (Grad-CAM)" if is_kn else "AI Attention Map (Grad-CAM)"}</h4><img src="{grad_img}" style="max-height:220px;border-radius:10px;border:1px solid #d7e2d9"/></div>'

    html = f"""<!DOCTYPE html>
<html lang="{lang}">
<head>
<meta charset="UTF-8"/>
<title>KrishiRaksha Report {ref}</title>
<style>
  body{{font-family:'Segoe UI','Noto Sans Kannada',sans-serif;background:#f7f8f2;color:#17251d;padding:24px;max-width:860px;margin:0 auto}}
  .card{{background:#fff;border:1px solid #e1e8e2;border-radius:14px;padding:20px;margin-bottom:16px}}
  .hdr{{background:#174d35;color:#fff;padding:22px;border-radius:14px;margin-bottom:16px}}
  .grid{{display:flex;gap:18px;flex-wrap:wrap}}
  .badge{{display:inline-block;padding:4px 12px;border-radius:999px;background:#e8f5e9;color:#174d35;font-weight:600;font-size:13px}}
  @media print{{body{{background:#fff;padding:0}} .no-print{{display:none}}}}
</style>
</head>
<body>
  <div class="no-print" style="margin-bottom:12px;text-align:right">
    <button onclick="window.print()" style="background:#174d35;color:#fff;border:none;padding:10px 18px;border-radius:8px;cursor:pointer;font-weight:600">
      {"ಮುದ್ರಿಸಿ / PDF ಉಳಿಸಿ" if is_kn else "Print / Save as PDF"}
    </button>
  </div>
  <div class="hdr">
    <h1 style="margin:0 0 6px 0">KrishiRaksha (ಕೃಷಿರಕ್ಷಾ)</h1>
    <div style="opacity:.9">{"AI ಬೆಳೆ ರೋಗ ನಿರ್ಣಯ ವರದಿ" if is_kn else "AI Crop Disease Diagnosis Report"} • Ref: {ref}</div>
  </div>
  <div class="card">
    <h2 style="margin-top:0;color:#174d35">{crop} — {disease}</h2>
    <span class="badge">{"ವಿಶ್ವಾಸಾರ್ಹತೆ" if is_kn else "Confidence"}: {conf}%</span>
    <span class="badge" style="margin-left:8px">{"ಸೋಂಕಿತ ಭಾಗ" if is_kn else "Severity"}: {sev}% ({sev_label})</span>
  </div>
  {f'<div class="card"><div class="grid">{img_block}</div></div>' if img_block else ''}
  <div class="card"><h3>{"ವಿವರಣೆ" if is_kn else "Overview"}</h3><p>{esc(adv.get("overview"))}</p>
    <h3>{"ಲಕ್ಷಣಗಳು" if is_kn else "Symptoms"}</h3><p>{esc(adv.get("symptoms"))}</p>
    <h3>{"ಕಾರಣಗಳು ಮತ್ತು ಹರಡುವಿಕೆ" if is_kn else "Causes & Spread"}</h3><p>{esc(adv.get("causes"))}<br/><br/>{esc(adv.get("spread"))}</p>
    <h3>{"ತಡೆಗಟ್ಟುವಿಕೆ" if is_kn else "Prevention"}</h3><p>{esc(adv.get("prevention"))}</p>
    <h3>{"ಚಿಕಿತ್ಸೆ ಮತ್ತು ಮುನ್ನೆಚ್ಚರಿಕೆ" if is_kn else "Treatment & Precautions"}</h3><p>{esc(adv.get("treatment"))}<br/><br/>{esc(adv.get("precautions"))}</p>
  </div>
  <div style="font-size:12px;color:#647067;text-align:center">
    {"ಗಮನಿಸಿ: ಈ AI ವರದಿಯು ಮಾರ್ಗದರ್ಶನಕ್ಕಾಗಿ ಮಾತ್ರ. ಗಂಭೀರ ಪ್ರಕರಣಗಳಲ್ಲಿ ಸ್ಥಳೀಯ ಕೃಷಿ ತಜ್ಞರನ್ನು ಸಂಪರ್ಕಿಸಿ." if is_kn else "Disclaimer: AI diagnosis and Grad-CAM heatmaps are advisory indicators only, not a substitute for certified agronomist inspection."}
  </div>
</body></html>"""
    return Response(html, mimetype="text/html; charset=utf-8")
