_SwitchPartyMons:
	ld a, [wSwitchMon]
	dec a
	ld [wSwitchMonFrom], a
	ld b, a
	ld a, [wMenuCursorY]
	dec a
	ld [wSwitchMonTo], a
	cp b
	jr z, .skip
	call .SwapMonAndMail
	call .SwapDisplay
	ld de, SFX_SWITCH_POKEMON
	call WaitPlaySFX
.skip
	ret

.SwapDisplay:
	hlcoord 3, 1
	ld bc, 2 * SCREEN_WIDTH
	ld a, [wSwitchMonFrom]
	call AddNTimes
	push hl
	hlcoord 3, 1
	ld a, [wSwitchMonTo]
	call AddNTimes
	ld d, h
	ld e, l
	pop hl
	ld b, 2
.row
	push bc
	push hl
	push de
	ld b, SCREEN_WIDTH - 3
	call .SwapBytes
	pop de
	pop hl
	ld bc, SCREEN_WIDTH
	add hl, bc
	ld a, e
	add c
	ld e, a
	jr nc, .next_row
	inc d
.next_row
	pop bc
	dec b
	jr nz, .row
; The two attribute rows follow the same coordinates.
	hlcoord 3, 1, wAttrmap
	ld bc, 2 * SCREEN_WIDTH
	ld a, [wSwitchMonFrom]
	call AddNTimes
	push hl
	hlcoord 3, 1, wAttrmap
	ld a, [wSwitchMonTo]
	call AddNTimes
	ld d, h
	ld e, l
	pop hl
	ld b, 2
.attr_row
	push bc
	push hl
	push de
	ld b, SCREEN_WIDTH - 3
	call .SwapBytes
	pop de
	pop hl
	ld bc, SCREEN_WIDTH
	add hl, bc
	ld a, e
	add c
	ld e, a
	jr nc, .next_attr_row
	inc d
.next_attr_row
	pop bc
	dec b
	jr nz, .attr_row
; Keep each sprite's slot index and Y coordinate, but exchange its graphics
; and animation state with the other Pokemon.
	ld hl, wSpriteAnimationStructs
	ld bc, SPRITEANIMSTRUCT_LENGTH
	ld a, [wSwitchMonFrom]
	call AddNTimes
	push hl
	ld hl, wSpriteAnimationStructs
	ld a, [wSwitchMonTo]
	call AddNTimes
	ld d, h
	ld e, l
	pop hl
	inc hl
	inc de
	ld b, SPRITEANIMSTRUCT_YCOORD - 1
	call .SwapBytes
	inc hl
	inc de
	ld b, SPRITEANIMSTRUCT_LENGTH - SPRITEANIMSTRUCT_YCOORD - 1
	call .SwapBytes
	ret

.SwapBytes:
	ld a, [de]
	ld c, a
	ld a, [hl]
	ld [de], a
	ld [hl], c
	inc hl
	inc de
	dec b
	jr nz, .SwapBytes
	ret

.SwapMonAndMail:
	push hl
	push de
	push bc
	ld bc, wPartySpecies
	ld a, [wSwitchMonTo]
	ld l, a
	ld h, 0
	add hl, bc
	ld d, h
	ld e, l
	ld a, [wSwitchMonFrom]
	ld l, a
	ld h, 0
	add hl, bc
	ld a, [hl]
	push af
	ld a, [de]
	ld [hl], a
	pop af
	ld [de], a
	ld a, [wSwitchMonTo]
	ld hl, wPartyMon1Species
	ld bc, PARTYMON_STRUCT_LENGTH
	call AddNTimes
	push hl
	ld de, wSwitchMonBuffer
	ld bc, PARTYMON_STRUCT_LENGTH
	call CopyBytes
	ld a, [wSwitchMonFrom]
	ld hl, wPartyMon1
	ld bc, PARTYMON_STRUCT_LENGTH
	call AddNTimes
	pop de
	push hl
	ld bc, PARTYMON_STRUCT_LENGTH
	call CopyBytes
	pop de
	ld hl, wSwitchMonBuffer
	ld bc, PARTYMON_STRUCT_LENGTH
	call CopyBytes
	ld a, [wSwitchMonTo]
	ld hl, wPartyMonOTs
	call SkipNames
	push hl
	call .CopyNameToSwitchMonBuffer
	ld a, [wSwitchMonFrom]
	ld hl, wPartyMonOTs
	call SkipNames
	pop de
	push hl
	call .CopyName
	pop de
	ld hl, wSwitchMonBuffer
	call .CopyName
	ld hl, wPartyMonNicknames
	ld a, [wSwitchMonTo]
	call SkipNames
	push hl
	call .CopyNameToSwitchMonBuffer
	ld hl, wPartyMonNicknames
	ld a, [wSwitchMonFrom]
	call SkipNames
	pop de
	push hl
	call .CopyName
	pop de
	ld hl, wSwitchMonBuffer
	call .CopyName
	ld hl, sPartyMail
	ld a, [wSwitchMonTo]
	ld bc, MAIL_STRUCT_LENGTH
	call AddNTimes
	push hl
	ld de, wSwitchMonBuffer
	ld bc, MAIL_STRUCT_LENGTH
	ld a, BANK(sPartyMail)
	call OpenSRAM
	call CopyBytes
	ld hl, sPartyMail
	ld a, [wSwitchMonFrom]
	ld bc, MAIL_STRUCT_LENGTH
	call AddNTimes
	pop de
	push hl
	ld bc, MAIL_STRUCT_LENGTH
	call CopyBytes
	pop de
	ld hl, wSwitchMonBuffer
	ld bc, MAIL_STRUCT_LENGTH
	call CopyBytes
	call CloseSRAM
	pop bc
	pop de
	pop hl
	ret

.CopyNameToSwitchMonBuffer:
	ld de, wSwitchMonBuffer

.CopyName:
	ld bc, NAME_LENGTH
	call CopyBytes
	ret
