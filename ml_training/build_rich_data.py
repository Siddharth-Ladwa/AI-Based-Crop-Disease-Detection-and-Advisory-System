# -*- coding: utf-8 -*-
"""
Generator script to compile the complete, comprehensive agricultural advisory database.
Provides multi-point practical advice in simple English and simple Kannada for all 38 classes.
"""

import os
import json

# We will create the rich database dictionary
ADVISORY_DB = {}

print("Building advisory dictionary...")
