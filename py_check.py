# Differential test: cue (spec v1.6.0) verdict vs gemara-python verdict, plus fields lost on load.
import sys, json, subprocess, os, yaml
from gemara import v1 as g
print("gemara-python SCHEMA_VERSION:", getattr(g, "SCHEMA_VERSION", "?"))
def paths(o, p="", acc=None):
    acc = set() if acc is None else acc
    if isinstance(o, dict):
        for k, v in o.items(): acc.add(p+"."+k); paths(v, p+"."+k, acc)
    elif isinstance(o, list):
        for i, v in enumerate(o): paths(v, f"{p}[{i}]", acc)
    return acc
rows = {"AGREE": 0}
for f in sys.argv[1:]:
    try: doc = yaml.safe_load(open(f))
    except Exception: continue
    md = doc.get("metadata") if isinstance(doc, dict) else None
    t = md.get("type") if isinstance(md, dict) else None
    if not t: continue
    cue_ok = subprocess.run(["cue", "vet", "-c", "-d", "#"+t, ".", os.path.relpath(f, "gemara")], cwd="gemara", capture_output=True).returncode == 0
    try:
        m = g.load(f); py_ok, err = True, ""
    except Exception as e:
        py_ok, err = False, f"{type(e).__name__}: {str(e)[:600]}"
    if cue_ok and not py_ok:
        print(f"REJECTS-VALID   {f} ({t})\n    {err}")
        rows["REJECTS-VALID"] = rows.get("REJECTS-VALID", 0) + 1
    elif not cue_ok and py_ok:
        print(f"ACCEPTS-INVALID {f} ({t})")
        rows["ACCEPTS-INVALID"] = rows.get("ACCEPTS-INVALID", 0) + 1
    else:
        rows["AGREE"] += 1
    if py_ok:
        out = json.loads(m.model_dump_json(by_alias=True, exclude_none=True))
        lost = sorted(paths(json.loads(json.dumps(doc, default=str))) - paths(out))
        if lost: print(f"LOSSY           {f} ({t}) {len(lost)}: {', '.join(lost[:8])}{' ...' if len(lost)>8 else ''}")
print("\nSUMMARY", rows)
