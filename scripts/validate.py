#!/usr/bin/env python3
"""Validate the data files of the repo and make sure no personal paths slipped in.

Usage: python scripts/validate.py
"""
import json
import pathlib
import re
import sys
import tomllib

import yaml  # pip install pyyaml

ROOT = pathlib.Path(__file__).resolve().parent.parent
SKIP_DIRS = {".git", "screenshots", "node_modules"}
# a real user folder, e.g. C:\Users\Alice or C:\\Users\\Alice (but not Public/Default/variables/tokens)
USER_PATH = re.compile(r"C:[\\/]+Users[\\/]+(?!Public\b|Default\b|%|\{|\$|<)[A-Za-z0-9._-]+", re.IGNORECASE)
# files that legitimately mention such paths (documentation or the cleanup logic itself)
PATH_CHECK_SKIP = {"scripts/export.ps1", "scripts/validate.py", "README.md"}
PATH_CHECK_SUFFIXES = {".json", ".jsonc", ".yaml", ".yml", ".toml", ".lua", ".ps1", ".ahk", ".nss", ".xaml", ".ini", ".md", ".txt"}

errors = []


def files():
    for path in ROOT.rglob("*"):
        if path.is_file() and not (set(path.relative_to(ROOT).parts) & SKIP_DIRS):
            yield path


for path in files():
    rel = path.relative_to(ROOT).as_posix()
    suffix = path.suffix.lower()
    try:
        if suffix == ".json":
            json.loads(path.read_text(encoding="utf-8"))
        elif suffix in {".yaml", ".yml"}:
            yaml.safe_load(path.read_text(encoding="utf-8"))
        elif suffix == ".toml":
            tomllib.loads(path.read_text(encoding="utf-8"))
    except Exception as exc:  # noqa: BLE001 - report every parse problem
        errors.append(f"{rel}: invalid file ({exc})")

    if suffix in PATH_CHECK_SUFFIXES and rel not in PATH_CHECK_SKIP and "lazy-lock" not in rel:
        match = USER_PATH.search(path.read_text(encoding="utf-8", errors="ignore"))
        if match:
            errors.append(f"{rel}: personal path found ({match.group(0)})")

if errors:
    print("\n".join(errors))
    sys.exit(1)
print("All data files are valid and no personal paths were found.")
