; Proportional text for PlaceString and PrintNum.
;
; Text written into wTilemap is composed with the font5 widths into tiles of a
; pool: tiles $80-$df of VRAM bank 0, which hold no fixed font. Each tilemap
; cell that holds text gets its own pool tile. Spaces use the fixed blank tile
; and the frame pieces keep their own tiles, so those pool slots are reserved.
; Text that is not in wTilemap, or glyphs without a width, use fixed tiles.

DEF TEXT_POOL_MAX EQU $60 ; tiles $e0-$ff keep the fixed symbols
DEF TEXT_POOL_STAGE EQU 16
DEF TEXT_POOL_FIRST EQU $80
DEF TEXT_POOL_BLANK EQU $7f

TextPoolBegin::
; Rebuild the pool's allocation from the tilemap and reset its staging.
; Text staged but not uploaded yet would be lost, so upload it first.
	call TextPoolFlush
	ldh a, [rSVBK]
	push af
	ld a, BANK(wTextPoolStage)
	ldh [rSVBK], a
	push bc
	push hl
	push de
	call TextPoolCollect
	ld hl, wTextPoolStageSlot
	ld bc, TEXT_POOL_STAGE
	ld a, $ff
	call ByteFill
	ld hl, wTextPoolStageDirty
	ld bc, TEXT_POOL_STAGE
	xor a
	call ByteFill
	pop de
	pop hl
	pop bc
	xor a
	ld [wTextPoolPx], a
	ld [wTextPoolOpen], a
	ld [wTextPoolCell], a
	ld [wTextPoolCell + 1], a
	pop af
	ldh [rSVBK], a
	xor a
	ld [wTextPoolDirty], a
	inc a
	ld [wTextPoolEnabled], a
	ret

TextPoolEnd::
	ret

TextPoolBeginTextbox::
	jr TextPoolBegin

TextPoolBeginString::
; Explicitly reclaim unused tiles. Ordinary strings defer this until the
; allocator runs out of free slots instead of scanning two maps per string.
	push bc
	push de
	push hl
	ldh a, [rSVBK]
	push af
	ld a, BANK(wTextPoolStage)
	ldh [rSVBK], a
	call TextPoolCollect
	pop af
	ldh [rSVBK], a
	pop hl
	pop de
	pop bc
	ret

TextPoolPlaceChar::
; Place character a at tilemap cell hl using font5 spacing.
; Returns the cell where the next character goes in hl.
	push bc
	push de
	ld [wTextPoolChar], a
	push hl
	ld de, -wTilemap
	add hl, de
	ld a, h
	and a
	jr z, .in_tilemap
	dec a
	jr nz, .outside
	ld a, l
	cp LOW(wTilemapEnd - wTilemap)
	jr c, .in_tilemap
.outside
	pop hl
	ld a, [wTextPoolChar]
	ld [hli], a
	jr .done
.in_tilemap
	pop hl
	ld a, [wTextPoolEnabled]
	and a
	call z, TextPoolBegin
	ldh a, [rSVBK]
	push af
	ld a, BANK(wTextPoolStage)
	ldh [rSVBK], a
	call TextPoolPlaceInPool
	pop af
	ldh [rSVBK], a
.done
	pop de
	pop bc
	ret

TextPoolPlaceFixedChar::
; Place character a at tilemap cell hl in a single 8 pixel cell, for grids that
; the cursor moves over. The character is remembered for TextPoolReadFixedChar.
; Returns the next cell in hl.
	push bc
	push de
	ld b, a
	push hl
	ld de, -wTilemap
	add hl, de
	ld de, wTextPoolShadow
	add hl, de
	ldh a, [rSVBK]
	ld c, a
	ld a, BANK(wTextPoolShadow)
	ldh [rSVBK], a
	ld [hl], b
	ld a, 1
	ld [wTextPoolFixed], a
	ld a, c
	ldh [rSVBK], a
	pop hl
	ld a, b
	call TextPoolPlaceChar
	push hl
	ldh a, [rSVBK]
	ld c, a
	ld a, BANK(wTextPoolFixed)
	ldh [rSVBK], a
	xor a
	ld [wTextPoolFixed], a
	ld a, c
	ldh [rSVBK], a
	pop hl
	pop de
	pop bc
	ret

TextPoolReadFixedChar::
; Get the character that TextPoolPlaceFixedChar placed at tilemap cell hl.
	push bc
	push de
	ld de, -wTilemap
	add hl, de
	ld de, wTextPoolShadow
	add hl, de
	ldh a, [rSVBK]
	ld c, a
	ld a, BANK(wTextPoolShadow)
	ldh [rSVBK], a
	ld b, [hl]
	ld a, c
	ldh [rSVBK], a
	ld a, b
	pop de
	pop bc
	ret

TextPoolPlaceInPool:
	ld a, [wTextPoolCell]
	cp l
	jr nz, .fresh
	ld a, [wTextPoolCell + 1]
	cp h
	jr z, .continue
.fresh
	xor a
	ld [wTextPoolPx], a
	ld [wTextPoolOpen], a
.continue
	ld a, [wTextPoolChar]
	cp FIRST_VWF_CHAR
	jp c, .raw
	sub FIRST_VWF_CHAR
	ld e, a
	ld d, 0
	push hl
	ld hl, Font5VWFWidths
	add hl, de
	ld a, [hl]
	ld [wTextPoolWidth], a
	ld h, d
	ld l, e
	add hl, hl
	add hl, hl
	add hl, hl
	ld de, Font5VWFCharacterGFX
	add hl, de
	ld a, l
	ld [wTextPoolGlyph], a
	ld a, h
	ld [wTextPoolGlyph + 1], a
	pop hl
	ld a, [wTextPoolWidth]
	cp 2
	jp c, .raw
	ld a, [wTextPoolFixed]
	and a
	jr z, .proportional
	ld a, 8
	ld [wTextPoolWidth], a
	xor a
	ld [wTextPoolPx], a
	ld [wTextPoolOpen], a
.proportional
	ld a, [wTextPoolChar]
	cp " "
	jp z, .space

	ld a, l
	ld [wTextPoolCell], a
	ld a, h
	ld [wTextPoolCell + 1], a

	ld a, [wTextPoolOpen]
	xor 1
	ld c, a ; clear the tile unless this cell already holds text
	call TextPoolAcquire
	jp c, .full
	push de
	ld h, d
	ld l, e
	ld de, wTextPoolScratch
	ld bc, 1 tiles
	call CopyBytes
	ld hl, wTextPoolScratch + 1 tiles
	ld bc, 1 tiles
	xor a
	call ByteFill

	ld hl, wTextPoolScratch
	ld a, [wTextPoolGlyph]
	ld e, a
	ld a, [wTextPoolGlyph + 1]
	ld d, a
	ld a, [wTextPoolWidth]
	ld b, a
	ld a, [wTextPoolPx]
	ld c, a
	call .compose
	ld a, c
	ld [wTextPoolPx], a

	pop de
	ld hl, wTextPoolScratch
	ld bc, 1 tiles
	call CopyBytes

	ld a, [wTextPoolPx]
	cp 9
	jr c, .no_spill
	ld a, [wTextPoolCell]
	ld l, a
	ld a, [wTextPoolCell + 1]
	ld h, a
	inc hl
	ld c, 1
	call TextPoolAcquire
	jr c, .no_spill
	ld hl, wTextPoolScratch + 1 tiles
	ld bc, 1 tiles
	call CopyBytes
.no_spill
	ld a, [wTextPoolCell]
	ld l, a
	ld a, [wTextPoolCell + 1]
	ld h, a
	ld a, [wTextPoolPx]
.wrap
	cp 8
	jr c, .store
	sub 8
	inc hl
	jr .wrap
.store
	ld [wTextPoolPx], a
	and a
	jr z, .closed
	ld a, 1
.closed
	ld [wTextPoolOpen], a
	jr .finish

.space
; A space only advances the pixel position. A cell it completes without any
; text in it shares the blank pool tile instead of using a tile of its own.
	ld a, l
	ld [wTextPoolCell], a
	ld a, h
	ld [wTextPoolCell + 1], a
	ld a, [wTextPoolWidth]
	ld b, a
	ld a, [wTextPoolPx]
	add b
	ld c, a
	cp 8
	jr c, .space_store
	ld a, [wTextPoolOpen]
	and a
	jr nz, .space_advance
	ld a, TEXT_POOL_BLANK
	call TextPoolSetTile
.space_advance
	ld a, c
	sub 8
	ld c, a
	inc hl
	xor a
	ld [wTextPoolOpen], a
.space_store
	ld a, c
	ld [wTextPoolPx], a
	jp .finish

.full
; Out of pool tiles; leave a blank instead of a wrong tile.
	ld a, " "
	ld [wTextPoolChar], a
	ld a, [wTextPoolCell]
	ld l, a
	ld a, [wTextPoolCell + 1]
	ld h, a
	jp .raw

.raw
; Fixed-width tile; finish a partly filled cell first.
	ld a, [wTextPoolPx]
	and a
	jr z, .raw_place
	inc hl
	xor a
	ld [wTextPoolPx], a
	ld [wTextPoolOpen], a
.raw_place
	ld a, [wTextPoolChar]
	call TextPoolSetTile
	inc hl
.finish
	ld a, l
	ld [wTextPoolCell], a
	ld a, h
	ld [wTextPoolCell + 1], a
	ret

.compose
	push bc
	push de
	jp VWFComposeGlyph

TextPoolSetTile:
; Put tile a in tilemap cell hl, from VRAM bank 0. Preserves hl.
	ld [hl], a
	push hl
	ld de, wAttrmap - wTilemap
	add hl, de
	bit OAM_TILE_BANK, [hl]
	jr z, .done
	res OAM_TILE_BANK, [hl]
	ld a, 3
	ld [wAttrSyncPending], a
.done
	pop hl
	ret

TextPoolAcquire:
; Get the pool tile for the tilemap cell hl. If c is zero, the cell already
; holds a pool tile of this string; otherwise a free one is allocated and
; cleared. Returns the tile buffer in de, or carry if the pool is full.
	push bc
	ld a, l
	ld [wTextPoolAcquireCell], a
	ld a, h
	ld [wTextPoolAcquireCell + 1], a
	ld a, c
	and a
	jr nz, .allocate
	ld a, [hl]
	sub TEXT_POOL_FIRST
	cp TEXT_POOL_MAX
	jr nc, .allocate
	ld [wTextPoolSlot], a
	jr .got_slot

.allocate
; A cell that already holds a pool tile (the same text printed again) keeps
; it, so the tile is not uploaded again when its content is unchanged.
	push hl
	ld de, wAttrmap - wTilemap
	add hl, de
	bit OAM_TILE_BANK, [hl]
	pop hl
	jr nz, .new_slot
	ld a, [hl]
	sub TEXT_POOL_FIRST
	jr c, .new_slot
	cp TEXT_POOL_MAX
	jr nc, .new_slot
	cp "┌" - TEXT_POOL_FIRST
	jr c, .reuse
	cp "┘" - TEXT_POOL_FIRST + 1
	jr c, .new_slot
.reuse
	ld [wTextPoolSlot], a
	ld e, a
	ld d, 0
	ld hl, wTextPoolUsed
	add hl, de
	ld [hl], 1
	ld c, 1
	jr .got_slot

.new_slot
	call TextPoolFindFree
	jr nc, .allocated
	call TextPoolCollect
	call TextPoolFindFree
	jr nc, .allocated
; Retire old visible references before giving up on a full pool.
	ldh a, [hCGB]
	and a
	jr z, .recollect
	ldh a, [rLCDC]
	bit rLCDC_ENABLE, a
	jr z, .recollect
	call TextPoolFlush
	call CGBOnly_CopyTilemapAtOnce
.recollect
	call TextPoolCollect
	call TextPoolFindFree
	jr nc, .allocated
	pop bc
	scf
	ret

.allocated
	ld [wTextPoolSlot], a
	ld c, 1
	add TEXT_POOL_FIRST
	ld hl, wTextPoolAcquireCell
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld h, d
	ld l, e
	call TextPoolSetTile

.got_slot
	ld a, TRUE
	ld [wTextPoolDirty], a
	call TextPoolStage
	or c
	jr z, .done
	push de
	ld bc, 1 tiles
	xor a
	call ByteFill
	pop de
.done
	ld a, [wTextPoolAcquireCell]
	ld l, a
	ld a, [wTextPoolAcquireCell + 1]
	ld h, a
	pop bc
	and a
	ret

TextPoolStage:
; Get the staging buffer for wTextPoolSlot in de, and a = 1 if the buffer is
; new (its contents are not known). Preserves c.
	push bc
	ld a, [wTextPoolSlot]
	ld d, a
	ld hl, wTextPoolStageSlot
	ld c, 0
.find
	ld a, [hl]
	cp d
	jr z, .have
	inc hl
	inc c
	ld a, c
	cp TEXT_POOL_STAGE
	jr nz, .find
.pick
	ld hl, wTextPoolStageSlot
	ld c, 0
.empty
	ld a, [hl]
	inc a
	jr z, .take
	inc hl
	inc c
	ld a, c
	cp TEXT_POOL_STAGE
	jr nz, .empty
	ld hl, wTextPoolStageDirty
	ld c, 0
.clean
	ld a, [wTextPoolStageLast]
	cp c
	jr z, .next_clean
	ld a, [hl]
	and a
	jr z, .take
.next_clean
	inc hl
	inc c
	ld a, c
	cp TEXT_POOL_STAGE
	jr nz, .clean
	call TextPoolFlush
	ld a, TRUE
	ld [wTextPoolDirty], a
	jr .pick
.take
	ld b, 0
	ld hl, wTextPoolStageSlot
	add hl, bc
	ld [hl], d
	ld e, 1
	jr .got
.have
	ld e, 0
.got
	ld b, 0
	ld a, c
	ld [wTextPoolStageLast], a
	ld hl, wTextPoolStageDirty
	add hl, bc
	ld [hl], 1
	ld a, e
	push af
	ld h, b
	ld l, c
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	ld de, wTextPoolStage
	add hl, de
	ld d, h
	ld e, l
	pop af
	pop bc
	ret

TextPoolFindFree:
; Mark and return a free slot in a, or carry if there is none. Slots are taken
; round-robin so that a tile freed by a screen that is still displayed is not
; overwritten right away.
	push de
	ld a, [wTextPoolNext]
	ld c, a
	ld b, TEXT_POOL_MAX
.loop
	ld a, c
	cp TEXT_POOL_MAX
	jr c, .in_range
	ld c, 0
.in_range
	ld hl, wTextPoolUsed
	ld e, c
	ld d, 0
	add hl, de
	ld a, [hl]
	and a
	jr z, .found
	inc c
	dec b
	jr nz, .loop
	pop de
	scf
	ret
.found
	ld [hl], 1
	ld a, c
	inc c
	push af
	ld a, c
	ld [wTextPoolNext], a
	pop af
	pop de
	and a
	ret

TextPoolCollect:
; Free every slot that no tilemap cell uses. The frame tiles stay reserved.
	ld hl, wTextPoolUsed
	ld bc, TEXT_POOL_MAX
	xor a
	call ByteFill
	ld hl, wTextPoolUsed + "┌" - TEXT_POOL_FIRST
	ld bc, "┘" - "┌" + 1
	ld a, 1
	call ByteFill
	ld hl, wAttrmap
	ld de, wTilemap
	ld bc, wTilemapEnd - wTilemap
.loop
	bit OAM_TILE_BANK, [hl]
	jr nz, .next
	ld a, [de]
	sub TEXT_POOL_FIRST
	jr c, .next
	cp TEXT_POOL_MAX
	jr nc, .next
	push hl
	push bc
	ld c, a
	ld b, 0
	ld hl, wTextPoolUsed
	add hl, bc
	ld [hl], 1
	pop bc
	pop hl
.next
	inc hl
	inc de
	dec bc
	ld a, b
	or c
	jr nz, .loop
	jp TextPoolCollectVisible

TextPoolCollectVisible:
; A cleared WRAM cell may still be on screen until the next map upload.
; Keep its glyph allocated so new text cannot overwrite that visible tile.
	ldh a, [hCGB]
	and a
	ret z
	ldh a, [rLCDC]
	bit rLCDC_ENABLE, a
	ret z
	ldh a, [rVBK]
	push af
	ldh a, [hBGMapAddress]
	ld e, a
	ldh a, [hBGMapAddress + 1]
	ld d, a
	ld b, SCREEN_HEIGHT
.row
	ld c, SCREEN_WIDTH
.cell
	di
	ldh a, [rSTAT]
	and rSTAT_MODE_MASK
	cp rSTAT_MODE_3
	jr z, .retry
	ld a, 1
	ldh [rVBK], a
	ld a, [de]
	ld h, a
	xor a
	ldh [rVBK], a
	ld a, [de]
	ld l, a
	ldh a, [rSTAT]
	and rSTAT_MODE_MASK
	cp rSTAT_MODE_3
	jr z, .retry
	ei
	bit OAM_TILE_BANK, h
	jr nz, .next
	ld a, l
	sub TEXT_POOL_FIRST
	jr c, .next
	cp TEXT_POOL_MAX
	jr nc, .next
	push bc
	ld c, a
	ld b, 0
	ld hl, wTextPoolUsed
	add hl, bc
	ld [hl], 1
	pop bc
.next
	inc de
	dec c
	jr nz, .cell
	ld a, BG_MAP_WIDTH - SCREEN_WIDTH
	add e
	ld e, a
	jr nc, .next_row
	inc d
.next_row
	dec b
	jr nz, .row
	pop af
	di
	ldh [rVBK], a
	ei
	ret
.retry
	xor a
	ldh [rVBK], a
	ei
	jr .cell

TextPoolSaveScreen::
; One overlay at a time: keep its underlying text in bank 1 tiles $00-$5f.
; Unlike reserving pool slots, this leaves room for a full party and its menu.
	ldh a, [hCGB]
	and a
	ret z
	call TextPoolFlush
	ldh a, [rSVBK]
	push af
	ld a, BANK(wTextPoolScreenBackup)
	ldh [rSVBK], a
	xor a
	ldh [rVBK], a
	ld hl, wTextPoolScreenBackup
	ld de, vTiles1
	ld bc, TEXT_POOL_MAX tiles
.read
	ldh a, [rSTAT]
	and rSTAT_MODE_MASK
	cp rSTAT_MODE_3
	jr z, .read
	ld a, [de]
	ld [hl], a
	ldh a, [rSTAT]
	and rSTAT_MODE_MASK
	cp rSTAT_MODE_3
	jr z, .read
	inc hl
	inc de
	dec bc
	ld a, b
	or c
	jr nz, .read
	ld hl, vTiles2
	di
	ld a, 1
	ldh [rVBK], a
	call TextPoolUploadScreenBackup
	ld c, 0 ; freeze
	call TextPoolRemapScreen
	ld a, BANK(wTextPoolScreenAttrs)
	ldh [rSVBK], a
	ld hl, wAttrmap
	ld de, wTextPoolScreenAttrs
	ld bc, SCREEN_WIDTH * SCREEN_HEIGHT
	call CopyBytes
	pop af
	ldh [rSVBK], a
	jp CGBOnly_CopyTilemapAtOnce

TextPoolFreezePage::
; Keep the displayed page frozen, but rebuild the logical page in bank 0.
; Uses the same single backup as TextPoolSaveScreen; do not nest overlays.
	ldh a, [hCGB]
	and a
	ret z
	call TextPoolSaveScreen
	ld c, 1
	jp TextPoolRemapScreen

TextPoolRestoreScreen::
; First reveal the intact frozen tilemap, then restore the working pool.
	ldh a, [hCGB]
	and a
	ret z
	xor a
	ldh [hBGMapMode], a
	ldh a, [rSVBK]
	push af
	ld a, BANK(wTextPoolScreenAttrs)
	ldh [rSVBK], a
	ld hl, wTextPoolScreenAttrs
	ld de, wAttrmap
	ld bc, SCREEN_WIDTH * SCREEN_HEIGHT
	call CopyBytes
	call CGBOnly_CopyTilemapAtOnce
	ld a, BANK(wTextPoolScreenBackup)
	ldh [rSVBK], a
	ld hl, vTiles1
	di
	xor a
	ldh [rVBK], a
	call TextPoolUploadScreenBackup
	ld c, 1 ; thaw
	call TextPoolRemapScreen
	pop af
	ldh [rSVBK], a
	jp CGBOnly_CopyTilemapAtOnce

TextPoolUploadScreenBackup:
	ld de, wTextPoolScreenBackup
	lb bc, BANK(wTextPoolScreenBackup), TEXT_POOL_MAX
	call SafeHDMATransfer
	xor a
	ldh [rVBK], a
	ei
	ret

TextPoolRemapScreen:
	xor a
	ldh [hBGMapMode], a
	ld hl, wTilemap
	ld de, wAttrmap
	ld b, SCREEN_HEIGHT
.row
	push bc
	ld b, SCREEN_WIDTH
.cell
	ld a, [de]
	and VRAM_BANK_1
	jr nz, .bank1
	ld a, c
	and a
	jr nz, .next
	ld a, [hl]
	sub TEXT_POOL_FIRST
	jr c, .next
	cp TEXT_POOL_MAX
	jr nc, .next
	cp "┌" - TEXT_POOL_FIRST
	jr c, .freeze
	cp "┘" - TEXT_POOL_FIRST + 1
	jr c, .next
.freeze
	ld [hl], a
	ld a, [de]
	or VRAM_BANK_1
	jr .attr
.bank1
	ld a, c
	and a
	jr z, .next
	ld a, [hl]
	cp TEXT_POOL_MAX
	jr nc, .next
	add TEXT_POOL_FIRST
	ld [hl], a
	ld a, [de]
	and ~VRAM_BANK_1
.attr
	ld [de], a
.next
	inc hl
	inc de
	dec b
	jr nz, .cell
	pop bc
	dec b
	jr nz, .row
	ret

TextPoolClearBoxAttributes::
; The fixed blank is in bank 0, even when the cleared cells held badges or
; frozen text in bank 1. Leave the caller's palette and registers alone.
	push af
	push bc
	push de
	push hl
	ld de, -wTilemap
	add hl, de
	jr nc, .done
	ld de, wTilemapEnd - wTilemap
	ld a, h
	cp d
	jr c, .inside
	jr nz, .done
	ld a, l
	cp e
	jr nc, .done
.inside
	ld de, wAttrmap
	add hl, de
.row
	push hl
	push bc
.cell
	bit OAM_TILE_BANK, [hl]
	jr z, .next
	res OAM_TILE_BANK, [hl]
	ld a, 3
	ld [wAttrSyncPending], a
.next
	inc hl
	dec c
	jr nz, .cell
	pop bc
	pop hl
	ld de, SCREEN_WIDTH
	add hl, de
	dec b
	jr nz, .row
.done
	pop hl
	pop de
	pop bc
	pop af
	ret

TextPoolTileMatches:
; Compare the tile buffer at de with the VRAM tile at hl. Returns z if equal.
	ld b, LEN_2BPP_TILE
.byte
	ldh a, [rSTAT]
	and rSTAT_MODE_MASK
	cp rSTAT_MODE_3
	jr z, .byte
	ld c, [hl]
	ldh a, [rSTAT]
	and rSTAT_MODE_MASK
	cp rSTAT_MODE_3
	jr z, .byte ; the read may have hit locked VRAM, so read again
	ld a, [de]
	cp c
	ret nz
	inc de
	inc hl
	dec b
	jr nz, .byte
	xor a
	ret

TextPoolFlush::
; Upload the modified pool tiles to VRAM bank 0.
	ld a, [wTextPoolDirty]
	and a
	ret z
	push bc
	push de
	push hl
	ldh a, [rSVBK]
	push af
	ld a, BANK(wTextPoolStage)
	ldh [rSVBK], a
	ldh a, [rVBK]
	push af
	ld c, 0
.loop
	ld b, 0
	ld hl, wTextPoolStageDirty
	add hl, bc
	ld a, [hl]
	and a
	jr z, .next
	xor a
	ld [hl], a
	ld hl, wTextPoolStageSlot
	add hl, bc
	ld a, [hl]
	cp TEXT_POOL_MAX
	jr nc, .next
	ld l, a
	ld h, 0
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	ld de, vTiles1
	add hl, de
	push hl
	ld h, b
	ld l, c
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	ld de, wTextPoolStage
	add hl, de
	ld d, h
	ld e, l
	pop hl
	push bc
	di ; a vblank would reset the VRAM bank before the transfer
	xor a
	ldh [rVBK], a
	push de
	push hl
	call TextPoolTileMatches
	pop hl
	pop de
	jr z, .unchanged
	ld c, 1
	ld b, BANK(TextPoolFlush)
	call SafeHDMATransfer
.unchanged
	ei
	pop bc
.next
	inc c
	ld a, c
	cp TEXT_POOL_STAGE
	jr nz, .loop

	pop af
	di
	ldh [rVBK], a
	ei
	pop af
	ldh [rSVBK], a
	xor a
	ld [wTextPoolDirty], a
	pop hl
	pop de
	pop bc
	ret

TextPoolPrintNum::
; Same interface as _PrintNum. The number is rendered with _PrintNum into a
; buffer, then composed with font5 widths. Right-aligned numbers stay
; right-aligned to the pixel.
	push bc
	call .print
	pop bc
	ret

.print
	push hl
	push de
	ld de, -wTilemap
	add hl, de
	ld a, h
	and a
	jr z, .in_tilemap
	dec a
	jr nz, .outside
	ld a, l
	cp LOW(wTilemapEnd - wTilemap)
	jr c, .in_tilemap
.outside
	pop de
	pop hl
	newfarjp _PrintNum

.in_tilemap
	pop de
	pop hl
	ld a, [hl]
	push af
; The number may be in the current WRAMX bank while the pool's variables are
; in bank 5, so print into the tilemap first and copy the result afterwards.
; _PrintNum leaves leading blanks untouched, so clear the field first.
	push hl
	push bc
	bit PRINTNUM_LEFTALIGN_F, b
	jr nz, .filled
	ld a, " "
.fill
	ld [hli], a
	dec c
	jr nz, .fill
.filled
	pop bc
	pop hl
	push hl
	push bc
	newfarcall _PrintNum
	pop bc
	pop de
	ld a, l
	sub e
	ld c, a
	ldh a, [rSVBK]
	push af
	ld a, BANK(wTextPoolStage)
	ldh [rSVBK], a
	ld a, c
	ld [wTextPoolNumLength], a
	ld a, b
	ld [wTextPoolNumFlags], a
	ld a, e
	ld [wTextPoolNumStart], a
	ld a, d
	ld [wTextPoolNumStart + 1], a
	ld h, d
	ld l, e
	ld de, wTextPoolNumBuffer
	ld b, c
	inc b
	jr .copy_start
.copy
	ld a, [hli]
	ld [de], a
	inc de
.copy_start
	dec b
	jr nz, .copy
; Remove the fixed digits used for conversion, but retain a preceding partial
; text tile if the proportional number continues in that same cell.
	pop bc ; saved WRAM bank
	pop af ; original first tile
	push bc
	ld hl, wTextPoolNumStart
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld h, d
	ld l, e
	ld [hli], a
	ld a, [wTextPoolNumLength]
	dec a
	jr z, .field_cleared
	ld b, a
.clear_field
	ld a, TEXT_POOL_BLANK
	call TextPoolSetTile
	inc hl
	dec b
	jr nz, .clear_field
.field_cleared
	call .compose
	call TextPoolFlush
	pop af
	ldh [rSVBK], a
	ret

.compose
	ld a, [wTextPoolNumLength]
	ld b, a
	ld hl, wTextPoolNumBuffer
.leading
	ld a, b
	and a
	jr z, .empty
	ld a, [hl]
	cp " "
	jr nz, .measure_start
	inc hl
	dec b
	jr .leading
.empty
	ld a, [wTextPoolNumStart]
	ld l, a
	ld a, [wTextPoolNumStart + 1]
	ld h, a
	ld a, [wTextPoolNumLength]
	ld c, a
	ld b, 0
	add hl, bc
	ret

.measure_start
	ld a, l
	ld [wTextPoolNumSrc], a
	ld a, h
	ld [wTextPoolNumSrc + 1], a
	ld a, b
	ld [wTextPoolNumRemain], a
	xor a
	ld [wTextPoolNumWidth], a
	ld d, 0
.measure
	ld a, [hli]
	cp FIRST_VWF_CHAR
	jr c, .fixed
	sub FIRST_VWF_CHAR
	push hl
	ld e, a
	ld d, 0
	ld hl, Font5VWFWidths
	add hl, de
	ld a, [hl]
	pop hl
	ld e, a
	ld a, [wTextPoolNumWidth]
	jr .accumulate
.fixed
	ld e, 8
	ld a, [wTextPoolNumWidth]
.accumulate
	add e
	ld [wTextPoolNumWidth], a
	dec b
	jr nz, .measure

; e = pixel offset of the first character inside the field
	ld e, 0
	ld a, [wTextPoolNumFlags]
	bit PRINTNUM_LEFTALIGN_F, a
	jr nz, .left_offset
	ld a, [wTextPoolNumLength]
	add a
	add a
	add a
	ld hl, wTextPoolNumWidth
	sub [hl]
	ld e, a
	jr .fresh_start
.left_offset
; A left-aligned number continues the text before it, including a trailing
; space or a partly filled cell.
	ld hl, wTextPoolNumStart
	ld a, [wTextPoolCell]
	cp [hl]
	jr nz, .fresh_start
	inc hl
	ld a, [wTextPoolCell + 1]
	cp [hl]
	jr nz, .fresh_start
	ld a, [wTextPoolPx]
	ld e, a
	jr .have_offset
.fresh_start
	xor a
	ld [wTextPoolOpen], a
.have_offset
	ld a, e
	and 7
	ld [wTextPoolPx], a
	ld a, e
	srl a
	srl a
	srl a
	inc a
	ld b, a ; cells to blank, including the one the text starts in
	ld a, [wTextPoolNumStart]
	ld l, a
	ld a, [wTextPoolNumStart + 1]
	ld h, a
	ld a, [wTextPoolOpen]
	and a
	jr z, .blank
	inc hl ; the first cell already holds text
	dec b
	jr z, .blanked
.blank
	ld a, TEXT_POOL_BLANK
	call TextPoolSetTile
	inc hl
	dec b
	jr nz, .blank
.blanked
	dec hl
	ld a, l
	ld [wTextPoolCell], a
	ld a, h
	ld [wTextPoolCell + 1], a

	ld a, [wTextPoolNumSrc]
	ld e, a
	ld a, [wTextPoolNumSrc + 1]
	ld d, a
	ld a, [wTextPoolNumRemain]
	ld b, a
.place
	ld a, [de]
	inc de
	call TextPoolPlaceChar
	dec b
	jr nz, .place

	ld a, [wTextPoolNumFlags]
	bit PRINTNUM_LEFTALIGN_F, a
	jr nz, .done ; keep Px and Open so the text after the number continues
	ld a, [wTextPoolPx]
	and a
	jr z, .aligned
	inc hl
.aligned
	xor a
	ld [wTextPoolPx], a
	ld a, [wTextPoolNumStart]
	ld l, a
	ld a, [wTextPoolNumStart + 1]
	ld h, a
	ld a, [wTextPoolNumLength]
	ld c, a
	ld b, 0
	add hl, bc
.done
	ld a, l
	ld [wTextPoolCell], a
	ld a, h
	ld [wTextPoolCell + 1], a
	ret

_GetTMHMName::
; Get TM/HM name for item wNamedObjectIndex.

	push hl
	push de
	push bc
	ld a, [wNamedObjectIndex]
	push af

; TM/HM prefix
	cp HM01
	push af
	jr c, .TM

	ld hl, .HMText
	ld bc, .HMTextEnd - .HMText
	jr .copy

.TM:
	ld hl, .TMText
	ld bc, .TMTextEnd - .TMText

.copy
	ld de, wStringBuffer1
	call CopyBytes

; TM/HM number
	push de
	ld a, [wNamedObjectIndex]
	ld c, a
	callfar GetTMHMNumber
	pop de

; HM numbers start from 51, not 1
	pop af
	ld a, c
	jr c, .not_hm
	sub NUM_TMS
.not_hm

; Divide and mod by 10 to get the top and bottom digits respectively
	ld b, "0"
.mod10
	sub 10
	jr c, .done_mod
	inc b
	jr .mod10

.done_mod
	add 10
	push af
	ld a, b
	ld [de], a
	inc de
	pop af

	ld b, "0"
	add b
	ld [de], a

; End the string
	inc de
	ld a, "@"
	ld [de], a

	pop af
	ld [wNamedObjectIndex], a
	pop bc
	pop de
	pop hl
	ret

.TMText:
	db "TM"
.TMTextEnd:
	db "@"

.HMText:
	db "HM"
.HMTextEnd:
	db "@"
