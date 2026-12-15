# second naming pass: pointer tables written as .loword(Name) lists, and label order from grep listings
import json, re, sys, os, bisect
sys.path.insert(0, '.')
import dis65
d = dis65.run_tables('/home/claude/spudarena/rom/SpudArena.smc')
N = json.load(open('names.json'))
F = json.load(open('frags.json'))
T = json.load(open('tx.json'))
rom_names = {int(k, 16): v for k, v in N['rom'].items()}
by_name = {v: k for k, v in rom_names.items()}
txt = '\n'.join(f['res'] for f in F)
for i in T['order']:
    u = T['uses'][i]
    if u['name'] == 'Bash' and 'main.s' in u['input'].get('command', ''):
        txt += '\n' + '\n'.join(re.findall(r'"""(.*?)"""', u['input']['command'], re.S))
txt = re.sub(r'(?m)^\d+[:-]', '', txt)
added = {}
# 1) pointer tables
for m in re.finditer(r'(?m)^([A-Za-z_]\w*):\s*\.word\s+((?:\.loword\(\w+\)\s*,?\s*)+)', txt):
    tab, body = m.group(1), m.group(2)
    ents = re.findall(r'\.loword\((\w+)\)', body)
    if tab not in by_name: continue
    a = by_name[tab]
    for k, n in enumerate(ents):
        tgt = d.word(a + 2 * k)
        if tgt in d.code and 'tbl' in d.targets.get(tgt, ()) and tgt not in rom_names and n not in by_name:
            added[tgt] = n; by_name[n] = tgt
# 2) order of global labels from grep listings
snaps = []
for f in F:
    L = []
    for l in f['res'].split('\n'):
        mm = re.match(r'^(\d+):([A-Za-z_]\w*):', l)
        if mm: L.append((int(mm.group(1)), mm.group(2)))
    if len(L) >= 2: snaps.append(sorted(set(L)))
datadefs = set(re.findall(r'(?m)^([A-Za-z_]\w*):\s*\.(?:word|byte|res|incbin)', txt))
names_all = dict(rom_names); names_all.update(added)
generic = sorted(a for a, k in d.targets.items() if ('jsr' in k or 'tbl' in k) and a not in names_all)
known = sorted((a, n) for a, n in names_all.items())
kaddr = [a for a, n in known]
for g in generic:
    i = bisect.bisect_left(kaddr, g)
    if i == 0 or i >= len(kaddr): continue
    P, Q = known[i - 1][1], known[i][1]
    gens_between = [x for x in generic if known[i - 1][0] < x < known[i][0] and x not in added]
    if len(gens_between) != 1: continue
    cands = set()
    for s in snaps:
        ln = {n: l for l, n in s}
        if P in ln and Q in ln and ln[P] < ln[Q]:
            between = [n for l, n in s if ln[P] < l < ln[Q] and n not in by_name and n not in datadefs]
            if len(between) == 1: cands.add(between[0])
    if len(cands) == 1 and P not in datadefs and Q not in datadefs:
        n = cands.pop(); added[g] = n; by_name[n] = g
print('added', len(added), sorted(added.values()))
for a, n in added.items(): N['rom']['%04X' % a] = n
json.dump(N, open('names.json', 'w'), indent=0)
