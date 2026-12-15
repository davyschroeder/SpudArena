# Spud Arena

A homebrew **Super Nintendo** arena-survival roguelite in the spirit of Brotato, with a horror twist.
You are a spud fighting waves of rotten horrors in a cursed graveyard; between waves you spend souls
in a shop on weapons and items, and your weapons fire on their own.

- 65816 assembly (ca65/ld65), LoROM FastROM, 512 KB
- 1 or 2 players (co-op with separate builds, shops and revives)
- 15 weapons, 40 items, 16 kinds of horrors (incl. the exploder and the splitter), 6 elites (Danger 2+), the Rot King on wave 20
- Danger levels 0–5, challenges, endless mode after wave 20
- Wave events: blood rain, blood moon, haunting, swarm, darkness (HDMA light circles), red night, powder keg
- Run saved between waves (SRAM) – dead is dead
- Own SPC700 sound driver with BRR samples; the arena music is transcribed note by note from
  five Suno tracks ("Game Loop" A/B, "Electro Horror" A/B, "Neuropath")

**Play it:** load `rom/SpudArena.smc` in any SNES emulator (snes9x, bsnes, Mesen), or in the browser
at [davyschroeder.nl](https://davyschroeder.nl).

## Repository layout

| Folder | Contents |
|---|---|
| `rom/` | `SpudArena.smc` – the latest build (header checksum `9996`) |
| `src/` | Full source of the current version: game code, data generators, memory map, build script |
| `src/art/` | Concept-art converter (`convert.py`) and the bestiary concept art it reads |
| `src/music/` | Tools that turned the mp3/m4a tracks into SNES tracker data (`suno_songs.json`) |
| `tools/test_harness/` | Headless emulator harness (libretro snes9x core) and the bots that play-test the game |
| `tools/recovery/` | Disassembler and naming tools used to recover `main.s` from the ROM |
| `legacy/v0.1/` | The very first version of the game (128 KB ROM), complete and buildable |
| `media/` | Screenshots, sprite sheets and SNES recordings of the arena music |

### Recovered game code
The original `main.s` was lost when the development environment was replaced. The files
`src/main.s`, `data.s`, `hw.inc`, `ram.inc` and `consts.inc` were **rebuilt from `rom/SpudArena.smc`**:
- A tracing 65816 disassembler follows the M/X flags and the jump tables to separate code from data.
- Names, comments and constants come from surviving fragments of the old source, aligned against the
  disassembly. That covers about 630 routines and tables, 410 local labels, 300 RAM variables and
  435 text strings.
- Where no fragment survived, the labels are generic (`S_xxxx` routine, `D_xxxx` data, `@Lxxxx` local,
  `V_xxxx` RAM).

`sh src/build.sh` rebuilds a ROM that is **byte-identical** to `rom/SpudArena.smc`. The recovery tools
are in `tools/recovery/`.

## Generators (`src/`)
- `gen.py` – sprites, font, palettes, shop icons, sprite sheets, enemy/elite tile tables
- `enemies_art.py`, `elites_art.py` – hand-drawn pixel art (partly superseded by `art/convert.py`)
- `art/convert.py` – concept art → 16×16/32×32 SNES sprites (cut out, quantise to a 15-colour palette,
  outline, second animation frame by pose transforms)
- `arenagen.py` – the four arena backgrounds and their palettes
- `spcgen.py` – SPC700 sound driver (assembled from Python), BRR encoder, synthesised instruments,
  6-channel tracker format, sound effects, 21 songs
- `lorom.cfg` – ld65 memory map (16 × 32 KB banks)
- `build.sh` – generators → ca65 → ld65 → SNES checksum
- `main.s` (+ `data.s`, `*.inc`) – the game itself

Requirements: Python 3 with numpy, scipy and Pillow; [cc65](https://cc65.github.io) (ca65/ld65);
ffmpeg for the music tools.

## Music transcription (`src/music/`)
Tempo grid and drift (`grid.py`, `drift.py`, `localtempo.py`, `warp.py`), harmonic/percussive separation
(`hpss.py`), drums, bass, chords and lead per 16th note (`feat.py`, `drumpat.py`, `pitch.py`, `mp.py`,
`chords.py`), repeated-bar averaging (`transcribe2.py`), export to tracker rows (`export.py`) and checks
against the original (`render.py`, `cmp_spc*.py`).

## Test harness (`tools/test_harness/`)
`run.c` drives a libretro snes9x core from a script: button input, RAM peek/poke, screenshots,
audio/video capture, reset and SRAM dump/load. Build it against `libretro.h`
(`gcc -O2 -I. -o run run.c -ldl -lm`) and put `snes9x_libretro.so`
([snes9x](https://github.com/snes9xgit/snes9x), non-commercial licence) in `tools/test_harness/snes9x_core/`.
The bots in `bots/` play solo and co-op runs and take screenshots; they read RAM addresses from `main.lst`.

---

## Nederlands
Spud Arena is een zelfgemaakte SNES-game (Brotato-achtig, met horror). De nieuwste speelbare versie staat
in `rom/SpudArena.smc`. De generators, muziekdriver, muziektranscriptie en testtools in deze repo zijn
actueel. De spelcode (`main.s`) is na verlies uit de ROM teruggehaald, met de namen en commentaar die
bewaard waren gebleven; `src/build.sh` bouwt een ROM die byte voor byte gelijk is aan
`rom/SpudArena.smc`. De allereerste versie staat in `legacy/v0.1/`.
