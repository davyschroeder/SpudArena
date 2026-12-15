# Spud Arena source recovery, stage 2: readable ca65 source with restored names, comments,
# constants and tables -- still assembling to a byte-identical ROM.
import sys, os, re, json
from collections import defaultdict, Counter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dis65
from dis65 import M
import emit_common as EC

ROM, OUT = sys.argv[1], sys.argv[2]
rom = open(ROM, 'rb').read()
d = dis65.run_tables(ROM)
N = json.load(open('names.json'))
T = json.load(open('tx.json'))

# ------------------------------------------------------------------ fragment texts (for tables/strings/constants)
frag_text = []
for i in T['order']:
    u = T['uses'][i]
    if u['name'] != 'Bash' or 'main.s' not in u['input'].get('command', ''): continue
    frag_text.append(T['results'].get(i, ''))
    frag_text += re.findall(r'"""(.*?)"""', u['input']['command'], re.S)
FT = re.sub(r'(?m)^\d+[:-]', '', '\n'.join(frag_text))

# ------------------------------------------------------------------ labels in bank 0
labels = {}
for a, n in EC.INC_LABELS.items(): labels[a] = n
for a, kinds in d.targets.items():
    if a in labels: continue
    if 'jsr' in kinds or 'tbl' in kinds or 'vec' in kinds: labels[a] = 'S_%04X' % a
    else: labels[a] = 'L_%04X' % a
reset = d.word(0xFFFC); nmi = d.word(0xFFEA); brkv = d.word(0xFFE6)
labels[reset] = 'Reset'; labels[nmi] = 'Nmi'; labels[brkv] = 'EmptyHandler'
def is_data(a): return 0x8000 <= a < 0xFFC0 and a not in d.owner
refs = defaultdict(set)   # target -> set of referencing instruction addrs
for a, (op, m, x, sz) in d.code.items():
    mn, md = M[op]
    t = EC.target_of(d, rom, a)
    if t is None: continue
    if md in ('rel', 'rell') or (mn in ('jsr', 'jmp') and md == 'abs'):
        refs[t].add(a)
    elif md in ('abs', 'absx', 'absy', 'absi', 'absxi', 'absil') and 0x8000 <= t < 0x10000 and is_data(t) and not EC.in_directive(t):
        labels.setdefault(t, 'D_%04X' % t); refs[t].add(a)
rom_names = {int(k, 16): v for k, v in N['rom'].items()}
taken = set()
for a, n in sorted(rom_names.items()):
    if a in EC.INC_LABELS: continue
    if n in taken or n in EC.INC_LABELS.values(): continue
    if a in d.owner and a not in d.code: continue     # never inside an instruction
    labels[a] = n; taken.add(n)
for a, n in ((0x8213, 'StateTab'), (0xBE08, 'EliteTab')):
    if labels.get(a, '').startswith(('D_', 'S_', 'L_')) or a not in labels: labels[a] = n
loc_names = {int(k, 16): v for k, v in N['locals'].items()}

# ------------------------------------------------------------------ scopes: which labels may be cheap locals (@)
GENERIC_L = lambda n: n.startswith('L_')
def is_global(a):
    n = labels[a]
    if a in EC.INC_LABELS: return True
    if GENERIC_L(n) and a in d.code: return False
    if a in d.code and n[0] == 'L' and n.startswith('L_'): return False
    return True
glob = set(a for a in labels if is_global(a))
# a local whose name came from the source keeps that name if it is a branch target inside one scope
def scope_of(a, gl):
    s = [g for g in gl if g <= a]
    return max(s) if s else None
changed = True
gl_sorted = sorted(glob)
while changed:
    changed = False
    import bisect
    gl_sorted = sorted(glob)
    def sc(a):
        i = bisect.bisect_right(gl_sorted, a) - 1
        return gl_sorted[i] if i >= 0 else None
    for a in list(labels):
        if a in glob: continue
        s = sc(a)
        if any(sc(r) != s for r in refs.get(a, ())) or s is None:
            glob.add(a); changed = True
final = {}
used_local = defaultdict(set)
gl_sorted = sorted(glob)
def sc(a):
    i = bisect.bisect_right(gl_sorted, a) - 1
    return gl_sorted[i] if i >= 0 else None
for a, n in labels.items():
    if a in glob:
        final[a] = n
    else:
        nm = loc_names.get(a)
        s = sc(a)
        if nm and nm not in used_local[s]:
            final[a] = nm; used_local[s].add(nm)
        else:
            final[a] = '@L%04X' % a
for a, n in final.items():
    if not n.startswith('@') and not n.startswith('L_'):
        pass
# a global L_ label that has a source local name: give it a readable global name
labels = final

# ------------------------------------------------------------------ strings (bank 9)
STR0, STR1 = 0x48000, 0x49868
strdefs = {}
for m in re.finditer(r'(?m)^\s*([A-Za-z_]\w*):\s*\.byte\s+(.+?)\s*(?:;.*)?$', FT):
    nm, body = m.group(1), m.group(2)
    b = EC.eval_byte_list(body, {})
    if b and b[-1] == 0: strdefs.setdefault(bytes(b), nm)
str_labels = {}     # cpu addr ($8000..) in bank 9 -> name
q = STR0; starts = []
while q < STR1:
    e = rom.index(b'\x00', q, STR1) + 1 if b'\x00' in rom[q:STR1] else STR1
    starts.append((q, e)); q = e
usedn = set()
for s, e in starts:
    n = strdefs.get(rom[s:e])
    if n and n not in usedn and n not in labels.values():
        str_labels[0x8000 + s - STR0] = n; usedn.add(n)
for s, e in starts:
    str_labels.setdefault(0x8000 + s - STR0, 'Str_%04X' % (0x8000 + s - STR0))
STR_BY_LO = dict(str_labels)

# ------------------------------------------------------------------ constants
CV = dict(N['cv'])
symval = {}                         # every symbol the evaluator may use
for a, n in labels.items():
    if not n.startswith('@'): symval[n] = 0x800000 | a
for a, n in str_labels.items(): symval[n] = 0x890000 | a
symval.update({k: v for k, v in CV.items() if k not in symval})
RAMN = {int(k, 16): v for k, v in N['ram'].items()}
_rn = {v: k for k, v in RAMN.items()}
PSTATE = _rn['char_attr']; PSIZE = _rn['coop'] - PSTATE
PSIZE //= 2
P2S = PSTATE + PSIZE
if 'stats' not in _rn and 'luck' in _rn: RAMN[_rn['luck'] - 16] = 'stats'
_romn = set(N['rom'].values()) | set(EC.INC_LABELS.values()) | set(EC.DATA_LABELS)
RAMN = {k: v for k, v in RAMN.items() if v not in _romn and v not in ('PSIZE', 'pstate', 'p2state', 'pstate_end')}
for a, n in RAMN.items(): symval.setdefault(n, a)
for nm, v in EC.DATA_LABELS.items(): symval.setdefault(nm, v)
# derive unknown constants from their uses in immediates
imm_src = {int(k, 16): v for k, v in N['imm'].items()}
derived = defaultdict(Counter)
for a, txt in imm_src.items():
    op, m, x, sz = d.code[a]
    val = rom[a - 0x8000 + 1] | ((rom[a - 0x8000 + 2] << 8) if sz == 3 else 0)
    ids = set(re.findall(r'[A-Za-z_]\w*', re.sub(r'\.loword|\.hiword|\.lobyte|\.hibyte|\.bankbyte', '', txt)))
    unknown = [i for i in ids if i not in symval]
    if len(unknown) != 1: continue
    u = unknown[0]
    for guess in range(0, 0x10000):
        pass
    # solve by trying the forms SYM, SYM*k, SYM+k, (SYM+k)*k2 via search over small values
    sol = None
    for g in list(range(0, 512)) + [val]:
        sv = dict(symval); sv[u] = g
        r = EC.evaluate(txt, sv)
        if r is not None and (r & (0xFF if sz == 2 else 0xFFFF)) == val:
            sol = g; break
    if sol is not None: derived[u][sol] += 1
for u, c in derived.items():
    if len(c) == 1:
        symval[u] = list(c)[0]; CV[u] = list(c)[0]

# ------------------------------------------------------------------ emit
out = []; w = out.append
w('; =====================================================================')
w(';  SPUD ARENA  -  homebrew SNES arena-survival roguelite')
w(';  65816 assembly for ca65 / ld65   (LoROM, FastROM, 512 KB)')
w(';')
w(';  RECOVERED SOURCE. The original main.s was lost; this file was rebuilt from the')
w(';  released ROM (header checksum 9996) by a tracing disassembler. Names, comments,')
w(';  constants and tables were restored by aligning every surviving fragment of the')
w(';  original source with the disassembly. Where no fragment survived, labels are')
w(';  generic: S_xxxx = subroutine, D_xxxx = data, @Lxxxx = branch target,')
w(';  V_xxxx / Z_xx = RAM. It assembles to a byte-identical ROM (see build.sh).')
w('; =====================================================================')
w('.p816')
w('.smart -')
w('')
w('.include "hw.inc"')
w('.include "ram.inc"')
w('.include "consts.inc"')
w('')
w('.macro A8')
w('    sep #$20')
w('.endmacro')
w('.macro A16')
w('    rep #$20')
w('.endmacro')
w('.macro FIX                    ; pixels -> fixed point (x64)')
w('    asl')
w('    asl')
w('    asl')
w('    asl')
w('    asl')
w('    asl')
w('.endmacro')
w('.macro PIX                    ; fixed point -> pixels (/64)')
w('    lsr')
w('    lsr')
w('    lsr')
w('    lsr')
w('    lsr')
w('    lsr')
w('.endmacro')
w('.macro ABS                    ; A = |A| (16-bit)')
w('    bpl :+')
w('    eor #$FFFF')
w('    inc')
w(':')
w('.endmacro')
w('')
w('.segment "CODE"')

COMMENTS = {int(k, 16): v for k, v in N['comments'].items()}
PRE = {int(k, 16): v for k, v in N['pre'].items()}
used_ram = {}
def ramname(v, dp):
    if P2S <= v < P2S + PSIZE:
        f = v - PSIZE
        if f in RAMN:
            used_ram[RAMN[f]] = f; return 'P2(%s)' % RAMN[f]
        nm = 'V_%04X' % f; used_ram[nm] = f; return 'P2(%s)' % nm
    if v in RAMN:
        n = RAMN[v]; used_ram[n] = v; return n
    n = ('Z_%02X' % v) if dp else ('V_%04X' % v)
    used_ram[n] = v; return n
def lab(a):
    if a in labels: return labels[a]
    return EC.lab_in_directive(a)

ADDRS = sorted(d.code)
import bisect as _bs
def nxt_instrs(a, k):
    i = _bs.bisect_right(ADDRS, a)
    return ADDRS[i:i + k]
def prv_instrs(a, k):
    i = _bs.bisect_left(ADDRS, a)
    return ADDRS[max(0, i - k):i]
STR_SINK_STA = {'shop_msg', 'ptr', 'tmp0'}
STR_SINK_JSR = {'PrintPtr', 'PrintStr', 'PrintPtrN', 'PrintAchNew'}
DATA_LO = {}
for nm, v in EC.DATA_LABELS.items():
    DATA_LO.setdefault(v & 0xFFFF, []).append(nm)
bank_imm = {}            # address of a bank immediate -> label it refers to
def instr_text_key(q):
    op = d.code[q][0]; mn, md = M[op]
    t = EC.target_of(d, rom, q)
    return mn, md, t
def immtext(a, sz, mn):
    val = rom[a - 0x8000 + 1] | ((rom[a - 0x8000 + 2] << 8) if sz == 3 else 0)
    if a in bank_imm:
        return '#^' + bank_imm[a]
    t = imm_src.get(a)
    if t:
        r = EC.evaluate(t, symval)
        if r is not None and (r & (0xFF if sz == 2 else 0xFFFF)) == val:
            return '#' + t
    if sz == 3 and mn == 'adc' and val in DATA_LO and len(DATA_LO[val]) == 1:
        k0 = instr_text_key(nxt_instrs(a, 1)[0])
        if k0[0] == 'sta' and k0[2] is not None and RAMN.get(k0[2]) in ('cgram_src', 'cgram_src2', 'tmp0'):
            return '#.loword(%s)' % DATA_LO[val][0]
    if sz == 3 and mn in ('lda', 'ldx', 'ldy'):
        nx = nxt_instrs(a, 4)
        # a text pointer handed to the print routines / message slots
        if val in STR_BY_LO and nx:
            m0, md0, t0 = instr_text_key(nx[0])
            sinks = [instr_text_key(q) for q in nx[:3]]
            if (m0 in ('sta', 'stx', 'sty') and t0 is not None and t0 < 0x2000 and RAMN.get(t0) in STR_SINK_STA) or \
               any(mm == 'jsr' and labels.get(tt) in STR_SINK_JSR for mm, md_, tt in sinks):
                return '#.loword(%s)' % STR_BY_LO[val]
        # a text pointer that reaches its sink after a 'bra'
        if val in STR_BY_LO and nx:
            m0, md0, t0 = instr_text_key(nx[0])
            if m0 == 'bra' and t0 in d.code:
                m1, md1, t1 = instr_text_key(t0)
                if m1 == 'sta' and t1 is not None and t1 < 0x2000 and RAMN.get(t1) in STR_SINK_STA:
                    return '#.loword(%s)' % STR_BY_LO[val]
        # DMA of a graphics block (ldx #src / ldy #len / jsr ...) and palette sources
        if val in DATA_LO and len(DATA_LO[val]) == 1 and nx:
            keys = [instr_text_key(q) for q in nx[:2]]
            if mn == 'ldx' and keys[0][0] == 'ldy' and len(keys) > 1 and keys[1][0] == 'jsr':
                return '#.loword(%s)' % DATA_LO[val][0]
            if keys[0][0] == 'sta' and keys[0][2] is not None and RAMN.get(keys[0][2]) in ('cgram_src', 'cgram_src2', 'tmp0'):
                return '#.loword(%s)' % DATA_LO[val][0]
        # a data-bank address: needs a matching bank byte nearby
        if val in DATA_LO and len(DATA_LO[val]) == 1:
            nm = DATA_LO[val][0]; bank = (EC.DATA_LABELS[nm] >> 16) & 0xFF
            for q in prv_instrs(a, 4) + nx:
                op = d.code[q][0]; mnq, mdq = M[op]
                if mdq in ('imm_m', 'imm_x') and rom[q - 0x8000 + 1] == bank and (d.code[q][3] == 2 or rom[q - 0x8000 + 2] == 0):
                    bank_imm[q] = nm
                    return '#.loword(%s)' % nm
    if sz == 3 and 0x8000 <= val and mn in ('lda', 'ldx', 'ldy') and (0x8000 | (val & 0x7FFF)) in str_labels and False:
        return '#.loword(%s)' % str_labels[val]
    if mn in ('and', 'ora', 'eor', 'bit', 'rep', 'sep') or val >= 0x1000:
        return ('#$%02X' % val) if sz == 2 else ('#$%04X' % val)
    if sz == 3 and val >= 0x8000: return '#$%04X' % val
    return '#%d' % val

IMM_CACHE = {}
def operand(a, op, m, x, sz):
    mn, md = M[op]
    if md in ('imm_m', 'imm_x', 'imm8') and a in IMM_CACHE:
        if mn == 'sep' and rom[a - 0x7FFF] == 0x20: return 'A8'
        if mn == 'rep' and rom[a - 0x7FFF] == 0x20: return 'A16'
        return '%s %s' % (mn, IMM_CACHE[a])
    b = [rom[a - 0x8000 + i] for i in range(sz)]
    wv = b[1] | (b[2] << 8) if sz >= 3 else 0
    if md == 'imp': return mn
    if md == 'acc': return mn
    if md in ('imm_m', 'imm_x', 'imm8'):
        if mn == 'sep' and b[1] == 0x20: return 'A8'
        if mn == 'rep' and b[1] == 0x20: return 'A16'
        return '%s %s' % (mn, immtext(a, sz, mn))
    if md in ('rel', 'rell'):
        return '%s %s' % (mn, lab(EC.target_of(d, rom, a)))
    if md in ('dp', 'dpx', 'dpy', 'dpi', 'dpxi', 'dpiy', 'dpil', 'dpily'):
        n = ramname(b[1], True)
        f = {'dp': '%s', 'dpx': '%s,x', 'dpy': '%s,y', 'dpi': '(%s)', 'dpxi': '(%s,x)', 'dpiy': '(%s),y',
             'dpil': '[%s]', 'dpily': '[%s],y'}[md]
        return '%s %s' % (mn, f % n)
    if md == 'sr': return '%s $%02X,s' % (mn, b[1])
    if md == 'sriy': return '%s ($%02X,s),y' % (mn, b[1])
    if md == 'pea': return '%s $%04X' % (mn, wv)
    if md in ('abs', 'absx', 'absy', 'absi', 'absxi', 'absil'):
        if mn in ('jsr', 'jmp') and md == 'abs': return '%s %s' % (mn, lab(wv))
        if 0x8000 <= wv < 0x10000:
            n = lab(wv) or ('$%04X' % wv)
            if n.startswith('@'): n = '$%04X' % wv
        elif wv < 0x2000: n = ramname(wv, False)
        elif wv in EC.HW: n = EC.HW[wv]
        else: n = '$%04X' % wv
        pre = 'a:' if wv < 0x100 and md in ('abs', 'absx', 'absy') else ''
        f = {'abs': '%s', 'absx': '%s,x', 'absy': '%s,y', 'absi': '(%s)', 'absxi': '(%s,x)', 'absil': '[%s]'}[md]
        return '%s %s' % (mn, pre + f % n)
    if md in ('long', 'longx'):
        v = b[1] | (b[2] << 8) | (b[3] << 16)
        if (v >> 16) in (0x80, 0x00) and lab(v & 0xFFFF):
            return '%s $800000 | (%s & $FFFF)%s' % (mn, lab(v & 0xFFFF), ',x' if md == 'longx' else '')
        return '%s f:$%06X%s' % (mn, v, ',x' if md == 'longx' else '')
    if md == 'blk': return '%s $%02X,$%02X' % (mn, b[2], b[1])
    return None

# --- table texts from fragments that reproduce the ROM bytes exactly
tabdefs = {}
lines = FT.split('\n')
for i, l in enumerate(lines):
    m = re.match(r'^([A-Za-z_]\w*):\s*(\.(?:word|byte)\b.*)$', l.strip())
    if not m: continue
    nm = m.group(1)
    body = [m.group(2)]
    j = i + 1
    while j < len(lines) and re.match(r'^\s+\.(word|byte)\b', lines[j]):
        body.append(lines[j].strip()); j += 1
    tabdefs.setdefault(nm, []).append(body)

dirs = {s: (e, t) for s, e, t in EC.DIRECTIVES}
def emit_data(s, e):
    q = s
    while q < e:
        if q in dirs:
            e2, t = dirs[q]; w(t); q = e2; continue
        ln = labels.get(q)
        nxt = q + 1
        while nxt < e and nxt not in labels and nxt not in dirs: nxt += 1
        if ln and q not in EC.INC_LABELS:
            done = False
            for body in tabdefs.get(ln, []):
                bts = EC.assemble_data(body, symval)
                if bts is not None and len(bts) <= nxt - q and bytes(bts) == rom[q - 0x8000:q - 0x8000 + len(bts)]:
                    w('%s: %s' % (ln, body[0]))
                    for bl in body[1:]: w('    ' + bl)
                    q += len(bts); done = True
                    break
            if done: continue
            # pointer / word tables recognised from their contents
            span = nxt - q
            ARENA_T = {'ArenaBank': ['^Arena%dTiles', 'bank'], 'ArenaTiles': ['.loword(Arena%dTiles)', 'w'],
                       'ArenaMaps': ['.loword(Arena%dMap)', 'w']}
            if ln in ARENA_T and span == 8:
                fmtA, kind = ARENA_T[ln]
                ok = True; ents = []
                for k in range(4):
                    nm = (fmtA % k).strip('^').replace('.loword(', '').rstrip(')')
                    full = EC.DATA_LABELS[nm]
                    want = ((full >> 16) & 0xFF) if kind == 'bank' else (full & 0xFFFF)
                    if d.word(q + 2 * k) != want: ok = False
                    ents.append(fmtA % k)
                if ok:
                    w('%s:' % ln); w('    .word ' + ', '.join(ents)); q = nxt; continue
            if span >= 2 and span % 2 == 0 and ln not in ('StateTab', 'EliteTab'):
                words = [d.word(q + k) for k in range(0, span, 2)]
                def render(wv):
                    if wv in STR_BY_LO: return '.loword(%s)' % STR_BY_LO[wv]
                    return None
                kinds = None
                if all(wv == 0 or wv in STR_BY_LO for wv in words) and len(set(words)) > 1 and sum(wv in STR_BY_LO for wv in words) >= len(words) - 1:
                    ents = [render(wv) or '0' for wv in words]; kinds = 'str'
                elif all(wv in DATA_LO and len(DATA_LO[wv]) == 1 for wv in words):
                    ents = ['.loword(%s)' % DATA_LO[wv][0] for wv in words]; kinds = 'data'
                elif all(wv < 0x2000 and wv in RAMN for wv in words):
                    ents = [RAMN[wv] for wv in words]; kinds = 'ram'
                    for wv in words: used_ram[RAMN[wv]] = wv
                elif any(b0[0].startswith('.word') for b0 in tabdefs.get(ln, [])):
                    ents = [str(wv) if wv < 0x8000 else '$%04X' % wv for wv in words]; kinds = 'word'
                if kinds:
                    w('%s:' % ln)
                    per = 4 if kinds in ('str', 'data') else 8
                    for k in range(0, len(ents), per):
                        w('    .word ' + ', '.join(ents[k:k + per]))
                    q = nxt
                    continue
            w('%s:' % ln)
            # pointer tables (code entry points)
            if ln in ('StateTab', 'EliteTab'):
                n = d.tablen.get(q, 0)
                for k in range(n):
                    w('    .word .loword(%s)' % labels[d.word(q + 2 * k)])
                q += 2 * n
                continue
        r = q
        while r < nxt:
            r2 = min(nxt, r + 16)
            w('    .byte ' + ','.join('$%02X' % rom[i - 0x8000] for i in range(r, r2)))
            r = r2
        q = nxt

for q in sorted(d.code):
    op_, m_, x_, sz_ = d.code[q]
    mn_, md_ = M[op_]
    if md_ in ('imm_m', 'imm_x', 'imm8') and mn_ not in ('rep', 'sep'):
        IMM_CACHE[q] = immtext(q, sz_, mn_)
for q, nm in bank_imm.items():
    IMM_CACHE[q] = '#^' + nm

st = (None, None)
a = 0x8000
while a < 0xFFC0:
    if a in d.code:
        op, m, x, sz = d.code[a]
        ln = labels.get(a)
        if ln and a not in EC.INC_LABELS:
            if not ln.startswith('@'):
                w('')
                for c in PRE.get(a, []): w('; ' + c)
                w('%s:' % ln)
            else:
                for c in PRE.get(a, []): w('    ; ' + c)
                w('%s:' % ln)
        elif a in PRE:
            for c in PRE[a]: w('    ; ' + c)
        if (m, x) != st:
            if m != st[0]: w('.a8' if m else '.a16')
            if x != st[1]: w('.i8' if x else '.i16')
            st = (m, x)
        # collapse the FIX / PIX / ABS macros
        def clean(q): return q not in labels and q not in COMMENTS and q not in PRE
        if op in (0x0A, 0x4A) and all(d.code.get(a + k, (None,))[0] == op for k in range(6)) and all(clean(a + k) for k in range(1, 6)):
            c = COMMENTS.get(a)
            line = '    ' + ('FIX' if op == 0x0A else 'PIX')
            w('%-40s; %s' % (line, c) if c else line)
            a += 6; continue
        if op == 0x10 and rom[a - 0x8000 + 1] == 4 and m == 0 and d.code.get(a + 2, (None,))[0] == 0x49 and d.word(a + 3) == 0xFFFF \
                and d.code.get(a + 5, (None,))[0] == 0x1A and clean(a + 2) and clean(a + 5) and refs.get(a + 6, set()) <= {a}:
            c = COMMENTS.get(a)
            w('%-40s; %s' % ('    ABS', c) if c else '    ABS')
            if a + 6 in labels and labels[a + 6].startswith('@'): del labels[a + 6]
            a += 6; continue
        txt = operand(a, op, m, x, sz)
        if txt is None:
            txt = '.byte ' + ','.join('$%02X' % rom[a - 0x8000 + i] for i in range(sz))
        c = COMMENTS.get(a)
        line = '    ' + txt
        if c: line = '%-40s; %s' % (line, c)
        w(line)
        a += sz
    else:
        s = a
        while a < 0xFFC0 and a not in d.code: a += 1
        st = (None, None)
        emit_data(s, a)
w('')
w('.segment "HEADER"')
w('    .byte "SPUD ARENA           "   ; title (21 bytes)')
hdr = rom[0x7FD5:0x7FE0]
w('    .byte ' + ','.join('$%02X' % c for c in hdr) + '   ; map mode, type, ROM/RAM size, region, licensee, version, checksum')
w('')
w('.segment "VECTORS"')
for q in range(0xFFE0, 0x10000, 2):
    v = d.word(q)
    w('    .word %s' % (('.loword(%s)' % labels[v]) if v in labels else '$%04X' % v))
w('')
w('.include "data.s"')
open(os.path.join(OUT, 'main.s'), 'w').write('\n'.join(out) + '\n')

# ------------------------------------------------------------------ include files
open(os.path.join(OUT, 'hw.inc'), 'w').write('; SNES hardware registers\n' + '\n'.join('%-10s = $%04X' % (n, v) for v, n in sorted(EC.HW.items())) + '\n')
rl = ['; Work RAM. Names restored from the original source where a fragment survived;',
      '; V_xxxx / Z_xx are unnamed. ($0000-$00FF direct page, $1000-$1BFF game state)',
      '',
      '; per-player state: swapped with p2state when player 2 acts',
      'pstate           = $%04X' % PSTATE,
      'PSIZE            = %d' % PSIZE,
      'pstate_end       = pstate + PSIZE',
      'p2state          = pstate_end',
      '.define P2(v) p2state+v-pstate',
      '']
for n, v in sorted(used_ram.items(), key=lambda t: (t[1], t[0])):
    rl.append(('%-16s = $%02X' if v < 0x100 else '%-16s = $%04X') % (n, v))
open(os.path.join(OUT, 'ram.inc'), 'w').write('\n'.join(rl) + '\n')
cl = ['; Constants restored from the original source (or derived from how the code uses them)']
hwnames = set(EC.HW.values())
labnames = set(n for n in labels.values()) | set(str_labels.values()) | set(EC.DATA_LABELS)
for k in sorted(CV):
    if k in used_ram or k in hwnames or k in labnames or k in ('PSIZE', 'pstate', 'p2state', 'pstate_end') or (k in symval and symval[k] != CV[k]): continue
    cl.append('%-18s = %d' % (k, CV[k]))
open(os.path.join(OUT, 'consts.inc'), 'w').write('\n'.join(cl) + '\n')
json.dump({'%04X' % k: v for k, v in str_labels.items()}, open(os.path.join(OUT, 'strlabels.json'), 'w'))
print('lines', len(out), 'named globals', sum(1 for n in labels.values() if not n.startswith(('S_', 'L_', 'D_', '@L'))),
      'generic globals', sum(1 for n in labels.values() if n.startswith(('S_', 'L_', 'D_'))),
      'named locals', sum(1 for n in labels.values() if n.startswith('@') and not n.startswith('@L')),
      'ram named', sum(1 for n in used_ram if not n.startswith(('V_', 'Z_'))), 'ram generic', sum(1 for n in used_ram if n.startswith(('V_', 'Z_'))),
      'strings named', len(str_labels), 'consts', len(CV))
