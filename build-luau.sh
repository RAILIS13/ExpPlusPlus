#!/usr/bin/env sh
set -eu
cd "$(dirname "$0")"
python tools/build_luau.py
