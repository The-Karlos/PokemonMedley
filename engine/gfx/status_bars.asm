DEF STATUS_BADGE_TILE EQU $a0
DEF NUM_STATUS_BADGES EQU 7

LoadStatusBadges::
	ldh a, [hCGB]
	and a
	ret z
	ld de, StatusBarsGFX
	ld hl, vTiles1 tile (STATUS_BADGE_TILE - $80)
	lb bc, BANK(StatusBarsGFX), NUM_STATUS_BADGES * 2
	di
	ld a, 1
	ldh [rVBK], a
	call SafeHDMATransfer
	xor a
	ldh [rVBK], a
	ei
	ret

GetStatusBadgeIndex:
; Status a -> badge b, carry if healthy. Same order as the summary screen.
	ld b, 0 ; PSN
	bit PSN, a
	jr nz, .found
	inc b ; PAR
	bit PAR, a
	jr nz, .found
	inc b ; SLP
	push af
	and SLP_MASK
	jr nz, .sleep
	pop af
	inc b ; FRZ
	bit FRZ, a
	jr nz, .found
	inc b ; BRN
	bit BRN, a
	jr nz, .found
	scf
	ret
.found
	and a
	ret
.sleep
	pop af
	and a
	ret

PlaceBattleStatusBadge::
; Status a at hl, with battle palette c.
	push hl
	call GetStatusBadgeIndex
	pop hl
	ret c
	jr PlaceStatusBadge

PlacePartyStatusBadge::
; Party status struct de (HP is two bytes later) at hl.
	push hl
	push de
	inc de
	inc de
	ld a, [de]
	ld b, a
	inc de
	ld a, [de]
	or b
	pop de
	ld b, 6 ; FNT
	jr z, .index
	ld a, [de]
	call GetStatusBadgeIndex
	jr c, .healthy
.index
	ld hl, .Palettes
	ld e, b
	ld d, 0
	add hl, de
	ld c, [hl]
	pop hl
	jr PlaceStatusBadge
.healthy
	pop hl
	ret
.Palettes:
	db 4, 2, 0, 5, 3, 0, 6

PlaceStatusBadge:
; Badge b at hl, palette c. Bank 1 avoids both pictures and the text pool.
	ldh a, [hCGB]
	and a
	jr z, .dmg
	ld a, b
	add a
	add STATUS_BADGE_TILE
	ld [hli], a
	inc a
	ld [hld], a
	ld de, wAttrmap - wTilemap
	add hl, de
	ld a, c
	or VRAM_BANK_1
	ld [hli], a
	ld [hl], a
	ld a, 3
	ld [wAttrSyncPending], a
	ret
.dmg
	push hl
	ld hl, .Strings
	ld e, b
	ld d, 0
	add hl, de
	add hl, de
	ld a, [hli]
	ld d, [hl]
	ld e, a
	pop hl
	ld a, BANK(PsnString)
	jp FarPlaceString
.Strings:
	dw PsnString, ParString, SlpString, FrzString, BrnString, FntString, FntString

RefreshBattleStatusBadgePals::
	ldh a, [hCGB]
	and a
	ret z
	call ApplyBattleStatusBadges
	ld hl, wBGPals1 palette 5
	ld de, wBGPals2 palette 5
	ld bc, 2 palettes
	ld a, BANK(wBGPals1)
	call FarCopyWRAM
	ld a, TRUE
	ldh [hCGBPalUpdate], a
	ret

ApplyBattleStatusBadges::
	ld a, [wEnemyMonStatus]
	hlcoord 3, 1, wAttrmap
	ld c, 5
	call .palette
	ld a, [wBattleMonStatus]
	hlcoord 11, 8, wAttrmap
	ld c, 6
.palette
	push hl
	call GetStatusBadgeIndex
	pop hl
	ret c
; Trainer/party HUDs use these rows too; only colour actual badge tiles.
	ld de, wTilemap - wAttrmap
	push hl
	add hl, de
	ld a, [hl]
	cp STATUS_BADGE_TILE
	jr c, .skip
	cp STATUS_BADGE_TILE + NUM_STATUS_BADGES * 2
	jr nc, .skip
	pop hl
	ld a, c
	or VRAM_BANK_1
	ld [hli], a
	ld [hl], a
	newfarjp SetSummaryStatusPal
.skip
	pop hl
	ret

SetPartyStatusBadgePals::
	lb bc, 2, 0 ; sleep
	farcall SetSummaryStatusPal
	lb bc, 1, 2 ; paralysis shares the yellow HP palette
	farcall SetSummaryStatusPal
	lb bc, 4, 3 ; burn shares the red HP palette
	farcall SetSummaryStatusPal
	lb bc, 0, 4 ; poison
	farcall SetSummaryStatusPal
	lb bc, 3, 5 ; freeze
	farcall SetSummaryStatusPal
	lb bc, 6, 6 ; fainted
	farcall SetSummaryStatusPal
	ret
