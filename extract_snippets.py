# Extract full Gemara documents (YAML code blocks with top-level metadata.type) from website docs.
import os, re, sys, json
root, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
fence = re.compile(r'^([ \t]*)(```|~~~)\s*(ya?ml)\b[^\n]*\n(.*?)^\1\2[ \t]*$', re.S | re.M | re.I)
idx = []
for dp, dn, fn in os.walk(root):
    dn[:] = [d for d in dn if not d.startswith(('.', 'node_modules', '_site', 'vendor'))]
    for f in sorted(fn):
        if not f.endswith(('.md', '.markdown', '.mdx', '.html')): continue
        p = os.path.join(dp, f)
        txt = open(p, encoding='utf-8', errors='replace').read()
        for n, m in enumerate(fence.finditer(txt)):
            ind, body = m.group(1), m.group(4)
            body = '\n'.join(l[len(ind):] if l.startswith(ind) else l for l in body.split('\n'))
            t = re.search(r'^metadata:\s*\n(?:[ \t].*\n)*?[ \t]+type:\s*["\']?(\w+)', body, re.M)
            if not t: continue
            line = txt[:m.start()].count('\n') + 1
            gv = re.search(r'gemara-version:\s*["\']?([\w.\-]+)', body)
            name = f"{os.path.relpath(p, root).replace('/', '__')}__L{line}.yaml"
            open(os.path.join(out, name), 'w').write(body)
            idx.append(dict(file=name, src=os.path.relpath(p, root), line=line, type=t.group(1), gemara_version=gv.group(1) if gv else None))
json.dump(idx, open(os.path.join(out, 'index.json'), 'w'), indent=1)
print(len(idx), "full-document snippets")
