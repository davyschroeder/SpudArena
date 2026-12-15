#!/usr/bin/env python3
# Spud Arena sound driver: SPC700 sequencer + SFX, synthesized BRR samples and
# 16 procedurally composed songs (1 cathedral title theme + 15 cybergoth / dark action horror tracks).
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
T0, T1, T2, T3, T4, T5, T6, NONM, FLGB, T7 = 0x14, 0x15, 0x16, 0x17, 0x18, 0x19, 0x1A, 0x1B, 0x1C, 0x1D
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
mov_dp_imm(0xF4, 0x55)                 # tell the CPU we're ready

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
op(DEC_A); mov_y_imm(11); op(0xCF); op(0x5D); op(0xD8, T7)   # x = (id-1)*11 (saved in T7)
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
mov_x_dp(T7); ABS(0xF5, 'sfx', 10); REL(0xF0, 'nolayer')   # layered second voice?
ABS(0x5F, 'playsfx')
L('nolayer')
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
B(0x6C, 0x20, 0x0C, 0x44, 0x1C, 0x44, 0x2C, 0x18, 0x3C, 0x18, 0x5D, 0x00,   # DIR patched below
  0x3D, 0x00, 0x4D, 0x26, 0x2D, 0x00, 0x5C, 0x00, 0x0D, 0x48, 0x6D, 0xD0, 0x7D, 0x04,
  0x0F, 0x7F, 0x1F, 0x00, 0x2F, 0x00, 0x3F, 0x00, 0x4F, 0x00, 0x5F, 0x00, 0x6F, 0x00, 0x7F, 0x00,
  0xFF)

KICK, SNARE, HAT, SAW, NEURO, GROWL, SINE, PULSE, PAD, CHOIR, STAB, BELL, SQ, ORGAN, METAL, HARPSI, ORCH, TIMP, GATE, GUITAR, STRINGS, LEAD = range(22)
SQ16 = 12
def sfx(srcn, pitch, delta, vol, adsr1, adsr2, dur, noise, layer=0):
    d = delta & 0xFFFF
    B(srcn, pitch & 255, pitch >> 8, d & 255, d >> 8, vol, adsr1, adsr2, dur, noise, layer)
L('sfx')
sfx(LEAD, 0x1800, -0x0120, 0x22, 0xFF, 0xF8, 4, 0, 11)   # 1 shoot: synth blip + click
sfx(METAL, 0x0C00, -0x0040, 0x2E, 0xFF, 0xF0, 4, 0, 12)  # 2 hit: clank + thump
sfx(BELL, 0x2000, 0x0080, 0x20, 0xFF, 0xF4, 6, 0, 13)    # 3 pickup: bell ping + sparkle
sfx(ORCH, 0x0600, -0x0030, 0x48, 0xFF, 0xF0, 14, 0, 14)  # 4 hurt: orchestra hit + noise
sfx(BELL, 0x1400, 0x0120, 0x34, 0xFF, 0xE8, 24, 0, 15)   # 5 level / heal: rising bell + choir swell
sfx(HARPSI, 0x1200, 0x0200, 0x30, 0xFF, 0xF2, 8, 0, 16)  # 6 buy: harpsichord + bell
sfx(SQ, 0x1000, 0, 0x26, 0xFF, 0xF4, 8, 0x14, 17)        # 7 dash: noise whoosh + rising tone
sfx(TIMP, 0x0A00, -0x0030, 0x54, 0xFF, 0xEC, 45, 0, 18)  # 8 die: falling timpani + long noise
sfx(HARPSI, 0x1600, 0, 0x1E, 0xFF, 0xF6, 3, 0)           # 9 menu: harpsichord tick
sfx(TIMP, 0x0700, -0x0020, 0x60, 0xFF, 0xEE, 40, 0, 19)  # 10 boom: timpani + rumble
# layers (second voice)
sfx(SQ, 0x1000, 0, 0x16, 0xFF, 0xFC, 2, 0x1E)            # 11 click
sfx(KICK, 0x0500, 0, 0x30, 0xFF, 0xF4, 3, 0)             # 12 thump
sfx(BELL, 0x3000, 0x0100, 0x14, 0xFF, 0xF6, 5, 0)        # 13 sparkle
sfx(SQ, 0x1000, 0, 0x30, 0xFF, 0xF2, 6, 0x18)            # 14 noise burst
sfx(CHOIR, 0x1000, 0x0010, 0x24, 0x8C, 0xE8, 24, 0)      # 15 choir swell
sfx(BELL, 0x2800, 0x0040, 0x18, 0xFF, 0xF2, 8, 0)        # 16 high bell
sfx(LEAD, 0x0800, 0x00C0, 0x14, 0xFF, 0xF4, 8, 0)        # 17 rising tone
sfx(SQ, 0x1000, 0, 0x2C, 0xFF, 0xEA, 45, 0x10)           # 18 long noise
sfx(SQ, 0x1000, 0, 0x30, 0xFF, 0xEC, 40, 0x0C)           # 19 rumble
# pitch table: P = f * 64 samples * 4096 / 32000  (64-sample cycles / 16 kHz one-shots at 250 Hz)
L('ptab')
for m in range(128):
    f = 440.0 * 2 ** ((m - 69) / 12.0)
    p = int(round(f * 64 * 4096 / 32000.0))
    p = max(1, min(0x3FFF, p))
    B(p & 255, p >> 8)

# ============================================================== samples
def _dec(n, shift, filt, p1, p2):
    """one BRR sample, as decoded by the S-DSP (blargg's SPC_DSP). p1/p2 are 16-bit history."""
    s = (n << shift) >> 1
    a = p1; b = p2 >> 1
    if filt == 1:
        s += a >> 1; s += (-a) >> 5
    elif filt == 2:
        s += a; s -= b; s += b >> 4; s += (a * -3) >> 6
    elif filt == 3:
        s += a; s -= b; s += (a * -13) >> 7; s += (b * 3) >> 4
    s = max(-32768, min(32767, s))
    s = ((s * 2) + 32768) % 65536 - 32768
    return s

def brr(samples, loop=False):
    """BRR encoder with filter search (block 0 uses filter 0 so loops restart cleanly)"""
    xs = [max(-30000, min(30000, int(x))) for x in samples]
    if len(xs) % 16:
        xs += [0] * (16 - len(xs) % 16)
    out = bytearray(); p1 = p2 = 0
    blocks = len(xs) // 16
    for bi in range(blocks):
        blk = xs[bi * 16:(bi + 1) * 16]
        best = None
        for filt in ((0,) if bi == 0 else (0, 1, 2, 3)):
            for shift in range(13):
                q1, q2 = p1, p2; err = 0; nib = []
                for x in blk:
                    s0 = _dec(0, shift, filt, q1, q2)
                    step = (1 << shift)
                    n = int(round((x - s0) / step)) if step else 0
                    n = max(-8, min(7, n))
                    bestn = n; bestv = None
                    for cand in (n - 1, n, n + 1):
                        if -8 <= cand <= 7:
                            v = _dec(cand, shift, filt, q1, q2)
                            e = (v - x) ** 2
                            if bestv is None or e < bestv[0]:
                                bestv = (e, cand, v)
                    err += bestv[0]; nib.append(bestv[1])
                    q2, q1 = q1, bestv[2]
                    if best is not None and err >= best[0]:
                        break
                else:
                    if best is None or err < best[0]:
                        best = (err, filt, shift, nib, q1, q2)
        err, filt, shift, nib, p1, p2 = best
        hdr = (shift << 4) | (filt << 2) | ((1 << 1) if loop else 0) | (1 if bi == blocks - 1 else 0)
        out.append(hdr)
        for k in range(0, 16, 2):
            out.append(((nib[k] & 15) << 4) | (nib[k + 1] & 15))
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
organ = norm([sum(a * math.sin(2 * math.pi * h * p) for h, a in ((1, 1.0), (2, .8), (3, .55), (4, .45), (6, .3), (8, .35), (10, .18), (12, .22), (16, .12)))
              for p in [i / 64 for i in range(64)]], 10000)
def s_metal():
    sr = 16000; n = 2200; out = []; ph1 = ph2 = 0.0
    for i in range(n):
        t = i / sr
        ph1 += 2 * math.pi * 410 / sr; ph2 += 2 * math.pi * 1130 / sr
        v = math.sin(ph1) * math.sin(ph2) * 1.2 + rnd.uniform(-1, 1) * 0.7
        out.append(clip(v * math.exp(-t * 22)) * 13000)
    return out

# ---- new gothic / cyber instruments (all synthesized here, nothing sampled)
def s_orchhit():
    """orchestra hit: stacked detuned saws (root, fifth, octave, 12th) + noise burst, fast decay"""
    sr = 16000; n = 5200; out = []
    f0 = 250.0
    parts = [(1.0, 1.0), (1.003, 0.8), (1.5, 0.7), (2.0, 0.6), (2.004, 0.5), (3.0, 0.35), (0.5, 0.6)]
    phs = [0.0] * len(parts)
    lp = 0.0
    for i in range(n):
        t = i / sr
        drop = 1.0 + 0.04 * math.exp(-t * 40)
        v = 0.0
        for k, (r_, a) in enumerate(parts):
            phs[k] += 2 * math.pi * f0 * r_ * drop / sr
            v += a * ((phs[k] / (2 * math.pi)) % 1.0 * 2 - 1)
        nz = rnd.uniform(-1, 1); lp += (nz - lp) * 0.3
        v = v * 0.28 * math.exp(-t * 7) + lp * 0.9 * math.exp(-t * 60)
        out.append(clip(v * 1.4) * 12000)
    return out
def s_timpani():
    sr = 16000; n = 6400; out = []; ph = 0.0; lp = 0.0
    for i in range(n):
        t = i / sr
        f = 125 * (1.0 + 0.6 * math.exp(-t * 28))
        ph += 2 * math.pi * f / sr
        nz = rnd.uniform(-1, 1); lp += (nz - lp) * 0.12
        v = math.sin(ph) * math.exp(-t * 5.5) * 1.3 + math.sin(ph * 1.5) * 0.3 * math.exp(-t * 9) + lp * math.exp(-t * 30) * 0.8
        out.append(clip(v) * 13000)
    return out
def s_gate():
    """gated-reverb snare: dense noise + body tone, held flat then chopped off"""
    sr = 16000; n = 3200; out = []; ph = 0.0; lp = 0.0
    for i in range(n):
        t = i / sr
        ph += 2 * math.pi * 165 / sr
        nz = rnd.uniform(-1, 1); lp += (nz - lp) * 0.7
        env = 1.0 if t < 0.14 else math.exp(-(t - 0.14) * 90)
        v = lp * (0.9 + 0.5 * math.exp(-t * 25)) * env + math.sin(ph) * math.exp(-t * 30) * 0.9
        out.append(clip(v * 1.2) * 12000)
    return out
harpsi = norm([sum((1.0 / h) * (1.6 if h in (3, 5, 7) else 1.0) * math.sin(2 * math.pi * h * p + (0.4 * h if h % 2 else 0))
                   for h in range(1, 17)) for p in [i / 64 for i in range(64)]], 10500)
def _saw(x): return (x % 1.0) * 2 - 1
guitar = wide(lambda p: math.tanh(2.4 * (_saw(32 * p) + 0.85 * _saw(48 * p + 0.3) + 0.5 * _saw(64 * p + 0.6) + 0.15 * math.sin(2 * math.pi * 96 * p))))
strings = wide(lambda p: _saw(32 * p) + 0.9 * _saw(32.5 * p + 0.2) + 0.8 * _saw(31.5 * p + 0.7) + 0.4 * _saw(64 * p) + 0.3 * _saw(65 * p + 0.5))
lead = norm([math.tanh(1.8 * (math.sin(2 * math.pi * p) + 0.9 * math.sin(4 * math.pi * p + 0.5) + 0.6 * (1 if p < 0.3 else -1)))
             for p in [i / 64 for i in range(64)]], 10000)

SAMPLES = [  # (data, loop)
    (s_kick(), False), (s_snare(), False), (s_hat(), False), (saw, True), (neuro, True), (growl, True),
    (sine, True), (pulse, True), (pad, True), (choir, True), (stab, True), (s_bell(), False), (sq16, True),
    (organ, True), (s_metal(), False),
    (harpsi, True), (s_orchhit(), False), (s_timpani(), False), (s_gate(), False), (guitar, True), (strings, True), (lead, True),
]
KICK, SNARE, HAT, SAW, NEURO, GROWL, SINE, PULSE, PAD, CHOIR, STAB, BELL, SQ, ORGAN, METAL, HARPSI, ORCH, TIMP, GATE, GUITAR, STRINGS, LEAD = range(22)

# ============================================================== songs (cybergoth / dark action horror)
NOTE_DRUM, NOTE_HAT = 59, 71
SCALES = {'minor': [0, 2, 3, 5, 7, 8, 10], 'phryg': [0, 1, 3, 5, 7, 8, 10],
          'harm': [0, 2, 3, 5, 7, 8, 11], 'hung': [0, 2, 3, 6, 7, 8, 11]}

def P(): return [0] * 16
def hits(steps, note):
    p = P()
    for s in steps: p[s] = note
    return p
def merge(*ps):
    out = P()
    for p in ps:
        if p is None: continue
        for i, v in enumerate(p):
            if v: out[i] = v
    return out
# ADSR presets (adsr1 = E|DDD|AAAA, adsr2 = SSS|RRRRR)
ADSR_HOLD = (0xFF, 0xE0)          # instant, no decay
ADSR_PLUCK = (0xDF, 0x1A)         # harpsichord: instant attack, quick decay to 1/8, slow fade
ADSR_PLUCK2 = (0xCF, 0x3C)        # softer pluck / lead
ADSR_SWELL = (0x86, 0xE0)         # strings / choir swell
ADSR_PAD = (0x88, 0xE0)
ADSR_STAB = (0xFF, 0xF2)

def melody_gen(r, sc, root, prog, bars, lead_oct=36, density=0.55, runs=False):
    """2-bar motif + variations: stepwise motion around chord tones, leaps on strong beats"""
    def deg(d): return sc[d % 7] + 12 * (d // 7)
    def chord_tones(d): return [d, d + 2, d + 4]
    rhythms = [[0, 2, 4, 6, 8, 10, 12, 14], [0, 3, 6, 8, 11, 14], [0, 4, 6, 8, 12, 14], [0, 2, 3, 6, 8, 10, 11, 14],
               [0, 4, 8, 10, 12], [0, 6, 8, 14], list(range(0, 16, 2)) + [15]]
    if runs:
        rhythms += [list(range(16)), [0, 1, 2, 3, 4, 6, 8, 9, 10, 11, 12, 14]]
    out = []
    cur = chord_tones(prog[0])[0] + 4
    motif = None
    for b in range(bars):
        d = prog[b % len(prog)]
        ct = chord_tones(d)
        if b % 2 == 0:
            rh = r.choice(rhythms)
            motif = rh
        else:
            rh = motif if r.random() < 0.6 else r.choice(rhythms)
        p = P()
        last = None
        for i, st in enumerate(rh):
            if r.random() > density and st not in (0, 8): continue
            if st in (0, 8) or r.random() < 0.3:
                # land on a chord tone, closest to the current position
                cand = [c + 7 * k for c in ct for k in (0, 1, 2)]
                cur = min(cand, key=lambda c: abs(c - cur) + r.random() * 0.5)
            else:
                stepv = r.choice([-1, -1, 1, 1, -2, 2, 0]) if not runs else r.choice([-1, 1, -1, 1, 2, -2])
                cur += stepv
            cur = max(ct[0], min(ct[0] + 7, cur))
            p[st] = root + lead_oct + deg(cur)
            last = st
        # release before the bar ends
        if last is not None and last < 15 and r.random() < 0.5:
            p[min(15, last + r.choice([1, 2, 3]))] = 1
        out.append(p)
    return out

def drums(r, style):
    """returns (kickA, kickB, snA, snB, hatA, hatB, roll, fill)"""
    def hat(steps, alt=3):
        p = P()
        for i, s_ in enumerate(steps): p[s_] = NOTE_HAT + (alt if i % 2 else 0)
        return p
    roll = hits([0, 2, 4, 6, 8, 10, 12, 13, 14, 15], NOTE_DRUM)
    fill = hits([4, 10, 12, 13, 14, 15], NOTE_DRUM)
    if style == 'cathedral':
        kA = hits([0, 4, 8, 12], NOTE_DRUM); kB = hits([0, 4, 7, 8, 12, 14], NOTE_DRUM)
        sA = hits([4, 12], NOTE_DRUM); sB = hits([4, 12, 15], NOTE_DRUM)
        hA = hat([0, 4, 8, 12]); hB = hat([0, 2, 4, 6, 8, 10, 12, 14], 2)
    elif style == 'cyber':
        kA = hits(r.choice([[0, 4, 8, 12], [0, 4, 8, 11, 12], [0, 3, 4, 8, 12]]), NOTE_DRUM); kB = hits([0, 2, 4, 8, 10, 12, 14], NOTE_DRUM)
        sA = hits([4, 12], NOTE_DRUM); sB = hits([4, 12, 14], NOTE_DRUM)
        hA = hat([0, 2, 4, 6, 8, 10, 12, 14], 2); hB = hat([2, 6, 10, 14], 4)
    elif style == 'hunt':
        kA = hits([0, 2, 4, 6, 8, 10, 12, 14], NOTE_DRUM); kB = hits([0, 2, 3, 4, 6, 8, 10, 11, 12, 14], NOTE_DRUM)
        sA = hits([4, 12], NOTE_DRUM); sB = hits([4, 12, 14, 15], NOTE_DRUM)
        hA = hat([2, 6, 10, 14]); hB = hat(list(range(0, 16, 2)))
    else:  # ritual
        kA = hits(r.choice([[0, 3, 6, 8, 11, 14], [0, 3, 6, 10, 12], [0, 6, 8, 11]]), NOTE_DRUM); kB = hits([0, 3, 6, 8, 10, 11, 14], NOTE_DRUM)
        sA = hits([4, 12], NOTE_DRUM); sB = hits([2, 4, 10, 12], NOTE_DRUM)
        hA = hat([0, 4, 8, 12]); hB = hat([0, 2, 4, 6, 8, 10, 12, 14], 2)
    return kA, kB, sA, sB, hA, hB, roll, fill

STYLES = ['cathedral', 'cyber', 'hunt', 'ritual']

def compose_goth(seed, style):
    r = random.Random(seed * 7919 + 31)
    root = r.choice([36, 37, 38, 39, 40, 41, 42, 43])
    scname = r.choice(['harm', 'harm', 'minor', 'phryg', 'hung'])
    sc = SCALES[scname]
    def deg(d): return sc[d % 7] + 12 * (d // 7)
    prog = r.choice([[0, 5, 3, 4], [0, 5, 6, 4], [0, 3, 5, 4], [0, 1, 0, 4], [0, 5, 2, 4], [0, 6, 5, 4], [0, 3, 4, 4], [0, 0, 5, 4]])
    kA, kB, sA, sB, hA, hB, roll, fill = drums(r, style)
    if style == 'cathedral':          # Castlevania-style organ action: harpsichord runs, organ chords, octave bass
        tpb = r.choice([18, 19, 19, 20])
        inst = [(KICK, *ADSR_HOLD, 104, 0, 0), (SNARE, *ADSR_HOLD, 70, 0, 0), (HAT, *ADSR_HOLD, 20, 0, 0),
                (r.choice([SAW, PULSE]), *ADSR_HOLD, 52, 0, 0), (HARPSI, *ADSR_PLUCK, 50, 0, 0), (ORGAN, *ADSR_PAD, 46, 3, 70)]
        drum1 = SNARE
    elif style == 'cyber':            # EBM / industrial: 16th sequencer bass, orchestra hits, choir, lead
        tpb = r.choice([20, 20, 21])
        inst = [(KICK, *ADSR_HOLD, 106, 0, 0), (r.choice([GATE, METAL]), *ADSR_HOLD, 66, 0, 0), (HAT, *ADSR_HOLD, 22, 0, 0),
                (r.choice([SAW, NEURO, GROWL]), *ADSR_HOLD, 50, r.choice([0, 8, 10]), 170), (r.choice([LEAD, HARPSI]), *ADSR_PLUCK2, 42, 0, 0),
                (r.choice([CHOIR, ORCH]), *(ADSR_SWELL if r.random() < 0.6 else ADSR_HOLD), 48, 0, 0)]
        drum1 = inst[1][0]
    elif style == 'hunt':             # fast chase: guitar chugs, double kick, harpsichord arpeggios, timpani
        tpb = r.choice([16, 17, 17])
        inst = [(KICK, *ADSR_HOLD, 104, 0, 0), (SNARE, *ADSR_HOLD, 72, 0, 0), (HAT, *ADSR_HOLD, 20, 0, 0),
                (GUITAR, *ADSR_STAB, 46, 0, 0), (HARPSI, *ADSR_PLUCK, 48, 0, 0), (r.choice([STRINGS, CHOIR]), *ADSR_SWELL, 44, 0, 0)]
        drum1 = SNARE
    else:                             # ritual: timpani, bells, choir, organ drone, slow menace
        tpb = r.choice([21, 22, 23])
        inst = [(TIMP, *ADSR_HOLD, 100, 0, 0), (r.choice([GATE, SNARE]), *ADSR_HOLD, 64, 0, 0), (HAT, *ADSR_HOLD, 18, 0, 0),
                (r.choice([SAW, GROWL]), *ADSR_HOLD, 52, 0, 0), (r.choice([BELL, LEAD]), *(ADSR_HOLD if r.random() < 0.5 else ADSR_PLUCK2), 40, 0, 0),
                (r.choice([CHOIR, ORGAN, STRINGS]), *ADSR_SWELL, 46, 2, 60)]
        drum1 = inst[1][0]
    def fix(inst):  # make sure ADSR is fine for one-shots
        return inst

    def bass_bar(d, variant):
        n = root + deg(d)
        p = P()
        if style == 'cathedral':      # octave-pumping eighths
            for s_ in range(0, 16, 2):
                p[s_] = n + (12 if (s_ // 2) % 2 else 0)
                if variant and s_ == 14: p[s_] = n + 7
        elif style == 'cyber':        # relentless 16ths with octave accents
            seq = r.choice([[0, 0, 12, 0], [0, 12, 0, 12], [0, 0, 0, 12], [0, 7, 12, 0], [0, 0, 12, 7]])
            for s_ in range(16):
                p[s_] = n + seq[s_ % 4]
                if variant and s_ in (7, 15): p[s_] = n + r.choice([1, 6, 13])
        elif style == 'hunt':         # guitar chugs: gallop rhythm
            for s_ in (0, 3, 4, 8, 11, 12) if not variant else (0, 2, 4, 6, 8, 10, 12, 14):
                p[s_] = n
            p[15] = 1
        else:                         # ritual: sparse pulses on the drum accents
            for s_ in (0, 6, 10) if not variant else (0, 3, 6, 10, 12):
                p[s_] = n + (0 if s_ == 0 else r.choice([0, 0, 12, 7]))
            p[14] = 1
        return p
    def chord_bar(d, dense):
        tones = [root + 12 + deg(d), root + 12 + deg(d + 2), root + 12 + deg(d + 4)]
        c5 = inst[5][0]
        if c5 == ORGAN:
            if dense:
                return hits([0, 2, 6, 8, 10, 14], tones[0] if not dense else tones[r.randrange(3)])
            return hits([0], tones[0])
        if c5 == ORCH:
            hit = NOTE_DRUM + (root + deg(d) - 48)
            return hits([0] if not dense else [0, 10], hit)
        if c5 == GUITAR:
            return hits([0, 4, 8, 12], tones[0])
        return hits([0], tones[0] if not dense else tones[1])
    bars = 8
    mel = melody_gen(r, sc, root, prog, bars, lead_oct=12, density=0.42 if style != 'hunt' else 0.55, runs=False)
    mel_lo = melody_gen(r, sc, root, prog, 4, lead_oct=0, density=0.3)
    bA = [bass_bar(d, 0) for d in prog]
    bB = [bass_bar(d, 1) for d in prog]
    chA = [chord_bar(d, False) for d in prog]
    chB = [chord_bar(d, True) for d in prog]
    rows = []
    # intro: chords + hats, bass creeps in
    for i in range(4):
        rows.append((None if i < 2 else hits([0], NOTE_DRUM), None, hB if i >= 1 else None, bA[i] if i >= 2 else None, mel_lo[i], chA[i]))
    loop = len(rows)
    # main A
    for i in range(8):
        rows.append((kB if i % 4 == 3 else kA, fill if i == 7 else sA, hA, bA[i % 4], mel[i], chA[i % 4]))
    # breakdown: drums thin out, melody drops low, chords swell
    for i in range(4):
        rows.append((hits([0, 8], NOTE_DRUM) if style != 'ritual' else kA, sB if i == 3 else None, hB, None if i < 2 else bA[i], mel_lo[i], chB[i]))
    # main B: everything, denser
    for i in range(8):
        rows.append((kB if i % 2 else kA, fill if i == 7 else sB, hB if i < 4 else hA, bB[i % 4], mel[(i + 4) % 8], chB[i % 4]))
    return tpb, inst, rows, loop

def low_saw(song):
    """the saw sounds 3 octaves lower (kept at or above E1 so it still reads as a bass)"""
    tpb, inst, rows, loop = song
    chans = [c for c, ins in enumerate(inst) if ins[0] == SAW]
    out = []
    for row in rows:
        row = list(row)
        for c in chans:
            if row[c] is not None:
                p = []
                for n in row[c]:
                    if n >= 2:
                        n -= 24
                        while n < 28: n += 12
                    p.append(n)
                row[c] = p
        out.append(tuple(row))
    inst = [(i[0], i[1], i[2], min(112, i[3] * 5 // 4), i[4], i[5]) if i[0] == SAW else i for i in inst]
    return tpb, inst, out, loop

def compose_title():
    """cathedral requiem: tolling bell, organ, choir, harpsichord lament, timpani heartbeat"""
    r = random.Random(666)
    root = 38
    sc = SCALES['harm']
    def deg(d): return sc[d % 7] + 12 * (d // 7)
    inst = [(TIMP, *ADSR_HOLD, 104, 0, 0), (BELL, *ADSR_HOLD, 48, 0, 0), (HAT, *ADSR_HOLD, 26, 0, 0),
            (ORGAN, 0x87, 0xE0, 66, 2, 80), (CHOIR, 0x84, 0xE0, 56, 3, 100), (HARPSI, *ADSR_PLUCK, 52, 0, 0)]
    heart = hits([0, 3], NOTE_DRUM - 4)
    clock = P()
    for s_ in (0, 4, 8, 12): clock[s_] = 76 if s_ % 8 == 0 else 74
    prog = [0, 5, 3, 4]
    organ_ch = [hits([0], root + 12 + deg(d)) for d in prog]
    choir_ch = [hits([0], root + 12 + deg(d + 2)) for d in prog]
    bell = [hits([0], root + 36) if i % 2 == 0 else hits([8], root + 36 + 7) for i in range(4)]
    mel = melody_gen(r, sc, root, prog, 8, lead_oct=12, density=0.7, runs=True)
    rows = []
    for i in range(4):
        rows.append((None, bell[i] if i % 2 == 0 else None, clock, organ_ch[i % 4], None, None))
    loop = len(rows)
    for i in range(16):
        rows.append((heart if i % 4 != 3 else hits([0, 3, 12], NOTE_DRUM - 4), bell[i % 4] if i % 4 == 0 else None, clock,
                     organ_ch[i % 4], choir_ch[i % 4] if i >= 4 else None, mel[i % 8] if i >= 4 else None))
    return 28, inst, rows, loop

def compose_suno(key):
    """the two 'Game Loop' tracks (Suno synthwave, transcribed from the mp3s by music_in/transcribe2.py)"""
    import json
    S = json.load(open(os.path.join(OUTDIR, 'suno_songs.json')))[key]
    inst = [(KICK, *ADSR_HOLD, 110, 0, 0), (GATE, *ADSR_HOLD, 72, 0, 0), (HAT, *ADSR_HOLD, 22, 0, 0),
            (SAW, 0xCF, 0x3C, 66, 0, 0), (PULSE, *ADSR_PLUCK2, 40, 0, 0), (STRINGS, *ADSR_SWELL, 40, 2, 60)]
    rows = [tuple(None if p is None else list(p) for p in r) for r in S['rows']]
    # strings (ch5) and lead blips (ch4) one octave lower
    def down(p): return None if p is None else [n - 12 if n >= 2 else n for n in p]
    rows = [(r[0], r[1], r[2], r[3], down(r[4]), down(r[5])) for r in rows]
    return S['tpb'], inst, rows, S['loop']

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
songs = [compose_title()] + [low_saw(compose_goth(i, STYLES[(i - 1) % 4])) for i in range(1, 16)] + [compose_suno('A'), compose_suno('B'), compose_suno('C'), compose_suno('D'), compose_suno('E')]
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
while ((len(blob) + 2) & 255) in (0, 1, 0x55):
    blob += b'\0'
SPLIT = 0x7000
with open(os.path.join(OUTDIR, 'spc.inc'), 'w') as f:
    f.write('.segment "SPC"\nSpcDriver:\n')
    for i in range(0, min(SPLIT, len(blob)), 32):
        f.write('    .byte ' + ','.join('$%02X' % b for b in blob[i:i + 32]) + '\n')
    f.write('SpcDriverEnd:\n.segment "SPC2"\nSpcDriver2:\n')
    for i in range(SPLIT, len(blob), 32):
        f.write('    .byte ' + ','.join('$%02X' % b for b in blob[i:i + 32]) + '\n')
    f.write('SpcDriver2End:\n.segment "RODATA"\n')
assert len(blob) - SPLIT < 0x7F00
print('spc: code %d B, samples %d B, songs %d B, total %d B (end $%04X)' % (code_end - ORG, len(sample_blob), len(song_blob), len(blob), END))
