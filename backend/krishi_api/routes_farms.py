# -*- coding: utf-8 -*-
"""Farm, Plot, and Crop Cycle CRUD endpoints with strict ownership enforcement."""

from flask import Blueprint, request, jsonify
from sqlalchemy import text
from .db import db_conn, fetch_all, fetch_one, serialize_row, serialize_rows
from .auth import require_auth, log_audit

farms_bp = Blueprint("farms_bp", __name__, url_prefix="/api")


@farms_bp.route("/farms", methods=["GET"])
@require_auth
def list_farms():
    uid = request.current_user["id"]
    with db_conn() as conn:
        farms = fetch_all(
            conn,
            """
            SELECT f.*,
              (SELECT COUNT(*) FROM farm_plots p WHERE p.farm_id = f.id AND p.deleted_at IS NULL) AS plots_count,
              (SELECT COUNT(*) FROM disease_scans s WHERE s.farm_id = f.id AND s.deleted_at IS NULL) AS scans_count
            FROM farms f
            WHERE f.user_id = :uid AND f.deleted_at IS NULL
            ORDER BY f.created_at DESC
            """,
            {"uid": uid},
        )
    return jsonify({"status": "success", "farms": serialize_rows(farms)}), 200


@farms_bp.route("/farms", methods=["POST"])
@require_auth
def create_farm():
    uid = request.current_user["id"]
    d = request.get_json(silent=True) or {}
    name = str(d.get("name", "")).strip()
    if not name:
        return jsonify({"status": "error", "message": "Farm name is required."}), 400
    with db_conn() as conn:
        res = conn.execute(
            text(
                "INSERT INTO farms (user_id, name, location, district, state, area_value, area_unit, soil_type, irrigation_type, description) "
                "VALUES (:uid, :n, :loc, :dist, :st, :av, :au, :soil, :irr, :desc)"
            ),
            {
                "uid": uid,
                "n": name,
                "loc": d.get("location"),
                "dist": str(d.get("district", "bengaluru")).strip().lower(),
                "st": d.get("state", "Karnataka"),
                "av": float(d.get("area_value", 1.0)),
                "au": d.get("area_unit", "acre"),
                "soil": d.get("soil_type"),
                "irr": d.get("irrigation_type"),
                "desc": d.get("description"),
            },
        )
        fid = res.lastrowid
        log_audit(conn, uid, "FARM_CREATE", "farm", fid, name)
        farm = fetch_one(conn, "SELECT * FROM farms WHERE id = :id", {"id": fid})
    return jsonify({"status": "success", "farm": serialize_row(farm)}), 201


@farms_bp.route("/farms/<int:farm_id>", methods=["GET"])
@require_auth
def get_farm(farm_id):
    uid = request.current_user["id"]
    with db_conn() as conn:
        farm = fetch_one(conn, "SELECT * FROM farms WHERE id = :id AND user_id = :uid AND deleted_at IS NULL", {"id": farm_id, "uid": uid})
        if not farm:
            return jsonify({"status": "error", "message": "Farm not found."}), 404
        plots = fetch_all(
            conn,
            "SELECT * FROM farm_plots WHERE farm_id = :fid AND deleted_at IS NULL ORDER BY created_at DESC",
            {"fid": farm_id},
        )
        for p in plots:
            p["cycles"] = serialize_rows(
                fetch_all(conn, "SELECT * FROM crop_cycles WHERE plot_id = :pid ORDER BY start_date DESC", {"pid": p["id"]})
            )
    payload = serialize_row(farm)
    payload["plots"] = serialize_rows(plots)
    return jsonify({"status": "success", "farm": payload}), 200


@farms_bp.route("/farms/<int:farm_id>", methods=["PUT"])
@require_auth
def update_farm(farm_id):
    uid = request.current_user["id"]
    d = request.get_json(silent=True) or {}
    with db_conn() as conn:
        farm = fetch_one(conn, "SELECT * FROM farms WHERE id = :id AND user_id = :uid AND deleted_at IS NULL", {"id": farm_id, "uid": uid})
        if not farm:
            return jsonify({"status": "error", "message": "Farm not found."}), 404
        conn.execute(
            text(
                "UPDATE farms SET name=:n, location=:loc, district=:dist, state=:st, area_value=:av, area_unit=:au, "
                "soil_type=:soil, irrigation_type=:irr, description=:desc WHERE id=:id"
            ),
            {
                "id": farm_id,
                "n": str(d.get("name", farm["name"])).strip(),
                "loc": d.get("location", farm["location"]),
                "dist": str(d.get("district", farm["district"])).strip().lower(),
                "st": d.get("state", farm["state"]),
                "av": float(d.get("area_value", farm["area_value"])),
                "au": d.get("area_unit", farm["area_unit"]),
                "soil": d.get("soil_type", farm["soil_type"]),
                "irr": d.get("irrigation_type", farm["irrigation_type"]),
                "desc": d.get("description", farm["description"]),
            },
        )
        updated = fetch_one(conn, "SELECT * FROM farms WHERE id = :id", {"id": farm_id})
    return jsonify({"status": "success", "farm": serialize_row(updated)}), 200


@farms_bp.route("/farms/<int:farm_id>", methods=["DELETE"])
@require_auth
def delete_farm(farm_id):
    uid = request.current_user["id"]
    with db_conn() as conn:
        res = conn.execute(
            text("UPDATE farms SET deleted_at = UTC_TIMESTAMP() WHERE id = :id AND user_id = :uid AND deleted_at IS NULL"),
            {"id": farm_id, "uid": uid},
        )
        if res.rowcount == 0:
            return jsonify({"status": "error", "message": "Farm not found."}), 404
        log_audit(conn, uid, "FARM_DELETE", "farm", farm_id)
    return jsonify({"status": "success", "message": "Farm removed."}), 200


@farms_bp.route("/farms/<int:farm_id>/plots", methods=["GET"])
@require_auth
def list_plots(farm_id):
    uid = request.current_user["id"]
    with db_conn() as conn:
        farm = fetch_one(conn, "SELECT id FROM farms WHERE id = :id AND user_id = :uid AND deleted_at IS NULL", {"id": farm_id, "uid": uid})
        if not farm:
            return jsonify({"status": "error", "message": "Farm not found."}), 404
        plots = fetch_all(conn, "SELECT * FROM farm_plots WHERE farm_id = :fid AND deleted_at IS NULL ORDER BY created_at DESC", {"fid": farm_id})
    return jsonify({"status": "success", "plots": serialize_rows(plots)}), 200


@farms_bp.route("/plots", methods=["GET"])
@require_auth
def list_all_user_plots():
    uid = request.current_user["id"]
    with db_conn() as conn:
        plots = fetch_all(
            conn,
            """
            SELECT p.*, f.name AS farm_name, f.district AS farm_district
            FROM farm_plots p
            JOIN farms f ON f.id = p.farm_id
            WHERE f.user_id = :uid AND f.deleted_at IS NULL AND p.deleted_at IS NULL
            ORDER BY f.name, p.name
            """,
            {"uid": uid},
        )
    return jsonify({"status": "success", "plots": serialize_rows(plots)}), 200


@farms_bp.route("/farms/<int:farm_id>/plots", methods=["POST"])
@require_auth
def create_plot(farm_id):
    uid = request.current_user["id"]
    d = request.get_json(silent=True) or {}
    name = str(d.get("name", "")).strip()
    crop_type = str(d.get("crop_type", "")).strip()
    if not name or not crop_type:
        return jsonify({"status": "error", "message": "Plot name and crop type are required."}), 400
    with db_conn() as conn:
        farm = fetch_one(conn, "SELECT id FROM farms WHERE id = :id AND user_id = :uid AND deleted_at IS NULL", {"id": farm_id, "uid": uid})
        if not farm:
            return jsonify({"status": "error", "message": "Farm not found."}), 404
        res = conn.execute(
            text(
                "INSERT INTO farm_plots (farm_id, name, crop_type, crop_variety, sowing_date, expected_harvest_date, area_value, area_unit, growth_stage, irrigation_method) "
                "VALUES (:fid, :n, :ct, :cv, :sd, :ehd, :av, :au, :gs, :im)"
            ),
            {
                "fid": farm_id,
                "n": name,
                "ct": crop_type,
                "cv": d.get("crop_variety"),
                "sd": d.get("sowing_date") or None,
                "ehd": d.get("expected_harvest_date") or None,
                "av": float(d.get("area_value", 0.5)),
                "au": d.get("area_unit", "acre"),
                "gs": d.get("growth_stage"),
                "im": d.get("irrigation_method"),
            },
        )
        plot = fetch_one(conn, "SELECT * FROM farm_plots WHERE id = :id", {"id": res.lastrowid})
    return jsonify({"status": "success", "plot": serialize_row(plot)}), 201


@farms_bp.route("/plots/<int:plot_id>", methods=["PUT"])
@require_auth
def update_plot(plot_id):
    uid = request.current_user["id"]
    d = request.get_json(silent=True) or {}
    with db_conn() as conn:
        plot = fetch_one(
            conn,
            "SELECT p.* FROM farm_plots p JOIN farms f ON f.id = p.farm_id WHERE p.id = :pid AND f.user_id = :uid AND p.deleted_at IS NULL",
            {"pid": plot_id, "uid": uid},
        )
        if not plot:
            return jsonify({"status": "error", "message": "Plot not found."}), 404
        conn.execute(
            text(
                "UPDATE farm_plots SET name=:n, crop_type=:ct, crop_variety=:cv, sowing_date=:sd, "
                "expected_harvest_date=:ehd, area_value=:av, area_unit=:au, growth_stage=:gs, irrigation_method=:im WHERE id=:id"
            ),
            {
                "id": plot_id,
                "n": d.get("name", plot["name"]),
                "ct": d.get("crop_type", plot["crop_type"]),
                "cv": d.get("crop_variety", plot["crop_variety"]),
                "sd": d.get("sowing_date") or plot["sowing_date"],
                "ehd": d.get("expected_harvest_date") or plot["expected_harvest_date"],
                "av": float(d.get("area_value", plot["area_value"])),
                "au": d.get("area_unit", plot["area_unit"]),
                "gs": d.get("growth_stage", plot["growth_stage"]),
                "im": d.get("irrigation_method", plot["irrigation_method"]),
            },
        )
        updated = fetch_one(conn, "SELECT * FROM farm_plots WHERE id = :id", {"id": plot_id})
    return jsonify({"status": "success", "plot": serialize_row(updated)}), 200


@farms_bp.route("/plots/<int:plot_id>", methods=["DELETE"])
@require_auth
def delete_plot(plot_id):
    uid = request.current_user["id"]
    with db_conn() as conn:
        res = conn.execute(
            text(
                "UPDATE farm_plots p JOIN farms f ON f.id = p.farm_id SET p.deleted_at = UTC_TIMESTAMP() "
                "WHERE p.id = :pid AND f.user_id = :uid AND p.deleted_at IS NULL"
            ),
            {"pid": plot_id, "uid": uid},
        )
        if res.rowcount == 0:
            return jsonify({"status": "error", "message": "Plot not found."}), 404
    return jsonify({"status": "success", "message": "Plot removed."}), 200


@farms_bp.route("/plots/<int:plot_id>/cycles", methods=["POST"])
@require_auth
def create_cycle(plot_id):
    uid = request.current_user["id"]
    d = request.get_json(silent=True) or {}
    with db_conn() as conn:
        plot = fetch_one(
            conn,
            "SELECT p.* FROM farm_plots p JOIN farms f ON f.id = p.farm_id WHERE p.id = :pid AND f.user_id = :uid AND p.deleted_at IS NULL",
            {"pid": plot_id, "uid": uid},
        )
        if not plot:
            return jsonify({"status": "error", "message": "Plot not found."}), 404
        res = conn.execute(
            text(
                "INSERT INTO crop_cycles (plot_id, season_name, crop_type, start_date, expected_end_date, status, notes) "
                "VALUES (:pid, :sn, :ct, :sd, :ed, :st, :nt)"
            ),
            {
                "pid": plot_id,
                "sn": d.get("season_name", "Current Season"),
                "ct": d.get("crop_type", plot["crop_type"]),
                "sd": d.get("start_date"),
                "ed": d.get("expected_end_date") or None,
                "st": d.get("status", "active"),
                "nt": d.get("notes"),
            },
        )
        cycle = fetch_one(conn, "SELECT * FROM crop_cycles WHERE id = :id", {"id": res.lastrowid})
    return jsonify({"status": "success", "cycle": serialize_row(cycle)}), 201
