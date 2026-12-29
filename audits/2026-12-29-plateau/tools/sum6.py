"""Median dL* per (room, kind) from colour.py output, for before/after tables."""
import json, sys, statistics as st
from collections import defaultdict
def load(p):
    g=defaultdict(list)
    for r in json.load(open(p))["rows"]:
        g[(r["room"].replace(".tscn","").replace("act1_",""), r["kind"])].append(r["dL"])
    return g
files=sys.argv[1:]
gs=[load(f) for f in files]
keys=sorted(set().union(*[g.keys() for g in gs]))
print("| Thing | Room | " + " | ".join(f"median dL* ({i})" for i in range(len(gs))) + " | under 5 |")
for k in keys:
    vals=[f"{st.median(g[k]):.1f}" if g.get(k) else "-" for g in gs]
    u=[sum(1 for v in g.get(k,[]) if v<5) for g in gs]
    print(f"| {k[1]} | {k[0]} | " + " | ".join(vals) + " | " + " / ".join(map(str,u)) + " |")
