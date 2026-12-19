# -*- coding: utf-8 -*-
"""Unified launcher for KrishiRaksha 2.0 Flask Backend."""

import logging
from config import Config
from app import app

if __name__ == "__main__":
    logging.info("Starting KrishiRaksha 2.0 API on http://%s:%s ...", Config.HOST, Config.PORT)
    app.run(host=Config.HOST, port=Config.PORT, debug=False)
