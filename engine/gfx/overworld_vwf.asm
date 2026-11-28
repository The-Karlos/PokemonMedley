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

ResetBoxVRAMBank::
; Clear the VRAM bank bit of the attrmap cells under the c*b tilemap box at hl.
	ld de, -wTilemap
	add hl, de
	ld a, h
	and a
	jr z, .in_tilemap
	dec a
	ret nz
	ld a, l
	cp LOW(wTilemapEnd - wTilemap)
	ret nc
.in_tilemap
	ld de, wAttrmap
	add hl, de
.row
	push bc
	push hl
.col
	res OAM_TILE_BANK, [hl]
	inc hl
	dec c
	jr nz, .col
	pop hl
	ld de, SCREEN_WIDTH
	add hl, de
	pop bc
	dec b
	jr nz, .row
	ret

TryBattleVWFTextbox::
; Battle text shares the dialogue renderer, but its tiles live in bank 1, so
; stay on the legacy path while another bank-1 text UI is visible above the box.
	ld a, [wBattleMode]
	and a
	ret z
	push hl
	push bc
	hlcoord 0, 0, wAttrmap
	ld bc, TEXTBOX_Y * SCREEN_WIDTH
.scan_attrs
	ld a, [hli]
	and VRAM_BANK_1
	jr nz, .legacy
	dec bc
	ld a, b
	or c
	jr nz, .scan_attrs
	pop bc
	pop hl
	call TryOverworldVWFTextbox
	ret c
	jr .sync_attrs
.legacy
	pop bc
	pop hl
.sync_attrs
; The legacy renderer never refreshes VRAM attributes, so push a clean textbox
; before it prints over a box that held bank-1 text.
	push hl
	call SpeechTextbox
	call CGBOnly_CopyTilemapAtOnce
	pop hl
	and a
	ret

TryOverworldVWFTextbox::
; Preflight the entire string before displaying it, so any unsupported control
; or overlong line falls back to the existing dialogue interpreter.
	push hl
	push bc
	push de
	ldh a, [rSVBK]
	push af
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	pop af
	push af
	ld [wOverworldVWFPreviousBank], a
	ld a, b
	ld [wOverworldVWFTextBank], a
	xor a
	ld [wOverworldVWFLine], a
	ld [wOverworldVWFFarDepth], a
	ld b, 0
	ld c, 0
	ld de, wOverworldVWFText
	call .ReadByte
	jp c, .fallback
	cp TX_START
	jp nz, .dispatch_command
.scan
	call .ReadByte
	jp c, .fallback
	cp "@"
	jp z, .commands
	cp "<DONE>"
	jp z, .ready
	cp "<PROMPT>"
	jp z, .ready
	cp "<LINE>"
	jp z, .line
	cp "<NEXT>"
	jp z, .line
	cp "<PARA>"
	jp z, .paragraph
	cp "<CONT>"
	jp z, .continuation
	cp "<_CONT>"
	jp z, .continuation
	cp "<SCROLL>"
	jp z, .continuation
	cp "<PLAYER>"
	jp z, .player_name
	cp "<PLAY_G>"
	jp z, .player_name
	cp "<RIVAL>"
	jp z, .rival_name
	cp "<MOM>"
	jp z, .mom_name
	cp "<RED>"
	jp z, .red_name
	cp "<GREEN>"
	jp z, .green_name
	cp "#"
	jp z, .pokemon_word
	cp "<PC>"
	jp z, .pc_word
	cp "<TM>"
	jp z, .tm_word
	cp "<TRAINER>"
	jp z, .trainer_word
	cp "<ROCKET>"
	jp z, .rocket_word
	cp "<……>"
	jp z, .dots_word
	cp "<PKMN>"
	jp z, .pkmn_word
	cp "<POKE>"
	jp z, .poke_word
	cp "<WBR>"
	jp z, .scan
	cp "<USER>"
	jp z, .user_name
	cp "<TARGET>"
	jp z, .target_name
	cp "<ENEMY>"
	jp z, .enemys_name
	cp "<NULL>"
	jr nz, .not_null
	ld a, "?"
.not_null
	cp "<BSP>"
	jr nz, .not_breakable_space
	ld a, " "
.not_breakable_space
	cp FIRST_VWF_CHAR
	jp c, .fallback
	call .StoreGlyph
	jp c, .fallback
	jp .scan

.commands
	call .ReadByte
	jp c, .fallback
.dispatch_command
	cp TX_START
	jp z, .scan
	cp TX_END
	jp z, .end_command
	cp TX_RAM
	jp z, .ram_command
	cp TX_DECIMAL
	jp z, .decimal_command
	cp TX_BCD
	jp z, .bcd_command
	cp TX_STRINGBUFFER
	jp z, .buffer_command
	cp TX_LOW
	jp z, .low_command
	cp TX_PAUSE
	jp z, .simple_command
	cp TX_WAIT_BUTTON
	jp z, .simple_command
	cp TX_PROMPT_BUTTON
	jp z, .simple_command
	cp TX_SCROLL
	jp z, .scroll_command
	cp TX_DOTS
	jp z, .dots_command
	cp TX_FAR
	jp z, .far_command
	cp TX_SOUND_WAIT
	jp z, .sound_wait_command
	cp TX_STOP_MUSIC
	jp z, .simple_command
	cp TX_DAY
	jp z, .day_command
	cp TX_SOUND_DEX_FANFARE_50_79
	jp z, .simple_command
	cp TX_SOUND_DEX_FANFARE_20_49
	jr c, .unsupported_command
	cp TX_SOUND_SLOT_MACHINE_START + 1
	jp c, .simple_command
.unsupported_command
	jp .fallback
.end_command
	ld a, [wOverworldVWFFarDepth]
	and a
	jp nz, .return_far
	ld a, "<DONE>"
	jp .ready
.day_command
	push hl
	push de
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	call GetWeekday
	ld e, a
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	ld d, 0
	ld hl, WeekdayTextPointers
	add hl, de
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	pop de
	call .CopyDayString
	jr c, .day_failed
	ld hl, WeekdaySuffixText
	call .CopyDayString
.day_failed
	pop hl
	jp c, .fallback
	jp .commands
.CopyDayString
	ld a, [hli]
	cp "@"
	ret z
	call .StoreGlyph
	ret c
	jr .CopyDayString
.far_command
	call .ReadByte
	jp c, .fallback
	ld [wOverworldVWFRamAddress], a
	call .ReadByte
	jp c, .fallback
	ld [wOverworldVWFRamAddress + 1], a
	call .ReadByte
	jp c, .fallback
	ld [wOverworldVWFFarBank], a
	ld a, [wOverworldVWFFarDepth]
	cp 4
	jp nc, .fallback
	ld a, l
	ld [wOverworldVWFFarReturn], a
	ld a, h
	ld [wOverworldVWFFarReturn + 1], a
	push de
	ld a, [wOverworldVWFFarDepth]
	ld e, a
	ld d, 0
	ld hl, wOverworldVWFFarStack
	add hl, de
	add hl, de
	add hl, de
	ld a, [wOverworldVWFTextBank]
	ld [hli], a
	ld a, [wOverworldVWFFarReturn]
	ld [hli], a
	ld a, [wOverworldVWFFarReturn + 1]
	ld [hl], a
	pop de
	ld hl, wOverworldVWFFarDepth
	inc [hl]
	ld a, [wOverworldVWFFarBank]
	ld [wOverworldVWFTextBank], a
	ld a, [wOverworldVWFRamAddress + 1]
	ld h, a
	ld a, [wOverworldVWFRamAddress]
	ld l, a
	jp .commands
.return_far
	push de
	ld hl, wOverworldVWFFarDepth
	dec [hl]
	ld e, [hl]
	ld d, 0
	ld hl, wOverworldVWFFarStack
	add hl, de
	add hl, de
	add hl, de
	ld a, [hli]
	ld [wOverworldVWFTextBank], a
	ld a, [hli]
	ld h, [hl]
	ld l, a
	pop de
	jp .commands
.simple_command
	call .store
	jp c, .fallback
	jp .commands
.sound_wait_command
	call .store
	jp c, .fallback
	call .ReadByte
	jp c, .fallback
	call .store
	jp c, .fallback
	call .ReadByte
	jp c, .fallback
	call .store
	jp c, .fallback
	jp .commands
.low_command
	ld a, "<LINE>"
	call .line_control
	jp c, .fallback
	jp .commands
.scroll_command
	ld a, TX_SCROLL
	push af
	ld a, 1
	ld [wOverworldVWFLine], a
	ld c, 0
	pop af
	call .store
	jp c, .fallback
	jp .commands
.dots_command
	call .ReadByte
	jp c, .fallback
	ld [wOverworldVWFDotsCount], a
.dots_scan
	ld a, "…"
	call .StoreGlyph
	jp c, .fallback
	dec de
	ld a, TX_DOTS
	ld [de], a
	inc de
	ld a, [wOverworldVWFDotsCount]
	dec a
	ld [wOverworldVWFDotsCount], a
	jr nz, .dots_scan
	jp .commands
.decimal_command
	xor a
	jr .number_command
.bcd_command
	ld a, 1
.number_command
	ld [wOverworldVWFSourceBank], a
	call .ReadByte
	jp c, .fallback
	ld [wOverworldVWFRamAddress], a
	call .ReadByte
	jp c, .fallback
	ld [wOverworldVWFRamAddress + 1], a
	call .ReadByte
	jp c, .fallback
	ld [wOverworldVWFNumberFlags], a
	push hl
	push bc
	push de
	call .FormatNumber
	pop de
	pop bc
	pop hl
	jp c, .fallback
	push hl
	ld hl, wOverworldVWFNumberText
.copy_number
	ld a, [hli]
	cp "@"
	jr z, .number_done
	call .StoreGlyph
	jr c, .number_failed
	jr .copy_number
.number_done
	pop hl
	jp .commands
.number_failed
	pop hl
	jp .fallback

.FormatNumber
	ld a, [wOverworldVWFNumberFlags]
	ld b, a
	ld a, [wOverworldVWFSourceBank]
	and a
	jr nz, .bcd_length
	ld a, b
	swap a
	and $f
	cp 1
	jp c, .number_invalid
	cp 4
	jp nc, .number_invalid
	ld c, a
	ld a, b
	and $f
	cp 2
	jp c, .number_invalid
	cp 8
	jp nc, .number_invalid
	jr .copy_number_bytes
.bcd_length
	ld a, b
	and $1f
	cp 1
	jr c, .number_invalid
	cp 8
	jr nc, .number_invalid
	ld c, a
.copy_number_bytes
	ld a, [wOverworldVWFRamAddress + 1]
	ld h, a
	ld a, [wOverworldVWFRamAddress]
	ld l, a
	ld de, wOverworldVWFNumberBytes
.number_byte
	ld a, h
	cp $c0
	jr c, .number_invalid
	cp $e0
	jr c, .number_read
	cp $ff
	jr nz, .number_invalid
	ld a, l
	cp $80
	jr c, .number_invalid
	cp $ff
	jr z, .number_invalid
.number_read
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	ld a, [hli]
	push af
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	pop af
	ld [de], a
	inc de
	dec c
	jr nz, .number_byte
	ld hl, wOverworldVWFNumberText
	ld bc, 16
	ld a, " "
	call ByteFill
	ld de, wOverworldVWFNumberBytes
	ld hl, wOverworldVWFNumberText
	ld a, [wOverworldVWFSourceBank]
	and a
	jr nz, .format_bcd
	ld a, [wOverworldVWFNumberFlags]
	ld c, a
	and $f
	ld c, a
	ld a, [wOverworldVWFNumberFlags]
	swap a
	and $f
	set PRINTNUM_LEFTALIGN_F, a
	ld b, a
	call PrintNum
	jr .number_terminate
.format_bcd
	ld a, [wTextboxFlags]
	push af
	res TEXT_DELAY_F, a
	ld [wTextboxFlags], a
	ld a, [wOverworldVWFNumberFlags]
	ld c, a
	call PrintBCDNumber
	pop af
	ld [wTextboxFlags], a
.number_terminate
	ld [hl], "@"
	and a
	ret
.number_invalid
	scf
	ret
.ram_command
	call .ReadByte
	jp c, .fallback
	ld [wOverworldVWFRamAddress], a
	call .ReadByte
	jp c, .fallback
	ld [wOverworldVWFRamAddress + 1], a
	jr .expand_command_ram
.buffer_command
	call .ReadByte
	jp c, .fallback
	cp 7
	jp nc, .fallback
	push hl
	push de
	ld e, a
	ld d, 0
	ld hl, StringBufferPointers
	add hl, de
	add hl, de
	ld a, BANK(StringBufferPointers)
	call GetFarWord
	ld a, l
	ld [wOverworldVWFRamAddress], a
	ld a, h
	ld [wOverworldVWFRamAddress + 1], a
	pop de
	pop hl
.expand_command_ram
	push hl
	ld a, [wOverworldVWFPreviousBank]
	ld [wOverworldVWFSourceBank], a
	ld a, [wOverworldVWFRamAddress + 1]
	ld h, a
	ld a, [wOverworldVWFRamAddress]
	ld l, a
	call .CopyRAMString
	pop hl
	jp c, .fallback
	jp .commands
.StoreGlyph
	push hl
	push de
	push af
	sub FIRST_VWF_CHAR
	ld e, a
	ld d, 0
	ld hl, Font5VWFWidths
	add hl, de
	ld a, [hl]
	cp 1
	jr z, .invalid_glyph
	add c
	cp TEXTBOX_INNERW * 8 + 1
	jr nc, .invalid_glyph
	ld c, a
	pop af
	pop de
	pop hl
	jr .store
.invalid_glyph
	pop af
	pop de
	pop hl
	scf
	ret
.line
	call .line_control
	jp c, .fallback
	jp .scan
.line_control
	push af
	ld a, [wOverworldVWFLine]
	and a
	jr nz, .duplicate_line
	inc a
	ld [wOverworldVWFLine], a
	ld c, 0
	pop af
	jr .store
.paragraph
	push af
	xor a
	ld [wOverworldVWFLine], a
	ld c, a
	pop af
	call .store
	jp c, .fallback
	jp .scan
.continuation
	push af
	ld a, 1
	ld [wOverworldVWFLine], a
	ld c, 0
	pop af
	call .store
	jp c, .fallback
	jp .scan
.store
	ld [de], a
	inc de
	dec b
	jr z, .buffer_full
	and a
	ret
.buffer_full
	scf
	ret
.duplicate_line
	pop af
	scf
	ret

.user_name
	ldh a, [hBattleTurn]
	jr .battler_name
.target_name
	ldh a, [hBattleTurn]
	xor 1
.battler_name
	push hl
	and a
	jr nz, .enemy_battler
	ld hl, wBattleMonNickname
	jp .name
.enemy_battler
	ld hl, EnemyText
	call .ExpandText
	jp c, .expansion_failed
	ld hl, wEnemyMonNickname
	jp .name
.enemys_name
	push hl
	push de
	push bc
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	ld e, 1
	ld a, [wLinkMode]
	and a
	jr nz, .enemy_mode
	ld e, 0
	ld a, [wTrainerClass]
	cp RIVAL1
	jr z, .enemy_mode
	cp RIVAL2
	jr z, .enemy_mode
	callfar Battle_GetTrainerName
	ld e, 2
.enemy_mode
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	ld a, e
	ld [wOverworldVWFNumberFlags], a
	pop bc
	pop de
	ld a, BANK(wOTClassName)
	ld [wOverworldVWFSourceBank], a
	ld a, [wOverworldVWFNumberFlags]
	ld hl, wRivalName
	and a
	jp z, .name
	ld hl, wOTClassName
	cp 1
	jp z, .name
	call .CopyRAMString
	jp c, .expansion_failed
	ld a, " "
	call .StoreGlyph
	jp c, .expansion_failed
	ld hl, wStringBuffer1
	jp .name
.ExpandText
	ld a, [hli]
	cp "@"
	ret z
	call .StoreGlyph
	ret c
	jr .ExpandText
.player_name
	push hl
	ld hl, wPlayerName
	jr .name
.rival_name
	push hl
	ld hl, wRivalName
	jr .name
.mom_name
	push hl
	ld hl, wMomsName
	jr .name
.red_name
	push hl
	ld hl, wRedsName
	jr .name
.green_name
	push hl
	ld hl, wGreensName
.name
; Names live in WRAM bank 1, while the destination is in bank 2.
	ld a, BANK(wPlayerName)
	ld [wOverworldVWFSourceBank], a
	call .CopyRAMString
	pop hl
	jp c, .fallback
	jp .scan
.CopyRAMString
	ld a, h
	cp $c0
	jr c, .ram_failed
	cp $e0
	jr nc, .ram_failed
	ld a, [wOverworldVWFSourceBank]
	ldh [rSVBK], a
	ld a, [hli]
	push af
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	pop af
	cp "@"
	ret z
	cp FIRST_VWF_CHAR
	jr c, .ram_failed
	call .StoreGlyph
	ret c
	jr .CopyRAMString
.ram_failed
	scf
	ret
.pokemon_word
	push hl
	ld hl, PlacePOKeText
	jr .expand_rom
.pc_word
	push hl
	ld hl, PCCharText
	jr .expand_rom
.tm_word
	push hl
	ld hl, TMCharText
	jr .expand_rom
.trainer_word
	push hl
	ld hl, TrainerCharText
	jr .expand_rom
.rocket_word
	push hl
	ld hl, RocketCharText
	jr .expand_rom
.dots_word
	push hl
	ld hl, SixDotsCharText
	jr .expand_rom
.pkmn_word
	push hl
	ld hl, PlacePKMNText
	jr .expand_rom
.poke_word
	push hl
	ld hl, PlacePOKEText
.expand_rom
	ld a, [hli]
	cp "@"
	jr z, .expanded
	call .StoreGlyph
	jr c, .expansion_failed
	jr .expand_rom
.expanded
	pop hl
	jp .scan
.expansion_failed
	pop hl
	jp .fallback
.ready
	push af
	ld a, [wOverworldVWFFarDepth]
	and a
	jr z, .outer_ready
	pop af
	cp "<PROMPT>"
	jp nz, .return_far
	ld a, TX_PROMPT_BUTTON
	call .store
	jp c, .fallback
	jp .return_far
.outer_ready
	pop af
	ld [de], a
	pop af
	ld [wOverworldVWFPreviousBank], a
	ldh [rSVBK], a

	ld a, [wOverworldWeatherTransition]
	push af
	ld a, OVERWORLD_WEATHER_TRANSITION_ACTIVE
	ld [wOverworldWeatherTransition], a
	call SpeechTextbox
	call SafeUpdateSprites
	ld a, 1
	ldh [hOAMUpdate], a
	call .ApplyTextboxTilemap

	ld a, [wTextboxFlags]
	push af
	set TEXT_DELAY_F, a
	ld [wTextboxFlags], a
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	ld hl, wOverworldVWFTiles
	ld bc, (2 * TEXTBOX_INNERW + 1) tiles
	xor a
	call ByteFill
	call .UploadTiles
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a

	hlcoord TEXTBOX_INNERX, TEXTBOX_INNERY
	ld a, $80
	call .SetTileRow
	hlcoord TEXTBOX_INNERX, TEXTBOX_INNERY + 2
	call .SetTileRow
	hlcoord TEXTBOX_INNERX, TEXTBOX_INNERY, wAttrmap
	ld bc, TEXTBOX_INNERW
	ld a, PAL_BG_TEXT | VRAM_BANK_1
	call ByteFill
	hlcoord TEXTBOX_INNERX, TEXTBOX_INNERY + 2, wAttrmap
	ld bc, TEXTBOX_INNERW
	call ByteFill
	call .ApplyTextboxTilemap

	; Keep the saved textbox flags on the stack for the renderer.
	pop de
	pop af
	ld [wOverworldWeatherTransition], a
	push de
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	ld de, wOverworldVWFText
	ld hl, wOverworldVWFTiles
	ld c, 0
.render
	ld a, [de]
	cp "<DONE>"
	jp z, .finished
	cp "<PROMPT>"
	jr z, .prompt
	cp "<LINE>"
	jr z, .next_line
	cp "<NEXT>"
	jr z, .next_line
	cp "<PARA>"
	jp z, .paragraph_render
	cp "<CONT>"
	jp z, .continue_render
	cp "<_CONT>"
	jp z, .continue_render
	cp "<SCROLL>"
	jp z, .scroll_render
	cp TX_PAUSE
	jp z, .pause_render
	cp TX_WAIT_BUTTON
	jp z, .wait_render
	cp TX_PROMPT_BUTTON
	jp z, .prompt_button_render
	cp TX_SCROLL
	jp z, .text_scroll_render
	cp TX_DOTS
	jp z, .dots_render
	cp TX_SOUND_WAIT
	jp z, .sound_wait_render
	cp TX_STOP_MUSIC
	jp z, .stop_music_render
	cp TX_SOUND_DEX_FANFARE_50_79
	jp z, .sound_render
	cp TX_SOUND_DEX_FANFARE_20_49
	jr c, .render_glyph
	cp TX_SOUND_SLOT_MACHINE_START + 1
	jp c, .sound_render
.render_glyph
	ld a, c
	push af
	ld a, [de]
	call PlaceNextFont5VWFChar
	push hl
	push de
	push bc
	call .UploadGlyphTiles
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	call PrintLetterDelay
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	pop bc
	pop de
	pop hl
	inc sp
	inc sp
	jr .render
.next_line
	inc de
	ld hl, wOverworldVWFTiles + TEXTBOX_INNERW tiles
	ld c, 0
	jr .render
.prompt
	call .WaitForPrompt
	jp .finished
.pause_render
	push hl
	push de
	push bc
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	call GetJoypad
	ldh a, [hJoyDown]
	and A_BUTTON | B_BUTTON
	jr nz, .pause_done
	ld c, 30
	newfarcall DelayFramesWithOverworldWeather
.pause_done
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	pop bc
	pop de
	pop hl
	inc de
	jp .render
.wait_render
	push hl
	push de
	push bc
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	call PromptButton
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	pop bc
	pop de
	pop hl
	inc de
	jp .render
.prompt_button_render
	push hl
	push bc
	call .WaitForPrompt
	pop bc
	pop hl
	inc de
	jp .render
.sound_render
	push hl
	push de
	push bc
	ld b, a
	ld hl, TextSFX
.sound_lookup
	ld a, [hli]
	cp -1
	jr z, .sound_done
	cp b
	jr z, .sound_play
	inc hl
	inc hl
	jr .sound_lookup
.sound_play
	ld a, [hli]
	ld e, a
	ld d, [hl]
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	call PlaySFX
	newfarcall WaitTextSoundWithOverworldWeather
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
.sound_done
	pop bc
	pop de
	pop hl
	inc de
	jp .render
.sound_wait_render
	push hl
	push bc
	inc de
	ld a, [de]
	ld l, a
	inc de
	ld a, [de]
	ld h, a
	inc de
	push de
	ld d, h
	ld e, l
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	call PlaySFX
	newfarcall WaitTextSoundWithOverworldWeather
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	pop de
	pop bc
	pop hl
	jp .render
.stop_music_render
	push hl
	push de
	push bc
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	call StopTextMusic
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	pop bc
	pop de
	pop hl
	inc de
	jp .render
.dots_render
	ld a, "…"
	call PlaceNextFont5VWFChar
	push hl
	push de
	push bc
	call .UploadTiles
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	call GetJoypad
	ldh a, [hJoyDown]
	and A_BUTTON | B_BUTTON
	jr nz, .dots_done
	ld c, 10
	newfarcall DelayFramesWithOverworldWeather
.dots_done
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	pop bc
	pop de
	pop hl
	jp .render
.text_scroll_render
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	call UnloadBlinkingCursor
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	jp .scroll_render
.paragraph_render
	call .WaitForPrompt
	push de
	ld hl, wOverworldVWFTiles
	ld bc, (2 * TEXTBOX_INNERW + 1) tiles
	xor a
	call ByteFill
	call .UploadTiles
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	newfarcall DelayAfterTextParagraph
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	pop de
	inc de
	ld hl, wOverworldVWFTiles
	ld c, 0
	jp .render
.continue_render
	call .WaitForContinue
.scroll_render
	push de
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	hlcoord TEXTBOX_INNERX, TEXTBOX_INNERY - 1
	ld bc, TEXTBOX_INNERW
	ld a, $80 + 2 * TEXTBOX_INNERW
	call ByteFill
	hlcoord TEXTBOX_INNERX, TEXTBOX_INNERY + 1
	ld bc, TEXTBOX_INNERW
	ld a, $80 + 2 * TEXTBOX_INNERW
	call ByteFill
	hlcoord TEXTBOX_INNERX, TEXTBOX_INNERY - 1, wAttrmap
	ld bc, TEXTBOX_INNERW
	ld a, PAL_BG_TEXT | VRAM_BANK_1
	call ByteFill
	hlcoord TEXTBOX_INNERX, TEXTBOX_INNERY + 1, wAttrmap
	ld bc, TEXTBOX_INNERW
	ld a, PAL_BG_TEXT | VRAM_BANK_1
	call ByteFill
	call .ApplyTextboxTilemap
	call .ScrollTiles
	call .ScrollTiles
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	ld hl, wOverworldVWFTiles + TEXTBOX_INNERW tiles
	ld de, wOverworldVWFTiles
	ld bc, TEXTBOX_INNERW tiles
	call CopyBytes
	ld hl, wOverworldVWFTiles + TEXTBOX_INNERW tiles
	ld bc, (TEXTBOX_INNERW + 1) tiles
	xor a
	call ByteFill
	call .UploadTiles
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	hlcoord TEXTBOX_INNERX, TEXTBOX_INNERY
	ld a, $80
	call .SetTileRow
	hlcoord TEXTBOX_INNERX, TEXTBOX_INNERY + 2
	call .SetTileRow
	hlcoord TEXTBOX_INNERX, TEXTBOX_INNERY - 1
	ld bc, TEXTBOX_INNERW
	ld a, " "
	call ByteFill
	hlcoord TEXTBOX_INNERX, TEXTBOX_INNERY + 1
	ld bc, TEXTBOX_INNERW
	call ByteFill
	hlcoord TEXTBOX_INNERX, TEXTBOX_INNERY - 1, wAttrmap
	ld bc, TEXTBOX_INNERW
	ld a, PAL_BG_TEXT
	call ByteFill
	hlcoord TEXTBOX_INNERX, TEXTBOX_INNERY + 1, wAttrmap
	ld bc, TEXTBOX_INNERW
	call ByteFill
	call .ApplyTextboxTilemap
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	pop de
	inc de
	ld hl, wOverworldVWFTiles + TEXTBOX_INNERW tiles
	ld c, 0
	jp .render

.ScrollTiles
	hlcoord TEXTBOX_INNERX, TEXTBOX_INNERY
	decoord TEXTBOX_INNERX, TEXTBOX_INNERY - 1
	ld a, TEXTBOX_INNERH - 1
.scroll_row
	push af
	ld c, TEXTBOX_INNERW
.scroll_tile
	ld a, [hli]
	ld [de], a
	inc de
	dec c
	jr nz, .scroll_tile
	inc de
	inc de
	inc hl
	inc hl
	pop af
	dec a
	jr nz, .scroll_row
	hlcoord TEXTBOX_INNERX, TEXTBOX_INNERY + 2
	ld a, $80 + 2 * TEXTBOX_INNERW
	ld bc, TEXTBOX_INNERW
	call ByteFill
	call .ApplyTextboxTilemap
	ld c, 5
	newfarjp DelayFramesWithOverworldWeather

.WaitForPrompt
	push de
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	ld a, [wLinkMode]
	cp LINK_COLOSSEUM
	jr z, .prompt_no_cursor
	cp LINK_MOBILE
	jr z, .prompt_no_cursor
	call LoadBlinkingCursor
.prompt_no_cursor
	call Text_WaitBGMap
	call PromptButton
	ld a, [wLinkMode]
	cp LINK_COLOSSEUM
	jr z, .prompt_finished
	cp LINK_MOBILE
	jr z, .prompt_finished
	call UnloadBlinkingCursor
.prompt_finished
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	pop de
	ret

.WaitForContinue
	push de
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	ld a, [wLinkMode]
	and a
	call z, LoadBlinkingCursor
	call Text_WaitBGMap
	call PromptButton
	ld a, [wLinkMode]
	and a
	call z, UnloadBlinkingCursor
	ld a, BANK(wOverworldVWFText)
	ldh [rSVBK], a
	pop de
	ret
.finished
	ld a, [wOverworldVWFPreviousBank]
	ldh [rSVBK], a
	pop af
	ld [wTextboxFlags], a
	xor a
	ldh [hOAMUpdate], a
	pop de
	pop bc
	pop hl
	scf
	ret

.fallback
	pop af
	ldh [rSVBK], a
	pop de
	pop bc
	pop hl
	and a
	ret

.ReadByte
	ld a, h
	cp $80
	jr c, .valid_address
	scf
	ret
.valid_address
	ld a, [wOverworldVWFTextBank]
	call GetFarByte
	inc hl
	and a
	ret

.SetTileRow
	ld b, TEXTBOX_INNERW
.tile
	ld [hli], a
	inc a
	dec b
	jr nz, .tile
	ret

.ApplyTextboxTilemap
	ld a, [wBattleMode]
	and a
	jp nz, CGBOnly_CopyTilemapAtOnce
	ld a, [wSpriteUpdatesEnabled]
	and a
	jp z, CGBOnly_CopyTilemapAtOnce
	jp ApplyTilemap

.UploadTiles
	ldh a, [rVBK]
	push af
	ld a, 1
	ldh [rVBK], a
	ld hl, vTiles4
	ld de, wOverworldVWFTiles
	lb bc, BANK(TryOverworldVWFTextbox), 2 * TEXTBOX_INNERW + 1
	call SafeHDMATransfer
	pop af
	ldh [rVBK], a
	ret

.UploadGlyphTiles
; The compositor can modify the glyph's tile and the following spill tile.
; Stack: return address, saved BC, DE, row HL, and starting pixel offset.
	assert LOW(wOverworldVWFTiles) != LOW(wOverworldVWFTiles + TEXTBOX_INNERW tiles)
	ld hl, sp + 9
	ld a, [hl]
	and $f8
	ld c, a
	ld b, 0
	sla c
	rl b
	ld hl, sp + 6
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld h, d
	ld l, e
	add hl, bc
	ld d, h
	ld e, l
	ld hl, vTiles4
	add hl, bc
	ld a, e
	sub c
	cp LOW(wOverworldVWFTiles)
	jr z, .first_row
	ld bc, TEXTBOX_INNERW tiles
	add hl, bc
.first_row
	ldh a, [rVBK]
	push af
	ld a, 1
	ldh [rVBK], a
	lb bc, BANK(TryOverworldVWFTextbox), 2
	call SafeHDMATransfer
	pop af
	ldh [rVBK], a
	ret
