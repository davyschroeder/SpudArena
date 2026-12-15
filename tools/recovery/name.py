# Restore names and comments: align surviving fragments of the original main.s with the disassembly.
import sys, os, re, json, difflib
from collections import defaultdict, Counter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dis65
from dis65 import M

ROM = sys.argv[1]
d = dis65.run_tables(ROM)
rom = open(ROM, 'rb').read()
T = json.load(open('tx.json'))

MNEMS = set(mn for mn, md in M.values())
MNEMS |= {'ina', 'dea'}

# ------------------------------------------------------------------ collect source texts
texts = []    # (kind, text, order)
for k, i in enumerate(T['order']):
    u = T['uses'][i]
    if u['name'] != 'Bash': continue
    cmd = u['input'].get('command', '')
    if 'main.s' not in cmd: continue
    res = T['results'].get(i, '')
    texts.append(('read', res, k))
    # patch scripts: every triple-quoted string is source text
    for m in re.finditer(r'"""(.*?)"""', cmd, re.S):
        texts.append(('patch', m.group(1), k))
    for m in re.finditer(r"code = \"\"\"(.*?)\"\"\"", cmd, re.S):
        texts.append(('patch', m.group(1), k))

# ------------------------------------------------------------------ parse into lines
MACRO_EXP = {'A8': ['sep'], 'A16': ['rep'], 'FIX': ['asl'] * 6, 'PIX': ['lsr'] * 6,
             'ABS': ['bpl', 'eor', 'inc']}
LBL = re.compile(r'^\s*((?:@?[A-Za-z_][A-Za-z0-9_]*|:)\s*:)')
def strip_comment(s):
    out = ''; q = False
    for i, c in enumerate(s):
        if c == '"': q = not q
        if c == ';' and not q: return out, s[i + 1:].strip()
        out += c
    return out, None

def classify(opnd):
    o = opnd.strip()
    if o == '' or o.lower() == 'a': return 'acc'
    if o.startswith('#'): return 'imm'
    ol = o.lower().replace(' ', '')
    if ol.startswith('['): return 'ily' if ol.endswith('],y') else 'il'
    if ol.startswith('(') and ol.endswith(',s),y'): return 'siy'
    if ol.startswith('(') and ol.endswith('),y'): return 'iy'
    if ol.startswith('(') and ol.endswith(',x)'): return 'xi'
    if ol.startswith('(') and ol.endswith(')') and ol.count('(') == 1: return 'i'
    if ol.endswith(',s'): return 'sr'
    if ol.endswith(',x'): return 'x'
    if ol.endswith(',y'): return 'y'
    return 'm'

def parse_text(text):
    """-> list of segments; each segment is a list of entries:
       {'labels': [...], 'mn': str|None, 'op': str, 'cls': str, 'comment': str, 'pre': [comment lines]}"""
    segs = []; cur = []; pre = []; lastno = None
    pend_labels = []
    for raw in text.split('\n'):
        no = None
        m = re.match(r'^(\d+)[:-](.*)$', raw)
        if m and not re.match(r'^\d+\s*:', raw.strip()[:0] or 'x'):
            # grep -n style: only accept when the remainder looks like source (or empty)
            no = int(m.group(1)); line = m.group(2)
            if lastno is not None and no != lastno + 1:
                if cur: segs.append(cur); cur = []
                pend_labels = []; pre = []
            lastno = no
        else:
            line = raw; lastno = None
        body, com = strip_comment(line)
        if not body.strip():
            if com is not None and line.strip().startswith(';'):
                pre.append(com)
            continue
        labels = []
        while True:
            mm = LBL.match(body)
            if not mm: break
            nm = mm.group(1).rstrip(':').strip()
            labels.append(nm)
            body = body[mm.end():]
        st = body.strip()
        if not st:
            pend_labels += labels
            if com: pre.append(com)
            continue
        if re.match(r'^[A-Za-z_][A-Za-z0-9_]*\s*=', st) or st.startswith('.'):
            # equates / directives end a code run
            if cur: segs.append(cur); cur = []
            pend_labels = []; pre = []
            continue
        tok = st.split(None, 1)
        mn = tok[0]; op = tok[1] if len(tok) > 1 else ''
        if mn in MACRO_EXP:
            for j, e in enumerate(MACRO_EXP[mn]):
                cur.append({'labels': (pend_labels + labels) if j == 0 else [], 'mn': e, 'op': '#$20' if mn in ('A8', 'A16') else '',
                            'cls': 'imm' if mn in ('A8', 'A16') else ('acc' if e in ('asl', 'lsr', 'inc') else 'm'),
                            'comment': com if j == 0 else None, 'pre': pre if j == 0 else [], 'macro': mn})
            pend_labels = []; pre = []
            continue
        if mn.lower() not in MNEMS:
            if cur: segs.append(cur); cur = []
            pend_labels = []; pre = []
            continue
        mn = mn.lower()
        if mn == 'ina': mn, op = 'inc', ''
        if mn == 'dea': mn, op = 'dec', ''
        cur.append({'labels': pend_labels + labels, 'mn': mn, 'op': op.strip(), 'cls': classify(op), 'comment': com, 'pre': pre})
        pend_labels = []; pre = []
    if cur: segs.append(cur)
    return segs

segs = []
for kind, text, k in texts:
    for s in parse_text(text):
        if len(s) >= 4: segs.append((kind, k, s))
print('source segments', len(segs), 'instructions', sum(len(s) for _, _, s in segs))

# ------------------------------------------------------------------ disassembly token stream
DCLS = {'imp': '', 'acc': 'acc', 'imm_m': 'imm', 'imm_x': 'imm', 'imm8': 'imm', 'sig': 'imm', 'dp': 'm', 'abs': 'm',
        'long': 'm', 'rel': 'm', 'rell': 'm', 'pea': 'm', 'dpx': 'x', 'absx': 'x', 'longx': 'x', 'dpy': 'y', 'absy': 'y',
        'dpi': 'i', 'absi': 'i', 'dpxi': 'xi', 'absxi': 'xi', 'dpiy': 'iy', 'dpil': 'il', 'absil': 'il', 'dpily': 'ily',
        'sr': 'sr', 'sriy': 'siy', 'blk': 'blk'}
addrs = sorted(d.code)
dsig = []
for a in addrs:
    op = d.code[a][0]; mn, md = M[op]
    c = DCLS[md]
    dsig.append((mn, c))
def ssig(e):
    c = e['cls']
    if e['mn'] in ('rts', 'rti', 'rtl', 'php', 'plp', 'pha', 'pla', 'phx', 'plx', 'phy', 'ply', 'tax', 'tay', 'txa', 'tya',
                   'clc', 'sec', 'inx', 'iny', 'dex', 'dey', 'xba', 'nop', 'txs', 'tsx', 'tcd', 'tdc', 'phk', 'plb', 'phb',
                   'phd', 'pld', 'sei', 'cli', 'xce', 'txy', 'tyx', 'wai', 'stp', 'clv', 'sed', 'cld', 'tcs', 'tsc', 'rtl'):
        c = ''
    if c == 'acc' and e['mn'] not in ('asl', 'lsr', 'rol', 'ror', 'inc', 'dec'): c = ''
    return (e['mn'], c)

K = 7
index = defaultdict(list)
for i in range(len(dsig) - K + 1):
    index[tuple(dsig[i:i + K])].append(i)

# ------------------------------------------------------------------ align
votes_rom = defaultdict(Counter)    # addr -> Counter(name)
votes_ram = defaultdict(Counter)    # ram addr -> Counter(name)
votes_loc = defaultdict(Counter)    # code addr -> Counter(@name)
cmt = defaultdict(Counter)          # instr addr -> Counter(comment)
precmt = defaultdict(Counter)       # instr addr -> Counter(tuple of block-comment lines)
immtxt = defaultdict(Counter)       # instr addr -> Counter(operand text)
matched_instr = Counter()
pairs_total = 0

def target_of(a):
    op, m, x, sz = d.code[a]; mn, md = M[op]
    if md == 'rel':
        b = rom[a - 0x8000 + 1]; off = b - 256 if b >= 128 else b
        return (a + 2 + off) & 0xFFFF
    if md == 'rell':
        w = d.word(a + 1); off = w - 65536 if w >= 32768 else w
        return (a + 3 + off) & 0xFFFF
    if md in ('abs', 'absx', 'absy', 'absi', 'absxi', 'absil'):
        return d.word(a + 1)
    if md in ('dp', 'dpx', 'dpy', 'dpi', 'dpxi', 'dpiy', 'dpil', 'dpily'):
        return rom[a - 0x8000 + 1]
    if md in ('long', 'longx'):
        return d.word(a + 1) | (rom[a - 0x8000 + 3] << 16)
    return None

IDENT = re.compile(r'^[A-Za-z_][A-Za-z0-9_]*$')
def base_symbol(op):
    """operand text -> (symbol, offset) or None; strips addressing decorations"""
    o = op.strip()
    o = re.sub(r'^[azf]:', '', o)
    o = re.sub(r'^\(|\)$|^\[|\]$', '', o)
    o = re.sub(r',[xysXYS]\)?$', '', o)
    o = re.sub(r'\),[yY]$|\],[yY]$', '', o)
    o = o.strip('()[] ')
    o = re.sub(r'^[azf]:', '', o)
    if 'P2(' in o or '.loword' in o or '^' in o: return None
    m = re.match(r'^([A-Za-z_][A-Za-z0-9_]*)\s*([+-]\s*\d+)?$', o)
    if not m: return None
    off = int(m.group(2).replace(' ', '')) if m.group(2) else 0
    return m.group(1), off

for kind, k, seg in segs:
    S = [ssig(e) for e in seg]
    cand = Counter()
    for i in range(len(S) - K + 1):
        for p in index.get(tuple(S[i:i + K]), [])[:6]:
            cand[p - i] += 1
    if not cand: continue
    best, nv = cand.most_common(1)[0]
    if nv < 2 and len(S) > K + 2: continue
    # ambiguity: skip when the runner-up is as strong (repeated code)
    mc = cand.most_common(2)
    if len(mc) > 1 and mc[1][1] == nv: continue
    lo = max(0, best - 20); hi = min(len(dsig), best + len(S) + 20)
    sm = difflib.SequenceMatcher(None, S, dsig[lo:hi], autojunk=False)
    for blk in sm.get_matching_blocks():
        if blk.size < 3: continue
        for t in range(blk.size):
            e = seg[blk.a + t]; a = addrs[lo + blk.b + t]
            pairs_total += 1; matched_instr[a] += 1
            for lb in e['labels']:
                if lb == '': continue
                if lb.startswith('@'): votes_loc[a][lb] += 1
                elif lb != ':': votes_rom[a][lb] += 1
            if e['comment']: cmt[a][e['comment']] += 1
            if e['pre']: precmt[a][tuple(e['pre'])] += 1
            mn = e['mn']; op = e['op']
            if e.get('macro'): continue
            opc, m_, x_, sz = d.code[a]; md = M[opc][1]
            if md in ('imm_m', 'imm_x', 'imm8'):
                if op.startswith('#'):
                    immtxt[a][op[1:].strip()] += 1
                continue
            tg = target_of(a)
            if tg is None: continue
            bs = base_symbol(op)
            if not bs: continue
            sym, off = bs
            if sym.lower() in ('a', 'x', 'y', 's'): continue
            if md in ('rel', 'rell'):
                if sym.startswith('@'): votes_loc[tg][sym] += 1
                continue
            if sym.startswith('@'): continue
            if mn in ('jsr', 'jmp', 'jsl', 'jml') and md in ('abs', 'long'):
                votes_rom[tg & 0xFFFF][sym] += 1
                continue
            v = tg - off
            if md in ('long', 'longx'):
                continue
            if 0x8000 <= v < 0x10000:
                votes_rom[v][sym] += 1
            elif v < 0x2000:
                votes_ram[v][sym] += 1

print('aligned instruction pairs', pairs_total, 'distinct instructions covered', len(matched_instr), 'of', len(addrs))

# ------------------------------------------------------------------ declarations: RAM layout from .res runs
consts = {}
for kind, text, k in texts:
    for line in text.split('\n'):
        line = re.sub(r'^\d+[:-]', '', line)
        mm = re.match(r'^([A-Z_][A-Z0-9_]*)\s*=\s*([^;]+)', line.strip())
        if mm:
            consts.setdefault(mm.group(1), mm.group(2).strip())
def evalc(expr, depth=0):
    e = expr.strip()
    if depth > 6: return None
    def rep(m):
        n = m.group(0)
        if n in consts:
            v = evalc(consts[n], depth + 1)
            if v is None: raise ValueError
            return str(v)
        raise ValueError
    try:
        e2 = re.sub(r'\$([0-9A-Fa-f]+)', lambda m: str(int(m.group(1), 16)), e)
        e2 = re.sub(r'%([01]+)', lambda m: str(int(m.group(1), 2)), e2)
        e2 = re.sub(r'[A-Za-z_][A-Za-z0-9_]*', rep, e2)
        e2 = e2.replace('<<', '<<').replace('>>', '>>')
        if not re.match(r'^[0-9+\-*/()<>|& ~^]+$', e2): return None
        return int(eval(e2))
    except Exception:
        return None
CV = {}
for n in consts:
    v = evalc(n)
    if v is not None: CV[n] = v

# declaration runs: consecutive "name: .res N" lines in fragments
runs = []
for kind, text, k in texts:
    cur = []; lastno = None
    for raw in text.split('\n'):
        m = re.match(r'^(\d+)[:-](.*)$', raw)
        if m:
            no = int(m.group(1)); line = m.group(2)
            if lastno is not None and no != lastno + 1 and cur: runs.append(cur); cur = []
            lastno = no
        else:
            line = raw; lastno = None
        mm = re.match(r'^\s*([A-Za-z_][A-Za-z0-9_]*):\s*\.res\s+([^;]+)', line)
        if mm:
            sz = evalc(mm.group(2))
            if sz is None:
                if cur: runs.append(cur); cur = []
                continue
            cur.append((mm.group(1), sz))
        elif re.match(r'^\s*([A-Za-z_][A-Za-z0-9_]*):\s*$', line) and cur:
            cur.append((line.strip().rstrip(':'), 0))
        elif line.strip().startswith(';') or not line.strip():
            continue
        else:
            if cur: runs.append(cur); cur = []
    if cur: runs.append(cur)

# current RAM name -> address from direct operand evidence only
direct = {}
for a, c in votes_ram.items():
    n, v = c.most_common(1)[0]
    if v >= 1: direct.setdefault(n, Counter())[a] += v
name_addr = {}
for n, c in direct.items():
    (a1, v1), = c.most_common(1)
    if len(c) > 1 and c.most_common(2)[1][1] == v1: continue      # ambiguous
    name_addr[n] = a1
# fill declaration runs only between two anchors whose spacing matches the declaration
derived = {}
for run in runs:
    offs = []; o = 0
    for n, sz in run:
        offs.append(o); o += sz
    anch = [(i, name_addr[n]) for i, (n, sz) in enumerate(run) if n in name_addr]
    for (i1, a1), (i2, a2) in zip(anch, anch[1:]):
        if a2 - a1 != offs[i2] - offs[i1]: continue
        for i in range(i1 + 1, i2):
            derived[run[i][0]] = a1 + offs[i] - offs[i1]
addr_taken = defaultdict(set)
for n, a in name_addr.items(): addr_taken[a].add(n)
for n, a in derived.items():
    if n in name_addr: continue
    votes_ram[a][n] += 1
# ------------------------------------------------------------------ resolve
def resolve(votes):
    out = {}; used = {}
    items = sorted(votes.items(), key=lambda kv: -kv[1].most_common(1)[0][1])
    for a, c in items:
        for n, v in c.most_common():
            if n in used and used[n] != a: continue
            out[a] = n; used[n] = a; break
    return out
rom_names = resolve(votes_rom)
ram_names = resolve(votes_ram)
loc_names = {a: c.most_common(1)[0][0] for a, c in votes_loc.items()}
comments = {a: c.most_common(1)[0][0] for a, c in cmt.items()}
pre = {a: list(c.most_common(1)[0][0]) for a, c in precmt.items()}
imms = {a: c.most_common(1)[0][0] for a, c in immtxt.items()}
json.dump({'rom': {'%04X' % a: n for a, n in rom_names.items()},
           'ram': {'%04X' % a: n for a, n in ram_names.items()},
           'locals': {'%04X' % a: n for a, n in loc_names.items()},
           'comments': {'%04X' % a: c for a, c in comments.items()},
           'pre': {'%04X' % a: c for a, c in pre.items()},
           'imm': {'%04X' % a: c for a, c in imms.items()},
           'consts': consts, 'cv': CV}, open('names.json', 'w'), indent=0)
print('rom names', len(rom_names), 'ram names', len(ram_names), 'locals', len(loc_names),
      'comments', len(comments), 'block comments', len(pre), 'symbolic immediates', len(imms), 'constants', len(CV))
