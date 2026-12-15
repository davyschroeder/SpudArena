#!/bin/sh
# Builds SpudArena.smc: generators -> ca65 -> ld65 -> SNES header checksum.
# Needs cc65 (ca65/ld65) on PATH or in $CC65, and Python 3 with numpy, scipy, Pillow.
# NOTE: the game code main.s of the current version is not in this repository (see README).
set -e
cd "$(dirname "$0")"
CC65=${CC65:-$(dirname "$(command -v ca65)")}
python3 gen.py
python3 arenagen.py
python3 spcgen.py
$CC65/ca65 --cpu 65816 $ASFLAGS -o main.o main.s -l main.lst
$CC65/ld65 -C lorom.cfg -o SpudArena.smc main.o -m main.map
python3 - <<'PY'
d = bytearray(open('SpudArena.smc', 'rb').read())
d[0x7FDC:0x7FE0] = b'\xff\xff\x00\x00'
s = sum(d) & 0xFFFF
d[0x7FDC] = (s ^ 0xFFFF) & 255; d[0x7FDD] = (s ^ 0xFFFF) >> 8
d[0x7FDE] = s & 255; d[0x7FDF] = s >> 8
open('SpudArena.smc', 'wb').write(d)
print('ROM', len(d), 'bytes, checksum %04X' % s)
PY
