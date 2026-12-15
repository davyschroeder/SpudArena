; =====================================================================
;  SPUD ARENA  -  homebrew SNES arena-survival roguelite
;  65816 assembly for ca65 / ld65   (LoROM, FastROM, 128 KB)
; =====================================================================
.p816
.smart +
.macpack longbranch

; ---------------------------------------------------------------- regs
INIDISP  = $2100
OBSEL    = $2101
OAMADDL  = $2102
OAMADDH  = $2103
BGMODE   = $2105
BG1SC    = $2107
BG3SC    = $2109
BG12NBA  = $210B
BG34NBA  = $210C
BG1HOFS  = $210D
BG1VOFS  = $210E
BG3HOFS  = $2111
BG3VOFS  = $2112
VMAIN    = $2115
VMADDL   = $2116
CGADD    = $2121
TM       = $212C
APUIO0   = $2140
APUIO1   = $2141
APUIO2   = $2142
APUIO3   = $2143
WMADDL   = $2181
WMADDM   = $2182
WMADDH   = $2183
NMITIMEN = $4200
WRMPYA   = $4202
WRMPYB   = $4203
WRDIVL   = $4204
WRDIVB   = $4206
MDMAEN   = $420B
HDMAEN   = $420C
MEMSEL   = $420D
RDNMI    = $4210
HVBJOY   = $4212
RDDIVL   = $4214
RDMPYL   = $4216
JOY1L    = $4218
DMAP0    = $4300
BBAD0    = $4301
A1T0L    = $4302
A1B0     = $4304
DAS0L    = $4305

; joypad bits
BTN_B     = $8000
BTN_Y     = $4000
BTN_SEL   = $2000
BTN_START = $1000
BTN_UP    = $0800
BTN_DOWN  = $0400
BTN_LEFT  = $0200
BTN_RIGHT = $0100
BTN_A     = $0080
BTN_X     = $0040

OAM_BUF  = $0200          ; 544 bytes
BG3_BUF  = $0800          ; 2048 bytes

MAXE = 24
MAXB = 24
MAXP = 32
LAST_WAVE = 15

ST_TITLE = 0
ST_CHAR  = 1
ST_PLAY  = 2
ST_LEVEL = 3
ST_SHOP  = 4
ST_OVER  = 5
ST_WIN   = 6

NUM_ITEMS = 12
NUM_WPN   = 5

SFX_SHOOT  = 1
SFX_HIT    = 2
SFX_PICK   = 3
SFX_HURT   = 4
SFX_LEVEL  = 5
SFX_BUY    = 6
SFX_DASH   = 7
SFX_DIE    = 8
SFX_MENU   = 9
SFX_BOOM   = 10

.macro A8
    sep #$20
.endmacro
.macro A16
    rep #$20
.endmacro

; PRINTS row, col, palette, "TEXT"
.macro PRINTS row, col, pal, text
    .local lbl
    .pushseg
    .segment "RODATA"
lbl: .byte text, 0
    .popseg
    lda #((pal << 10) | $2000)
    sta txt_attr
    lda #.loword(lbl)
    sta ptr
    ldx #((row) * 32 + (col))
    jsr PrintStr
.endmacro

; PRINTN row, col, width, palette   (value in A)
.macro PRINTN row, col, width, pal
    pha
    lda #((pal << 10) | $2000)
    sta txt_attr
    lda #width
    sta num_w
    pla
    ldx #((row) * 32 + (col))
    jsr PrintNum
.endmacro

; ================================================================ RAM
.segment "ZEROPAGE"
frame:      .res 2
nmi_ready:  .res 2
bg3_dirty:  .res 2
brightness: .res 2
screen_tm:  .res 2
joy_raw:    .res 2
joy:        .res 2
joy_prev:   .res 2
joy_new:    .res 2
state:      .res 2
ptr:        .res 2
tmp0:       .res 2
tmp1:       .res 2
tmp2:       .res 2
tmp3:       .res 2
tmp4:       .res 2
tmp5:       .res 2
tmp6:       .res 2
tmp7:       .res 2
tmp8:       .res 2
tmp9:       .res 2
txt_attr:   .res 2
num_w:      .res 2
rng:        .res 2
rn_n:       .res 2
div_rem:    .res 2
oam_ptr:    .res 2
oam_big:    .res 2
o_x:        .res 2
o_y:        .res 2
o_ta:       .res 2
bt_x:       .res 2
bt_y:       .res 2
bt_vx:      .res 2
bt_vy:      .res 2
bt_dmg:     .res 2
bt_pierce:  .res 2
bt_tile:    .res 2
bt_life:    .res 2
bt_speed:   .res 2
cur_slot:   .res 2
cur_wid:    .res 2
pk_type:    .res 2
pk_x:       .res 2
pk_y:       .res 2
drop_cnt:   .res 2
sfx_req:    .res 2
sfx_last:   .res 2
apu_ok:     .res 2
hit_sfx_cd: .res 2

.segment "BSS"
e_type:   .res MAXE*2
e_x:      .res MAXE*2
e_y:      .res MAXE*2
e_cx:     .res MAXE*2
e_cy:     .res MAXE*2
e_hs:     .res MAXE*2
e_hp:     .res MAXE*2
e_spawn:  .res MAXE*2
e_flash:  .res MAXE*2
e_timer:  .res MAXE*2

b_life:   .res MAXB*2
b_x:      .res MAXB*2
b_y:      .res MAXB*2
b_vx:     .res MAXB*2
b_vy:     .res MAXB*2
b_dmg:    .res MAXB*2
b_pierce: .res MAXB*2
b_tile:   .res MAXB*2
b_last:   .res MAXB*2

p_type:   .res MAXP*2
p_x:      .res MAXP*2
p_y:      .res MAXP*2

stats:       .res 16        ; 0 maxhp 1 dmg 2 haste 3 speed 4 armor 5 regen 6 reach 7 harvest
STAT_HP   = stats+0
STAT_DMG  = stats+2
STAT_HASTE= stats+4
STAT_SPD  = stats+6
STAT_ARM  = stats+8
STAT_REGEN= stats+10
STAT_REACH= stats+12
STAT_HARV = stats+14

char_id:     .res 2
char_attr:   .res 2
base_speed:  .res 2
dash_cd_base:.res 2
hp:          .res 2
px:          .res 2
py:          .res 2
pcx:         .res 2
pcy:         .res 2
face_x:      .res 2
face_y:      .res 2
face_left:   .res 2
moving:      .res 2
anim:        .res 2
inv_timer:   .res 2
dash_timer:  .res 2
dash_cd:     .res 2
dash_dx:     .res 2
dash_dy:     .res 2
regen_timer: .res 2
regen_int:   .res 2
move_speed:  .res 2
reach_px:    .res 2
dead_timer:  .res 2
w_id:        .res 8
w_tier:      .res 8
w_cd:        .res 8
starch:      .res 2
xp:          .res 2
xp_need:     .res 2
level:       .res 2
pending:     .res 2
kills:       .res 2
wave:        .res 2
wave_sec:    .res 2
wave_frm:    .res 2
spawn_timer: .res 2
intro_timer: .res 2
weather:     .res 2
weather_haste:.res 2
paused:      .res 2
near_idx:    .res 2
near_dist:   .res 2
off_kind:    .res 8
off_id:      .res 8
off_tier:    .res 8
off_price:   .res 8
off_lock:    .res 8
off_sold:    .res 8
menu_cur:    .res 2
reroll_cost: .res 2
reroll_inc:  .res 2
interest:    .res 2
shop_msg:    .res 2
shop_msgpal: .res 2
upg:         .res 6
title_t:     .res 2

; ================================================================ CODE
.segment "CODE"

ZeroByte: .byte 0

Reset:
    sei
    clc
    xce
    jml ResetFast
ResetFast:
    rep #$38
    .a16
    .i16
    ldx #$1FFF
    txs
    lda #$0000
    tcd
    A8
    lda #$80
    pha
    plb
    lda #$8F
    sta INIDISP
    stz NMITIMEN
    stz HDMAEN
    lda #$01
    sta MEMSEL                ; FastROM
    ldx #$2101
@ppu:
    stz a:$0000,x
    stz a:$0000,x
    inx
    cpx #$2134
    bne @ppu
    ; clear WRAM $0000-$1FFF
    stz WMADDL
    stz WMADDM
    stz WMADDH
    lda #$08
    sta DMAP0
    lda #$80
    sta BBAD0
    ldx #.loword(ZeroByte)
    stx A1T0L
    lda #^ZeroByte
    sta A1B0
    ldx #$2000
    stx DAS0L
    lda #$01
    sta MDMAEN
    ; clear VRAM (64KB)
    lda #$80
    sta VMAIN
    ldx #$0000
    stx VMADDL
    lda #$09
    sta DMAP0
    lda #$18
    sta BBAD0
    ldx #.loword(ZeroByte)
    stx A1T0L
    lda #^ZeroByte
    sta A1B0
    ldx #$0000
    stx DAS0L
    lda #$01
    sta MDMAEN
    ; palettes
    stz CGADD
    stz DMAP0
    lda #$22
    sta BBAD0
    ldx #.loword(GfxPal)
    stx A1T0L
    lda #^GfxPal
    sta A1B0
    ldx #512
    stx DAS0L
    lda #$01
    sta MDMAEN
    ; tiles
    ldx #$0000
    stx tmp0
    ldx #.loword(GfxBg1)
    ldy #(GfxBg1End-GfxBg1)
    jsr LoadVramBank1
    ldx #$2000
    stx tmp0
    ldx #.loword(GfxFont)
    ldy #(GfxFontEnd-GfxFont)
    jsr LoadVramBank1
    ldx #$4000
    stx tmp0
    ldx #.loword(GfxObj)
    ldy #(GfxObjEnd-GfxObj)
    jsr LoadVramBank1
    ldx #$7000
    stx tmp0
    ldx #.loword(GfxMap)
    ldy #(GfxMapEnd-GfxMap)
    jsr LoadVramBank1
    ; PPU setup
    lda #$09
    sta BGMODE
    lda #$70
    sta BG1SC
    lda #$78
    sta BG3SC
    stz BG12NBA
    lda #$02
    sta BG34NBA
    lda #$02
    sta OBSEL
    stz BG1HOFS
    stz BG1HOFS
    stz BG3HOFS
    stz BG3HOFS
    lda #$FF
    sta BG1VOFS
    sta BG1VOFS
    sta BG3VOFS
    sta BG3VOFS
    lda #$14
    sta TM
    A16
    lda #$ACE1
    sta rng
    jsr ApuInit
    jsr OamBegin
    jsr OamEnd
    A8
    lda #$81
    sta NMITIMEN
    A16
    jsr SetupTitle

MainLoop:
    jsr WaitFrame
    lda brightness
    cmp #$0F
    bcs @lit
    inc brightness
@lit:
    lda joy_raw
    sta joy
    eor joy_prev
    and joy
    sta joy_new
    lda joy
    sta joy_prev
    jsr Rand
    lda state
    asl
    tax
    jsr (StateTable,x)
    jsr SfxFlush
    bra MainLoop

StateTable:
    .word StTitle, StChar, StPlay, StLevel, StShop, StOver, StWin

; tmp0 = VRAM word address, X = source (bank 1), Y = byte count
LoadVramBank1:
    A8
    lda #$80
    sta VMAIN
    phx
    ldx tmp0
    stx VMADDL
    plx
    lda #$01
    sta DMAP0
    lda #$18
    sta BBAD0
    stx A1T0L
    lda #^GfxObj
    sta A1B0
    sty DAS0L
    lda #$01
    sta MDMAEN
    A16
    rts

WaitFrame:
    lda #1
    sta nmi_ready
    lda frame
@w: cmp frame
    beq @w
    rts

; ---------------------------------------------------------------- NMI
Nmi:
    jml NmiFast
NmiFast:
    rep #$30
    pha
    phx
    phy
    phb
    phd
    lda #$0000
    tcd
    A8
    lda #$80
    pha
    plb
    lda RDNMI
    lda nmi_ready
    beq @skip
    stz OAMADDL
    stz OAMADDH
    stz DMAP0
    lda #$04
    sta BBAD0
    ldx #OAM_BUF
    stx A1T0L
    stz A1B0
    ldx #544
    stx DAS0L
    lda #$01
    sta MDMAEN
    lda bg3_dirty
    beq @nobg
    lda #$80
    sta VMAIN
    ldx #$7800
    stx VMADDL
    lda #$01
    sta DMAP0
    lda #$18
    sta BBAD0
    ldx #BG3_BUF
    stx A1T0L
    stz A1B0
    ldx #$0800
    stx DAS0L
    lda #$01
    sta MDMAEN
    stz bg3_dirty
@nobg:
    lda screen_tm
    sta TM
    lda brightness
    sta INIDISP
    stz nmi_ready
@skip:
@jw:
    lda HVBJOY
    and #$01
    bne @jw
    A16
    lda JOY1L
    sta joy_raw
    inc frame
    pld
    plb
    ply
    plx
    pla
    rti

IrqStub:
    rti

; ================================================================ MATH / RNG
Rand:                       ; xorshift16 -> A
    lda rng
    asl
    asl
    asl
    asl
    asl
    asl
    asl
    eor rng
    sta rng
    lsr
    lsr
    lsr
    lsr
    lsr
    lsr
    lsr
    lsr
    lsr
    eor rng
    sta rng
    xba
    and #$FF00
    eor rng
    sta rng
    rts

RandN:                      ; A = n (1..255) -> A in [0,n)
    sta rn_n
    jsr Rand
    and #$00FF
    A8
    sta WRMPYA
    lda rn_n
    sta WRMPYB
    A16
    nop
    nop
    nop
    nop
    lda RDMPYL
    xba
    and #$00FF
    rts

UMul:                       ; A = a | (b<<8)  (8x8) -> A 16-bit
    sta WRMPYA
    nop
    nop
    nop
    nop
    nop
    lda RDMPYL
    rts

UDiv:                       ; A = dividend, X = divisor (8-bit) -> A quotient
    sta WRDIVL
    A8
    txa
    sta WRDIVB
    A16
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    lda RDMPYL
    sta div_rem
    lda RDDIVL
    rts

Div10:                      ; A / 10 -> A, remainder in div_rem
    phx
    ldx #10
    jsr UDiv
    plx
    rts

Abs:
    bpl @p
    eor #$FFFF
    inc
@p: rts

Asr2:                       ; signed A >> 2
    cmp #$8000
    ror
    cmp #$8000
    ror
    rts

; ================================================================ TEXT
ClearBG3:
    ldx #0
    lda #0
@l: sta BG3_BUF,x
    inx
    inx
    cpx #$0800
    bne @l
    lda #1
    sta bg3_dirty
    rts

ClearRow:                   ; X = row
    txa
    asl
    asl
    asl
    asl
    asl
    asl
    tax
    ldy #32
    lda #0
@l: sta BG3_BUF,x
    inx
    inx
    dey
    bne @l
    lda #1
    sta bg3_dirty
    rts

PrintStr:                   ; ptr = string, X = row*32+col
    txa
    asl
    tax
    ldy #0
@l: lda (ptr),y
    and #$00FF
    beq @d
    sec
    sbc #32
    ora txt_attr
    sta BG3_BUF,x
    inx
    inx
    iny
    bra @l
@d: lda #1
    sta bg3_dirty
    rts

PrintPtr:                   ; A = string addr, X = pos
    sta ptr
    jmp PrintStr

PrintNum:                   ; A = value, X = pos, num_w = width (right aligned)
    sta tmp9
    txa
    clc
    adc num_w
    dec
    asl
    tax
    ldy num_w
@l: lda tmp9
    jsr Div10
    sta tmp9
    lda div_rem
    clc
    adc #('0'-32)
    ora txt_attr
    sta BG3_BUF,x
    dex
    dex
    dey
    beq @d
    lda tmp9
    bne @l
@p: lda txt_attr
    sta BG3_BUF,x
    dex
    dex
    dey
    bne @p
@d: lda #1
    sta bg3_dirty
    rts

PrintSNum:                  ; signed, prints '-' left of number when negative
    cmp #$8000
    bcc @pos
    eor #$FFFF
    inc
    pha
    phx
    jsr PrintNum
    plx
    pla
    ; find first digit position: put '-' just before value digits
    sta tmp9
    lda #1
    sta tmp8
@cnt:
    lda tmp9
    cmp #10
    bcc @have
    jsr Div10
    sta tmp9
    inc tmp8
    bra @cnt
@have:
    txa
    clc
    adc num_w
    sec
    sbc tmp8
    dec
    asl
    tax
    lda #('-'-32)
    ora txt_attr
    sta BG3_BUF,x
    rts
@pos:
    jmp PrintNum

PutChar:                    ; A = ascii, X = pos
    pha
    txa
    asl
    tax
    pla
    sec
    sbc #32
    ora txt_attr
    sta BG3_BUF,x
    lda #1
    sta bg3_dirty
    rts

; ================================================================ OAM
OamBegin:
    stz oam_ptr
    stz oam_big
    rts

OamPut16:                   ; o_x, o_y, o_ta
    inc oam_big
OamPut8:
    ldx oam_ptr
    cpx #512
    bcs @full
    lda o_y
    dec
    xba
    and #$FF00
    ora o_x
    sta OAM_BUF,x
    lda o_ta
    sta OAM_BUF+2,x
    inx
    inx
    inx
    inx
    stx oam_ptr
    rts
@full:
    rts

OamEnd:
    ldx oam_ptr
@f: cpx #512
    bcs @hi
    lda #$F000
    sta OAM_BUF,x
    stz OAM_BUF+2,x
    inx
    inx
    inx
    inx
    bra @f
@hi:
    ldx #0
    lda oam_big
@hb:
    cmp #4
    bcc @part
    sec
    sbc #4
    pha
    A8
    lda #$AA
    sta OAM_BUF+512,x
    A16
    inx
    pla
    bra @hb
@part:
    tay
    A8
    lda HiPart,y
    sta OAM_BUF+512,x
    A16
    inx
@z: cpx #32
    bcs @done
    A8
    stz OAM_BUF+512,x
    A16
    inx
    bra @z
@done:
    rts
HiPart: .byte $00, $02, $0A, $2A

; ================================================================ SOUND (SPC700)
; Upload the tiny sound driver with the IPL boot protocol.
ApuInit:
    stz apu_ok
    ldx #0
@wait:
    lda APUIO0
    cmp #$BBAA
    beq @ready
    inx
    cpx #$F000
    bcc @wait
    rts                         ; no APU response: run silent
@ready:
    lda #.loword(SpcDriver)
    sta ptr
    A8
    ldx #$0200
    stx APUIO2
    lda #$01
    sta APUIO1
    lda #$CC
    sta APUIO0
@ack0:
    cmp APUIO0
    bne @ack0
    ldy #0
@byte:
    lda SpcDriver,y
    sta APUIO1
    tya
    sta APUIO0
@ackb:
    cmp APUIO0
    bne @ackb
    iny
    cpy #(SpcDriverEnd-SpcDriver)
    bne @byte
    ; execute at $0200
    ldx #$0200
    stx APUIO2
    stz APUIO1
    tya
    clc
    adc #2
    sta APUIO0
@ackx:
    cmp APUIO0
    bne @ackx
    A16
    lda #1
    sta apu_ok
    stz sfx_last
    rts

PlaySfx:                    ; A = sfx id; highest-priority request in a frame wins
    cmp sfx_req
    bcc @no
    sta sfx_req
@no:rts

SfxFlush:
    lda sfx_req
    beq @none
    ldx apu_ok
    beq @clr
    ; port1 = id, port0 = toggle counter
    A8
    sta APUIO1
    inc sfx_last
    lda sfx_last
    sta APUIO0
    A16
@clr:
    stz sfx_req
@none:
    rts

; ================================================================ TITLE
SetupTitle:
    lda #ST_TITLE
    sta state
    stz brightness
    lda #$14
    sta screen_tm
    jsr ClearBG3
    ; big logo rows 5-6, centred (20 tiles wide -> col 6)
    ldx #0
@t: lda TitleMap,x
    and #$00FF
    beq @sp
    ora #((1 << 10) | $2000)
@sp:
    pha
    txa
    asl
    tay
    pla
    sta BG3_BUF + (5*32+6)*2,y
    inx
    cpx #20
    bne @t
    ldx #0
@b: lda TitleMap+20,x
    and #$00FF
    beq @sp2
    ora #((1 << 10) | $2000)
@sp2:
    pha
    txa
    asl
    tay
    pla
    sta BG3_BUF + (6*32+6)*2,y
    inx
    cpx #20
    bne @b
    PRINTS 9, 6, 6, "A GARDEN SURVIVAL ROGUELITE"
    PRINTS 11, 4, 0, "SURVIVE 15 WAVES OF PESTS,"
    PRINTS 12, 4, 0, "GRAB STARCH, GROW STRONGER."
    PRINTS 19, 10, 1, "PRESS START"
    PRINTS 25, 5, 4, "HOMEBREW 2026  -  FREEWARE"
    rts

StTitle:
    inc title_t
    jsr OamBegin
    ; bouncing hero
    lda #120
    sta o_x
    lda frame
    lsr
    lsr
    lsr
    and #$0007
    tax
    lda BobTbl,x
    and #$00FF
    clc
    adc #112
    sta o_y
    lda frame
    and #$0010
    lsr
    lsr
    lsr
    sta o_ta
    lda #$3000
    ora o_ta
    sta o_ta
    jsr OamPut16
    ; marching pests
    lda frame
    and #$00FF
    sta o_x
    lda #170
    sta o_y
    lda frame
    and #$0008
    lsr
    lsr
    clc
    adc #$3204
    sta o_ta
    jsr OamPut16
    lda frame
    clc
    adc #80
    and #$00FF
    sta o_x
    lda frame
    and #$0008
    lsr
    lsr
    clc
    adc #$3208
    sta o_ta
    jsr OamPut16
    lda frame
    clc
    adc #170
    and #$00FF
    sta o_x
    lda frame
    and #$0008
    lsr
    lsr
    clc
    adc #$320C
    sta o_ta
    jsr OamPut16
    jsr OamEnd
    lda joy_new
    and #(BTN_START|BTN_A)
    beq @r
    lda frame
    eor rng
    ora #1
    sta rng
    lda #SFX_MENU
    jsr PlaySfx
    stz menu_cur
    jmp SetupChar
@r: rts

BobTbl: .byte 0,1,2,3,3,2,1,0

; ================================================================ CHARACTER SELECT
SetupChar:
    lda #ST_CHAR
    sta state
    stz brightness
    lda #$14
    sta screen_tm
DrawChar:
    jsr ClearBG3
    PRINTS 2, 8, 1, "CHOOSE YOUR SPUD"
    ; names
    lda #0
    sta tmp0
@n: lda tmp0
    asl
    tay
    ldx #(4 << 10) | $2000
    lda tmp0
    cmp menu_cur
    bne @g
    ldx #(1 << 10) | $2000
@g: stx txt_attr
    lda CharNameCol,y
    clc
    adc #(10*32)
    tax
    lda CharNames,y
    jsr PrintPtr
    inc tmp0
    lda tmp0
    cmp #3
    bne @n
    lda menu_cur
    asl
    tay
    sty tmp1
    lda #((3 << 10) | $2000)
    sta txt_attr
    ldx #(13*32+3)
    lda CharTrait1,y
    jsr PrintPtr
    ldy tmp1
    ldx #(14*32+3)
    lda CharTrait2,y
    jsr PrintPtr
    PRINTS 16, 3, 1, "STARTS WITH:"
    lda #((0 << 10) | $2000)
    sta txt_attr
    ldy tmp1
    lda CharWeapon,y
    asl
    tay
    lda WpnNames,y
    ldx #(16*32+16)
    jsr PrintPtr
    ; stats preview
    lda menu_cur
    asl
    asl
    asl
    asl
    sta tmp2                    ; char*16 offset into CharStats
    PRINTS 18, 3, 4, "MAX HP"
    ldy tmp2
    lda CharStats,y
    PRINTN 18, 10, 3, 0
    PRINTS 18, 16, 4, "SPEED"
    ldy tmp1
    lda CharSpeed,y
    ldx #10
    jsr UDiv
    PRINTN 18, 24, 3, 0
    PRINTS 19, 3, 4, "ARMOR"
    ldy tmp2
    lda CharStats+8,y
    PRINTN 19, 10, 3, 0
    PRINTS 19, 16, 4, "HASTE"
    ldy tmp2
    lda CharStats+4,y
    PRINTN 19, 24, 3, 0
    PRINTS 20, 3, 4, "REGEN"
    ldy tmp2
    lda CharStats+10,y
    PRINTN 20, 10, 3, 0
    PRINTS 20, 16, 4, "DASH CD"
    ldy tmp1
    lda CharDash,y
    PRINTN 20, 24, 3, 0
    PRINTS 23, 3, 5, "D-PAD: CHOOSE   A: PLANT IT"
    PRINTS 25, 3, 4, "B DURING PLAY = PEEL DASH"
    rts

StChar:
    jsr OamBegin
    lda #0
    sta tmp0
@s: lda tmp0
    asl
    tay
    lda CharSprX,y
    sta o_x
    lda #56
    sta o_y
    lda tmp0
    cmp menu_cur
    bne @still
    lda frame
    lsr
    lsr
    lsr
    and #$0007
    tax
    lda BobTbl,x
    and #$00FF
    eor #$FFFF
    sec
    adc #56
    sta o_y
@still:
    lda CharAttr,y
    ora #$3000
    sta o_ta
    jsr OamPut16
    inc tmp0
    lda tmp0
    cmp #3
    bne @s
    jsr OamEnd
    lda joy_new
    and #BTN_RIGHT
    beq @nr
    lda menu_cur
    inc
    cmp #3
    bcc @r1
    lda #0
@r1:sta menu_cur
    lda #SFX_MENU
    jsr PlaySfx
    jmp DrawChar
@nr:
    lda joy_new
    and #BTN_LEFT
    beq @nl
    lda menu_cur
    dec
    bpl @l1
    lda #2
@l1:sta menu_cur
    lda #SFX_MENU
    jsr PlaySfx
    jmp DrawChar
@nl:
    lda joy_new
    and #(BTN_A|BTN_START)
    beq @x
    lda #SFX_LEVEL
    jsr PlaySfx
    jmp NewGame
@x: rts

CharSprX:   .word 28, 108, 180
CharNameCol:.word 3, 13, 22

; ================================================================ NEW GAME / WAVES
NewGame:
    lda menu_cur
    sta char_id
    asl
    tay
    lda CharAttr,y
    sta char_attr
    lda CharSpeed,y
    sta base_speed
    lda CharDash,y
    sta dash_cd_base
    lda CharWeapon,y
    sta w_id
    lda #1
    sta w_tier
    lda #$FFFF
    sta w_id+2
    sta w_id+4
    sta w_id+6
    lda char_id
    asl
    asl
    asl
    asl
    tay
    ldx #0
@cs:lda CharStats,y
    sta stats,x
    iny
    iny
    inx
    inx
    cpx #16
    bne @cs
    lda #10
    sta starch
    stz xp
    stz level
    stz pending
    stz kills
    lda #10
    sta xp_need
    lda #1
    sta wave
    ldx #0
@ol:stz off_lock,x
    stz off_sold,x
    inx
    inx
    cpx #8
    bne @ol
    jmp StartWave

ComputeDerived:
    ; move speed
    lda STAT_SPD
    asl
    asl
    asl
    sta tmp0
    asl
    clc
    adc tmp0                    ; *24
    clc
    adc base_speed
    cmp #96
    bpl @s1
    lda #96
@s1:sta move_speed
    ; regen interval = 360 / regen
    lda STAT_REGEN
    beq @nr
    bmi @nr
    cmp #200
    bcc @rg
    lda #200
@rg:tax
    lda #360
    jsr UDiv
    cmp #20
    bcs @r2
    lda #20
@r2:sta regen_int
    bra @reach
@nr:lda #0
    sta regen_int
@reach:
    lda STAT_REACH
    bpl @rp
    lda #0
@rp:cmp #10
    bcc @rc
    lda #10
@rc:sta tmp0
    asl
    clc
    adc tmp0
    asl
    asl                         ; *12
    clc
    adc #28
    sta reach_px
    rts

StartWave:
    lda #ST_PLAY
    sta state
    stz brightness
    lda #$15
    sta screen_tm
    stz paused
    stz dead_timer
    jsr ClearEntities
    jsr ComputeDerived
    lda STAT_HP
    sta hp
    lda #(116*256)
    sta px
    lda #(110*256)
    sta py
    lda #124
    sta pcx
    lda #118
    sta pcy
    lda #1
    sta face_x
    stz face_y
    stz face_left
    stz inv_timer
    stz dash_timer
    stz dash_cd
    stz regen_timer
    lda #30
    sta w_cd
    sta w_cd+2
    sta w_cd+4
    sta w_cd+6
    ; wave length = min(20 + 2*wave, 45)
    lda wave
    asl
    clc
    adc #20
    cmp #45
    bcc @wl
    lda #45
@wl:sta wave_sec
    lda #60
    sta wave_frm
    lda #40
    sta spawn_timer
    lda #150
    sta intro_timer
    ; weather (no weather on wave 1 and boss waves)
    stz weather
    lda wave
    cmp #2
    bcc @wd
    jsr IsBossWave
    bcs @wd
    lda #10
    jsr RandN
    cmp #4
    bcc @wd
    sec
    sbc #4
    lsr
    inc
    sta weather                 ; 1 rain, 2 heat, 3 bumper
@wd:
    stz weather_haste
    lda weather
    cmp #2
    bne @nh
    lda #25
    sta weather_haste
@nh:
    jsr IsBossWave
    bcc @nb
    jsr FindFreeEnemy
    lda #3
    jsr SpawnEnemyType
@nb:
    jsr DrawPlayScreen
    rts

IsBossWave:                 ; carry set if wave is 5,10,15
    lda wave
    cmp #5
    beq @y
    cmp #10
    beq @y
    cmp #15
    beq @y
    clc
    rts
@y: sec
    rts

ClearEntities:
    ldx #0
    lda #$FFFF
@e: sta e_type,x
    inx
    inx
    cpx #MAXE*2
    bne @e
    ldx #0
@b: stz b_life,x
    inx
    inx
    cpx #MAXB*2
    bne @b
    ldx #0
@p: stz p_type,x
    inx
    inx
    cpx #MAXP*2
    bne @p
    rts

DrawPlayScreen:
    jsr ClearBG3
    PRINTS 1, 1, 0, "HP"
    PRINTS 1, 7, 0, "/"
    PRINTS 1, 12, 0, "WAVE"
    PRINTS 1, 20, 0, "T"
    PRINTS 1, 26, 7, "@"
    PRINTS 2, 1, 0, "LV"
    ; intro banner
    PRINTS 12, 12, 1, "WAVE"
    lda wave
    PRINTN 12, 17, 2, 1
    jsr IsBossWave
    bcc @nb
    PRINTS 14, 7, 2, "THE BEETLE KING RISES"
    bra @w
@nb:
    lda weather
    asl
    tay
    lda WeatherLong,y
    beq @w
    pha
    lda #((5 << 10) | $2000)
    sta txt_attr
    pla
    ldx #(14*32+5)
    jsr PrintPtr
@w: lda weather
    asl
    tay
    lda WeatherShort,y
    beq @x
    pha
    lda #((5 << 10) | $2000)
    sta txt_attr
    pla
    ldx #(2*32+26)
    jsr PrintPtr
@x: rts

; ================================================================ PLAY STATE
StPlay:
    lda dead_timer
    beq @alive
    dec dead_timer
    bne @dying
    jmp SetupOver
@dying:
    jsr BuildPlayOam
    rts
@alive:
    lda joy_new
    and #BTN_START
    beq @np
    lda paused
    eor #1
    sta paused
    lda #SFX_MENU
    jsr PlaySfx
    lda paused
    beq @unp
    PRINTS 13, 12, 1, "PAUSED"
    rts
@unp:
    ldx #13
    jsr ClearRow
    rts
@np:
    lda paused
    beq @run
    rts
@run:
    lda intro_timer
    beq @ni
    dec intro_timer
    bne @ni
    ldx #12
    jsr ClearRow
    ldx #14
    jsr ClearRow
@ni:
    jsr UpdatePlayer
    jsr UpdateEnemies
    jsr UpdateWeapons
    jsr UpdateBullets
    jsr UpdatePickups
    jsr UpdateSpawner
    jsr UpdateRegen
    lda hit_sfx_cd
    beq @hs
    dec hit_sfx_cd
@hs:
    ; death?
    lda hp
    beq @die
    bmi @die
    ; wave clock
    dec wave_frm
    bne @clk
    lda #60
    sta wave_frm
    dec wave_sec
    bne @clk
    jmp EndWave
@clk:
    jsr DrawHUD
    jsr BuildPlayOam
    rts
@die:
    stz hp
    lda #100
    sta dead_timer
    lda #SFX_DIE
    jsr PlaySfx
    jsr DrawHUD
    PRINTS 13, 8, 2, "YOU GOT MASHED!"
    jsr BuildPlayOam
    rts

; ---------------------------------------------------------------- player
UpdatePlayer:
    lda inv_timer
    beq @i
    dec inv_timer
@i: lda dash_cd
    beq @d
    dec dash_cd
@d: stz tmp0
    stz tmp1
    lda joy
    bit #BTN_RIGHT
    beq @nr
    ldx #1
    stx tmp0
@nr:bit #BTN_LEFT
    beq @nl
    ldx #$FFFF
    stx tmp0
@nl:bit #BTN_UP
    beq @nu
    ldx #$FFFF
    stx tmp1
@nu:bit #BTN_DOWN
    beq @nd
    ldx #1
    stx tmp1
@nd:
    lda tmp0
    ora tmp1
    beq @still
    lda tmp0
    sta face_x
    beq @fx
    and #$8000
    sta face_left
@fx:lda tmp1
    sta face_y
    lda #1
    sta moving
    inc anim
    bra @dash
@still:
    stz moving
@dash:
    lda joy_new
    and #(BTN_B|BTN_X)
    beq @nodash
    lda dash_cd
    bne @nodash
    lda #12
    sta dash_timer
    lda dash_cd_base
    sta dash_cd
    lda face_x
    sta dash_dx
    lda face_y
    sta dash_dy
    lda #SFX_DASH
    jsr PlaySfx
@nodash:
    lda dash_timer
    beq @normal
    dec dash_timer
    lda dash_dx
    sta tmp0
    lda dash_dy
    sta tmp1
    lda #900
    sta tmp2
    bra @move
@normal:
    lda move_speed
    sta tmp2
@move:
    lda tmp0
    beq @nod
    lda tmp1
    beq @nod
    lda tmp2
    lsr
    lsr
    sta tmp3
    lda tmp2
    sec
    sbc tmp3
    sta tmp2
@nod:
    lda tmp0
    beq @noX
    bmi @left
    lda px
    clc
    adc tmp2
    cmp #(232*256)
    bcc @sx
    lda #(232*256)
    bra @sx
@left:
    lda px
    sec
    sbc tmp2
    bcc @cl
    cmp #(8*256)
    bcs @sx
@cl:lda #(8*256)
@sx:sta px
@noX:
    lda tmp1
    beq @noY
    bmi @up
    lda py
    clc
    adc tmp2
    cmp #(200*256)
    bcc @sy
    lda #(200*256)
    bra @sy
@up:
    lda py
    sec
    sbc tmp2
    bcc @cu
    cmp #(32*256)
    bcs @sy
@cu:lda #(32*256)
@sy:sta py
@noY:
    lda px
    xba
    and #$00FF
    clc
    adc #8
    sta pcx
    lda py
    xba
    and #$00FF
    clc
    adc #8
    sta pcy
    rts

UpdateRegen:
    lda regen_int
    beq @x
    inc regen_timer
    lda regen_timer
    cmp regen_int
    bcc @x
    stz regen_timer
    lda hp
    cmp STAT_HP
    bpl @x
    inc hp
@x: rts

; X = enemy index that touched the player
PlayerHurt:
    lda inv_timer
    ora dash_timer
    bne @x
    lda e_type,x
    asl
    tay
    lda wave
    ldx #3
    jsr UDiv
    clc
    adc EtDmg,y
    sec
    sbc STAT_ARM
    bmi @one
    bne @ok
@one:
    lda #1
@ok:sta tmp9
    lda hp
    sec
    sbc tmp9
    sta hp
    lda #45
    sta inv_timer
    lda #SFX_HURT
    jsr PlaySfx
@x: rts

; ---------------------------------------------------------------- enemies
FindFreeEnemy:              ; -> X slot, carry clear; carry set if none
    ldx #0
@l: lda e_type,x
    bmi @f
    inx
    inx
    cpx #MAXE*2
    bcc @l
    sec
    rts
@f: clc
    rts

; A = type, X = slot (from FindFreeEnemy; ignored if carry set by caller)
SpawnEnemyType:
    sta e_type,x
    asl
    tay
    lda EtHs,y
    sta e_hs,x
    ; hp = base + (wave-1)*grow/2
    lda wave
    dec
    sta tmp0
    lda EtGrow,y
    xba
    ora tmp0
    jsr UMul
    lsr
    clc
    adc EtHpBase,y
    sta e_hp,x
    lda #45
    sta e_spawn,x
    stz e_flash,x
    lda #100
    jsr RandN
    sta e_timer,x
    lda #6
    sta tmp8
@try:
    lda e_hs,x
    cmp #16
    beq @bp
    lda #200
    jsr RandN
    clc
    adc #16
    sta tmp1
    lda #150
    jsr RandN
    clc
    adc #40
    sta tmp2
    bra @chk
@bp:lda #150
    jsr RandN
    clc
    adc #40
    sta tmp1
    lda #100
    jsr RandN
    clc
    adc #40
    sta tmp2
@chk:
    lda tmp1
    clc
    adc e_hs,x
    sec
    sbc pcx
    jsr Abs
    sta tmp3
    lda tmp2
    clc
    adc e_hs,x
    sec
    sbc pcy
    jsr Abs
    clc
    adc tmp3
    cmp #72
    bcs @ok
    dec tmp8
    bne @try
@ok:
    lda tmp1
    xba
    sta e_x,x
    lda tmp1
    clc
    adc e_hs,x
    sta e_cx,x
    lda tmp2
    xba
    sta e_y,x
    lda tmp2
    clc
    adc e_hs,x
    sta e_cy,x
    rts

ChooseType:                 ; -> A
    lda #100
    jsr RandN
    sta tmp0
    lda wave
    cmp #3
    bcs @w3
    lda tmp0
    cmp #78
    bcc @grub
    bra @fly
@w3:cmp #6
    bcs @w6
    lda tmp0
    cmp #50
    bcc @grub
    cmp #80
    bcc @fly
    bra @mole
@w6:lda tmp0
    cmp #34
    bcc @grub
    cmp #58
    bcc @fly
    cmp #78
    bcc @mole
    lda #4
    rts
@grub:
    lda #0
    rts
@fly:
    lda #1
    rts
@mole:
    lda #2
    rts

UpdateSpawner:
    lda intro_timer
    cmp #90
    bcs @x
    dec spawn_timer
    bne @x
    lda wave
    asl
    clc
    adc wave
    sta tmp0
    lda #54
    sec
    sbc tmp0
    cmp #14
    bpl @iv
    lda #14
@iv:sta spawn_timer
    ; group size 1 + wave/4
    lda wave
    lsr
    lsr
    inc
    sta drop_cnt
@g: jsr FindFreeEnemy
    bcs @x
    stx tmp7
    jsr ChooseType
    ldx tmp7
    jsr SpawnEnemyType
    dec drop_cnt
    bne @g
@x: rts

UpdateEnemies:
    lda #$FFFF
    sta near_idx
    lda #$7FFF
    sta near_dist
    ldx #0
@lp:
    lda e_type,x
    bpl @act
    jmp @next
@act:
    lda e_flash,x
    beq @nf
    dec
    sta e_flash,x
@nf:
    lda e_spawn,x
    beq @live
    dec
    sta e_spawn,x
    jmp @next
@live:
    lda pcx
    sec
    sbc e_cx,x
    sta tmp0
    jsr Abs
    sta tmp3
    lda pcy
    sec
    sbc e_cy,x
    sta tmp1
    jsr Abs
    sta tmp4
    clc
    adc tmp3
    cmp near_dist
    bcs @nn
    sta near_dist
    stx near_idx
@nn:
    ; contact test
    lda e_hs,x
    clc
    adc #5
    sta tmp6
    lda tmp3
    cmp tmp6
    bcs @nc
    lda tmp4
    cmp tmp6
    bcs @nc
    stx tmp7
    jsr PlayerHurt
    ldx tmp7
@nc:
    ; speed
    lda e_type,x
    asl
    tay
    lda EtSpeed,y
    sta tmp2
    lda e_type,x
    cmp #4
    bne @nch
    lda e_timer,x
    inc
    cmp #150
    bcc @ct
    lda #0
@ct:sta e_timer,x
    cmp #110
    bcc @slowc
    lda tmp2
    asl
    asl
    sta tmp2
    bra @nch
@slowc:
    lda tmp2
    lsr
    sta tmp2
@nch:
    lda weather
    cmp #1
    bne @nrain
    lda tmp2
    lsr
    lsr
    sta tmp5
    lda tmp2
    sec
    sbc tmp5
    sta tmp2
@nrain:
    ; diagonal factor
    lda tmp3
    cmp #2
    bcc @nd
    lda tmp4
    cmp #2
    bcc @nd
    lda tmp2
    lsr
    lsr
    sta tmp5
    lda tmp2
    sec
    sbc tmp5
    sta tmp2
@nd:
    lda tmp3
    cmp #2
    bcc @nx
    lda tmp0
    bmi @mxl
    lda e_x,x
    clc
    adc tmp2
    sta e_x,x
    bra @nx
@mxl:
    lda e_x,x
    sec
    sbc tmp2
    sta e_x,x
@nx:
    lda tmp4
    cmp #2
    bcc @ny
    lda tmp1
    bmi @myu
    lda e_y,x
    clc
    adc tmp2
    sta e_y,x
    bra @ny
@myu:
    lda e_y,x
    sec
    sbc tmp2
    sta e_y,x
@ny:
    ; clamp
    lda e_type,x
    asl
    tay
    lda e_x,x
    xba
    and #$00FF
    cmp #8
    bcs @c1
    lda #8
@c1:cmp EtXMax,y
    bcc @c2
    lda EtXMax,y
@c2:sta tmp5
    xba
    sta e_x,x
    lda tmp5
    clc
    adc e_hs,x
    sta e_cx,x
    lda e_y,x
    xba
    and #$00FF
    cmp #32
    bcs @c3
    lda #32
@c3:cmp EtYMax,y
    bcc @c4
    lda EtYMax,y
@c4:sta tmp5
    xba
    sta e_y,x
    lda tmp5
    clc
    adc e_hs,x
    sta e_cy,x
@next:
    inx
    inx
    cpx #MAXE*2
    bcs @done
    jmp @lp
@done:
    rts

; Y = enemy index
KillEnemy:
    phx
    phy
    inc kills
    lda e_type,y
    cmp #3
    bne @nb
    lda #SFX_BOOM
    jsr PlaySfx
@nb:
    lda e_type,y
    asl
    tax
    lda EtDrop,x
    sta drop_cnt
    lda weather
    cmp #3
    bne @nbump
    inc drop_cnt
@nbump:
    lda e_cx,y
    sec
    sbc #4
    sta pk_x
    lda e_cy,y
    sec
    sbc #4
    sta pk_y
    lda #$FFFF
    sta e_type,y
@drop:
    lda #1
    sta pk_type
    jsr SpawnPickup
    dec drop_cnt
    bne @drop
    lda #100
    jsr RandN
    cmp #4
    bcs @ns
    lda #2
    sta pk_type
    jsr SpawnPickup
@ns:
    ply
    plx
    rts

; ---------------------------------------------------------------- pickups
SpawnPickup:                ; pk_type, pk_x, pk_y (pixels) + jitter
    lda #13
    jsr RandN
    sec
    sbc #6
    clc
    adc pk_x
    cmp #8
    bpl @a
    lda #8
@a: cmp #240
    bmi @b
    lda #240
@b: sta tmp5
    lda #13
    jsr RandN
    sec
    sbc #6
    clc
    adc pk_y
    cmp #32
    bpl @c
    lda #32
@c: cmp #208
    bmi @d
    lda #208
@d: sta tmp6
    ldx #0
@f: lda p_type,x
    beq @put
    inx
    inx
    cpx #MAXP*2
    bcc @f
    ; no room: bank it immediately
    lda pk_type
    cmp #1
    bne @x
    jsr GainStarch
@x: rts
@put:
    lda pk_type
    sta p_type,x
    lda tmp5
    xba
    sta p_x,x
    lda tmp6
    xba
    sta p_y,x
    rts

UpdatePickups:
    ldx #0
@lp:
    lda p_type,x
    bne @act
    jmp @next
@act:
    lda p_x,x
    xba
    and #$00FF
    clc
    adc #4
    sec
    sbc pcx
    sta tmp0
    jsr Abs
    sta tmp2
    lda p_y,x
    xba
    and #$00FF
    clc
    adc #4
    sec
    sbc pcy
    sta tmp1
    jsr Abs
    sta tmp3
    lda tmp2
    cmp #10
    bcs @far
    lda tmp3
    cmp #10
    bcs @far
    stx tmp7
    jsr CollectPickup
    ldx tmp7
    stz p_type,x
    bra @next
@far:
    lda tmp2
    cmp reach_px
    bcs @next
    lda tmp3
    cmp reach_px
    bcs @next
    lda tmp2
    cmp #3
    bcc @py
    lda tmp0
    bmi @ax
    lda p_x,x
    sec
    sbc #$0300
    sta p_x,x
    bra @py
@ax:lda p_x,x
    clc
    adc #$0300
    sta p_x,x
@py:lda tmp3
    cmp #3
    bcc @next
    lda tmp1
    bmi @ay
    lda p_y,x
    sec
    sbc #$0300
    sta p_y,x
    bra @next
@ay:lda p_y,x
    clc
    adc #$0300
    sta p_y,x
@next:
    inx
    inx
    cpx #MAXP*2
    bcs @done
    jmp @lp
@done:
    rts

CollectPickup:              ; X = pickup slot
    lda p_type,x
    cmp #2
    beq @heal
    lda #SFX_PICK
    jsr PlaySfx
    jmp GainStarch
@heal:
    lda #SFX_LEVEL
    jsr PlaySfx
    lda hp
    clc
    adc #3
    cmp STAT_HP
    bmi @h
    lda STAT_HP
@h: sta hp
    rts

GainStarch:
    lda starch
    cmp #9999
    bcs @c
    inc starch
@c: inc xp
    lda xp
    cmp xp_need
    bcc @x
    sec
    sbc xp_need
    sta xp
    inc level
    inc pending
    lda level
    asl
    asl
    clc
    adc level
    clc
    adc #8
    cmp #250
    bcc @n
    lda #250
@n: sta xp_need
    lda #SFX_LEVEL
    jsr PlaySfx
@x: rts

; ---------------------------------------------------------------- weapons
WpnIndex:                   ; X = slot*2 -> Y = id*3 + tier-1
    lda w_id,x
    asl
    clc
    adc w_id,x
    clc
    adc w_tier,x
    dec
    tay
    rts

UpdateWeapons:
    ldx #0
@lp:
    lda w_id,x
    bmi @next
    lda w_cd,x
    beq @ready
    dec
    sta w_cd,x
    bra @next
@ready:
    lda w_id,x
    cmp #3
    beq @fire
    lda near_idx
    bmi @next
    lda w_id,x
    cmp #4
    bne @fire
    lda near_dist
    cmp #100
    bcs @next
@fire:
    stx cur_slot
    jsr FireWeapon
    ldx cur_slot
    jsr Cooldown
    sta w_cd,x
@next:
    inx
    inx
    cpx #8
    bcc @lp
    rts

Cooldown:                   ; X = slot -> A frames
    jsr WpnIndex
    lda WpnCd,y
    and #$00FF
    sta tmp0
    lda tmp0
    xba
    ora #100
    jsr UMul                    ; cd*100
    sta tmp1
    lda STAT_HASTE
    clc
    adc weather_haste
    cmp #$FFCE                  ; -50
    bcs @okl
    bpl @okl
    lda #$FFCE
@okl:
    bmi @neg
    cmp #150
    bcc @neg
    lda #150
@neg:
    clc
    adc #100
    tax
    lda tmp1
    jsr UDiv
    ldx cur_slot
    cmp #5
    bcs @r
    lda #5
@r: rts

FireWeapon:                 ; X = slot
    lda w_id,x
    sta cur_wid
    jsr WpnIndex
    lda WpnDmg,y
    and #$00FF
    clc
    adc STAT_DMG
    bmi @d1
    bne @d2
@d1:lda #1
@d2:sta bt_dmg
    lda WpnPierce,y
    and #$00FF
    sta bt_pierce
    lda cur_wid
    asl
    tay
    lda WpnTile,y
    sta bt_tile
    lda WpnLife,y
    sta bt_life
    lda WpnSpeed,y
    sta bt_speed
    lda pcx
    sec
    sbc #4
    xba
    sta bt_x
    lda pcy
    sec
    sbc #4
    xba
    sta bt_y
    lda cur_wid
    cmp #3
    bne @aim
    jmp FireThorn
@aim:
    jsr AimNearest
    lda cur_wid
    cmp #4
    beq FireChili
    lda #SFX_SHOOT
    jsr PlaySfx
    jmp SpawnBullet

FireChili:
    jsr SpawnBullet
    lda bt_vx
    sta tmp5
    lda bt_vy
    sta tmp6
    eor #$FFFF
    inc
    jsr Asr2
    sta tmp7                    ; -vy/4
    lda tmp5
    jsr Asr2
    sta tmp8                    ; vx/4
    lda tmp5
    clc
    adc tmp7
    sta bt_vx
    lda tmp6
    clc
    adc tmp8
    sta bt_vy
    jsr SpawnBullet
    lda tmp5
    sec
    sbc tmp7
    sta bt_vx
    lda tmp6
    sec
    sbc tmp8
    sta bt_vy
    jsr SpawnBullet
    lda #SFX_SHOOT
    jsr PlaySfx
    rts

FireThorn:
    ldy #0
@l: lda ThornV,y
    sta bt_vx
    lda ThornV+2,y
    sta bt_vy
    phy
    jsr SpawnBullet
    ply
    iny
    iny
    iny
    iny
    cpy #32
    bne @l
    lda #SFX_SHOOT
    jsr PlaySfx
    rts

AimNearest:                 ; -> bt_vx, bt_vy using bt_speed (1/16 px)
    ldy near_idx
    lda e_cx,y
    sec
    sbc pcx
    sta tmp0
    jsr Abs
    sta tmp2
    lda e_cy,y
    sec
    sbc pcy
    sta tmp1
    jsr Abs
    sta tmp3
    cmp tmp2
    bcs @ybig
    lda tmp3                    ; x bigger
    lsr
    lsr
    sta tmp4
    lsr
    clc
    adc tmp4
    clc
    adc tmp2
    bra @m
@ybig:
    lda tmp2
    lsr
    lsr
    sta tmp4
    lsr
    clc
    adc tmp4
    clc
    adc tmp3
@m: sta tmp4
@sc:lda tmp4
    cmp #256
    bcc @ok
    lsr tmp4
    lsr tmp2
    lsr tmp3
    bra @sc
@ok:lda tmp4
    bne @nz
    lda #1
    sta tmp4
@nz:
    lda bt_speed
    xba
    ora tmp2
    jsr UMul
    ldx tmp4
    jsr UDiv
    asl
    asl
    asl
    asl
    ldy tmp0
    bpl @px
    eor #$FFFF
    inc
@px:sta bt_vx
    lda bt_speed
    xba
    ora tmp3
    jsr UMul
    ldx tmp4
    jsr UDiv
    asl
    asl
    asl
    asl
    ldy tmp1
    bpl @py
    eor #$FFFF
    inc
@py:sta bt_vy
    ; if both zero (enemy exactly on us) shoot right
    ora bt_vx
    bne @r
    lda #1024
    sta bt_vx
@r: rts

SpawnBullet:
    ldx #0
@f: lda b_life,x
    beq @put
    inx
    inx
    cpx #MAXB*2
    bcc @f
    rts
@put:
    lda bt_life
    sta b_life,x
    lda bt_x
    sta b_x,x
    lda bt_y
    sta b_y,x
    lda bt_vx
    sta b_vx,x
    lda bt_vy
    sta b_vy,x
    lda bt_dmg
    sta b_dmg,x
    lda bt_pierce
    sta b_pierce,x
    lda bt_tile
    sta b_tile,x
    lda #$FFFF
    sta b_last,x
    rts

UpdateBullets:
    ldx #0
@lp:
    lda b_life,x
    bne @alive
    jmp @next
@alive:
    dec
    sta b_life,x
    bne @mv
    jmp @next
@mv:
    lda b_x,x
    clc
    adc b_vx,x
    sta b_x,x
    xba
    and #$00FF
    cmp #4
    bcc @kill
    cmp #248
    bcs @kill
    clc
    adc #4
    sta tmp0
    lda b_y,x
    clc
    adc b_vy,x
    sta b_y,x
    xba
    and #$00FF
    cmp #28
    bcc @kill
    cmp #216
    bcs @kill
    clc
    adc #4
    sta tmp1
    ldy #0
@el:
    lda e_type,y
    bmi @en
    lda e_spawn,y
    bne @en
    tya
    cmp b_last,x
    beq @en
    lda e_hs,y
    clc
    adc #3
    sta tmp2
    lda e_cx,y
    sec
    sbc tmp0
    jsr Abs
    cmp tmp2
    bcs @en
    lda e_cy,y
    sec
    sbc tmp1
    jsr Abs
    cmp tmp2
    bcs @en
    jsr BulletHit
    bra @next
@en:
    iny
    iny
    cpy #MAXE*2
    bcc @el
    bra @next
@kill:
    stz b_life,x
@next:
    inx
    inx
    cpx #MAXB*2
    bcs @done
    jmp @lp
@done:
    rts

BulletHit:                  ; X = bullet, Y = enemy
    lda e_hp,y
    sec
    sbc b_dmg,x
    sta e_hp,y
    lda #6
    sta e_flash,y
    lda hit_sfx_cd
    bne @nsfx
    lda #4
    sta hit_sfx_cd
    lda #SFX_HIT
    jsr PlaySfx
@nsfx:
    lda e_type,y
    cmp #3
    beq @nokb
    lda b_vx,x
    jsr Asr2
    clc
    adc e_x,y
    sta e_x,y
    lda b_vy,x
    jsr Asr2
    clc
    adc e_y,y
    sta e_y,y
@nokb:
    lda e_hp,y
    beq @dead
    bpl @alive
@dead:
    jsr KillEnemy
@alive:
    tya
    sta b_last,x
    lda b_pierce,x
    beq @gone
    dec
    sta b_pierce,x
    rts
@gone:
    stz b_life,x
    rts

; ---------------------------------------------------------------- HUD
DrawHUD:
    ldx #((0 << 10) | $2000)
    lda hp
    asl
    clc
    adc hp
    cmp STAT_HP
    bpl @hc
    ldx #((2 << 10) | $2000)
@hc:stx txt_attr
    lda #3
    sta num_w
    lda hp
    ldx #(1*32+4)
    jsr PrintNum
    lda STAT_HP
    PRINTN 1, 8, 3, 0
    lda wave
    PRINTN 1, 17, 2, 1
    lda wave_sec
    PRINTN 1, 22, 2, 0
    lda starch
    PRINTN 1, 27, 4, 7
    lda level
    PRINTN 2, 4, 2, 3
    ; xp bar 10 cells
    lda xp
    cmp #25
    bcc @sm
    lda #25
@sm:xba
    ora #10
    jsr UMul
    ldx xp_need
    jsr UDiv
    sta tmp0
    lda xp
    cmp #25
    bcc @b0
    ; recompute precisely for big xp values
    lda xp
    ldx #10
    jsr UDiv
    xba
    ora #100
    jsr UMul
    sta tmp1
    lda xp_need
    ldx #10
    jsr UDiv
    tax
    lda tmp1
    jsr UDiv
    ldx #10
    jsr UDiv
    sta tmp0
@b0:
    ldx #((2*32+7)*2)
    ldy #0
@bar:
    lda #(('#'-32) | (3 << 10) | $2000)
    cpy tmp0
    bcc @fill
    lda #(('_'-32) | (4 << 10) | $2000)
@fill:
    sta BG3_BUF,x
    inx
    inx
    iny
    cpy #10
    bne @bar
    ; dash readiness
    lda dash_cd
    bne @dnr
    PRINTS 2, 19, 3, "DASH"
    rts
@dnr:
    PRINTS 2, 19, 4, "DASH"
    rts

; ---------------------------------------------------------------- OAM build for play
BuildPlayOam:
    jsr OamBegin
    ; player
    lda dead_timer
    bne @blink
    lda inv_timer
    beq @show
@blink:
    lda frame
    and #$0004
    bne @noplayer
@show:
    lda px
    xba
    and #$00FF
    sta o_x
    lda py
    xba
    and #$00FF
    sta o_y
    lda #0
    ldx moving
    beq @t
    lda anim
    and #$0008
    lsr
    lsr
@t: ora char_attr
    ora #$2000
    ldx face_left
    beq @nf
    ora #$4000
@nf:ldx dash_timer
    beq @nd
    and #$F1FF
    ora #$0E00
@nd:sta o_ta
    jsr OamPut16
@noplayer:
    ; enemies (16x16)
    ldx #0
@el:
    lda e_type,x
    bpl @ea
    jmp @en
@ea:
    stx tmp7
    lda e_x,x
    xba
    and #$00FF
    sta o_x
    lda e_y,x
    xba
    and #$00FF
    sta o_y
    lda e_spawn,x
    beq @live
    lda #$2220
    sta o_ta
    lda e_hs,x
    cmp #16
    bne @mnd
    lda o_x
    clc
    adc #8
    sta o_x
    lda o_y
    clc
    adc #8
    sta o_y
@mnd:
    jsr OamPut16
    ldx tmp7
    jmp @en
@live:
    lda e_type,x
    asl
    tay
    lda e_type,x
    cmp #3
    beq @boss
    lda frame
    and #$0008
    lsr
    lsr
    clc
    adc EtTile,y
    sta o_ta
    lda pcx
    cmp e_cx,x
    bcs @nfl
    lda o_ta
    ora #$4000
    sta o_ta
@nfl:
    lda e_flash,x
    beq @nfl2
    lda o_ta
    and #$F1FF
    ora #$0E00
    sta o_ta
@nfl2:
    jsr OamPut16
    ldx tmp7
    bra @en
@boss:
    lda frame
    and #$0010
    lsr
    lsr
    lsr
    lsr
    clc
    adc o_y
    sta o_y
    lda #$2622
    ldy e_flash,x
    beq @bf
    lda #$2E22
@bf:sta tmp8
    sta o_ta
    jsr OamPut16
    lda o_x
    clc
    adc #16
    sta o_x
    lda tmp8
    clc
    adc #2
    sta o_ta
    jsr OamPut16
    lda o_y
    clc
    adc #16
    sta o_y
    lda tmp8
    clc
    adc #6
    sta o_ta
    jsr OamPut16
    lda o_x
    sec
    sbc #16
    sta o_x
    lda tmp8
    clc
    adc #4
    sta o_ta
    jsr OamPut16
    ldx tmp7
@en:
    inx
    inx
    cpx #MAXE*2
    bcs @bul
    jmp @el
@bul:
    ; bullets (8x8)
    ldx #0
@bl:
    lda b_life,x
    beq @bn
    stx tmp7
    lda b_x,x
    xba
    and #$00FF
    sta o_x
    lda b_y,x
    xba
    and #$00FF
    sta o_y
    lda b_tile,x
    sta o_ta
    jsr OamPut8
    ldx tmp7
@bn:
    inx
    inx
    cpx #MAXB*2
    bne @bl
    ; pickups
    ldx #0
@pl:
    lda p_type,x
    beq @pn
    stx tmp7
    lda p_x,x
    xba
    and #$00FF
    sta o_x
    lda p_y,x
    xba
    and #$00FF
    sta o_y
    lda p_type,x
    cmp #2
    beq @sprout
    lda #$2445
    bra @pt
@sprout:
    lda #$2446
@pt:sta o_ta
    jsr OamPut8
    ldx tmp7
@pn:
    inx
    inx
    cpx #MAXP*2
    bne @pl
    jsr OamEnd
    rts

; ================================================================ END OF WAVE
EndWave:
    ; bank all pickups, clear field
    ldx #0
@p: lda p_type,x
    cmp #1
    bne @np
    stx tmp7
    jsr GainStarch
    ldx tmp7
@np:stz p_type,x
    inx
    inx
    cpx #MAXP*2
    bne @p
    lda STAT_HARV
    beq @nh
    bmi @nh
    clc
    adc starch
    sta starch
@nh:
    lda wave
    cmp #LAST_WAVE
    bcc @more
    jmp SetupWin
@more:
    lda #SFX_LEVEL
    jsr PlaySfx
    lda pending
    beq @shop
    jmp SetupLevel
@shop:
    jmp SetupShop

; ================================================================ LEVEL UP
SetupLevel:
    lda #ST_LEVEL
    sta state
    stz brightness
    lda #$14
    sta screen_tm
    stz menu_cur
    jsr RollUpgrades
    jsr DrawLevel
    jsr OamBegin
    jsr OamEnd
    rts

RollUpgrades:
    lda #8
    jsr RandN
    sta upg
@b: lda #8
    jsr RandN
    cmp upg
    beq @b
    sta upg+2
@c: lda #8
    jsr RandN
    cmp upg
    beq @c
    cmp upg+2
    beq @c
    sta upg+4
    rts

DrawLevel:
    jsr ClearBG3
    PRINTS 3, 11, 1, "LEVEL UP!"
    PRINTS 5, 7, 0, "CHOOSE A NEW GROWTH"
    lda #0
    sta tmp0
@l: lda tmp0
    asl
    tay
    lda upg,y
    asl
    sta tmp1
    ; row = 9 + i*4
    lda tmp0
    asl
    asl
    clc
    adc #9
    asl
    asl
    asl
    asl
    asl
    sta tmp2
    ldx #((4 << 10) | $2000)
    lda tmp0
    cmp menu_cur
    bne @ns
    ldx #((1 << 10) | $2000)
@ns:stx txt_attr
    lda tmp2
    clc
    adc #5
    tax
    ldy tmp1
    lda UpgNames,y
    jsr PrintPtr
    lda #((3 << 10) | $2000)
    sta txt_attr
    lda tmp2
    clc
    adc #(32+7)
    tax
    ldy tmp1
    lda UpgDesc,y
    jsr PrintPtr
    inc tmp0
    lda tmp0
    cmp #3
    bne @l
    ; cursor
    lda #((1 << 10) | $2000)
    sta txt_attr
    lda menu_cur
    asl
    asl
    clc
    adc #9
    asl
    asl
    asl
    asl
    asl
    clc
    adc #3
    tax
    lda #'>'
    jsr PutChar
    PRINTS 23, 7, 4, "LEVEL UPS LEFT:"
    lda pending
    PRINTN 23, 23, 2, 1
    PRINTS 25, 7, 4, "NOW LEVEL"
    lda level
    PRINTN 25, 17, 2, 0
    rts

StLevel:
    lda joy_new
    and #BTN_DOWN
    beq @nd
    lda menu_cur
    inc
    cmp #3
    bcc @d
    lda #0
@d: sta menu_cur
    lda #SFX_MENU
    jsr PlaySfx
    jmp DrawLevel
@nd:lda joy_new
    and #BTN_UP
    beq @nu
    lda menu_cur
    dec
    bpl @u
    lda #2
@u: sta menu_cur
    lda #SFX_MENU
    jsr PlaySfx
    jmp DrawLevel
@nu:lda joy_new
    and #(BTN_A|BTN_START)
    beq @x
    lda menu_cur
    asl
    tay
    lda upg,y
    asl
    tax
    lda UpgVal,x
    clc
    adc stats,x
    sta stats,x
    lda #SFX_BUY
    jsr PlaySfx
    dec pending
    beq @shop
    stz menu_cur
    jsr RollUpgrades
    jmp DrawLevel
@shop:
    jmp SetupShop
@x: rts

; ================================================================ SHOP
SetupShop:
    lda #ST_SHOP
    sta state
    stz brightness
    lda #$14
    sta screen_tm
    stz menu_cur
    stz shop_msg
    ; root cellar interest: 10% of starch, max 10
    lda starch
    jsr Div10
    cmp #10
    bcc @i
    lda #10
@i: sta interest
    clc
    adc starch
    sta starch
    ; reroll prices
    lda wave
    lsr
    inc
    sta reroll_cost
    lda wave
    lsr
    lsr
    inc
    sta reroll_inc
    jsr RollOffers
    jsr OamBegin
    jsr OamEnd
    jmp DrawShop

RollTier:                   ; -> A tier 1..3
    lda #100
    jsr RandN
    sta tmp3
    stz tmp4                    ; t3 chance
    lda wave
    cmp #8
    bcc @n3
    sec
    sbc #7
    sta tmp4
    asl
    clc
    adc tmp4
    sta tmp4
@n3:lda tmp3
    cmp tmp4
    bcs @t2
    lda #3
    rts
@t2:lda wave
    cmp #3
    bcc @one
    sec
    sbc #2
    sta tmp5
    asl
    asl
    asl
    sec
    sbc tmp5                    ; *7
    cmp #55
    bcc @c
    lda #55
@c: clc
    adc tmp4
    sta tmp5
    lda tmp3
    cmp tmp5
    bcs @one
    lda #2
    rts
@one:
    lda #1
    rts

CalcPrice:                  ; A = base -> A = base + wave + base*wave/10
    sta tmp6
    lda wave
    xba
    ora tmp6
    jsr UMul
    jsr Div10
    clc
    adc tmp6
    clc
    adc wave
    rts

RollOffers:
    ldx #0
@l: lda off_lock,x
    beq @roll
    lda off_sold,x
    beq @nx
@roll:
    stz off_lock,x
    stz off_sold,x
    stx tmp9
    ; weapon chance
    lda wave
    cmp #5
    bcs @rnd
    cpx #0
    beq @wpn
    lda wave
    cmp #3
    bcs @rnd
    cpx #2
    beq @wpn
@rnd:
    lda #100
    jsr RandN
    cmp #35
    bcc @wpn
    ; item
    ldx tmp9
    stz off_kind,x
    lda #NUM_ITEMS
    jsr RandN
    ldx tmp9
    sta off_id,x
    lda #1
    sta off_tier,x
    lda off_id,x
    asl
    tay
    lda ItemPrice,y
    jsr CalcPrice
    ldx tmp9
    sta off_price,x
    bra @nx
@wpn:
    ldx tmp9
    lda #1
    sta off_kind,x
    lda #NUM_WPN
    jsr RandN
    ldx tmp9
    sta off_id,x
    jsr RollTier
    ldx tmp9
    sta off_tier,x
    lda off_id,x
    asl
    tay
    lda WpnPrice,y
    ldy off_tier,x
@tl:cpy #1
    beq @tp
    asl
    dey
    bra @tl
@tp:jsr CalcPrice
    ldx tmp9
    sta off_price,x
@nx:
    ldx tmp9
    inx
    inx
    stx tmp9
    cpx #8
    jcc @l
    rts

DrawShop:
    jsr ClearBG3
    PRINTS 1, 2, 1, "GARDEN SHOP"
    PRINTS 1, 18, 4, "AFTER WAVE"
    lda wave
    PRINTN 1, 29, 2, 0
    PRINTS 2, 2, 7, "STARCH @"
    lda starch
    PRINTN 2, 10, 4, 7
    lda interest
    beq @noi
    PRINTS 2, 16, 3, "ROOT CELLAR +"
    lda interest
    PRINTN 2, 29, 2, 3
@noi:
    ; offers
    lda #0
    sta tmp0
@ol:
    lda tmp0
    clc
    adc #4
    asl
    asl
    asl
    asl
    asl
    sta tmp2                    ; row base pos
    ldx tmp0
    txa
    asl
    tax
    stx tmp1
    lda off_sold,x
    beq @nsold
    lda #((4 << 10) | $2000)
    sta txt_attr
    lda #.loword(StrSold)
    ldx tmp2
    inx
    inx
    inx
    jsr PrintPtr
    jmp @onext
@nsold:
    lda off_kind,x
    beq @item
    ; weapon name, tier coloured
    lda off_tier,x
    asl
    tay
    lda TierAttr,y
    sta txt_attr
    lda off_id,x
    asl
    tay
    lda WpnNames,y
    ldx tmp2
    inx
    inx
    inx
    jsr PrintPtr
    lda tmp2
    clc
    adc #17
    tax
    lda #'T'
    jsr PutChar
    ldx tmp1
    lda off_tier,x
    clc
    adc #'0'
    pha
    lda tmp2
    clc
    adc #18
    tax
    pla
    jsr PutChar
    bra @price
@item:
    lda #((0 << 10) | $2000)
    sta txt_attr
    lda off_id,x
    asl
    tay
    lda ItemNames,y
    ldx tmp2
    inx
    inx
    inx
    jsr PrintPtr
@price:
    ldx tmp1
    lda #((7 << 10) | $2000)
    sta txt_attr
    lda off_price,x
    cmp starch
    bcc @aff
    beq @aff
    lda #((2 << 10) | $2000)
    sta txt_attr
@aff:
    lda #3
    sta num_w
    ldx tmp1
    lda off_price,x
    pha
    lda tmp2
    clc
    adc #21
    tax
    pla
    jsr PrintNum
    ldx tmp1
    lda off_lock,x
    beq @onext
    lda #((5 << 10) | $2000)
    sta txt_attr
    lda #.loword(StrLock)
    pha
    lda tmp2
    clc
    adc #26
    tax
    pla
    jsr PrintPtr
@onext:
    inc tmp0
    lda tmp0
    cmp #4
    jcc @ol
    PRINTS 9, 3, 0, "REROLL"
    lda #((7 << 10) | $2000)
    ldx reroll_cost
    cpx starch
    bcc @ra
    beq @ra
    lda #((2 << 10) | $2000)
@ra:sta txt_attr
    lda #3
    sta num_w
    lda reroll_cost
    ldx #(9*32+21)
    jsr PrintNum
    PRINTS 10, 3, 3, "NEXT WAVE"
    lda wave
    inc
    PRINTN 10, 13, 2, 3
    ; cursor
    lda #((1 << 10) | $2000)
    sta txt_attr
    lda menu_cur
    cmp #4
    bcc @cr
    clc
    adc #5
    bra @cr2
@cr:clc
    adc #4
@cr2:
    asl
    asl
    asl
    asl
    asl
    inc
    tax
    lda #'>'
    jsr PutChar
    ; description of selection
    lda #((3 << 10) | $2000)
    sta txt_attr
    lda menu_cur
    cmp #4
    bcs @dsys
    asl
    tax
    lda off_sold,x
    bne @dnone
    lda off_kind,x
    beq @dit
    lda off_id,x
    asl
    tay
    lda WpnDesc,y
    bra @dpr
@dit:
    lda off_id,x
    asl
    tay
    lda ItemDesc,y
    bra @dpr
@dsys:
    cmp #4
    bne @dgo
    lda #.loword(StrRerollDesc)
    bra @dpr
@dgo:
    lda #.loword(StrGoDesc)
@dpr:
    ldx #(12*32+2)
    jsr PrintPtr
@dnone:
    ; stats
    PRINTS 14, 2, 1, "STATS"
    lda #0
    sta tmp0
@sl:
    lda tmp0
    lsr
    clc
    adc #15
    asl
    asl
    asl
    asl
    asl
    sta tmp2
    lda tmp0
    and #1
    beq @c0
    lda #16
@c0:clc
    adc tmp2
    clc
    adc #2
    sta tmp2
    lda #((4 << 10) | $2000)
    sta txt_attr
    lda tmp0
    asl
    tay
    lda StatNames,y
    ldx tmp2
    jsr PrintPtr
    lda #((0 << 10) | $2000)
    sta txt_attr
    lda #4
    sta num_w
    lda tmp0
    asl
    tay
    lda tmp2
    clc
    adc #8
    tax
    lda stats,y
    jsr PrintSNum
    inc tmp0
    lda tmp0
    cmp #8
    bne @sl
    PRINTS 19, 2, 4, "LEVEL"
    lda level
    PRINTN 19, 10, 4, 0
    PRINTS 19, 18, 4, "KILLS"
    lda kills
    PRINTN 19, 24, 5, 0
    ; weapons
    PRINTS 21, 2, 1, "WEAPONS (MAX 4)"
    lda #0
    sta tmp0
@wl:
    lda tmp0
    lsr
    clc
    adc #22
    asl
    asl
    asl
    asl
    asl
    sta tmp2
    lda tmp0
    and #1
    beq @w0
    lda #15
@w0:clc
    adc tmp2
    clc
    adc #2
    sta tmp2
    lda tmp0
    asl
    tax
    stx tmp1
    lda w_id,x
    bpl @wh
    lda #((4 << 10) | $2000)
    sta txt_attr
    lda #.loword(StrEmpty)
    ldx tmp2
    jsr PrintPtr
    bra @wn
@wh:
    lda w_tier,x
    asl
    tay
    lda TierAttr,y
    sta txt_attr
    lda w_id,x
    asl
    tay
    lda WpnNames,y
    ldx tmp2
    jsr PrintPtr
    ldx tmp1
    lda w_tier,x
    clc
    adc #'0'
    pha
    lda tmp2
    clc
    adc #13
    tax
    pla
    jsr PutChar
@wn:
    inc tmp0
    lda tmp0
    cmp #4
    jcc @wl
    ; message line
    lda shop_msg
    beq @nm
    pha
    lda shop_msgpal
    sta txt_attr
    pla
    ldx #(25*32+2)
    jsr PrintPtr
@nm:
    PRINTS 27, 2, 4, "A:BUY  Y:LOCK  START:GO"
    rts

StShop:
    lda joy_new
    and #BTN_DOWN
    beq @nd
    lda menu_cur
    inc
    cmp #6
    bcc @d
    lda #0
@d: sta menu_cur
    jmp @moved
@nd:lda joy_new
    and #BTN_UP
    beq @nu
    lda menu_cur
    dec
    bpl @u
    lda #5
@u: sta menu_cur
@moved:
    stz shop_msg
    lda #SFX_MENU
    jsr PlaySfx
    jmp DrawShop
@nu:lda joy_new
    and #BTN_START
    beq @ns
    jmp NextWave
@ns:lda joy_new
    and #BTN_Y
    beq @ny
    lda menu_cur
    cmp #4
    bcs @ny
    asl
    tax
    lda off_sold,x
    bne @ny
    lda off_lock,x
    eor #1
    sta off_lock,x
    lda #SFX_MENU
    jsr PlaySfx
    jmp DrawShop
@ny:lda joy_new
    and #BTN_A
    bne @a
    rts
@a: lda menu_cur
    cmp #5
    bne @na5
    jmp NextWave
@na5:
    cmp #4
    bne @buy
    ; reroll
    lda starch
    cmp reroll_cost
    bcs @rr
    jmp NoMoney
@rr:sec
    sbc reroll_cost
    sta starch
    lda reroll_cost
    clc
    adc reroll_inc
    sta reroll_cost
    jsr RollOffers
    stz shop_msg
    lda #SFX_BUY
    jsr PlaySfx
    jmp DrawShop
@buy:
    asl
    tax
    lda off_sold,x
    beq @nsold
    rts
@nsold:
    lda starch
    cmp off_price,x
    bcs @can
    jmp NoMoney
@can:
    lda off_kind,x
    beq @item
    lda off_id,x
    sta tmp0
    lda off_tier,x
    sta tmp1
    stz tmp2
    jsr AddWeapon
    bcc @paid
    lda #.loword(StrNoSlot)
    sta shop_msg
    lda #((2 << 10) | $2000)
    sta shop_msgpal
    lda #SFX_HURT
    jsr PlaySfx
    jmp DrawShop
@item:
    lda off_id,x
    jsr ApplyItem
@paid:
    lda menu_cur
    asl
    tax
    lda starch
    sec
    sbc off_price,x
    sta starch
    lda #1
    sta off_sold,x
    stz off_lock,x
    lda tmp2
    beq @nog
    lda #.loword(StrGraft)
    sta shop_msg
    lda #((6 << 10) | $2000)
    sta shop_msgpal
    bra @snd
@nog:
    lda #.loword(StrBought)
    sta shop_msg
    lda #((3 << 10) | $2000)
    sta shop_msgpal
@snd:
    lda #SFX_BUY
    jsr PlaySfx
    jmp DrawShop

NoMoney:
    lda #.loword(StrNoMoney)
    sta shop_msg
    lda #((2 << 10) | $2000)
    sta shop_msgpal
    lda #SFX_HURT
    jsr PlaySfx
    jmp DrawShop

NextWave:
    inc wave
    lda #SFX_LEVEL
    jsr PlaySfx
    jmp StartWave

; tmp0 = id, tmp1 = tier ; carry clear on success, tmp2 != 0 if grafted
AddWeapon:
@again:
    lda tmp1
    cmp #3
    bcs @empty
    ldx #0
@m: lda w_id,x
    cmp tmp0
    bne @mn
    lda w_tier,x
    cmp tmp1
    bne @mn
    lda #$FFFF
    sta w_id,x
    inc tmp1
    inc tmp2
    bra @again
@mn:inx
    inx
    cpx #8
    bcc @m
@empty:
    ldx #0
@e: lda w_id,x
    bmi @put
    inx
    inx
    cpx #8
    bcc @e
    sec
    rts
@put:
    lda tmp0
    sta w_id,x
    lda tmp1
    sta w_tier,x
    lda #30
    sta w_cd,x
    clc
    rts

ApplyItem:                  ; A = item id
    asl
    asl
    asl
    tay
    ldx #0
@l: lda ItemFx,y
    and #$00FF
    cmp #$0080
    bcc @p
    ora #$FF00
@p: clc
    adc stats,x
    sta stats,x
    iny
    inx
    inx
    cpx #16
    bne @l
ClampStats:
    lda STAT_HP
    cmp #1
    bpl @a
    lda #1
    sta STAT_HP
@a: lda STAT_HASTE
    cmp #$FFCE
    bcs @b
    bpl @b
    lda #$FFCE
    sta STAT_HASTE
@b: lda STAT_SPD
    bpl @c
    cmp #$FFFC
    bcs @c
    lda #$FFFC
    sta STAT_SPD
@c: ldx #8
@z: lda stats,x
    bpl @zn
    stz stats,x
@zn:inx
    inx
    cpx #16
    bne @z
    rts

; ================================================================ GAME OVER / WIN
SetupOver:
    lda #ST_OVER
    sta state
    stz brightness
    lda #$14
    sta screen_tm
    jsr ClearBG3
    PRINTS 6, 8, 2, "YOU GOT MASHED!"
    PRINTS 8, 5, 4, "THE PESTS TOOK THE GARDEN"
    jsr Summary
    jsr OamBegin
    jsr OamEnd
    rts

SetupWin:
    lda #ST_WIN
    sta state
    stz brightness
    lda #$14
    sta screen_tm
    jsr ClearBG3
    PRINTS 6, 7, 1, "HARVEST COMPLETE!"
    PRINTS 8, 4, 3, "THE GARDEN IS SAFE AGAIN."
    PRINTS 9, 4, 3, "YOU ARE A LEGENDARY SPUD."
    jsr Summary
    jsr OamBegin
    jsr OamEnd
    rts

Summary:
    PRINTS 12, 7, 0, "REACHED WAVE"
    lda wave
    PRINTN 12, 21, 3, 1
    PRINTS 14, 7, 0, "PESTS SQUASHED"
    lda kills
    PRINTN 14, 21, 5, 1
    PRINTS 16, 7, 0, "FINAL LEVEL"
    lda level
    PRINTN 16, 21, 3, 1
    PRINTS 18, 7, 0, "STARCH LEFT"
    lda starch
    PRINTN 18, 21, 4, 7
    PRINTS 23, 10, 5, "PRESS START"
    rts

StOver:
StWin:
    jsr OamBegin
    lda #120
    sta o_x
    lda #160
    sta o_y
    lda char_attr
    ora #$3000
    ldx state
    cpx #ST_WIN
    beq @w
    ora #$8000                  ; upside-down spud :(
@w: sta o_ta
    jsr OamPut16
    jsr OamEnd
    lda joy_new
    and #BTN_START
    beq @x
    lda #SFX_MENU
    jsr PlaySfx
    jmp SetupTitle
@x: rts

; ================================================================ DATA
.segment "RODATA"

; enemy types: 0 grub, 1 fly, 2 mole, 3 beetle king, 4 fire ant
EtSpeed:  .word 150, 290, 105, 165, 150
EtHpBase: .word 3, 2, 12, 160, 6
EtGrow:   .word 3, 2, 8, 90, 5
EtDmg:    .word 1, 1, 2, 4, 2
EtDrop:   .word 1, 1, 2, 24, 2
EtHs:     .word 8, 8, 8, 16, 8
EtXMax:   .word 232, 232, 232, 216, 232
EtYMax:   .word 200, 200, 200, 184, 200
EtTile:   .word $2204, $2208, $220C, $2622, $2C04

; weapons: 0 pea shooter, 1 corn cannon, 2 radish rifle, 3 thorn burst, 4 chili spray
WpnPrice: .word 15, 26, 20, 22, 18
WpnDmg:   .byte 3,5,8,  9,15,24,  2,3,5,  3,5,8,  2,4,6
WpnCd:    .byte 32,26,20,  70,60,48,  13,11,8,  54,46,36,  30,26,20
WpnPierce:.byte 0,0,1,  2,3,4,  0,0,0,  1,1,2,  1,1,2
WpnSpeed: .word 64, 48, 88, 0, 56
WpnLife:  .word 70, 90, 60, 40, 20
WpnTile:  .word $2440, $2441, $2442, $2443, $2444
ThornV:   .word 640,0,  452,452,  0,640,  $10000-452,452,  $10000-640,0,  $10000-452,$10000-452,  0,$10000-640,  452,$10000-452

WpnNames: .word WN0, WN1, WN2, WN3, WN4
WN0: .byte "PEA SHOOTER",0
WN1: .byte "CORN CANNON",0
WN2: .byte "RADISH RIFLE",0
WN3: .byte "THORN BURST",0
WN4: .byte "CHILI SPRAY",0
WpnDesc: .word WD0, WD1, WD2, WD3, WD4
WD0: .byte "AIMED PEAS. RELIABLE.",0
WD1: .byte "SLOW HEAVY KERNEL, PIERCES",0
WD2: .byte "RAPID FIRE, LOW DAMAGE",0
WD3: .byte "8-WAY THORN RING, NO AIM",0
WD4: .byte "SHORT RANGE 3-WAY SPRAY",0
TierAttr: .word 0, (0<<10)|$2000, (5<<10)|$2000, (7<<10)|$2000

ItemPrice: .word 16, 24, 22, 20, 24, 18, 12, 20, 26, 20, 28, 55
;               hp dmg haste spd arm rgn reach harv
ItemFx:
    .byte   5,  0,  0,  0,  0,  0,  0,  0   ; compost
    .byte   0,  2,  0,  0,  0,  0,  0,  0   ; garden glove
    .byte   0,  0, 10,  0,  0,  0,  0,  0   ; espresso bean
    .byte   0,  0,  0,  1,  0,  0,  0,  0   ; rubber boots
    .byte   0,  0,  0,  0,  1,  0,  0,  0   ; bark plate
    .byte   0,  0,  0,  0,  0,  2,  0,  0   ; root tea
    .byte   0,  0,  0,  0,  0,  0,  2,  0   ; magnet carrot
    .byte   0,  0,  0,  0,  0,  0,  0,  4   ; seed bag
    .byte 253,  4,  0,  0,  0,  0,  0,  0   ; hot sauce (-3 hp)
    .byte   0,  0,  0,255,  2,  0,  0,  0   ; heavy clogs (-1 spd)
    .byte   2,  1,  0,  0,  0,  1,  0,  0   ; worm buddy
    .byte   2,  1,  4,  1,  1,  1,  1,  2   ; golden peel
ItemNames: .word IN0,IN1,IN2,IN3,IN4,IN5,IN6,IN7,IN8,IN9,IN10,IN11
IN0:  .byte "COMPOST",0
IN1:  .byte "GARDEN GLOVE",0
IN2:  .byte "ESPRESSO BEAN",0
IN3:  .byte "RUBBER BOOTS",0
IN4:  .byte "BARK PLATE",0
IN5:  .byte "ROOT TEA",0
IN6:  .byte "MAGNET CARROT",0
IN7:  .byte "SEED BAG",0
IN8:  .byte "HOT SAUCE",0
IN9:  .byte "HEAVY CLOGS",0
IN10: .byte "WORM BUDDY",0
IN11: .byte "GOLDEN PEEL",0
ItemDesc: .word ID0,ID1,ID2,ID3,ID4,ID5,ID6,ID7,ID8,ID9,ID10,ID11
ID0:  .byte "+5 MAX HP",0
ID1:  .byte "+2 DAMAGE",0
ID2:  .byte "+10 HASTE (FIRE RATE)",0
ID3:  .byte "+1 SPEED",0
ID4:  .byte "+1 ARMOR",0
ID5:  .byte "+2 REGEN",0
ID6:  .byte "+2 REACH (PICKUP RANGE)",0
ID7:  .byte "+4 STARCH AFTER EACH WAVE",0
ID8:  .byte "+4 DAMAGE, -3 MAX HP",0
ID9:  .byte "+2 ARMOR, -1 SPEED",0
ID10: .byte "+2 HP +1 DAMAGE +1 REGEN",0
ID11: .byte "A LITTLE BIT OF EVERYTHING",0

UpgVal:   .word 3, 1, 6, 1, 1, 1, 1, 3
UpgNames: .word UN0,UN1,UN2,UN3,UN4,UN5,UN6,UN7
UN0: .byte "THICKER SKIN",0
UN1: .byte "SHARP EYES",0
UN2: .byte "QUICK ROOTS",0
UN3: .byte "LIGHT STEP",0
UN4: .byte "TOUGH PEEL",0
UN5: .byte "DEEP ROOTS",0
UN6: .byte "LONG VINES",0
UN7: .byte "GREEN THUMB",0
UpgDesc: .word UD0,UD1,UD2,UD3,UD4,UD5,UD6,UD7
UD0: .byte "+3 MAX HP",0
UD1: .byte "+1 DAMAGE",0
UD2: .byte "+6 HASTE",0
UD3: .byte "+1 SPEED",0
UD4: .byte "+1 ARMOR",0
UD5: .byte "+1 REGEN",0
UD6: .byte "+1 REACH",0
UD7: .byte "+3 HARVEST",0

StatNames: .word SN0,SN1,SN2,SN3,SN4,SN5,SN6,SN7
SN0: .byte "MAX HP",0
SN1: .byte "DAMAGE",0
SN2: .byte "HASTE",0
SN3: .byte "SPEED",0
SN4: .byte "ARMOR",0
SN5: .byte "REGEN",0
SN6: .byte "REACH",0
SN7: .byte "HARVEST",0

; characters: 0 russet, 1 tot, 2 yam
CharNames:  .word CN0, CN1, CN2
CN0: .byte "RUSSET",0
CN1: .byte "TOT",0
CN2: .byte "YAM",0
CharTrait1: .word CT0, CT1, CT2
CT0: .byte "WELL ROOTED ALL-ROUNDER.",0
CT1: .byte "TINY AND QUICK. FAST DASH,",0
CT2: .byte "THICK SKIN, SLOW BUT TOUGH.",0
CharTrait2: .word CU0, CU1, CU2
CU0: .byte "NO WEAKNESSES, NO TRICKS.",0
CU1: .byte "BONUS HASTE BUT FRAGILE.",0
CU2: .byte "REGROWS HP AND HITS HARD.",0
CharSpeed:  .word 340, 380, 330
CharDash:   .word 90, 50, 120
CharWeapon: .word 0, 2, 1
CharAttr:   .word $0000, $0008, $000A
;              hp dmg haste spd arm rgn reach harv
CharStats:
    .word 15, 0, 0, 0, 0, 0, 0, 0
    .word 10, 0, 15, 1, 0, 0, 1, 0
    .word 22, 1, 0, 65535, 2, 2, 0, 0

WeatherLong:  .word 0, WL1, WL2, WL3
WL1: .byte "RAIN: PESTS ARE SLOWED",0
WL2: .byte "HEATWAVE: +25 HASTE",0
WL3: .byte "BUMPER CROP: MORE STARCH",0
WeatherShort: .word 0, WS1, WS2, WS3
WS1: .byte "RAIN",0
WS2: .byte "HEAT",0
WS3: .byte "CROP",0

StrSold:       .byte "-- SOLD --",0
StrLock:       .byte "LOCK",0
StrEmpty:      .byte "- EMPTY -",0
StrRerollDesc: .byte "NEW OFFERS (LOCKED STAY)",0
StrGoDesc:     .byte "BACK INTO THE ARENA!",0
StrNoMoney:    .byte "NOT ENOUGH STARCH!",0
StrNoSlot:     .byte "NO FREE WEAPON SLOT!",0
StrBought:     .byte "PLANTED!",0
StrGraft:      .byte "GRAFTED! WEAPON TIER UP!",0

TitleMap: .incbin "gfx/title.bin"

.include "spc.inc"

; ================================================================ GFX
.segment "GFX"
GfxPal:  .incbin "gfx/pal.bin"
GfxFont: .incbin "gfx/font.bin"
GfxFontEnd:
GfxBg1:  .incbin "gfx/bg1.bin"
GfxBg1End:
GfxMap:  .incbin "gfx/bg1map.bin"
GfxMapEnd:
GfxObj:  .incbin "gfx/obj.bin"
GfxObjEnd:

; ================================================================ HEADER
.segment "HEADER"
    .byte "SPUD ARENA           "   ; 21 bytes
    .byte $30                       ; LoROM + FastROM
    .byte $00                       ; ROM only
    .byte $07                       ; 128 KB
    .byte $00                       ; no SRAM
    .byte $01                       ; North America
    .byte $00                       ; developer
    .byte $00                       ; version
    .word $FFFF                     ; checksum complement (patched)
    .word $0000                     ; checksum (patched)

.segment "VECTORS"
    .word 0, 0
    .word .loword(IrqStub)          ; COP
    .word .loword(IrqStub)          ; BRK
    .word .loword(IrqStub)          ; ABORT
    .word .loword(Nmi)              ; NMI
    .word 0
    .word .loword(IrqStub)          ; IRQ
    .word 0, 0
    .word .loword(IrqStub)          ; COP (emu)
    .word 0
    .word .loword(IrqStub)          ; ABORT
    .word .loword(IrqStub)          ; NMI (emu)
    .word .loword(Reset)            ; RESET
    .word .loword(IrqStub)          ; IRQ/BRK
