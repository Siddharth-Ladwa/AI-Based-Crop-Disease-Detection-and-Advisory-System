# -*- coding: utf-8 -*-
"""
Idempotent database seeder for KrishiRaksha 2.0.
Seeds:
1. All 38 real PlantVillage disease classes + bilingual EN/KN advisories from backend/advisory/
2. Actual MobileNetV2 evaluation run metrics from backend/models/evaluation_results.json
3. Roles (farmer, expert, admin)
"""

import json
import os
import sys

BACKEND_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if BACKEND_DIR not in sys.path:
    sys.path.insert(0, BACKEND_DIR)

from sqlalchemy import text
from config import Config
from advisory.advisory_data import ADVISORY_DB, get_advisory_for_class
from krishi_api.db import db_conn, fetch_one


def seed_all():
    with open(Config.CLASS_NAMES_PATH, "r", encoding="utf-8") as f:
        class_names = json.load(f)

    eval_data = {}
    if os.path.exists(Config.EVALUATION_RESULTS_PATH):
        with open(Config.EVALUATION_RESULTS_PATH, "r", encoding="utf-8") as f:
            eval_data = json.load(f)

    with db_conn() as conn:
        for role_name, desc in [
            ("farmer", "Standard farmer account managing farms, plots, scans, and advisories."),
            ("expert", "Verified agricultural expert reviewing uncertain diagnoses and community posts."),
            ("admin", "System administrator managing users, knowledge base, audit logs, and model metrics."),
        ]:
            conn.execute(
                text("INSERT IGNORE INTO roles (name, description) VALUES (:n, :d)"),
                {"n": role_name, "d": desc},
            )

        for raw_cls in class_names:
            adv_en = get_advisory_for_class(raw_cls, lang="en")
            adv_kn = get_advisory_for_class(raw_cls, lang="kn")
            conn.execute(
                text(
                    """
                    INSERT INTO disease_classes (raw_class, crop_en, crop_kn, disease_en, disease_kn, is_healthy)
                    VALUES (:rc, :ce, :ck, :de, :dk, :ih)
                    ON DUPLICATE KEY UPDATE crop_en=:ce, crop_kn=:ck, disease_en=:de, disease_kn=:dk, is_healthy=:ih
                    """
                ),
                {
                    "rc": raw_cls,
                    "ce": adv_en["crop"],
                    "ck": adv_kn["crop"],
                    "de": adv_en["disease"],
                    "dk": adv_kn["disease"],
                    "ih": 1 if adv_en["is_healthy"] else 0,
                },
            )
            cls_row = fetch_one(conn, "SELECT id FROM disease_classes WHERE raw_class = :rc", {"rc": raw_cls})
            conn.execute(
                text("INSERT IGNORE INTO crop_advisories (disease_class_id, is_verified) VALUES (:cid, 1)"),
                {"cid": cls_row["id"]},
            )
            adv_row = fetch_one(conn, "SELECT id FROM crop_advisories WHERE disease_class_id = :cid", {"cid": cls_row["id"]})

            for lang, adv in (("en", adv_en), ("kn", adv_kn)):
                conn.execute(
                    text(
                        """
                        INSERT INTO advisory_translations
                        (advisory_id, language, crop_name, disease_name, overview, symptoms, causes, spread, prevention, treatment, precautions)
                        VALUES (:aid, :l, :cn, :dn, :ov, :sy, :ca, :sp, :pr, :tr, :pc)
                        ON DUPLICATE KEY UPDATE crop_name=:cn, disease_name=:dn, overview=:ov, symptoms=:sy,
                          causes=:ca, spread=:sp, prevention=:pr, treatment=:tr, precautions=:pc
                        """
                    ),
                    {
                        "aid": adv_row["id"],
                        "l": lang,
                        "cn": adv["crop"],
                        "dn": adv["disease"],
                        "ov": adv["overview"],
                        "sy": adv["symptoms"],
                        "ca": adv["causes"],
                        "sp": adv["spread"],
                        "pr": adv["prevention"],
                        "tr": adv["treatment"],
                        "pc": adv["precautions"],
                    },
                )

        # Seed model evaluation metrics
        mv = fetch_one(conn, "SELECT id FROM model_versions WHERE version_tag = 'mobilenetv2-pv38-v2'")
        if mv and eval_data:
            existing_eval = fetch_one(conn, "SELECT id FROM model_evaluation_runs WHERE model_version_id = :mid", {"mid": mv["id"]})
            if not existing_eval:
                conn.execute(
                    text(
                        """
                        INSERT INTO model_evaluation_runs
                        (model_version_id, training_accuracy, validation_accuracy, testing_accuracy, precision_macro, recall_macro, f1_score_macro, num_test_samples, per_class_json)
                        VALUES (:mid, :tr, :va, :te, :pr, :re, :f1, :nt, :pc)
                        """
                    ),
                    {
                        "mid": mv["id"],
                        "tr": eval_data.get("training_accuracy"),
                        "va": eval_data.get("validation_accuracy"),
                        "te": eval_data.get("testing_accuracy"),
                        "pr": eval_data.get("precision_macro"),
                        "re": eval_data.get("recall_macro"),
                        "f1": eval_data.get("f1_score_macro"),
                        "nt": eval_data.get("num_test_samples"),
                        "pc": json.dumps(eval_data.get("per_class_metrics", {}), ensure_ascii=False),
                    },
                )

    print(f"Seeded {len(class_names)} disease classes, {len(class_names) * 2} bilingual advisories, and model evaluation metrics.")


if __name__ == "__main__":
    seed_all()
