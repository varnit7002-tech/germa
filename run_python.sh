#!/usr/bin/env bash
# Run on your Mac:  bash ~/gsoc/gemara-lab/run_python.sh
set -u
cd "$(dirname "$0")"
LOG=logs/python-$(date +%Y%m%d-%H%M%S).log
exec > >(tee "$LOG") 2>&1
date; python3 --version; cue version | head -1
[ -d gemara-python/.git ] || git clone -q https://github.com/gemaraproj/gemara-python.git
git -C gemara-python pull -q
echo "== gemara-python $(git -C gemara-python rev-parse --short HEAD) $(git -C gemara-python describe --tags 2>/dev/null)"
python3 -m venv .venv && . .venv/bin/activate
pip -q install --upgrade pip >/dev/null; pip -q install -e ./gemara-python pyyaml || { echo PIP FAILED; exit 1; }
FILES=$(find gemara/test gemara/examples -name '*.y*ml' | sort; ls website/how-to/*/*.yaml | grep -v old-url)
python3 py_check.py $FILES
echo "== log: $LOG"
