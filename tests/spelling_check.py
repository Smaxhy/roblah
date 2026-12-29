#!/usr/bin/env python3
"""Every text a player reads is spelled the American way (tools/text/spelling.py says what counts as one).
	python3 tests/spelling_check.py"""
import os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.exit(subprocess.call([sys.executable, "-I", os.path.join(ROOT, "tools", "text", "spelling.py")], cwd=ROOT))
