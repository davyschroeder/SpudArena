#!/usr/bin/env python3
# Tiny SPC700 sound-effect driver, assembled by hand-rolled mini assembler.
import os
ORG = 0x0200
code = []          # list of items: bytes or ('rel', label) or ('abs', label, off)
labels = {}

def L(name): code.append(('label', name))
def B(*bs): code.append(bytes(bs))
def REL(op, lab): code.append(('rel', op, lab))
def ABS(op, lab, off=0): code.append(('abs', op, lab, off))

# dp vars
LAST, VNEXT, VCUR, VREG = 0x10, 0x11, 0x12, 0x13
T0, T1, T2, T3, T4, T5, T6, NONM = 0x14, 0x15, 0x16, 0x17, 0x18, 0x19, 0x1A, 0x1B
PL, PH, DL, DH, DUR = 0x20, 0x24, 0x28, 0x2C, 0x30

def mov_dp_imm(dp, v): B(0x8F, v, dp)
def mov_a_imm(v): B(0xE8, v)
def mov_x_imm(v): B(0xCD, v)
def mov_y_imm(v): B(0x8D, v)
def mov_dp_a(dp): B(0xC4, dp)
def mov_a_dp(dp): B(0xE4, dp)
def mov_a_dpx(dp): B(0xF4, dp)
def mov_dpx_a(dp): B(0xD4, dp)
def mov_x_dp(dp): B(0xF8, dp)

# ---------------------------------------------------------------- code
L('start')
for i in range(0x10, 0x34):
    mov_dp_imm(i, 0)
mov_x_imm(0)
L('ini')
ABS(0xF5, 'initTbl')          # mov a,!initTbl+x
B(0x68, 0xFF)                 # cmp a,#$FF
REL(0xF0, 'inidone')
mov_dp_a(0xF2)
B(0x3D)                       # inc x
ABS(0xF5, 'initTbl')
mov_dp_a(0xF3)
B(0x3D)
REL(0x2F, 'ini')
L('inidone')
mov_dp_imm(0xFA, 64)          # timer0 -> 125 Hz
mov_dp_imm(0xF1, 0x01)        # enable timer0
mov_a_dp(0xF4)
mov_dp_a(LAST)
L('main')
mov_a_dp(0xF4)
B(0x64, LAST)                 # cmp a,last
REL(0xF0, 'nonew')
mov_dp_a(LAST)
mov_a_dp(0xF5)
REL(0xF0, 'nonew')            # id 0 = nothing
ABS(0x3F, 'play')             # call play
L('nonew')
mov_a_dp(0xFD)
REL(0xF0, 'main')
ABS(0x3F, 'tick')
REL(0x2F, 'main')

# play: A = sfx id (1..)
L('play')
B(0x9C)                       # dec a
mov_y_imm(10)
B(0xCF)                       # mul ya
B(0x5D)                       # mov x,a
mov_a_dp(VNEXT); B(0xBC); B(0x28, 3); mov_dp_a(VNEXT); mov_dp_a(VCUR)
B(0x1C, 0x1C, 0x1C, 0x1C)     # asl a x4
mov_dp_a(VREG)
mov_dp_imm(0xF2, 0x5C); mov_dp_imm(0xF3, 0x00)     # KOF = 0
mov_a_dp(VREG); mov_dp_a(0xF2)
ABS(0xF5, 'sfx', 5); mov_dp_a(0xF3)                # VOLL
B(0xAB, 0xF2); mov_dp_a(0xF3)                      # VOLR
B(0xAB, 0xF2); ABS(0xF5, 'sfx', 1); mov_dp_a(0xF3); mov_dp_a(T0)   # PL
B(0xAB, 0xF2); ABS(0xF5, 'sfx', 2); mov_dp_a(0xF3); mov_dp_a(T1)   # PH
B(0xAB, 0xF2); ABS(0xF5, 'sfx', 0); mov_dp_a(0xF3)                 # SRCN
B(0xAB, 0xF2); ABS(0xF5, 'sfx', 6); mov_dp_a(0xF3)                 # ADSR1
B(0xAB, 0xF2); ABS(0xF5, 'sfx', 7); mov_dp_a(0xF3)                 # ADSR2
ABS(0xF5, 'sfx', 3); mov_dp_a(T2)
ABS(0xF5, 'sfx', 4); mov_dp_a(T3)
ABS(0xF5, 'sfx', 8); mov_dp_a(T4)
ABS(0xF5, 'sfx', 9); mov_dp_a(T5)
mov_x_dp(VCUR)
mov_a_dp(T0); mov_dpx_a(PL)
mov_a_dp(T1); mov_dpx_a(PH)
mov_a_dp(T2); mov_dpx_a(DL)
mov_a_dp(T3); mov_dpx_a(DH)
mov_a_dp(T4); mov_dpx_a(DUR)
ABS(0xF5, 'bits'); mov_dp_a(T6)
mov_a_dp(T5)
REL(0xF0, 'nonoise')
mov_dp_imm(0xF2, 0x6C)
mov_a_dp(T5); B(0x08, 0x20); mov_dp_a(0xF3)        # FLG = $20 | noise clock
mov_a_dp(NONM); B(0x04, T6); mov_dp_a(NONM)
REL(0x2F, 'setnon')
L('nonoise')
mov_a_dp(T6); B(0x48, 0xFF); B(0x24, NONM); mov_dp_a(NONM)
L('setnon')
mov_dp_imm(0xF2, 0x3D); mov_a_dp(NONM); mov_dp_a(0xF3)
mov_dp_imm(0xF2, 0x4C); mov_a_dp(T6); mov_dp_a(0xF3)                # KON
B(0x6F)

# tick: per-voice pitch slide + duration
L('tick')
mov_x_imm(3)
L('tl')
mov_a_dpx(DUR)
REL(0xF0, 'skip')
B(0x9C); mov_dpx_a(DUR)
REL(0xD0, 'cont')
mov_dp_imm(0xF2, 0x5C)
ABS(0xF5, 'bits'); mov_dp_a(0xF3)                                  # KOF voice
REL(0x2F, 'skip')
L('cont')
mov_a_dpx(PL); mov_dp_a(T0)
mov_a_dpx(PH); mov_dp_a(T1)
mov_a_dpx(DL); mov_dp_a(T2)
mov_a_dpx(DH); mov_dp_a(T3)
B(0xBA, T0); B(0x7A, T2); B(0xDA, T0)                               # movw/addw/movw
mov_a_dp(T0); mov_dpx_a(PL)
mov_a_dp(T1); mov_dpx_a(PH)
B(0x7D); B(0x1C, 0x1C, 0x1C, 0x1C); B(0x08, 0x02); mov_dp_a(0xF2)   # reg = x<<4 | 2
mov_a_dp(T0); mov_dp_a(0xF3)
B(0xAB, 0xF2)
mov_a_dp(T1); B(0x28, 0x3F); mov_dp_a(0xF3)
L('skip')
B(0x1D)                        # dec x
REL(0x10, 'tl')                # bpl
B(0x6F)

L('bits'); B(1, 2, 4, 8)
L('initTbl')
B(0x6C, 0x20,  0x0C, 0x70,  0x1C, 0x70,  0x2C, 0x00,  0x3C, 0x00,  0x5D, 0x03,
  0x3D, 0x00,  0x4D, 0x00,  0x2D, 0x00,  0x5C, 0x00,  0x0D, 0x00,  0x7D, 0x00, 0xFF)

def sfx(srcn, pitch, delta, vol, adsr1, adsr2, dur, noise):
    d = delta & 0xFFFF
    B(srcn, pitch & 255, pitch >> 8, d & 255, d >> 8, vol, adsr1, adsr2, dur, noise)
L('sfx')
sfx(0, 0x0C00, -0x0090, 0x22, 0xFF, 0xF6, 5, 0)      # 1 shoot
sfx(0, 0x1000, 0, 0x30, 0xFF, 0xF8, 3, 0x1C)         # 2 hit (noise)
sfx(0, 0x1400, 0x0140, 0x26, 0xFF, 0xF6, 4, 0)       # 3 pickup
sfx(0, 0x0700, -0x0050, 0x48, 0xFF, 0xF2, 12, 0)     # 4 hurt
sfx(0, 0x0900, 0x00A0, 0x38, 0xFF, 0xF2, 22, 0)      # 5 level / heal
sfx(0, 0x1000, 0x0180, 0x34, 0xFF, 0xF4, 7, 0)       # 6 buy
sfx(0, 0x1000, 0, 0x2C, 0xFF, 0xF4, 8, 0x14)         # 7 dash (noise)
sfx(0, 0x0B00, -0x0048, 0x50, 0xFF, 0xEC, 45, 0)     # 8 die
sfx(0, 0x1200, 0, 0x22, 0xFF, 0xF8, 3, 0)            # 9 menu
sfx(0, 0x1000, 0, 0x64, 0xFF, 0xEE, 40, 0x0E)        # 10 boom (noise)

# assemble pass
def assemble():
    pc = ORG; addr = {}
    for it in code:
        if it[0] == 'label': addr[it[1]] = pc
        elif isinstance(it, bytes): pc += len(it)
        elif it[0] == 'rel': pc += 2
        else: pc += 3
    out = bytearray(); pc = ORG
    for it in code:
        if isinstance(it, bytes):
            out += it; pc += len(it)
        elif it[0] == 'label':
            pass
        elif it[0] == 'rel':
            off = addr[it[2]] - (pc + 2)
            assert -128 <= off < 128, it
            out += bytes([it[1], off & 255]); pc += 2
        else:
            a = addr[it[2]] + it[3]
            out += bytes([it[1], a & 255, a >> 8]); pc += 3
    return out
blob = assemble()
assert ORG + len(blob) <= 0x0300, hex(len(blob))
blob += bytes(0x0300 - ORG - len(blob))
blob += bytes([0x00, 0x04, 0x00, 0x04])                 # dir entry 0 -> $0400
blob += bytes(0x0400 - ORG - len(blob))
blob += bytes([0xB3, 0x77, 0x77, 0x77, 0x77, 0x88, 0x88, 0x88, 0x88])   # looping square BRR
while ((len(blob) + 2) & 255) in (0, 1):
    blob += b'\0'
with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'spc.inc'), 'w') as f:
    f.write('SpcDriver:\n')
    for i in range(0, len(blob), 16):
        f.write('    .byte ' + ','.join('$%02X' % b for b in blob[i:i + 16]) + '\n')
    f.write('SpcDriverEnd:\n')
print('spc driver', len(blob), 'bytes')
