PlaceNextVWFChar::
; Place character a (just read from [de]) at hl with offset in c.
; Advances de to the next character.
; Returns z if the character is the string terminator.
; The destination must include a writable tile after the last visible tile.
	inc de
	cp "@"
	ret z

	push bc
	push de

	push hl
	sub FIRST_VWF_CHAR
	jr nc, .valid
	ld a, FAILSAFE_VWF_CHAR - FIRST_VWF_CHAR
.valid
	; get VWFWidths + a
	ld e, a
	ld d, 0
	ld hl, VWFWidths
	add hl, de
	ld b, [hl] ; b = width in pixels
	; get VWFCharacterGFX + a * LEN_1BPP_TILE
	ld h, d
	ld l, e
	add hl, hl ; * 2
	add hl, hl ; * 4
	add hl, hl ; * 8
	ld de, VWFCharacterGFX
	add hl, de
	ld d, h ; de = 1bpp tile gfx
	ld e, l
	pop hl

VWFComposeGlyph:
	push hl

	push bc
	; one tile is 16 bytes, advance hl by bc>>3 tiles
	ld b, 0
	ld a, c
	and %11111000
	add a
	rl b
	ld c, a
	add hl, bc
	pop bc

	push bc
	ld a, c
	and %00000111
	ld c, a
	ld a, 8
.insert_loop
	push af
	ld a, [de]
	inc de
	push de
	ld d, a
	ld e, 0
	push bc
	inc c
.shift_loop
	dec c
	jr z, .shift_done
	srl d
	rr e
	jr .shift_loop
.shift_done
	pop bc
	inc hl
	push hl
	ld a, d
	or [hl]
	ld [hld], a
	ld [hl], a
	ld a, e
	ld de, 1 tiles + 1
	add hl, de
	or [hl]
	ld [hld], a
	ld [hl], a
	pop hl
	pop de
	pop af
	inc hl
	dec a
	jr nz, .insert_loop
	pop bc

	ld a, b
	add c
	ld c, a

	pop hl
	pop de
	pop af ; from push bc

	ld b, a
	or 1
	ret

PlaceNextFont5VWFChar::
; Same interface as PlaceNextVWFChar, using font5.
	inc de
	cp "@"
	ret z

	push bc
	push de
	push hl
	sub FIRST_VWF_CHAR
	jr nc, .valid
	ld a, FAILSAFE_VWF_CHAR - FIRST_VWF_CHAR
.valid
	ld e, a
	ld d, 0
	ld hl, Font5VWFWidths
	add hl, de
	ld b, [hl]
	ld h, d
	ld l, e
	add hl, hl
	add hl, hl
	add hl, hl
	ld de, Font5VWFCharacterGFX
	add hl, de
	ld d, h
	ld e, l
	pop hl
	jr VWFComposeGlyph

_GetNextVWFLength::
; Returns length of character a (just read from [de]) in c.
; Advances de to the next character.
	inc de
	cp "@"
	ret z

	push hl
	push de
	sub FIRST_VWF_CHAR
	jr nc, .valid
	ld a, FAILSAFE_VWF_CHAR - FIRST_VWF_CHAR
.valid
	; get VWFWidths + a
	ld e, a
	ld d, 0
	ld hl, VWFWidths
	jr VWFAddWidth

_GetNextFont5VWFLength::
	inc de
	cp "@"
	ret z

	push hl
	push de
	sub FIRST_VWF_CHAR
	jr nc, .valid
	ld a, FAILSAFE_VWF_CHAR - FIRST_VWF_CHAR
.valid
	ld e, a
	ld d, 0
	ld hl, Font5VWFWidths
VWFAddWidth:
	add hl, de
	ld a, [hl] ; b = width in pixels
	add c
	ld c, a
	pop de
	pop hl
	or 1
	ret

INCLUDE "gfx/vwf.asm"

INCLUDE "engine/gfx/overworld_vwf.asm"
INCLUDE "engine/gfx/menu_vwf.asm"
