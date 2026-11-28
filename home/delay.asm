DelayFrame::
; Wait for one frame
; Text setup opts in only while overworld sprite buffers are available.
	ld a, [wOverworldWeatherTransition]
	cp OVERWORLD_WEATHER_TRANSITION_ACTIVE
	jr nz, DelayFrame_Bare
; VBlank must see the caller's ROM bank for pending graphics requests.
	ldh a, [hROMBank]
	ld [wOverworldWeatherFrameBank], a
	newfarcall DelayFrameWithOverworldWeatherFromHome
	xor a
	ld [wOverworldWeatherFrameBank], a
	ret

DelayFrameInWeatherSourceBank::
	ldh a, [hROMBank]
	push af
	ld a, [wOverworldWeatherFrameBank]
	rst Bankswitch
	call DelayFrame_Bare
	pop af
	rst Bankswitch
	ret

DelayFrame_Bare::
	ld a, 1
	ld [wVBlankOccurred], a

; Wait for the next VBlank, halting to conserve battery
.halt
	halt
	nop
	ld a, [wVBlankOccurred]
	and a
	jr nz, .halt
	ret

DelayFrames::
; Wait c frames
	call DelayFrame
	dec c
	jr nz, DelayFrames
	ret
