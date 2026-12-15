# Emit data.s: the data banks (graphics, maps, palettes, SPC driver, strings) as includes of the generator output.
import sys, os
ROM, OUT = sys.argv[1], sys.argv[2]
rom = open(ROM, 'rb').read()
import json
SL = {}
if os.path.exists(os.path.join(OUT, 'strlabels.json')):
    SL = {int(k, 16): v for k, v in json.load(open(os.path.join(OUT, 'strlabels.json'))).items()}
L = []
w = L.append
w('; Data banks of Spud Arena: everything here is produced by gen.py, arenagen.py and spcgen.py,')
w('; except the text strings (bank 9).')
w('.p816')
w('')
w('.segment "GFX"')
for lab, f in (('GfxPal', 'pal.bin'), ('GfxPalMenu', 'pal_menu.bin'), ('GfxPalChars', 'pal_chars.bin'),
               ('GfxPalCharSel', 'pal_charsel.bin'), ('GfxFont', 'font.bin'), ('GfxBg1', 'bg1.bin'),
               ('GfxBg1Map', 'bg1map.bin'), ('GfxObj', 'obj.bin')):
    w('%-14s .incbin "gfx/%s"' % (lab + ':', f))
w('')
w('.include "spc.inc"            ; SPC700 driver, samples and songs (segments SPC and SPC2)')
w('')
w('.segment "GFX2"')
for lab, f in (('MapTitle', 'scene_title.map'), ('MapShop', 'scene_shop.map'), ('MapLevel', 'scene_level.map'),
               ('MapFog', 'bg2_fog.map'), ('MapEmbers', 'bg2_embers.map'), ('GfxScenePal', 'scenepal.bin'),
               ('GfxBg2Pal', 'bg2pal.bin'), ('GfxObj2', 'obj2.bin'), ('GfxBg2', 'bg2.bin')):
    w('%-14s .incbin "gfx/%s"' % (lab + ':', f))
w('')
w('.segment "ARENA0"')
w('Arena0Tiles:   .incbin "gfx/arena0_bg1.bin"')
w('Arena0Map:     .incbin "gfx/arena0.map"')
w('ArenaBg2Map:   .incbin "gfx/arena_bg2.map"')
w('ArenaBg2Tiles: .incbin "gfx/arena_bg2.bin"')
for k in (1, 2, 3):
    w('')
    w('.segment "ARENA%d"' % k)
    w('Arena%dTiles:   .incbin "gfx/arena%d_bg1.bin"' % (k, k))
    w('Arena%dMap:     .incbin "gfx/arena%d.map"' % (k, k))
w('')
# strings: bank 9 from $898000 up to obj2m
s0, s1 = 0x48000, 0x49868
w('.segment "STRINGS"')
w('StringBank:')
q = s0
def printable(c): return 32 <= c < 127 and c != 34
while q < s1:
    e = q
    while e < s1 and rom[e] != 0: e += 1
    chunk = rom[q:e]
    parts = []
    run = ''
    for c in chunk:
        if printable(c): run += chr(c)
        else:
            if run: parts.append('"%s"' % run); run = ''
            parts.append('$%02X' % c)
    if run: parts.append('"%s"' % run)
    if e < s1:
        parts.append('0'); e += 1
    nm = SL.get(0x8000 + (q - s0))
    if nm:
        w('%s: .byte %s' % (nm, ','.join(parts)))
    else:
        w('    .byte %s   ; $%04X' % (','.join(parts), 0x8000 + (q - s0)))
    q = e
w('')
w('.segment "GFXM"')
w('GfxObj2M:      .incbin "gfx/obj2m.bin"')
open(os.path.join(OUT, 'data.s'), 'w').write('\n'.join(L) + '\n')
print('data.s written')
