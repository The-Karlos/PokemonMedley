PrintLetterDelay::
	; Both flags live in WRAM0, so the common "no delay" case is decided
	; here without paying for a bank switch into _PrintLetterDelay.
	ld a, [wOptions]
	bit NO_TEXT_SCROLL, a
	ret nz
	ld a, [wTextboxFlags]
	bit TEXT_DELAY_F, a
	ret z
	newfarjp _PrintLetterDelay

CopyDataUntil::
; Copy [hl .. bc) to de.

; In other words, the source data is
; from hl up to but not including bc,
; and the destination is de.

	ld a, [hli]
	ld [de], a
	inc de
	ld a, h
	cp b
	jr nz, CopyDataUntil
	ld a, l
	cp c
	jr nz, CopyDataUntil
	ret

PrintNum::
	newfarjp TextPoolPrintNum

; The mobile adapter still prints fixed-width digits, bypassing the pool.
MobilePrintNum::
	homecall _MobilePrintNum
	ret

FarPrintText::
	ldh [hTempBank], a
	ldh a, [hROMBank]
	push af
	ldh a, [hTempBank]
	rst Bankswitch

	call PrintText

	pop af
	rst Bankswitch
	ret

CallPointerAt::
	ldh a, [hROMBank]
	push af
	ld a, [hli]
	rst Bankswitch

	ld a, [hli]
	ld h, [hl]
	ld l, a

	call _hl_

	pop hl
	ld a, h
	rst Bankswitch
	ret
