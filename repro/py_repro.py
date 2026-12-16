import sys, json
from gemara.v1 import load
d = json.loads(load(sys.argv[1]).model_dump_json(by_alias=True, exclude_none=True))
for ev in d["evaluations"]:
    for a in ev["assessment-logs"]:
        print(f"  {a['requirement']['entry-id']:<14} {a['result']:<15} steps-executed: {a.get('steps-executed', '<absent>')}")
