#!/usr/bin/env bash
# Run on your Mac:  bash ~/gsoc/gemara-lab/run_docs.sh
set -u
cd "$(dirname "$0")"
LOG=logs/docs-$(date +%Y%m%d-%H%M%S).log
exec > >(tee "$LOG") 2>&1
date; cue version | head -1
[ -d website/.git ] || git clone -q https://github.com/gemaraproj/website.git
git -C website pull -q 2>/dev/null
echo "== website $(git -C website rev-parse --short HEAD) | spec $(git -C gemara describe --tags)"
rm -rf snippets; python3 extract_snippets.py website snippets
echo "== cue vet each tutorial document against spec v1.6.0"
python3 - <<'PY'
import json, subprocess, collections
idx = json.load(open('snippets/index.json'))
bad = 0
for e in idx:
    r = subprocess.run(['cue','vet','-c','-d','#'+e['type'],'.','../snippets/'+e['file']], cwd='gemara', capture_output=True, text=True)
    st = 'VALID  ' if r.returncode == 0 else 'INVALID'
    bad += r.returncode != 0
    print(f"{st} {e['src']}:{e['line']}  ({e['type']}, says gemara-version {e['gemara_version']})")
    if r.returncode: print('        ' + r.stderr.strip().replace('\n', '\n        ')[:1500])
print(f"\nSUMMARY snippets={len(idx)} invalid={bad}")
print("gemara-version declared in docs:", dict(collections.Counter(e['gemara_version'] for e in idx)))
PY
echo "== cue vet commands the docs tell users to run"
grep -rhoE 'cue (vet|export)[^`<]*' website --include='*.md' | sort | uniq -c | sort -rn | head -30
echo "== log: $LOG"
