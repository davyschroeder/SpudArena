; =====================================================================
;  SPUD ARENA  -  homebrew SNES arena-survival roguelite
;  65816 assembly for ca65 / ld65   (LoROM, FastROM, 512 KB)
;
;  RECOVERED SOURCE. The original main.s was lost; this file was rebuilt from the
;  released ROM (header checksum 9996) by a tracing disassembler. Names, comments,
;  constants and tables were restored by aligning every surviving fragment of the
;  original source with the disassembly. Where no fragment survived, labels are
;  generic: S_xxxx = subroutine, D_xxxx = data, @Lxxxx = branch target,
;  V_xxxx / Z_xx = RAM. It assembles to a byte-identical ROM (see build.sh).
; =====================================================================
.p816
.smart -

.include "hw.inc"
.include "ram.inc"
.include "consts.inc"

.macro A8
    sep #$20
.endmacro
.macro A16
    rep #$20
.endmacro
.macro FIX                    ; pixels -> fixed point (x64)
    asl
    asl
    asl
    asl
    asl
    asl
.endmacro
.macro PIX                    ; fixed point -> pixels (/64)
    lsr
    lsr
    lsr
    lsr
    lsr
    lsr
.endmacro
.macro ABS                    ; A = |A| (16-bit)
    bpl :+
    eor #$FFFF
    inc
:
.endmacro

.segment "CODE"
    .byte $00

Reset:
.a8
.i8
    sei
    clc
    xce
    jml $800000 | (@L8008 & $FFFF)
@L8008:
    rep #$38
.a16
.i16
    ldx #$1FFF
    txs
    lda #$0000
    tcd
    A8
.a8
    lda #$80
    pha
    plb
    lda #$8F
    sta INIDISP
    stz NMITIMEN
    stz HDMAEN
    lda #$01
    sta MEMSEL                          ; FastROM
    ldx #$2101
@ppu:
    stz a:frame,x
    stz a:frame,x
    inx
    cpx #$2134
    bne @ppu
    stz WMADDL
    stz WMADDM
    stz WMADDH
    lda #8
    sta DMAP0
    lda #128
    sta BBAD0
    ldx #$8000
    stx A1TL0
    lda #128
    sta A1B0
    ldx #$2000
    stx DASL0
    lda #1
    sta MDMAEN
    lda #128
    sta VMAIN
    ldx #0
    stx VMADDL
    lda #9
    sta DMAP0
    lda #24
    sta BBAD0
    ldx #$8000
    stx A1TL0
    lda #128
    sta A1B0
    ldx #0
    stx DASL0
    lda #1
    sta MDMAEN
    stz CGADD
    stz DMAP0
    lda #34
    sta BBAD0
    ldx #$8000
    stx A1TL0
    lda #129
    sta A1B0
    ldx #512
    stx DASL0
    lda #1
    sta MDMAEN
    A16
.a16
    ldx #0
    stx tmp0
    ldx #.loword(GfxBg1)
    ldy #$3EC0
    jsr S_8225
    ldx #$2000
    stx tmp0
    ldx #.loword(GfxFont)
    ldy #1536
    jsr S_8225
    ldx #$4000
    stx tmp0
    ldx #.loword(GfxObj)
    ldy #$2000
    jsr S_8225
    ldx #$7000
    stx tmp0
    ldx #.loword(GfxBg1Map)
    ldy #2048
    jsr S_8225
    lda #128
    sta VMAIN
    ldx #$5000
    stx VMADDL
    lda #1
    sta DMAP0
    lda #24
    sta BBAD0
    ldx #.loword(GfxObj2M)
    stx A1TL0
    lda #^GfxObj2M
    sta A1B0
    ldx #$2000
    stx DASL0
    lda #1
    sta MDMAEN
    lda #128
    sta VMAIN
    ldx #$3000
    stx VMADDL
    lda #1
    sta DMAP0
    lda #24
    sta BBAD0
    ldx #.loword(GfxBg2)
    stx A1TL0
    lda #^GfxBg2
    sta A1B0
    ldx #$13C0
    stx DASL0
    lda #1
    sta MDMAEN
    A8
.a8
    lda #9
    sta BGMODE
    lda #112
    sta BG1SC
    lda #120
    sta BG3SC
    lda #48
    sta BG12NBA
    lda #116
    sta BG2SC
    lda #2
    sta BG34NBA
    lda #2
    sta OBSEL
    stz BG1HOFS
    stz BG1HOFS
    stz BG3HOFS
    stz BG3HOFS
    lda #255
    sta BG1VOFS
    sta BG1VOFS
    sta BG3VOFS
    sta BG3VOFS
    lda #20
    sta TM
    stz CGWSEL
    lda #63
    sta CGADSUB
    A16
.a16
    lda #$ACE1
    sta rng
    jsr S_860A
    jsr LoadSave
    jsr RunCheck
    jsr LoadEndlessPref
    jsr OamBegin
    jsr OamEnd
    A8
.a8
    lda #129
    sta NMITIMEN
    A16
.a16
    jsr SetupTitle
@L81B7:
    jsr S_8250
    lda brightness
    cmp #15
    bcs @L81C3
    inc brightness
@L81C3:
    lda Z_0A
    sta Z_0C
    eor Z_0E
    and Z_0C
    sta joy_new
    lda Z_0C
    sta Z_0E
    lda joy2_raw
    sta joy2
    eor joy2_prev
    and joy2
    sta joy2_new
    lda joy2
    sta joy2_prev
    lda Z_0C
    sta V_1962
    lda joy_new
    sta V_1964
    lda joy2
    sta P2(V_1962)
    lda joy2_new
    sta P2(V_1964)
    lda state
    cmp #1
    beq @L8200
    lda joy_new
    ora joy2_new
    sta joy_new
@L8200:
    jsr Rand
    inc V_1BB6
    lda state
    asl
    tax
    jsr (StateTab,x)
    jsr SfxFlush
    jmp @L81B7
StateTab:
    .word .loword(StTitle)
    .word .loword(S_975D)
    .word .loword(S_A3E7)
    .word .loword(S_D33B)
    .word .loword(S_E19B)
    .word .loword(StOver)
    .word .loword(StOver)
    .word .loword(StDanger)
    .word .loword(S_EF68)

S_8225:
.a16
.i16
    A8
.a8
    lda #128
    sta VMAIN
    phx
    ldx tmp0
    stx VMADDL
    plx
    lda #1
    sta DMAP0
    lda #24
    sta BBAD0
    stx A1TL0
    lda #129
    sta A1B0
    sty DASL0
    lda #1
    sta MDMAEN
    A16
.a16
    rts

S_8250:
    lda #1
    sta nmi_ready
    lda frame
@L8257:
    cmp frame
    beq @L8257
    rts

Nmi:
    jml $800000 | (NmiFast & $FFFF)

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
.a8
    lda #$80
    pha
    plb
    lda RDNMI
    lda nmi_ready
    bne @rdy
    inc lag_cnt
    jmp @L83B7
@rdy:
    stz OAMADDL
    stz OAMADDH
    stz DMAP0
    lda #4
    sta BBAD0
    ldx #OAM_BUF
    stx A1TL0
    stz A1B0
    ldx #544
    stx DASL0
    lda #$01
    sta MDMAEN
    lda bg3_dirty
    beq @nobg
    lda #128
    sta VMAIN
    ldx #$7800
    stx VMADDL
    lda #1
    sta DMAP0
    lda #24
    sta BBAD0
    ldx #BG3_BUF
    stx A1TL0
    stz A1B0
    ldx #$0800
    stx DASL0
    lda #$01
    sta MDMAEN
    stz bg3_dirty
@nobg:
    lda cgram_req
    beq @nocg
    lda #$80
    sta CGADD
    stz DMAP0
    lda #$22
    sta BBAD0
    ldx cgram_src
    stx A1TL0
    lda #^GfxPal
    sta A1B0
    ldx #256
    stx DASL0
    lda #$01
    sta MDMAEN
    stz cgram_req
@nocg:
    lda cgram_req2
    beq @nocg2
    lda #208
    sta CGADD
    stz DMAP0
    lda #$22
    sta BBAD0
    ldx cgram_src2
    stx A1TL0
    lda #^GfxPal
    sta A1B0
    ldx #32
    stx DASL0
    lda #$01
    sta MDMAEN
    stz cgram_req2
@nocg2:
    lda #$E0
    sta COLDATA
    lda flash_red
    beq @nfl
    ora flash_mask
    sta COLDATA
@nfl:
    lda cm_wsel
    ora dark_wsel
    sta CGWSEL
    lda dark_on
    beq @ndk
    ldx dark_a6
    stx A1TL6
    ldx dark_a7
    stx A1TL7
    lda #$C0
    sta HDMAEN
    bra @L834F
@ndk:
    stz HDMAEN
@L834F:
    lda cm_adsub
    sta CGADSUB
    lda arena_cm
    beq @ncm
    lda flash_red
    beq @ncm
    stz CGWSEL                          ; arena flash: add the fixed colour everywhere
    lda #$3F
    sta CGADSUB
@ncm:
    lda ts_main
    sta TS
    lda bg2_x
    sta BG2HOFS
    lda Z_99
    sta BG2HOFS
    lda bg2_y
    sta BG2VOFS
    lda Z_9B
    sta BG2VOFS
    lda cam_x
    sta BG1HOFS
    lda Z_A5
    sta BG1HOFS
    lda cam_y
    sta BG1VOFS
    lda Z_A9
    sta BG1VOFS
    lda anim_req
    beq @L83AB
    lda anim_dst
    sta CGADD
    ldx #0
@an:
    lda anim_buf,x
    sta CGDATA
    inx
    cpx #8
    bne @an
    stz anim_req
@L83AB:
    lda screen_tm
    sta TM
    lda brightness
    sta INIDISP
    stz nmi_ready
@L83B7:
    lda HVBJOY
    and #$01
    bne @L83B7
    A16
.a16
    lda JOY1L
    sta Z_0A
    lda JOY2L
    sta joy2_raw
    inc frame
    pld
    plb
    ply
    plx
    pla
    rti

EmptyHandler:
    rti

Rand:
    lda rng
    FIX
    asl
    eor rng
    sta rng
    PIX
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

; A = n (1..255) -> A in [0,n)
RandN:
    sta rn_n
    jsr Rand
    and #$00FF
    A8
.a8
    sta WRMPYA
    lda rn_n
    sta WRMPYB
    A16
.a16
    nop
    nop
    nop
    nop
    lda RDMPYL
    xba
    and #$00FF
    rts

; A = a | (b<<8)  (8x8) -> A 16-bit
UMul:
    sta WRMPYA
    nop
    nop
    nop
    nop
    nop
    lda RDMPYL
    rts

UDiv:
    sta WRDIVL
    A8
.a8
    txa
    sta WRDIVB
    A16
.a16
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

Div10:
    phx
    ldx #10
    jsr UDiv
    plx
    rts

Abs:
    ABS
    rts

S_844E:
    cmp #$8000
    ror
    cmp #$8000
    ror
    rts

ClearBG3:
    ldx #0
    lda #0
@L845D:
    sta V_0800,x
    inx
    inx
    cpx #2048
    bne @L845D
    lda #1
    sta bg3_dirty
    rts

ClearRow:
    txa
    FIX
    tax
    ldy #32
    lda #0
@L847B:
    sta V_0800,x
    inx
    inx
    dey
    bne @L847B
    lda #1
    sta bg3_dirty
    rts

S_8489:
    lda #137
    sta ptrb
    txa
    asl
    tax
    ldy #0
@L8494:
    lda [ptr],y
    and #$00FF
    beq @L84A9
    sec
    sbc #32
    ora txt_attr
    sta V_0800,x
    inx
    inx
    iny
    bra @L8494
@L84A9:
    lda #1
    sta bg3_dirty
    rts

PrintPtr:
    sta ptr
    jmp S_8489

S_84B4:
    sta ptr
    lda #137
    sta ptrb
    sty tmp8
    txa
    asl
    tax
    ldy #0
@L84C3:
    cpy tmp8
    beq @L84DC
    lda [ptr],y
    and #$00FF
    beq @L84DC
    sec
    sbc #32
    ora txt_attr
    sta V_0800,x
    inx
    inx
    iny
    bra @L84C3
@L84DC:
    lda #1
    sta bg3_dirty
    rts

PrintNum:
    sta tmp9
    txa
    clc
    adc num_w
    dec
    asl
    tax
    ldy num_w
@L84ED:
    lda tmp9
    jsr Div10
    sta tmp9
    lda div_rem
    clc
    adc #16
    ora txt_attr
    sta V_0800,x
    dex
    dex
    dey
    beq @L8512
    lda tmp9
    bne @L84ED
@L8508:
    lda txt_attr
    sta V_0800,x
    dex
    dex
    dey
    bne @L8508
@L8512:
    lda #1
    sta bg3_dirty
    rts

PrintSNum:
    cmp #$8000
    bcc @L8552
    eor #$FFFF
    inc
    pha
    phx
    jsr PrintNum
    plx
    pla
    sta tmp9
    lda #1
    sta tmp8
@L852F:
    lda tmp9
    cmp #10
    bcc @L853F
    jsr Div10
    sta tmp9
    inc tmp8
    bra @L852F
@L853F:
    txa
    clc
    adc num_w
    sec
    sbc tmp8
    dec
    asl
    tax
    lda #13
    ora txt_attr
    sta V_0800,x
    rts
@L8552:
    jmp PrintNum

PutChar:
    pha
    txa
    asl
    tax
    pla
    sec
    sbc #32
    ora txt_attr
    sta V_0800,x
    lda #1
    sta bg3_dirty
    rts

OamBegin:
    stz oam_ptr
    stz hi_idx
    lda #1
    sta hi_mask
    ldx #0
@b:
    stz V_0400,x
    inx
    inx
    cpx #32
    bne @b
    rts

OamPut16:
    lda #255
    sta o_sz
    bra OamPutC

OamPut8:
    stz o_sz

OamPutC:
    ldx oam_ptr
    cpx #512
    bcs @L85F2
    lda o_x
    sec
    sbc cam_x
    sta o_sx
    clc
    adc #16
    cmp #(256+16)
    bcs @L85F2
    lda o_y
    sec
    sbc cam_y
    sta o_sy
    clc
    adc #16
    cmp #(224+16)
    bcs @L85F2
    lda o_ta
    sta V_0202,x
    ldy hi_idx
    A8
.a8
    lda o_sx
    sta OAM_BUF,x
    lda o_sy
    dec
    sta V_0201,x
    lda hi_mask
    bit Z_B1
    bpl @L85D0
    ora V_0400,y
    sta V_0400,y
@L85D0:
    lda hi_mask
    asl
    bit o_sz
    beq @L85DD
    ora V_0400,y
    sta V_0400,y
@L85DD:
    lda hi_mask
    asl
    asl
    bne @L85E7
    inc hi_idx
    lda #1
@L85E7:
    sta hi_mask
    A16
.a16
    txa
    clc
    adc #4
    sta oam_ptr
@L85F2:
    rts

OamEnd:
    ldx oam_ptr
@L85F5:
    cpx #512
    bcs @L8609
    lda #$F000
    sta OAM_BUF,x
    stz V_0202,x
    inx
    inx
    inx
    inx
    bra @L85F5
@L8609:
    rts

S_860A:
    stz apu_ok
    ldx #0
@L860F:
    lda APUIO0
    cmp #$BBAA
    beq @L861E
    inx
    cpx #$F000
    bcc @L860F
    rts
@L861E:
    A8
.a8
    ldx #512
    stx APUIO2
    lda #1
    sta APUIO1
    lda #204
    sta APUIO0
@L8630:
    cmp APUIO0
    bne @L8630
    ldx #0
    stz tmp0
@L863A:
    lda f:$828000,x
    sta APUIO1
    lda tmp0
    sta APUIO0
@L8646:
    cmp APUIO0
    bne @L8646
    inc tmp0
    inx
    cpx #$7000
    bne @L863A
    ldx #0
@L8656:
    lda f:$888000,x
    sta APUIO1
    lda tmp0
    sta APUIO0
@L8662:
    cmp APUIO0
    bne @L8662
    inc tmp0
    inx
    cpx #$49F0
    bne @L8656
    lda tmp0
    tax
    ldy #512
    sty APUIO2
    stz APUIO1
    txa
    clc
    adc #2
    sta APUIO0
    sta sfx_last
@L8684:
    cmp APUIO0
    bne @L8684
    ldx #0
@L868C:
    lda APUIO0
    cmp #85
    beq @L8696
    dex
    bne @L868C
@L8696:
    A16
.a16
    lda sfx_last
    and #$00FF
    sta sfx_last
    lda #1
    sta apu_ok
    rts

; SRAM: "SP" "UE" | ach | tot_kills | tot_souls | best_wave | wins | checksum
LoadSave:
    lda f:$700000
    cmp #$5053
    bne @init
    lda f:$700002
    cmp #$4555
    bne @init
    lda f:$700004
    sta ach
    lda f:$700006
    sta tot_kills
    lda f:$700008
    sta tot_souls
    lda f:$70000A
    and #$00FF
    sta best_wave
    lda f:$70000B
    and #$00FF
    sta wins
    jsr SaveSum
    lda f:$70000C
    and #$00FF
    cmp tmp0
    beq @L8700
@init:
    stz wins
    stz best_wave
    stz ach
    stz tot_kills
    stz tot_souls
    jmp WriteSave
@L8700:
    rts

SaveSum:
    lda ach
    clc
    adc tot_kills
    clc
    adc tot_souls
    clc
    adc best_wave
    clc
    adc wins
    sta tmp0
    xba
    clc
    adc tmp0
    eor #$005A
    and #$00FF
    sta tmp0
    rts

WriteSave:
    lda #$5053
    sta f:$700000
    lda #$4555
    sta f:$700002
    lda ach
    sta f:$700004
    lda tot_kills
    sta f:$700006
    lda tot_souls
    sta f:$700008
    jsr SaveSum
    A8
.a8
    lda best_wave
    sta f:$70000A
    lda wins
    sta f:$70000B
    lda tmp0
    sta f:$70000C
    A16
.a16
    rts
RunVars:
    .word wave, danger, coop, char_id, char2, kills, elite_mask, dmg_pct
    .word hp_pct, rng, endless

RunSave:
.a16
.i16
    lda #1

S_877B:
    sta run_flag
    ldx #0
@g:
    ldy RunVars,x
    lda a:frame,y
    sta f:$700104,x
    inx
    inx
    cpx #(RUN_NV*2)
    bne @g
    ldx #0
@p:
    lda char_attr,x
    sta f:$700120,x
    inx
    inx
    cpx #(PSIZE*2)
    bcc @p
    jsr RunSum
    sta f:$70011E
    lda run_flag
    sta f:$700102
    lda #RUN_MAGIC
    sta f:$700100
    rts

; -> A = checksum of the run save
RunSum:
    lda #$A55A
    ldx #0
@g:
    clc
    adc f:$700104,x
    inx
    inx
    cpx #(RUN_NV*2)
    bne @g
    ldx #0
@p:
    clc
    adc f:$700120,x
    rol
    inx
    inx
    cpx #(PSIZE*2)
    bcc @p
    rts

; a wave starts: from now on, leaving the game ends the run
RunMarkWave:
    lda f:$700100
    cmp #RUN_MAGIC
    bne @x
    lda #2
    sta f:$700102
@x:
    stz run_ok
    rts

RunErase:
    lda #0
    sta f:$700100
    sta f:$700102
    stz run_ok
    rts

; at power-on: is there a run to continue?
RunCheck:
    stz run_ok
    lda f:$700100
    cmp #RUN_MAGIC
    bne @x
    lda f:$700102
    sta run_flag
    cmp #1
    beq @L881C
    cmp #3
    bne RunErase                        ; quit during a wave: dead is dead
@L881C:
    jsr RunSum
    cmp f:$70011E
    bne RunErase
    lda f:$700104
    sta run_wave
    lda #1
    sta run_ok
@x:
    rts

RunLoad:
    ldx #0
@g:
    ldy RunVars,x
    lda f:$700104,x
    sta a:frame,y
    inx
    inx
    cpx #(RUN_NV*2)
    bne @g
    ldx #0
@p:
    lda f:$700120,x
    sta char_attr,x
    inx
    inx
    cpx #(PSIZE*2)
    bcc @p
    rts

LoadEndlessPref:
    lda f:$70000E
    and #$00FF
    tax
    and #$00F0
    cmp #$00E0
    bne @no
    txa
    and #$0001
    sta endless
    rts
@no:
    stz endless
    rts

SaveEndlessPref:
    A8
.a8
    lda endless
    ora #$E0
    sta f:$70000E
    A16
.a16
    rts

AchOpen:
    cmp #16
    bcs @L8894
    asl
    tax
    lda D_88B6,x
    and ach
    bne @L8894
    sec
    rts
@L8894:
    clc
    rts

S_8896:
    asl
    tax
    lda D_F888,x
    bra AchOpen

SetAch:
    phx
    asl
    tax
    lda D_88B6,x
    bit ach
    bne @L88B4
    ora ach
    sta ach
    txa
    lsr
    inc
    sta ach_new
@L88B4:
    plx
    rts
D_88B6:
    .byte $01,$00,$02,$00,$04,$00,$08,$00,$10,$00,$20,$00,$40,$00,$80,$00
    .byte $00,$01,$00,$02,$00,$04,$00,$08,$00,$10,$00,$20,$00,$40,$00,$80

CheckAch:
.a16
.i16
    lda wave
    cmp #5
    bcc @L88E4
    lda #0
    jsr SetAch
@L88E4:
    lda wave
    cmp #10
    bcc @L88F2
    lda #1
    jsr SetAch
@L88F2:
    lda tot_kills
    cmp #300
    bcc @L890E
    lda #2
    jsr SetAch
    lda tot_kills
    cmp #2000
    bcc @L890E
    lda #12
    jsr SetAch
@L890E:
    lda tot_souls
    cmp #500
    bcc @L891C
    lda #3
    jsr SetAch
@L891C:
    lda level
    cmp #20
    bcc @L892A
    lda #10
    jsr SetAch
@L892A:
    lda hp
    cmp #1
    beq @L893F
    lda coop
    beq @L8945
    lda P2(hp)
    cmp #1
    bne @L8945
@L893F:
    lda #11
    jsr SetAch
@L8945:
    lda starch
    cmp #300
    bcc @L8953
    lda #13
    jsr SetAch
@L8953:
    ldx #0
    ldy #0
@L8959:
    lda w_id,x
    bmi @L896D
    iny
    lda w_tier,x
    cmp #4
    bne @L896D
    lda #15
    jsr SetAch
@L896D:
    inx
    inx
    cpx #12
    bne @L8959
    cpy #6
    bne @L897F
    lda #14
    jsr SetAch
@L897F:
    jmp WriteSave

PrintAchNew:
    lda ach_new
    bne @L8988
    rts
@L8988:
    stx tmp6
    dec
    asl
    tay
    sty tmp5
    lda #$2400
    sta txt_attr
    lda #.loword(Str_9393)
    ldx tmp6
    jsr PrintPtr
    lda #$2C00
    sta txt_attr
    ldy tmp5
    lda D_FA18,y
    ldx tmp6
    inx
    inx
    inx
    inx
    inx
    jsr PrintPtr
    lda #$3C00
    sta txt_attr
    ldy tmp5
    lda D_FA58,y
    ldx tmp6
    txa
    clc
    adc #32
    tax
    lda D_FA58,y
    jsr PrintPtr
    rts

; A = song (0 = title theme, 1..15 = arena tracks)
PlayMusic:
    sta cur_song
    ora #$80
    sta music_req
    rts

; A = sfx id; highest-priority request in a frame wins
PlaySfx:
    cmp sfx_req
    bcc @no
    sta sfx_req
@no:
    rts

SfxFlush:
    lda music_req
    beq @L89F1
    ldx apu_ok
    beq @L89EE
    A8
.a8
    sta APUIO1
    inc sfx_last
    lda sfx_last
    sta APUIO0
    A16
@L89EE:
.a16
    stz music_req
    rts
@L89F1:
    lda sfx_req
    beq @L8A09
    ldx apu_ok
    beq @L8A07
    A8
.a8
    sta APUIO1
    inc sfx_last
    lda sfx_last
    sta APUIO0
    A16
@L8A07:
.a16
    stz sfx_req
@L8A09:
    rts

DmaVram1:
    A8
.a8
    lda #$80
    sta VMAIN
    sty VMADDL
    lda #$01
    sta DMAP1
    lda #$18
    sta BBAD1
    ldy tmp0
    sty A1TL1
    lda tmp1
    sta A1B1
    stx DASL1
    lda #$02
    sta MDMAEN
    A16
.a16
    rts

; tmp0 = source, tmp1 = bank, Y = CGRAM index, X = bytes
DmaCgram1:
    A8
.a8
    tya
    sta CGADD
    stz DMAP1
    lda #$22
    sta BBAD1
    ldy tmp0
    sty A1TL1
    lda tmp1
    sta A1B1
    stx DASL1
    lda #2
    sta MDMAEN
    A16
.a16
    rts

SceneLoad:
    sta scene_id
    jsr DarkOff
    A8
.a8
    lda #$8F
    sta INIDISP
    lda #$01
    sta NMITIMEN
    A16
.a16
    lda scene_id
    cmp #SC_ARENA
    beq @L8A73
    jmp @menu
@L8A73:
    A8
.a8
    lda #$63
    sta BG1SC                           ; arena: 64x64 map at $6000
    A16
    ; arena variant changes every 5 waves
.a16
    lda wave
    dec
    ldx #5
    jsr UDiv
    cmp #3
    bcc @vok
    lda #3
@vok:
    sta tmp2
    inc
    cmp gfx_set
    beq @aset
    sta gfx_set
    ; arena sprite sheet 2 (enemies, elites, digits) replaces the menu icon sheet
    lda #.loword(GfxObj2)
    sta tmp0
    lda #^GfxObj2
    sta tmp1
    ldy #$5000
    ldx #8192
    jsr DmaVram1
    lda tmp2
    asl
    tax
    lda ArenaBank,x
    sta tmp1
    lda ArenaTiles,x
    sta tmp0
    lda ArenaTileLen,x
    pha
    ldy #$0000
    plx
    jsr DmaVram1
    lda #132
    sta tmp1
    lda #.loword(ArenaBg2)
    sta tmp0
    ldy #$3000
    ldx #800
    jsr DmaVram1
    lda #^ArenaPal
    sta tmp1
    lda tmp2
    asl
    asl
    asl
    asl
    asl
    clc
    adc #.loword(ArenaPal)
    sta tmp0
    ldy #48
    ldx #32
    jsr DmaCgram1
    lda #.loword(ArenaPal)+128
    sta tmp0
    ldy #96
    ldx #32
    jsr DmaCgram1
@aset:
    lda tmp2
    asl
    tax
    lda ArenaBank,x
    sta tmp1
    lda ArenaMaps,x
    sta tmp0
    ldy #$6000
    ldx #8192
    jsr DmaVram1
    lda #^ArenaBg2Map
    sta tmp1
    lda #.loword(ArenaBg2Map)
    sta tmp0
    ldy #$7400
    ldx #2048
    jsr DmaVram1
    lda #$02
    sta cm_wsel                         ; colour math uses the sub screen ...
    lda #$A1
    sta cm_adsub                        ; ... SUBTRACTED from BG1 + backdrop: darkness vignette
    lda #$02
    sta ts_main
    lda #$20
    sta flash_mask
    lda #$15
    sta screen_tm
    stz bg2_x
    stz bg2_y
    lda #1
    sta arena_cm
    stz light_ph
    lda #40
    sta light_t                         ; a thunder strike announces every night
    jmp @L8C1D
@menu:
    stz arena_cm
    stz cam_x
    stz cam_y
    A8
.a8
    lda #$70
    sta BG1SC                           ; menus: 32x32 map at $7000
    A16
.a16
    lda #60
    sta anim_dst
    lda gfx_set
    beq @L8BA8
    stz gfx_set
    lda #.loword(GfxObj2M)
    sta tmp0
    lda #137
    sta tmp1
    ldy #$5000
    ldx #$2000
    jsr DmaVram1
    lda #.loword(GfxBg1)
    sta tmp0
    lda #129
    sta tmp1
    ldy #0
    ldx #$3EC0
    jsr DmaVram1
    lda #.loword(GfxBg2)
    sta tmp0
    lda #131
    sta tmp1
    ldy #$3000
    ldx #$13C0
    jsr DmaVram1
@L8BA8:
    lda scene_id
    asl
    tax
    lda D_8C29,x
    sta tmp0
    lda #131
    sta tmp1
    ldy #$7000
    ldx #2048
    jsr DmaVram1
    lda scene_id
    asl
    tax
    lda D_8C4F,x
    sta tmp0
    ldy #$7400
    ldx #2048
    jsr DmaVram1
    lda scene_id
    asl
    asl
    asl
    asl
    asl
    clc
    adc #.loword(Bg2Pals)
    sta tmp0
    ldy #48
    ldx #32
    jsr DmaCgram1
    lda scene_id
    asl
    asl
    asl
    asl
    asl
    clc
    adc #.loword(GfxBg2Pal)
    sta tmp0
    ldy #96
    ldx #32
    jsr DmaCgram1
    lda #2
    sta cm_wsel
    lda #97
    sta cm_adsub
    lda #2
    sta ts_main
    lda #224
    sta flash_mask
    lda #21
    sta screen_tm
    stz light_ph
    lda #200
    sta light_t
@L8C1D:
    stz flash_red
    A8
.a8
    lda #129
    sta NMITIMEN
    A16
.a16
    rts
D_8C29:
    .byte $00,$80,$00,$88,$00,$90
ArenaBank:
    .word ^Arena0Tiles, ^Arena1Tiles, ^Arena2Tiles, ^Arena3Tiles
ArenaTiles:
    .word .loword(Arena0Tiles), .loword(Arena1Tiles), .loword(Arena2Tiles), .loword(Arena3Tiles)
ArenaTileLen:
    .byte $00,$23,$20,$33,$60,$38,$20,$25
ArenaMaps:
    .word .loword(Arena0Map), .loword(Arena1Map), .loword(Arena2Map), .loword(Arena3Map)
D_8C4F:
    .word .loword(MapFog), .loword(MapEmbers), .loword(MapEmbers)
D_8C55:
    .byte $00,$04,$08,$0B,$03,$00,$00,$07,$0A,$06,$02,$00,$00

ArenaAnim:
.a16
.i16
    lda light_ph
    bne @L8C7A
    dec light_t
    bne @L8C9D
    lda #12
    sta light_ph
    lda #224
    sta flash_mask
    lda #10
    jsr PlaySfx
@L8C7A:
    dec light_ph
    ldx light_ph
    lda D_8C55,x
    and #$00FF
    sta flash_red
    lda light_ph
    bne @L8C9D
    stz flash_red
    lda #32
    sta flash_mask
    lda #900
    jsr RandN
    clc
    adc #900
    sta light_t
@L8C9D:
    lda frame
    and #$0001
    bne @L8CDA
    lda frame
    lsr
    lsr
    lsr
    and #$0007
    asl
    asl
    asl
    sta tmp0
    lda gfx_set
    dec
    bpl @L8CB9
    lda #0
@L8CB9:
    FIX
    clc
    adc tmp0
    tax
    ldy #0
@L8CC6:
    lda ArenaGlowTab,x
    sta anim_buf,y
    inx
    inx
    iny
    iny
    cpy #8
    bne @L8CC6
    lda #60
    bra @L8D28
@L8CDA:
    lda pdead
    bne @L8CEC
    lda hp
    asl
    clc
    adc hp
    cmp stats
    bcc @L8D03
@L8CEC:
    lda coop
    beq @L8D10
    lda P2(pdead)
    bne @L8D10
    lda P2(hp)
    asl
    clc
    adc P2(hp)
    cmp P2(stats)
    bcs @L8D10
@L8D03:
    lda frame
    lsr
    lsr
    and #$000F
    asl
    asl
    asl
    tax
    bra @L8D13
@L8D10:
    ldx #128
@L8D13:
    ldy #0
@L8D16:
    lda ArenaHeartTab,x
    sta anim_buf,y
    inx
    inx
    iny
    iny
    cpy #8
    bne @L8D16
    lda #96
@L8D28:
    sta anim_dst
    lda #1
    sta anim_req
    rts

MenuAnim:
    lda scene_id
    cmp #1
    bne @L8D3A
    jmp @L8DB0
@L8D3A:
    cmp #2
    bne @L8D42
    jmp @L8DE2
@L8D42:
    lda frame
    and #$0001
    bne @L8D4B
    inc bg2_x
@L8D4B:
    lda frame
    lsr
    lsr
    and #$001F
    asl
    asl
    asl
    tax
    ldy #0
@L8D59:
    lda MoonTab,x
    sta anim_buf,y
    inx
    inx
    iny
    iny
    cpy #8
    bne @L8D59
    lda #1
    sta anim_req
    lda light_ph
    bne @L8D80
    dec light_t
    bne @L8DAF
    lda #12
    sta light_ph
    lda #10
    jsr PlaySfx
@L8D80:
    dec light_ph
    ldx light_ph
    lda D_8C55,x
    and #$00FF
    sta flash_red
    stz cm_wsel
    lda #33
    sta cm_adsub
    lda light_ph
    bne @L8DAF
    stz flash_red
    lda #2
    sta cm_wsel
    lda #97
    sta cm_adsub
    lda #250
    jsr RandN
    clc
    adc #180
    sta light_t
@L8DAF:
    rts
@L8DB0:
    lda frame
    and #$0003
    bne @L8DB9
    dec bg2_y
@L8DB9:
    lda frame
    and #$0003
    bne @L8DE1
    lda #8
    jsr RandN
    asl
    asl
    asl
    tax
    ldy #0
@L8DCD:
    lda CandleTab,x
    sta anim_buf,y
    inx
    inx
    iny
    iny
    cpy #8
    bne @L8DCD
    lda #1
    sta anim_req
@L8DE1:
    rts
@L8DE2:
    dec bg2_y
    lda frame
    lsr
    lsr
    lsr
    and #$0003
    asl
    asl
    asl
    tax
    ldy #0
@L8DF3:
    lda RingTab,x
    sta anim_buf,y
    inx
    inx
    iny
    iny
    cpy #8
    bne @L8DF3
    lda #1
    sta anim_req
    rts
.include "gfx/anim.inc"

SetupTitle:
.a16
.i16
    jsr SetPalGame
    lda #0
    jsr PlayMusic
    lda #ST_TITLE
    sta state
    stz brightness
    lda #SC_TITLE
    jsr SceneLoad
    ; scatter blood drips
    ldx #0
@dr:
    lda #150
    jsr RandN
    clc
    adc #50
    sta drip_x,x
    lda #60
    jsr RandN
    clc
    adc #56
    xba
    sta drip_y,x
    stz drip_v,x
    inx
    inx
    cpx #12
    bne @dr
    jsr ClearBG3
    ldx #0
@L8FEC:
    lda TitleMap,x
    and #$00FF
    beq @L8FF7
    ora #$2400
@L8FF7:
    pha
    txa
    asl
    tay
    pla
    sta V_094C,y
    inx
    cpx #20
    bne @L8FEC
    ldx #0
@b:
    lda TitleMap+20,x
    and #$00FF
    beq @sp2
    ora #((1 << 10) | $2000)
@sp2:
    pha
    txa
    asl
    tay
    pla
    sta V_098C,y
    inx
    cpx #20
    bne @b
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8000)
    sta ptr
    ldx #294
    jsr S_8489
    lda #$2000
    sta txt_attr
    lda #.loword(Str_8014)
    sta ptr
    ldx #356
    jsr S_8489
    lda #$2000
    sta txt_attr
    lda #.loword(Str_802E)
    sta ptr
    ldx #388
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_804A)
    sta ptr
    ldx #550
    jsr S_8489
    lda wins
    pha
    lda #$3C00
    sta txt_attr
    lda #3
    sta num_w
    pla
    ldx #555
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_804F)
    sta ptr
    ldx #560
    jsr S_8489
    lda best_wave
    pha
    lda #$3C00
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #570
    jsr PrintNum
    stz menu_cur
    lda run_ok
    beq @L90A9
    lda #3
    sta menu_cur
@L90A9:
    jsr DrawTitleMenu
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8059)
    sta ptr
    ldx #807
    jsr S_8489
    rts

DrawTitleMenu:
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8067)
    sta ptr
    ldx #616
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8073)
    sta ptr
    ldx #648
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8086)
    sta ptr
    ldx #680
    jsr S_8489
    lda run_ok
    beq @L9118
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8094)
    sta ptr
    ldx #712
    jsr S_8489
    lda run_wave
    inc
    pha
    lda #$3C00
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #731
    jsr PrintNum
@L9118:
    lda menu_cur
    clc
    adc #19
    asl
    asl
    asl
    asl
    asl
    clc
    adc #8
    tax
    lda #((1 << 10) | $2000)
    sta txt_attr
    lda #62
    jsr PutChar
    ; highlight the chosen line
    lda menu_cur
    asl
    tay
    lda TitleMenuStr,y
    pha
    lda menu_cur
    clc
    adc #19
    asl
    asl
    asl
    asl
    asl
    clc
    adc #11
    tax
    pla
    jmp PrintPtr
TitleMenuStr:
    .word .loword(StrTM0), .loword(StrTM1), .loword(Str_86DE), .loword(Str_86E9)

StTitle:
.a16
.i16
    jsr MenuAnim
    jsr OamBegin
    ; the Rot King looms in the sky while lightning strikes
    lda flash_red
    beq @nk
    lda #8
    sta o_x
    lda #108
    sta o_y
    lda #$3622
    sta o_ta
    jsr OamPut16
    lda #24
    sta o_x
    lda #$3624
    sta o_ta
    jsr OamPut16
    lda #124
    sta o_y
    lda #$3628
    sta o_ta
    jsr OamPut16
    lda #8
    sta o_x
    lda #$3626
    sta o_ta
    jsr OamPut16
    ; bats circling the blood moon
@nk:
    ldx #0
@bat:
    stx tmp7
    lda frame
    ldy BatSpd,x
@bs:
    dey
    beq @bsd
    clc
    adc frame
    bra @bs
@bsd:
    clc
    adc BatOfs,x
    and #$00FF
    sta o_x
    lda frame
    asl
    clc
    adc BatOfs,x
    lsr
    and #63
    tay
    lda SinTab,y
    and #$00FF
    clc
    adc BatY,x
    sta o_y
    lda frame
    lsr
    lsr
    lsr
    clc
    adc tmp7
    and #1
    asl
    clc
    adc #$32EC
    sta o_ta
    jsr OamPut16
    ldx tmp7
    inx
    inx
    cpx #8
    bne @bat
    ; the hero on the hill, pests crawling along the graves
    lda #200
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
    adc #170
    sta o_y
    lda frame
    and #$0010
    lsr
    lsr
    lsr
    ora #$3000
    sta o_ta
    jsr OamPut16
    lda frame
    and #$00FF
    sta o_x
    lda #182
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
    adc #120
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
    ; blood dripping from the logo (8x8)
    ldx #0
@dp:
    lda drip_v,x
    clc
    adc #10
    sta drip_v,x
    clc
    adc drip_y,x
    sta drip_y,x
    xba
    and #$00FF
    cmp #128
    bcc @dok
    stx tmp7
    lda #150
    jsr RandN
    clc
    adc #50
    ldx tmp7
    sta drip_x,x
    lda #$3800
    sta drip_y,x
    stz drip_v,x
    lda #56
@dok:
    sta o_y
    lda drip_x,x
    sta o_x
    lda #$3442
    sta o_ta
    stx tmp7
    jsr OamPut8
    ldx tmp7
    inx
    inx
    cpx #12
    bne @dp
    ; red eyes blinking between the graves
    ldx #0
@ey:
    lda frame
    clc
    adc EyeOfs,x
    and #$00FF
    cmp #110
    bcs @en
    and #$001F
    cmp #3
    bcc @en
    lda EyeX,x
    sta o_x
    lda EyeY,x
    sta o_y
    lda #$325F
    sta o_ta
    stx tmp7
    jsr OamPut8
    ldx tmp7
@en:
    inx
    inx
    cpx #8
    bne @ey
    jsr OamEnd
    lda joy_new
    and #BTN_SEL
    beq @nch
    lda #SFX_MENU
    jsr PlaySfx
    jmp SetupChal
@nch:
    lda joy_new
    and #BTN_DOWN
    beq @ntd
    lda menu_cur
    inc
    ldx run_ok
    beq @t3
    cmp #4
    bcc @tm
    lda #0
    bra @tm
@t3:
    cmp #3
    bcc @tm
    lda #0
    bra @tm
@ntd:
    lda joy_new
    and #BTN_UP
    beq @ntu
    lda menu_cur
    dec
    bpl @tm
    lda #2
    ldx run_ok
    beq @tm
    lda #3
@tm:
    sta menu_cur
    lda #SFX_MENU
    jsr PlaySfx
    jsr DrawTitleMenu
    ; X = sound test (cycle through all songs)
@ntu:
    lda joy_new
    and #BTN_X
    beq @nst
    lda cur_song
    inc
    cmp #21
    bcc @st
    lda #0
@st:
    jsr PlayMusic
    lda #$3400
    sta txt_attr
    lda #.loword(Str_80A7)
    sta ptr
    ldx #745
    jsr S_8489
    lda cur_song
    pha
    lda #$3C00
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #756
    jsr PrintNum
@nst:
    lda joy_new
    and #(BTN_START|BTN_A)
    beq @L939F
    lda frame
    eor rng
    ora #1
    sta rng
    lda #SFX_MENU
    jsr PlaySfx
    lda menu_cur
    cmp #3
    bne @ncn
    jmp ResumeRun
@ncn:
    cmp #2
    bne @ntc
    jmp SetupChal
@ntc:
    sta coop_pre
    stz menu_cur
    jmp SetupChar
@L939F:
    rts
BobTbl: .byte 0,1,2,3,3,2,1,0
BatSpd: .word 1, 2, 1, 2
BatOfs: .word 0, 90, 170, 40
BatY: .word 14, 30, 60, 84
EyeOfs: .word 0, 70, 140, 200
EyeX: .word 44, 98, 150, 230
EyeY: .word 162, 166, 158, 168

ResumeRun:
.a16
.i16
    jsr RunLoad                         ; (the save stays resumable until the next wave starts)
    stz run_ok
    stz ach_new
    stz gfx_set
    jsr SetPalGame
    lda run_flag
    cmp #3
    bne @lv
    jmp ResumeShop                      ; back into the very same shop
@lv:
    jmp AfterWave

; ================================================================ CHARACTER SELECT
SetupChar:
    lda #1
    sta state
    stz brightness
    lda #0
    jsr SceneLoad
    lda #$FFFF
    sta last_page
    lda coop_pre
    sta coop
    stz coop_pre
    stz menu_cur2

DrawChar:
    jsr ClearBG3
    ; palette block for the visible page
    lda menu_cur
    ldx #6
    jsr UDiv
    cmp last_page
    beq @L9430
    sta last_page
    xba
    clc
    adc #.loword(GfxPalCharSel)
    sta cgram_src
    lda #1
    sta cgram_req
@L9430:
    lda #$2400
    sta txt_attr
    lda #.loword(Str_80B2)
    sta ptr
    ldx #72
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_80C3)
    sta ptr
    ldx #134
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_80C5)
    sta ptr
    ldx #153
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_80C7)
    sta ptr
    ldx #138
    jsr S_8489
    lda last_page
    inc
    pha
    lda #$2000
    sta txt_attr
    lda #1
    sta num_w
    pla
    ldx #143
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_80CC)
    sta ptr
    ldx #144
    jsr S_8489
    lda menu_cur
    asl
    tay
    sty tmp1
    lda menu_cur
    jsr S_8896
    bcc @L94B6
    lda #$3000
    sta txt_attr
    lda #.loword(Str_80D2)
    sta ptr
    ldx #332
    jsr S_8489
    bra @L94C6
@L94B6:
    lda #$2400
    sta txt_attr
    ldy tmp1
    lda D_F7F8,y
    ldx #331
    jsr PrintPtr
@L94C6:
    lda menu_cur
    jsr S_8896
    bcc @L9528
    lda #$2800
    sta txt_attr
    lda #.loword(Str_80D9)
    sta ptr
    ldx #418
    jsr S_8489
    ldy tmp1
    lda D_F888,y
    asl
    tay
    sty tmp3
    lda #$2400
    sta txt_attr
    lda D_FA18,y
    ldx #483
    jsr PrintPtr
    lda #$2000
    sta txt_attr
    ldy tmp3
    lda D_FA38,y
    ldx #515
    jsr PrintPtr
    lda #$3000
    sta txt_attr
    lda #.loword(Str_80F6)
    sta ptr
    ldx #578
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8114)
    sta ptr
    ldx #610
    jsr S_8489
    jmp @L9679
@L9528:
    lda #$2C00
    sta txt_attr
    ldy tmp1
    ldx #419
    lda D_F810,y
    jsr PrintPtr
    ldy tmp1
    ldx #451
    lda D_F828,y
    jsr PrintPtr
    lda #$2400
    sta txt_attr
    lda #.loword(Str_812B)
    sta ptr
    ldx #515
    jsr S_8489
    lda #$2000
    sta txt_attr
    ldy tmp1
    lda CharWeapon,y
    asl
    tay
    lda WpnNames,y
    ldx #528
    jsr PrintPtr
    lda menu_cur
    asl
    asl
    asl
    asl
    sta tmp2
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8138)
    sta ptr
    ldx #579
    jsr S_8489
    ldy tmp2
    lda CharStats,y
    pha
    lda #$2000
    sta txt_attr
    lda #3
    sta num_w
    pla
    ldx #586
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_813F)
    sta ptr
    ldx #592
    jsr S_8489
    ldy tmp1
    lda CharSpeed,y
    ldx #10
    jsr UDiv
    pha
    lda #$2000
    sta txt_attr
    lda #3
    sta num_w
    pla
    ldx #600
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8145)
    sta ptr
    ldx #611
    jsr S_8489
    ldy tmp2
    lda D_F8D8,y
    pha
    lda #$2000
    sta txt_attr
    lda #3
    sta num_w
    pla
    ldx #618
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_814B)
    sta ptr
    ldx #624
    jsr S_8489
    ldy tmp2
    lda D_F8D2,y
    asl
    sta tmp3
    asl
    asl
    clc
    adc tmp3
    pha
    lda #$2000
    sta txt_attr
    lda #3
    sta num_w
    pla
    ldx #631
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8152)
    sta ptr
    ldx #634
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8154)
    sta ptr
    ldx #643
    jsr S_8489
    ldy tmp2
    lda D_F8DA,y
    pha
    lda #$2000
    sta txt_attr
    lda #3
    sta num_w
    pla
    ldx #650
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_815A)
    sta ptr
    ldx #656
    jsr S_8489
    ldy tmp1
    lda CharDash,y
    pha
    lda #$2000
    sta txt_attr
    lda #3
    sta num_w
    pla
    ldx #664
    jsr PrintNum
@L9679:
    lda coop
    bne @L9691
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8162)
    sta ptr
    ldx #675
    jsr S_8489
    jmp @L9717
@L9691:
    lda #$3400
    sta txt_attr
    lda #.loword(Str_817D)
    sta ptr
    ldx #675
    jsr S_8489
    lda #$2400
    sta txt_attr
    lda menu_cur
    ldx #6
    jsr UDiv
    lda div_rem
    asl
    tay
    lda D_9B84,y
    clc
    adc #290
    pha
    tax
    lda #49
    jsr PutChar
    pla
    inc
    tax
    lda #80
    jsr PutChar
    lda #$3400
    sta txt_attr
    lda menu_cur2
    ldx #6
    jsr UDiv
    cmp last_page
    beq @L96EF
    lda #$3400
    sta txt_attr
    lda #.loword(Str_819B)
    sta ptr
    ldx #315
    jsr S_8489
    bra @L9717
@L96EF:
    lda div_rem
    asl
    tay
    lda D_9B84,y
    clc
    adc #290
    ldx menu_cur2
    cpx menu_cur
    bne @L9706
    clc
    adc #32
@L9706:
    pha
    tax
    lda #50
    jsr PutChar
    pla
    inc
    tax
    lda #80
    jsr PutChar
@L9717:
    lda #$3400
    sta txt_attr
    lda #.loword(Str_819F)
    sta ptr
    ldx #739
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_81BA)
    sta ptr
    ldx #803
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_81D6)
    sta ptr
    ldx #867
    jsr S_8489
    lda wins
    pha
    lda #$3C00
    sta txt_attr
    lda #3
    sta num_w
    pla
    ldx #877
    jsr PrintNum
    rts

S_975D:
    jsr MenuAnim
    lda joy2_new
    and #$1000
    beq @L977B
    lda coop
    bne @L977B
    lda #1
    sta coop
    lda #5
    jsr PlaySfx
    jsr DrawChar
@L977B:
    lda coop
    beq @L97AF
    lda joy2_new
    and #$0300
    beq @L97AF
    and #$0100
    beq @L979A
    lda menu_cur2
    inc
    cmp #12
    bcc @L97A3
    lda #0
    bra @L97A3
@L979A:
    lda menu_cur2
    dec
    bpl @L97A3
    lda #11
@L97A3:
    sta menu_cur2
    lda #9
    jsr PlaySfx
    jsr DrawChar
@L97AF:
    jsr OamBegin
    lda last_page
    asl
    sta tmp5
    asl
    clc
    adc tmp5
    sta tmp5
    lda #0
    sta tmp0
@L97C2:
    lda tmp0
    asl
    tay
    lda D_9B78,y
    sta o_x
    lda #56
    sta o_y
    lda tmp0
    clc
    adc tmp5
    sta tmp6
    cmp menu_cur
    bne @L97F4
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
@L97F4:
    lda tmp6
    jsr S_8896
    bcc @L9800
    lda #3584
    bra @L9803
@L9800:
    lda D_9B90,y
@L9803:
    ora #$3000
    sta o_ta
    jsr OamPut16
    inc tmp0
    lda tmp0
    cmp #6
    bne @L97C2
    jsr OamEnd
    lda joy_new
    and #$0100
    beq @L9836
    lda menu_cur
    inc
    cmp #12
    bcc @L982A
    lda #0
@L982A:
    sta menu_cur
    lda #9
    jsr PlaySfx
    jmp DrawChar
@L9836:
    lda joy_new
    and #$0200
    beq @L9852
    lda menu_cur
    dec
    bpl @L9846
    lda #11
@L9846:
    sta menu_cur
    lda #9
    jsr PlaySfx
    jmp DrawChar
@L9852:
    lda joy_new
    and #$1080
    beq @L9881
    lda menu_cur
    jsr S_8896
    bcc @L9867
    lda #4
    jmp PlaySfx
@L9867:
    lda menu_cur2
    sta char2
    jsr S_8896
    bcc @L9878
    lda menu_cur
    sta char2
@L9878:
    lda #5
    jsr PlaySfx
    jmp SetupDanger
@L9881:
    rts

SetupDanger:
    lda #ST_DANGER
    sta state
    lda danger
    cmp #6
    bcc @dk
    stz danger
@dk:
    jsr SetPalMenu

DrawDanger:
    jsr ClearBG3
    jsr OamBegin
    lda #$2400
    sta txt_attr
    lda #.loword(Str_81E0)
    sta ptr
    ldx #71
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_81F2)
    sta ptr
    ldx #130
    jsr S_8489
    lda #0
    sta tmp0
@l:
    lda tmp0
    asl
    asl
    asl
    sta tmp1
    asl
    asl
    clc
    adc tmp1                            ; *40
    clc
    adc #20
    sta o_x
    lda #64
    sta o_y
    lda tmp0
    asl
    tax
    lda DangerTier,x
    sta icon_tier
    lda tmp0
    jsr DangerOpen
    bcs @lk
    lda #42                             ; skull icon
    bra @ic
@lk:
    lda #$FFFF                          ; empty frame = locked
@ic:
    jsr DrawIcon
    ; number under the icon
    lda tmp0
    asl
    tax
    lda DangerTier,x
    asl
    tax
    lda TierAttr,x
    sta txt_attr
    lda tmp0
    jsr DangerOpen
    bcc @nc
    lda #((4 << 10) | $2000)
    sta txt_attr
@nc:
    lda tmp0
    cmp danger
    bne @nsel
    lda #((1 << 10) | $2000)
    sta txt_attr
@nsel:
    lda o_x
    lsr
    lsr
    lsr
    inc
    clc
    adc #(11*32)
    tax
    lda tmp0
    clc
    adc #48
    jsr PutChar
    inc tmp0
    lda tmp0
    cmp #6
    bne @l
    ; cursor under the chosen skull
    lda danger
    asl
    asl
    clc
    adc danger                          ; *5
    clc
    adc #(13*32+3)
    tax
    lda #((1 << 10) | $2000)
    sta txt_attr
    lda #42
    jsr PutChar
    ; description of the selected danger: the cumulative list of modifiers
    lda danger
    jsr DangerOpen
    bcc @L9959
    jmp @L9A0D
@L9959:
    lda danger
    bne @mods
    lda #$2000
    sta txt_attr
    lda #.loword(Str_820E)
    sta ptr
    ldx #482
    jsr S_8489
    jmp @L99E8
@mods:
    lda #1
    sta tmp0
@ml:
    lda tmp0
    asl
    tay
    lda DangerMod,y
    pha
    lda tmp0
    cmp danger
    bne @mc
    lda #((1 << 10) | $2000)            ; the newest modifier in fire colours
    bra @ma
@mc:
    lda #((0 << 10) | $2000)
@ma:
    sta txt_attr
    lda tmp0
    clc
    adc #14
    asl
    asl
    asl
    asl
    asl
    clc
    adc #2
    tax
    pla
    jsr PrintPtr
    inc tmp0
    lda tmp0
    cmp danger
    bcc @ml
    beq @ml
    lda #$2800
    sta txt_attr
    lda #.loword(Str_821B)
    sta ptr
    ldx #642
    jsr S_8489
    lda danger
    asl
    tay
    lda DangerPct,y
    pha
    lda #$2800
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #652
    jsr PrintNum
    lda #$2800
    sta txt_attr
    lda #.loword(Str_8226)
    sta ptr
    ldx #654
    jsr S_8489
@L99E8:
    lda #$2C00
    sta txt_attr
    lda #.loword(Str_8237)
    sta ptr
    ldx #706
    jsr S_8489
    lda #((7 << 10) | $2000)
    sta txt_attr
    lda danger
    asl
    tay
    lda DangerReward,y
    ldx #(22*32+22)
    jsr PrintPtr
    bra @L9A3D
@L9A0D:
    lda #$2800
    sta txt_attr
    lda #.loword(Str_824B)
    sta ptr
    ldx #482
    jsr S_8489
    lda #$2000
    sta txt_attr
    lda #.loword(Str_8253)
    sta ptr
    ldx #514
    jsr S_8489
    lda #$2000
    sta txt_attr
    lda #.loword(Str_826D)
    sta ptr
    ldx #546
    jsr S_8489
@L9A3D:
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8288)
    sta ptr
    ldx #803
    jsr S_8489
    lda endless
    beq @L9A64
    lda #$3800
    sta txt_attr
    lda #.loword(Str_82A1)
    sta ptr
    ldx #828
    jsr S_8489
    bra @L9A74
@L9A64:
    lda #$2800
    sta txt_attr
    lda #.loword(Str_82A4)
    sta ptr
    ldx #828
    jsr S_8489
@L9A74:
    lda #$3400
    sta txt_attr
    lda #.loword(Str_82A8)
    sta ptr
    ldx #771
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_82C3)
    sta ptr
    ldx #835
    jsr S_8489
    jsr OamEnd
    rts

; A = danger level -> carry clear if unlocked
DangerOpen:
    tax
    beq @ok
    dex
    txa
    asl
    tax
    lda DangerAch,x
    and ach
    bne @ok
    sec
    rts
@ok:
    clc
    rts

StDanger:
    jsr MenuAnim
    lda joy_new
    and #BTN_RIGHT
    beq @nr
    lda danger
    inc
    cmp #6
    bcc @r1
    lda #0
@r1:
    sta danger
    lda #SFX_MENU
    jsr PlaySfx
    jmp DrawDanger
@nr:
    lda joy_new
    and #BTN_LEFT
    beq @nl
    lda danger
    dec
    bpl @l1
    lda #5
@l1:
    sta danger
    lda #SFX_MENU
    jsr PlaySfx
    jmp DrawDanger
@nl:
    lda joy_new
    and #$2000
    beq @nsl
    lda endless
    eor #1
    sta endless
    jsr SaveEndlessPref
    lda #SFX_MENU
    jsr PlaySfx
    jmp DrawDanger
@nsl:
    lda joy_new
    and #BTN_B
    beq @nb
    lda #SFX_MENU
    jsr PlaySfx
    lda #ST_CHAR
    sta state
    lda #$FFFF
    sta last_page
    jmp DrawChar
@nb:
    lda joy_new
    and #(BTN_A|BTN_START)
    beq @x
    lda danger
    jsr DangerOpen
    bcc @go
    lda #SFX_HURT
    jmp PlaySfx
@go:
    lda #SFX_LEVEL
    jsr PlaySfx
    jmp NewGame
@x:
    rts
DangerTier: .word 1, 1, 2, 3, 3, 4
DangerPct: .word 0, 8, 18, 32, 50, 80
DangerAch: .word $0020, $0040, $0080, $0100, $0200
DangerMod:
    .word 0, .loword(Str_86F2), .loword(Str_8705), .loword(Str_871E)
    .word .loword(Str_8733), .loword(Str_8751)
DangerReward:
    .word .loword(Str_876B), .loword(Str_8773), .loword(Str_877B), .loword(Str_8782)
    .word .loword(Str_878A), .loword(Str_8795)
D_9B78:
    .byte $10,$00,$38,$00,$60,$00,$88,$00,$B0,$00,$D8,$00
D_9B84:
    .byte $01,$00,$06,$00,$0B,$00,$10,$00,$15,$00,$1A,$00
D_9B90:
    .byte $00,$00,$00,$02,$00,$04,$00,$06,$00,$08,$00,$0A

NewGame:
.a16
.i16
    jsr RunErase

StWin:
    lda menu_cur
    sta char_id
    ; danger modifiers
    lda danger
    asl
    tax
    lda DangerPct,x
    sta hp_pct
    ldx coop
    beq @cd
    clc
    adc #10                             ; two spuds: horrors hit 10% harder (and have +25% health)
@cd:
    sta dmg_pct
    stz elite_mask
    lda danger
    cmp #2
    bcc @nel
    cmp #4
    bcs @three
    lda #2
    jsr RandN
    clc
    adc #11
    jsr SetEliteBit
    bra @nel
@three:
    lda #2
    jsr RandN
    clc
    adc #11
    jsr SetEliteBit
    lda #2
    jsr RandN
    clc
    adc #14
    jsr SetEliteBit
    lda #2
    jsr RandN
    clc
    adc #17
    jsr SetEliteBit
    ; player 1's husk and build
@nel:
    stz char_attr
    lda char_id
    jsr InitBuild
    lda coop
    beq @solo
    ; player 2's husk and build (own stats, souls, weapons and shop)
    jsr SwapPlayers
    lda #$0A00
    sta char_attr
    lda char2
    jsr InitBuild
    jsr SwapPlayers
@solo:
    stz kills
    lda #1
    sta wave
    jmp L_9E23

; A = husk id; sets up the active player's build for a new run
; A = husk id; sets up the active player's build for a new run
InitBuild:
    sta pchar
    asl
    tay
    lda CharTrait,y
    sta ptrait
    lda CharSpeed,y
    sta base_speed
    lda CharDash,y
    sta dash_cd_base
    lda CharWeapon,y
    sta w_id
    lda #1
    sta w_tier
    lda #$FFFF
    sta V_19FE
    sta V_1A00
    sta V_1A02
    sta V_1A04
    sta V_1A06
    lda CharLuck,y
    sta luck
    lda pchar
    asl
    asl
    asl
    asl
    tay
    ldx #0
@cs:
    lda CharStats,y
    sta stats,x
    iny
    iny
    inx
    inx
    cpx #16
    bne @cs
    lda #20
    sta starch
    lda #12
    jsr AchOpen
    bcs @nb12
    lda #30
    sta starch                          ; slaughter bonus
@nb12:
    lda #15
    jsr AchOpen
    bcs @nb15
    lda #2
    sta w_tier                          ; forgemaster bonus
@nb15:
    stz uniq
    stz vamp_cnt
    stz cr_hp
    stz cr_rg
    stz cr_wave
    stz lv_rg
    ldx #0
@sb:
    stz setb,x
    inx
    inx
    cpx #16
    bne @sb

NextWave:
    jsr ShopUnswap
    stz xp
    stz level
    stz pending
    stz shop_msg
    lda #14
    sta xp_need
    ldx #0
@ol:
    stz off_lock,x
    stz off_sold,x
    inx
    inx
    cpx #8
    bne @ol
    rts

; A = wave -> set its bit in elite_mask
SetEliteBit:
    tax
    lda #1
@L9CEE:
    dex
    beq @L9CF4
    asl
    bra @L9CEE
@L9CF4:
    ora elite_mask
    sta elite_mask
    rts

S_9CFB:
    bpl @L9D12
    eor #$FFFF
    inc
    xba
    ora tmp3
    jsr UMul
    PIX
    eor #$FFFF
    inc
    rts
@L9D12:
    xba
    ora tmp3
    jsr UMul
    PIX
    rts
D_9D1F:
    .byte $40,$00,$3B,$00,$2D,$00,$18,$00,$00,$00,$E8,$FF,$D3,$FF,$C5,$FF
    .byte $C0,$FF,$C5,$FF,$D3,$FF,$E8,$FF,$00,$00,$18,$00,$2D,$00,$3B,$00
D_9D3F:
    .byte $00,$00,$18,$00,$2D,$00,$3B,$00,$40,$00,$3B,$00,$2D,$00,$18,$00
    .byte $00,$00,$E8,$FF,$D3,$FF,$C5,$FF,$C0,$FF,$C5,$FF,$D3,$FF,$E8,$FF

InitPlayer:
.a16
.i16
    sta tmp0
    FIX
    sta px
    lda tmp0
    clc
    adc #8
    sta pcx
    lda #$4100
    sta py
    lda #268
    sta pcy
    lda stats
    sta hp
    lda #1
    sta face_x
    stz face_y
    stz face_left
    stz inv_timer
    stz dash_timer
    stz dash_cd
    stz regen_timer
    stz pdead
    stz moving
    lda #$FFFF
    sta near_idx
    ldx #0
@w:
    lda #30
    sta w_cd,x
    stz w_kick,x
    inx
    inx
    cpx #12
    bne @w
    jmp ComputeDerived

; move speed
ComputeDerived:
    lda STAT_SPD
    asl
    asl
    asl
    sta tmp0
    asl
    clc
    adc tmp0                            ; *24
    clc
    adc base_speed
    cmp #96
    bpl @s1
    lda #96
@s1:
    sta move_speed
    ; regen interval = 360 / regen
    lda STAT_REGEN
    beq @nr
    bmi @nr
    cmp #200
    bcc @rg
    lda #200
@rg:
    tax
    lda #480
    jsr UDiv
    cmp #20
    bcs @r2
    lda #20
@r2:
    sta regen_int
    bra @reach
@nr:
    lda #0
    sta regen_int
@reach:
    lda STAT_REACH
    bpl @rp
    lda #0
@rp:
    cmp #10
    bcc @L9E13
    lda #10
@L9E13:
    sta tmp0
    asl
    clc
    adc tmp0
    asl
    asl
    clc
    adc #28
    sta reach_px
    rts

L_9E23:
    jsr SetPalGame
    ; arena music: Game Loop A, Game Loop B, Electro Horror A, Electro Horror B, Neuropath in turn
    lda wave
    dec
@sm:
    cmp #NUM_STAGE_SONGS
    bcc @so
    sbc #NUM_STAGE_SONGS
    bra @sm
@so:
    clc
    adc #16
    jsr PlayMusic
    lda #2
    sta state
    stz brightness
    lda #3
    jsr SceneLoad
    stz paused
    stz V_1914
    stz flash_red
    jsr ClearEntities
    lda coop
    bne @two
    lda #248
    jsr InitPlayer
    bra @pdone
@two:
    lda #228
    jsr InitPlayer
    jsr SwapPlayers
    lda #268
    jsr InitPlayer
    jsr SwapPlayers
@pdone:
    jsr UpdateCamera
    lda tmp0
    sta cam_x
    lda tmp1
    sta cam_y
    lda #10
    sta bar_w
    ; wave kind: 0 normal, 1 elite, 2 horde, 3 final
    stz wave_kind
    lda wave
    cmp #LAST_WAVE
    bne @nfinal
    lda #3
    sta wave_kind
    bra @kd
@nfinal:
    cmp #(LAST_WAVE+1)
    bcc @L9EA8
    and #3
    bne @kd
    lda #1
    sta wave_kind                       ; endless: an elite every fourth night
    bra @kd
@L9EA8:
    tax
    lda #1
@eb:
    dex
    beq @ed
    asl
    bra @eb
@ed:
    and elite_mask
    beq @kd
    lda #10
    jsr RandN
    cmp #6
    bcs @horde
    lda #1
    sta wave_kind
    bra @kd
@horde:
    lda #2
    sta wave_kind
    ; wave length = min(20 + 5*(wave-1), 60)
@kd:
    lda wave
    dec
    asl
    asl
    sta tmp0
    lda wave
    dec
    clc
    adc tmp0
    clc
    adc #20
    cmp #60
    bcc @wl
    lda #60
@wl:
    sta wave_sec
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
    lda #16
    jsr RandN
    tax
    lda EventPick,x
    and #$00FF
    sta weather
    cmp #EV_SWARM
    bne @nw4
    lda wave
    cmp #3
    bcs @wd
    stz weather
@nw4:
    lda weather
    cmp #EV_DARK
    bne @nw5
    lda wave
    cmp #4
    bcs @wd
    stz weather
@nw5:
    lda weather
    cmp #EV_KEG
    bne @wd
    lda wave
    cmp #6
    bcs @wd
    stz weather
@wd:
    stz weather_haste
    lda weather
    cmp #2
    bne @nh
    lda #25
    sta weather_haste
@nh:
    stz win_timer
    lda #$FFFF
    sta boss_idx
    jsr IsBossWave
    bcs @L9F78
    jmp @LA003
@L9F78:
    jsr FindFreeEnemy
    stx boss_idx
    lda wave_kind
    cmp #1
    bne @king
    lda #6
    jsr RandN
    clc
    adc #14                             ; one of the six elites
    bra @sp
@king:
    lda #3
@sp:
    jsr SpawnEnemyType
    stz elite_t
    ldx boss_idx
    lda wave_kind
    cmp #3
    bne @nfinal2
    bra @nfin0
    ; elites before wave 13 start at 75% health
@nfinal2:
    lda wave
    cmp #13
    bcs @L9FF6
    lda e_hp,x
    lsr
    lsr
    sta tmp0
    lda e_hp,x
    sec
    sbc tmp0
    sta e_hp,x
    bra @L9FF6
@nfin0:
    lda e_hp,x
    asl
    sta e_hp,x                          ; the final Rot King has double health
    lda danger
    cmp #5
    bne @L9FF6
    lda e_hp,x
    lsr
    lsr
    sta tmp0
    lda e_hp,x
    sec
    sbc tmp0
    sta e_hp,x
    jsr FindFreeEnemy
    lda #3
    jsr SpawnEnemyType
    ldy boss_idx
    lda e_hp,y
    sta e_hp,x
    ldx boss_idx
@L9FF6:
    lda e_hp,x
    ldx #100
    jsr UDiv
    inc
    sta boss_max100
@LA003:
    jsr DrawPlayScreen
    rts

IsBig:
    phy
    asl
    tay
    lda EtFlag,y
    ply
    and #$0020
    cmp #32
    rts

IsBossWave:
    lda wave_kind
    cmp #1
    beq @LA024
    cmp #3
    beq @LA024
    clc
    rts
@LA024:
    sec
    rts

ClearEntities:
    ldx #0
@LA029:
    stz V_1716,x
    inx
    inx
    cpx #16
    bne @LA029
    ldx #0
@LA036:
    stz ex_t,x
    stz ex_dmg,x
    inx
    inx
    cpx #8
    bne @LA036
    ldx #0
@LA046:
    stz e_scared,x
    inx
    inx
    cpx #64
    bne @LA046
    ldx #0
@LA053:
    stz eb_life,x
    inx
    inx
    cpx #32
    bne @LA053
    ldx #0
    lda #$FFFF
@LA063:
    sta e_type,x
    inx
    inx
    cpx #64
    bne @LA063
    ldx #0
@LA070:
    stz b_life,x
    inx
    inx
    cpx #48
    bne @LA070
    ldx #0
@LA07D:
    stz p_type,x
    inx
    inx
    cpx #64
    bne @LA07D
    rts

DrawPlayScreen:
    jsr ClearBG3
    lda coop
    bne @LA0F2
    lda #$2000
    sta txt_attr
    lda #.loword(Str_82D8)
    sta ptr
    ldx #33
    jsr S_8489
    lda #$2000
    sta txt_attr
    lda #.loword(Str_82DB)
    sta ptr
    ldx #39
    jsr S_8489
    lda #$2000
    sta txt_attr
    lda #.loword(Str_82DD)
    sta ptr
    ldx #65
    jsr S_8489
    lda #$2000
    sta txt_attr
    lda #.loword(Str_82E0)
    sta ptr
    ldx #82
    jsr S_8489
    lda #$2000
    sta txt_attr
    lda #.loword(Str_82E5)
    sta ptr
    ldx #90
    jsr S_8489
    lda #$3C00
    sta txt_attr
    lda #.loword(Str_82E7)
    sta ptr
    ldx #58
    jsr S_8489
    bra @LA112
@LA0F2:
    lda #$2000
    sta txt_attr
    lda #.loword(Str_82E9)
    sta ptr
    ldx #97
    jsr S_8489
    lda #$2000
    sta txt_attr
    lda #.loword(Str_82EE)
    sta ptr
    ldx #103
    jsr S_8489
@LA112:
    lda #$2400
    sta txt_attr
    lda #.loword(Str_82F0)
    sta ptr
    ldx #396
    jsr S_8489
    lda wave
    pha
    lda #$2400
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #401
    jsr PrintNum
    lda wave_kind
    beq @nb
    cmp #3
    beq @LA16A
    cmp #2
    beq @LA158
    lda #$2800
    sta txt_attr
    lda #.loword(Str_82F5)
    sta ptr
    ldx #452
    jsr S_8489
    bra @w
@LA158:
    lda #$2800
    sta txt_attr
    lda #.loword(Str_8310)
    sta ptr
    ldx #455
    jsr S_8489
    bra @w
@LA16A:
    lda danger
    cmp #5
    beq @LA187
    lda #$2800
    sta txt_attr
    lda #.loword(Str_8325)
    sta ptr
    ldx #451
    jsr S_8489
    jsr NoClock
    bra @w
@LA187:
    lda #$2800
    sta txt_attr
    lda #.loword(Str_833F)
    sta ptr
    ldx #450
    jsr S_8489
    jsr NoClock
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
    ldx #(14*32+3)
    jsr PrintPtr
@w:
    lda weather
    asl
    tay
    lda WeatherShort,y
    beq @x
    pha
    lda #((5 << 10) | $2000)
    sta txt_attr
    pla
    ldx coop
    bne @cw
    ldx #(3*32+7)
    jsr PrintPtr
    rts
@cw:
    ldx #(3*32+27)
    jsr PrintPtr
@x:
    rts

; ================================================================ DARKNESS EVENT
; Each spud carries a circle of light: HDMA writes the colour window edges per scanline
; (window 1 = player 1 plus the HUD band, window 2 = player 2) and colour math clips
; everything outside the windows to black.
DarkOn:
    lda #1
    sta dark_on
    A8
.a8
    lda #$01
    sta DMAP6
    sta DMAP7                           ; HDMA mode 1: two registers per line
    lda #$26
    sta BBAD6                           ; -> WH0/WH1
    lda #$28
    sta BBAD7                           ; -> WH2/WH3
    lda #$7E
    sta A1B6
    sta A1B7
    stz WOBJLOG                         ; window logic: OR
    lda #$20
    ldx coop
    beq @w1
    lda #$A0
@w1:
    sta WOBJSEL                         ; colour window: W1 (+ W2 in co-op)
    A16
.a16
    lda #$40
    sta dark_wsel                       ; clip to black outside the colour window
    jmp DarkUpdate

DarkOff:
    stz dark_on
    stz dark_wsel
    A8
.a8
    stz WOBJSEL
    A16
.a16
    rts

DarkUpdate:
    lda dark_buf
    eor #$0400
    sta dark_buf
    ; window 1: HUD band + player 1
    lda pcx
    sec
    sbc cam_x
    sta tmp0
    lda pcy
    sec
    sbc cam_y
    sta tmp1
    lda pdead
    beq @a
    lda #$FC00
    sta tmp1                            ; a dead spud has no light
@a:
    lda #1
    sta tmp2
    lda dark_buf
    clc
    adc #$2000
    tax
    jsr DarkTable
    lda dark_buf
    clc
    adc #$2000
    sta dark_a6
    ; window 2: player 2 (or nothing)
    lda #$FC00
    sta tmp1
    ; co-op: two builds to feed, so every other kill drops an extra soul
    lda coop
    beq @b
    lda P2(pdead)
    bne @b
    lda P2(pcx)
    sec
    sbc cam_x
    sta tmp0
    lda P2(pcy)
    sec
    sbc cam_y
    sta tmp1
@b:
    stz tmp2
    lda dark_buf
    clc
    adc #$2200
    tax
    jsr DarkTable
    lda dark_buf
    clc
    adc #$2200
    sta dark_a7
    rts

; tmp0 = circle centre x, tmp1 = centre y (screen, signed), tmp2 = 1 to light the HUD band; X = table address in $7E
DarkTable:
    stz dark_t                          ; next scanline to describe
    lda tmp2
    beq @nh
    lda #32
    ldy coop
    beq @hb
    lda #40
@hb:
    sta dark_t
    sta f:$7E0000,x                     ; 40 lines, written once:
    inx
    lda #$FF00
    sta f:$7E0000,x                     ; left 0, right 255
    inx
    inx
    ; first lit line = max(cy - R, dark_t), end = min(cy + R + 1, 224)
@nh:
    lda tmp1
    sec
    sbc #DARK_R
    sec
    sbc dark_t
    bpl @t1
    lda #0
@t1:
    clc
    adc dark_t
    sta tmp3                            ; circle top
    lda tmp1
    clc
    adc #(DARK_R+1)
    sec
    sbc #224
    bmi @e1
    lda #0
@e1:
    clc
    adc #224
    sta dark_e                          ; circle end
    sec
    sbc tmp3
    bpl @e2
    lda tmp3
    sta dark_e                          ; circle entirely off screen
@e2:
    lda tmp3
    cmp #224
    bcc @e3
    lda #224
    sta tmp3
    sta dark_e
@e3:
    lda tmp3
    sec
    sbc dark_t
    jsr DarkEmpty
    lda tmp3
    sta dark_t
@cl:
    lda dark_e
    sec
    sbc dark_t
    beq @tail
    cmp #127
    bcc @c1
    lda #127
@c1:
    sta tmp4
    ora #$80
    sta f:$7E0000,x                     ; repeat block: one pair per line
    inx
@ln:
    lda dark_t
    sec
    sbc tmp1
    ABS
    tay
    lda DarkHalf,y
    and #$00FF
    sta tmp5
    lda tmp0
    sec
    sbc tmp5
    bpl @l0
    lda #0
@l0:
    cmp #256
    bcs @emp
    sta tmp6                            ; left edge
    lda tmp0
    clc
    adc tmp5
    bmi @emp
    cmp #256
    bcc @r0
    lda #255
@r0:
    xba
    ora tmp6
    bra @st
@emp:
    lda #$00FF                          ; left 255, right 0: nothing lit
@st:
    sta f:$7E0000,x
    inx
    inx
    inc dark_t
    dec tmp4
    bne @ln
    bra @cl
@tail:
    lda #224
    sec
    sbc dark_t
    jsr DarkEmpty
    lda #0
    sta f:$7E0000,x                     ; end of table
    rts

; A = number of unlit lines (may be 0)
DarkEmpty:
    sta tmp4
@l:
    lda tmp4
    beq @x
    cmp #127
    bcc @s
    lda #127
@s:
    sta f:$7E0000,x
    inx
    eor #$FFFF
    sec
    adc tmp4
    sta tmp4
    lda #$00FF
    sta f:$7E0000,x
    inx
    inx
    bra @l
@x:
    rts
DarkHalf:
    .byte $3C,$3C,$3C,$3C,$3C,$3C,$3C,$3C,$3B,$3B,$3B,$3B,$3B,$3B,$3A,$3A
    .byte $3A,$3A,$39,$39,$39,$38,$38,$37,$37,$37,$36,$36,$35,$35,$34,$33
    .byte $33,$32,$31,$31,$30,$2F,$2E,$2E,$2D,$2C,$2B,$2A,$29,$28,$27,$25
    .byte $24,$23,$21,$20,$1E,$1C,$1A,$18,$16,$13,$0F,$0B,$00

S_A3E7:
.a16
.i16
    lda V_1914
    beq @LA407
    dec V_1914
    bne @LA3F6
    stz flash_red
    jmp L_EC0A
@LA3F6:
    lda flash_red
    beq @LA403
    lda frame
    and #$0003
    bne @LA403
    dec flash_red
@LA403:
    jsr S_CA4D
    rts
@LA407:
    lda joy_new
    ora joy2_new
    and #$1000
    bne @LA413
    jmp @np
@LA413:
    lda paused
    eor #1
    sta paused
    lda #SFX_MENU
    jsr PlaySfx
    lda paused
    beq @LA48A
    jsr DarkOff
    ; the pad that paused gets its own stats page
    lda coop
    beq @LA451
    lda joy2_new
    and #BTN_START
    beq @LA451
    jsr SwapPlayers
    jsr DrawStatsPage
    jsr SwapPlayers
    lda #$3400
    sta txt_attr
    lda #.loword(Str_835B)
    sta ptr
    ldx #58
    jsr S_8489
    bra @LA469
@LA451:
    jsr DrawStatsPage
    lda coop
    beq @LA469
    lda #$2400
    sta txt_attr
    lda #.loword(Str_835E)
    sta ptr
    ldx #58
    jsr S_8489
@LA469:
    lda #$2400
    sta txt_attr
    lda #.loword(Str_8361)
    sta ptr
    ldx #866
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8368)
    sta ptr
    ldx #876
    jsr S_8489
    rts
@LA48A:
    lda weather
    cmp #5
    bne @unp
    lda intro_timer
    bne @unp
    jsr DarkOn
@unp:
    jsr DrawPlayScreen
    lda intro_timer
    bne @ib
    ldx #12
    jsr ClearRow
    ldx #14
    jsr ClearRow
@ib:
    jsr DrawHUD
    rts
@np:
    lda paused
    beq @run
    rts
@run:
    lda flash_red
    beq @nfr
    dec flash_red
@nfr:
    jsr ArenaAnim
    inc elite_t
    lda intro_timer
    beq @LA4E5
    dec intro_timer
    bne @LA4E5
    ldx #12
    jsr ClearRow
    ldx #14
    jsr ClearRow
    lda weather
    cmp #EV_DARK
    bne @LA4E5
    jsr DarkOn                          ; the banner is gone: the lights go out
@LA4E5:
    lda pdead
    bne @LA4ED
    jsr S_A60C
@LA4ED:
    lda coop
    beq @LA50E
    jsr SwapPlayers
    lda #1
    sta cur_player
    lda pdead
    bne @LA508
    jsr S_A60C
    jsr UpdateWeapons
    jsr UpdateRegen
@LA508:
    jsr SwapPlayers
    jsr S_A7E8
@LA50E:
    jsr UpdateCamera
    lda dark_on
    beq @LA519
    jsr DarkUpdate
@LA519:
    jsr ProcessExplosions
    jsr S_AD82
    stz cur_player
    lda pdead
    bne @LA52C
    jsr UpdateWeapons
    jsr UpdateRegen
@LA52C:
    jsr UpdateBullets
    jsr UpdateEBullets
    jsr S_B5EC
    jsr UpdateSpawner
    lda hit_sfx_cd
    beq @LA53E
    dec hit_sfx_cd
@LA53E:
    lda pdead
    bne @LA559
    lda hp
    beq @LA54A
    bpl @LA559
@LA54A:
    stz hp
    lda #1
    sta pdead
    lda #8
    jsr PlaySfx
@LA559:
    lda coop
    beq @LA579
    lda P2(pdead)
    bne @LA579
    lda P2(hp)
    beq @LA56A
    bpl @LA579
@LA56A:
    stz P2(hp)
    lda #1
    sta P2(pdead)
    lda #8
    jsr PlaySfx
@LA579:
    lda pdead
    beq @LA58E
    lda coop
    bne @LA586
    jmp @LA5C4
@LA586:
    lda P2(pdead)
    beq @LA58E
    jmp @LA5C4
@LA58E:
    lda win_timer
    beq @nwt
    dec win_timer
    bne @LA5B6
    jmp EndWave
@nwt:
    lda wave
    cmp #LAST_WAVE
    beq @LA5B6
    ; wave clock
    dec wave_frm
    bne @LA5B6
    lda #60
    sta wave_frm
    dec wave_sec
    bne @LA5B6
    jmp EndWave
@LA5B6:
    lda frame
    and #$0007
    bne @LA5C0
    jsr DrawHUD
@LA5C0:
    jsr S_CA4D
    rts
@LA5C4:
    stz hp
    lda #100
    sta V_1914
    lda #15
    sta flash_red
    lda #8
    jsr PlaySfx
    jsr DrawHUD
    lda #$2800
    sta txt_attr
    lda #.loword(Str_8376)
    sta ptr
    ldx #427
    jsr S_8489
    jsr S_CA4D
    rts

SwapPlayers:
    phx
    phy
    ldx #0
@LA5F4:
    lda char_attr,x
    tay
    lda P2(char_attr),x
    sta char_attr,x
    tya
    sta P2(char_attr),x
    inx
    inx
    cpx #254
    bne @LA5F4
    ply
    plx
    rts

S_A60C:
    lda inv_timer
    beq @LA614
    dec inv_timer
@LA614:
    lda dash_cd
    beq @LA61C
    dec dash_cd
@LA61C:
    stz tmp0
    stz tmp1
    lda V_1962
    bit #$0100
    beq @LA62D
    ldx #1
    stx tmp0
@LA62D:
    bit #$0200
    beq @LA637
    ldx #$FFFF
    stx tmp0
@LA637:
    bit #$0800
    beq @LA641
    ldx #$FFFF
    stx tmp1
@LA641:
    bit #$0400
    beq @LA64B
    ldx #1
    stx tmp1
@LA64B:
    lda tmp0
    ora tmp1
    beq @LA66E
    lda tmp0
    sta face_x
    beq @LA65E
    and #$8000
    sta face_left
@LA65E:
    lda tmp1
    sta face_y
    lda #1
    sta moving
    inc anim
    bra @LA671
@LA66E:
    stz moving
@LA671:
    lda V_1964
    and #$8040
    beq @LA6E2
    lda dash_cd
    bne @LA6E2
    lda #12
    sta dash_timer
    lda dash_cd_base
    sta dash_cd
    lda face_x
    sta dash_dx
    lda face_y
    sta dash_dy
    lda #7
    jsr PlaySfx
    lda ptrait
    cmp #3
    bne @LA6E2
    ldx #0
@LA6A7:
    lda e_type,x
    bmi @LA6D5
    jsr IsBig
    beq @LA6D5
    lda e_cx,x
    sec
    sbc pcx
    jsr Abs
    sta tmp3
    lda e_cy,x
    sec
    sbc pcy
    jsr Abs
    clc
    adc tmp3
    cmp #80
    bcs @LA6D5
    lda #46
    sta e_scared,x
@LA6D5:
    inx
    inx
    cpx #64
    bne @LA6A7
    lda #4
    jsr PlaySfx
@LA6E2:
    lda dash_timer
    beq @LA6FB
    dec dash_timer
    lda dash_dx
    sta tmp0
    lda dash_dy
    sta tmp1
    lda #900
    sta tmp2
    bra @LA700
@LA6FB:
    lda move_speed
    sta tmp2
@LA700:
    lsr tmp2
    lsr tmp2
    lda tmp0
    beq @LA719
    lda tmp1
    beq @LA719
    lda tmp2
    lsr
    lsr
    sta tmp3
    lda tmp2
    sec
    sbc tmp3
    sta tmp2
@LA719:
    lda tmp0
    beq @LA742
    bmi @LA72F
    lda px
    clc
    adc tmp2
    cmp #$7A00
    bcc @LA73F
    lda #$7A00
    bra @LA73F
@LA72F:
    lda px
    sec
    sbc tmp2
    bcc @LA73C
    cmp #512
    bcs @LA73F
@LA73C:
    lda #512
@LA73F:
    sta px
@LA742:
    lda tmp1
    beq @LA76B
    bmi @LA758
    lda py
    clc
    adc tmp2
    cmp #$7A00
    bcc @LA768
    lda #$7A00
    bra @LA768
@LA758:
    lda py
    sec
    sbc tmp2
    bcc @LA765
    cmp #2048
    bcs @LA768
@LA765:
    lda #2048
@LA768:
    sta py
@LA76B:
    lda coop
    beq @LA7C7
    lda P2(pdead)
    bne @LA7C7
    lda px
    sec
    sbc P2(px)
    bmi @LA78F
    cmp #$3600
    bcc @LA79E
    lda P2(px)
    clc
    adc #$3600
    sta px
    bra @LA79E
@LA78F:
    cmp #$CA00
    bcs @LA79E
    lda P2(px)
    sec
    sbc #$3600
    sta px
@LA79E:
    lda py
    sec
    sbc P2(py)
    bmi @LA7B8
    cmp #$2800
    bcc @LA7C7
    lda P2(py)
    clc
    adc #$2800
    sta py
    bra @LA7C7
@LA7B8:
    cmp #$D800
    bcs @LA7C7
    lda P2(py)
    sec
    sbc #$2800
    sta py
@LA7C7:
    lda px
    PIX
    clc
    adc #8
    sta pcx
    lda py
    PIX
    clc
    adc #8
    sta pcy
    rts

S_A7E8:
    lda pdead
    eor P2(pdead)
    bne @LA7F4
    stz revive_t
    rts
@LA7F4:
    lda pcx
    sec
    sbc P2(pcx)
    ABS
    cmp #14
    bcs @LA837
    lda pcy
    sec
    sbc P2(pcy)
    ABS
    cmp #14
    bcs @LA837
    inc revive_t
    lda revive_t
    cmp #180
    bcc @LA83F
    stz revive_t
    lda pdead
    beq @LA834
    jsr SwapPlayers
    jsr S_A840
    jmp SwapPlayers
@LA834:
    jmp S_A840
@LA837:
    lda revive_t
    beq @LA83F
    dec revive_t
@LA83F:
    rts

S_A840:
    lda P2(stats)
    lsr
    bne @LA847
    inc
@LA847:
    sta P2(hp)
    stz P2(pdead)
    lda #90
    sta P2(inv_timer)
    lda P2(pcx)
    sta fl_x
    lda P2(pcy)
    sec
    sbc #12
    sta fl_y
    lda #$2400
    sta fl_attr
    lda P2(hp)
    jsr SpawnFloat
    lda #5
    jmp PlaySfx

UpdateCamera:
    lda pcx
    sta tmp0
    lda pcy
    sta tmp1
    lda coop
    beq @LA8AC
    lda P2(pdead)
    bne @LA8AC
    lda pdead
    bne @LA8A2
    lda tmp0
    clc
    adc P2(pcx)
    lsr
    sta tmp0
    lda tmp1
    clc
    adc P2(pcy)
    lsr
    sta tmp1
    bra @LA8AC
@LA8A2:
    lda P2(pcx)
    sta tmp0
    lda P2(pcy)
    sta tmp1
@LA8AC:
    lda tmp0
    sec
    sbc #128
    bpl @LA8B7
    lda #0
@LA8B7:
    cmp #256
    bcc @LA8BF
    lda #256
@LA8BF:
    sta tmp0
    lda tmp1
    sec
    sbc #124
    bpl @LA8CC
    lda #0
@LA8CC:
    cmp #288
    bcc @LA8D4
    lda #288
@LA8D4:
    sta tmp1
    lda tmp0
    sec
    sbc cam_x
    jsr S_844E
    clc
    adc cam_x
    sta cam_x
    lda tmp1
    sec
    sbc cam_y
    jsr S_844E
    clc
    adc cam_y
    sta cam_y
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
    cmp stats
    bpl @x
    inc hp
    lda pcx
    sta fl_x
    lda pcy
    sec
    sbc #10
    sta fl_y
    lda #FL_GREEN
    sta fl_attr
    lda #1
    jmp SpawnFloat
@x:
    rts

; X = enemy index that touched the player
; A = waves survived -> extra damage (x1 on danger 0, x1.5 on 1-2, x2 from 3)
WaveDmgGrow:
    ldx danger
    beq @x
    cpx #3
    bcc @half
    asl
@x:
    rts
@half:
    sta wdg_t
    lsr
    clc
    adc wdg_t
    rts

PlayerHurt:
    lda inv_timer
    ora dash_timer
    beq @LA94C
    jmp L_AA14
@LA94C:
    lda e_type,x
    asl
    tay
    lda wave
    dec
    jsr WaveDmgGrow                     ; +1.5 (danger 0-2) or +2 (danger 3+) damage per wave survived
    clc
    adc EtDmg,y

; A = raw damage (scaled by danger)
HurtRaw:
    sta tmp9
    lda inv_timer
    ora dash_timer
    beq @LA969
    jmp L_AA14
@LA969:
    lda dmg_pct
    beq @nsc
    clc
    adc #100
    sta tmp8
    lda tmp9
    xba
    ora tmp8
    jsr UMul
    ldx #100
    jsr UDiv
    sta tmp9
    ; phantom cloak: 20% chance to slip through
@nsc:
    lda uniq
    and #$0020
    beq @nd
    lda #100
    jsr RandN
    cmp #20
    bcs @nd
    lda #24
    sta inv_timer
    lda #SFX_DASH
    jmp PlaySfx
@nd:
    lda STAT_ARM
    beq @LA9C3
    cmp #200
    bcc @ar
    lda #200
@ar:
    clc
    adc #15
    tax
    lda tmp9
    xba
    ora #15
    jsr UMul
    jsr UDiv
    sta tmp9
@LA9C3:
    lda ptrait
    cmp #7
    bne @LA9D2
    lda moving
    bne @LA9D2
    lsr tmp9
@LA9D2:
    lda tmp9
    bne @LA9DB
    lda #1
    sta tmp9
@LA9DB:
    lda hp
    sec
    sbc tmp9
    sta hp
    lda pcx
    sta fl_x
    lda pcy
    sec
    sbc #10
    sta fl_y
    lda #$2C00
    sta fl_attr
    lda tmp9
    eor #$FFFF
    inc
    jsr SpawnFloat
    lda #70
    sta inv_timer
    lda #12
    sta flash_red
    lda #4
    jsr PlaySfx

L_AA14:
    rts

FindFreeEnemy:
    ldx #0
@LAA18:
    lda e_type,x
    bmi @LAA26
    inx
    inx
    cpx #MAXE*2
    bcc @LAA18
    sec
    rts
@LAA26:
    clc
    rts

SpawnEnemyType:
    stx tmp7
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
    lda coop
    beq @nco
    lda e_hp,x
    lsr
    lsr
    clc
    adc e_hp,x
    sta e_hp,x                          ; +25% health in co-op
@nco:
    lda hp_pct
    beq @LAA81
    clc
    adc #100
    sta tmp0
    lda e_hp,x
    cmp #600
    bcs @LAA81                          ; (avoid overflow on huge bosses: skip the bonus)
    xba
    ora tmp0
    jsr UMul
    ldx #100
    jsr UDiv
    ldx tmp7
    sta e_hp,x
@LAA81:
    lda weather
    cmp #EV_SWARM
    bne @nhp
    lda e_hp,x
    lsr
    lsr
    sta tmp0
    lsr
    clc
    adc tmp0
    eor #$FFFF
    sec
    adc e_hp,x
    bne @sw1
    lda #1
@sw1:
    sta e_hp,x                          ; swarm: 62% health
@nhp:
    lda #45
    sta e_spawn,x
    stz e_flash,x
    stz e_mvx,x
    stz e_mvy,x
    stz e_burn,x
    lda #100
    jsr RandN
    and #$FFFE
    sta e_timer,x
    lda #6
    sta tmp8
    ; anchor: a living player
    lda pcx
    sta tmp4
    lda pcy
    sta tmp5
    lda pdead
    beq @LAAE4
    lda coop
    beq @LAAE4
    lda P2(pcx)
    sta tmp4
    lda P2(pcy)
    sta tmp5
@LAAE4:
    lda #496
    sec
    sbc e_hs,x
    sec
    sbc e_hs,x
    sta tmp6
    lda danger
    asl
    asl
    sta tmp9
    asl
    asl
    clc
    adc tmp9
    sta tmp9
    lda #176
    sec
    sbc tmp9
    clc
    adc e_hs,x
    sta tmp9
@LAB0B:
    lda spawn_mode
    beq @LAB3B
    lda #16
    jsr RandN
    asl
    tay
    lda #80
    jsr RandN
    clc
    adc tmp9
    sta tmp3
    lda D_9D1F,y
    jsr S_9CFB
    clc
    adc tmp4
    sta tmp1
    lda D_9D3F,y
    jsr S_9CFB
    clc
    adc tmp5
    sta tmp2
    bra @LAB53
@LAB3B:
    lda #464
    jsr RandN
    clc
    adc #16
    sta tmp1
    lda #440
    jsr RandN
    clc
    adc #40
    sta tmp2
@LAB53:
    lda tmp1
    bpl @LAB5A
    lda #0
@LAB5A:
    cmp #16
    bcs @LAB62
    lda #16
@LAB62:
    cmp tmp6
    bcc @LAB68
    lda tmp6
@LAB68:
    sta tmp1
    lda tmp2
    bpl @LAB71
    lda #0
@LAB71:
    cmp #40
    bcs @LAB79
    lda #40
@LAB79:
    cmp tmp6
    bcc @LAB7F
    lda tmp6
@LAB7F:
    sta tmp2
    lda tmp1
    clc
    adc e_hs,x
    sec
    sbc tmp4
    jsr Abs
    sta tmp3
    lda tmp2
    clc
    adc e_hs,x
    sec
    sbc tmp5
    jsr Abs
    clc
    adc tmp3
    cmp tmp9
    bcs @ok
    dec tmp8
    beq @ok
    jmp @LAB0B
@ok:
    lda tmp1
    FIX
    sta e_x,x
    lda tmp1
    clc
    adc e_hs,x
    sta e_cx,x
    lda tmp2
    FIX
    sta e_y,x
    lda tmp2
    clc
    adc e_hs,x
    sta e_cy,x
    rts

; -> A
ChooseType:
    lda danger
    beq @base
    lda wave
    cmp #4
    bcc @base
    lda #100
    jsr RandN
    cmp #12
    bcs @nbf
    lda #6                              ; blood fly (danger 1+)
    rts
@nbf:
    lda danger
    cmp #2
    bcc @base
    lda wave
    cmp #7
    bcc @base
    lda #100
    jsr RandN
    cmp #9
    bcs @base
    lda #7                              ; hell brute (danger 2+)
    rts
@base:
    lda weather
    cmp #EV_KEG
    bne @nkeg
    lda #100
    jsr RandN
    cmp #45
    bcs @nkeg
    lda #20                             ; powder keg: exploders everywhere
    rts
@nkeg:
    ldx wave
    cpx #LAST_WAVE
    bcc @wb
    ldx #LAST_WAVE
@wb:
    lda WaveBand,x
    and #$00FF
    asl
    asl
    asl
    asl
    sta tmp0
    lda #16
    jsr RandN
    clc
    adc tmp0
    tax
    lda WaveTypes,x
    and #$00FF
    rts

UpdateSpawner:
    lda win_timer
    beq @LAC54
    jmp @LAD81
@LAC54:
    lda intro_timer
    cmp #90
    bcc @LAC5F
    jmp @LAD81
    ; cursed tombs rise from the ground every 10 seconds (40% + luck/4 chance)
@LAC5F:
    inc tomb_timer
    lda tomb_timer
    cmp #600
    bcc @ntomb
    stz tomb_timer
    lda luck
    bpl @tl
    lda #0
@tl:
    lsr
    lsr
    clc
    adc #40
    sta tmp0
    lda #100
    jsr RandN
    cmp tmp0
    bcs @ntomb
    jsr FindFreeEnemy
    bcs @ntomb
    stz spawn_mode                      ; anywhere on the map
    lda #13
    jsr SpawnEnemyType
    ldx tmp7
    stz e_spawn,x
@ntomb:
    dec spawn_timer
    beq @LACA2
    jmp @LAD81
@LACA2:
    lda wave
    asl
    clc
    adc wave
    sta tmp0
    lda #66
    sec
    sbc tmp0
    cmp #14
    bpl @iv
    lda #14
@iv:
    sta spawn_timer
    jsr IsBossWave
    bcc @nbw
    lda spawn_timer
    lsr
    clc
    adc spawn_timer
    sta spawn_timer
@nbw:
    lda wave_kind
    cmp #2
    beq @hd
    lda weather
    cmp #4
    bne @nhd
@hd:
    lsr spawn_timer                     ; horde: twice the spawns
    ; danger 4+: faster spawns
@nhd:
    lda danger
    cmp #4
    bcc @nfast
    lda spawn_timer
    lsr
    lsr
    sta tmp0
    lda spawn_timer
    sec
    sbc tmp0
    sta spawn_timer
    ; danger 0: spawns come 12% slower
@nfast:
    lda danger
    bne @nslow0
    lda spawn_timer
    lsr
    lsr
    lsr
    clc
    adc spawn_timer
    sta spawn_timer
    ; co-op: spawns come 12% faster
@nslow0:
    lda coop
    beq @ncf
    lda spawn_timer
    lsr
    lsr
    lsr
    sta tmp0
    lda spawn_timer
    sec
    sbc tmp0
    sta spawn_timer
    ; group size 1 + wave/3 + wave/8 (+1 in co-op, +1 in a horde, + danger/2)
@ncf:
    lda wave
    ldx #3
    jsr UDiv
    inc
    sta tmp1
    lda wave
    lsr
    lsr
    lsr
    clc
    adc tmp1
    clc
    adc coop
    ldx wave_kind
    cpx #2
    bne @ngh
    inc
@ngh:
    sta tmp0
    lda danger
    inc
    lsr
    clc
    adc tmp0
    sta drop_cnt
    ; 0 = anywhere on the map, 1 = ring around a player (more rings at higher danger)
    lda danger
    asl
    asl
    asl
    clc
    adc #50
    sta tmp0
    lda #100
    jsr RandN
    cmp tmp0
    lda #0
    adc #0                              ; 1 when rand >= threshold
    eor #$0001
    sta spawn_mode
@LAD6E:
    jsr FindFreeEnemy
    bcs @LAD81
    stx tmp7
    jsr ChooseType
    ldx tmp7
    jsr SpawnEnemyType
    dec drop_cnt
    bne @LAD6E
@LAD81:
    rts

S_AD82:
    stz act_n
    lda #$FFFF
    sta near_idx
    sta P2(near_idx)
    lda #$7FFF
    sta near_dist
    sta P2(near_dist)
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
    lda e_type,x
    asl
    tay
    lda EtFlag,y
    and #16
    beq @mobile
    ; static object (cursed tomb): only a target for bullets
    ldy act_n
    txa
    sta act_idx,y
    lda e_cx,x
    sta act_cx,y
    lda e_cy,x
    sta act_cy,y
    lda #11
    sta act_r,y
    iny
    iny
    sty act_n
    jmp @next
    ; distance to player 1 (dead players are ignored)
@mobile:
    lda #$7FFF
    sta tmp8
    sta dist2
    lda pdead
    bne @d1
    lda pcx
    sec
    sbc e_cx,x
    ABS
    sta tmp3
    lda pcy
    sec
    sbc e_cy,x
    ABS
    clc
    adc tmp3
    sta tmp8
    cmp near_dist
    bcs @d1
    sta near_dist
    stx near_idx
@d1:
    lda tmp8
    sta dist1
    lda pcx
    sta tgx
    lda pcy
    sta tgy
    stz e_mode
    lda coop
    beq @tsel
    lda P2(pdead)
    bne @tsel
    lda P2(pcx)
    sec
    sbc e_cx,x
    ABS
    sta tmp3
    lda P2(pcy)
    sec
    sbc e_cy,x
    ABS
    clc
    adc tmp3
    sta tmp9
    sta dist2
    cmp P2(near_dist)
    bcs @n2
    sta P2(near_dist)
    stx P2(near_idx)
@n2:
    lda tmp9
    cmp tmp8
    bcs @tsel
    lda P2(pcx)
    sta tgx
    lda P2(pcy)
    sta tgy
    lda #2
    sta e_mode
    ; the Rot King hunts the spud that has dealt the most damage this wave
@tsel:
    lda coop
    beq @nbt
    lda e_type,x
    cmp #3
    bne @nbt
    lda pdead
    ora P2(pdead)
    bne @nbt
    lda dmg_dealt
    cmp V_1B44
    bcc @bt2
    lda pcx
    sta tgx
    lda pcy
    sta tgy
    stz e_mode
    bra @nbt
@bt2:
    lda P2(pcx)
    sta tgx
    lda P2(pcy)
    sta tgy
    lda #2
    sta e_mode
    ; horrors think every other frame; in between they coast on their last velocity
@nbt:
    txa
    lsr
    eor frame
    and #1
    beq @think
    lda e_x,x
    clc
    adc e_mvx,x
    sta e_x,x
    lda e_y,x
    clc
    adc e_mvy,x
    sta e_y,x
    jmp @LB228
    ; burning horrors take a tick of damage every 32 frames
@think:
    lda e_burn,x
    beq @nburn
    dec
    dec
    sta e_burn,x
    and #30
    bne @nburn
    lda wave
    lsr
    lsr
    lsr
    inc
    sta tmp0
    lda e_hp,x
    sec
    sbc tmp0
    sta e_hp,x
    lda e_cx,x
    sta fl_x
    lda e_cy,x
    sec
    sbc #12
    sta fl_y
    lda #FL_GREY
    sta fl_attr
    lda tmp0
    jsr SpawnFloat
    lda #4
    sta e_flash,x
    lda e_hp,x
    beq @bk
    bpl @nburn
@bk:
    stz kill_owner
    txy
    jsr KillEnemy
    jmp @next
@nburn:
    lda tgx
    sec
    sbc e_cx,x
    sta tmp0
    ABS
    sta tmp3
    lda tgy
    sec
    sbc e_cy,x
    sta tmp1
    ABS
    sta tmp4
    ; scared horrors run the other way
    lda e_scared,x
    beq @nn
    dec
    sta e_scared,x
    lda tmp0
    eor #$FFFF
    inc
    sta tmp0
    lda tmp1
    eor #$FFFF
    inc
    sta tmp1
    ; contact test
@nn:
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
    lda e_mode
    beq @h1
    jsr SwapPlayers
    jsr PlayerHurt
    jsr SwapPlayers
    bra @h2
@h1:
    lda pdead
    bne @h2
    jsr PlayerHurt
@h2:
    ldx tmp7
@nc:
    stz e_mode
    lda e_type,x
    asl
    tay
    lda EtFlag,y
    and #2
    beq @nrng
    lda tmp3
    clc
    adc tmp4
    cmp #72
    bcs @rfar
    ; too close: back off
    lda tmp0
    eor #$FFFF
    inc
    sta tmp0
    lda tmp1
    eor #$FFFF
    inc
    sta tmp1
    bra @nrng
@rfar:
    cmp #120
    bcs @nrng
    ; in range: circle-strafe around the player
    lda tmp1
    sta tmp5
    lda tmp0
    eor #$FFFF
    inc
    sta tmp1
    lda tmp5
    sta tmp0
    lda tmp3
    ldy tmp4
    sty tmp3
    sta tmp4
    inc e_mode
    ; speed
@nrng:
    lda e_type,x
    asl
    tay
    lda danger
    asl
    asl
    sta tmp2
    asl
    clc
    adc tmp2                            ; danger*12
    sta tmp2
    lda danger
    bne @dsp
    lda tmp2
    sec
    sbc #18                             ; danger 0: a gentler shamble
    sta tmp2
@dsp:
    lda tmp2
    clc
    adc wave
    clc
    adc wave
    clc
    adc wave
    clc
    adc wave                            ; wave*4
    clc
    adc D_EFD6,y
    sta tmp2
    lda e_type,x
    asl
    tay
    lda EtFlag,y
    and #$0001
    beq @nch
    lda e_timer,x
    inc
    inc
    cmp #170
    bcc @LB031
    lda #0
@LB031:
    sta e_timer,x
    cmp #110
    bcc @slowc
    cmp #145
    bcs @charge
    ; wind-up: freeze and flicker so the lunge can be read
    stz tmp2
    lda e_timer,x
    and #$0004
    beq @nfl
    lda #2
    sta e_flash,x
@nfl:
    lda e_timer,x
    cmp #144
    bne @nch
    ; lock a straight-line lunge at the hero's current position
    stx tmp7
    lda tgx
    sec
    sbc e_cx,x
    sta tmp0
    lda tgy
    sec
    sbc e_cy,x
    sta tmp1
    lda #30
    sta bt_speed
    jsr AimVec
    ldx tmp7
    lda bt_vx
    sta e_vx,x
    lda bt_vy
    sta e_vy,x
    stz tmp2
    bra @nch
@charge:
    lda e_vx,x
    asl
    clc
    adc e_x,x
    sta e_x,x
    lda e_vy,x
    asl
    clc
    adc e_y,x
    sta e_y,x
    stz tmp2
    bra @nch
@slowc:
    lda tmp2
    lsr
    sta tmp2
    ; exploder: once it is close it stops, swells and bursts
@nch:
    lda e_type,x
    cmp #20
    bne @nexp
    lda e_timer,x
    cmp #1000
    bcs @fuse
    lda tmp3
    clc
    adc tmp4
    cmp #34
    bcs @nexp
    lda #SFX_DASH
    jsr PlaySfx
    lda #1000
    sta e_timer,x
@fuse:
    stz tmp2
    lda e_timer,x
    inc
    sta e_timer,x
    and #$0002
    beq @nfx
    lda #2
    sta e_flash,x
@nfx:
    lda e_timer,x
    cmp #1022                           ; ~44 frames after the wick catches
    bcc @nexp
    jsr ExploderBurst
    jmp @next
    ; red night: the horrors are a quarter faster
@nexp:
    lda weather
    cmp #EV_RED
    bne @LB0FA
    lda tmp2
    lsr
    lsr
    clc
    adc tmp2
    sta tmp2
@LB0FA:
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
    lda e_mode
    beq @nslow
    lsr tmp2
    ; sandman's dream aura slows nearby horrors
@nslow:
    lda ptrait
    cmp #TR_SANDMAN
    bne @sa2
    lda dist1
    cmp #64
    bcc @dream
@sa2:
    lda coop
    beq @nodr
    lda P2(ptrait)
    cmp #TR_SANDMAN
    bne @nodr
    lda dist2
    cmp #64
    bcs @nodr
@dream:
    lsr tmp2
    ; diagonal factor
@nodr:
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
    lsr tmp2
    lsr tmp2
    lda #0
    sta e_mvx,x
    sta e_mvy,x
    lda tmp3
    cmp #2
    bcc @nx
    lda tmp0
    bmi @mxl
    lda tmp2
    sta e_mvx,x
    clc
    adc e_x,x
    sta e_x,x
    bra @nx
@mxl:
    lda tmp2
    eor #$FFFF
    inc
    sta e_mvx,x
    clc
    adc e_x,x
    sta e_x,x
@nx:
    lda tmp4
    cmp #2
    bcc @ny
    lda tmp1
    bmi @myu
    lda tmp2
    sta e_mvy,x
    clc
    adc e_y,x
    sta e_y,x
    bra @ny
@myu:
    lda tmp2
    eor #$FFFF
    inc
    sta e_mvy,x
    clc
    adc e_y,x
    sta e_y,x
    ; elites act from the think frame, then fall through to the shooter logic if they have it
@ny:
    lda e_type,x
    cmp #14
    bcc @nel
    stx tmp7
    jsr EliteAct
    ldx tmp7
    ; shooters and kings fire from the think frame
@nel:
    lda e_type,x
    asl
    tay
    lda EtFlag,y
    and #$0002
    bne @LB1FC
    lda e_type,x
    cmp #3
    bne @LB228
    lda wave
    cmp #10
    bcc @LB228                          ; the Rot King only spits from wave 10 on
    lda e_timer,x
    inc
    inc
    sta e_timer,x
    cmp #90
    bcc @LB228
    lda #0
    sta e_timer,x
    stx tmp7
    jsr EnemyFire
    ldx tmp7
    bra @LB228
@LB1FC:
    lda e_timer,x
    inc
    inc
    sta e_timer,x
    cmp #150
    bcc @LB20B
    bra @LB218
@LB20B:
    cmp #96
    bcc @LB228
    lda EtFlag,y
    and #$0004
    beq @LB228
@LB218:
    lda #40
    jsr RandN
    sta e_timer,x
    stx tmp7
    jsr EnemyFire
    ldx tmp7
@LB228:
    lda #504
    sec
    sbc e_hs,x
    sec
    sbc e_hs,x
    sta tmp6
    lda e_x,x
    PIX
    cmp #8
    bcs @LB248
    lda #8
    bra @LB24E
@LB248:
    cmp tmp6
    bcc @LB25B
    lda tmp6
@LB24E:
    sta tmp5
    FIX
    sta e_x,x
    lda tmp5
@LB25B:
    clc
    adc e_hs,x
    sta e_cx,x
    lda e_y,x
    PIX
    cmp #32
    bcs @LB275
    lda #32
    bra @LB27B
@LB275:
    cmp tmp6
    bcc @LB288
    lda tmp6
@LB27B:
    sta tmp5
    FIX
    sta e_y,x
    lda tmp5
@LB288:
    clc
    adc e_hs,x
    sta e_cy,x
    ldy act_n
    txa
    sta act_idx,y
    lda e_cx,x
    sta act_cx,y
    lda e_cy,x
    sta act_cy,y
    lda e_hs,x
    clc
    adc #3
    sta act_r,y
    iny
    iny
    sty act_n
@next:
    inx
    inx
    cpx #MAXE*2
    bcs @done
    jmp @lp
@done:
    jsr BuildCrateList
    jsr PickAim
    lda coop
    beq @pa1
    jsr SwapPlayers
    jsr PickAim
    jsr SwapPlayers
@pa1:
    rts

; the loot crates on the field (up to 4) as bullet targets
BuildCrateList:
    stz cr_n
    ldx #0
    ldy #0
@l:
    lda p_type,x
    cmp #3
    bcc @n
    lda p_x,x
    PIX
    clc
    adc #4
    sta cr_px,y
    lda p_y,x
    PIX
    clc
    adc #4
    sta cr_py,y
    txa
    sta cr_pi,y
    iny
    iny
    sty cr_n
    cpy #8
    bcs @x
@n:
    inx
    inx
    cpx #MAXP*2
    bcc @l
@x:
    rts

; aim target for the active player: nearest enemy, or a loot crate when that is closer
PickAim:
    stz aim_ok
    ldy near_idx
    bmi @nc
    lda e_cx,y
    sta aim_tx
    lda e_cy,y
    sta aim_ty
    lda #1
    sta aim_ok
@nc:
    ldx #0
@cl:
    cpx cr_n
    bcs @x
    lda cr_px,x
    sec
    sbc pcx
    ABS
    sta tmp3
    lda cr_py,x
    sec
    sbc pcy
    ABS
    clc
    adc tmp3
    cmp near_dist
    bcs @cn
    sta near_dist
    lda cr_px,x
    sta aim_tx
    lda cr_py,x
    sta aim_ty
    lda #1
    sta aim_ok
@cn:
    inx
    inx
    bra @cl
@x:
    rts

KillEnemy:
    phx
    phy
    sty tmp8
    inc kills
    lda tot_kills
    cmp #60000
    bcs @tk
    inc tot_kills
@tk:
    lda uniq
    and #$0001
    beq @nv
    inc vamp_cnt
    lda vamp_cnt
    cmp #6
    bcc @nv
    stz vamp_cnt
    lda #0
    jsr HealOwner
    lda #1
    jsr HealOwner
@nv:
    lda e_type,y
    jsr IsBig
    beq @nsp
    lda uniq
    and #$0004
    bne @spore
    lda kill_owner
    beq @k1
    lda P2(ptrait)
    bra @k2
@k1:
    lda ptrait
@k2:
    cmp #TR_PLAGUE
    bne @nsp
@spore:
    lda e_cx,y
    sta tmp5
    lda e_cy,y
    sta tmp6
    lda wave
    lsr
    clc
    adc #3
    sta tmp4
    lda kill_owner
    sta tmp3
    jsr AddExplosion
@nsp:
    lda e_type,y
    jsr IsBig
    beq @LB3F0
    jmp @nb
@LB3F0:
    lda #SFX_BOOM
    jsr PlaySfx
    lda #$FFFF
    sta boss_idx
    lda e_type,y
    cmp #3
    beq @LB420
    ; a fallen elite leaves a legendary crate
    phy
    lda e_cx,y
    sec
    sbc #4
    sta pk_x
    lda e_cy,y
    sec
    sbc #4
    sta pk_y
    lda #4
    sta pk_type
    jsr SpawnPickup
    ply
@LB420:
    ldx #0
@LB423:
    lda e_type,x
    cmp #3
    bne @LB441
    cpx tmp8
    beq @LB441
    stx boss_idx
    lda e_hp,x
    ldx #100
    jsr UDiv
    inc
    sta boss_max100
    bra @nb
@LB441:
    inx
    inx
    cpx #MAXE*2
    bcc @LB423
    lda wave
    cmp #LAST_WAVE
    bne @nb
    ; final boss slain: clear the field, victory in 2 seconds
    lda #120
    sta win_timer
    sta inv_timer
    phy
    sty new_unlock
    ldy #0
@kall:
    cpy new_unlock
    beq @LB46B
    lda #$FFFF
    sta e_type,y
@LB46B:
    iny
    iny
    cpy #64
    bcc @kall
    ldy #0
@LB475:
    lda #0
    sta eb_life,y
    iny
    iny
    cpy #32
    bcc @LB475
    ply
@nb:
    lda e_type,y
    cmp #20
    bne @nkx
    lda e_cx,y                          ; a shot exploder bursts among its friends
    sta tmp5
    lda e_cy,y
    sta tmp6
    lda wave
    lsr
    clc
    adc #4
    sta tmp4
    lda kill_owner
    sta tmp3
    jsr AddExplosion
    bra @nsk
@nkx:
    cmp #21
    bne @nsk
    phy
    jsr SplitKids
    ply
@nsk:
    lda e_type,y
    asl
    tax
    lda EtDrop,x
    sta drop_cnt
    lda coop
    beq @LB4CB
    lda kills
    and #$0001
    bne @LB4CB
    inc drop_cnt
@LB4CB:
    lda weather
    cmp #3
    beq @LB4D8
    cmp #6
    bne @LB4DA
@LB4D8:
    inc drop_cnt
@LB4DA:
    lda e_cx,y
    sec
    sbc #4
    sta pk_x
    lda e_cy,y
    sec
    sbc #4
    sta pk_y
    lda e_type,y
    sta tmp2
    lda #$FFFF
    sta e_type,y
    lda drop_cnt
    beq @LB507
@LB4FB:
    lda #1
    sta pk_type
    jsr SpawnPickup
    dec drop_cnt
    bne @LB4FB
@LB507:
    lda kill_owner
    beq @LB510
    lda P2(luck)
    bra @LB513
@LB510:
    lda luck
@LB513:
    bpl @LB518
    lda #0
@LB518:
    sta tmp0
    ldx #25
    jsr UDiv
    clc
    adc #4
    sta tmp1
    lda e_type,y
    ; (e_type already cleared above - use tmp2 saved below)
    lda tmp2
    cmp #13
    bne @nt
    lda #100
    sta tmp1
@nt:
    lda #100
    jsr RandN
    cmp tmp1
    bcs @LB575
    ; crate chance: 20% (+luck/5) for tombs, 8% (+luck/10) otherwise
    lda tmp0
    ldx #10
    jsr UDiv
    clc
    adc #8
    ldx tmp2
    cpx #13
    bne @LB55E
    lda tmp0
    ldx #5
    jsr UDiv
    clc
    adc #20
@LB55E:
    sta tmp1
    lda #100
    jsr RandN
    cmp tmp1
    lda #2
    bcs @LB570
    lda #3
@LB570:
    sta pk_type
    jsr SpawnPickup
@LB575:
    ply
    plx
    rts

; pk_type, pk_x, pk_y (pixels) + jitter
SpawnPickup:
    lda #13
    jsr RandN
    sec
    sbc #6
    clc
    adc pk_x
    cmp #8
    bpl @a
    lda #8
@a:
    cmp #496
    bmi @b
    lda #496
@b:
    sta tmp5
    lda #13
    jsr RandN
    sec
    sbc #6
    clc
    adc pk_y
    cmp #32
    bpl @c
    lda #32
@c:
    cmp #496
    bmi @d
    lda #496
@d:
    sta tmp6
    ldx #0
@f:
    lda p_type,x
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
@x:
    rts
@put:
    lda pk_type
    sta p_type,x
    lda tmp5
    FIX
    sta p_x,x
    lda tmp6
    FIX
    sta p_y,x
    rts

S_B5EC:
    lda frame
    and #1
    asl
    tax
@lp:
    lda p_type,x
    bne @act
    jmp @next
@act:
    lda p_x,x
    PIX
    clc
    adc #4
    sta tmp5
    lda p_y,x
    PIX
    clc
    adc #4
    sta tmp6
    ; pick the nearer living player
    lda pcx
    sta tgx
    lda pcy
    sta tgy
    stz tmp9
    lda coop
    beq @t1
    lda pdead
    bne @use2
    lda P2(pdead)
    bne @t1
    lda tmp5
    sec
    sbc pcx
    ABS
    sta tmp8
    lda tmp6
    sec
    sbc pcy
    ABS
    clc
    adc tmp8
    sta tmp8
    lda tmp5
    sec
    sbc P2(pcx)
    ABS
    sta tmp2
    lda tmp6
    sec
    sbc P2(pcy)
    ABS
    clc
    adc tmp2
    cmp tmp8
    bcs @t1
@use2:
    lda P2(pcx)
    sta tgx
    lda P2(pcy)
    sta tgy
    inc tmp9
@t1:
    lda tmp5
    sec
    sbc tgx
    sta tmp0
    ABS
    sta tmp2
    lda tmp6
    sec
    sbc tgy
    sta tmp1
    ABS
    sta tmp3
    lda tmp2
    cmp #10
    bcs @far
    lda tmp3
    cmp #10
    bcs @far
    stx tmp7
    lda tmp9
    beq @c1
    jsr SwapPlayers
    jsr CollectPickup
    jsr SwapPlayers
    bra @c2
@c1:
    jsr CollectPickup
@c2:
    ldx tmp7
    stz p_type,x
    jmp @next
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
    sbc #$0180
    sta p_x,x
    bra @py
@ax:
    lda p_x,x
    clc
    adc #$0180
    sta p_x,x
@py:
    lda tmp3
    cmp #3
    bcc @next
    lda tmp1
    bmi @ay
    lda p_y,x
    sec
    sbc #$0180
    sta p_y,x
    bra @next
@ay:
    lda p_y,x
    clc
    adc #$0180
    sta p_y,x
@next:
    inx
    inx
    inx
    inx
    cpx #MAXP*2
    bcs @LB72A
    jmp @lp
@LB72A:
    rts

; every crate heals 3 hp; MEAT HOOK adds +1 max hp per crate, MOSS FLASK +1 regen per crate until the wave ends
CrateHeal:
    inc cr_wave
    lda stats
    clc
    adc cr_hp
    sta stats
    lda STAT_REGEN
    clc
    adc cr_rg
    sta STAT_REGEN
    lda hp
    sta tmp8
    clc
    adc #3
    clc
    adc cr_hp
    cmp stats
    bmi @h
    lda stats
@h:
    sta hp
    sec
    sbc tmp8
    beq @hx
    pha
    lda pcx
    sta fl_x
    lda pcy
    sec
    sbc #10
    sta fl_y
    lda #FL_GREEN
    sta fl_attr
    pla
    jsr SpawnFloat
@hx:
    jmp ComputeDerived

; X = pickup slot
CollectPickup:
    lda p_type,x
    cmp #4
    beq @lcrate
    cmp #3
    beq @crate
    cmp #2
    beq @heal
    lda #SFX_PICK
    jsr PlaySfx
    jmp GainStarch
@heal:
    lda #SFX_LEVEL
    jsr PlaySfx
    lda hp
    sta tmp8
    clc
    adc #4
    cmp stats
    bmi @h
    lda stats
@h:
    sta hp
    sec
    sbc tmp8
    beq @hx
    pha
    lda pcx
    sta fl_x
    lda pcy
    sec
    sbc #10
    sta fl_y
    lda #FL_GREEN
    sta fl_attr
    pla
    jsr SpawnFloat
@hx:
    rts
@lcrate:
    lda #SFX_LEVEL
    jsr PlaySfx
    jsr CrateHeal
    lda #4                              ; legendary crate: always a tier IV item
    bra @ctier
@crate:
    lda #SFX_BUY
    jsr PlaySfx
    jsr CrateHeal
    jsr RollTier
@ctier:
    sta tmp3
    lda #12
    sta tmp4
@cpick:
    lda tmp3
    asl
    tay
    lda TierListLen,y
    jsr RandN
    clc
    adc TierListOfs,y
    tay
    lda TierItems,y
    and #$00FF
    sta tmp2
    tay
    cpy #16
    bcc @cnuq
    cpy #24
    bcs @cnuq
    tya
    asl
    tax
    lda D_F770,x
    and uniq
    bne @cbad
@cnuq:
    lda ItemUnlock,y
    and #$00FF
    jsr AchOpen
    bcc @cgot
@cbad:
    dec tmp4
    bne @cpick
    lda tmp3
    cmp #2
    bcc @cgot0
    dec tmp3
    lda #12
    sta tmp4
    bra @cpick
@cgot0:
    lda #0
    sta tmp2
@cgot:
    lda tmp2
    jsr ApplyItem
    jsr ClampStats
    ; announce it on the banner line
    ldx #12
    jsr ClearRow
    lda #$2400
    sta txt_attr
    lda #.loword(Str_8380)
    sta ptr
    ldx #388
    jsr S_8489
    lda tmp3
    asl
    tay
    lda TierAttr,y
    sta txt_attr
    lda tmp2
    asl
    tay
    lda ItemNames,y
    ldx #(12*32+16)
    jsr PrintPtr
    lda #120
    sta intro_timer
    rts

GainStarch:
    lda starch
    cmp #9999
    bcs @c
    inc starch
@c:
    lda tot_souls
    cmp #60000
    bcs @ts
    inc tot_souls
@ts:
    inc xp
    lda xp
    cmp xp_need
    bcc @LB8FD
    sec
    sbc xp_need
    sta xp
    inc level
    inc pending
    ; next level needs (level+4)^2 / 2 + 6 souls
    lda lv_rg
    beq @LB8D8
    clc
    adc STAT_REGEN
    sta STAT_REGEN
    lda stats
    sec
    sbc lv_rg
    sta stats
    jsr ClampStats
    jsr ComputeDerived
    lda hp
    cmp stats
    bmi @LB8D8
    lda stats
    sta hp
@LB8D8:
    lda level
    clc
    adc #4
    cmp #90
    bcc @lc
    lda #90
@lc:
    sta tmp8
    xba
    ora tmp8
    jsr UMul
    lsr
    clc
    adc #6
    sta xp_need
    lda #5
    jsr PlaySfx
@LB8FD:
    rts

WpnIndex:
    lda w_id,x
    asl
    asl
    clc
    adc w_tier,x
    dec
    tay
    rts

UpdateWeapons:
    jsr CalcAimDir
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
    asl
    tay
    lda WpnKind,y
    cmp #1
    beq @fire
    lda aim_ok
    beq @next
    stx cur_slot
    jsr WeaponRange
    ldx cur_slot
    cmp near_dist
    bcc @next
    beq @next
@fire:
    stx cur_slot
    jsr FireWeapon
    ldx cur_slot
    lda #5
    sta w_kick,x
    jsr Cooldown
    sta w_cd,x
@next:
    inx
    inx
    cpx #12
    bcc @lp
    rts

; X = slot -> A = pixels (base + 8 per reach point + 8 per tier above I)
WeaponRange:
    lda w_id,x
    asl
    tay
    lda w_tier,x
    dec
    clc
    adc STAT_REACH
    bpl @rp
    lda #0
@rp:
    cmp #20
    bcc @rc
    lda #20
@rc:
    asl
    asl
    asl
    clc
    adc WpnRange,y
    rts

CalcAimDir:
    lda aim_ok
    beq @LB9E7
    lda aim_tx
    sec
    sbc pcx
    sta tmp0
    jsr Abs
    sta tmp2
    lda aim_ty
    sec
    sbc pcy
    sta tmp1
    jsr Abs
    sta tmp3
    asl
    cmp tmp2
    bcs @LB9B1
    lda tmp0
    bmi @LB9AC
    lda #0
    bra @LB9E4
@LB9AC:
    lda #4
    bra @LB9E4
@LB9B1:
    lda tmp2
    asl
    cmp tmp3
    bcs @LB9C6
    lda tmp1
    bmi @LB9C1
    lda #6
    bra @LB9E4
@LB9C1:
    lda #2
    bra @LB9E4
@LB9C6:
    lda tmp0
    bmi @LB9D8
    lda tmp1
    bmi @LB9D3
    lda #7
    bra @LB9E4
@LB9D3:
    lda #1
    bra @LB9E4
@LB9D8:
    lda tmp1
    bmi @w
    lda #5
    bra @LB9E4
@w:
    lda #3
@LB9E4:
    sta aim_dir
@LB9E7:
    rts

Cooldown:
    jsr WpnIndex
    lda D_F215,y
    and #$00FF
    sta tmp0
    lda tmp0
    xba
    ora #$0064
    jsr UMul
    sta tmp1
    lda V_1970
    clc
    adc weather_haste
    sta tmp2
    lda uniq
    and #$0008
    beq @LBA1C
    lda moving
    bne @LBA1C
    lda tmp2
    clc
    adc #40
    sta tmp2
@LBA1C:
    lda uniq
    and #$0010
    beq @LBA34
    lda act_n
    lsr
    cmp #40
    bcc @LBA2F
    lda #40
@LBA2F:
    clc
    adc tmp2
    sta tmp2
@LBA34:
    lda tmp2
    bpl @LBA42
    cmp #$FFCE
    bcs @LBA4A
    lda #$FFCE
    bra @LBA4A
@LBA42:
    cmp #150
    bcc @LBA4A
    lda #150
@LBA4A:
    clc
    adc #100
    tax
    lda tmp1
    jsr UDiv
    ldx cur_slot
    cmp #5
    bcs @LBA5E
    lda #5
@LBA5E:
    rts

; X = slot
FireWeapon:
    lda w_id,x
    sta cur_wid
    jsr WpnIndex
    lda STAT_DMG
    clc
    adc #10
    cmp #5
    bpl @dp
    lda #5
@dp:
    cmp #250
    bcc @dq
    lda #250
@dq:
    xba
    sta tmp3
    lda WpnDmg,y
    and #$00FF
    ora tmp3
    jsr UMul
    clc
    adc #5
    jsr Div10
    cmp #0
    bne @d2
    lda #1
@d2:
    sta bt_dmg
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
    beq @LBAD2
    ldx cur_slot
    jsr WeaponRange
    clc
    adc #24
    asl
    asl
    asl
    asl
    ldx bt_speed
    jsr UDiv
    cmp bt_life
    bcs @LBAD2
    sta bt_life
@LBAD2:
    lda D_F323,y
    ldy ptrait
    cpy #1
    bne @LBAE0
    ora #$0004
@LBAE0:
    cpy #2
    bne @LBAE8
    ora #$0001
@LBAE8:
    sta bt_flags
    lda cur_wid
    asl
    tay
    lda D_F341,y
    sta tmp4
    lda uniq
    and #$0040
    beq @LBB03
    lda tmp4
    clc
    adc #15
    sta tmp4
@LBB03:
    lda #100
    jsr RandN
    cmp tmp4
    bcs @LBB1F
    lda bt_dmg
    asl
    clc
    adc bt_dmg
    sta bt_dmg
    lda bt_tile
    and #$F1FF
    ora #$0E00
    sta bt_tile
@LBB1F:
    lda pcx
    sec
    sbc #4
    FIX
    sta bt_x
    lda pcy
    sec
    sbc #4
    FIX
    sta bt_y
    lda cur_wid
    asl
    tay
    lda WpnKind,y
    cmp #1
    bne @LBB4C
    jmp @LBC00
@LBB4C:
    jsr S_BC22
    lda cur_wid
    asl
    tay
    lda WpnKind,y
    cmp #2
    beq @LBB6C
    cmp #3
    bne @LBB63
    jmp @LBBB0
@LBB63:
    lda #1
    jsr PlaySfx
    jmp S_C254
@LBB6C:
    jsr S_C254
    lda bt_vx
    sta tmp5
    lda bt_vy
    sta tmp6
    eor #$FFFF
    inc
    jsr S_844E
    sta tmp7
    lda tmp5
    jsr S_844E
    sta tmp8
    lda tmp5
    clc
    adc tmp7
    sta bt_vx
    lda tmp6
    clc
    adc tmp8
    sta bt_vy
    jsr S_C254
    lda tmp5
    sec
    sbc tmp7
    sta bt_vx
    lda tmp6
    sec
    sbc tmp8
    sta bt_vy
    jsr S_C254
    lda #1
    jsr PlaySfx
    rts
@LBBB0:
    jsr S_C254
    lda bt_vx
    sta tmp5
    lda bt_vy
    sta tmp6
    eor #$FFFF
    inc
    jsr S_844E
    sta tmp7
    lda tmp5
    jsr S_844E
    sta tmp8
    lda #2
    sta tmp9
@LBBD0:
    lda tmp5
    clc
    adc tmp7
    sta bt_vx
    lda tmp6
    clc
    adc tmp8
    sta bt_vy
    jsr S_C254
    lda tmp5
    sec
    sbc tmp7
    sta bt_vx
    lda tmp6
    sec
    sbc tmp8
    sta bt_vy
    jsr S_C254
    asl tmp7
    asl tmp8
    dec tmp9
    bne @LBBD0
    lda #1
    jmp PlaySfx
@LBC00:
    ldy #0
@LBC03:
    lda D_F45D,y
    sta bt_vx
    lda D_F45F,y
    sta bt_vy
    phy
    jsr S_C254
    ply
    iny
    iny
    iny
    iny
    cpy #32
    bne @LBC03
    lda #1
    jsr PlaySfx
    rts

S_BC22:
    lda aim_tx
    sec
    sbc pcx
    sta tmp0
    lda aim_ty
    sec
    sbc pcy
    sta tmp1

AimVec:
    lda tmp0
    jsr Abs
    sta tmp2
    lda tmp1
    jsr Abs
    sta tmp3
    cmp tmp2
    bcs @LBC55
    lda tmp3
    lsr
    lsr
    sta tmp4
    lsr
    clc
    adc tmp4
    clc
    adc tmp2
    bra @LBC62
@LBC55:
    lda tmp2
    lsr
    lsr
    sta tmp4
    lsr
    clc
    adc tmp4
    clc
    adc tmp3
@LBC62:
    sta tmp4
@LBC64:
    lda tmp4
    cmp #256
    bcc @LBC73
    lsr tmp4
    lsr tmp2
    lsr tmp3
    bra @LBC64
@LBC73:
    lda tmp4
    bne @LBC7C
    lda #1
    sta tmp4
@LBC7C:
    lda bt_speed
    xba
    ora tmp2
    jsr UMul
    ldx tmp4
    jsr UDiv
    asl
    asl
    ldy tmp0
    ABS
    sta bt_vx
    lda bt_speed
    xba
    ora tmp3
    jsr UMul
    ldx tmp4
    jsr UDiv
    asl
    asl
    ldy tmp1
    ABS
    sta bt_vy
    ora bt_vx
    bne @LBCB7
    lda #256
    sta bt_vx
@LBCB7:
    rts

EnemyFire:
    lda tgx
    sec
    sbc e_cx,x
    sta tmp0
    lda tgy
    sec
    sbc e_cy,x
    sta tmp1
    lda tmp0
    jsr Abs
    sta tmp2
    lda tmp1
    jsr Abs
    clc
    adc tmp2
    cmp #180
    bcs @LBCED
    ldy #0
@LBCE1:
    lda eb_life,y
    beq @LBCEE
    iny
    iny
    cpy #32
    bcc @LBCE1
@LBCED:
    rts
@LBCEE:
    sty tmp6
    lda e_cx,x
    sec
    sbc #4
    FIX
    sta eb_x,y
    lda e_cy,x
    sec
    sbc #4
    FIX
    sta eb_y,y
    lda wave
    clc
    adc #20
    sta bt_speed
    jsr AimVec
    ldy tmp6
    lda bt_vx
    sta eb_vx,y
    lda bt_vy
    sta eb_vy,y
    lda #160
    sta eb_life,y
    rts

S_BD2F:
    ldy #0
@LBD32:
    lda eb_life,y
    beq @LBD3F
    iny
    iny
    cpy #32
    bcc @LBD32
    rts
@LBD3F:
    sty tmp6
    lda e_cx,x
    sec
    sbc #4
    FIX
    sta eb_x,y
    lda e_cy,x
    sec
    sbc #4
    FIX
    sta eb_y,y
    jsr AimVec
    ldy tmp6
    lda bt_vx
    sta eb_vx,y
    lda bt_vy
    sta eb_vy,y
    lda #160
    sta eb_life,y
    rts

S_BD77:
    ldy #0
@LBD7A:
    lda eb_life,y
    beq @LBD87
    iny
    iny
    cpy #32
    bcc @LBD7A
    rts
@LBD87:
    lda tgx
    clc
    adc tmp0
    sec
    sbc #4
    FIX
    sta eb_x,y
    lda tgy
    clc
    adc tmp1
    sec
    sbc #4
    FIX
    sta eb_y,y
    lda #0
    sta eb_vx,y
    sta eb_vy,y
    lda #14
    sta eb_life,y
    rts

S_BDBD:
    lda #65
    jsr RandN
    sec
    sbc #32
    sta tmp0
    lda #65
    jsr RandN
    sec
    sbc #32
    sta tmp1
    ora tmp0
    bne @LBDDB
    inc tmp0
@LBDDB:
    rts

S_BDDC:
    lda elite_t
    cmp #1500
    bcs @LBDF3
    lda boss_max100
    xba
    ora #$003C
    jsr UMul
    cmp e_hp,x
    bcc @no
@LBDF3:
    sec
    rts
@no:
    clc
    rts

; X = enemy (also in tmp7); e_timer counts think frames
EliteAct:
    lda e_type,x
    sec
    sbc #14
    asl
    tay
    lda EliteTab,y
    sta tmp8
    jmp (tmp8)
EliteTab: .word .loword(ElRhino), .loword(ElButcher), .loword(ElGargoyle), .loword(ElMother), .loword(ElColossus), .loword(ElMonk)
    .byte $1A,$BE,$1A,$BE,$1A,$BE

S_BE1A:
.a16
.i16
    rts

ElRhino:
    jsr S_BDDC
    bcc @LBE27
    lda e_timer,x
    inc
    sta e_timer,x
@LBE27:
    lda e_timer,x
    cmp #144
    bne @LBE61
    lda e_vy,x
    sta tmp0
    lda e_vx,x
    eor #$FFFF
    inc
    sta tmp1
    lda #22
    sta bt_speed
    jsr S_BD2F
    ldx tmp7
    lda tmp0
    eor #$FFFF
    inc
    sta tmp0
    lda tmp1
    eor #$FFFF
    inc
    sta tmp1
    lda #22
    sta bt_speed
    jsr S_BD2F
    ldx tmp7
@LBE61:
    rts

ElButcher:
    lda e_timer,x
    inc
    inc
    sta e_timer,x
    jsr S_BDDC
    bcs @LBE9D
    lda e_timer,x
    cmp #75
    bcc @LBED2
    stz e_timer,x
    ldy #0
@LBE7D:
    sty tmp9
    lda D_BED3,y
    sta tmp0
    lda D_BED5,y
    sta tmp1
    jsr S_BD77
    ldy tmp9
    iny
    iny
    iny
    iny
    cpy #16
    bcc @LBE7D
    lda #2
    jmp PlaySfx
@LBE9D:
    lda e_timer,x
    cmp #45
    bcc @LBED2
    stz e_timer,x
    lda #6
    sta tmp9
@LBEAD:
    lda #81
    jsr RandN
    sec
    sbc #40
    sta tmp0
    lda #81
    jsr RandN
    sec
    sbc #40
    sta tmp1
    jsr S_BD77
    dec tmp9
    bne @LBEAD
    lda #2
    jmp PlaySfx
@LBED2:
    rts
D_BED3:
    .byte $0E,$00
D_BED5:
    .byte $00,$00,$F2,$FF,$00,$00,$00,$00,$0E,$00,$00,$00,$F2,$FF

ElGargoyle:
.a16
.i16
    lda e_timer,x
    inc
    inc
    sta e_timer,x
    jsr S_BDDC
    bcs @LBF20
    lda e_timer,x
    cmp #70
    bcc @LBF41
    stz e_timer,x
    ldy #0
@LBEFE:
    sty tmp9
    lda D_BF42,y
    sta tmp0
    lda D_BF44,y
    sta tmp1
    lda #24
    sta bt_speed
    jsr S_BD2F
    ldx tmp7
    ldy tmp9
    iny
    iny
    iny
    iny
    cpy #32
    bcc @LBEFE
    rts
@LBF20:
    lda e_timer,x
    cmp #16
    bcc @LBF41
    stz e_timer,x
    lda #3
    sta tmp9
@LBF30:
    jsr S_BDBD
    lda #28
    sta bt_speed
    jsr S_BD2F
    ldx tmp7
    dec tmp9
    bne @LBF30
@LBF41:
    rts
D_BF42:
    .word tmp0
D_BF44:
    .byte $00,$00,$17,$00,$17,$00,$00,$00,$20,$00,$E9,$FF,$17,$00,$E0,$FF
    .byte $00,$00,$E9,$FF,$E9,$FF,$00,$00,$E0,$FF,$17,$00,$E9,$FF

ElMother:
.a16
.i16
    lda e_timer,x
    inc
    inc
    sta e_timer,x
    jsr S_BDDC
    bcs @LBF7F
    lda e_timer,x
    cmp #120
    bcc @LBF9E
    stz e_timer,x
    lda #1
    bra @LBF8D
@LBF7F:
    lda e_timer,x
    cmp #60
    bcc @LBF9E
    stz e_timer,x
    lda #9
@LBF8D:
    sta elite_kind
    lda #2
    sta elite_n
@LBF96:
    jsr SpawnChild
    dec elite_n
    bne @LBF96
@LBF9E:
    rts

ElColossus:
    lda e_timer,x
    inc
    inc
    sta e_timer,x
    jsr S_BDDC
    bcs @LBFBC
    lda e_timer,x
    cmp #30
    bcc @LBFDD
    stz e_timer,x
    lda #2
    bra @LBFCA
@LBFBC:
    lda e_timer,x
    cmp #16
    bcc @LBFDD
    stz e_timer,x
    lda #3
@LBFCA:
    sta tmp9
@LBFCC:
    jsr S_BDBD
    lda #16
    sta bt_speed
    jsr S_BD2F
    ldx tmp7
    dec tmp9
    bne @LBFCC
@LBFDD:
    rts

ElMonk:
    lda e_timer,x
    inc
    inc
    sta e_timer,x
    jsr S_BDDC
    bcs @LC008
    lda e_timer,x
    cmp #150
    bcc @x
    stz e_timer,x
    stz elite_kind
    lda #3
    sta elite_n
@LBFFF:
    jsr SpawnChild
    dec elite_n
    bne @LBFFF
    rts
@LC008:
    lda e_timer,x
    cmp #12
    bcc @x
    stz e_timer,x
    jsr EnemyFire
    ldx tmp7
@x:
    rts

; elite_kind = type, X = parent (tmp7): a small horror next to the elite
ExploderBurst:
    stx exb_i
    lda e_cx,x
    sta exb_x
    sta tmp5
    lda e_cy,x
    sta exb_y
    sta tmp6
    lda wave
    lsr
    clc
    adc #4
    sta tmp4
    stz tmp3
    jsr AddExplosion
    lda #$FFFF
    sta e_type,x                        ; (no souls: it took itself out)
    lda pdead
    bne @p2
    lda pcx
    sec
    sbc exb_x
    jsr Abs
    cmp #30
    bcs @p2
    lda pcy
    sec
    sbc exb_y
    jsr Abs
    cmp #30
    bcs @p2
    jsr BurstHurt
@p2:
    lda coop
    beq @x
    lda P2(pdead)
    bne @x
    lda P2(pcx)
    sec
    sbc exb_x
    jsr Abs
    cmp #30
    bcs @x
    lda P2(pcy)
    sec
    sbc exb_y
    jsr Abs
    cmp #30
    bcs @x
    jsr SwapPlayers
    jsr BurstHurt
    jsr SwapPlayers
@x:
    ldx exb_i
    rts

BurstHurt:
    lda wave
    dec
    jsr WaveDmgGrow
    clc
    adc #3
    jmp HurtRaw

; Y = splitter that just died: two splitlings tumble out of it
SplitKids:
    sty exb_i
    lda #2
    sta exb_n
@k:
    jsr FindFreeEnemy
    bcs @x
    lda #22
    jsr SpawnEnemyType                  ; (clobbers tmp0-tmp9)
    ldy exb_i
    lda exb_n
    cmp #2
    beq @l
    lda #6
    bra @o
@l:
    lda #$FFFA
@o:
    clc
    adc e_cx,y
    sec
    sbc #8
    sta tmp0
    clc
    adc #8
    sta e_cx,x
    lda tmp0
    FIX
    sta e_x,x
    lda e_cy,y
    sta e_cy,x
    sec
    sbc #8
    FIX
    sta e_y,x
    lda #8
    sta e_spawn,x
    dec exb_n
    bne @k
@x:
    ldy exb_i
    rts

; elite_kind = type, X = parent (tmp7): a small horror next to the elite
SpawnChild:
    stx elite_par
    jsr FindFreeEnemy
    bcs @x
    lda elite_kind
    jsr SpawnEnemyType                  ; (clobbers tmp0-tmp9 and tmp7)
    lda elite_par
    sta tmp7
    tay
    lda #49
    jsr RandN
    sec
    sbc #24
    clc
    adc e_cx,y
    sec
    sbc #8
    FIX
    sta e_x,x
    lda #49
    jsr RandN
    sec
    sbc #24
    clc
    adc e_cy,y
    sec
    sbc #8
    FIX
    sta e_y,x
    lda #20
    sta e_spawn,x
@x:
    lda elite_par
    sta tmp7
    tax
    rts

UpdateEBullets:
    ldx #0
@lp:
    lda eb_life,x
    bne @LC171
    jmp @LC236
@LC171:
    dec
    sta eb_life,x
    bne @LC17A
    jmp @LC236
@LC17A:
    lda eb_x,x
    clc
    adc eb_vx,x
    sta eb_x,x
    PIX
    cmp #4
    bcs @LC192
    jmp @LC233
@LC192:
    cmp #508
    bcc @LC19A
    jmp @LC233
@LC19A:
    clc
    adc #4
    sta tmp0
    lda eb_y,x
    clc
    adc eb_vy,x
    sta eb_y,x
    PIX
    cmp #28
    bcs @LC1B8
    jmp @LC233
@LC1B8:
    cmp #508
    bcc @LC1C0
    jmp @LC233
@LC1C0:
    clc
    adc #4
    sta tmp1
    lda pdead
    bne @LC1F7
    lda tmp0
    sec
    sbc pcx
    ABS
    cmp #7
    bcs @LC1F7
    lda tmp1
    sec
    sbc pcy
    ABS
    cmp #7
    bcs @LC1F7
    lda dash_timer
    bne @LC1F7
    jsr S_C241
    bra @LC236
@LC1F7:
    lda coop
    beq @LC236
    lda P2(pdead)
    bne @LC236
    lda tmp0
    sec
    sbc P2(pcx)
    ABS
    cmp #7
    bcs @LC236
    lda tmp1
    sec
    sbc P2(pcy)
    ABS
    cmp #7
    bcs @LC236
    lda P2(dash_timer)
    bne @LC236
    jsr SwapPlayers
    jsr S_C241
    jsr SwapPlayers
    bra @LC236
@LC233:
    stz eb_life,x
@LC236:
    inx
    inx
    cpx #32
    beq @LC240
    jmp @lp
@LC240:
    rts

S_C241:
    stz eb_life,x
    stx tmp7
    lda wave
    dec
    jsr WaveDmgGrow
    inc                                 ; 1 + growth per wave, like contact damage
    jsr HurtRaw
    ldx tmp7
    rts

S_C254:
    ldx #0
@LC257:
    lda b_life,x
    beq @LC264
    inx
    inx
    cpx #48
    bcc @LC257
    rts
@LC264:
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
    lda bt_flags
    sta b_flags,x
    lda cur_player
    sta b_owner,x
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
    lda b_flags,x
    and #2
    beq @dn
    jsr BulletBoom
@dn:
    jmp @next
@mv:
    lda b_flags,x
    and #1
    beq @nh
    txa
    lsr
    eor frame
    and #1
    bne @nh
    jsr SteerBullet
@nh:
    lda b_x,x
    clc
    adc b_vx,x
    sta b_x,x
    PIX
    cmp #4
    bcs @LC2E8
    jmp @kill
@LC2E8:
    cmp #508
    bcc @LC2F0
    jmp @kill
@LC2F0:
    clc
    adc #4
    sta tmp0
    lda b_y,x
    clc
    adc b_vy,x
    sta b_y,x
    PIX
    cmp #28
    bcs @LC30E
    jmp @kill
@LC30E:
    cmp #508
    bcc @LC316
    jmp @kill
@LC316:
    clc
    adc #4
    sta tmp1
    txa
    lsr
    eor frame
    and #1
    beq @LC328
    jmp @next
@LC328:
    ldy #0
@el:
    cpy act_n
    bcs @crates
    lda act_cx,y
    sec
    sbc tmp0
    ABS
    cmp act_r,y
    bcs @en
    lda act_cy,y
    sec
    sbc tmp1
    ABS
    cmp act_r,y
    bcs @en
    lda act_idx,y
    cmp b_last,x
    beq @en
    phy
    tay
    lda e_type,y
    bmi @gone
    jsr BulletHit
    ply
    bra @next
@gone:
    ply
@en:
    iny
    iny
    bra @el
    ; a bullet flying over a loot crate opens it for its owner
@crates:
    ldy #0
@cl:
    cpy cr_n
    bcs @next
    lda cr_px,y
    sec
    sbc tmp0
    ABS
    cmp #10
    bcs @cn
    lda cr_py,y
    sec
    sbc tmp1
    ABS
    cmp #10
    bcs @cn
    stx cb_bul
    lda cr_pi,y
    sta cb_pk
    tax
    lda p_type,x
    cmp #3
    bcc @cq
    lda cb_bul
    tax
    lda b_owner,x
    ldx cb_pk
    beq @cp1
    lda P2(pdead)
    bne @cskip
    jsr SwapPlayers
    jsr CollectPickup
    jsr SwapPlayers
    bra @cq
@cp1:
    lda pdead
    bne @cskip
    jsr CollectPickup
@cq:
    ldx cb_pk
    stz p_type,x
@cskip:
    ldx cb_bul
    jmp @next
@cn:
    iny
    iny
    bra @cl
@kill:
    stz b_life,x
@next:
    inx
    inx
    cpx #MAXB*2
    bcs @LC3E8
    jmp @lp
@LC3E8:
    rts

SteerBullet:
    lda b_owner,x
    beq @p1
    lda P2(aim_ok)
    beq @no
    lda P2(aim_tx)
    sta tmp3
    lda P2(aim_ty)
    sta tmp4
    bra @tok
@p1:
    lda aim_ok
    bne @p1ok
@no:
    rts
@p1ok:
    lda aim_tx
    sta tmp3
    lda aim_ty
    sta tmp4
@tok:
    lda b_x,x
    PIX
    clc
    adc #4
    sta tmp2
    lda tmp3
    cmp tmp2
    beq @vy
    bcc @l
    lda b_vx,x
    clc
    adc #10
    cmp #$8000
    bcs @sx
    cmp #175
    bcc @sx
    lda #175
    bra @sx
@l:
    lda b_vx,x
    sec
    sbc #10
    cmp #$8000
    bcc @sx
    cmp #$10000-175
    bcs @sx
    lda #$10000-175
@sx:
    sta b_vx,x
@vy:
    lda b_y,x
    PIX
    clc
    adc #4
    sta tmp2
    lda tmp4
    cmp tmp2
    beq @x
    bcc @u
    lda b_vy,x
    clc
    adc #10
    cmp #$8000
    bcs @sy
    cmp #175
    bcc @sy
    lda #175
    bra @sy
@u:
    lda b_vy,x
    sec
    sbc #10
    cmp #$8000
    bcc @sy
    cmp #$10000-175
    bcs @sy
    lda #$10000-175
@sy:
    sta b_vy,x
@x:
    rts

; X = bullet: explosion at its position
BulletBoom:
    lda b_x,x
    PIX
    clc
    adc #4
    sta tmp5
    lda b_y,x
    PIX
    clc
    adc #4
    sta tmp6
    lda b_dmg,x
    sta tmp4
    lda b_owner,x
    sta tmp3
    jmp AddExplosion

AddExplosion:
    phx
    ldx #0
@f:
    lda ex_t,x
    beq @put
    inx
    inx
    cpx #MAXEX*2
    bcc @f
    plx
    rts
@put:
    lda #14
    sta ex_t,x
    lda tmp5
    sta ex_x,x
    lda tmp6
    sta ex_y,x
    lda tmp4
    sta ex_dmg,x
    lda tmp3
    sta ex_own,x
    lda #SFX_BOOM
    jsr PlaySfx
    plx
    rts

; apply pending explosion damage (once per explosion)
ProcessExplosions:
    ldx #0
@lp:
    lda ex_dmg,x
    bne @LC502
    jmp @nx
@LC502:
    stx tmp7
    lda ex_own,x
    sta kill_owner
    ldy #0
@el:
    lda e_type,y
    bmi @en
    lda e_spawn,y
    bne @en
    lda e_cx,y
    sec
    sbc ex_x,x
    jsr Abs
    cmp #30
    bcs @en
    lda e_cy,y
    sec
    sbc ex_y,x
    jsr Abs
    cmp #30
    bcs @en
    lda e_hp,y
    sec
    sbc ex_dmg,x
    sta e_hp,y
    phy
    lda ex_own,x
    asl
    tay
    lda ex_dmg,x
    clc
    adc dmg_dealt,y
    sta dmg_dealt,y
    ply
    lda #6
    sta e_flash,y
    lda e_cx,y
    sta fl_x
    lda e_cy,y
    sec
    sbc #12
    sta fl_y
    lda #FL_GREY
    sta fl_attr
    lda ex_dmg,x
    jsr SpawnFloat
    lda e_hp,y
    beq @kill
    bpl @en
@kill:
    jsr KillEnemy
    ldx tmp7
@en:
    iny
    iny
    cpy #MAXE*2
    bcc @el
    ldx tmp7
    stz ex_dmg,x
@nx:
    inx
    inx
    cpx #MAXEX*2
    beq @LC593
    jmp @lp
@LC593:
    rts

; X = bullet, Y = enemy
; X = bullet, Y = enemy
BulletHit:
    lda b_owner,x
    sta kill_owner
    lda b_flags,x
    and #4
    beq @nls
    lda #100
    jsr RandN
    cmp #20
    bcs @nls
    lda b_owner,x
    jsr HealOwner
@nls:
    lda b_flags,x
    and #2
    beq @nbm
    phy
    jsr BulletBoom
    ply
@nbm:
    lda b_flags,x
    and #8
    beq @LC5CD
    lda #180
    sta e_burn,y
@LC5CD:
    phx
    lda e_type,y
    asl
    tax
    lda EtFlag,x
    plx
    and #$0008
    beq @LC5E5
    lda e_hp,y
    dec
    sta e_hp,y
    bra @LC600
@LC5E5:
    lda e_hp,y
    sec
    sbc b_dmg,x
    sta e_hp,y
    phy
    lda b_owner,x
    asl
    tay
    lda b_dmg,x
    clc
    adc dmg_dealt,y
    sta dmg_dealt,y
    ply
@LC600:
    lda #6
    sta e_flash,y
    lda e_cx,y
    sta fl_x
    lda e_cy,y
    sec
    sbc #12
    sta fl_y
    lda #$2800
    sta fl_attr
    lda b_dmg,x
    jsr SpawnFloat
    lda hit_sfx_cd
    bne @LC631
    lda #4
    sta hit_sfx_cd
    lda #2
    jsr PlaySfx
@LC631:
    lda e_type,y
    jsr IsBig
    beq @LC653
    lda b_vx,x
    jsr S_844E
    clc
    adc e_x,y
    sta e_x,y
    lda b_vy,x
    jsr S_844E
    clc
    adc e_y,y
    sta e_y,y
@LC653:
    lda e_hp,y
    beq @LC65A
    bpl @LC65D
@LC65A:
    jsr KillEnemy
@LC65D:
    tya
    sta b_last,x
    lda b_pierce,x
    beq @LC66B
    dec
    sta b_pierce,x
    rts
@LC66B:
    stz b_life,x
    rts

DrawHUD:
    lda coop
    beq @LC677
    jmp L_C866
@LC677:
    ldx #$2000
    lda hp
    asl
    clc
    adc hp
    cmp stats
    bpl @LC68A
    ldx #$2800
@LC68A:
    stx txt_attr
    lda #3
    sta num_w
    lda hp
    ldx #36
    jsr PrintNum
    lda stats
    pha
    lda #$2000
    sta txt_attr
    lda #3
    sta num_w
    pla
    ldx #40
    jsr PrintNum
    lda wave
    pha
    lda #$2400
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #87
    jsr PrintNum
    lda wave
    cmp #20
    beq @LC6E1
    lda wave_sec
    pha
    lda #$2000
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #92
    jsr PrintNum
@LC6E1:
    lda starch
    pha
    lda #$3C00
    sta txt_attr
    lda #4
    sta num_w
    pla
    ldx #59
    jsr PrintNum
    lda level
    pha
    lda #$2C00
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #68
    jsr PrintNum
    lda xp
    sta tmp0
    lda xp_need
    sta tmp1
@LC715:
    lda tmp1
    cmp #256
    bcc @LC722
    lsr tmp1
    lsr tmp0
    bra @LC715
@LC722:
    lda tmp0
    xba
    ora #$000A
    jsr UMul
    ldx tmp1
    jsr UDiv
    cmp #10
    bcc @LC738
    lda #10
@LC738:
    sta tmp0
    ldx #142
    ldy #0
@LC740:
    lda #$2C03
    cpy tmp0
    bcc @LC74A
    lda #$303F
@LC74A:
    sta V_0800,x
    inx
    inx
    iny
    cpy #10
    bne @LC740
    ldx #44
    jsr S_C7DA
    ldx boss_idx
    bmi @LC79E
    lda #$2800
    sta txt_attr
    lda #120
    tax
    lda #75
    jsr PutChar
    ldx boss_idx
    lda e_hp,x
    bpl @LC77A
    lda #0
@LC77A:
    ldx boss_max100
    jsr UDiv
    pha
    lda #$2800
    sta txt_attr
    lda #3
    sta num_w
    pla
    ldx #121
    jsr PrintNum
    lda #124
    tax
    lda #37
    jsr PutChar
    bra @LC7B3
@LC79E:
    jsr IsBossWave
    bcc @LC7B3
    lda #$2000
    sta txt_attr
    lda #.loword(Str_838C)
    sta ptr
    ldx #120
    jsr S_8489
@LC7B3:
    lda dash_cd
    bne @LC7C9
    lda #$2C00
    sta txt_attr
    lda #.loword(Str_8392)
    sta ptr
    ldx #97
    jsr S_8489
    rts
@LC7C9:
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8397)
    sta ptr
    ldx #97
    jsr S_8489
    rts

S_C7DA:
    stx tmp8
    lda stats
    beq @LC83E
    sta tmp1
    lda hp
    bpl @LC7EB
    lda #0
@LC7EB:
    sta tmp0
@LC7ED:
    lda tmp1
    cmp #256
    bcc @LC7FA
    lsr tmp1
    lsr tmp0
    bra @LC7ED
@LC7FA:
    lda tmp0
    xba
    ora bar_w
    jsr UMul
    ldx tmp1
    jsr UDiv
    cmp bar_w
    bcc @LC810
    lda bar_w
@LC810:
    ldx hp
    beq @LC81B
    cmp #0
    bne @LC81B
    inc
@LC81B:
    sta tmp0
    lda tmp8
    asl
    tax
    ldy #0
@LC824:
    lda #$2803
    cpy tmp0
    bcc @LC82E
    lda #$303F
@LC82E:
    sta V_0800,x
    inx
    inx
    iny
    cpy bar_w
    bne @LC824
    lda #1
    sta bg3_dirty
@LC83E:
    rts

NoClock:
    lda coop
    bne @LC855
    lda #$2800
    sta txt_attr
    lda #.loword(Str_839C)
    sta ptr
    ldx #92
    jsr S_8489
    rts
@LC855:
    lda #$2800
    sta txt_attr
    lda #.loword(Str_839F)
    sta ptr
    ldx #104
    jsr S_8489
    rts

L_C866:
    lda #32
    sta tmp8
    lda #$2400
    sta tmp9
    jsr S_C96B
    jsr SwapPlayers
    lda #64
    sta tmp8
    lda #$3400
    sta tmp9
    jsr S_C96B
    jsr SwapPlayers
    lda wave
    pha
    lda #$2400
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #101
    jsr PrintNum
    lda wave
    cmp #20
    beq @LC8B8
    lda wave_sec
    pha
    lda #$2000
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #104
    jsr PrintNum
@LC8B8:
    ldx boss_idx
    bmi @LC8F7
    lda #$2800
    sta txt_attr
    ldx #108
    lda #75
    jsr PutChar
    ldx boss_idx
    lda e_hp,x
    bpl @LC8D6
    lda #0
@LC8D6:
    ldx boss_max100
    jsr UDiv
    pha
    lda #$2800
    sta txt_attr
    lda #3
    sta num_w
    pla
    ldx #109
    jsr PrintNum
    ldx #112
    lda #37
    jsr PutChar
@LC8F7:
    lda pdead
    ora P2(pdead)
    bne @LC910
    lda #$2000
    sta txt_attr
    lda #.loword(Str_83A2)
    sta ptr
    ldx #129
    jsr S_8489
    rts
@LC910:
    lda revive_t
    beq @LC944
    lda #$3400
    sta txt_attr
    lda #.loword(Str_83BD)
    sta ptr
    ldx #129
    jsr S_8489
    lda revive_t
    ldx #60
    jsr UDiv
    eor #$0003
    pha
    lda #$3400
    sta txt_attr
    lda #1
    sta num_w
    pla
    ldx #140
    jsr PrintNum
    rts
@LC944:
    lda pdead
    bne @LC95A
    lda #$2800
    sta txt_attr
    lda #.loword(Str_83D8)
    sta ptr
    ldx #129
    jsr S_8489
    rts
@LC95A:
    lda #$2800
    sta txt_attr
    lda #.loword(Str_83F4)
    sta ptr
    ldx #129
    jsr S_8489
    rts

S_C96B:
    lda tmp9
    sta txt_attr
    ldx tmp8
    lda #49
    ldy char_attr
    beq @LC97C
    lda #50
@LC97C:
    jsr PutChar
    ldx tmp8
    inx
    lda #80
    jsr PutChar
    lda pdead
    beq @LC99F
    lda #$2800
    sta txt_attr
    ldx tmp8
    inx
    inx
    inx
    lda #.loword(Str_879B)
    jsr PrintPtr
    bra @LC9E5
@LC99F:
    ldx #$2000
    lda hp
    asl
    clc
    adc hp
    cmp stats
    bpl @LC9B2
    ldx #$2800
@LC9B2:
    stx txt_attr
    lda #3
    sta num_w
    lda tmp8
    clc
    adc #3
    tax
    lda hp
    jsr PrintNum
    lda #$2000
    sta txt_attr
    lda tmp8
    clc
    adc #6
    tax
    lda #47
    jsr PutChar
    lda tmp8
    clc
    adc #7
    tax
    lda stats
    jsr PrintNum
@LC9E5:
    lda tmp8
    sta hud_row
    lda tmp8
    clc
    adc #11
    tax
    lda #8
    sta bar_w
    jsr S_C7DA
    lda #10
    sta bar_w
    lda hud_row
    sta tmp8
    lda #$2C00
    sta txt_attr
    lda tmp8
    clc
    adc #20
    tax
    lda #76
    jsr PutChar
    lda #2
    sta num_w
    lda tmp8
    clc
    adc #21
    tax
    lda level
    jsr PrintNum
    lda #$3C00
    sta txt_attr
    lda tmp8
    clc
    adc #24
    tax
    lda #64
    jsr PutChar
    lda #4
    sta num_w
    lda tmp8
    clc
    adc #25
    tax
    lda starch
    jmp PrintNum

S_CA4D:
    jsr OamBegin
    jsr S_CD3F
    lda coop
    beq @LCA64
    jsr SwapPlayers
    jsr S_CD3F
    jsr S_CF43
    jsr SwapPlayers
@LCA64:
    ldx #0
@LCA67:
    lda e_type,x
    bpl @LCA6F
    jmp @LCC2E
@LCA6F:
    stx tmp7
    lda e_x,x
    PIX
    sta o_x
    lda e_y,x
    PIX
    sta o_y
    lda e_spawn,x
    beq @LCAB1
    lda #$2220
    sta o_ta
    lda e_hs,x
    cmp #16
    bne @LCAA9
    lda o_x
    clc
    adc #8
    sta o_x
    lda o_y
    clc
    adc #8
    sta o_y
@LCAA9:
    jsr OamPut16
    ldx tmp7
    jmp @LCC2E
@LCAB1:
    lda e_type,x
    asl
    tay
    lda e_type,x
    jsr IsBig
    beq @LCB3C
    lda EtFlag,y
    and #$0010
    bne @LCB17
    lda EtFlag,y
    and #$0080
    beq @LCAE9
    phy
    lda frame
    lsr
    lsr
    lsr
    and #$0003
    tay
    lda D_FC88,y
    and #$00FF
    clc
    adc o_y
    sta o_y
    ply
    lda EtTile,y
    bra @LCB0B
@LCAE9:
    lda EtFlag,y
    and #$0100
    beq @LCB00
    lda frame
    lsr
    lsr
    and #$0001
    eor #$FFFF
    sec
    adc o_y
    sta o_y
@LCB00:
    lda frame
    and #$0008
    lsr
    lsr
    clc
    adc EtTile,y
@LCB0B:
    sta o_ta
    lda pcx
    cmp e_cx,x
    bcs @LCB25
    bra @LCB1E
@LCB17:
    lda EtTile,y
    sta o_ta
    bra @LCB25
@LCB1E:
    lda o_ta
    ora #$4000
    sta o_ta
@LCB25:
    lda e_flash,x
    beq @LCB34
    lda o_ta
    and #$F1FF
    ora #$0E00
    sta o_ta
@LCB34:
    jsr OamPut16
    ldx tmp7
    jmp @LCC2E
@LCB3C:
    lda e_type,x
    cmp #3
    bne @elq
    lda #$2622
    sta bq0
    lda #$2624
    sta bq1
    lda #$2626
    sta bq2
    lda #$2628
    sta bq3
    lda #0
    sta bstyle
    bra @LCB8C
@elq:
    sec
    sbc #14
    asl
    tay
    lda EliteStyle,y
    sta bstyle
    tya
    asl
    asl
    tay
    lda ElQuads,y
    sta bq0
    lda ElQuads+2,y
    sta bq1
    lda ElQuads+4,y
    sta bq2
    lda ElQuads+6,y
    sta bq3
@LCB8C:
    lda e_flash,x
    beq @LCBA7
    ldy #0
@LCB94:
    lda bq0,y
    and #$F1FF
    ora #$0E00
    sta bq0,y
    iny
    iny
    cpy #8
    bcc @LCB94
@LCBA7:
    lda frame
    lsr
    lsr
    lsr
    and #$0003
    asl
    asl
    asl
    sta tmp9
    lda bstyle
    asl
    asl
    asl
    asl
    asl
    clc
    adc tmp9
    sta tmp9
    lda o_x
    sta bqx
    lda o_y
    sta bqy
    ldy #0
@LCBCE:
    sty tmp8
    tya
    asl
    clc
    adc tmp9
    tax
    lda D_FC98,x
    and #$00FF
    cmp #128
    bcc @LCBE4
    ora #$FF00
@LCBE4:
    clc
    adc bqx
    ldy tmp8
    cpy #2
    beq @LCBF4
    cpy #6
    bne @LCBF8
@LCBF4:
    clc
    adc #16
@LCBF8:
    sta o_x
    lda D_FC99,x
    and #$00FF
    cmp #128
    bcc @LCC08
    ora #$FF00
@LCC08:
    clc
    adc bqy
    ldy tmp8
    cpy #4
    bcc @LCC17
    clc
    adc #16
@LCC17:
    sta o_y
    ldy tmp8
    lda bq0,y
    sta o_ta
    jsr OamPut16
    ldy tmp8
    iny
    iny
    cpy #8
    bcc @LCBCE
    ldx tmp7
@LCC2E:
    inx
    inx
    cpx #64
    bcs @LCC38
    jmp @LCA67
@LCC38:
    jsr S_CF43
    ldx #0
@LCC3E:
    lda ex_t,x
    beq @LCC76
    dec
    sta ex_t,x
    stx tmp7
    lsr
    and #$0001
    clc
    adc #$353A
    sta o_ta
    ldy #0
@LCC56:
    lda ex_x,x
    clc
    adc D_F3F5,y
    sta o_x
    lda ex_y,x
    clc
    adc D_F3FD,y
    sta o_y
    phy
    jsr OamPut8
    ply
    ldx tmp7
    iny
    iny
    cpy #8
    bne @LCC56
@LCC76:
    inx
    inx
    cpx #8
    bne @LCC3E
    ldx #0
@LCC80:
    lda eb_life,x
    beq @LCCA7
    stx tmp7
    lda eb_x,x
    PIX
    sta o_x
    lda eb_y,x
    PIX
    sta o_y
    lda #$3448
    sta o_ta
    jsr OamPut8
    ldx tmp7
@LCCA7:
    inx
    inx
    cpx #32
    bne @LCC80
    ldx #0
@LCCB1:
    lda b_life,x
    beq @bn
    stx tmp7
    lda b_x,x
    PIX
    sta o_x
    lda b_y,x
    PIX
    sta o_y
    lda b_tile,x
    sta o_ta
    jsr OamPut8
    ldx tmp7
@bn:
    inx
    inx
    cpx #MAXB*2
    bne @LCCB1
    ; pickups
    ldx #0
@pl:
    lda p_type,x
    beq @pn
    stx tmp7
    lda p_x,x
    PIX
    sta o_x
    lda p_y,x
    PIX
    sta o_y
    lda p_type,x
    cmp #2
    beq @sprout
    cmp #3
    beq @crate
    cmp #4
    beq @lcrate
    lda #$2445
    bra @pt
@sprout:
    lda #$2446
    bra @pt
@lcrate:
    lda frame
    and #$0008
    beq @crate
    lda #$2F52                          ; legendary crate glints
    bra @pt
@crate:
    lda #$2952
@pt:
    sta o_ta
    jsr OamPut8
    ldx tmp7
@pn:
    inx
    inx
    cpx #MAXP*2
    bne @pl
    jsr DrawFloats
    jsr OamEnd
    rts

S_CD3F:
    lda pdead
    bne @LCD47
    jmp @LCDCD
@LCD47:
    lda coop
    bne @LCD4F
    jmp @LCE2A
@LCD4F:
    lda #255
    sta o_sz
    lda frame
    and #$0008
    beq @LCD65
    lda revive_t
    beq @LCD65
    lda #$3750
    bra @LCD68
@LCD65:
    lda #$2750
@LCD68:
    sta o_ta
    stz tmp5
    lda px
    PIX
    sta o_x
    sec
    sbc cam_x
    bpl @LCD81
    lda #0
    inc tmp5
@LCD81:
    cmp #240
    bcc @LCD8B
    lda #240
    inc tmp5
@LCD8B:
    sta tmp3
    lda py
    PIX
    sta o_y
    sec
    sbc cam_y
    bpl @LCDA2
    lda #0
    inc tmp5
@LCDA2:
    cmp #208
    bcc @LCDAC
    lda #208
    inc tmp5
@LCDAC:
    sta tmp4
    lda tmp5
    beq @LCDCA
    lda frame
    and #$0008
    bne @LCDBC
    jmp @LCE2A
@LCDBC:
    lda tmp3
    clc
    adc cam_x
    sta o_x
    lda tmp4
    clc
    adc cam_y
    sta o_y
@LCDCA:
    jmp OamPutC
@LCDCD:
    lda V_1914
    bne @LCDD7
    lda inv_timer
    beq @LCDDE
@LCDD7:
    lda frame
    and #$0004
    bne @LCE2A
@LCDDE:
    lda px
    PIX
    sta o_x
    jsr S_CF27
    sta tmp5
    lda py
    PIX
    sec
    sbc tmp5
    sta o_y
    lda #0
    ldx moving
    beq @LCE0C
    lda anim
    and #$0008
    lsr
    lsr
@LCE0C:
    ora char_attr
    ora #$2000
    ldx face_left
    beq @LCE1A
    ora #$4000
@LCE1A:
    ldx dash_timer
    beq @LCE25
    and #$F1FF
    ora #$0E00
@LCE25:
    sta o_ta
    jsr OamPut16
@LCE2A:
    rts

SpawnFloat:
    phx
    phy
    sta fl_val
    ldx #0
    ldy #0
    lda #$7FFF
    sta fl_old
@LCE3C:
    lda V_1716,x
    beq @LCE52
    cmp fl_old
    bcs @LCE4A
    sta fl_old
    txy
@LCE4A:
    inx
    inx
    cpx #16
    bcc @LCE3C
    tyx
@LCE52:
    lda #36
    sta V_1716,x
    lda fl_x
    sta V_1766,x
    lda fl_y
    sta V_1776,x
    lda fl_val
    sta V_1786,x
    lda fl_attr
    sta V_1796,x
    ply
    plx
    rts

DrawFloats:
    ldx #0
@LCE76:
    lda V_1716,x
    bne @LCE7E
    jmp @LCF1C
@LCE7E:
    dec
    sta V_1716,x
    stx tmp7
    lda #36
    sec
    sbc V_1716,x
    lsr
    sta tmp6
    lda V_1776,x
    sec
    sbc tmp6
    sta o_y
    lda V_1786,x
    bpl @LCEA6
    eor #$FFFF
    inc
    sta tmp5
    lda #330
    bra @LCEB3
@LCEA6:
    sta tmp5
    lda V_1796,x
    cmp #$2400
    bne @LCEC8
    lda #331
@LCEB3:
    ora V_1796,x
    sta o_ta
    lda V_1766,x
    sec
    sbc #12
    sta o_x
    jsr OamPut8
    ldx tmp7
    bra @LCED1
@LCEC8:
    lda V_1766,x
    sec
    sbc #8
    sta o_x
@LCED1:
    lda V_1766,x
    sec
    sbc #4
    sta o_x
    lda tmp5
    cmp #10
    bcc @LCF0C
    cmp #100
    bcc @LCEEB
    lda #99
    sta tmp5
@LCEEB:
    lda tmp5
    jsr Div10
    sta tmp5
    clc
    adc #320
    ora V_1796,x
    sta o_ta
    jsr OamPut8
    ldx tmp7
    lda div_rem
    sta tmp5
    lda o_x
    clc
    adc #6
    sta o_x
@LCF0C:
    lda tmp5
    clc
    adc #320
    ora V_1796,x
    sta o_ta
    jsr OamPut8
    ldx tmp7
@LCF1C:
    inx
    inx
    cpx #16
    bcs @LCF26
    jmp @LCE76
@LCF26:
    rts

S_CF27:
    lda moving
    beq @LCF3B
    lda anim
    lsr
    and #$0003
    tax
    lda D_CF3F,x
    and #$00FF
    rts
@LCF3B:
    lda #0
    rts
D_CF3F:
    .byte $00,$01,$02,$01

S_CF43:
.a16
.i16
    lda pdead
    ora V_1914
    beq @LCF4E
    jmp @LD018
@LCF4E:
    lda pchar
    asl
    tay
    lda D_F990,y
    beq @LCF9A
    ldx face_left
    beq @LCF60
    ora #$4000
@LCF60:
    sta o_ta
    lda px
    PIX
    ldx face_left
    beq @LCF76
    clc
    adc D_F9C0,y
    bra @LCF7A
@LCF76:
    clc
    adc D_F9A8,y
@LCF7A:
    sta o_x
    lda py
    PIX
    clc
    adc D_F9D8,y
    sta o_y
    jsr S_CF27
    sta tmp5
    lda o_y
    sec
    sbc tmp5
    sta o_y
    jsr OamPut8
@LCF9A:
    ldx #0
@LCF9D:
    lda w_id,x
    bmi @LD011
    stx tmp7
    lda w_kick,x
    beq @LCFAD
    dec
    sta w_kick,x
@LCFAD:
    lda aim_dir
    asl
    tay
    lda w_id,x
    cmp #3
    bne @LCFC2
    lda frame
    and #$0018
    lsr
    lsr
    tay
@LCFC2:
    sty tmp6
    lda w_id,x
    asl
    tax
    lda D_F3D7,x
    ldx tmp7
    clc
    adc D_F405,y
    clc
    adc #$2800
    ora D_F415,y
    sta o_ta
    lda pcx
    clc
    adc D_F445,x
    sec
    sbc #4
    sta o_x
    lda pcy
    clc
    adc D_F451,x
    sec
    sbc #4
    sta o_y
    lda w_kick,x
    beq @LD00C
    ldy tmp6
    lda o_x
    sec
    sbc D_F425,y
    sta o_x
    lda o_y
    sec
    sbc D_F435,y
    sta o_y
@LD00C:
    jsr OamPut8
    ldx tmp7
@LD011:
    inx
    inx
    cpx #12
    bne @LCF9D
@LD018:
    rts

EndWave:
    stz flash_red
    stz tmp6
    ; bank all pickups, clear field
    ldx #0
@p:
    lda p_type,x
    cmp #1
    bne @np
    stx tmp7
    ; co-op: leftover souls on the field are shared out in turn
    lda coop
    beq @g1
    inc tmp6
    lda tmp6
    and #1
    beq @g1
    jsr SwapPlayers
    jsr GainStarch
    jsr SwapPlayers
    bra @gd
@g1:
    jsr GainStarch
@gd:
    ldx tmp7
@np:
    stz p_type,x
    inx
    inx
    cpx #MAXP*2
    bne @p
    jsr EndWavePlayer
    lda coop
    beq @one
    jsr SwapPlayers
    jsr EndWavePlayer
    jsr SwapPlayers
@one:
    jsr CheckAch
    lda wave
    cmp #LAST_WAVE
    bne @nlast
    lda endless
    bne @esv
    jsr RunErase
    jmp SetupWin                        ; dawn: the run is over
@esv:
    jsr RunSave
    jmp SetupWin                        ; the Rot King is dead, but the night goes on
@nlast:
    jsr RunSave

AfterWave:
    lda #SFX_LEVEL
    jsr PlaySfx
    lda pending
    bne @lvl
    lda coop
    beq @shop
    lda P2(pending)
    beq @shop
@lvl:
    jmp SetupLevel
@shop:
    jmp SetupShop

; harvest and the hungry gut for the active player
EndWavePlayer:
    lda cr_rg
    beq @nr
    sta tmp0
    lda cr_wave
    beq @nr
    lda STAT_REGEN
@sl:
    sec
    sbc tmp0
    dec cr_wave
    bne @sl
    sta STAT_REGEN
@nr:
    stz cr_wave
    ; harvest and the hungry gut for the active player
    lda STAT_HARV
    beq @nh
    bmi @nh
    clc
    adc starch
    sta starch
@nh:
    lda uniq
    and #$0080
    beq @ng
    lda stats
    clc
    adc #2
    sta stats
@ng:
    rts

; ================================================================ LEVEL UP
SetupLevel:
    stz lvl_pad
    lda pending
    bne @go
    ; only player 2 has levels waiting: their pad chooses
    jsr SwapPlayers
    lda #1
    sta lvl_pad
@go:
    lda #ST_LEVEL
    sta state
    stz brightness
    lda #SC_LEVEL
    jsr SceneLoad
    stz menu_cur
    jsr SetPalMenu
    jsr S_D105
    jmp L_D160

S_D105:
    jsr S_D139
    sta V_19AA
@LD10B:
    jsr S_D139
    cmp V_19AA
    beq @LD10B
    sta V_19AC
@LD116:
    jsr S_D139
    cmp V_19AA
    beq @LD116
    cmp V_19AC
    beq @LD116
    sta V_19AE
    jsr RollTier
    sta upg_tier
    jsr RollTier
    sta V_19B2
    jsr RollTier
    sta V_19B4
    rts

S_D139:
    lda #9
    jsr RandN
    cmp #1
    bne @LD150
    lda #2
    jsr RandN
    bne @LD150
    lda #0
    rts
@LD150:
    rts

S_D151:
    lda V_19AA,y
    asl
    tax
    lda upg_tier,y
    xba
    ora D_F7A0,x
    jmp UMul

L_D160:
    jsr ClearBG3
    jsr OamBegin
    lda #$2400
    sta txt_attr
    lda #.loword(Str_8410)
    sta ptr
    ldx #75
    jsr S_8489
    lda #$2000
    sta txt_attr
    lda #.loword(Str_841A)
    sta ptr
    ldx #133
    jsr S_8489
    lda coop
    beq @LD1B2
    lda lvl_pad
    bne @LD1A2
    lda #$2400
    sta txt_attr
    lda #.loword(Str_8431)
    sta ptr
    ldx #66
    jsr S_8489
    bra @LD1B2
@LD1A2:
    lda #$3400
    sta txt_attr
    lda #.loword(Str_8434)
    sta ptr
    ldx #66
    jsr S_8489
@LD1B2:
    lda #0
    sta tmp0
@LD1B7:
    lda tmp0
    asl
    tay
    sty tmp1
    lda tmp0
    asl
    asl
    clc
    adc #8
    sta tmp5
    asl
    asl
    asl
    asl
    asl
    sta tmp2
    lda #24
    sta o_x
    lda tmp5
    asl
    asl
    asl
    sta o_y
    ldy tmp1
    lda upg_tier,y
    sta icon_tier
    lda V_19AA,y
    cmp #8
    bne @LD1EE
    lda #46
    bra @LD1F2
@LD1EE:
    clc
    adc #21
@LD1F2:
    jsr DrawIcon
    ldy tmp1
    lda upg_tier,y
    asl
    tax
    lda TierAttr,x
    sta txt_attr
    lda V_19AA,y
    asl
    tay
    lda D_F7C4,y
    pha
    lda tmp2
    clc
    adc #6
    tax
    pla
    jsr PrintPtr
    ldy tmp1
    lda upg_tier,y
    asl
    tay
    lda TierStr,y
    pha
    lda tmp2
    clc
    adc #20
    tax
    pla
    jsr PrintPtr
    lda #$2C00
    sta txt_attr
    lda tmp2
    clc
    adc #38
    tax
    lda #43
    jsr PutChar
    ldy tmp1
    jsr S_D151
    sta tmp6
    ldy tmp1
    lda V_19AA,y
    asl
    tay
    lda D_F7B2,y
    beq @LD25C
    lda tmp6
    asl
    sta tmp6
    asl
    asl
    clc
    adc tmp6
    sta tmp6
@LD25C:
    lda tmp2
    clc
    adc #39
    tax
    lda tmp6
    jsr S_E129
    tax
    ldy tmp1
    lda V_19AA,y
    asl
    tay
    lda D_F7D6,y
    jsr PrintPtr
    inc tmp0
    lda tmp0
    cmp #3
    beq @LD282
    jmp @LD1B7
@LD282:
    lda #$2400
    sta txt_attr
    lda menu_cur
    asl
    asl
    clc
    adc #8
    asl
    asl
    asl
    asl
    asl
    inc
    tax
    lda #62
    jsr PutChar
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8437)
    sta ptr
    ldx #711
    jsr S_8489
    lda pending
    pha
    lda #$2400
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #727
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8447)
    sta ptr
    ldx #775
    jsr S_8489
    lda level
    pha
    lda #$2000
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #785
    jsr PrintNum
    lda #$2000
    sta txt_attr
    lda #.loword(Str_8451)
    sta ptr
    ldx #836
    jsr S_8489
    lda #$3400
    sta txt_attr
    lda #.loword(Str_8453)
    sta ptr
    ldx #839
    jsr S_8489
    lda #$3800
    sta txt_attr
    lda #.loword(Str_8456)
    sta ptr
    ldx #843
    jsr S_8489
    lda #$2800
    sta txt_attr
    lda #.loword(Str_845A)
    sta ptr
    ldx #848
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_845D)
    sta ptr
    ldx #852
    jsr S_8489
    jsr OamEnd
    rts

S_D33B:
    jsr MenuAnim
    lda joy_new
    sta sjoy
    lda coop
    beq @LD34E
    lda V_1964
    sta sjoy
@LD34E:
    lda sjoy
    and #$0400
    beq @LD36E
    lda menu_cur
    inc
    cmp #3
    bcc @LD362
    lda #0
@LD362:
    sta menu_cur
    lda #9
    jsr PlaySfx
    jmp L_D160
@LD36E:
    lda sjoy
    and #$0800
    beq @LD38B
    lda menu_cur
    dec
    bpl @LD37F
    lda #2
@LD37F:
    sta menu_cur
    lda #9
    jsr PlaySfx
    jmp L_D160
@LD38B:
    lda sjoy
    and #$1080
    beq @LD3E7
    lda menu_cur
    asl
    tay
    jsr S_D151
    sta tmp6
    lda menu_cur
    asl
    tay
    lda V_19AA,y
    asl
    tax
    lda tmp6
    clc
    adc stats,x
    sta stats,x
    lda #6
    jsr PlaySfx
    dec pending
    beq @LD3C4
@LD3BB:
    stz menu_cur
    jsr S_D105
    jmp L_D160
@LD3C4:
    lda coop
    beq @LD3E4
    lda lvl_pad
    bne @LD3DE
    lda P2(pending)
    beq @LD3E4
    jsr SwapPlayers
    lda #1
    sta lvl_pad
    bra @LD3BB
@LD3DE:
    jsr SwapPlayers
    stz lvl_pad
@LD3E4:
    jmp SetupShop
@LD3E7:
    rts

ResumeShop:
    jsr ShopEnter
    jsr SetPalMenu
    jmp DrawShop

ShopEnter:
    lda #ST_SHOP
    sta state
    stz brightness
    stz shop_stats
    stz ready1
    stz ready2
    lda #SC_SHOP
    jsr SceneLoad
    stz menu_cur
    stz menu_cur2
    rts

SetupShop:
    jsr ShopEnter
    jsr SetupShopPlayer
    lda coop
    beq @LD422
    jsr SwapPlayers
    jsr SetupShopPlayer
    jsr SwapPlayers
@LD422:
    lda #3
    jsr S_877B
    jsr SetPalMenu
    jmp DrawShop

; interest, reroll price and fresh offers for the active player
; interest, reroll price and fresh offers for the active player
SetupShopPlayer:
    stz shop_msg
    stz sell_pend
    ; root cellar interest: 10% of starch, max 10
    lda starch
    jsr Div10
    cmp #10
    bcc @i
    lda #10
@i:
    sta interest
    clc
    adc starch
    sta starch
    ; reroll prices
    lda wave
    lsr
    inc
    sta reroll_cost
    lda #14
    jsr AchOpen
    bcs @nfr
    stz reroll_cost                     ; arsenal bonus: first reroll is free
@nfr:
    lda wave
    lsr
    lsr
    inc
    sta reroll_inc
    jsr RollOffers
    lda uniq
    and #$0002
    beq @na
    lda #8
    sta tmp7
@ta:
    lda #6
    jsr RandN
    asl
    tax
    lda w_id,x
    bmi @tr
    lda w_tier,x
    cmp #4
    bcs @tr
    inc
    sta w_tier,x
    lda #.loword(StrAnvil)
    sta shop_msg
    lda #((6 << 10) | $2000)
    sta shop_msgpal
    rts
@tr:
    dec tmp7
    bne @ta
@na:
    rts

; A = player (0/1): +1 HP up to max
HealOwner:
    beq @LD4D1
    lda coop
    beq @LD4D0
    lda P2(pdead)
    bne @LD4D0
    lda P2(hp)
    cmp P2(stats)
    bpl @LD4D0
    inc P2(hp)
    lda P2(hp)
    cmp P2(stats)
    bpl @LD4C5
    inc P2(hp)
@LD4C5:
    lda P2(pcx)
    sta fl_x
    lda P2(pcy)
    bra @LD4F5
@LD4D0:
    rts
@LD4D1:
    lda pdead
    bne @LD4D0
    lda hp
    cmp stats
    bpl @LD4D0
    inc hp
    lda hp
    cmp stats
    bpl @LD4EC
    inc hp
@LD4EC:
    lda pcx
    sta fl_x
    lda pcy
@LD4F5:
    sec
    sbc #10
    sta fl_y
    lda #$2400
    sta fl_attr
    lda #2
    jmp SpawnFloat

RollTier:
    lda luck
    clc
    adc #100
    bpl @LD514
    lda #0
@LD514:
    cmp #20
    bcs @LD51C
    lda #20
@LD51C:
    cmp #400
    bcc @LD524
    lda #400
@LD524:
    lsr
    lsr
    sta tmp6
    lda wave
    cmp #8
    bcc @LD54B
    sec
    sbc #8
    inc
    sta tmp5
    asl
    sta tmp4
    lda tmp5
    clc
    adc tmp4
    ldx #80
    jsr S_D599
    bcc @LD54B
    lda #4
    rts
@LD54B:
    lda wave
    cmp #4
    bcc @LD56D
    sec
    sbc #4
    inc
    asl
    asl
    sta tmp5
    asl
    asl
    clc
    adc tmp5
    ldx #250
    jsr S_D599
    bcc @LD56D
    lda #3
    rts
@LD56D:
    lda wave
    cmp #2
    bcc @LD595
    sec
    sbc #2
    inc
    cmp #11
    bcc @LD582
    lda #11
@LD582:
    xba
    ora #$003C
    jsr UMul
    ldx #600
    jsr S_D599
    bcc @LD595
    lda #2
    rts
@LD595:
    lda #1
    rts

S_D599:
    stx tmp4
    cmp tmp4
    bcc @LD5A1
    lda tmp4
@LD5A1:
    jsr Div10
    xba
    ora tmp6
    jsr UMul
    ldx #25
    jsr UDiv
    cmp tmp4
    bcc @LD5B6
    lda tmp4
@LD5B6:
    sta tmp5
    lda #250
    jsr RandN
    asl
    asl
    cmp tmp5
    bcc @LD5C6
    clc
    rts
@LD5C6:
    sec
    rts

; A = base -> base * (70 + 3*wave + 0.9*wave*wave) / 100  (cheap early, steep late)
CalcPrice:
    sta tmp6
    lda wave
    cmp #22
    bcc @pw
    lda #22
@pw:
    sta price_w
    xba
    ora price_w
    jsr UMul
    ldx #10
    jsr UDiv
    sta tmp5
    lda price_w
    xba
    ora price_w
    jsr UMul
    sec
    sbc tmp5                            ; 0.9 * wave^2
    sta tmp5
    lda price_w
    asl
    clc
    adc price_w
    clc
    adc tmp5
    clc
    adc #70
    cmp #100
    bcs @hi
    xba
    ora tmp6
    jsr UMul
    ldx #100
    jsr UDiv
    bra @min
@hi:
    sbc #100
    lsr                                 ; (pct-100)/2 keeps the multiply in 8 bits
    xba
    ora tmp6
    jsr UMul
    ldx #50
    jsr UDiv
    clc
    adc tmp6
@min:
    cmp #3
    bcs @ok
    lda #3
    ; witch's coven deal: 25% off
@ok:
    ldx ptrait
    cpx #TR_WITCH
    beq @LD648
    ldx coop
    beq @LD653
    ldx P2(ptrait)
    cpx #TR_WITCH
    bne @LD653
@LD648:
    sta tmp6
    lsr
    lsr
    sta tmp5
    lda tmp6
    sec
    sbc tmp5
@LD653:
    rts

RollOffers:
    stz wmask
    ldx #0
@LD65A:
    lda w_id,x
    bmi @LD66A
    asl
    tay
    lda D_F35F,y
    ora wmask
    sta wmask
@LD66A:
    inx
    inx
    cpx #12
    bne @LD65A
    ldx #0
@LD674:
    stx tmp9
    lda off_lock,x
    beq @LD683
    lda off_sold,x
    bne @LD683
    jmp @LD77F
@LD683:
    stz off_lock,x
    stz off_sold,x
    stx tmp9
    lda wave
    cmp #5
    bcs @LD6AB
    cpx #0
    bne @LD69B
    jmp @LD748
@LD69B:
    lda wave
    cmp #3
    bcs @LD6AB
    cpx #2
    bne @LD6AB
    jmp @LD748
@LD6AB:
    lda #100
    jsr RandN
    cmp #35
    bcs @LD6B9
    jmp @LD748
@LD6B9:
    ldx tmp9
    stz off_kind,x
    jsr RollTier
    ldx tmp9
    sta off_tier,x
    lda #10
    sta tmp7
@LD6CB:
    ldx tmp9
    lda off_tier,x
    asl
    tay
    lda TierListLen,y
    jsr RandN
    clc
    adc TierListOfs,y
    tay
    lda TierItems,y
    and #$00FF
    sta tmp8
    tay
    cpy #16
    bcc @LD6FB
    cpy #24
    bcs @LD6FB
    tya
    asl
    tax
    lda D_F770,x
    and uniq
    bne @LD71D
@LD6FB:
    lda ItemUnlock,y
    and #$00FF
    jsr AchOpen
    bcs @LD71D
    ldy tmp8
    lda D_F513,y
    and #$00FF
    beq @LD731
    and wmask
    bne @LD731
    lda #2
    jsr RandN
    bne @LD731
@LD71D:
    dec tmp7
    bne @LD6CB
    ldx tmp9
    lda off_tier,x
    dec
    sta off_tier,x
    lda #10
    sta tmp7
    bra @LD6CB
@LD731:
    lda tmp8
    ldx tmp9
    sta off_id,x
    asl
    tay
    lda D_F560,y
    jsr CalcPrice
    ldx tmp9
    sta off_price,x
    jmp @LD77F
@LD748:
    ldx tmp9
    lda #1
    sta off_kind,x
    lda #15
    jsr RandN
    ldx tmp9
    sta off_id,x
    jsr RollTier
    ldx tmp9
    sta off_tier,x
    lda off_id,x
    asl
    tay
    lda off_tier,x
    asl
    tax
    lda D_F4CD,x
    xba
    ora D_F1BB,y
    jsr UMul
    jsr CalcPrice
    ldx tmp9
    sta off_price,x
@LD77F:
    ldx tmp9
    inx
    inx
    stx tmp9
    cpx #8
    bcs @LD78D
    jmp @LD674
@LD78D:
    rts

DrawShop:
    jsr S_E231
    lda shop_stats
    beq @LD7E8
    jsr ClearBG3
    jsr OamBegin
    cmp #2
    bne @LD7BC
    jsr SwapPlayers
    jsr DrawStatsPage
    jsr SwapPlayers
    lda #$3400
    sta txt_attr
    lda #.loword(Str_8466)
    sta ptr
    ldx #58
    jsr S_8489
    bra @LD7D4
@LD7BC:
    jsr DrawStatsPage
    lda coop
    beq @LD7D4
    lda #$2400
    sta txt_attr
    lda #.loword(Str_8469)
    sta ptr
    ldx #58
    jsr S_8489
@LD7D4:
    lda #$3000
    sta txt_attr
    lda #.loword(Str_846C)
    sta ptr
    ldx #866
    jsr S_8489
    jsr OamEnd
    rts
@LD7E8:
    lda coop
    beq @LD7F0
    jmp CoopShop
@LD7F0:
    jsr ClearBG3
    jsr OamBegin
    lda #$2400
    sta txt_attr
    lda #.loword(Str_8487)
    sta ptr
    ldx #34
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8493)
    sta ptr
    ldx #50
    jsr S_8489
    lda wave
    pha
    lda #$2000
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #61
    jsr PrintNum
    lda #$3C00
    sta txt_attr
    lda #.loword(Str_849E)
    sta ptr
    ldx #66
    jsr S_8489
    lda starch
    pha
    lda #$3C00
    sta txt_attr
    lda #4
    sta num_w
    pla
    ldx #74
    jsr PrintNum
    lda interest
    beq @noi
    lda #$2C00
    sta txt_attr
    lda #.loword(Str_84A7)
    sta ptr
    ldx #80
    jsr S_8489
    lda interest
    pha
    lda #$2C00
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #93
    jsr PrintNum
@noi:
    lda #0
    sta tmp0
@ol:
    lda tmp0
    asl
    clc
    adc #4
    sta tmp5
    asl
    asl
    asl
    asl
    asl
    sta tmp2
    lda tmp0
    asl
    tax
    stx tmp1
    lda off_sold,x
    beq @nsold
    lda #((4 << 10) | $2000)
    sta txt_attr
    lda tmp2
    clc
    adc #5
    tax
    lda #.loword(StrSold)
    jsr PrintPtr
    jmp @onext
    ; icon with rarity frame
@nsold:
    lda #16
    sta o_x
    lda tmp5
    asl
    asl
    asl
    sta o_y
    ldx tmp1
    lda off_tier,x
    sta icon_tier
    lda off_kind,x
    beq @ik
    lda off_id,x
    jsr WpnIconK
    bra @idr
@ik:
    lda off_id,x
    jsr ItemIconK
@idr:
    jsr DrawIcon
    ; name in rarity colour
    ldx tmp1
    lda off_tier,x
    asl
    tay
    lda TierAttr,y
    sta txt_attr
    lda off_id,x
    asl
    tay
    lda off_kind,x
    beq @in
    lda WpnNames,y
    bra @pn
@in:
    lda ItemNames,y
@pn:
    pha
    lda tmp2
    clc
    adc #5
    tax
    pla
    jsr PrintPtr
    ldx tmp1
    lda off_tier,x
    asl
    tay
    lda TierStr,y
    pha
    lda tmp2
    clc
    adc #19
    tax
    pla
    jsr PrintPtr
    ; price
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
    adc #23
    tax
    pla
    jsr PrintNum
    ldx tmp1
    lda off_lock,x
    beq @nl
    lda #((5 << 10) | $2000)
    sta txt_attr
    lda tmp2
    clc
    adc #27
    tax
    lda #.loword(StrLock)
    jsr PrintPtr
    ; description underneath
@nl:
    lda #((3 << 10) | $2000)
    sta txt_attr
    ldx tmp1
    lda off_id,x
    asl
    tay
    lda off_kind,x
    beq @dk
    lda WpnDesc,y
    bra @dp
@dk:
    lda ItemDesc,y
@dp:
    pha
    lda tmp2
    clc
    adc #(32+5)
    tax
    pla
    jsr PrintPtr
@onext:
    inc tmp0
    lda tmp0
    cmp #4
    bcs @LD98E
    jmp @ol
@LD98E:
    lda #$2000
    sta txt_attr
    lda #.loword(Str_84B5)
    sta ptr
    ldx #101
    jsr S_8489
    lda #((7 << 10) | $2000)
    ldx reroll_cost
    cpx starch
    bcc @ra
    beq @ra
    lda #((2 << 10) | $2000)
@ra:
    sta txt_attr
    lda #3
    sta num_w
    lda reroll_cost
    ldx #119
    jsr PrintNum
    lda #$2C00
    sta txt_attr
    lda #.loword(Str_84BC)
    sta ptr
    ldx #741
    jsr S_8489
    lda wave
    inc
    pha
    lda #$2C00
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #751
    jsr PrintNum
    lda coop
    beq @LDA13
    lda ready1
    beq @LD9FE
    lda #$2400
    sta txt_attr
    lda #.loword(Str_84C6)
    sta ptr
    ldx #755
    jsr S_8489
@LD9FE:
    lda ready2
    beq @LDA13
    lda #$3400
    sta txt_attr
    lda #.loword(Str_84CF)
    sta ptr
    ldx #723
    jsr S_8489
@LDA13:
    lda #$2400
    sta txt_attr
    stz tmp9
    lda menu_cur
    jsr S_DA3B
    lda coop
    bne @LDA28
    jmp L_DAEC
@LDA28:
    lda #((5 << 10) | $2000)
    sta txt_attr
    lda #1
    sta tmp9
    lda menu_cur2
    jsr S_DA3B
    jmp L_DAEC

; A = cursor index, tmp9 = pad
S_DA3B:
    cmp #6
    bcs @slotcur
    cmp #4
    bcc @cr
    beq @LDA4C
    lda #23
    bra @cr2
@LDA4C:
    lda #3
    bra @cr2
@cr:
    asl
    clc
    adc #4
@cr2:
    asl
    asl
    asl
    asl
    asl
    inc
    clc
    adc tmp9
    adc tmp9
    tax
    lda #62
    jmp PutChar
@slotcur:
    sta tmp8
    sec
    sbc #6
    asl
    sta tmp3
    asl
    asl
    clc
    adc tmp3                            ; slot*10... columns are 5 apart: slot*5
    lsr
    clc
    adc #417
    adc tmp9
    adc tmp9
    adc tmp9
    tax
    lda #62
    ldy tmp9
    beq @ch
    lda #60
@ch:
    jsr PutChar
    ; weapon name and the sell / fuse hint
    lda tmp8
    sec
    sbc #6
    asl
    tax
    lda w_id,x
    bmi @LDAEB
    stx tmp3
    lda w_tier,x
    asl
    tay
    lda TierAttr,y
    sta txt_attr
    lda w_id,x
    asl
    tay
    lda WpnNames,y
    ldx #482
    jsr PrintPtr
    lda #$3000
    sta txt_attr
    lda #.loword(Str_84D8)
    sta ptr
    ldx #495
    jsr S_8489
    lda #((7 << 10) | $2000)
    sta txt_attr
    lda #3
    sta num_w
    ldx tmp3
    jsr SellPrice
    ldx #501
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_84DF)
    sta ptr
    ldx #505
    jsr S_8489
@LDAEB:
    rts

L_DAEC:
    lda #$2400
    sta txt_attr
    lda #.loword(Str_84E6)
    sta ptr
    ldx #546
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_84EC)
    sta ptr
    ldx #557
    jsr S_8489
    lda level
    pha
    lda #$2000
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #560
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_84EF)
    sta ptr
    ldx #564
    jsr S_8489
    lda kills
    pha
    lda #$2000
    sta txt_attr
    lda #5
    sta num_w
    pla
    ldx #570
    jsr PrintNum
    lda #0
    sta tmp0
@sl:
    lda tmp0
    lsr
    clc
    adc #18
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
@c0:
    clc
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
    lda #$3000
    sta txt_attr
    lda #.loword(Str_84F5)
    sta ptr
    ldx #706
    jsr S_8489
    lda #$2000
    sta txt_attr
    lda #4
    sta num_w
    lda luck
    ldx #712
    jsr PrintSNum
    lda #$2400
    sta txt_attr
    lda #.loword(Str_84FA)
    sta ptr
    ldx #386
    jsr S_8489
    lda #0
    sta tmp0
@wl:
    lda tmp0
    asl
    tax
    stx tmp1
    ; x = 16 + slot*40
    lda tmp0
    asl
    asl
    asl
    sta tmp5
    asl
    asl
    clc
    adc tmp5
    clc
    adc #16
    sta o_x
    lda #104
    sta o_y
    ldx tmp1
    lda w_id,x
    bmi @wempty
    lda w_tier,x
    sta icon_tier
    lda w_id,x
    jsr WpnIconK
    jsr DrawIcon
    ldx tmp1
    lda w_tier,x
    asl
    tay
    lda TierAttr,y
    sta txt_attr
    lda TierStr,y
    pha
    lda o_x
    lsr
    lsr
    lsr
    clc
    adc #450
    tax
    pla
    jsr PrintPtr
    bra @wn
@wempty:
    lda #1
    sta icon_tier
    lda #$FFFF
    jsr DrawIcon
@wn:
    inc tmp0
    lda tmp0
    cmp #6
    bcc @wl
    ldx #(25*32+2)
    jsr PrintAchNew
    lda shop_msg
    beq @LDC57
    pha
    lda shop_msgpal
    sta txt_attr
    pla
    ldx #(26*32+2)
    jsr PrintPtr
@LDC57:
    lda #$3000
    sta txt_attr
    lda #.loword(Str_850A)
    sta ptr
    ldx #866
    jsr S_8489
    jsr OamEnd
    rts

DrawStatsPage:
    lda #$2400
    sta txt_attr
    lda #.loword(Str_8528)
    sta ptr
    ldx #130
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_852E)
    sta ptr
    ldx #142
    jsr S_8489
    lda danger
    pha
    lda #$2800
    sta txt_attr
    lda #1
    sta num_w
    pla
    ldx #149
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8535)
    sta ptr
    ldx #152
    jsr S_8489
    lda wave
    pha
    lda #$2000
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #157
    jsr PrintNum
    lda #0
    sta tmp0
@LDCCA:
    lda tmp0
    lsr
    clc
    adc #6
    asl
    asl
    asl
    asl
    asl
    sta tmp2
    lda tmp0
    and #$0001
    beq @LDCE2
    lda #16
@LDCE2:
    clc
    adc tmp2
    clc
    adc #2
    sta tmp2
    lda #$3000
    sta txt_attr
    lda tmp0
    lsr
    and #$FFFE
    clc
    adc tmp0
    and #$FFFE
    sta tmp3
    lda tmp0
    lsr
    sta tmp3
    lda tmp0
    and #$0001
    beq @LDD12
    lda tmp3
    clc
    adc #4
    sta tmp3
@LDD12:
    lda tmp3
    asl
    tay
    sty tmp3
    lda StatNames,y
    ldx tmp2
    jsr PrintPtr
    lda #$2000
    sta txt_attr
    lda #4
    sta num_w
    ldy tmp3
    lda tmp2
    clc
    adc #8
    tax
    lda stats,y
    cpy #2
    bne @LDD59
    asl
    sta tmp4
    asl
    asl
    clc
    adc tmp4
    pha
    lda tmp2
    clc
    adc #12
    tax
    lda #37
    jsr PutChar
    lda tmp2
    clc
    adc #8
    tax
    pla
@LDD59:
    jsr PrintSNum
    inc tmp0
    lda tmp0
    cmp #8
    beq @LDD68
    jmp @LDCCA
@LDD68:
    lda #$3000
    sta txt_attr
    lda #.loword(Str_853A)
    sta ptr
    ldx #354
    jsr S_8489
    lda STAT_ARM
    bpl @LDD80
    lda #0
@LDD80:
    cmp #200
    bcc @LDD88
    lda #200
@LDD88:
    clc
    adc #15
    tax
    lda #1500
    jsr UDiv
    pha
    lda #$2000
    sta txt_attr
    lda #3
    sta num_w
    pla
    ldx #363
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8544)
    sta ptr
    ldx #366
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8546)
    sta ptr
    ldx #369
    jsr S_8489
    lda move_speed
    lsr
    lsr
    xba
    ora #$000F
    jsr UMul
    lsr
    lsr
    lsr
    lsr
    pha
    lda #$2000
    sta txt_attr
    lda #4
    sta num_w
    pla
    ldx #373
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_854B)
    sta ptr
    ldx #378
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8550)
    sta ptr
    ldx #386
    jsr S_8489
    lda dash_cd_base
    pha
    lda #$2000
    sta txt_attr
    lda #4
    sta num_w
    pla
    ldx #394
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8558)
    sta ptr
    ldx #418
    jsr S_8489
    lda #$2000
    sta txt_attr
    lda #4
    sta num_w
    lda luck
    ldx #426
    jsr PrintSNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_855D)
    sta ptr
    ldx #401
    jsr S_8489
    lda kills
    pha
    lda #$2000
    sta txt_attr
    lda #5
    sta num_w
    pla
    ldx #406
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8563)
    sta ptr
    ldx #412
    jsr S_8489
    lda level
    pha
    lda #$2C00
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #414
    jsr PrintNum
    lda #$2400
    sta txt_attr
    lda #.loword(Str_8566)
    sta ptr
    ldx #450
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_856E)
    sta ptr
    ldx #471
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8572)
    sta ptr
    ldx #475
    jsr S_8489
    lda #0
    sta tmp6
@LDEBE:
    lda tmp6
    asl
    tax
    stx tmp1
    lda w_id,x
    bpl @LDECC
    jmp @LDFA8
@LDECC:
    lda tmp6
    clc
    adc #15
    asl
    asl
    asl
    asl
    asl
    sta tmp5
    lda state
    cmp #4
    bne @noic
    lda #16
    sta o_x
    lda tmp6
    clc
    adc #15
    asl
    asl
    asl
    sec
    sbc #4
    sta o_y
    ldx tmp1
    lda w_tier,x
    sta icon_tier
    lda w_id,x
    jsr WpnIconK
    jsr DrawIcon
@noic:
    ldx tmp1
    lda w_tier,x
    asl
    tay
    lda TierAttr,y
    sta txt_attr
    lda w_id,x
    asl
    tay
    lda WpnNames,y
    ldx tmp5
    inx
    inx
    inx
    inx
    inx
    jsr PrintPtr
    ldx tmp1
    lda w_tier,x
    asl
    tay
    lda TierStr,y
    ldx tmp5
    txa
    clc
    adc #19
    tax
    lda TierStr,y
    jsr PrintPtr
    lda #$2000
    sta txt_attr
    ldx tmp1
    jsr WpnIndex
    lda STAT_DMG
    clc
    adc #10
    cmp #5
    bpl @LDF53
    lda #5
@LDF53:
    cmp #250
    bcc @LDF5B
    lda #250
@LDF5B:
    xba
    sta tmp3
    lda WpnDmg,y
    and #$00FF
    ora tmp3
    jsr UMul
    clc
    adc #5
    jsr Div10
    cmp #0
    bne @LDF78
    lda #1
@LDF78:
    pha
    lda #3
    sta num_w
    lda tmp5
    clc
    adc #23
    tax
    pla
    jsr PrintNum
    ldx tmp1
    stx cur_slot
    jsr Cooldown
    tax
    lda #600
    jsr UDiv
    pha
    lda #3
    sta num_w
    lda tmp5
    clc
    adc #27
    tax
    pla
    jsr PrintNum
@LDFA8:
    inc tmp6
    lda tmp6
    cmp #6
    beq @LDFB4
    jmp @LDEBE
@LDFB4:
    lda #$2400
    sta txt_attr
    lda #.loword(Str_8577)
    sta ptr
    ldx #674
    jsr S_8489
    lda #680
    sta tmp2
    stz tmp0
@LDFCB:
    lda tmp0
    asl
    tay
    lda setcnt,y
    cmp #2
    bcc @LE00A
    pha
    lda #$3400
    sta txt_attr
    lda D_F3CD,y
    ldx tmp2
    jsr PrintPtr
    lda tmp2
    clc
    adc #6
    tax
    lda #$2000
    sta txt_attr
    lda #1
    sta num_w
    pla
    cmp #4
    bcc @LDFFF
    lda #4
@LDFFF:
    jsr PrintNum
    lda tmp2
    clc
    adc #8
    sta tmp2
@LE00A:
    inc tmp0
    lda tmp0
    cmp #5
    bne @LDFCB
    lda #$2400
    sta txt_attr
    lda #.loword(Str_857C)
    sta ptr
    ldx #706
    jsr S_8489
    lda #0
    sta tmp0
    lda #713
    sta tmp2
@LE02D:
    lda tmp0
    asl
    tax
    lda UniqBit,x
    and uniq
    beq @LE069
    lda #$3800
    sta txt_attr
    lda tmp0
    clc
    adc #16
    asl
    tay
    lda ItemNames,y
    ldx tmp2
    jsr PrintPtr
    lda tmp2
    clc
    adc #15
    sta tmp2
    and #$001F
    cmp #20
    bcc @LE069
    lda tmp2
    and #$FFE0
    clc
    adc #41
    sta tmp2
@LE069:
    inc tmp0
    lda tmp0
    cmp #8
    bne @LE02D
    rts

WpnIconK:
    cmp #5
    bcc @LE086
    cmp #10
    bcs @LE082
    clc
    adc #35
    rts
@LE082:
    clc
    adc #38
@LE086:
    rts

; item id -> icon index
ItemIconK:
    cmp #27
    bcs @nn
    cmp #24
    bcs @n
    cmp #16
    bcs @u
    clc
    adc #5
    rts
@nn:
    clc
    adc #26                             ; 27..36 -> 53..62
    rts
@n:
    clc
    adc #21                             ; 24..26 -> 45..47
    rts
@u:
    clc
    adc #14
    rts

; A = icon index (or $FFFF for an empty frame), icon_tier, o_x, o_y
DrawIcon:
    cmp #$8000
    bcs @LE119
    cmp #40
    bcc @LE0FD
    cmp #48
    bcs @s3
    sec
    sbc #40
    pha
    and #7
    asl
    sta ic_t
    pla
    lsr
    lsr
    lsr
    asl
    asl
    asl
    asl
    asl
    clc
    adc ic_t
    clc
    adc #($3000 | 256)
    sta o_ta
    jsr OamPut16
    bra @LE119
@s3:
    sec
    sbc #48
    pha
    and #7
    asl
    sta ic_t
    pla
    lsr
    lsr
    lsr
    asl
    asl
    asl
    asl
    asl
    clc
    adc ic_t
    clc
    adc #$3140
    sta o_ta
    jsr OamPut16
    bra @LE119
@LE0FD:
    pha
    and #$0007
    asl
    sta ic_t
    pla
    lsr
    lsr
    lsr
    asl
    asl
    asl
    asl
    asl
    clc
    adc ic_t
    clc
    adc #$3060
    sta o_ta
    jsr OamPut16
@LE119:
    lda icon_tier
    clc
    adc #3
    asl
    xba
    ora #$30CA
    sta o_ta
    jmp OamPut16

S_E129:
    stx tmp8
    sta tmp9
    ldy #0
@LE130:
    lda tmp9
    jsr Div10
    sta tmp9
    lda div_rem
    pha
    iny
    lda tmp9
    bne @LE130
    lda tmp8
    asl
    tax
@LE143:
    pla
    clc
    adc #16
    ora txt_attr
    sta V_0800,x
    inx
    inx
    dey
    bne @LE143
    lda #1
    sta bg3_dirty
    txa
    lsr
    rts

SetPalMenu:
    lda #.loword(GfxPalMenu)
    sta cgram_src
    lda #1
    sta cgram_req
    rts

SetPalGame:
    lda coop
    beq @LE18B
    lda char2
    ldx #6
    jsr UDiv
    xba
    sta tmp0
    lda div_rem
    asl
    asl
    asl
    asl
    asl
    clc
    adc tmp0
    clc
    adc #.loword(GfxPalCharSel)
    sta cgram_src2
    lda #1
    sta cgram_req2
@LE18B:
    lda char_id
    xba
    clc
    adc #.loword(GfxPalChars)
    sta cgram_src
    lda #1
    sta cgram_req
    rts

S_E19B:
    jsr MenuAnim
    lda joy_new
    and #$2000
    beq @LE1D5
    lda shop_stats
    bne @LE1C9
    lda #1
    ldx coop
    beq @LE1BD
    lda P2(V_1964)
    and #$2000
    beq @LE1BD
    lda #2
@LE1BD:
    sta shop_stats
    lda #9
    jsr PlaySfx
    jmp DrawShop
@LE1C9:
    stz shop_stats
    lda #9
    jsr PlaySfx
    jmp DrawShop
@LE1D5:
    lda shop_stats
    beq @LE1EE
    lda joy_new
    and #$8000
    beq @x
    stz shop_stats
    lda #SFX_MENU
    jsr PlaySfx
    jmp DrawShop
@x:
    rts
@LE1EE:
    stz shop_pad
    lda menu_cur
    sta scur
    lda joy_new
    sta sjoy
    lda coop
    beq @LE22E
    lda V_1964
    sta sjoy
    jsr S_E24D
    lda #1
    sta shop_pad
    jsr SwapPlayers
    lda menu_cur2
    sta scur
    lda V_1964
    sta sjoy
    jsr S_E24D
    lda shop_pad
    beq @LE22D
    jsr SwapPlayers
    stz shop_pad
@LE22D:
    rts
@LE22E:
    jmp S_E24D

S_E231:
    lda shop_pad
    beq @LE23C
    jsr SwapPlayers
    stz shop_pad
@LE23C:
    rts

StoreCur:
    lda scur
    ldx shop_pad
    bne @LE249
    sta menu_cur
    rts
@LE249:
    sta menu_cur2
    rts

; vertical order: REROLL(4) > offers 0-3 > weapon slots 6-11 > NEXT WAVE(5)
S_E24D:
    lda sjoy
    and #BTN_DOWN
    beq @nd
    lda scur
    cmp #6
    bcs @d5                             ; slots -> NEXT WAVE
    cmp #4
    beq @d0                             ; REROLL -> first offer
    cmp #5
    beq @d4                             ; NEXT WAVE -> wrap to REROLL
    cmp #3
    beq @d6                             ; last offer -> slots
    inc
    bra @ds
@d0:
    lda #0
    bra @ds
@d4:
    lda #4
    bra @ds
@d5:
    lda #5
    bra @ds
@d6:
    lda #6
@ds:
    sta scur
    jmp @moved
@nd:
    lda sjoy
    and #BTN_UP
    beq @nu
    lda scur
    cmp #6
    bcs @u3                             ; slots -> last offer
    cmp #4
    beq @u5                             ; REROLL -> wrap to NEXT WAVE
    cmp #5
    beq @u6                             ; NEXT WAVE -> slots
    cmp #0
    beq @u4                             ; first offer -> REROLL
    dec
    bra @u
@u3:
    lda #3
    bra @u
@u4:
    lda #4
    bra @u
@u5:
    lda #5
    bra @u
@u6:
    lda #6
@u:
    sta scur
    jmp @moved
@nu:
    lda sjoy
    and #(BTN_LEFT|BTN_RIGHT)
    beq @nlr
    lda scur
    cmp #6
    bcc @nlr
    lda sjoy
    and #BTN_RIGHT
    beq @lf
    lda scur
    inc
    cmp #12
    bcc @lr
    lda #6
    bra @lr
@lf:
    lda scur
    dec
    cmp #6
    bcs @lr
    lda #11
@lr:
    sta scur
@moved:
    jsr StoreCur
    stz shop_msg
    stz sell_pend
    lda #SFX_MENU
    jsr PlaySfx
    jmp DrawShop
    ; a ready player may change their mind with B
@nlr:
    lda coop
    beq @ns
    lda sjoy
    and #BTN_B
    beq @ns
    ldx shop_pad
    bne @nb1
    lda ready1
    beq @ns
    stz ready1
    bra @nb2
@nb1:
    lda ready2
    beq @ns
    stz ready2
@nb2:
    lda #SFX_MENU
    jsr PlaySfx
    jmp DrawShop
@ns:
    lda sjoy
    and #BTN_Y
    beq @ny
    lda scur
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
@ny:
    lda sjoy
    and #BTN_X
    beq @nx
    lda scur
    cmp #6
    bcc @nx
    ; X on a weapon: ask before selling
    sec
    sbc #6
    asl
    tax
    lda w_id,x
    bpl @ask
    lda #.loword(StrEmptyW)
    sta shop_msg
    lda #((2 << 10) | $2000)
    sta shop_msgpal
    lda #SFX_HURT
    jsr PlaySfx
    jmp DrawShop
@ask:
    lda scur
    sta sell_pend                       ; cursor index + 1 is remembered below
    inc sell_pend
    lda #.loword(StrSure)
    sta shop_msg
    lda #((2 << 10) | $2000)
    sta shop_msgpal
    lda #SFX_MENU
    jsr PlaySfx
    jmp DrawShop
@nx:
    lda sjoy
    and #BTN_B
    beq @LE3C8
    lda sell_pend
    beq @LE3C8
    stz sell_pend
    stz shop_msg
    lda #9
    jsr PlaySfx
    jmp DrawShop
@LE3C8:
    lda sjoy
    and #$0080
    bne @LE3D1
    rts
@LE3D1:
    lda scur
    cmp #6
    bcc @LE3EE
    ldx sell_pend
    beq @LE3EB
    dex
    stx tmp3
    stz sell_pend
    cmp tmp3
    bne @LE3EB
    jmp L_E92A
@LE3EB:
    jmp L_E996
@LE3EE:
    cmp #5
    bne @LE41F
    lda coop
    bne @LE3FB
    jmp L_EA22
@LE3FB:
    lda #1
    ldx shop_pad
    bne @LE408
    sta ready1
    bra @LE40B
@LE408:
    sta ready2
@LE40B:
    lda ready1
    and ready2
    beq @LE416
    jmp L_EA22
@LE416:
    lda #6
    jsr PlaySfx
    jmp DrawShop
@LE41F:
    cmp #4
    bne @LE44F
    lda starch
    cmp reroll_cost
    bcs @LE42F
    jmp L_EA0D
@LE42F:
    sec
    sbc reroll_cost
    sta starch
    lda reroll_cost
    clc
    adc reroll_inc
    sta reroll_cost
    jsr RollOffers
    stz shop_msg
    lda #6
    jsr PlaySfx
    jmp DrawShop
@LE44F:
    asl
    tax
    lda off_sold,x
    beq @LE457
    rts
@LE457:
    lda starch
    cmp off_price,x
    bcs @LE462
    jmp L_EA0D
@LE462:
    lda off_kind,x
    beq @LE492
    lda off_id,x
    sta tmp0
    lda off_tier,x
    sta tmp1
    stz tmp2
    jsr S_EA48
    bcs @LE47D
    jsr ShopUnswap
    bra @LE498
@LE47D:
    lda #.loword(Str_97A6)
    sta shop_msg
    lda #$2800
    sta shop_msgpal
    lda #4
    jsr PlaySfx
    jmp DrawShop
@LE492:
    lda off_id,x
    jsr ApplyItem
@LE498:
    lda scur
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
    beq @LE4C2
    lda #.loword(Str_97E7)
    sta shop_msg
    lda #$3800
    sta shop_msgpal
    bra @LE4CE
@LE4C2:
    lda #.loword(Str_97BB)
    sta shop_msg
    lda #$2C00
    sta shop_msgpal
@LE4CE:
    lda #6
    jsr PlaySfx
    jmp DrawShop

CoopShop:
    jsr ClearBG3
    jsr OamBegin
    stz pane_col                        ; pane 1: columns 0-15
    jsr ShopPane
    jsr SwapPlayers
    lda #16
    sta pane_col                        ; pane 2: columns 16-31
    jsr ShopPane
    jsr SwapPlayers
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8583)
    sta ptr
    ldx #865
    jsr S_8489
    jsr OamEnd
    rts

; pane_col = pane column (0 or 16); draws the active player's market
; label colour and cursor
ShopPane:
    lda #((1 << 10) | $2000)
    sta pane_attr
    lda menu_cur
    sta pane_cur
    lda ready1
    sta pane_rdy
    lda pane_col
    beq @LE52F
    lda #((5 << 10) | $2000)
    sta pane_attr
    lda menu_cur2
    sta pane_cur
    lda ready2
    sta pane_rdy
@LE52F:
    lda pane_attr
    sta txt_attr
    lda pane_col
    clc
    adc #32
    tax
    lda #49
    ldy pane_col
    beq @LE547
    lda #50
@LE547:
    jsr PutChar
    lda pane_col
    clc
    adc #33
    tax
    lda #80
    jsr PutChar
    lda #$3C00
    sta txt_attr
    lda pane_col
    clc
    adc #35
    tax
    lda #64
    jsr PutChar
    lda #4
    sta num_w
    lda pane_col
    clc
    adc #36
    tax
    lda starch
    jsr PrintNum
    lda interest
    beq @noi
    lda #$2C00
    sta txt_attr
    lda pane_col
    clc
    adc #42
    tax
    lda #43
    jsr PutChar
    lda #2
    sta num_w
    lda pane_col
    clc
    adc #43
    tax
    lda interest
    jsr PrintNum
    ; offers
@noi:
    stz tmp0
@ol:
    lda tmp0
    asl
    tax
    stx tmp1
    lda tmp0
    asl
    clc
    adc #3                              ; row A = 3 + 2*i
    sta tmp5
    asl
    asl
    asl
    asl
    asl
    clc
    adc pane_col
    sta tmp2                            ; row A pos at pane column
    lda off_sold,x
    beq @nsold
    lda #((4 << 10) | $2000)
    sta txt_attr
    lda tmp2
    clc
    adc #3
    tax
    lda #.loword(StrSold)
    jsr PrintPtr
    jmp @LE697
    ; icon (16x16) in columns 1-2
@nsold:
    lda pane_col
    asl
    asl
    asl
    clc
    adc #8
    sta o_x
    lda tmp5
    asl
    asl
    asl
    sta o_y
    ldx tmp1
    lda off_tier,x
    sta icon_tier
    lda off_kind,x
    beq @LE606
    lda off_id,x
    jsr WpnIconK
    bra @LE60C
@LE606:
    lda off_id,x
    jsr ItemIconK
@LE60C:
    jsr DrawIcon
    ldx tmp1
    lda off_tier,x
    asl
    tay
    lda TierAttr,y
    sta txt_attr
    lda off_id,x
    asl
    tay
    lda off_kind,x
    beq @LE62A
    lda WpnNames,y
    bra @LE62D
@LE62A:
    lda ItemNames,y
@LE62D:
    pha
    lda tmp2
    clc
    adc #3
    tax
    pla
    ldy #12
    jsr S_84B4
    ldx tmp1
    lda off_tier,x
    asl
    tay
    lda TierStr,y
    pha
    lda tmp2
    clc
    adc #35
    tax
    pla
    jsr PrintPtr
    ldx tmp1
    lda #$3C00
    sta txt_attr
    lda off_price,x
    cmp starch
    bcc @LE668
    beq @LE668
    lda #$2800
    sta txt_attr
@LE668:
    lda #4
    sta num_w
    ldx tmp1
    lda off_price,x
    pha
    lda tmp2
    clc
    adc #39
    tax
    pla
    jsr PrintNum
    ldx tmp1
    lda off_lock,x
    beq @LE697
    lda #$3400
    sta txt_attr
    lda tmp2
    clc
    adc #44
    tax
    lda #.loword(Str_9756)
    jsr PrintPtr
@LE697:
    inc tmp0
    lda tmp0
    cmp #4
    bcs @LE6A3
    jmp @ol
    ; reroll / next wave
@LE6A3:
    lda #((0 << 10) | $2000)
    sta txt_attr
    lda pane_col
    clc
    adc #65
    tax
    lda #.loword(StrReroll)
    jsr PrintPtr
    lda #((7 << 10) | $2000)
    ldx reroll_cost
    cpx starch
    bcc @ra
    beq @ra
    lda #((2 << 10) | $2000)
@ra:
    sta txt_attr
    lda #4
    sta num_w
    lda pane_col
    clc
    adc #74
    tax
    lda reroll_cost
    jsr PrintNum
    lda pane_rdy
    beq @nrdy
    lda pane_attr
    sta txt_attr
    lda pane_col
    clc
    adc #705
    tax
    lda #.loword(StrReady)
    jsr PrintPtr
    bra @rd
@nrdy:
    lda #((3 << 10) | $2000)
    sta txt_attr
    lda pane_col
    clc
    adc #705
    tax
    lda #.loword(StrNextWave)
    jsr PrintPtr
    ; compact stats: 5 rows of two
@rd:
    stz tmp0
@sl:
    lda tmp0
    lsr
    clc
    adc #16
    asl
    asl
    asl
    asl
    asl
    clc
    adc pane_col
    inc
    sta tmp2
    lda tmp0
    and #1
    beq @c0
    lda tmp2
    clc
    adc #7
    sta tmp2
@c0:
    lda #((4 << 10) | $2000)
    sta txt_attr
    lda tmp0
    asl
    tay
    lda PaneStatNames,y
    ldx tmp2
    jsr PrintPtr
    lda #((0 << 10) | $2000)
    sta txt_attr
    lda #4
    sta num_w
    lda tmp2
    clc
    adc #3
    tax
    lda tmp0
    cmp #9
    beq @lvv
    asl
    tay
    lda stats,y                         ; stats 0..7, then luck (index 8 = stats+16)
    jsr PrintSNum
    bra @sn
@lvv:
    lda level
    jsr PrintNum
@sn:
    inc tmp0
    lda tmp0
    cmp #10
    bne @sl
    ; weapons: six 16x16 icons on row 21
    lda #((1 << 10) | $2000)
    sta txt_attr
    lda pane_col
    clc
    adc #353
    tax
    lda #.loword(StrWeapons)
    jsr PrintPtr
    stz tmp0
@wl:
    lda tmp0
    asl
    tax
    stx tmp1
    lda tmp0
    asl
    asl
    asl
    asl
    clc
    adc #8
    sta tmp3
    lda pane_col
    asl
    asl
    asl
    clc
    adc tmp3
    sta o_x
    lda #96
    sta o_y
    ldx tmp1
    lda w_id,x
    bmi @wempty
    lda w_tier,x
    sta icon_tier
    lda w_id,x
    jsr WpnIconK
    jsr DrawIcon
    bra @wn
@wempty:
    lda #1
    sta icon_tier
    lda #$FFFF
    jsr DrawIcon
@wn:
    inc tmp0
    lda tmp0
    cmp #6
    bne @wl
    ; cursor
    lda pane_attr
    sta txt_attr
    lda pane_cur
    cmp #6
    bcs @slotcur
    cmp #4
    bcc @cr
    beq @LE7E9
    lda #22
    bra @cr2
@LE7E9:
    lda #2
    bra @cr2
@cr:
    asl
    clc
    adc #3
@cr2:
    asl
    asl
    asl
    asl
    asl
    clc
    adc pane_col
    tax
    lda #62
    jsr PutChar
    bra @line
@slotcur:
    sec
    sbc #6
    asl
    inc
    clc
    adc #448
    adc pane_col
    tax
    lda #94
    jsr PutChar
    ; sell / fuse hint on row 24
    lda pane_cur
    sec
    sbc #6
    asl
    tax
    lda w_id,x
    bmi @line
    stx tmp3
    lda #((4 << 10) | $2000)
    sta txt_attr
    lda pane_col
    clc
    adc #481
    tax
    lda #.loword(StrSellHint)
    jsr PrintPtr
    lda #((7 << 10) | $2000)
    sta txt_attr
    lda #2
    sta num_w
    ldx tmp3
    jsr SellPrice
    pha
    lda pane_col
    clc
    adc #487
    tax
    pla
    jsr PrintNum
    lda #((4 << 10) | $2000)
    sta txt_attr
    lda pane_col
    clc
    adc #490
    tax
    lda #.loword(StrFuseHint)
    jsr PrintPtr
    ; message line: row 25 for 1P, row 26 for 2P (message, else the item under the cursor)
@line:
    lda pane_col
    beq @r25
    ldx #(26*32+1)
    bra @rl
@r25:
    ldx #(25*32+1)
@rl:
    stx tmp2
    lda shop_msg
    beq @nomsg
    lda shop_msgpal
    sta txt_attr
    lda shop_msg
    ldx tmp2
    jmp PrintPtr
@nomsg:
    lda pane_cur
    cmp #4
    bcs @LE8B7
    asl
    tax
    lda off_sold,x
    bne @LE8FB
    lda pane_attr
    sta txt_attr
    lda off_id,x
    asl
    tay
    lda off_kind,x
    beq @LE8AF
    lda WpnDesc,y
    bra @LE8B2
@LE8AF:
    lda ItemDesc,y
@LE8B2:
    ldx tmp2
    jmp PrintPtr
@LE8B7:
    cmp #6
    bcc @LE8FB
    sec
    sbc #6
    asl
    tax
    lda w_id,x
    bmi @LE8FB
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
    lda pane_cur
    sec
    sbc #6
    asl
    tax
    lda w_tier,x
    asl
    tay
    lda TierStr,y
    pha
    lda tmp2
    clc
    adc #15
    tax
    pla
    jmp PrintPtr
@LE8FB:
    rts
PaneStatNames:
    .word .loword(Str_87A6), .loword(Str_87A9), .loword(Str_87AD), .loword(Str_87B1)
    .word .loword(Str_87B5), .loword(Str_87B9), .loword(Str_87BD), .loword(Str_87C1)
    .word .loword(Str_87C5), .loword(Str_87C9)

SellPrice:
.a16
.i16
    lda w_id,x
    asl
    tay
    lda w_tier,x
    asl
    tax
    lda D_F4CD,x
    xba
    ora D_F1BB,y
    jsr UMul
    lsr
    clc
    adc wave
    rts

L_E92A:
    lda scur
    sec
    sbc #6
    asl
    tax
    lda w_id,x
    bmi @LE981
    ldy #0
    phx
    ldx #0
@LE93F:
    lda w_id,x
    bmi @LE945
    iny
@LE945:
    inx
    inx
    cpx #12
    bne @LE93F
    plx
    cpy #2
    bcc @LE97C
    phx
    jsr SellPrice
    plx
    clc
    adc starch
    sta starch
    lda #$FFFF
    sta w_id,x
    jsr ShopUnswap
    lda #.loword(Str_97FE)
    sta shop_msg
    lda #$3C00
    sta shop_msgpal
    lda #6
    jsr PlaySfx
    jmp DrawShop
@LE97C:
    lda #.loword(Str_9815)
    bra @LE984
@LE981:
    lda #.loword(Str_9832)
@LE984:
    sta shop_msg
    lda #$2800
    sta shop_msgpal
    lda #4
    jsr PlaySfx
    jmp DrawShop

L_E996:
    lda scur
    sec
    sbc #6
    asl
    tax
    lda w_id,x
    bmi @LE9F8
    lda w_tier,x
    cmp #4
    bcs @LE9F3
    stx tmp7
    ldy #0
@LE9B1:
    cpy tmp7
    beq @LE9E7
    lda w_id,y
    cmp w_id,x
    bne @LE9E7
    lda w_tier,y
    cmp w_tier,x
    bne @LE9E7
    lda #$FFFF
    sta w_id,y
    lda w_tier,x
    inc
    sta w_tier,x
    lda #.loword(Str_97E7)
    sta shop_msg
    lda #$3800
    sta shop_msgpal
    lda #5
    jsr PlaySfx
    jmp DrawShop
@LE9E7:
    iny
    iny
    cpy #12
    bne @LE9B1
    lda #.loword(Str_983E)
    bra @LE9FB
@LE9F3:
    lda #.loword(Str_9857)
    bra @LE9FB
@LE9F8:
    lda #.loword(Str_9832)
@LE9FB:
    sta shop_msg
    lda #$2800
    sta shop_msgpal
    lda #4
    jsr PlaySfx
    jmp DrawShop

L_EA0D:
    lda #.loword(Str_9794)
    sta shop_msg
    lda #$2800
    sta shop_msgpal
    lda #4
    jsr PlaySfx
    jmp DrawShop

L_EA22:
    jsr S_E231
    jsr RunMarkWave
    stz ach_new
    stz dmg_dealt
    stz V_1B44
    stz revive_t
    lda wave
    cmp #99
    bcs @LEA3F
    inc wave
@LEA3F:
    lda #5
    jsr PlaySfx
    jmp L_9E23

S_EA48:
    jsr S_EB2F
    bcc @LEA81
@LEA4D:
    lda tmp1
    cmp #4
    bcs @LEA78
    ldx #0
@LEA57:
    lda w_id,x
    cmp tmp0
    bne @LEA71
    lda w_tier,x
    cmp tmp1
    bne @LEA71
    lda #$FFFF
    sta w_id,x
    inc tmp1
    inc tmp2
    bra @LEA4D
@LEA71:
    inx
    inx
    cpx #12
    bcc @LEA57
@LEA78:
    lda tmp2
    bne @LEA7E
    sec
    rts
@LEA7E:
    jsr S_EB2F
@LEA81:
    lda tmp0
    sta w_id,x
    lda tmp1
    sta w_tier,x
    lda #30
    sta w_cd,x
    clc
    rts

ShopUnswap:
    ldx #0
@LEA96:
    stz setcnt,x
    inx
    inx
    cpx #10
    bne @LEA96
    ldx #0
@LEAA3:
    lda w_id,x
    bmi @LEAC4
    asl
    tay
    lda D_F35F,y
    sta tmp0
    ldy #0
@LEAB2:
    lsr tmp0
    bcc @LEABD
    lda setcnt,y
    inc
    sta setcnt,y
@LEABD:
    iny
    iny
    cpy #10
    bne @LEAB2
@LEAC4:
    inx
    inx
    cpx #12
    bne @LEAA3
    stz tmp3
@LEACD:
    stz tmp1
    stz tmp4
@LEAD1:
    lda tmp4
    asl
    tay
    lda setcnt,y
    cmp #2
    bcc @LEB04
    cmp #4
    bcs @LEAF0
    lda tmp4
    asl
    asl
    asl
    clc
    adc tmp3
    tay
    lda D_F37D,y
    bra @LEAFC
@LEAF0:
    lda tmp4
    asl
    asl
    asl
    clc
    adc tmp3
    tay
    lda D_F3A5,y
@LEAFC:
    and #$00FF
    clc
    adc tmp1
    sta tmp1
@LEB04:
    inc tmp4
    lda tmp4
    cmp #5
    bne @LEAD1
    lda tmp3
    asl
    tax
    lda tmp1
    sec
    sbc setb,x
    clc
    adc stats,x
    sta stats,x
    lda tmp1
    sta setb,x
    inc tmp3
    lda tmp3
    cmp #8
    bne @LEACD
    jmp ClampStats

S_EB2F:
    ldx #0
@LEB32:
    lda w_id,x
    bmi @LEB40
    inx
    inx
    cpx #12
    bcc @LEB32
    sec
    rts
@LEB40:
    clc
    rts

ApplyItem:
    pha
    cmp #37
    bne @LEB4B
    inc cr_hp
@LEB4B:
    cmp #38
    bne @LEB53
    inc cr_rg
@LEB53:
    cmp #39
    bne @LEB5B
    inc lv_rg
@LEB5B:
    tax
    lda ItemLuck,x
    and #$00FF
    cmp #$0080
    bcc @lp
    ora #$FF00
@lp:
    clc
    adc luck
    sta luck
    pla
    cmp #16
    bcc @nu
    cmp #24
    bcs @nu
    pha
    asl
    tax
    lda D_F770,x
    ora uniq
    sta uniq
    pla
@nu:
    asl
    asl
    asl
    tay
    ldx #0
@l:
    lda ItemFx,y
    and #$00FF
    cmp #128
    bcc @LEB9E
    ora #$FF00
@LEB9E:
    clc
    adc stats,x
    sta stats,x
    iny
    inx
    inx
    cpx #16
    bne @l

ClampStats:
    lda stats
    cmp #1
    bpl @LEBBB
    lda #1
    sta stats
@LEBBB:
    lda V_1970
    bpl @LEBCB
    cmp #$FFCE
    bcs @LEBCB
    lda #$FFCE
    sta V_1970
@LEBCB:
    lda STAT_SPD
    bpl @LEBDB
    cmp #$FFFC
    bcs @LEBDB
    lda #$FFFC
    sta STAT_SPD
@LEBDB:
    ldx #8
@LEBDE:
    lda stats,x
    bpl @LEBE6
    stz stats,x
@LEBE6:
    inx
    inx
    cpx #16
    bne @LEBDE
    lda luck
    bpl @LEBFE
    cmp #$FF9C
    bcs @LEC09
    lda #$FF9C
    sta luck
    rts
@LEBFE:
    cmp #300
    bcc @LEC09
    lda #300
    sta luck
@LEC09:
    rts

L_EC0A:
    jsr RunErase

SetupOver:
    lda wave
    cmp best_wave
    bcc @nb
    sta best_wave
@nb:
    lda #4
    jsr SetAch
    jsr WriteSave
    jsr SetPalGame
    lda #0
    jsr PlayMusic
    lda #ST_OVER
    sta state
    stz brightness
    lda #SC_TITLE
    jsr SceneLoad
    jsr ClearBG3
    lda #$2800
    sta txt_attr
    lda #.loword(Str_85A1)
    sta ptr
    ldx #199
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_85B3)
    sta ptr
    ldx #261
    jsr S_8489
    jsr S_ED08
    ldx #642
    jsr PrintAchNew
    jsr OamBegin
    jsr OamEnd
    rts

SetupWin:
    lda wins
    cmp #250
    bcs @LEC75
    inc wins
@LEC75:
    lda best_wave
    cmp #20
    bcs @LEC83
    lda #LAST_WAVE
    sta best_wave
@LEC83:
    lda danger
    cmp #5
    bcs @nd
    clc
    adc #5
    jsr SetAch
@nd:
    jsr WriteSave
    jsr SetPalGame
    lda #0
    jsr PlayMusic
    lda #ST_WIN
    sta state
    stz brightness
    lda #SC_TITLE
    jsr SceneLoad
    jsr ClearBG3
    lda #$2400
    sta txt_attr
    lda #.loword(Str_85CD)
    sta ptr
    ldx #134
    jsr S_8489
    lda endless
    bne @LECD8
    lda #$2C00
    sta txt_attr
    lda #.loword(Str_85E3)
    sta ptr
    ldx #201
    jsr S_8489
    jsr S_ED08
    bra @LECFB
@LECD8:
    lda #$2800
    sta txt_attr
    lda #.loword(Str_85F2)
    sta ptr
    ldx #197
    jsr S_8489
    jsr S_ED08
    lda #$3400
    sta txt_attr
    lda #.loword(Str_860B)
    sta ptr
    ldx #771
    jsr S_8489
@LECFB:
    ldx #642
    jsr PrintAchNew
    jsr OamBegin
    jsr OamEnd
    rts

S_ED08:
    lda #$2000
    sta txt_attr
    lda #.loword(Str_8629)
    sta ptr
    ldx #327
    jsr S_8489
    lda wave
    pha
    lda #$2400
    sta txt_attr
    lda #3
    sta num_w
    pla
    ldx #341
    jsr PrintNum
    lda #$2000
    sta txt_attr
    lda #.loword(Str_8636)
    sta ptr
    ldx #391
    jsr S_8489
    lda kills
    pha
    lda #$2400
    sta txt_attr
    lda #5
    sta num_w
    pla
    ldx #405
    jsr PrintNum
    lda #$2000
    sta txt_attr
    lda #.loword(Str_8644)
    sta ptr
    ldx #455
    jsr S_8489
    lda level
    pha
    lda #$2400
    sta txt_attr
    lda #3
    sta num_w
    pla
    ldx #469
    jsr PrintNum
    lda #$2000
    sta txt_attr
    lda #.loword(Str_8650)
    sta ptr
    ldx #519
    jsr S_8489
    lda starch
    pha
    lda #$3C00
    sta txt_attr
    lda #4
    sta num_w
    pla
    ldx #533
    jsr PrintNum
    lda #$3400
    sta txt_attr
    lda #.loword(Str_865B)
    sta ptr
    ldx #778
    jsr S_8489
    rts

StOver:
    jsr MenuAnim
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
    ora #$8000                          ; upside-down spud :(
@w:
    sta o_ta
    jsr OamPut16
    jsr OamEnd
    lda joy_new
    and #BTN_START
    beq @x
    stz ach_new
    lda #SFX_MENU
    jsr PlaySfx
    lda state
    cmp #ST_WIN
    bne @tt
    lda endless
    beq @tt
    jmp AfterWave                       ; endless: on to the next shop
@tt:
    jmp SetupTitle
@x:
    rts

; ================================================================ CHALLENGES SCREEN
SetupChal:
    lda #ST_CHAL
    sta state
    jsr ClearBG3
    lda #$2400
    sta txt_attr
    lda #.loword(StrTM2)
    sta ptr
    ldx #39
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8672)
    sta ptr
    ldx #51
    jsr S_8489
    lda tot_kills
    pha
    lda #$3C00
    sta txt_attr
    lda #5
    sta num_w
    pla
    ldx #57
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_8678)
    sta ptr
    ldx #83
    jsr S_8489
    lda tot_souls
    pha
    lda #$3C00
    sta txt_attr
    lda #5
    sta num_w
    pla
    ldx #89
    jsr PrintNum
    lda #0
    sta tmp0
@LEE5F:
    lda tmp0
    clc
    adc #4
    asl
    asl
    asl
    asl
    asl
    sta tmp2
    lda tmp0
    asl
    tay
    sty tmp1
    lda tmp0
    jsr AchOpen
    bcs @LEE89
    lda #$2C00
    sta txt_attr
    ldx tmp2
    inx
    lda #42
    jsr PutChar
    bra @LEE97
@LEE89:
    lda #$3000
    sta txt_attr
    ldx tmp2
    inx
    lda #45
    jsr PutChar
@LEE97:
    ldy tmp1
    lda D_FA18,y
    ldx tmp2
    inx
    inx
    inx
    jsr PrintPtr
    lda #$2000
    sta txt_attr
    ldy tmp1
    lda D_FA38,y
    ldx tmp2
    txa
    clc
    adc #16
    tax
    lda D_FA38,y
    jsr PrintPtr
    inc tmp0
    lda tmp0
    cmp #16
    bne @LEE5F
    lda #$3000
    sta txt_attr
    lda #.loword(Str_867E)
    sta ptr
    ldx #674
    jsr S_8489
    jsr S_EF36
    lda #$3400
    sta txt_attr
    lda #.loword(Str_869A)
    sta ptr
    ldx #738
    jsr S_8489
    lda #$3000
    sta txt_attr
    lda #.loword(Str_86B4)
    sta ptr
    ldx #802
    jsr S_8489
    lda wins
    pha
    lda #$3C00
    sta txt_attr
    lda #3
    sta num_w
    pla
    ldx #808
    jsr PrintNum
    lda #$3000
    sta txt_attr
    lda #.loword(Str_86BA)
    sta ptr
    ldx #813
    jsr S_8489
    lda best_wave
    pha
    lda #$3C00
    sta txt_attr
    lda #2
    sta num_w
    pla
    ldx #824
    jsr PrintNum
    stz menu_cur
    rts

S_EF36:
    ldx #22
    jsr ClearRow
    lda #$2400
    sta txt_attr
    lda menu_cur
    clc
    adc #4
    asl
    asl
    asl
    asl
    asl
    tax
    lda #62
    jsr PutChar
    lda #$3C00
    sta txt_attr
    lda menu_cur
    asl
    tay
    lda D_FA58,y
    ldx #708
    jsr PrintPtr
    rts

S_EF68:
    jsr MenuAnim
    jsr OamBegin
    jsr OamEnd
    lda joy_new
    and #$0400
    beq @LEF93
    jsr S_EFC3
    lda menu_cur
    inc
    cmp #16
    bcc @LEF87
    lda #0
@LEF87:
    sta menu_cur
    lda #9
    jsr PlaySfx
    jmp S_EF36
@LEF93:
    lda joy_new
    and #$0800
    beq @LEFB2
    jsr S_EFC3
    lda menu_cur
    dec
    bpl @LEFA6
    lda #15
@LEFA6:
    sta menu_cur
    lda #9
    jsr PlaySfx
    jmp S_EF36
@LEFB2:
    lda joy_new
    and #$B000
    beq @LEFC2
    lda #9
    jsr PlaySfx
    jmp SetupTitle
@LEFC2:
    rts

S_EFC3:
    lda menu_cur
    clc
    adc #4
    asl
    asl
    asl
    asl
    asl
    tax
    lda #32
    jmp PutChar
D_EFD6:
    .byte $E1,$00,$36,$01,$A5,$00,$AF,$00,$D2,$00,$F5,$00,$54,$01,$BE,$00
    .byte $FF,$00,$54,$01,$EB,$00,$96,$00,$F5,$00,$00,$00,$E6,$00,$B4,$00
    .byte $C8,$00,$DC,$00,$78,$00,$AA,$00,$22,$01,$B9,$00,$40,$01
EtHpBase: .word 3, 2, 12, 80, 6, 5, 6, 24, 12, 5, 9, 40, 10, 8,  60, 70, 50, 55, 90, 65
    .byte $04,$00,$0E,$00,$03,$00
EtGrow: .word 4, 4, 12, 90, 7, 5, 8, 18, 10, 6, 8, 24, 10, 0,  70, 76, 60, 64, 96, 72
    .byte $05,$00,$0E,$00,$04,$00
EtDmg: .word 1, 1, 2, 3, 2, 1, 1, 3, 2, 1, 2, 4, 3, 0,  3, 3, 2, 2, 3, 3
    .byte $01,$00,$02,$00,$01,$00
EtDrop: .word 1, 1, 2, 20, 1, 2, 1, 3, 2, 1, 2, 4, 2, 3,  12, 12, 12, 12, 12, 12
    .byte $01,$00,$02,$00,$01,$00
EtHs: .word 8, 8, 8, 16, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8,  16, 16, 16, 16, 16, 16
    .byte $08,$00,$08,$00,$08,$00
.include "gfx/enemies.inc"
EtFlag: .word 0, 256, 0, 32, 1, 130, 256, 0, 0, 256, 134, 0, 1, 24,  33, 32, 34, 32, 32, 32   ; bit0 charger, bit1 shooter, bit2 fast shooter, bit3 hit counter, bit4 static, bit5 big (32x32), bit7 single frame (bobs), bit8 hover
    .byte $00,$00,$00,$00,$00,$00
WaveBand: .byte 0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 5, 5, 5, 5, 5
WaveTypes:
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$01,$01
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$01,$01,$01,$01,$02,$02,$02,$04
    .byte $00,$00,$00,$00,$01,$01,$01,$14,$01,$02,$02,$02,$04,$04,$05,$05
    .byte $00,$00,$00,$01,$14,$02,$15,$04,$04,$05,$05,$09,$09,$09,$06,$06
    .byte $00,$14,$01,$02,$07,$04,$15,$05,$09,$09,$08,$08,$14,$0A,$0A,$06
    .byte $00,$14,$07,$04,$15,$09,$09,$08,$14,$08,$0A,$15,$0B,$0B,$0C,$0C
D_F1BB:
    .byte $0F,$00,$1A,$00,$14,$00,$16,$00,$12,$00,$10,$00,$18,$00,$1C,$00
    .byte $1A,$00,$16,$00,$18,$00,$1A,$00,$16,$00,$1C,$00,$14,$00
WpnDmg:
    .byte $04,$06,$09,$0D,$09,$0F,$18,$24,$02,$03,$05,$07,$03,$05,$08,$0C
    .byte $02,$04,$06,$09,$06,$0A,$0F,$16,$02,$03,$04,$06,$08,$0C,$12,$1A
    .byte $04,$06,$09,$0D,$04,$06,$09,$0D,$0A,$10,$18,$22,$03,$05,$08,$0B
    .byte $02,$03,$05,$07,$06,$09,$0E,$14,$05,$08,$0C,$11
D_F215:
    .byte $2E,$26,$1E,$16,$5A,$4C,$3E,$32,$12,$0F,$0C,$09,$42,$38,$2E,$24
    .byte $28,$22,$1B,$15,$16,$13,$0F,$0C,$06,$05,$04,$03,$60,$54,$48,$3C
    .byte $32,$2A,$23,$1C,$26,$20,$1A,$14,$3C,$34,$2C,$24,$34,$2C,$24,$1E
    .byte $22,$1D,$18,$14,$64,$58,$4C,$40,$30,$2A,$24,$1E
WpnPierce:
    .byte $00,$00,$01,$01,$02,$03,$04,$05,$00,$00,$00,$01,$01,$01,$02,$02
    .byte $01,$01,$02,$03,$01,$01,$02,$02,$02,$02,$03,$03,$00,$00,$00,$00
    .byte $02,$02,$03,$03,$00,$00,$01,$01,$02,$02,$03,$03,$00,$00,$01,$01
    .byte $00,$00,$01,$01,$00,$00,$00,$00,$01,$01,$02,$02
WpnSpeed:
    .word oam_big, tmp8, bt_speed, frame, rng, bt_x, tmp8, tmp2
    .word tmp8, tmp4, rng, tmp6, bt_dmg, tmp4, div_rem
WpnLife:
    .byte $46,$00,$5A,$00,$3C,$00,$28,$00,$14,$00,$07,$00,$06,$00,$32,$00
    .byte $0E,$00,$50,$00,$09,$00,$5A,$00,$32,$00,$3C,$00,$0A,$00
WpnTile:
    .byte $40,$24,$41,$24,$42,$24,$43,$24,$44,$24,$30,$25,$31,$25,$32,$25
    .byte $33,$25,$34,$25,$30,$25,$34,$25,$42,$24,$32,$25,$31,$25
WpnKind:
    .byte $00,$00,$00,$00,$00,$00,$01,$00,$02,$00,$00,$00,$00,$00,$00,$00
    .byte $03,$00,$00,$00,$00,$00,$00,$00,$02,$00,$00,$00,$03,$00
WpnRange:
    .word cur_wid, hit_sfx_cd, cgram_req, div_rem, bt_speed, tmp6, tmp4, drop_cnt
    .word bt_x, music_req, tmp2, hit_sfx_cd, drop_cnt, last_page, tmp4
D_F323:
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$08,$00,$04,$00,$00,$00,$02,$00
    .byte $00,$00,$01,$00,$00,$00,$09,$00,$00,$00,$0A,$00,$04,$00
D_F341:
    .byte $05,$00,$05,$00,$0C,$00,$05,$00,$05,$00,$19,$00,$05,$00,$05,$00
    .byte $0F,$00,$0A,$00,$0A,$00,$08,$00,$0C,$00,$05,$00,$14,$00
D_F35F:
    .byte $01,$00,$05,$00,$01,$00,$10,$00,$10,$00,$02,$00,$06,$00,$14,$00
    .byte $0A,$00,$18,$00,$06,$00,$18,$00,$09,$00,$14,$00,$02,$00
D_F37D:
    .byte $00,$00,$00,$00,$00,$00,$02,$00,$00,$00,$05,$00,$01,$00,$00,$00
    .byte $03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0A,$00,$00,$00,$00,$00
    .byte $00,$01,$00,$00,$00,$00,$00,$00
D_F3A5:
    .byte $00,$01,$00,$00,$00,$00,$04,$00,$00,$00,$0F,$00,$03,$00,$00,$00
    .byte $08,$01,$00,$00,$00,$00,$00,$00,$00,$00,$19,$00,$00,$00,$01,$00
    .byte $00,$03,$00,$00,$00,$00,$00,$00
D_F3CD:
    .word .loword(Str_8812), .loword(Str_8816), .loword(Str_881C), .loword(Str_8822)
    .word .loword(Str_8828)
D_F3D7:
    .byte $50,$00,$53,$00,$56,$00,$59,$00,$5C,$00,$20,$01,$23,$01,$26,$01
    .byte $29,$01,$2C,$01,$F0,$01,$F3,$01,$F6,$01,$F9,$01,$FC,$01
D_F3F5:
    .byte $F4,$FF,$04,$00,$F4,$FF,$04,$00
D_F3FD:
    .byte $F4,$FF,$F4,$FF,$04,$00,$04,$00
D_F405:
    .byte $00,$00,$01,$00,$02,$00,$01,$00,$00,$00,$01,$00,$02,$00,$01,$00
D_F415:
    .byte $00,$00,$00,$00,$00,$00,$00,$40,$00,$40,$00,$C0,$00,$80,$00,$80
D_F425:
    .byte $02,$00,$01,$00,$00,$00,$FF,$FF,$FE,$FF,$FF,$FF,$00,$00,$01,$00
D_F435:
    .byte $00,$00,$FF,$FF,$FE,$FF,$FF,$FF,$00,$00,$01,$00,$02,$00,$01,$00
D_F445:
    .byte $0C,$00,$F4,$FF,$08,$00,$F8,$FF,$08,$00,$F8,$FF
D_F451:
    .byte $02,$00,$02,$00,$0C,$00,$0C,$00,$F6,$FF,$F6,$FF
D_F45D:
    .word gfx_set
D_F45F:
    .byte $00,$00,$71,$00,$71,$00,$00,$00,$A0,$00,$8F,$FF,$71,$00,$60,$FF
    .byte $00,$00,$8F,$FF,$8F,$FF,$00,$00,$60,$FF,$71,$00,$8F,$FF
WpnNames:
    .word .loword(Str_882D), .loword(Str_8839), .loword(Str_8845), .loword(Str_8851)
    .word .loword(Str_885C), .loword(Str_8865), .loword(Str_8873), .loword(Str_887C)
    .word .loword(Str_8887), .loword(Str_8893), .loword(Str_889C), .loword(Str_88A9)
    .word .loword(Str_88B4), .loword(Str_88C1), .loword(Str_88CE)
WpnDesc:
    .word .loword(Str_88DC), .loword(Str_88EE), .loword(Str_8907), .loword(Str_8922)
    .word .loword(Str_893B), .loword(Str_8955), .loword(Str_896E), .loword(Str_8984)
    .word .loword(Str_899B), .loword(Str_89B0), .loword(Str_89C6), .loword(Str_89E0)
    .word .loword(Str_89FA), .loword(Str_8A11), .loword(Str_8A2C)
TierAttr:
    .byte $00,$00,$00,$20,$00,$34,$00,$38,$00,$28
TierStr:
    .word 0, .loword(Str_8A44), .loword(Str_8A46), .loword(Str_8A49)
    .word .loword(Str_8A4D)
D_F4CD:
    .byte $00,$00,$01,$00,$02,$00,$03,$00,$05,$00
TierItems:
    .byte $00,$03,$05,$06,$19,$1C,$22,$23,$01,$02,$04,$07,$18,$1B,$1D,$20
    .byte $25,$26,$08,$09,$0A,$0C,$0D,$10,$13,$15,$17,$1A,$1E,$1F,$21,$27
    .byte $0B,$0E,$0F,$11,$12,$14,$16,$24
TierListOfs:
    .word frame, frame, screen_tm, joy2_raw, tmp0
TierListLen:
    .word 0, 8, 10, 14, 8
D_F513:
    .byte $04,$03,$09,$02,$06,$02,$09,$00,$02,$04,$00,$00,$02,$09,$04,$12
    .byte $02,$05,$10,$09,$12,$08,$03,$04,$00,$00,$00,$04,$02,$00,$09,$04
    .byte $00,$01,$18,$00,$06
ItemLuck:
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$05,$00,$00,$00,$00
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$0C,$08,$19,$00,$04,$00,$00,$00
    .byte $0A,$00,$08,$00,$00,$00,$00,$00
D_F560:
    .byte $12,$00,$1E,$00,$1E,$00,$12,$00,$1E,$00,$14,$00,$0C,$00,$18,$00
    .byte $2E,$00,$2C,$00,$28,$00,$50,$00,$32,$00,$2A,$00,$55,$00,$5A,$00
    .byte $32,$00,$50,$00,$55,$00,$2D,$00,$46,$00,$37,$00,$4B,$00,$2D,$00
    .byte $1C,$00,$0E,$00,$30,$00,$22,$00,$10,$00,$20,$00,$30,$00,$34,$00
    .byte $1E,$00,$32,$00,$0F,$00,$0C,$00,$5F,$00,$20,$00,$1E,$00,$37,$00
ItemFx:
    .byte $05,$00,$00,$00,$00,$00,$00,$00,$00,$01,$00,$FF,$00,$00,$00,$00
    .byte $FE,$00,$0A,$00,$00,$00,$00,$00,$00,$00,$00,$02,$FF,$00,$00,$00
    .byte $00,$00,$00,$FF,$02,$00,$00,$00,$FF,$00,$00,$00,$00,$02,$00,$00
    .byte $00,$00,$00,$00,$FF,$00,$02,$00,$FE,$00,$00,$00,$00,$00,$00,$04
    .byte $FC,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$FF,$03,$00,$00,$00
    .byte $04,$00,$FB,$00,$00,$01,$00,$00,$03,$01,$04,$01,$01,$01,$01,$02
    .byte $FE,$01,$00,$00,$00,$02,$00,$00,$00,$00,$0A,$00,$FF,$00,$02,$00
    .byte $0C,$00,$F6,$00,$02,$00,$00,$00,$00,$03,$0F,$00,$FE,$00,$00,$00
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
    .byte $FE,$00,$00,$00,$00,$00,$00,$00,$FF,$00,$00,$00,$00,$00,$00,$00
    .byte $00,$FF,$00,$00,$00,$00,$00,$00,$00,$00,$00,$FE,$03,$00,$00,$00
    .byte $00,$00,$00,$02,$FF,$00,$00,$00,$00,$FF,$00,$00,$00,$03,$00,$00
    .byte $FE,$00,$0F,$00,$FF,$00,$00,$00,$08,$00,$00,$FF,$01,$00,$00,$00
    .byte $FE,$00,$00,$00,$00,$00,$00,$02,$FC,$01,$00,$00,$00,$00,$02,$00
    .byte $00,$00,$00,$00,$00,$01,$FF,$00,$06,$00,$00,$FF,$00,$00,$00,$00
    .byte $FA,$04,$00,$00,$FE,$00,$00,$00,$00,$00,$00,$FF,$00,$00,$00,$00
    .byte $FE,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
ItemNames: .word .loword(IN0),.loword(IN1),.loword(IN2),.loword(IN3),.loword(IN4),.loword(IN5),.loword(IN6),.loword(IN7),.loword(IN8),.loword(IN9),.loword(IN10),.loword(IN11),.loword(IN12),.loword(IN13),.loword(IN14),.loword(IN15),.loword(IN16),.loword(IN17),.loword(IN18),.loword(IN19),.loword(IN20),.loword(IN21),.loword(IN22),.loword(IN23),.loword(IN24),.loword(IN25),.loword(IN26),.loword(IN27),.loword(IN28),.loword(IN29),.loword(IN30),.loword(IN31),.loword(IN32),.loword(IN33),.loword(IN34),.loword(IN35),.loword(IN36)
    .byte $F1,$8A,$FB,$8A,$06,$8B
ItemDesc:
    .word .loword(ID0), .loword(ID1), .loword(ID2), .loword(Str_8DEE)
    .word .loword(ID4), .loword(Str_8E14), .loword(ID6), .loword(ID7)
    .word .loword(ID8), .loword(ID9), .loword(Str_8E86), .loword(ID11)
    .word .loword(ID12), .loword(ID13), .loword(ID14), .loword(ID15)
    .word .loword(ID16), .loword(ID17), .loword(ID18), .loword(ID19)
    .word .loword(ID20), .loword(ID21), .loword(ID22), .loword(ID23)
D_F770:
    .word .loword(ID24), .loword(Str_8C49), .loword(ID26), .loword(ID27)
    .word .loword(Str_8C85), .loword(ID29), .loword(ID30), .loword(ID31)
    .word .loword(ID32), .loword(ID33), .loword(Str_8D1F), .loword(Str_8D3A)
    .word .loword(ID36), .loword(Str_8D68), .loword(Str_8D82), .loword(ID39)
UniqBit:
    .byte $01,$00,$02,$00,$04,$00,$08,$00,$10,$00,$20,$00,$40,$00,$80,$00
D_F7A0:
    .byte $04,$00,$01,$00,$04,$00,$01,$00,$01,$00,$01,$00,$01,$00,$02,$00
    .byte $04,$00
D_F7B2:
    .byte $00,$00,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
    .byte $00,$00
D_F7C4:
    .word .loword(Str_9003), .loword(Str_9010), .loword(Str_901A), .loword(Str_9021)
    .word .loword(Str_902D), .loword(Str_9039), .loword(Str_9041), .loword(Str_904B)
    .word .loword(Str_8FF3)
D_F7D6:
    .word .loword(Str_9058), .loword(Str_9060), .loword(Str_9069), .loword(Str_9070)
    .word .loword(Str_9077), .loword(Str_907E), .loword(Str_9085), .loword(Str_9094)
    .word .loword(Str_8FFD)
StatNames:
    .word .loword(Str_90A4), .loword(Str_90AB), .loword(Str_90B2), .loword(Str_90B8)
    .word .loword(Str_90BE), .loword(Str_90C4), .loword(Str_90CA), .loword(Str_90D0)
D_F7F8:
    .word .loword(Str_90E7), .loword(Str_90EE), .loword(Str_90F3), .loword(Str_90F9)
    .word .loword(Str_90FF), .loword(Str_9105), .loword(Str_910D), .loword(Str_9115)
    .word .loword(Str_911C), .loword(Str_9124), .loword(Str_90D8), .loword(Str_90DE)
D_F810:
    .word .loword(Str_9169), .loword(Str_9181), .loword(Str_919E), .loword(Str_91BA)
    .word .loword(Str_91D7), .loword(Str_91F0), .loword(Str_920D), .loword(Str_9228)
    .word .loword(Str_9243), .loword(Str_925E), .loword(Str_9134), .loword(Str_914E)
D_F828:
    .word .loword(Str_92A8), .loword(Str_92BF), .loword(Str_92D9), .loword(Str_92F3)
    .word .loword(Str_930C), .loword(Str_9326), .loword(Str_933D), .loword(Str_9356)
    .word .loword(Str_936B), .loword(Str_9380), .loword(Str_9277), .loword(Str_9290)
CharSpeed:
    .byte $68,$01,$90,$01,$54,$01,$68,$01,$4A,$01,$5E,$01,$68,$01,$7C,$01
    .byte $5E,$01,$5E,$01,$5E,$01,$2C,$01
CharDash:
    .word bt_flags, tmp9, hit_sfx_cd, bt_dmg, act_n, bt_flags, bt_dmg, div_rem
    .word bt_flags, bt_flags, bt_flags, gfx_set
CharWeapon:
    .byte $00,$00,$02,$00,$01,$00,$03,$00,$04,$00,$05,$00,$09,$00,$06,$00
    .byte $08,$00,$07,$00,$09,$00,$01,$00
D_F888:
    .byte $10,$00,$10,$00,$10,$00,$10,$00,$00,$00,$05,$00,$06,$00,$07,$00
    .byte $08,$00,$09,$00,$02,$00,$04,$00
CharTrait:
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$00,$02,$00,$03,$00
    .byte $04,$00,$05,$00,$06,$00,$07,$00
CharLuck:
    .byte $00,$00,$0A,$00,$00,$00,$05,$00,$F6,$FF,$00,$00,$05,$00,$0F,$00
    .byte $0A,$00,$00,$00,$14,$00,$FB,$FF
CharStats:
    .byte $0F,$00
D_F8D2:
    .word frame, frame, frame
D_F8D8:
    .byte $01,$00
D_F8DA:
    .byte $00,$00,$00,$00,$00,$00,$0C,$00,$00,$00,$0F,$00,$01,$00,$00,$00
    .byte $00,$00,$01,$00,$00,$00,$12,$00,$01,$00,$00,$00,$FF,$FF,$02,$00
    .byte $02,$00,$00,$00,$00,$00,$0A,$00,$03,$00,$00,$00,$00,$00,$00,$00
    .byte $00,$00,$03,$00,$03,$00,$18,$00,$00,$00,$F6,$FF,$FE,$FF,$03,$00
    .byte $03,$00,$00,$00,$00,$00,$10,$00,$01,$00,$00,$00,$00,$00,$01,$00
    .byte $00,$00,$00,$00,$00,$00,$0A,$00,$02,$00,$0A,$00,$00,$00,$00,$00
    .byte $00,$00,$02,$00,$01,$00,$0C,$00,$00,$00,$05,$00,$01,$00,$00,$00
    .byte $01,$00,$00,$00,$00,$00,$0E,$00,$00,$00,$00,$00,$00,$00,$01,$00
    .byte $01,$00,$02,$00,$02,$00,$0E,$00,$01,$00,$00,$00,$00,$00,$00,$00
    .byte $02,$00,$00,$00,$00,$00,$0A,$00,$01,$00,$05,$00,$00,$00,$00,$00
    .byte $00,$00,$01,$00,$02,$00,$13,$00,$00,$00,$F6,$FF,$FF,$FF,$04,$00
    .byte $01,$00,$00,$00,$00,$00
D_F990:
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$38,$29,$35,$29,$36,$29
    .byte $37,$29,$39,$29,$3C,$29,$3D,$29
D_F9A8:
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$08,$00,$04,$00,$08,$00
    .byte $03,$00,$09,$00,$04,$00,$04,$00
D_F9C0:
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$04,$00,$00,$00
    .byte $05,$00,$FF,$FF,$04,$00,$04,$00
D_F9D8:
    .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$FC,$FF,$FA,$FF,$FE,$FF
    .byte $FB,$FF,$05,$00,$FA,$FF,$FC,$FF
ItemUnlock: .byte 16,16,16,16,16,16,16,16,  1,10,10,3,1,3,13,13,  13,11,13,3,11,10,11,13,  16,16,0,  16,16,16,16,16,16,16,16,16,16
    .byte $10,$10,$10
D_FA18:
    .word .loword(Str_9398), .loword(Str_93A4), .loword(Str_93B1), .loword(Str_93B8)
    .word .loword(Str_93C5), .loword(Str_93D1), .loword(Str_93D8), .loword(Str_93E0)
    .word .loword(Str_93E9), .loword(Str_93F1), .loword(Str_93F8), .loword(Str_9401)
    .word .loword(Str_940D), .loword(Str_9417), .loword(Str_941F), .loword(Str_9427)
D_FA38:
    .word .loword(Str_9433), .loword(Str_9440), .loword(Str_944E), .loword(Str_9458)
    .word .loword(Str_9462), .loword(Str_946B), .loword(Str_9478), .loword(Str_9485)
    .word .loword(Str_9492), .loword(Str_949F), .loword(Str_94AC), .loword(Str_94BB)
    .word .loword(Str_94CB), .loword(Str_94D6), .loword(Str_94E5), .loword(Str_94EF)
D_FA58:
    .word .loword(Str_94FE), .loword(Str_950A), .loword(Str_9525), .loword(Str_9531)
    .word .loword(Str_954E), .loword(Str_955D), .loword(Str_9576), .loword(Str_958F)
    .word .loword(Str_95A7), .loword(Str_95C0), .loword(Str_95DC), .loword(Str_95F7)
    .word .loword(Str_9611), .loword(Str_962B), .loword(Str_9646), .loword(Str_965B)
WeatherLong: .word 0, .loword(WL1), .loword(WL2), .loword(WL3)
    .byte $CC,$96,$E8,$96,$04,$97,$1F,$97
WeatherShort: .word 0, .loword(WS1), .loword(WS2), .loword(WS3)
    .byte $39,$97,$3E,$97,$43,$97,$47,$97
EventPick: .byte 0, 0, 0, 0, 0, 0, 1, 2, 3, EV_SWARM, EV_DARK, EV_RED, EV_KEG, EV_SWARM, EV_DARK, EV_KEG
TitleMap: .incbin "gfx/title.bin"
.include "gfx/arena.inc"
.include "gfx/elites.inc"
D_FC88:
    .byte $00,$01,$02,$01
EliteStyle: .word 0, 0, 1, 1, 2, 0      ; rhino, butcher: walk; gargoyle, mother: fly; colossus: crawl; monk: walk
D_FC98:
    .byte $00
D_FC99:
    .byte $00,$00,$00,$00,$00,$00,$FF,$01,$FF,$01,$FF,$00,$FF,$00,$00,$00
    .byte $00,$00,$00,$00,$FF,$00,$00,$FF,$FF,$FF,$FF,$00,$00,$00,$FF,$00
    .byte $FE,$00,$FE,$00,$00,$00,$00,$00,$FF,$00,$FF,$00,$FF,$00,$FF,$00
    .byte $01,$00,$01,$00,$FE,$00,$FE,$00,$00,$00,$00,$00,$FF,$00,$FF,$01
    .byte $00,$00,$00,$00,$00,$FF,$00,$00,$FF,$01,$00,$FF,$00,$00,$01,$FF
    .byte $00,$00,$00,$00,$00,$01,$00,$00,$01,$FF,$00,$01,$00,$00,$FF
ArenaPal: .incbin "gfx/arenapal.bin"
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
    .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF

.segment "HEADER"
    .byte "SPUD ARENA           "   ; title (21 bytes)
    .byte $30,$02,$09,$01,$01,$00,$00,$69,$66,$96,$99   ; map mode, type, ROM/RAM size, region, licensee, version, checksum

.segment "VECTORS"
    .word $0000
    .word $0000
    .word .loword(EmptyHandler)
    .word .loword(EmptyHandler)
    .word .loword(EmptyHandler)
    .word .loword(Nmi)
    .word $0000
    .word .loword(EmptyHandler)
    .word $0000
    .word $0000
    .word .loword(EmptyHandler)
    .word $0000
    .word .loword(EmptyHandler)
    .word .loword(EmptyHandler)
    .word .loword(Reset)
    .word .loword(EmptyHandler)

.include "data.s"
