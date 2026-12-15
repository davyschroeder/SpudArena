# 65816 tracing disassembler for the Spud Arena code bank (LoROM bank $80, $8000-$FFFF).
# Tracks the M/X flags through REP/SEP/PHP/PLP and along jsr/jmp/branches, so instruction
# lengths are right; everything never reached as code is emitted as data.
import sys, json

M = {}  # opcode -> (mnemonic, mode)
_ops = """
00 brk sig;01 ora dpxi;02 cop sig;03 ora sr;04 tsb dp;05 ora dp;06 asl dp;07 ora dpil;08 php imp;09 ora imm_m;0A asl acc;0B phd imp;0C tsb abs;0D ora abs;0E asl abs;0F ora long
10 bpl rel;11 ora dpiy;12 ora dpi;13 ora sriy;14 trb dp;15 ora dpx;16 asl dpx;17 ora dpily;18 clc imp;19 ora absy;1A inc acc;1B tcs imp;1C trb abs;1D ora absx;1E asl absx;1F ora longx
20 jsr abs;21 and dpxi;22 jsl long;23 and sr;24 bit dp;25 and dp;26 rol dp;27 and dpil;28 plp imp;29 and imm_m;2A rol acc;2B pld imp;2C bit abs;2D and abs;2E rol abs;2F and long
30 bmi rel;31 and dpiy;32 and dpi;33 and sriy;34 bit dpx;35 and dpx;36 rol dpx;37 and dpily;38 sec imp;39 and absy;3A dec acc;3B tsc imp;3C bit absx;3D and absx;3E rol absx;3F and longx
40 rti imp;41 eor dpxi;42 wdm sig;43 eor sr;44 mvp blk;45 eor dp;46 lsr dp;47 eor dpil;48 pha imp;49 eor imm_m;4A lsr acc;4B phk imp;4C jmp abs;4D eor abs;4E lsr abs;4F eor long
50 bvc rel;51 eor dpiy;52 eor dpi;53 eor sriy;54 mvn blk;55 eor dpx;56 lsr dpx;57 eor dpily;58 cli imp;59 eor absy;5A phy imp;5B tcd imp;5C jml long;5D eor absx;5E lsr absx;5F eor longx
60 rts imp;61 adc dpxi;62 per rell;63 adc sr;64 stz dp;65 adc dp;66 ror dp;67 adc dpil;68 pla imp;69 adc imm_m;6A ror acc;6B rtl imp;6C jmp absi;6D adc abs;6E ror abs;6F adc long
70 bvs rel;71 adc dpiy;72 adc dpi;73 adc sriy;74 stz dpx;75 adc dpx;76 ror dpx;77 adc dpily;78 sei imp;79 adc absy;7A ply imp;7B tdc imp;7C jmp absxi;7D adc absx;7E ror absx;7F adc longx
80 bra rel;81 sta dpxi;82 brl rell;83 sta sr;84 sty dp;85 sta dp;86 stx dp;87 sta dpil;88 dey imp;89 bit imm_m;8A txa imp;8B phb imp;8C sty abs;8D sta abs;8E stx abs;8F sta long
90 bcc rel;91 sta dpiy;92 sta dpi;93 sta sriy;94 sty dpx;95 sta dpx;96 stx dpy;97 sta dpily;98 tya imp;99 sta absy;9A txs imp;9B txy imp;9C stz abs;9D sta absx;9E stz absx;9F sta longx
A0 ldy imm_x;A1 lda dpxi;A2 ldx imm_x;A3 lda sr;A4 ldy dp;A5 lda dp;A6 ldx dp;A7 lda dpil;A8 tay imp;A9 lda imm_m;AA tax imp;AB plb imp;AC ldy abs;AD lda abs;AE ldx abs;AF lda long
B0 bcs rel;B1 lda dpiy;B2 lda dpi;B3 lda sriy;B4 ldy dpx;B5 lda dpx;B6 ldx dpy;B7 lda dpily;B8 clv imp;B9 lda absy;BA tsx imp;BB tyx imp;BC ldy absx;BD lda absx;BE ldx absy;BF lda longx
C0 cpy imm_x;C1 cmp dpxi;C2 rep imm8;C3 cmp sr;C4 cpy dp;C5 cmp dp;C6 dec dp;C7 cmp dpil;C8 iny imp;C9 cmp imm_m;CA dex imp;CB wai imp;CC cpy abs;CD cmp abs;CE dec abs;CF cmp long
D0 bne rel;D1 cmp dpiy;D2 cmp dpi;D3 cmp sriy;D4 pei dpi;D5 cmp dpx;D6 dec dpx;D7 cmp dpily;D8 cld imp;D9 cmp absy;DA phx imp;DB stp imp;DC jml absil;DD cmp absx;DE dec absx;DF cmp longx
E0 cpx imm_x;E1 sbc dpxi;E2 sep imm8;E3 sbc sr;E4 cpx dp;E5 sbc dp;E6 inc dp;E7 sbc dpil;E8 inx imp;E9 sbc imm_m;EA nop imp;EB xba imp;EC cpx abs;ED sbc abs;EE inc abs;EF sbc long
F0 beq rel;F1 sbc dpiy;F2 sbc dpi;F3 sbc sriy;F4 pea pea;F5 sbc dpx;F6 inc dpx;F7 sbc dpily;F8 sed imp;F9 sbc absy;FA plx imp;FB xce imp;FC jsr absxi;FD sbc absx;FE inc absx;FF sbc longx
"""
for row in _ops.strip().split('\n'):
    for it in row.split(';'):
        it = it.strip()
        if not it: continue
        op, mn, md = it.split()
        M[int(op, 16)] = (mn, md)
assert len(M) == 256

SIZE = {'imp': 1, 'acc': 1, 'imm8': 2, 'sig': 2, 'dp': 2, 'dpx': 2, 'dpy': 2, 'dpi': 2, 'dpxi': 2, 'dpiy': 2,
        'dpil': 2, 'dpily': 2, 'sr': 2, 'sriy': 2, 'rel': 2, 'abs': 3, 'absx': 3, 'absy': 3, 'absi': 3,
        'absxi': 3, 'absil': 3, 'pea': 3, 'rell': 3, 'blk': 3, 'long': 4, 'longx': 4}

def isize(op, m, x):
    mn, md = M[op]
    if md == 'imm_m': return 2 if m else 3
    if md == 'imm_x': return 2 if x else 3
    return SIZE[md]

BASE = 0x8000  # bank-0 CPU address of file offset 0

class Dis:
    def __init__(self, rom):
        self.rom = rom
        self.b0 = rom[0:0x8000]
        self.code = {}       # addr -> (op, m, x, size)
        self.owner = {}      # byte addr -> instruction start
        self.targets = {}    # addr -> set of kinds ('jsr','jmp','br','tbl','vec')
        self.conflicts = []
        self.tables = {}     # table addr -> list of entries (code pointers)
        self.notes = []
    def byte(self, a): return self.b0[a - BASE]
    def word(self, a): return self.b0[a - BASE] | (self.b0[a - BASE + 1] << 8)
    def mark(self, a, kind):
        self.targets.setdefault(a, set()).add(kind)
    def trace(self, start, m, x, kind='jsr'):
        work = [(start, m, x, kind)]
        while work:
            a, m, x, kind = work.pop()
            self.mark(a, kind)
            pstack = []
            while True:
                if not (0x8000 <= a <= 0xFFFF):
                    self.notes.append('left bank at %04X' % a); break
                if a in self.code:
                    op, m0, x0, sz = self.code[a]
                    if (m0, x0) != (m, x):
                        self.conflicts.append((a, (m0, x0), (m, x)))
                    break
                if a in self.owner:
                    self.conflicts.append((a, 'overlap', self.owner[a])); break
                op = self.byte(a)
                mn, md = M[op]
                sz = isize(op, m, x)
                if a + sz > 0x10000: break
                self.code[a] = (op, m, x, sz)
                for i in range(sz): self.owner[a + i] = a
                nxt = a + sz
                # flag changes
                if mn == 'rep':
                    v = self.byte(a + 1)
                    if v & 0x20: m = 0
                    if v & 0x10: x = 0
                elif mn == 'sep':
                    v = self.byte(a + 1)
                    if v & 0x20: m = 1
                    if v & 0x10: x = 1
                elif mn == 'php':
                    pstack.append((m, x))
                elif mn == 'plp':
                    if pstack: m, x = pstack.pop()
                elif mn == 'xce':
                    pass
                # control flow
                if md == 'rel':
                    off = self.byte(a + 1); off = off - 256 if off >= 128 else off
                    t = (nxt + off) & 0xFFFF
                    work.append((t, m, x, 'br'))
                    if mn == 'bra': break
                elif md == 'rell':
                    off = self.word(a + 1); off = off - 65536 if off >= 32768 else off
                    t = (nxt + off) & 0xFFFF
                    if mn == 'brl':
                        work.append((t, m, x, 'br')); break
                elif mn == 'jsr' and md == 'abs':
                    t = self.word(a + 1)
                    work.append((t, m, x, 'jsr'))
                elif mn == 'jsl' or (mn == 'jml' and md == 'long'):
                    t = self.word(a + 1); bank = self.byte(a + 3)
                    if bank in (0x80, 0x00):
                        work.append((t, m, x, 'jsr' if mn == 'jsl' else 'jmp'))
                    else:
                        self.notes.append('far %s to %02X:%04X at %04X' % (mn, bank, t, a))
                    if mn == 'jml': break
                elif mn == 'jmp' and md == 'abs':
                    work.append((self.word(a + 1), m, x, 'jmp')); break
                elif md in ('absxi',):
                    tb = self.word(a + 1)
                    self.tables.setdefault(tb, (m, x, a))
                    if mn == 'jmp': break
                elif md in ('absi', 'absil'):
                    ptr = self.word(a + 1)
                    # pattern: lda TABLE,x/y ; sta ptr ; jmp (ptr)
                    prev = [p for p in sorted(self.code) if p < a][-2:]
                    if len(prev) == 2 and M[self.code[prev[1]][0]][0] == 'sta' and M[self.code[prev[0]][0]] in (('lda', 'absy'), ('lda', 'absx')):
                        tb = self.word(prev[0] + 1)
                        self.tables.setdefault(tb, (m, x, a))
                    else:
                        self.notes.append('indirect %s at %04X via %04X' % (mn, a, ptr))
                    break
                elif mn in ('rts', 'rtl', 'rti', 'stp'):
                    break
                a = nxt

def run(rom_path, extra_entries=()):
    rom = open(rom_path, 'rb').read()
    d = Dis(rom)
    nmi = d.word(0xFFEA); irq = d.word(0xFFEE); reset = d.word(0xFFFC)
    d.trace(reset, 1, 1, 'vec')
    d.trace(nmi, 0, 0, 'vec')
    if irq not in (0, 0xFFFF): d.trace(irq, 0, 0, 'vec')
    for a, m, x in extra_entries: d.trace(a, m, x, 'tbl')
    return d

if __name__ == '__main__':
    d = run(sys.argv[1])
    print('code bytes', len(d.owner), 'instructions', len(d.code))
    print('tables', ['%04X' % t for t in d.tables])
    print('conflicts', len(d.conflicts), d.conflicts[:10])
    print('notes', d.notes[:20])

def plausible_code(d, t):
    if not (0x8000 <= t < 0xFFC0): return False
    op = d.byte(t)
    return op not in (0x00, 0xFF, 0x02, 0x42, 0xDB)

def run_tables(rom_path, extra=()):
    d = run(rom_path, extra)
    done = set()
    while True:
        new = [t for t in d.tables if t not in done]
        if not new: break
        for tb in new:
            done.add(tb)
            m, x, site = d.tables[tb]
            ents = []
            a = tb
            while a < 0xFFC0:
                if a in d.owner: break
                w = d.word(a)
                if not plausible_code(d, w): break
                # a table entry must not land inside already-known instructions (except at starts)
                if w in d.owner and w not in d.code: break
                ents.append(w); a += 2
            d.tablen = getattr(d, 'tablen', {}); d.tablen[tb] = len(ents)
            for w in ents: d.trace(w, m, x, 'tbl')
    return d

def fmt(d, a):
    op, m, x, sz = d.code[a]
    mn, md = M[op]
    b = [d.byte(a + i) for i in range(sz)]
    v = b[1] | (b[2] << 8) if sz >= 3 else (b[1] if sz >= 2 else 0)
    if sz == 4: v |= b[3] << 16
    return '%04X  %-12s %s %s' % (a, ' '.join('%02X' % q for q in b), mn, md + (' $%X' % v if sz > 1 else ''))
