# Shared tables and helpers for the Spud Arena source recovery.
import re
from dis65 import M

# data placed in bank 0 by include/incbin of generator output: (start, end, directive)
DIRECTIVES = [
    (0x8E08, 0x8FA8, '.include "gfx/anim.inc"'),
    (0xFAA8, 0xFAD0, 'TitleMap: .incbin "gfx/title.bin"'),
    (0xFAD0, 0xFC58, '.include "gfx/arena.inc"'),
    (0xFC58, 0xFC88, '.include "gfx/elites.inc"'),
    (0xF0EA, 0xF118, '.include "gfx/enemies.inc"'),
    (0xFCF8, 0xFD98, 'ArenaPal: .incbin "gfx/arenapal.bin"'),
]
INC_LABELS = {0x8E08: 'MoonTab', 0x8F08: 'CandleTab', 0x8F48: 'RingTab', 0x8F68: 'SinTab',
              0xFAD0: 'ArenaGlowTab', 0xFBD0: 'ArenaHeartTab', 0xFC50: 'ArenaCalmTab',
              0xFC58: 'ElQuads', 0xF0EA: 'EtTile', 0xF112: 'EtTileNew', 0xFAA8: 'TitleMap', 0xFCF8: 'ArenaPal'}

def in_directive(v):
    return any(s <= v < e for s, e, t in DIRECTIVES)
def lab_in_directive(a):
    for s, e, t in DIRECTIVES:
        if s <= a < e:
            base = max(k for k in INC_LABELS if s <= k <= a)
            return INC_LABELS[base] if a == base else '%s+%d' % (INC_LABELS[base], a - base)
    return None

def cpu(off):
    return 0x800000 | ((off // 0x8000) << 16) | 0x8000 | (off % 0x8000)
# labels of data.s (24-bit addresses), names from the original where known
DATA_LABELS = {}
_layout = [
    (0x08000, [('GfxPal', 512), ('GfxPalMenu', 256), ('GfxPalChars', 3072), ('GfxPalCharSel', 512), ('GfxFont', 1536),
               ('GfxBg1', 16064), ('GfxBg1Map', 2048), ('GfxObj', 8192)]),
    (0x18000, [('MapTitle', 2048), ('MapShop', 2048), ('MapLevel', 2048), ('MapFog', 2048), ('MapEmbers', 2048),
               ('GfxScenePal', 96), ('GfxBg2Pal', 96), ('GfxObj2', 8192), ('GfxBg2', 5056)]),
    (0x20000, [('Arena0Tiles', 8960), ('Arena0Map', 8192), ('ArenaBg2Map', 2048), ('ArenaBg2Tiles', 800)]),
    (0x28000, [('Arena1Tiles', 13088), ('Arena1Map', 8192)]),
    (0x30000, [('Arena2Tiles', 14432), ('Arena2Map', 8192)]),
    (0x38000, [('Arena3Tiles', 9504), ('Arena3Map', 8192)]),
    (0x48000, [('StringBank', 0)]),
    (0x49868, [('GfxObj2M', 8192)]),
    (0x10000, [('SpcDriver', 0)]),
    (0x40000, [('SpcDriver2', 0)]),
]
for start, items in _layout:
    o = start
    for n, sz in items:
        DATA_LABELS[n] = cpu(o); o += sz

HW = {0x2100: 'INIDISP', 0x2101: 'OBSEL', 0x2102: 'OAMADDL', 0x2103: 'OAMADDH', 0x2104: 'OAMDATA', 0x2105: 'BGMODE',
      0x2106: 'MOSAIC', 0x2107: 'BG1SC', 0x2108: 'BG2SC', 0x2109: 'BG3SC', 0x210A: 'BG4SC', 0x210B: 'BG12NBA',
      0x210C: 'BG34NBA', 0x210D: 'BG1HOFS', 0x210E: 'BG1VOFS', 0x210F: 'BG2HOFS', 0x2110: 'BG2VOFS',
      0x2111: 'BG3HOFS', 0x2112: 'BG3VOFS', 0x2115: 'VMAIN', 0x2116: 'VMADDL', 0x2117: 'VMADDH',
      0x2118: 'VMDATAL', 0x2119: 'VMDATAH', 0x2121: 'CGADD', 0x2122: 'CGDATA', 0x2123: 'W12SEL',
      0x2124: 'W34SEL', 0x2125: 'WOBJSEL', 0x2126: 'WH0', 0x2127: 'WH1', 0x2128: 'WH2', 0x2129: 'WH3',
      0x212A: 'WBGLOG', 0x212B: 'WOBJLOG', 0x212C: 'TM', 0x212D: 'TS', 0x212E: 'TMW', 0x212F: 'TSW',
      0x2130: 'CGWSEL', 0x2131: 'CGADSUB', 0x2132: 'COLDATA', 0x2133: 'SETINI', 0x2137: 'SLHV',
      0x213E: 'STAT77', 0x213F: 'STAT78', 0x2140: 'APUIO0', 0x2141: 'APUIO1', 0x2142: 'APUIO2', 0x2143: 'APUIO3',
      0x2180: 'WMDATA', 0x2181: 'WMADDL', 0x2182: 'WMADDM', 0x2183: 'WMADDH',
      0x4200: 'NMITIMEN', 0x4202: 'WRMPYA', 0x4203: 'WRMPYB', 0x4204: 'WRDIVL', 0x4205: 'WRDIVH',
      0x4206: 'WRDIVB', 0x420B: 'MDMAEN', 0x420C: 'HDMAEN', 0x420D: 'MEMSEL', 0x4210: 'RDNMI', 0x4211: 'TIMEUP',
      0x4212: 'HVBJOY', 0x4214: 'RDDIVL', 0x4215: 'RDDIVH', 0x4216: 'RDMPYL', 0x4217: 'RDMPYH',
      0x4218: 'JOY1L', 0x4219: 'JOY1H', 0x421A: 'JOY2L', 0x421B: 'JOY2H'}
for ch in range(8):
    b = 0x4300 + ch * 16
    for k, n in ((0, 'DMAP'), (1, 'BBAD'), (2, 'A1TL'), (3, 'A1TH'), (4, 'A1B'), (5, 'DASL'), (6, 'DASH'),
                 (7, 'DASB'), (8, 'A2AL'), (9, 'A2AH'), (10, 'NTRL')):
        HW[b + k] = '%s%d' % (n, ch)

def target_of(d, rom, a):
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

# ------------------------------------------------------------------ ca65 expression evaluation
def evaluate(expr, sym):
    e = expr.strip()
    if not e: return None
    e = re.sub(r'\.loword\s*\(', 'LOWORD(', e, flags=re.I)
    e = re.sub(r'\.hiword\s*\(', 'HIWORD(', e, flags=re.I)
    e = re.sub(r'\.lobyte\s*\(', 'LOBYTE(', e, flags=re.I)
    e = re.sub(r'\.hibyte\s*\(', 'HIBYTE(', e, flags=re.I)
    e = re.sub(r'\.bankbyte\s*\(', 'BANK(', e, flags=re.I)
    if re.search(r'\.[A-Za-z]', e): return None
    e = re.sub(r'\$([0-9A-Fa-f]+)', lambda m: str(int(m.group(1), 16)), e)
    e = re.sub(r'%([01]+)', lambda m: str(int(m.group(1), 2)), e)
    # unary ^ (bank byte), < (low byte), > (high byte)
    e = re.sub(r'(^|[(,+\-*|&/ ])\^\s*', r'\1BANKU ', e)
    e = re.sub(r'(^|[(,+\-*|&/ ])<\s*(?![<=])', r'\1LOU ', e)
    e = re.sub(r'(^|[(,+\-*|&/ ])>\s*(?![>=])', r'\1HIU ', e)
    def idrep(m):
        n = m.group(0)
        if n in ('LOWORD', 'HIWORD', 'LOBYTE', 'HIBYTE', 'BANK', 'BANKU', 'LOU', 'HIU'): return n
        if n in sym: return str(sym[n])
        raise KeyError(n)
    try:
        e = re.sub(r'[A-Za-z_][A-Za-z0-9_]*', idrep, e)
    except KeyError:
        return None
    e = e.replace('/', '//')
    e = re.sub(r'BANKU (\d+|\([^()]*\))', r'BANK(\1)', e)
    e = re.sub(r'LOU (\d+|\([^()]*\))', r'LOBYTE(\1)', e)
    e = re.sub(r'HIU (\d+|\([^()]*\))', r'HIBYTE(\1)', e)
    if re.search(r'BANKU|LOU|HIU', e): return None
    if not re.match(r'^[0-9A-Z_+\-*/()<>|&~^ ]+$', e): return None
    env = {'LOWORD': lambda v: v & 0xFFFF, 'HIWORD': lambda v: (v >> 16) & 0xFFFF, 'LOBYTE': lambda v: v & 0xFF,
           'HIBYTE': lambda v: (v >> 8) & 0xFF, 'BANK': lambda v: (v >> 16) & 0xFF}
    try:
        return int(eval(e, {'__builtins__': {}}, env))
    except Exception:
        return None

def split_items(body):
    items = []; cur = ''; q = False; depth = 0
    for c in body:
        if c == '"': q = not q
        if c == ',' and not q and depth == 0:
            items.append(cur.strip()); cur = ''; continue
        if not q:
            if c == '(': depth += 1
            if c == ')': depth -= 1
        cur += c
    if cur.strip(): items.append(cur.strip())
    return items

def strip_comment(s):
    out = ''; q = False
    for c in s:
        if c == '"': q = not q
        if c == ';' and not q: break
        out += c
    return out

def eval_byte_list(body, sym):
    out = []
    for it in split_items(strip_comment(body)):
        if it.startswith('"') and it.endswith('"'):
            out += [ord(c) for c in it[1:-1]]
        else:
            v = evaluate(it, sym)
            if v is None: return None
            out.append(v & 0xFF)
    return out

def assemble_data(lines, sym):
    out = []
    for l in lines:
        l = strip_comment(l).strip()
        m = re.match(r'^\.(word|byte)\s+(.*)$', l)
        if not m: return None
        if m.group(1) == 'byte':
            b = eval_byte_list(m.group(2), sym)
            if b is None: return None
            out += b
        else:
            for it in split_items(m.group(2)):
                v = evaluate(it, sym)
                if v is None: return None
                v &= 0xFFFF; out += [v & 255, v >> 8]
    return out
