TryPackDescriptionVWF::
; UpdateItemDescription has already expanded substitutions into the tilemap.
; Convert both rows only if all their tiles fit the VWF buffer.
	ldh a, [hCGB]
	and a
	ret z
	ld a, [wMenuSelection]
	cp -1
	jp z, CGBOnly_CopyTilemapAtOnce

TryMenuDescriptionVWF::
	ldh a, [hCGB]
	and a
	ret z
	ldh a, [rSVBK]
	push af
	ld a, BANK(wOverworldVWFTiles)
	ldh [rSVBK], a
	ld hl, wOverworldVWFTiles
	ld bc, (2 * TEXTBOX_INNERW + 1) tiles
	xor a
	call ByteFill
	decoord 1, 14
	ld hl, wOverworldVWFTiles
	ld b, TEXTBOX_INNERW
	call .compose_row
	jr c, .restore_bank
	decoord 1, 16
	ld hl, wOverworldVWFTiles + TEXTBOX_INNERW tiles
	ld b, TEXTBOX_INNERW
	call .compose_row
	jr c, .restore_bank

	ldh a, [rVBK]
	push af
	ld a, 1
	ldh [rVBK], a
	ld hl, vTiles4
	ld de, wOverworldVWFTiles
	lb bc, BANK(TryPackDescriptionVWF), 2 * TEXTBOX_INNERW + 1
	call SafeHDMATransfer
	pop af
	ldh [rVBK], a

	hlcoord 1, 14
	ld a, $80
	call .tile_row
	hlcoord 1, 16
	call .tile_row
	hlcoord 1, 14, wAttrmap
	ld bc, TEXTBOX_INNERW
	ld a, PAL_BG_TEXT | VRAM_BANK_1
	call ByteFill
	hlcoord 1, 16, wAttrmap
	ld bc, TEXTBOX_INNERW
	call ByteFill
.restore_bank
	pop af
	ldh [rSVBK], a
	jp CGBOnly_CopyTilemapAtOnce

.tile_row
	ld b, TEXTBOX_INNERW
.tile
	ld [hli], a
	inc a
	dec b
	jr nz, .tile
	ret

.compose_row
	ld a, b
	add a
	add a
	add a
	inc a
	push hl
	push de
	ld [wOverworldVWFLine], a
	ld h, d
	ld l, e
	ld c, b
	dec c
	ld b, 0
	add hl, bc
	inc c
	ld b, c
.trim
	ld a, [hld]
	cp " "
	jr nz, .measure_start
	dec b
	jr nz, .trim
	pop de
	pop hl
	and a
	ret
.measure_start
	push bc
	ld c, 0
.measure
	ld a, [de]
	cp FIRST_VWF_CHAR
	jr c, .unsupported
	sub FIRST_VWF_CHAR
	push de
	ld e, a
	ld d, 0
	ld hl, Font5VWFWidths
	add hl, de
	ld a, [hl]
	pop de
	cp 1
	jr z, .unsupported
	add c
	ld c, a
	ld a, [wOverworldVWFLine]
	cp c
	ld a, c
	jr z, .unsupported
	jr c, .unsupported
	inc de
	dec b
	jr nz, .measure
	pop bc
	pop de
	pop hl
	ld c, 0
.compose
	ld a, [de]
	call PlaceNextFont5VWFChar
	dec b
	jr nz, .compose
	and a
	ret
.unsupported
	pop bc
	pop de
	pop hl
	scf
	ret

RenderPackItemNames::
; The five list rows have dedicated bank-1 tiles beyond the description tiles.
	ldh a, [hCGB]
	and a
	ret z
	ldh a, [rSVBK]
	push af
	ld a, BANK(wOverworldVWFTiles)
	ldh [rSVBK], a
	ldh a, [rVBK]
	push af
	ld a, 1
	ldh [rVBK], a
	ld a, $a5
	ld [wOverworldVWFDotsCount], a
	ld hl, wTilemap + 2 * SCREEN_WIDTH + 8
	ld a, l
	ld [wOverworldVWFRamAddress], a
	ld a, h
	ld [wOverworldVWFRamAddress + 1], a
	ld a, 5
	ld [wOverworldVWFFarDepth], a
.row
	ld a, [wOverworldVWFRamAddress]
	ld l, a
	ld a, [wOverworldVWFRamAddress + 1]
	ld h, a
	push hl
	ld de, wAttrmap - wTilemap
	add hl, de
	ld bc, 12
	xor a
	call ByteFill
	pop de
	ld hl, wOverworldVWFTiles
	push de
	ld bc, 13 tiles
	xor a
	call ByteFill
	pop de
	ld hl, wOverworldVWFTiles
	ld b, 12
	call TryMenuDescriptionVWF.compose_row
	jr c, .next

	ld a, [wOverworldVWFDotsCount]
	sub $80
	ld l, a
	ld h, 0
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	ld bc, vTiles4
	add hl, bc
	ld de, wOverworldVWFTiles
	lb bc, BANK(RenderPackItemNames), 12
	call SafeHDMATransfer
	ld a, [wOverworldVWFRamAddress]
	ld l, a
	ld a, [wOverworldVWFRamAddress + 1]
	ld h, a
	push hl
	ld a, [wOverworldVWFDotsCount]
	ld b, 12
.tile
	ld [hli], a
	inc a
	dec b
	jr nz, .tile
	pop hl
	ld de, wAttrmap - wTilemap
	add hl, de
	ld bc, 12
	ld a, VRAM_BANK_1
	call ByteFill
.next
	ld a, [wOverworldVWFDotsCount]
	add 12
	ld [wOverworldVWFDotsCount], a
	ld a, [wOverworldVWFRamAddress]
	ld l, a
	ld a, [wOverworldVWFRamAddress + 1]
	ld h, a
	ld bc, 2 * SCREEN_WIDTH
	add hl, bc
	ld a, l
	ld [wOverworldVWFRamAddress], a
	ld a, h
	ld [wOverworldVWFRamAddress + 1], a
	ld hl, wOverworldVWFFarDepth
	dec [hl]
	jp nz, .row
	pop af
	ldh [rVBK], a
	pop af
	ldh [rSVBK], a
	ret

ClearPackNameAttributes::
	ldh a, [hCGB]
	and a
	ret z
	hlcoord 8, 2, wAttrmap
	ld b, 5
.row
	push bc
	push hl
	ld bc, 12
	xor a
	call ByteFill
	pop hl
	ld de, 2 * SCREEN_WIDTH
	add hl, de
	pop bc
	dec b
	jr nz, .row
	ret

RenderTrainerCardText::
	ldh a, [hCGB]
	and a
	ret z
	ldh a, [rSVBK]
	push af
	ld a, BANK(wOverworldVWFTiles)
	ldh [rSVBK], a
	ldh a, [rVBK]
	push af
	ld a, 1
	ldh [rVBK], a
	decoord 1, 2
	ld b, 5
	ld a, $80
	call .row
	decoord 6, 2
	ld b, 8
	ld a, $85
	call .row
	decoord 1, 4
	ld b, 7
	ld a, $8d
	call .row
	decoord 8, 4
	ld b, 6
	ld a, $94
	call .row
	decoord 1, 6
	ld b, 9
	ld a, $9a
	call .row
	decoord 10, 6
	ld b, 4
	ld a, $a3
	call .row
	decoord 1, 8
	ld b, 5
	ld a, $a7
	call .row
	decoord 6, 8
	ld b, 6
	ld a, $ac
	call .row
	decoord 12, 8
	ld b, 7
	ld a, $b2
	call .row
	pop af
	ldh [rVBK], a
	pop af
	ldh [rSVBK], a
	jp CGBOnly_CopyTilemapAtOnce

.row
	ld [wOverworldVWFDotsCount], a
	ld a, b
	ld [wOverworldVWFFarDepth], a
	push de
	ld hl, wOverworldVWFText
.copy
	ld a, [de]
	inc de
	cp TRAINER_CARD_TILE_BLANK
	jr nz, .not_blank
	ld a, " "
.not_blank
	ld [hli], a
	dec b
	jr nz, .copy
	ld hl, wOverworldVWFTiles
	ld bc, (TEXTBOX_INNERW + 1) tiles
	xor a
	call ByteFill
	ld de, wOverworldVWFText
	ld hl, wOverworldVWFTiles
	ld a, [wOverworldVWFFarDepth]
	ld b, a
	call TryMenuDescriptionVWF.compose_row
	jr c, .failed
	ld a, [wOverworldVWFDotsCount]
	sub $80
	ld l, a
	ld h, 0
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	ld bc, vTiles4
	add hl, bc
	ld de, wOverworldVWFTiles
	ld a, [wOverworldVWFFarDepth]
	ld c, a
	ld b, BANK(RenderTrainerCardText)
	call SafeHDMATransfer
	pop hl
	push hl
	ld a, [wOverworldVWFDotsCount]
	ld b, a
	ld a, [wOverworldVWFFarDepth]
	ld c, a
.tiles
	ld a, b
	ld [hli], a
	inc b
	dec c
	jr nz, .tiles
	pop hl
	ld de, wAttrmap - wTilemap
	add hl, de
	ld a, [wOverworldVWFFarDepth]
	ld b, a
.attrs
	set 3, [hl]
	inc hl
	dec b
	jr nz, .attrs
	ret
.failed
	pop de
	ret

ClearStatsScreenVWFAttributes::
	ldh a, [hCGB]
	and a
	ret z
	hlcoord 0, 8, wAttrmap
	ld bc, 10 * SCREEN_WIDTH
.clear_bank
	res 3, [hl]
	inc hl
	dec bc
	ld a, b
	or c
	jr nz, .clear_bank
	ret

RenderStatsScreenPageVWF::
	ldh a, [hCGB]
	and a
	ret z
	call StatsScreenVWFCanRender
	jp nc, CGBOnly_CopyTilemapAtOnce
	ld a, [wStatsScreenFlags]
	and STAT_PAGE_MASK
	add a
	ld e, a
	ld d, 0
	ld hl, .pages
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld b, 0
	ld a, $a0
	jp RenderMenuFieldsVWF

.pages
	dw .pink, .green, .blue, .orange

MACRO stats_vwf_field
	dw wTilemap + (\2) * SCREEN_WIDTH + (\1)
	db \3
	REDEF stats_vwf_tiles = stats_vwf_tiles + (\3)
ENDM

DEF stats_vwf_tiles = 0
.pink
	stats_vwf_field 1, 10, 8
	stats_vwf_field 0, 12, 8
	stats_vwf_field 1, 13, 8
	stats_vwf_field 1, 15, 8
	stats_vwf_field 1, 16, 8
	stats_vwf_field 10, 9, 10
	stats_vwf_field 13, 10, 7
	stats_vwf_field 10, 12, 8
	stats_vwf_field 13, 13, 7
	stats_vwf_field 14, 14, 2
	dw 0
	assert stats_vwf_tiles <= $60
REDEF stats_vwf_tiles = 0
.green
	stats_vwf_field 0, 8, 4
	stats_vwf_field 8, 8, 12
	stats_vwf_field 0, 10, 4
	stats_vwf_field 8, 10, 12
	stats_vwf_field 8, 12, 12
	stats_vwf_field 8, 14, 12
	stats_vwf_field 8, 16, 12
	stats_vwf_field 15, 11, 5
	stats_vwf_field 15, 13, 5
	stats_vwf_field 15, 15, 5
	stats_vwf_field 15, 17, 5
	dw 0
	assert stats_vwf_tiles <= $60
REDEF stats_vwf_tiles = 0
.blue
	stats_vwf_field 0, 9, 10
	stats_vwf_field 2, 10, 5
	stats_vwf_field 0, 12, 10
	stats_vwf_field 2, 13, 7
	for y, 8, 18, 2
		stats_vwf_field 11, y, 8
		stats_vwf_field 17, y + 1, 3
	endr
	dw 0
	assert stats_vwf_tiles <= $60
REDEF stats_vwf_tiles = 0
.orange
	for y, 8, 15
		stats_vwf_field 0, y, 8
		stats_vwf_field 9, y, 2
		stats_vwf_field 14, y, 3
	endr
	dw 0
	assert stats_vwf_tiles <= $60

StatsScreenVWFCanRender:
	ldh a, [rSVBK]
	push af
	ld a, BANK(wStatsScreenFrontpicTileCount)
	ldh [rSVBK], a
	ld a, [wStatsScreenFrontpicTileCount]
	ld b, a
	pop af
	ldh [rSVBK], a
	; A 5x5 pic can require 24 padding tiles plus animation tiles.
	; Leave the first 32 vTiles4 tiles available for animation overflow.
	ld a, b
	dec a
	cp 135
	ret

RenderStatsScreenUpperVWF::
	assert 6 + 3 + 3 + 10 + 10 <= $20
	ldh a, [hCGB]
	and a
	ret z
	ldh a, [rSVBK]
	push af
	ld a, BANK(wStatsScreenFrontpicTileCount)
	ldh [rSVBK], a
	ld a, [wStatsScreenFrontpicTileCount]
	ld b, a
	pop af
	ldh [rSVBK], a
	; Reserve six tiles for possible portrait animation overflow.
	ld a, b
	dec a
	cp 109
	ret nc
	ld hl, .normal_level
	ld a, [wTempMonLevel]
	cp 100
	jr c, .render
	ld hl, .three_digit_level
.render
	ld b, 0
	ld a, $86
	jp RenderMenuFieldsVWF

.normal_level
	dw wTilemap + 10
	db 3
	dw wTilemap + 15
	db 2
	dw wTilemap + 2 * SCREEN_WIDTH + 8
	db 10
	dw wTilemap + 4 * SCREEN_WIDTH + 10
	db 10
	dw 0
.three_digit_level
	dw wTilemap + 10
	db 3
	dw wTilemap + 14
	db 3
	dw wTilemap + 2 * SCREEN_WIDTH + 8
	db 10
	dw wTilemap + 4 * SCREEN_WIDTH + 10
	db 10
	dw 0

RenderEggStatsScreenVWF::
	ldh a, [hCGB]
	and a
	ret z
	call StatsScreenVWFCanRender
	jp nc, CGBOnly_CopyTilemapAtOnce
	ld hl, .fields
	ld b, 0
	ld a, $a0
	jp RenderMenuFieldsVWF

REDEF stats_vwf_tiles = 0
.fields
	stats_vwf_field 8, 1, 3
	stats_vwf_field 8, 3, 3
	stats_vwf_field 11, 3, 5
	stats_vwf_field 8, 5, 3
	stats_vwf_field 11, 5, 5
	for y, 9, 16, 2
		stats_vwf_field 1, y, TEXTBOX_INNERW
	endr
	dw 0
	assert stats_vwf_tiles <= $60

PURGE stats_vwf_field
PURGE stats_vwf_tiles

ClearPartyMenuVWFAttributes::
	ldh a, [hCGB]
	and a
	ret z
	hlcoord 0, 0, wAttrmap
	ld bc, SCREEN_WIDTH * SCREEN_HEIGHT
.loop
	res 3, [hl]
	inc hl
	dec bc
	ld a, b
	or c
	jr nz, .loop
	ret

RenderPartyMenuVWF::
	ld a, [wPartyCount]
	and a
	ret z
	ld b, a
	add a
	ld b, a
	ld hl, .fields
	ld a, $80
	jp RenderMenuFieldsVWF

.fields
	assert PARTY_LENGTH * (10 + 7) <= $80
	for y, 1, 13, 2
		dw wTilemap + y * SCREEN_WIDTH + 3
		db 10
		dw wTilemap + y * SCREEN_WIDTH + 13
		db 7
	endr
	dw 0

RenderPartyMenuExtraVWF::
	assert $18 + PARTY_LENGTH * 3 <= $2a
	assert $2a + PARTY_LENGTH * 8 <= $5a
	assert $5a + PARTY_LENGTH * 3 <= $6c
	ldh a, [hCGB]
	and a
	ret z
	ld a, [wPartyCount]
	and a
	ret z
	call .levels
	ld a, [wPartyCount]
	ld b, a
	ld hl, .statuses
	ld a, $18
	call RenderMenuFieldsVWF
	ld a, [wPartyMenuActionText]
	and $f
	cp PARTYMENUACTION_TEACH_TMHM
	jr z, .compatibility
	cp PARTYMENUACTION_EVO_STONE
	jr z, .compatibility
	cp PARTYMENUACTION_GIVE_MON
	jr z, .compatibility
	cp PARTYMENUACTION_GIVE_MON_FEMALE
	ret nz
.compatibility
	ld a, [wPartyCount]
	ld b, a
	ld hl, .compatibility_fields
	ld a, $2a
	jp RenderMenuFieldsVWF

.levels
	ld b, a
	ldh a, [rSVBK]
	push af
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	hlcoord 8, 2
	ld de, wOverworldVWFText
.level_loop
	ld a, [hl]
	cp "0"
	jr nc, .three_digits
	inc hl
	ld c, 2
	jr .level_field
.three_digits
	ld c, 3
.level_field
	ld a, l
	ld [de], a
	inc de
	ld a, h
	ld [de], a
	inc de
	ld a, c
	ld [de], a
	inc de
	ld a, c
	cp 2
	jr nz, .next_level
	dec hl
.next_level
	push bc
	ld bc, 2 * SCREEN_WIDTH
	add hl, bc
	pop bc
	dec b
	jr nz, .level_loop
	xor a
	ld [de], a
	inc de
	ld [de], a
	pop af
	ldh [rSVBK], a
	ld hl, wOverworldVWFText
	ld b, 0
	ld a, $5a
	jp RenderMenuFieldsVWF

.statuses
	for y, 2, 14, 2
		dw wTilemap + y * SCREEN_WIDTH + 5
		db 3
	endr
	dw 0
.compatibility_fields
	for y, 2, 14, 2
		dw wTilemap + y * SCREEN_WIDTH + 12
		db 8
	endr
	dw 0

ClearPartyMenuPromptVWFAttributes::
	ldh a, [hCGB]
	and a
	ret z
	hlcoord 1, 15, wAttrmap
	ld b, 2
.row
	ld c, TEXTBOX_INNERW
.column
	res 3, [hl]
	inc hl
	dec c
	jr nz, .column
	inc hl
	inc hl
	dec b
	jr nz, .row
	ret

RenderMonSubmenuVWF::
; Reserve $e6-$ff and $6c-$7f, beyond the party list's bank-1 tiles.
	assert $80 + PARTY_LENGTH * (10 + 7) == $e6
	ld a, [wMonSubmenuCount]
	ld b, 11
	jr RenderPartyActionMenuVWF

RenderPartyItemMailMenuVWF::
	ld a, [wMenuDataItems]
	ld b, 5

RenderPartyActionMenuVWF:
	push af
	ldh a, [hCGB]
	and a
	jr nz, .cgb
	pop af
	ret
.cgb
	pop af
	and a
	ret z
	push af
	push bc
	call MenuBoxCoord2Tile
	ld bc, 2 * SCREEN_WIDTH + 2
	add hl, bc
	pop bc
	ldh a, [rSVBK]
	push af
	ld a, BANK(wOverworldVWFTiles)
	ldh [rSVBK], a
	ld a, l
	ld [wOverworldVWFRamAddress], a
	ld a, h
	ld [wOverworldVWFRamAddress + 1], a
	ld a, b
	ld [wOverworldVWFNumberBytes + 2], a
	ld a, $e6
	ld [wOverworldVWFNumberFlags], a
	ld a, $6c
	ld [wOverworldVWFNumberBytes], a
	pop af
	ldh [rSVBK], a
	pop af
	ld b, a
.loop
	push bc
	ldh a, [rSVBK]
	push af
	ld a, BANK(wOverworldVWFTiles)
	ldh [rSVBK], a
	ld hl, wOverworldVWFTiles
	ld bc, 12 tiles
	xor a
	call ByteFill
	ld a, [wOverworldVWFRamAddress]
	ld e, a
	ld a, [wOverworldVWFRamAddress + 1]
	ld d, a
	ld hl, wOverworldVWFTiles
	ld a, [wOverworldVWFNumberBytes + 2]
	ld b, a
	call TryMenuDescriptionVWF.compose_row
	jp c, .next
	ld a, c
	add 7
	srl a
	srl a
	srl a
	and a
	jr nz, .got_size
	inc a
.got_size
	ld [wOverworldVWFNumberBytes + 1], a
	ld c, a
	ld a, [wOverworldVWFNumberFlags]
	and a
	jr z, .try_low_tiles
	add c
	jr nc, .use_high_tiles
	and a
	jr nz, .try_low_tiles
.use_high_tiles
	ld [wOverworldVWFNumberFlags], a
	ld a, [wOverworldVWFNumberFlags]
	sub c
	jr .tile_ready
.try_low_tiles
	ld a, [wOverworldVWFNumberBytes]
	add c
	cp $81
	jr nc, .next
	ld [wOverworldVWFNumberBytes], a
	sub c
.tile_ready
	ld [wOverworldVWFFarDepth], a
	cp $80
	jr c, .low_tile
	sub $80
	ld bc, vTiles4
	jr .tile_address
.low_tile
	ld bc, vTiles5
.tile_address
	ld l, a
	ld h, 0
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, bc
	ldh a, [rVBK]
	push af
	ld a, 1
	ldh [rVBK], a
	ld de, wOverworldVWFTiles
	ld a, [wOverworldVWFNumberBytes + 1]
	ld c, a
	ld b, BANK(RenderMonSubmenuVWF)
	call SafeHDMATransfer
	pop af
	ldh [rVBK], a
	ld a, [wOverworldVWFRamAddress]
	ld l, a
	ld a, [wOverworldVWFRamAddress + 1]
	ld h, a
	push hl
	ld a, [wOverworldVWFFarDepth]
	ld c, a
	ld a, [wOverworldVWFNumberBytes + 1]
	ld b, a
.tiles
	ld a, c
	ld [hli], a
	inc c
	dec b
	jr nz, .tiles
	ld a, [wOverworldVWFNumberBytes + 1]
	ld b, a
	ld a, [wOverworldVWFNumberBytes + 2]
	sub b
	ld b, a
	jr z, .tail_done
	ld a, " "
.clear_tail
	ld [hli], a
	dec b
	jr nz, .clear_tail
.tail_done
	pop hl
	ld de, wAttrmap - wTilemap
	add hl, de
	ld a, [wOverworldVWFNumberBytes + 1]
	ld b, a
.attrs
	set 3, [hl]
	inc hl
	dec b
	jr nz, .attrs
.next
	ld hl, wOverworldVWFRamAddress
	ld a, [hl]
	add 2 * SCREEN_WIDTH
	ld [hli], a
	jr nc, .no_carry
	inc [hl]
.no_carry
	pop af
	ldh [rSVBK], a
	pop bc
	dec b
	jp nz, .loop
	jp CGBOnly_CopyTilemapAtOnce

RenderPartyMenuLabelsVWF::
	ldh a, [hCGB]
	and a
	ret z
	ld a, [wPartyCount]
	ld d, a
	ldh a, [rSVBK]
	push af
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	hlcoord 1, 1
	ld bc, 2 * SCREEN_WIDTH
	ld a, d
	call AddNTimes
	ld de, wOverworldVWFText
	ld a, l
	ld [de], a
	inc de
	ld a, h
	ld [de], a
	inc de
	ld a, 6
	ld [de], a
	inc de
	hlcoord 1, 16
	ld a, l
	ld [de], a
	inc de
	ld a, h
	ld [de], a
	inc de
	ld a, TEXTBOX_INNERW
	ld [de], a
	inc de
	xor a
	ld [de], a
	inc de
	ld [de], a
	pop af
	ldh [rSVBK], a
	ld hl, wOverworldVWFText
	ld b, 0
	xor a
	jp RenderMenuFieldsVWF

RenderMenuFieldsVWF:
	ld c, a
	ldh a, [hCGB]
	and a
	ret z
	ldh a, [rSVBK]
	push af
	ld a, BANK(wOverworldVWFTiles)
	ldh [rSVBK], a
	ldh a, [rVBK]
	push af
	ld a, 1
	ldh [rVBK], a
	ld a, l
	ld [wOverworldVWFRamAddress], a
	ld a, h
	ld [wOverworldVWFRamAddress + 1], a
	ld a, c
	ld [wOverworldVWFDotsCount], a
	ld a, b
	ld [wOverworldVWFNumberFlags], a
.next
	ld a, [wOverworldVWFRamAddress]
	ld l, a
	ld a, [wOverworldVWFRamAddress + 1]
	ld h, a
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	or e
	jr z, .done
	ld a, [hli]
	ld [wOverworldVWFFarDepth], a
	ld a, l
	ld [wOverworldVWFRamAddress], a
	ld a, h
	ld [wOverworldVWFRamAddress + 1], a
	call .field
	ld a, [wOverworldVWFFarDepth]
	ld b, a
	ld a, [wOverworldVWFDotsCount]
	add b
	ld [wOverworldVWFDotsCount], a
	ld a, [wOverworldVWFNumberFlags]
	and a
	jr z, .next
	dec a
	ld [wOverworldVWFNumberFlags], a
	jr z, .done
	jr .next
.done
	pop af
	ldh [rVBK], a
	pop af
	ldh [rSVBK], a
	jp CGBOnly_CopyTilemapAtOnce

.field
	push de
	ld hl, wOverworldVWFTiles
	ld bc, (TEXTBOX_INNERW + 1) tiles
	xor a
	call ByteFill
	pop de
	push de
	ld hl, wOverworldVWFTiles
	ld a, [wOverworldVWFFarDepth]
	ld b, a
	call TryMenuDescriptionVWF.compose_row
	jr c, .failed
	ld a, [wOverworldVWFDotsCount]
	cp $80
	jr c, .low_tiles
	sub $80
	ld bc, vTiles4
	jr .tile_address
.low_tiles
	ld bc, vTiles5
.tile_address
	ld l, a
	ld h, 0
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, bc
	ld de, wOverworldVWFTiles
	ld a, [wOverworldVWFFarDepth]
	ld c, a
	ld b, BANK(RenderMenuFieldsVWF)
	call SafeHDMATransfer
	pop hl
	push hl
	ld a, [wOverworldVWFDotsCount]
	ld b, a
	ld a, [wOverworldVWFFarDepth]
	ld c, a
.tiles
	ld a, b
	ld [hli], a
	inc b
	dec c
	jr nz, .tiles
	pop hl
	ld de, wAttrmap - wTilemap
	add hl, de
	ld a, [wOverworldVWFFarDepth]
	ld b, a
.attrs
	set 3, [hl]
	inc hl
	dec b
	jr nz, .attrs
	ret
.failed
	pop de
	ret
