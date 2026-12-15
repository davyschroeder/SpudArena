#!/usr/bin/env python3
# Spud Arena sound driver: SPC700 sequencer + SFX, synthesized BRR samples and
# 16 procedurally composed songs (1 horror title theme + 15 drum & bass / neurofunk tracks).
import os, math, random

OUTDIR = os.path.dirname(os.path.abspath(__file__))
ORG = 0x0200

# ============================================================== mini SPC700 assembler
code = []
def L(n): code.append(('L', n))
def B(*b): code.append(bytes(b))
def REL(op, lab): code.append(('R', op, lab))
def ABS(op, lab, off=0): code.append(('A', op, lab, off))
def W(lab, off=0): code.append(('W', lab, off))          # .word label

# dp variables
LAST, VNEXT, VCUR, VREG = 0x10, 0x11, 0x12, 0x13
T0, T1, T2, T3, T4, T5, T6, NONM, FLGB = 0x14, 0x15, 0x16, 0x17, 0x18, 0x19, 0x1A, 0x1B, 0x1C
TPTR, KON, KOF, MON, MTICK, MTPB, MSTEP, MROW, MROWS, MLOOP = 0x20, 0x22, 0x23, 0x24, 0x25, 0x26, 0x27, 0x28, 0x29, 0x2A
MORD, C39, TCNT = 0x2B, 0x2D, 0x2F
PPLO, PPHI, IVOL, WRATE, WDEPTH, WPHASE = 0x30, 0x36, 0x3C, 0x42, 0x48, 0x4E
SPL, SPH, SDL, SDH, SDUR = 0x80, 0x88, 0x90, 0x98, 0xA0

def mov_dp_imm(dp, v): B(0x8F, v & 255, dp)
def mov_a_imm(v): B(0xE8, v & 255)
def mov_x_imm(v): B(0xCD, v)
def mov_y_imm(v): B(0x8D, v)
def mov_dp_a(dp): B(0xC4, dp)
def mov_a_dp(dp): B(0xE4, dp)
def mov_a_dpx(dp): B(0xF4, dp)
def mov_dpx_a(dp): B(0xD4, dp)
def mov_x_dp(dp): B(0xF8, dp)
def mov_y_dpx(dp): B(0xFB, dp)
def mov_a_ind(dp): B(0xF7, dp)        # mov a,[dp]+y
def mov_ind_a(dp): B(0xD7, dp)        # mov [dp]+y,a
def inc_dp(dp): B(0xAB, dp)
def dec_dp(dp): B(0x8B, dp)
INC_X, DEC_X, INC_Y, INC_A, DEC_A = 0x3D, 0x1D, 0xFC, 0xBC, 0x9C
def op(*b): B(*b)

# ---------------------------------------------------------------- init
L('start')
op(0x20)                              # clrp
mov_a_imm(0); mov_x_imm(0x10)
L('zdp'); op(0xAF)                    # mov (x)+,a
op(0xC8, 0xC0); REL(0xD0, 'zdp')      # cmp x,#$C0 / bne
mov_x_imm(0)
L('ini')
ABS(0xF5, 'initTbl'); op(0x68, 0xFF); REL(0xF0, 'inidone')
mov_dp_a(0xF2); op(INC_X); ABS(0xF5, 'initTbl'); mov_dp_a(0xF3); op(INC_X)
REL(0x2F, 'ini')
L('inidone')
# clear echo buffer $D000-$EFFF
mov_dp_imm(TPTR, 0); mov_dp_imm(TPTR + 1, 0xD0); mov_y_imm(0)
L('cz'); mov_a_imm(0); mov_ind_a(TPTR); op(INC_Y); REL(0xD0, 'cz')
inc_dp(TPTR + 1); mov_a_dp(TPTR + 1); op(0x68, 0xF0); REL(0xD0, 'cz')
mov_dp_imm(0xF2, 0x6C); mov_dp_imm(0xF3, 0x00)    # FLG: unmute, echo writes on
mov_dp_imm(FLGB, 0x00)
mov_dp_imm(C39, 39); mov_dp_imm(C39 + 1, 0)
mov_dp_imm(0xFA, 64)                  # timer0: 125 Hz (sfx)
mov_dp_imm(0xFB, 43)                  # timer1: 186 Hz (music)
mov_dp_imm(0xF1, 0x03)
mov_a_dp(0xF4); mov_dp_a(LAST)

# ---------------------------------------------------------------- main loop
L('main')
mov_a_dp(0xF4); op(0x64, LAST); REL(0xF0, 'nocmd')
mov_dp_a(LAST); mov_a_dp(0xF5); REL(0xF0, 'nocmd')
ABS(0x3F, 'cmd')
L('nocmd')
mov_a_dp(0xFD); REL(0xF0, 'nosfx'); ABS(0x3F, 'sfxtick')
L('nosfx')
mov_a_dp(0xFE); REL(0xF0, 'main')
mov_dp_a(TCNT)
L('mt'); ABS(0x3F, 'musictick'); dec_dp(TCNT); REL(0xD0, 'mt')
REL(0x2F, 'main')

L('cmd')
REL(0x30, 'cmdmus')                   # bmi
ABS(0x5F, 'playsfx')                  # jmp
L('cmdmus')
op(0x68, 0xFF); REL(0xD0, 'cmdsong')
mov_dp_imm(MON, 0)
mov_dp_imm(0xF2, 0x5C); mov_dp_imm(0xF3, 0x3F)
op(0x6F)
L('cmdsong'); op(0x28, 0x7F); ABS(0x5F, 'playsong')

# ---------------------------------------------------------------- SFX on voices 6/7
L('playsfx')
op(DEC_A); mov_y_imm(10); op(0xCF); op(0x5D)          # x = (id-1)*10
mov_a_dp(VNEXT); op(0x48, 1); mov_dp_a(VNEXT); op(0x08, 6); mov_dp_a(VCUR)
op(0x9F); mov_dp_a(VREG)                               # xcn
mov_dp_a(0xF2)
ABS(0xF5, 'sfx', 5); mov_dp_a(0xF3)
inc_dp(0xF2); mov_dp_a(0xF3)
inc_dp(0xF2); ABS(0xF5, 'sfx', 1); mov_dp_a(0xF3); mov_dp_a(T0)
inc_dp(0xF2); ABS(0xF5, 'sfx', 2); mov_dp_a(0xF3); mov_dp_a(T1)
inc_dp(0xF2); ABS(0xF5, 'sfx', 0); mov_dp_a(0xF3)
inc_dp(0xF2); ABS(0xF5, 'sfx', 6); mov_dp_a(0xF3)
inc_dp(0xF2); ABS(0xF5, 'sfx', 7); mov_dp_a(0xF3)
ABS(0xF5, 'sfx', 3); mov_dp_a(T2)
ABS(0xF5, 'sfx', 4); mov_dp_a(T3)
ABS(0xF5, 'sfx', 8); mov_dp_a(T4)
ABS(0xF5, 'sfx', 9); mov_dp_a(T5)
mov_x_dp(VCUR)
mov_a_dp(T0); mov_dpx_a(SPL)
mov_a_dp(T1); mov_dpx_a(SPH)
mov_a_dp(T2); mov_dpx_a(SDL)
mov_a_dp(T3); mov_dpx_a(SDH)
mov_a_dp(T4); mov_dpx_a(SDUR)
ABS(0xF5, 'bits'); mov_dp_a(T6)
mov_a_dp(T5); REL(0xF0, 'nonoise')
mov_dp_imm(0xF2, 0x6C); mov_a_dp(T5); op(0x04, FLGB); mov_dp_a(0xF3)
mov_a_dp(NONM); op(0x04, T6); mov_dp_a(NONM)
REL(0x2F, 'setnon')
L('nonoise')
mov_a_dp(T6); op(0x48, 0xFF); op(0x24, NONM); mov_dp_a(NONM)
L('setnon')
mov_dp_imm(0xF2, 0x3D); mov_a_dp(NONM); mov_dp_a(0xF3)
mov_dp_imm(0xF2, 0x5C); mov_dp_imm(0xF3, 0x00)
mov_dp_imm(0xF2, 0x4C); mov_a_dp(T6); mov_dp_a(0xF3)
op(0x6F)

L('sfxtick')
mov_x_imm(7)
L('stl')
mov_a_dpx(SDUR); REL(0xF0, 'sskip')
op(DEC_A); mov_dpx_a(SDUR); REL(0xD0, 'scont')
mov_dp_imm(0xF2, 0x5C); ABS(0xF5, 'bits'); mov_dp_a(0xF3)
REL(0x2F, 'sskip')
L('scont')
mov_a_dpx(SPL); mov_dp_a(T0); mov_a_dpx(SPH); mov_dp_a(T1)
mov_a_dpx(SDL); mov_dp_a(T2); mov_a_dpx(SDH); mov_dp_a(T3)
op(0xBA, T0); op(0x7A, T2); op(0xDA, T0)
mov_a_dp(T0); mov_dpx_a(SPL); mov_a_dp(T1); mov_dpx_a(SPH)
op(0x7D); op(0x9F); op(0x08, 2); mov_dp_a(0xF2)
mov_a_dp(T0); mov_dp_a(0xF3); inc_dp(0xF2)
mov_a_dp(T1); op(0x28, 0x3F); mov_dp_a(0xF3)
L('sskip')
op(DEC_X); op(0xC8, 5); REL(0xD0, 'stl')
op(0x6F)

# ---------------------------------------------------------------- music
L('playsong')                         # A = song number
op(0x1C); op(0xFD)                    # asl a / mov y,a
ABS(0xF6, 'songtab'); mov_dp_a(TPTR)
ABS(0xF6, 'songtab', 1); mov_dp_a(TPTR + 1)
mov_dp_imm(0xF2, 0x5C); mov_dp_imm(0xF3, 0x3F)        # release all music voices
mov_y_imm(0)
mov_a_ind(TPTR); mov_dp_a(MTPB); op(INC_Y)
mov_a_ind(TPTR); mov_dp_a(MROWS); op(INC_Y)
mov_a_ind(TPTR); mov_dp_a(MLOOP)
mov_x_imm(0)
L('ins')
op(0x7D); op(0x9F); op(0x08, 4); mov_dp_a(0xF2)
op(INC_Y); mov_a_ind(TPTR); mov_dp_a(0xF3)           # srcn
inc_dp(0xF2); op(INC_Y); mov_a_ind(TPTR); mov_dp_a(0xF3)   # adsr1
inc_dp(0xF2); op(INC_Y); mov_a_ind(TPTR); mov_dp_a(0xF3)   # adsr2
op(INC_Y); mov_a_ind(TPTR); mov_dpx_a(IVOL)
op(INC_Y); mov_a_ind(TPTR); mov_dpx_a(WRATE)
op(INC_Y); mov_a_ind(TPTR); mov_dpx_a(WDEPTH)
op(INC_X); op(0xC8, 6); REL(0xD0, 'ins')
op(0xBA, TPTR); op(0x7A, C39); op(0xDA, MORD)
mov_dp_imm(MSTEP, 0); mov_dp_imm(MROW, 0); mov_dp_imm(MTICK, 1); mov_dp_imm(MON, 1)
op(0x6F)

L('musictick')
mov_a_dp(MON); REL(0xD0, 'mton'); op(0x6F)
L('mton')
# wobble (volume LFO) on channels with a rate
mov_x_imm(0)
L('wl')
mov_a_dpx(WRATE); REL(0xF0, 'wn')
op(0x60); op(0x94, WPHASE); mov_dpx_a(WPHASE)        # clrc / adc a,dp+x
REL(0x10, 'wpos'); op(0x48, 0xFF)
L('wpos'); op(0x1C)                                    # asl a  -> 0..254
mov_y_dpx(WDEPTH); op(0xCF)                            # mul ya
op(0xDD); op(0x48, 0xFF)                               # mov a,y / eor #$ff
mov_y_dpx(IVOL); op(0xCF)                              # ya = ivol*(255-d)
op(0x7D); op(0x9F); mov_dp_a(0xF2)
op(0xDD); mov_dp_a(0xF3); inc_dp(0xF2); mov_dp_a(0xF3)
L('wn')
op(INC_X); op(0xC8, 6); REL(0xD0, 'wl')
dec_dp(MTICK); REL(0xF0, 'dostep'); op(0x6F)

L('dostep')
mov_a_dp(MTPB); mov_dp_a(MTICK)
mov_a_dp(MSTEP); REL(0xD0, 'nobar')
# load order row: tptr = mord + row*12
mov_a_dp(MROW); mov_y_imm(12); op(0xCF); op(0x7A, MORD); op(0xDA, TPTR)
mov_y_imm(0); mov_x_imm(0)
L('lr')
mov_a_ind(TPTR); mov_dpx_a(PPLO); op(INC_Y)
mov_a_ind(TPTR); mov_dpx_a(PPHI); op(INC_Y)
op(INC_X); op(0xC8, 6); REL(0xD0, 'lr')
L('nobar')
mov_dp_imm(KON, 0); mov_dp_imm(KOF, 0)
mov_x_imm(0)
L('chl')
mov_a_dpx(PPHI); REL(0xF0, 'chn')
mov_dp_a(TPTR + 1); mov_a_dpx(PPLO); mov_dp_a(TPTR)
op(0xEB, MSTEP); mov_a_ind(TPTR)                     # mov y,mstep / mov a,[tptr]+y
REL(0xF0, 'chn')
op(0x68, 1); REL(0xD0, 'note')
ABS(0xF5, 'bits'); op(0x04, KOF); mov_dp_a(KOF)
REL(0x2F, 'chn')
L('note')
op(0x1C); op(0xFD)                                     # asl / mov y,a
op(0x7D); op(0x9F); op(0x08, 2); mov_dp_a(0xF2)
ABS(0xF6, 'ptab'); mov_dp_a(0xF3); inc_dp(0xF2)
ABS(0xF6, 'ptab', 1); mov_dp_a(0xF3)
op(0x7D); op(0x9F); mov_dp_a(0xF2)
mov_a_dpx(IVOL); mov_dp_a(0xF3); inc_dp(0xF2); mov_dp_a(0xF3)
mov_a_imm(0x40); mov_dpx_a(WPHASE)
ABS(0xF5, 'bits'); op(0x04, KON); mov_dp_a(KON)
L('chn')
op(INC_X); op(0xC8, 6); REL(0xD0, 'chl')
mov_dp_imm(0xF2, 0x5C); mov_a_dp(KOF); mov_dp_a(0xF3)
mov_a_dp(KON); REL(0xF0, 'nokon')
mov_dp_imm(0xF2, 0x4C); mov_dp_a(0xF3)
L('nokon')
inc_dp(MSTEP); mov_a_dp(MSTEP); op(0x68, 16); REL(0xD0, 'sret')
mov_dp_imm(MSTEP, 0); inc_dp(MROW); mov_a_dp(MROW); op(0x64, MROWS); REL(0xD0, 'sret')
mov_a_dp(MLOOP); mov_dp_a(MROW)
L('sret'); op(0x6F)

# ---------------------------------------------------------------- tables
L('bits'); B(1, 2, 4, 8, 16, 32, 64, 128)
L('initTbl')
B(0x6C, 0x20, 0x0C, 0x58, 0x1C, 0x58, 0x2C, 0x24, 0x3C, 0x24, 0x5D, 0x00,   # DIR patched below
  0x3D, 0x00, 0x4D, 0x26, 0x2D, 0x00, 0x5C, 0x00, 0x0D, 0x48, 0x6D, 0xD0, 0x7D, 0x04,
  0x0F, 0x7F, 0x1F, 0x00, 0x2F, 0x00, 0x3F, 0x00, 0x4F, 0x00, 0x5F, 0x00, 0x6F, 0x00, 0x7F, 0x00,
  0xFF)

SQ16 = 12
def sfx(srcn, pitch, delta, vol, adsr1, adsr2, dur, noise):
    d = delta & 0xFFFF
    B(srcn, pitch & 255, pitch >> 8, d & 255, d >> 8, vol, adsr1, adsr2, dur, noise)
L('sfx')
sfx(SQ16, 0x0C00, -0x0090, 0x20, 0xFF, 0xF6, 5, 0)       # 1 shoot
sfx(SQ16, 0x1000, 0, 0x2C, 0xFF, 0xF8, 3, 0x1C)          # 2 hit (noise)
sfx(SQ16, 0x1400, 0x0140, 0x26, 0xFF, 0xF6, 4, 0)        # 3 pickup
sfx(SQ16, 0x0700, -0x0050, 0x48, 0xFF, 0xF2, 12, 0)      # 4 hurt
sfx(SQ16, 0x0900, 0x00A0, 0x38, 0xFF, 0xF2, 22, 0)       # 5 level / heal
sfx(SQ16, 0x1000, 0x0180, 0x34, 0xFF, 0xF4, 7, 0)        # 6 buy
sfx(SQ16, 0x1000, 0, 0x2C, 0xFF, 0xF4, 8, 0x14)          # 7 dash (noise)
sfx(SQ16, 0x0B00, -0x0048, 0x50, 0xFF, 0xEC, 45, 0)      # 8 die
sfx(SQ16, 0x1200, 0, 0x22, 0xFF, 0xF8, 3, 0)             # 9 menu
sfx(SQ16, 0x1000, 0, 0x64, 0xFF, 0xEE, 40, 0x0E)         # 10 boom (noise)

# pitch table: P = f * 64 samples * 4096 / 32000  (64-sample cycles / 16 kHz one-shots at 250 Hz)
L('ptab')
for m in range(128):
    f = 440.0 * 2 ** ((m - 69) / 12.0)
    p = int(round(f * 64 * 4096 / 32000.0))
    p = max(1, min(0x3FFF, p))
    B(p & 255, p >> 8)

# ============================================================== samples
def brr(samples, loop=False):
    """filter-0 BRR encoder (robust, no decoder drift)"""
    n = len(samples)
    if n % 16:
        samples = list(samples) + [0] * (16 - n % 16)
    out = bytearray()
    blocks = len(samples) // 16
    for b in range(blocks):
        blk = samples[b * 16:(b + 1) * 16]
        peak = max(abs(int(x)) for x in blk)
        shift = 0
        while shift < 12 and (7 << shift) >> 1 < peak:
            shift += 1
        nib = []
        for x in blk:
            v = int(round(x * 2 / (1 << shift))) if shift else int(round(x * 2))
            v = max(-8, min(7, v))
            nib.append(v & 15)
        hdr = (shift << 4) | ((1 << 1) if loop else 0) | (1 if b == blocks - 1 else 0)
        out.append(hdr)
        for i in range(0, 16, 2):
            out.append((nib[i] << 4) | nib[i + 1])
    return bytes(out)

rnd = random.Random(99)
def env_exp(i, rate, sr):
    return math.exp(-rate * i / sr)
def clip(x, a=1.0):
    return math.tanh(x / a) * a

def s_kick():
    sr = 16000; n = 3600; out = []; ph = 0.0
    for i in range(n):
        t = i / sr
        f = 45 + 130 * math.exp(-t * 30)
        ph += 2 * math.pi * f / sr
        a = math.exp(-t * 9)
        v = math.sin(ph) * a * 1.6 + (rnd.uniform(-1, 1) * math.exp(-t * 400) * 0.5)
        out.append(clip(v) * 14000)
    return out
def s_snare():
    sr = 16000; n = 3000; out = []; ph = 0.0; lp = 0.0
    for i in range(n):
        t = i / sr
        ph += 2 * math.pi * 185 / sr
        nz = rnd.uniform(-1, 1)
        lp += (nz - lp) * 0.55
        v = lp * math.exp(-t * 16) * 1.3 + math.sin(ph) * math.exp(-t * 35) * 0.8
        out.append(clip(v * 1.3) * 12000)
    return out
def s_hat():
    sr = 32000; n = 1408; out = []; prev = 0.0
    for i in range(n):
        t = i / sr
        nz = rnd.uniform(-1, 1)
        hp = nz - prev; prev = nz
        out.append(hp * math.exp(-t * 70) * 7000)
    return out
def s_bell():
    sr = 16000; n = 5600; out = []
    parts = [(1.0, 1.0, 3.0), (2.76, 0.5, 5.0), (5.4, 0.25, 8.0), (0.5, 0.35, 2.0), (4.07, 0.2, 9.0)]
    for i in range(n):
        t = i / sr
        v = sum(a * math.sin(2 * math.pi * 250 * r * t) * math.exp(-t * d) for r, a, d in parts)
        out.append(clip(v * 0.6) * 12000)
    return out
def cyc(fn, n=64, amp=10000):
    return [fn(i / n) * amp for i in range(n)]
def norm(xs, amp):
    m = max(abs(x) for x in xs) or 1
    return [x / m * amp for x in xs]
saw = cyc(lambda p: 2 * p - 1)
neuro = norm([math.sin(2.6 * ((2 * p - 1) + 0.7 * (1 if (p * 2) % 1 < 0.5 else -1))) for p in [i / 64 for i in range(64)]], 11000)
growl = norm([math.tanh(2.2 * (math.sin(2 * math.pi * p) + 0.8 * math.sin(6 * math.pi * p + 1) +
                               0.6 * math.sin(10 * math.pi * p + 2) + 0.5 * math.sin(14 * math.pi * p)))
              for p in [i / 64 for i in range(64)]], 11000)
sine = cyc(lambda p: math.sin(2 * math.pi * p), amp=12000)
pulse = cyc(lambda p: 1 if p < 0.25 else -0.6, amp=8000)
stab = cyc(lambda p: 1 if p < 0.5 else -1, amp=7000)
def wide(fn, n=2048):
    return norm([fn(i / n) for i in range(n)], 9000)
pad = wide(lambda p: ((32 * p) % 1 * 2 - 1) + ((33 * p) % 1 * 2 - 1) * 0.8 + math.sin(2 * math.pi * 64 * p) * 0.3)
choir = wide(lambda p: sum(a * math.sin(2 * math.pi * h * 32 * p) for h, a in ((1, .6), (2, .9), (3, 1.0), (4, .5), (7, .35), (8, .4), (9, .2))) +
             sum(a * math.sin(2 * math.pi * h * 33 * p + 1.3) for h, a in ((1, .4), (2, .6), (3, .7), (8, .3))))
sq16 = [7000] * 8 + [-7000] * 8

SAMPLES = [  # (data, loop)
    (s_kick(), False), (s_snare(), False), (s_hat(), False), (saw, True), (neuro, True), (growl, True),
    (sine, True), (pulse, True), (pad, True), (choir, True), (stab, True), (s_bell(), False), (sq16, True),
]
KICK, SNARE, HAT, SAW, NEURO, GROWL, SINE, PULSE, PAD, CHOIR, STAB, BELL = range(12)

# ============================================================== songs
NOTE_DRUM, NOTE_HAT = 59, 71
SCALES = {'minor': [0, 2, 3, 5, 7, 8, 10], 'phryg': [0, 1, 3, 5, 7, 8, 10],
          'harm': [0, 2, 3, 5, 7, 8, 11], 'dorian': [0, 2, 3, 5, 7, 9, 10]}

def P(): return [0] * 16
def hits(steps, note):
    p = P()
    for s in steps: p[s] = note
    return p

def compose_dnb(seed):
    r = random.Random(seed * 7919 + 17)
    tpb = r.choice([15, 16, 16, 16, 17])
    root = r.choice([36, 37, 38, 39, 40, 41, 42, 43])
    sc = SCALES[r.choice(['minor', 'phryg', 'harm', 'dorian', 'phryg'])]
    bassi = r.choice([NEURO, GROWL, SAW, PULSE, NEURO, GROWL])
    padi = r.choice([PAD, CHOIR, STAB, PAD])
    wrate = r.choice([0, 6, 8, 12, 16, 24, 32])
    wdepth = r.choice([130, 170, 210, 235])
    padadsr = (0xFF, 0xF4) if padi == STAB else (0x86, 0xE0)
    inst = [(KICK, 0xFF, 0xE0, 112, 0, 0), (SNARE, 0xFF, 0xE0, 92, 0, 0), (HAT, 0xFF, 0xE0, 44, 0, 0),
            (bassi, 0xFF, 0xE0, 74, wrate, wdepth), (SINE, 0xFF, 0xE0, 64, 0, 0),
            (padi, padadsr[0], padadsr[1], 40 if padi != STAB else 34, 0, 0)]
    K = [[0, 10], [0, 7, 10], [0, 10, 13], [0, 3, 10], [0, 6, 10, 11], [0, 10, 14]]
    S = [[4, 12], [4, 12, 15], [4, 9, 12], [4, 12, 14], [4, 7, 12]]
    H = [[2, 6, 10, 14], [0, 2, 4, 6, 8, 10, 12, 14], [2, 3, 6, 10, 11, 14], [1, 3, 5, 7, 9, 11, 13, 15],
         [2, 6, 7, 10, 14, 15], list(range(16))]
    k1, k2 = r.sample(K, 2); s1, s2 = r.sample(S, 2); h1, h2 = r.sample(H, 2)
    kickA, kickB = hits(k1, NOTE_DRUM), hits(k2, NOTE_DRUM)
    snA, snB = hits(s1, NOTE_DRUM), hits(s2, NOTE_DRUM)
    def hat(h):
        p = P()
        for i, s in enumerate(h): p[s] = NOTE_HAT + (2 if i % 2 else 0)
        return p
    hatA, hatB = hat(h1), hat(h2)
    roll = hits([0, 2, 4, 6, 8, 10, 12, 13, 14, 15], NOTE_DRUM)
    build = hits([4, 12, 14], NOTE_DRUM)
    fill = hits([4, 10, 12, 13, 14, 15], NOTE_DRUM)
    def deg(d):
        o = 12 * (d // 7)
        return sc[d % 7] + o
    def bass_bar(density, call):
        p = P(); t = 0
        while t < 16:
            if t == 0 or r.random() < density:
                d = r.choices([0, 0, 0, 1, 2, 4, 5, 7, 3], weights=[6, 3, 3, 2, 2, 2, 1, 2, 1])[0]
                n = root + 12 + deg(d)
                if call and r.random() < 0.15: n += 12
                p[t] = n
                ln = r.choice([1, 1, 2, 2, 3, 4] if call else [2, 3, 4, 6])
                if t + ln < 16: p[t + ln] = 1
                t += ln + r.choice([0, 0, 1, 2])
            else:
                t += 1
        return p
    dens = r.choice([0.45, 0.55, 0.65, 0.75])
    bA = [bass_bar(dens, True), bass_bar(dens * 0.7, False)]
    bB = [bass_bar(dens, True), bass_bar(dens, True)]
    prog = r.choice([[0, 5, 3, 6], [0, 3, 5, 4], [0, 6, 5, 3], [0, 0, 5, 1], [0, 4, 3, 5]])
    def pad_bar(d):
        n = root + 24 + deg(d)
        if padi == STAB:
            return hits([s for s in (2, 6, 10, 13) if r.random() < 0.8] or [2], n)
        return hits([0], n)
    pads = [pad_bar(d) for d in prog]
    def sub_bar(d):
        p = P(); n = root + deg(d)
        p[0] = n; p[10] = n; p[15] = 1
        return p
    subs = [sub_bar(d) for d in prog]
    rows = []
    for i in range(4):
        rows.append((None, None, hatA if i >= 2 else None, None, subs[i] if i >= 2 else None, pads[i]))
    rows.append((kickA, build, hatB, None, subs[0], pads[0]))
    rows.append((kickA, roll, hatB, None, None, pads[1]))
    loop = len(rows)
    for i in range(8):
        last = i % 4 == 3
        rows.append((kickB if last else kickA, fill if i == 7 else snA, hatA, bA[i % 2], subs[i % 4], pads[i % 4] if padi == STAB or i % 2 == 0 else None))
    for i in range(4):
        rows.append((hits([0], NOTE_DRUM), hits([12], NOTE_DRUM) if i < 3 else roll, hatB, bA[1] if i % 2 else None, subs[i], pads[i]))
    for i in range(8):
        rows.append((kickB if i % 2 else kickA, fill if i == 7 else snB, hatA if i < 4 else hatB, bB[i % 2], subs[i % 4], pads[i % 4] if i % 2 == 0 else None))
    return tpb, inst, rows, loop

def compose_title():
    r = random.Random(666)
    root = 38
    inst = [(KICK, 0xFF, 0xE0, 80, 0, 0), (BELL, 0xFF, 0xE0, 30, 0, 0), (HAT, 0xFF, 0xE0, 22, 0, 0),
            (CHOIR, 0x85, 0xE0, 46, 3, 110), (SINE, 0x88, 0xE0, 52, 0, 0), (BELL, 0xFF, 0xE0, 58, 0, 0)]
    heart = hits([0, 3], 50)
    clock = P()
    for s in (0, 4, 8, 12): clock[s] = 76 if s % 8 == 0 else 74
    drones = [hits([0], root + 12), hits([0], root + 13), hits([0], root + 12), hits([0], root + 18)]
    sub = hits([0], root)
    mel_pool = [root + 36, root + 39, root + 42, root + 41, root + 43, root + 34, root + 46, root + 44]
    mels = []
    for b in range(8):
        p = P()
        for s in (0, 6, 10) if b % 2 == 0 else (0, 4, 12):
            if r.random() < 0.85: p[s] = r.choice(mel_pool)
        mels.append(p)
    echo = [[0] * 3 + m[:13] for m in mels]
    rows = []
    for i in range(4):
        rows.append((None, None, clock, drones[i % 4], sub, None))
    loop = len(rows)
    for i in range(12):
        rows.append((heart if i % 4 != 3 else None, echo[i % 8], clock, drones[(i // 2) % 4], sub, mels[i % 8]))
    return 26, inst, rows, loop

# ============================================================== link: code + tables + samples + songs
def assemble(items, org):
    pc = org; addr = {}
    for it in items:
        if it[0] == 'L': addr[it[1]] = pc
        elif isinstance(it, bytes): pc += len(it)
        elif it[0] == 'R': pc += 2
        elif it[0] == 'W': pc += 2
        else: pc += 3
    return addr, pc

addr, code_end = assemble(code, ORG)
DIR = (code_end + 255) & ~255
dir_bytes = bytearray()
sample_blob = bytearray()
pos = DIR + 4 * len(SAMPLES)
for data, loop in SAMPLES:
    b = brr(data, loop)
    dir_bytes += bytes([pos & 255, pos >> 8, pos & 255, pos >> 8])
    sample_blob += b
    pos += len(b)
SONGTAB = pos
songs = [compose_title()] + [compose_dnb(i) for i in range(1, 16)]
song_blob = bytearray()
spos = SONGTAB + 2 * len(songs)
song_addrs = []
for tpb, inst, rows, loop in songs:
    base = spos
    pats = []; pidx = {}
    def pid(p):
        if p is None: return None
        k = tuple(p)
        if k not in pidx:
            pidx[k] = len(pats); pats.append(k)
        return pidx[k]
    rowids = [[pid(p) for p in row] for row in rows]
    head = bytearray([tpb, len(rows), loop])
    for ins in inst: head += bytes(ins)
    assert len(head) == 39
    pat_base = base + 39 + 12 * len(rows)
    order = bytearray()
    for row in rowids:
        for p in row:
            a = 0 if p is None else pat_base + 16 * p
            order += bytes([a & 255, a >> 8])
    body = head + order + b''.join(bytes(p) for p in pats)
    song_addrs.append(base)
    song_blob += body
    spos += len(body)
END = spos
assert END < 0xD000, hex(END)

# patch DIR page into init table, add songtab label
code.append(('L', '__end'))
out = bytearray(); pc = ORG
addr['songtab'] = SONGTAB
for it in code:
    if isinstance(it, bytes):
        out += it; pc += len(it)
    elif it[0] == 'L':
        pass
    elif it[0] == 'R':
        off = addr[it[2]] - (pc + 2)
        assert -128 <= off < 128, it
        out += bytes([it[1], off & 255]); pc += 2
    else:
        a = addr[it[2]] + it[3]
        out += bytes([it[1], a & 255, a >> 8]); pc += 3
it = addr['initTbl'] - ORG
assert out[it + 10] == 0x5D
out[it + 11] = DIR >> 8
blob = out + bytes(DIR - ORG - len(out)) + dir_bytes + sample_blob
blob += b''.join(bytes([a & 255, a >> 8]) for a in song_addrs) + song_blob
assert ORG + len(blob) == END
while ((len(blob) + 2) & 255) in (0, 1):
    blob += b'\0'
with open(os.path.join(OUTDIR, 'spc.inc'), 'w') as f:
    f.write('SpcDriver:\n')
    for i in range(0, len(blob), 32):
        f.write('    .byte ' + ','.join('$%02X' % b for b in blob[i:i + 32]) + '\n')
    f.write('SpcDriverEnd:\n')
print('spc: code %d B, samples %d B, songs %d B, total %d B (end $%04X)' % (code_end - ORG, len(sample_blob), len(song_blob), len(blob), END))
