PrepareOverworldTextFallback::
	ld a, [wSpriteUpdatesEnabled]
	and a
	ret nz
	push hl
	call SpeechTextbox
	call CGBOnly_CopyTilemapAtOnce
	pop hl
	ret

PlayTextSoundWait::
	push hl
	push bc
	call PlaySFX
	newfarcall WaitTextSoundWithOverworldWeather
	pop bc
	pop hl
	ret

StopTextMusic::
	push hl
	push bc
	ld de, MUSIC_NONE
	call PlayMusic
	call DelayFrame
	pop bc
	pop hl
	ret
