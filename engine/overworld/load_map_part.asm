_LoadOverworldTilemap::
; From the metatile-based 24x20 map in wSurroundingTiles,
; load the corresponding 20x18 tiles to wTilemap.
; The visible tilemap is also rebuilt before each scrolling update.
	ld hl, wSurroundingTiles
	decoord 0, 0
	call .copy
	ld hl, wSurroundingAttributes
	decoord 0, 0, wAttrmap
.copy
	ld a, [wPlayerMetatileY]
	and a
	jr z, .top_row
	ld bc, SURROUNDING_WIDTH * 2
	add hl, bc

.top_row
	ld a, [wPlayerMetatileX]
	and a
	jr z, .left_column
	inc hl
	inc hl

.left_column
	ldh a, [rSVBK]
	push af
	ld a, BANK("Surrounding Data")
	ldh [rSVBK], a
	ld b, SCREEN_HEIGHT
.loop
rept SCREEN_WIDTH
	ld a, [hli]
	ld [de], a
	inc de
endr
	ld a, l
	add METATILE_WIDTH
	ld l, a
	jr nc, .carry
	inc h

.carry
	dec b
	jr nz, .loop
	pop af
	ldh [rSVBK], a
	ld c, 0
	ret
