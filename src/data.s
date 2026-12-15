; Data banks of Spud Arena: everything here is produced by gen.py, arenagen.py and spcgen.py,
; except the text strings (bank 9).
.p816

.segment "GFX"
GfxPal:        .incbin "gfx/pal.bin"
GfxPalMenu:    .incbin "gfx/pal_menu.bin"
GfxPalChars:   .incbin "gfx/pal_chars.bin"
GfxPalCharSel: .incbin "gfx/pal_charsel.bin"
GfxFont:       .incbin "gfx/font.bin"
GfxBg1:        .incbin "gfx/bg1.bin"
GfxBg1Map:     .incbin "gfx/bg1map.bin"
GfxObj:        .incbin "gfx/obj.bin"

.include "spc.inc"            ; SPC700 driver, samples and songs (segments SPC and SPC2)

.segment "GFX2"
MapTitle:      .incbin "gfx/scene_title.map"
MapShop:       .incbin "gfx/scene_shop.map"
MapLevel:      .incbin "gfx/scene_level.map"
MapFog:        .incbin "gfx/bg2_fog.map"
MapEmbers:     .incbin "gfx/bg2_embers.map"
GfxScenePal:   .incbin "gfx/scenepal.bin"
GfxBg2Pal:     .incbin "gfx/bg2pal.bin"
GfxObj2:       .incbin "gfx/obj2.bin"
GfxBg2:        .incbin "gfx/bg2.bin"

.segment "ARENA0"
Arena0Tiles:   .incbin "gfx/arena0_bg1.bin"
Arena0Map:     .incbin "gfx/arena0.map"
ArenaBg2Map:   .incbin "gfx/arena_bg2.map"
ArenaBg2Tiles: .incbin "gfx/arena_bg2.bin"

.segment "ARENA1"
Arena1Tiles:   .incbin "gfx/arena1_bg1.bin"
Arena1Map:     .incbin "gfx/arena1.map"

.segment "ARENA2"
Arena2Tiles:   .incbin "gfx/arena2_bg1.bin"
Arena2Map:     .incbin "gfx/arena2.map"

.segment "ARENA3"
Arena3Tiles:   .incbin "gfx/arena3_bg1.bin"
Arena3Map:     .incbin "gfx/arena3.map"

.segment "STRINGS"
StringBank:
Str_8000: .byte "A HARVEST OF HORROR",0
Str_8014: .byte "SURVIVE 20 NIGHTS OF ROT.",0
Str_802E: .byte "REAP SOULS. MUTATE. ENDURE.",0
Str_804A: .byte "WINS",0
Str_804F: .byte "BEST WAVE",0
Str_8059: .byte "X: SOUND TEST",0
Str_8067: .byte "   1 PLAYER",0
Str_8073: .byte "   2 PLAYERS CO-OP",0
Str_8086: .byte "   CHALLENGES",0
Str_8094: .byte "   CONTINUE   WAVE",0
Str_80A7: .byte "SOUND TEST",0
Str_80B2: .byte "CHOOSE YOUR HUSK",0
Str_80C3: .byte "<",0
Str_80C5: .byte ">",0
Str_80C7: .byte "PAGE",0
Str_80CC: .byte " OF 2",0
Str_80D2: .byte "LOCKED",0
Str_80D9: .byte "LOCKED - COMPLETE CHALLENGE:",0
Str_80F6: .byte "THE FULL LIST IS ON THE TITLE",0
Str_8114: .byte "SCREEN (PRESS SELECT).",0
Str_812B: .byte "STARTS WITH:",0
Str_8138: .byte "MAX HP",0
Str_813F: .byte "SPEED",0
Str_8145: .byte "ARMOR",0
Str_814B: .byte "DAMAGE",0
Str_8152: .byte "%",0
Str_8154: .byte "REGEN",0
Str_815A: .byte "DASH CD",0
Str_8162: .byte "PAD 2: PRESS START TO JOIN",0
Str_817D: .byte "2P JOINED! PAD 2 PICKS A HUSK",0
Str_819B: .byte "2P>",0
Str_819F: .byte "D-PAD: CHOOSE      A: RISE",0
Str_81BA: .byte "B DURING PLAY = SHADOW DASH",0
Str_81D6: .byte "RUNS WON:",0
Str_81E0: .byte "CHOOSE THE DANGER",0
Str_81F2: .byte "HOW DEEP DO YOU DARE TO GO?",0
Str_820E: .byte "NO MODIFIERS",0
Str_821B: .byte "HORRORS: +",0
Str_8226: .byte "% HP/DMG, FASTER",0
Str_8237: .byte "REWARD FOR WINNING:",0
Str_824B: .byte "LOCKED.",0
Str_8253: .byte "WIN A RUN AT THE PREVIOUS",0
Str_826D: .byte "DANGER TO DESCEND FURTHER.",0
Str_8288: .byte "SELECT: ENDLESS AFTER 20",0
Str_82A1: .byte "ON",0
Str_82A4: .byte "OFF",0
Str_82A8: .byte "D-PAD: CHOOSE   A: DESCEND",0
Str_82C3: .byte "B: BACK TO THE HUSKS",0
Str_82D8: .byte "HP",0
Str_82DB: .byte "/",0
Str_82DD: .byte "LV",0
Str_82E0: .byte "WAVE",0
Str_82E5: .byte "T",0
Str_82E7: .byte "@",0
Str_82E9: .byte "WAVE",0
Str_82EE: .byte "T",0
Str_82F0: .byte "WAVE",0
Str_82F5: .byte "AN ELITE HORROR HUNTS YOU ",0
Str_8310: .byte "THE HORDE IS COMING!",0
Str_8325: .byte "SLAY THE ROT KING TO WIN!",0
Str_833F: .byte "SLAY BOTH ROT KINGS TO WIN!",0
Str_835B: .byte "2P",0
Str_835E: .byte "1P",0
Str_8361: .byte "PAUSED",0
Str_8368: .byte "START: RESUME",0
Str_8376: .byte "DEVOURED!",0
Str_8380: .byte "LOOT CRATE:",0
Str_838C: .byte "     ",0
Str_8392: .byte "DASH",0
Str_8397: .byte "DASH",0
Str_839C: .byte "--",0
Str_839F: .byte "--",0
Str_83A2: .byte "                          ",0
Str_83BD: .byte "RAISING...                ",0
Str_83D8: .byte "2P IS DOWN - STAND ON GRAVE",0
Str_83F4: .byte "1P IS DOWN - STAND ON GRAVE",0
Str_8410: .byte "MUTATION!",0
Str_841A: .byte "CHOOSE WHAT YOU BECOME",0
Str_8431: .byte "1P",0
Str_8434: .byte "2P",0
Str_8437: .byte "MUTATIONS LEFT:",0
Str_8447: .byte "NOW LEVEL",0
Str_8451: .byte "I",0
Str_8453: .byte "II",0
Str_8456: .byte "III",0
Str_845A: .byte "IV",0
Str_845D: .byte "= RARITY",0
Str_8466: .byte "2P",0
Str_8469: .byte "1P",0
Str_846C: .byte "SELECT: BACK TO THE MARKET",0
Str_8487: .byte "BONE MARKET",0
Str_8493: .byte "AFTER WAVE",0
Str_849E: .byte "SOULS  @",0
Str_84A7: .byte "SOUL HOARD  +",0
Str_84B5: .byte "REROLL",0
Str_84BC: .byte "NEXT WAVE",0
Str_84C6: .byte "1P READY",0
Str_84CF: .byte "2P READY",0
Str_84D8: .byte "X:SELL",0
Str_84DF: .byte "A:FUSE",0
Str_84E6: .byte "STATS",0
Str_84EC: .byte "LV",0
Str_84EF: .byte "KILLS",0
Str_84F5: .byte "LUCK",0
Str_84FA: .byte "WEAPONS (MAX 6)",0
Str_850A: .byte "A:BUY Y:LOCK X:SELL SEL:STATS",0
Str_8528: .byte "STATS",0
Str_852E: .byte "DANGER",0
Str_8535: .byte "WAVE",0
Str_853A: .byte "DMG TAKEN",0
Str_8544: .byte "%",0
Str_8546: .byte "MOVE",0
Str_854B: .byte "PX/S",0
Str_8550: .byte "DASH CD",0
Str_8558: .byte "LUCK",0
Str_855D: .byte "KILLS",0
Str_8563: .byte "LV",0
Str_8566: .byte "WEAPONS",0
Str_856E: .byte "DMG",0
Str_8572: .byte "RATE",0
Str_8577: .byte "SETS",0
Str_857C: .byte "CURSES",0
Str_8583: .byte "A:BUY Y:LOCK X:SELL SEL:STATS",0
Str_85A1: .byte "YOU WERE DEVOURED",0
Str_85B3: .byte "THE ROT CLAIMS THE FIELD.",0
Str_85CD: .byte "THE ROT KING IS DEAD!",0
Str_85E3: .byte "DAWN BREAKS...",0
Str_85F2: .byte "BUT THE NIGHT GOES ON...",0
Str_860B: .byte "START: INTO THE ENDLESS NIGHT",0
Str_8629: .byte "REACHED WAVE",0
Str_8636: .byte "HORRORS SLAIN",0
Str_8644: .byte "FINAL LEVEL",0
Str_8650: .byte "SOULS LEFT",0
Str_865B: .byte "PRESS START",0
StrTM2: .byte "CHALLENGES",0
Str_8672: .byte "KILLS",0
Str_8678: .byte "SOULS",0
Str_867E: .byte "REWARD OF THE SELECTED ONE:",0
Str_869A: .byte "UP/DOWN: BROWSE   B: BACK",0
Str_86B4: .byte "WINS:",0
Str_86BA: .byte "BEST WAVE:",0
StrTM0: .byte "1 PLAYER",0
StrTM1: .byte "2 PLAYERS CO-OP",0
Str_86DE: .byte "CHALLENGES",0
Str_86E9: .byte "CONTINUE",0
Str_86F2: .byte "NEW ENEMIES APPEAR",0
Str_8705: .byte "ELITES AND HORDES APPEAR",0
Str_871E: .byte "ENEMIES ARE STRONGER",0
Str_8733: .byte "MORE ELITES AND HORDES APPEAR",0
Str_8751: .byte "TWO BOSSES APPEAR AT ONCE",0
Str_876B: .byte "BUTCHER",0
Str_8773: .byte "WARLOCK",0
Str_877B: .byte "POPPET",0
Str_8782: .byte "SANDMAN",0
Str_878A: .byte "PLAGUE DOC",0
Str_8795: .byte "GLORY",0
Str_879B: .byte "R.I.P. ",0
Str_87A3: .byte "LV",0
Str_87A6: .byte "HP",0
Str_87A9: .byte "DMG",0
Str_87AD: .byte "HST",0
Str_87B1: .byte "SPD",0
Str_87B5: .byte "ARM",0
Str_87B9: .byte "RGN",0
Str_87BD: .byte "RCH",0
Str_87C1: .byte "HRV",0
Str_87C5: .byte "LCK",0
Str_87C9: .byte "LV",0
Str_87CC: .byte "REROLL",0
Str_87D3: .byte "READY!",0
Str_87DA: .byte "NEXT WAVE",0
Str_87E4: .byte "WEAPONS",0
Str_87EC: .byte "X:SELL",0
Str_87F3: .byte "A:FUSE",0
Str_87FA: .byte "SELL IT? A: YES   B: NO",0
Str_8812: .byte "GUN",0
Str_8816: .byte "BLADE",0
Str_881C: .byte "HEAVY",0
Str_8822: .byte "ETHER",0
Str_8828: .byte "ELEM",0
Str_882D: .byte "ROT PEA GUN",0
Str_8839: .byte "BONE CANNON",0
Str_8845: .byte "BLOOD RIFLE",0
Str_8851: .byte "THORN NOVA",0
Str_885C: .byte "HELLFIRE",0
Str_8865: .byte "BLOODY DAGGER",0
Str_8873: .byte "CHAINSAW",0
Str_887C: .byte "SKULL BOMB",0
Str_8887: .byte "SOUL SCYTHE",0
Str_8893: .byte "HEX BOLT",0
Str_889C: .byte "GRAVE SHOVEL",0
Str_88A9: .byte "SOUL FLARE",0
Str_88B4: .byte "WRAITH RIFLE",0
Str_88C1: .byte "PLAGUE FLASK",0
Str_88CE: .byte "RUSTY CLEAVER",0
Str_88DC: .byte "AIMED ROTTEN PEAS",0
Str_88EE: .byte "SLOW BONE SHARDS, PIERCE",0
Str_8907: .byte "RAPID BLOOD SHOTS, LOW DMG",0
Str_8922: .byte "8-WAY THORN RING, NO AIM",0
Str_893B: .byte "3-WAY FLAMES, SETS ABLAZE",0
Str_8955: .byte "MELEE STABS, STEALS LIFE",0
Str_896E: .byte "MELEE, SHREDS NONSTOP",0
Str_8984: .byte "LOBBED SKULL, EXPLODES",0
Str_899B: .byte "5-WAY SPECTRAL SWEEP",0
Str_89B0: .byte "MAGIC BOLTS SEEK PREY",0
Str_89C6: .byte "HEAVY SWING, HITS THROUGH",0
Str_89E0: .byte "HOMING FLAME, SETS ABLAZE",0
Str_89FA: .byte "FAST 3-WAY GHOST SHOTS",0
Str_8A11: .byte "LOBBED, EXPLODES AND BURNS",0
Str_8A2C: .byte "5-WAY CHOP, STEALS LIFE",0
Str_8A44: .byte "I",0
Str_8A46: .byte "II",0
Str_8A49: .byte "III",0
Str_8A4D: .byte "IV",0
IN24: .byte "BLACK CAT",0
IN25: .byte "FOUR-LEAF ROT",0
IN26: .byte "GAMBLERS SKULL",0
IN27: .byte "LEAD BOOTS",0
IN28: .byte "RAT TAIL",0
IN29: .byte "EMBALMING OIL",0
IN30: .byte "GRAVE BELL",0
IN31: .byte "STRAW HEART",0
IN32: .byte "BONE DICE",0
IN33: .byte "HANGMANS ROPE",0
IN34: .byte "WITCHS CANDLE",0
IN35: .byte "GRAVEYARD DEW",0
IN36: .byte "DEMONS TOOTH",0
IN37: .byte "MEAT HOOK",0
IN38: .byte "MOSS FLASK",0
IN39: .byte "BONE LEECH",0
IN0: .byte "GRAVE DIRT",0
IN1: .byte "BUTCHER GLOVE",0
IN2: .byte "ADRENALINE",0
IN3: .byte "CORPSE BOOTS",0
IN4: .byte "COFFIN LID",0
IN5: .byte "LEECH JAR",0
IN6: .byte "SOUL LANTERN",0
IN7: .byte "OFFERING BOWL",0
IN8: .byte "CURSED BLADE",0
IN9: .byte "IRON MAIDEN",0
IN10: .byte "PET MAGGOT",0
IN11: .byte "DEVILS PACT",0
IN12: .byte "VAMPIRE FANG",0
IN13: .byte "WITCH EYE",0
IN14: .byte "BLACK HEART",0
IN15: .byte "DEMON HORN",0
IN16: .byte "VAMPIRE CURSE",0
IN17: .byte "GRAVE ANVIL",0
IN18: .byte "PLAGUE SPORES",0
IN19: .byte "STILL HEART",0
IN20: .byte "FRENZY SKULL",0
IN21: .byte "PHANTOM CLOAK",0
IN22: .byte "REAPER EYE",0
IN23: .byte "HUNGRY GUT",0
ID24: .byte "+12 LUCK, -2 MAX HP",0
Str_8C49: .byte "+8 LUCK, -1 MAX HP",0
ID26: .byte "+25 LUCK, -10% DAMAGE",0
ID27: .byte "+3 ARMOR, -2 SPEED",0
Str_8C85: .byte "+2 SPD +4 LUCK, -1 ARMOR",0
ID29: .byte "+3 REGEN, -10% DAMAGE",0
ID30: .byte "+15 HASTE, -1 ARMOR, -2 HP",0
ID31: .byte "+8 HP, +1 ARMOR, -1 SPEED",0
ID32: .byte "+10 LUCK, +2 HARVEST, -2 HP",0
ID33: .byte "+2 REACH, +10% DMG, -4 HP",0
Str_8D1F: .byte "+1 REGEN +8 LUCK, -1 REACH",0
Str_8D3A: .byte "+6 MAX HP, -1 SPEED",0
ID36: .byte "+40% DMG, -2 ARMOR, -6 HP",0
Str_8D68: .byte "+1 HP PER CRATE, -1 SPEED",0
Str_8D82: .byte "+1 REGEN/CRATE 1 WAVE, -2HP",0
ID39: .byte "PER LEVEL: +1 REGEN, -1 HP",0
ID0: .byte "+5 MAX HP",0
ID1: .byte "+10% DAMAGE, -1 SPEED",0
ID2: .byte "+10 HASTE, -2 MAX HP",0
Str_8DEE: .byte "+2 SPEED, -1 ARMOR",0
ID4: .byte "+2 ARMOR, -1 SPEED",0
Str_8E14: .byte "+2 REGEN, -1 MAX HP",0
ID6: .byte "+2 REACH (RANGE), -1 ARMOR",0
ID7: .byte "+4 SOULS PER WAVE, -2 HP",0
ID8: .byte "+30% DAMAGE, -4 MAX HP",0
ID9: .byte "+3 ARMOR, -1 SPEED",0
Str_8E86: .byte "+4 HP +1 REGEN, -5 HASTE",0
ID11: .byte "A LITTLE OF EVERYTHING +5 LUCK",0
ID12: .byte "+2 REGEN +10% DMG, -2 HP",0
ID13: .byte "+10 HASTE +2 REACH, -1 ARM",0
ID14: .byte "+12 HP +2 ARMOR, -10 HASTE",0
ID15: .byte "+30% DMG +15 HASTE, -2 ARM",0
ID16: .byte "UNIQUE: HEAL 1 PER 6 KILLS",0
ID17: .byte "UNIQUE: SHOP FORGES A GUN",0
ID18: .byte "UNIQUE: KILLS EXPLODE",0
ID19: .byte "UNIQUE: STILL = +40 HASTE",0
ID20: .byte "UNIQUE: +HASTE PER ENEMY",0
ID21: .byte "UNIQUE: 20% DODGE CHANCE",0
ID22: .byte "UNIQUE: 15% CRIT, 3X DMG",0
ID23: .byte "UNIQUE: +2 MAX HP PER WAVE",0
Str_8FF3: .byte "BLACK CAT",0
Str_8FFD: .byte " LUCK",0
Str_9003: .byte "THICKER SKIN",0
Str_9010: .byte "BLOODLUST",0
Str_901A: .byte "FRENZY",0
Str_9021: .byte "SHADOW STEP",0
Str_902D: .byte "SCAR TISSUE",0
Str_9039: .byte "UNDYING",0
Str_9041: .byte "LONG ARMS",0
Str_904B: .byte "GRAVE ROBBER",0
Str_9058: .byte " MAX HP",0
Str_9060: .byte "% DAMAGE",0
Str_9069: .byte " HASTE",0
Str_9070: .byte " SPEED",0
Str_9077: .byte " ARMOR",0
Str_907E: .byte " REGEN",0
Str_9085: .byte " REACH (RANGE)",0
Str_9094: .byte " SOULS PER WAVE",0
Str_90A4: .byte "MAX HP",0
Str_90AB: .byte "DAMAGE",0
Str_90B2: .byte "HASTE",0
Str_90B8: .byte "SPEED",0
Str_90BE: .byte "ARMOR",0
Str_90C4: .byte "REGEN",0
Str_90CA: .byte "REACH",0
Str_90D0: .byte "HARVEST",0
Str_90D8: .byte "WITCH",0
Str_90DE: .byte "GARGOYLE",0
Str_90E7: .byte "REAPER",0
Str_90EE: .byte "WISP",0
Str_90F3: .byte "BRUTE",0
Str_90F9: .byte "HEXER",0
Str_90FF: .byte "GHOUL",0
Str_9105: .byte "BUTCHER",0
Str_910D: .byte "WARLOCK",0
Str_9115: .byte "POPPET",0
Str_911C: .byte "SANDMAN",0
Str_9124: .byte "PLAGUE DOC",0
Str_912F: .byte " ???",0
Str_9134: .byte "COVEN DEAL: EVERYTHING IN",0
Str_914E: .byte "STONE SKIN: STAND STILL TO",0
Str_9169: .byte "A SCARRED VETERAN SPUD.",0
Str_9181: .byte "PALE AND RESTLESS. FAST DASH",0
Str_919E: .byte "STITCHED HIDE. SLOW, TOUGH.",0
Str_91BA: .byte "CURSED SOUL-EATER. MORE DMG,",0
Str_91D7: .byte "A ROTTING MASS OF FLESH.",0
Str_91F0: .byte "BLOOD THIRST: HITS CAN HEAL.",0
Str_920D: .byte "ARCANE: ALL SHOTS HOME IN.",0
Str_9228: .byte "CURSED DOLL. DASH = SCARE,",0
Str_9243: .byte "DREAM AURA: NEARBY HORRORS",0
Str_925E: .byte "MIASMA: YOUR KILLS BURST",0
Str_9277: .byte "THE SHOP COSTS 25% LESS.",0
Str_9290: .byte "HALVE ALL DAMAGE TAKEN.",0
Str_92A8: .byte "NO WEAKNESS. NO MERCY.",0
Str_92BF: .byte "BONUS HASTE, BUT FRAGILE.",0
Str_92D9: .byte "REGROWS FLESH, HITS HARD.",0
Str_92F3: .byte "MORE SOULS, BUT LESS HP.",0
Str_930C: .byte "HUGE, SLOW, HARD TO KILL.",0
Str_9326: .byte "LOVES A BLOODY DAGGER.",0
Str_933D: .byte "FRAIL, BUT DEADLY MAGIC.",0
Str_9356: .byte "NEARBY HORRORS FLEE.",0
Str_936B: .byte "MOVE IN SLOW MOTION.",0
Str_9380: .byte "INTO TOXIC CLOUDS.",0
Str_9393: .byte "NEW!",0
Str_9398: .byte "GRAVEROBBER",0
Str_93A4: .byte "NIGHTSTALKER",0
Str_93B1: .byte "REAPER",0
Str_93B8: .byte "SOUL HARVEST",0
Str_93C5: .byte "FIRST DEATH",0
Str_93D1: .byte "DAWN I",0
Str_93D8: .byte "DAWN II",0
Str_93E0: .byte "DAWN III",0
Str_93E9: .byte "DAWN IV",0
Str_93F1: .byte "DAWN V",0
Str_93F8: .byte "ASCENDED",0
Str_9401: .byte "LAST BREATH",0
Str_940D: .byte "SLAUGHTER",0
Str_9417: .byte "HOARDER",0
Str_941F: .byte "ARSENAL",0
Str_9427: .byte "FORGEMASTER",0
Str_9433: .byte "REACH WAVE 5",0
Str_9440: .byte "REACH WAVE 10",0
Str_944E: .byte "300 KILLS",0
Str_9458: .byte "500 SOULS",0
Str_9462: .byte "DIE ONCE",0
Str_946B: .byte "WIN DANGER 0",0
Str_9478: .byte "WIN DANGER 1",0
Str_9485: .byte "WIN DANGER 2",0
Str_9492: .byte "WIN DANGER 3",0
Str_949F: .byte "WIN DANGER 4",0
Str_94AC: .byte "REACH LEVEL 20",0
Str_94BB: .byte "END WAVE AT 1HP",0
Str_94CB: .byte "2000 KILLS",0
Str_94D6: .byte "HOLD 300 SOULS",0
Str_94E5: .byte "6 WEAPONS",0
Str_94EF: .byte "TIER IV WEAPON",0
Str_94FE: .byte "HUSK: GHOUL",0
Str_950A: .byte "CURSED BLADE, VAMPIRE FANG",0
Str_9525: .byte "HUSK: WITCH",0
Str_9531: .byte "WITCH EYE, PACT, STILL HEART",0
Str_954E: .byte "HUSK: GARGOYLE",0
Str_955D: .byte "HUSK: BUTCHER + DANGER 1",0
Str_9576: .byte "HUSK: WARLOCK + DANGER 2",0
Str_958F: .byte "HUSK: POPPET + DANGER 3",0
Str_95A7: .byte "HUSK: SANDMAN + DANGER 4",0
Str_95C0: .byte "HUSK: PLAGUE DOC + DANGER 5",0
Str_95DC: .byte "IRON MAIDEN, MAGGOT, CLOAK",0
Str_95F7: .byte "ANVIL, REAPER EYE, FRENZY",0
Str_9611: .byte "START EVERY RUN +10 SOULS",0
Str_962B: .byte "HEART, HORN, SPORES, CURSE",0
Str_9646: .byte "FIRST REROLL IS FREE",0
Str_965B: .byte "START WITH A TIER II WEAPON",0
WL1: .byte "BLOOD RAIN: HORRORS SLOWED",0
WL2: .byte "BLOOD MOON: +25 HASTE",0
WL3: .byte "HAUNTING: MORE SOULS",0
WS1: .byte "RAIN",0
WS2: .byte "MOON",0
WS3: .byte "SOUL",0
Str_96CC: .byte "SWARM: MORE, WEAKER HORRORS",0
Str_96E8: .byte "DARKNESS: STAY IN THE LIGHT",0
Str_9704: .byte "RED NIGHT: FAST, RICH PREY",0
Str_971F: .byte "POWDER KEG: THEY EXPLODE!",0
Str_9739: .byte "SWRM",0
Str_973E: .byte "DARK",0
Str_9743: .byte "RED",0
Str_9747: .byte "KEG",0
Str_974B: .byte "-- SOLD --",0
Str_9756: .byte "LOCK",0
Str_975B: .byte "- EMPTY -",0
Str_9765: .byte "NEW OFFERS (LOCKED STAY)",0
Str_977E: .byte "BACK INTO THE DARK...",0
Str_9794: .byte "NOT ENOUGH SOULS!",0
Str_97A6: .byte "NO FREE WEAPON SLOT!",0
Str_97BB: .byte "PAID IN SOULS.",0
Str_97CA: .byte "GRAVE ANVIL FORGED A WEAPON!",0
Str_97E7: .byte "FUSED! WEAPON TIER UP!",0
Str_97FE: .byte "WEAPON SOLD FOR SOULS.",0
Str_9815: .byte "CANNOT SELL YOUR LAST WEAPON",0
Str_9832: .byte "EMPTY SLOT.",0
Str_983E: .byte "NEEDS AN IDENTICAL TWIN.",0
Str_9857: .byte "ALREADY TIER IV.",0

.segment "GFXM"
GfxObj2M:      .incbin "gfx/obj2m.bin"
