# -*- coding: utf-8 -*-
"""SQLAlchemy MySQL connection helper for KrishiRaksha 2.0 (XAMPP MariaDB/MySQL)."""

import os
import ssl
import logging
from contextlib import contextmanager
from urllib.parse import quote_plus
from dotenv import load_dotenv
from sqlalchemy import create_engine, text

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROJECT_ROOT = os.path.dirname(BASE_DIR)
load_dotenv(os.path.join(PROJECT_ROOT, ".env"))

MYSQL_HOST = os.environ.get("MYSQL_HOST", "127.0.0.1")
MYSQL_PORT = int(os.environ.get("MYSQL_PORT", "3306"))
MYSQL_USER = os.environ.get("MYSQL_USER", "root")
MYSQL_PASSWORD = os.environ.get("MYSQL_PASSWORD", "")
MYSQL_DB = os.environ.get("MYSQL_DB", "krishiraksha_db")
SECRET_KEY = os.environ.get("SECRET_KEY", "krishiraksha-dev-secret-change-in-production")

STORAGE_DIR = os.path.join(BASE_DIR, "storage")
for sub in ("scans", "gradcam", "community"):
    os.makedirs(os.path.join(STORAGE_DIR, sub), exist_ok=True)

_pw_enc = quote_plus(MYSQL_PASSWORD) if MYSQL_PASSWORD else ""
_auth_part = f"{MYSQL_USER}:{_pw_enc}" if _pw_enc else MYSQL_USER
DATABASE_URL = f"mysql+pymysql://{_auth_part}@{MYSQL_HOST}:{MYSQL_PORT}/{MYSQL_DB}?charset=utf8mb4"

MYSQL_SSL = os.environ.get("MYSQL_SSL", "false").lower() in ("1", "true", "yes")
_connect_args = {"ssl": ssl.create_default_context()} if MYSQL_SSL else {}

engine = create_engine(
    DATABASE_URL,
    connect_args=_connect_args,
    pool_pre_ping=True,
    pool_recycle=1800,
    future=True,
)


def check_db_health():
    try:
        with engine.connect() as conn:
            conn.execute(text("SELECT 1"))
        return True, None
    except Exception as exc:
        logging.warning("MySQL health check failed: %s", exc)
        return False, str(exc)


@contextmanager
def db_conn():
    """Yields a transactional SQLAlchemy connection (auto-commits on success)."""
    with engine.begin() as conn:
        yield conn


def fetch_all(conn, sql, params=None):
    rows = conn.execute(text(sql), params or {}).mappings().all()
    return [dict(r) for r in rows]


def fetch_one(conn, sql, params=None):
    row = conn.execute(text(sql), params or {}).mappings().first()
    return dict(row) if row else None


def serialize_row(row):
    """Converts datetime/date/Decimal values in a dict to JSON-safe primitives."""
    if row is None:
        return None
    from datetime import date, datetime, time, timedelta
    from decimal import Decimal

    out = {}
    for k, v in row.items():
        if isinstance(v, (datetime, date, time)):
            out[k] = v.isoformat()
        elif isinstance(v, timedelta):
            out[k] = str(v)
        elif isinstance(v, Decimal):
            out[k] = float(v)
        else:
            out[k] = v
    return out


def serialize_rows(rows):
    return [serialize_row(r) for r in rows]
