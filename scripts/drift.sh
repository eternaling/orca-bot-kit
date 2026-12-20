#!/usr/bin/env bash
# 0 原文与上下文通过，1 有变化或无法核实，2 仅版本变化。
cd "$(dirname "$0")/.." || exit 1
exec python -B -X utf8 scripts/drift.py "$@"
