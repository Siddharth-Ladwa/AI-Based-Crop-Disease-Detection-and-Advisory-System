# -*- coding: utf-8 -*-
"""Registers all KrishiRaksha 2.0 modular blueprints onto the Flask app."""

import os
from flask import send_from_directory, abort
from .db import STORAGE_DIR
from .routes_auth import auth_bp
from .routes_farms import farms_bp
from .routes_scans import scans_bp
from .routes_modules import modules_bp
from .routes_admin import admin_bp


def register_v2_blueprints(flask_app):
    flask_app.register_blueprint(auth_bp)
    flask_app.register_blueprint(farms_bp)
    flask_app.register_blueprint(scans_bp)
    flask_app.register_blueprint(modules_bp)
    flask_app.register_blueprint(admin_bp)

    @flask_app.route("/api/storage/<path:subpath>", methods=["GET"])
    def serve_managed_storage(subpath):
        normalized = os.path.normpath(subpath).replace("\\", "/")
        if normalized.startswith("..") or "/.." in normalized:
            abort(403)
        full_path = os.path.join(STORAGE_DIR, normalized)
        if not os.path.isfile(full_path):
            abort(404)
        directory = os.path.dirname(full_path)
        filename = os.path.basename(full_path)
        return send_from_directory(directory, filename)
