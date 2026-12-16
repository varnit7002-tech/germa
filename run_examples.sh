#!/usr/bin/env bash
# Run on your Mac:  bash ~/gsoc/gemara-lab/run_examples.sh
set -u
cd "$(dirname "$0")"
LOG=logs/examples-$(date +%Y%m%d-%H%M%S).log
exec > >(tee "$LOG") 2>&1
date; cue version | head -1
echo "== website $(git -C website rev-parse --short HEAD), spec $(git -C gemara describe --tags --exact-match 2>/dev/null)"
echo "== 1. schema check: each downloadable example vs v1.6.0 (website CI only checks the Policy one)"
mkdir -p json
for f in website/how-to/*/*.yaml; do
  case $f in *old-url*) continue;; esac
  t=$(grep -m1 -E '^  type:' "$f" | awk '{print $2}' | tr -d '"')
  if (cd gemara && cue vet -c -d "#$t" . "../$f" > /tmp/v.err 2>&1); then echo "VALID   $f ($t)"
  else echo "INVALID $f ($t)"; sed 's/^/        /' /tmp/v.err | head -20; fi
  cue export "$f" --out json > "json/$(basename "$f" .yaml).json" 2>/dev/null
done
echo "== 2. cross-file references: does every referenced entry exist in the example it points to?"
python3 - <<'PY'
import json, glob, os, collections
docs = {}
for p in glob.glob('json/*.json'):
    try: d = json.load(open(p))
    except Exception: continue
    docs[d['metadata']['id']] = (os.path.basename(p), d)
def ids(o, acc):
    if isinstance(o, dict):
        if isinstance(o.get('id'), str): acc.add(o['id'])
        for v in o.values(): ids(v, acc)
    elif isinstance(o, list):
        for v in o: ids(v, acc)
    return acc
known = {k: ids(v[1], set()) for k, v in docs.items()}
miss = collections.defaultdict(list); checked = 0
def walk(o, path, fname):
    global checked
    if isinstance(o, dict):
        ref = o.get('reference-id')
        for key in ('entries', 'identifiers'):
            pass
        if ref and ref in known:
            for e in o.get('entries', []) or []:
                eid = e.get('reference-id') if isinstance(e, dict) else None
                eid = (e.get('entry-id') if isinstance(e, dict) else e) if not eid else eid
                if isinstance(eid, str):
                    checked += 1
                    if eid not in known[ref]: miss[fname].append(f"{path}: {ref} -> {eid}")
            if isinstance(o.get('entry-id'), str):
                checked += 1
                if o['entry-id'] not in known[ref]: miss[fname].append(f"{path}: {ref} -> {o['entry-id']}")
        for k, v in o.items(): walk(v, f"{path}.{k}", fname)
    elif isinstance(o, list):
        for i, v in enumerate(o): walk(v, f"{path}[{i}]", fname)
for k, (fname, d) in docs.items():
    refs = [r['id'] for r in d['metadata'].get('mapping-references', [])]
    print(f"{fname}: id={k}, mapping-references={refs}, resolvable-locally={[r for r in refs if r in known]}")
    walk(d, '', fname)
# mapping document: source/targets resolve via source-reference/target-reference
for k, (fname, d) in docs.items():
    if d['metadata'].get('type') != 'MappingDocument': continue
    s = d.get('source-reference', {}).get('reference-id')
    for m in d.get('mappings', []):
        if s in known:
            checked += 1
            if m.get('source') not in known[s]: miss[fname].append(f"mappings.{m.get('id')}.source: {s} -> {m.get('source')}")
print(f"\nreferences checked: {checked}")
for f, l in miss.items():
    print(f"DANGLING in {f}:"); [print('   ', x) for x in l]
if not miss: print("no dangling references found")
PY
echo "== 3. url: file://threats.yaml in how-to/control-catalog/index.md"
ls website/how-to/control-catalog/ ; grep -n -B4 -A2 'file://threats.yaml' website/how-to/control-catalog/index.md
echo "== log: $LOG"
