	const_def
	const INFO_PAGE  ; 0
	const MOVES_PAGE ; 1
	const STATS_PAGE ; 2
	const BOND_PAGE  ; 3
DEF NUM_STAT_PAGES EQU const_value
DEF LAST_STAT_PAGE EQU BOND_PAGE

DEF STAT_PAGE_MASK EQU %00000011
DEF STAT_SUBMODE_MASK EQU %00001100 ; Stats page: 0 stats, 1 DVs, 2 EVs
DEF STAT_SUBMODE_STEP EQU %00000100
DEF STAT_SUBMODE_EVS EQU 2 * STAT_SUBMODE_STEP
	const_def 4
	const STATS_SCREEN_PLACE_FRONTPIC ; 4
	const STATS_SCREEN_ANIMATE_MON    ; 5
	const STATS_SCREEN_ANIMATE_EGG    ; 6
	const STATS_SCREEN_MOVE_SELECT    ; 7

BattleStatsScreenInit:
	ld a, [wLinkMode]
	cp LINK_MOBILE
	jr nz, StatsScreenInit

	ld a, [wBattleMode]
	and a
	jr z, StatsScreenInit
	jr _MobileStatsScreenInit

StatsScreenInit:
	ld hl, StatsScreenMain
	jr StatsScreenInit_gotaddress

_MobileStatsScreenInit:
	ld hl, StatsScreenMobile
	jr StatsScreenInit_gotaddress

StatsScreenInit_gotaddress:
	ldh a, [hMapAnims]
	push af
	xor a
	ldh [hMapAnims], a ; disable overworld tile animations
	ld a, [wBoxAlignment] ; whether sprite is to be mirrorred
	push af
	ld a, [wJumptableIndex]
	ld b, a
	ld a, [wStatsScreenFlags]
	ld c, a

	push bc
	push hl
	call ClearBGPalettes
	call ClearTilemap
	call UpdateSprites
	farcall StatsScreen_LoadFont
	pop hl
	call _hl_
	call ClearBGPalettes
	call ClearTilemap
	pop bc

	; restore old values
	ld a, b
	ld [wJumptableIndex], a
	ld a, c
	ld [wStatsScreenFlags], a
	pop af
	ld [wBoxAlignment], a
	pop af
	ldh [hMapAnims], a
	ret

StatsScreenMain:
	xor a
	ld [wJumptableIndex], a
	ld [wStatsScreenFlags], a

	ld [wStatsScreenFlags], a ; INFO_PAGE

.loop
	ld a, [wJumptableIndex]
	and ~(1 << 7)
	ld hl, StatsScreenPointerTable
	rst JumpTable
	call StatsScreen_WaitAnim
	ld a, [wJumptableIndex]
	bit JUMPTABLE_EXIT_F, a
	jr z, .loop
	ret

StatsScreenMobile:
	xor a
	ld [wJumptableIndex], a
	ld [wStatsScreenFlags], a

	ld [wStatsScreenFlags], a ; INFO_PAGE

.loop
	farcall Mobile_SetOverworldDelay
	ld a, [wJumptableIndex]
	and JUMPTABLE_INDEX_MASK
	ld hl, StatsScreenPointerTable
	rst JumpTable
	call StatsScreen_WaitAnim
	farcall MobileComms_CheckInactivityTimer
	jr c, .exit
	ld a, [wJumptableIndex]
	bit JUMPTABLE_EXIT_F, a
	jr z, .loop

.exit
	ret

StatsScreenPointerTable:
	dw MonStatsInit       ; regular pokémon
	dw EggStatsInit       ; egg
	dw StatsScreenWaitCry
	dw EggStatsJoypad
	dw StatsScreen_LoadPage
	dw StatsScreenWaitCry
	dw MonStatsJoypad
	dw StatsScreen_Exit

StatsScreen_WaitAnim:
	ld hl, wStatsScreenFlags
	bit STATS_SCREEN_ANIMATE_EGG, [hl]
	jr nz, .try_anim
	bit STATS_SCREEN_ANIMATE_MON, [hl]
	jr nz, .finish
	call DelayFrame
	ret

.try_anim
	farcall SetUpPokeAnim
	jr nc, .finish
	ld hl, wStatsScreenFlags
	res STATS_SCREEN_ANIMATE_EGG, [hl]
.finish
	ld hl, wStatsScreenFlags
	res STATS_SCREEN_ANIMATE_MON, [hl]
	farcall HDMATransferTilemapToWRAMBank3
	ret

StatsScreen_SetJumptableIndex:
	ld a, [wJumptableIndex]
	and JUMPTABLE_EXIT
	or h
	ld [wJumptableIndex], a
	ret

StatsScreen_Exit:
	ld hl, wJumptableIndex
	set JUMPTABLE_EXIT_F, [hl]
	ret

MonStatsInit:
	ld hl, wStatsScreenFlags
	res STATS_SCREEN_ANIMATE_EGG, [hl]
	call ClearBGPalettes
	call ClearTilemap
	farcall HDMATransferTilemapToWRAMBank3
	call StatsScreen_CopyToTempMon
	ld a, [wCurPartySpecies]
	cp EGG
	jr z, .egg
	call StatsScreen_InitUpperHalf
	ld hl, wStatsScreenFlags
	set STATS_SCREEN_PLACE_FRONTPIC, [hl]
	ld h, 4
	call StatsScreen_SetJumptableIndex
	ret

.egg
	ld h, 1
	call StatsScreen_SetJumptableIndex
	ret

EggStatsInit:
	call EggStatsScreen
	ld a, [wJumptableIndex]
	inc a
	ld [wJumptableIndex], a
	ret

EggStatsJoypad:
	call StatsScreen_GetJoypad
	bit A_BUTTON_F, a
	jr nz, .quit
if DEF(_DEBUG)
	cp START
	jr z, .hatch
endc
	and D_DOWN | D_UP | A_BUTTON | B_BUTTON
	jp StatsScreen_JoypadAction

.quit
	ld h, 7
	call StatsScreen_SetJumptableIndex
	ret

if DEF(_DEBUG)
.hatch
	ld a, [wMonType]
	or a
	jr nz, .skip
	push bc
	push de
	push hl
	ld a, [wCurPartyMon]
	ld bc, PARTYMON_STRUCT_LENGTH
	ld hl, wPartyMon1Happiness
	call AddNTimes
	ld [hl], 1
	ld a, 1
	ld [wTempMonHappiness], a
	ld a, 127
	ld [wStepCount], a
	ld de, .HatchSoonString
	hlcoord 8, 17
	call PlaceString
	ld hl, wStatsScreenFlags
	set STATS_SCREEN_ANIMATE_MON, [hl]
	pop hl
	pop de
	pop bc
.skip
	xor a
	jp StatsScreen_JoypadAction

.HatchSoonString:
	db "▶HATCH SOON!@"
endc

StatsScreen_LoadPage:
	call StatsScreen_LoadGFX
	ld hl, wStatsScreenFlags
	res STATS_SCREEN_PLACE_FRONTPIC, [hl]
	ld a, [wJumptableIndex]
	inc a
	ld [wJumptableIndex], a
	ret

MonStatsJoypad:
	ld hl, wStatsScreenFlags
	bit STATS_SCREEN_ANIMATE_EGG, [hl]
	ret nz ; the portrait is still animating
	call StatsScreen_GetJoypad
	jr nc, .next
	ld h, 0
	call StatsScreen_SetJumptableIndex
	ret

.next
	and D_DOWN | D_UP | D_LEFT | D_RIGHT | A_BUTTON | B_BUTTON | START
	jp StatsScreen_JoypadAction

StatsScreenWaitCry:
	call IsSFXPlaying
	ret nc
	ld a, [wJumptableIndex]
	inc a
	ld [wJumptableIndex], a
	ret

StatsScreen_CopyToTempMon:
	ld a, [wMonType]
	cp BUFFERMON
	jr nz, .not_tempmon
	ld a, [wBufferMonSpecies]
	ld [wCurSpecies], a
	call GetBaseData
	ld hl, wBufferMon
	ld de, wTempMon
	ld bc, PARTYMON_STRUCT_LENGTH
	call CopyBytes
	jr .done

.not_tempmon
	farcall CopyMonToTempMon
	ld a, [wCurPartySpecies]
	cp EGG
	jr z, .done
	ld a, [wMonType]
	cp BOXMON
	jr c, .done
	farcall CalcTempmonStats
.done
	and a
	ret

StatsScreen_GetJoypad:
	call GetJoypad
	ldh a, [hJoyPressed]
	and a
	ret

StatsScreen_JoypadAction:
	ld b, a
	ld a, [wStatsScreenFlags]
	bit STATS_SCREEN_MOVE_SELECT, a
	jp nz, .select_mode
	maskbits NUM_STAT_PAGES
	ld c, a
	bit B_BUTTON_F, b
	jp nz, .b_button
	bit D_LEFT_F, b
	jp nz, .d_left
	bit D_RIGHT_F, b
	jp nz, .d_right
	bit A_BUTTON_F, b
	jp nz, .a_button
	bit D_UP_F, b
	jp nz, .d_up
	bit D_DOWN_F, b
	jp nz, .d_down
	bit START_F, b
	jr nz, .start_button
	ret

.start_button
	ld a, c
	cp MOVES_PAGE
	ret nz
	ld a, [wMonType]
	and a ; PARTYMON
	ret nz
	ld a, [wBattleMode]
	and a
	ret nz
	farcall StatsScreenRelearn
	farcall StatsScreen_LoadFont
	jp .load_mon

.d_down
	ld a, [wMonType]
	cp BUFFERMON
	jp z, .next_storage
	cp BOXMON
	jr nc, .done
	and a
	ld a, [wPartyCount]
	jr z, .next_mon
	ld a, [wOTPartyCount]
.next_mon
	ld b, a
	ld a, [wCurPartyMon]
	inc a
	cp b
	jr z, .done
	ld [wCurPartyMon], a
	ld b, a
	ld a, [wMonType]
	and a
	jr nz, .load_mon
	ld a, b
	inc a
	ld [wPartyMenuCursor], a
	jr .load_mon

.d_up
	ld a, [wMonType]
	cp BUFFERMON
	jr z, .prev_storage
	ld a, [wCurPartyMon]
	and a
	jr z, .done
	dec a
	ld [wCurPartyMon], a
	ld b, a
	ld a, [wMonType]
	and a
	jr nz, .load_mon
	ld a, b
	inc a
	ld [wPartyMenuCursor], a
	jr .load_mon

.a_button
	ld a, c
	cp STATS_PAGE
	jp z, .cycle_submode
	cp MOVES_PAGE
	jr nz, .done
	ld hl, wStatsScreenFlags
	set STATS_SCREEN_MOVE_SELECT, [hl]
	xor a
	ld [wSummaryMoveCursor], a
	jp StatsScreen_RefreshMovesText

.d_right
	inc c
	ld a, LAST_STAT_PAGE
	cp c
	jr nc, .set_page
	ld c, INFO_PAGE ; first page
	jr .set_page

.d_left
	ld a, c
	dec c
	and a ; INFO_PAGE is the first page
	jr nz, .set_page
	ld c, LAST_STAT_PAGE
	jr .set_page

.prev_storage
	newfarcall PrevStorageBoxMon
	jr nz, .load_storage_mon
.done
	ret

.set_page
	ld a, [wStatsScreenFlags]
	and (1 << STATS_SCREEN_PLACE_FRONTPIC) | (1 << STATS_SCREEN_ANIMATE_MON) | (1 << STATS_SCREEN_ANIMATE_EGG)
	or c
	ld [wStatsScreenFlags], a
	call StatsScreen_BeginPageChange
	ld h, 4
	call StatsScreen_SetJumptableIndex
	ret

.next_storage
	newfarcall NextStorageBoxMon
	jr z, .done
.load_storage_mon
	ld a, [wBufferMonAltSpecies]
	ld [wCurPartySpecies], a
	ld [wCurSpecies], a
.load_mon
	ld hl, wStatsScreenFlags
	res STATS_SCREEN_MOVE_SELECT, [hl]
	ld h, 0
	call StatsScreen_SetJumptableIndex
	ret

.b_button
	ld h, 7
	call StatsScreen_SetJumptableIndex
	ret

.cycle_submode
	ld a, [wStatsScreenFlags]
	ld b, a
	and STAT_SUBMODE_MASK
	cp STAT_SUBMODE_EVS
	ld a, b
	jr nz, .next_submode
	and ~STAT_SUBMODE_MASK
	jr .store_submode
.next_submode
	add STAT_SUBMODE_STEP
.store_submode
	ld [wStatsScreenFlags], a
	call StatsScreen_BeginPageChange
	ld h, 4
	jp StatsScreen_SetJumptableIndex

.select_mode
	ld a, b
	and A_BUTTON | B_BUTTON
	jr nz, .exit_select
	bit D_UP_F, b
	jr nz, .select_up
	bit D_DOWN_F, b
	ret z
	ld a, [wSummaryMoveCursor]
	inc a
	cp NUM_MOVES
	ret nc
	ld e, a
	ld d, 0
	ld hl, wTempMonMoves
	add hl, de
	ld a, [hl]
	and a
	ret z
	ld a, e
	jr .store_cursor

.select_up
	ld a, [wSummaryMoveCursor]
	and a
	ret z
	dec a
.store_cursor
	ld [wSummaryMoveCursor], a
	jp StatsScreen_RefreshMovesText

.exit_select
	ld hl, wStatsScreenFlags
	res STATS_SCREEN_MOVE_SELECT, [hl]
	jp StatsScreen_RefreshMovesText

StatsScreen_InitUpperHalf:
	xor a
	ldh [hBGMapMode], a
	ld a, [wBaseSpecies]
	ld [wCurSpecies], a
	; fall through to PlaceHPBar
.PlaceHPBar:
	ld hl, wTempMonHP
	ld a, [hli]
	ld b, a
	ld c, [hl]
	ld hl, wTempMonMaxHP
	ld a, [hli]
	ld d, a
	ld e, [hl]
	farcall ComputeHPBarPixels
	ld hl, wCurHPPal
	call SetHPPal
	ret

StatsScreen_PlaceLeftColumn:
; The part of the card shared by every page, below the portrait.
	ld a, [wBaseSpecies]
	call GetPokemonIndexFromID
	ld a, h
	ld h, l
	ld l, a
	push hl
	ld hl, sp + 0
	ld d, h
	ld e, l
	hlcoord 1, 9
	ld a, "№"
	ld [hli], a
	ld a, "."
	ld [hli], a
	lb bc, PRINTNUM_LEADINGZEROS | 2, 3
	call PrintNum
	add sp, 2
	hlcoord 2, 10
	call PrintLevel
	hlcoord 6, 10
	push hl
	farcall GetGender
	pop hl
	jr c, .no_gender
	ld a, "♂"
	jr nz, .got_gender
	ld a, "♀"
.got_gender
	ld [hl], a
.no_gender
	jp StatsScreen_PlaceShinyIcon

StatsScreenNicknamePointers:
	dw wPartyMonNicknames
	dw wOTPartyMonNicknames
	dw wBufferMonNickname ; unused
	dw wBufferMonNickname ; unused
	dw wBufferMonNickname ; unused
	dw wBufferMonNickname

StatsScreenOTNamePointers:
	dw wPartyMonOTs
	dw wOTPartyMonOTs
	dw wBufferMonOT ; unused
	dw wBufferMonOT ; unused
	dw wBufferMonOT ; unused
	dw wBufferMonOT

StatsScreen_PlaceHorizontalDivider:
	hlcoord 0, 7
	ld b, SCREEN_WIDTH
	ld a, $62 ; horizontal divider (empty HP/exp bar)
.loop
	ld [hli], a
	dec b
	jr nz, .loop
	ret

StatsScreen_PlaceShinyIcon:
	ld bc, wTempMonDVs
	farcall CheckShininess
	ret nc
	hlcoord 6, 9
	ld [hl], "⁂"
	ret

StatsScreen_LoadGFX:
; Cold loads hide the screen; CGB page changes retain the fixed layout.
	ld a, [wBaseSpecies]
	ld [wTempSpecies], a
	ld [wCurSpecies], a
	xor a
	ldh [hBGMapMode], a
	ld hl, wStatsScreenFlags
	bit STATS_SCREEN_PLACE_FRONTPIC, [hl]
	jr nz, .keep_lcd
	ldh a, [hCGB]
	and a
	jp nz, StatsScreen_UpdatePage
	call ClearPalettes
	call DelayFrame
	call DisableLCD
	jr .build
.keep_lcd
	call ClearBGPalettes
	xor a
	ldh [hBGMapMode], a
.build
	call .PlaceMap
	call StatsScreen_PlaceLeftColumn
	call .LoadPals
	call .PageTilemap
	ld hl, wStatsScreenFlags
	bit STATS_SCREEN_PLACE_FRONTPIC, [hl]
	jr z, .show
	call StatsScreen_PlaceFrontpic
.show
	call CopyTilemapAtOnce
	ldh a, [rLCDC]
	bit rLCDC_ENABLE, a
	call z, EnableLCD
	farcall FinishSummaryPals
	ret

.PlaceMap:
; Draw the page background, leaving the portrait cells untouched.
	ld a, [wStatsScreenFlags]
	maskbits NUM_STAT_PAGES
	ld hl, SummaryPageMaps
	ld bc, SCREEN_WIDTH * SCREEN_HEIGHT
	call AddNTimes
	ld d, h
	ld e, l
	hlcoord 0, 0
	ld b, SCREEN_HEIGHT
.row
	ld a, b
	cp SCREEN_HEIGHT - 1
	jr nc, .full_row
	cp SCREEN_HEIGHT - 8
	jr c, .full_row
	ld c, 7
.skip
	inc hl
	inc de
	dec c
	jr nz, .skip
	ld c, SCREEN_WIDTH - 7
	jr .copy
.full_row
	ld c, SCREEN_WIDTH
.copy
	ld a, [de]
	inc de
	ld [hli], a
	dec c
	jr nz, .copy
	dec b
	jr nz, .row
	ret

.LoadPals:
	ld a, [wStatsScreenFlags]
	maskbits NUM_STAT_PAGES
	ld c, a
	farcall LoadSummaryPagePals
	ld hl, wStatsScreenFlags
	set STATS_SCREEN_ANIMATE_MON, [hl]
	ret

.PageTilemap:
	ld a, [wStatsScreenFlags]
	maskbits NUM_STAT_PAGES
	ld hl, .Jumptable
	rst JumpTable
	ret

.Jumptable:
; entries correspond to *_PAGE constants
	table_width 2
	dw LoadInfoPage
	dw LoadMovesPage
	dw LoadStatsPage
	dw LoadBondPage
	assert_table_length NUM_STAT_PAGES

StatsScreen_BeginPageChange:
	ldh a, [hCGB]
	and a
	ret z
	xor a
	ldh [hBGMapMode], a
	hlcoord 8, 1
	lb bc, 10, 12
	call ClearBox
	hlcoord 9, 11
	lb bc, 1, 11
	call ClearBox
	hlcoord 1, 12
	lb bc, 1, 6
	call ClearBox
	hlcoord 0, 13
	lb bc, 5, SCREEN_WIDTH
	call ClearBox
	ld a, [wStatsScreenFlags]
	and STAT_PAGE_MASK
	ld hl, SummaryPageMaps + 2
	ld bc, SCREEN_WIDTH * SCREEN_HEIGHT
	call AddNTimes
	decoord 2, 0
	ld bc, 4
	call CopyBytes
	jp CopyTilemapAtOnce

StatsScreen_UpdatePage:
	ld a, [wStatsScreenFlags]
	and STAT_PAGE_MASK
	ld c, a
	farcall LoadSummaryPageColors
	farcall FinishSummaryPals
	call .WaitPalettes
	call StatsScreen_LoadGFX.LoadPals
	call StatsScreen_LoadGFX.PageTilemap
	farcall FinishSummaryPals
	call .WaitPalettes
	jp CopyTilemapAtOnce

.WaitPalettes:
	call DelayFrame
	ldh a, [hCGBPalUpdate]
	and a
	jr nz, .WaitPalettes
	ret

StatsScreen_BadgeAttr:
; Colour b cells at hl with palette c.
	ld de, wAttrmap - wTilemap
	add hl, de
	ld a, c
	ld c, b
	ld b, 0
	jp ByteFill

StatsScreen_PlaceTypeBar:
; Place the bar of type b at hl, coloured with palette c.
	push hl
	push bc
	farcall SetSummaryTypePal
	ld a, b
	ld e, a
	ld d, 0
	ld hl, SummaryTypeBarRows
	add hl, de
	ld a, [hl]
	ld l, a
	ld h, 0
rept 6
	add hl, hl
endr
	ld de, TypeBarsGFX
	add hl, de
	ld d, h
	ld e, l
	pop bc
	pop hl
	ld b, 4
	jr StatsScreen_PlaceBar

StatsScreen_PlaceStatusBar:
; Place the bar of status index b at hl, coloured with palette c.
	push hl
	push bc
	farcall SetSummaryStatusPal
	ld a, b
	ld l, a
	ld h, 0
rept 5
	add hl, hl
endr
	ld de, StatusBarsGFX
	add hl, de
	ld d, h
	ld e, l
	pop bc
	pop hl
	ld b, 2
	; fallthrough

StatsScreen_PlaceBar:
; Place a bar of b tiles from de at hl, using palette c. Its tiles live in
; VRAM bank 1 ($80 and up), where the text pool never goes.
	push hl
	push bc
	ld a, c
	cp 5
	jr c, .got_slot
	dec a
.got_slot
	sub 2 ; palettes 2, 3, 5, 6 -> slots 0-3
	push af
	swap a
	add a
	add a
	ld l, a
	ld h, HIGH(vTiles1)
	ld c, b
	ld b, BANK(TypeBarsGFX)
	di
	ld a, 1
	ldh [rVBK], a
	call SafeHDMATransfer
	xor a
	ldh [rVBK], a
	ei
	pop af
	add a
	add a
	add $80
	ld d, a
	pop bc
	pop hl
	push hl
	push bc
.tile
	ld a, d
	ld [hli], a
	inc d
	dec b
	jr nz, .tile
	pop bc
	pop hl
	ld de, wAttrmap - wTilemap
	add hl, de
	ld a, c
	or VRAM_BANK_1
	ld c, b
	ld b, 0
	jp ByteFill

SummaryTypeBarRows:
; entries correspond to types; the row of each type in gfx/stats/type_bars.png
	table_width 1
	db 0  ; NORMAL
	db 5  ; FIGHTING
	db 10 ; FLYING
	db 15 ; POISON
	db 1  ; GROUND
	db 6  ; ROCK
	db 7  ; BIRD
	db 11 ; BUG
	db 9  ; DARK
	db 2  ; STEEL
	assert_table_length UNUSED_TYPES
	rept UNUSED_TYPES_END - UNUSED_TYPES - 1
		db 7 ; ???
	endr
	db 7  ; CURSE_TYPE
	assert_table_length UNUSED_TYPES_END
	db 12 ; FIRE
	db 17 ; WATER
	db 3  ; GRASS
	db 8  ; ELECTRIC
	db 13 ; PSYCHIC_TYPE
	db 18 ; ICE
	db 4  ; DRAGON
	db 16 ; GHOST
	db 14 ; FAIRY
	assert_table_length TYPES_END

LoadInfoPage:
	ld de, IDNoString
	hlcoord 9, 1
	call PlaceString
	hlcoord 12, 1
	lb bc, PRINTNUM_LEADINGZEROS | 2, 5
	ld de, wTempMonID
	call PrintNum
	call .PlaceStatus

	ld hl, StatsScreenNicknamePointers
	call GetNicknamePointer
	call CopyNickname
	hlcoord 9, 3
	call PlaceString
	hlcoord 9, 4
	ld a, "/"
	ld [hli], a
	ld a, [wBaseSpecies]
	ld [wNamedObjectIndex], a
	call GetPokemonName
	call PlaceString

	ld de, OTString
	hlcoord 9, 6
	call PlaceString
	ld hl, StatsScreenOTNamePointers
	call GetNicknamePointer
	call CopyNickname
	farcall CorrectNickErrors
	hlcoord 12, 6
	call PlaceString

	ld a, [wBaseSpecies]
	ld [wCurSpecies], a
	call GetBaseData
	ld a, [wBaseType1]
	ld b, a
	ld c, 2
	hlcoord 9, 8
	call StatsScreen_PlaceTypeBar
	ld a, [wBaseType1]
	ld b, a
	ld a, [wBaseType2]
	cp b
	jr z, .item
	ld b, a
	ld c, 3
	hlcoord 14, 8
	call StatsScreen_PlaceTypeBar
.item
	ld de, .ItemString
	hlcoord 9, 10
	call PlaceString
	call .GetItemName
	hlcoord 9, 11
	ld a, "/"
	ld [hli], a
	call PlaceString

	ld de, .InfoTabString
	hlcoord 1, 12
	call PlaceString
	call .PlaceLocation
	jp .PlaceMetLevel

.PlaceStatus:
	ld a, [wTempMonPokerusStatus]
	and $f
	ld b, 5 ; PKRS
	jr nz, .place_status
	ld a, [wMonType]
	cp BOXMON
	ret z
	ld hl, wTempMonHP
	ld a, [hli]
	or [hl]
	ld b, 6 ; FNT
	jr z, .place_status
	ld a, [wTempMonStatus]
	ld b, 0 ; PSN
	bit PSN, a
	jr nz, .place_status
	inc b ; PAR
	bit PAR, a
	jr nz, .place_status
	inc b ; SLP
	push af
	and SLP_MASK
	jr nz, .sleeping
	pop af
	inc b ; FRZ
	bit FRZ, a
	jr nz, .place_status
	inc b ; BRN
	bit BRN, a
	ret z
	jr .place_status
.sleeping
	pop af
.place_status
	ld c, 6
	hlcoord 17, 1
	jp StatsScreen_PlaceStatusBar

.GetItemName:
	ld de, .ThreeDashes
	ld a, [wTempMonItem]
	and a
	ret z
	ld b, a
	farcall TimeCapsule_ReplaceTeruSama
	ld a, b
	ld [wNamedObjectIndex], a
	jp GetItemName

.PlaceLocation:
	ld a, [wTempMonCaughtLocation]
	and CAUGHT_LOCATION_MASK
	ld de, .UnknownString
	jr z, .place_location
	cp LANDMARK_EVENT
	ld de, .EventString
	jr z, .place_location
	cp LANDMARK_GIFT
	jr z, .place_location
	ld e, a
	farcall GetLandmarkName
	ld de, wStringBuffer1
.place_location
	hlcoord 1, 14
	jp PlaceString

.PlaceMetLevel:
	ld a, [wTempMonCaughtLevel]
	and CAUGHT_LEVEL_MASK
	ret z
	cp CAUGHT_EGG_LEVEL
	jr nz, .got_level
	ld a, EGG_LEVEL
.got_level
	ld [wTextDecimalByte], a
	ld de, .MetString
	hlcoord 1, 16
	call PlaceString
	hlcoord 7, 16
	ld [hl], "<LV>"
	inc hl
	ld de, wTextDecimalByte
	lb bc, PRINTNUM_LEFTALIGN | 1, 3
	jp PrintNum

.InfoTabString:
	db "INFO@"
.ItemString:
	db "Item@"
.ThreeDashes:
	db "---@"
.UnknownString:
	db "Unknown@"
.EventString:
	db "Event@"
.MetString:
	db "Met at@"

LoadMovesPage:
	ld a, [wMenuCursorY]
	push af
	xor a
	ld [wMenuCursorY], a
.loop
	ld a, [wMenuCursorY]
	ld c, a
	ld b, 0
	ld hl, wTempMonMoves
	add hl, bc
	ld a, [hl]
	and a
	jr z, .empty
	call .PlaceMove
	jr .next
.empty
	call .RowCoord
	ld de, .EmptyString
	call PlaceString
.next
	ld hl, wMenuCursorY
	inc [hl]
	ld a, [hl]
	cp NUM_MOVES
	jr c, .loop
	pop af
	ld [wMenuCursorY], a
	jp StatsScreen_PlaceMovesText

.RowCoord:
; hl = column 10 of the first row of the move slot in wMenuCursorY
	ld a, [wMenuCursorY]
	hlcoord 10, 1
	ld bc, SCREEN_WIDTH * 3
	jp AddNTimes

.PlaceMove:
	ld [wNamedObjectIndex], a
	push af
	call GetMoveName
	call .RowCoord
	call PlaceString
	pop af
	ld de, wStringBuffer1
	call GetMoveData
	call .RowCoord
	ld de, SCREEN_WIDTH
	add hl, de
	ld a, [wMenuCursorY]
	add 2
	cp 4
	jr c, .got_slot
	inc a
.got_slot
	ld c, a
	ld a, [wStringBuffer1 + MOVE_TYPE]
	ld b, a
	call StatsScreen_PlaceTypeBar
	farcall GetMaxPPOfMove
	ld a, [wMenuCursorY]
	ld c, a
	ld b, 0
	ld hl, wTempMonPP
	add hl, bc
	ld a, [hl]
	and PP_MASK
	ld [wStringBuffer2], a
	call .RowCoord
	ld bc, SCREEN_WIDTH + 5
	add hl, bc
	ld de, wStringBuffer2
	lb bc, 1, 2
	call PrintNum
	ld a, "/"
	ld [hli], a
	ld de, wTempPP
	lb bc, 1, 2
	jp PrintNum

.PlaceMoveInfo:
; Power and accuracy of the selected move, on the tab.
	ld a, [wSummaryMoveCursor]
	ld c, a
	ld b, 0
	ld hl, wTempMonMoves
	add hl, bc
	ld a, [hl]
	and a
	ret z
	ld de, wStringBuffer1
	call GetMoveData
	ld hl, wStringBuffer2
	ld a, [wStringBuffer1 + MOVE_POWER]
	and a
	jr nz, .has_power
	ld a, "-"
	ld [hli], a
	jr .power_done
.has_power
	ld de, wStringBuffer1 + MOVE_POWER
	lb bc, PRINTNUM_LEFTALIGN | 1, 3
	call PrintNum
.power_done
	ld a, "P"
	ld [hli], a
	ld a, "/"
	ld [hli], a
	ld a, [wStringBuffer1 + MOVE_ACC]
	and a
	jr nz, .has_acc
	ld a, "-"
	ld [hli], a
	jr .acc_done
.has_acc
	push hl
	ld l, a
	ld h, 0
	inc hl
	xor a
	ldh [hMultiplicand + 0], a
	ld a, h
	ldh [hMultiplicand + 1], a
	ld a, l
	ldh [hMultiplicand + 2], a
	ld a, 100
	ldh [hMultiplier], a
	call Multiply
	ld a, 255
	ldh [hDivisor], a
	ld b, 4
	call Divide
	ldh a, [hQuotient + 3]
	ld [wTextDecimalByte], a
	pop hl
	ld de, wTextDecimalByte
	lb bc, PRINTNUM_LEFTALIGN | 1, 3
	call PrintNum
.acc_done
	ld [hl], "@"
	ld de, wStringBuffer2
	hlcoord 1, 12
	jp PlaceString

.EmptyString:
	db "-@"
.PPString:
	db "PP@"
.PressAString:
	db "Press A for move info@"
.StartString:
	db "START to relearn moves@"
.MovesTabString:
	db "MOVES@"

StatsScreen_PlaceMovesText:
; The tab and bottom text of the Moves page, which depend on the mode.
	ld hl, wStatsScreenFlags
	bit STATS_SCREEN_MOVE_SELECT, [hl]
	jr nz, .select
	ld de, LoadMovesPage.MovesTabString
	hlcoord 1, 12
	call PlaceString
	ld de, LoadMovesPage.PressAString
	hlcoord 1, 14
	call PlaceString
	ld de, LoadMovesPage.StartString
	hlcoord 1, 16
	jp PlaceString

.select
	call LoadMovesPage.PlaceMoveInfo
	ld a, [wSummaryMoveCursor]
	ld c, a
	ld b, 0
	ld hl, wTempMonMoves
	add hl, bc
	ld a, [hl]
	ld [wCurSpecies], a
	hlcoord 1, 14
	predef PrintMoveDescription
	ld a, [wSummaryMoveCursor]
	hlcoord 8, 1
	ld bc, SCREEN_WIDTH * 3
	call AddNTimes
	ld [hl], "▶"
	ret

StatsScreen_RefreshMovesText:
; Redraw only what changes with the selection. The old text is cleared
; and shown first so that new pool tiles never overwrite visible ones.
	xor a
	ldh [hBGMapMode], a
	ld a, " "
	hlcoord 8, 1
	ld [hl], a
	hlcoord 8, 4
	ld [hl], a
	hlcoord 8, 7
	ld [hl], a
	hlcoord 8, 10
	ld [hl], a
	hlcoord 1, 12
	lb bc, 1, 6
	call ClearBox
	hlcoord 1, 14
	lb bc, 3, 18
	call ClearBox
	call CopyTilemapAtOnce
	call StatsScreen_PlaceMovesText
	jp CopyTilemapAtOnce

LoadStatsPage:
	ld a, [wStatsScreenFlags]
	and STAT_SUBMODE_MASK
	jr nz, .sub_title
	hlcoord 9, 1
	ld b, 0
	predef DrawPlayerHP
	hlcoord 9, 1
	ld b, 9
	ld c, 2
	call StatsScreen_BadgeAttr
	jr .labels

.sub_title
	ld de, .HPString
	hlcoord 9, 1
	call PlaceString
.labels
	ld de, .AttackString
	hlcoord 9, 3
	call PlaceString
	ld de, .DefenseString
	hlcoord 9, 5
	call PlaceString
	ld de, .SpAtkString
	hlcoord 9, 7
	call PlaceString
	ld de, .SpDefString
	hlcoord 9, 9
	call PlaceString
	ld de, .SpeedString
	hlcoord 9, 11
	call PlaceString
	ld a, [wStatsScreenFlags]
	and STAT_SUBMODE_MASK
	jr nz, .sub_values
	hlcoord 15, 3
	ld de, wTempMonAttack
	call .PrintStat
	ld de, wTempMonDefense
	call .PrintStat
	ld de, wTempMonSpclAtk
	call .PrintStat
	ld de, wTempMonSpclDef
	call .PrintStat
	ld de, wTempMonSpeed
	call .PrintStat
	ld de, .StatsTabString
	jr .bottom

.sub_values
	cp STAT_SUBMODE_EVS
	jr z, .evs
	call .PlaceDVs
	ld de, .DVsTabString
	jr .bottom

.evs
	call .PlaceEVs
	ld de, .EVsTabString
.bottom
	hlcoord 1, 12
	call PlaceString
	hlcoord 1, 14
	call PlaceString
	hlcoord 13, 14
	lb bc, 3, 7
	ld de, wTempMonExp
	call PrintNum
	ld de, .ToStr
	hlcoord 1, 16
	call PlaceString
	hlcoord 3, 16
	call .PrintNextLevel
	call .CalcExpToNextLevel
	hlcoord 13, 16
	lb bc, 3, 7
	ld de, wExpToNextLevel
	call PrintNum
	hlcoord 11, 17
	ld a, [wTempMonLevel]
	ld b, a
	ld de, wTempMonExp + 2
	predef FillInExpBar
	hlcoord 10, 17
	ld [hl], $40 ; left exp bar end cap
	hlcoord 19, 17
	ld [hl], $41 ; right exp bar end cap
	hlcoord 10, 17
	ld b, 10
	ld c, 3
	jp StatsScreen_BadgeAttr

.PrintStat:
	push hl
	lb bc, 2, 3
	call PrintNum
	pop hl
	ld bc, SCREEN_WIDTH * 2
	add hl, bc
	ret

.PlaceDVs:
	ld hl, wTempMonDVs
	ld a, [hli]
	ld b, a
	ld a, [hl]
	ld c, a
; the HP DV is made of the lowest bit of each other DV
	ld a, b
	and $10
	srl a
	ld d, a
	ld a, b
	and 1
	add a
	add a
	or d
	ld d, a
	ld a, c
	and $10
	swap a
	add a
	or d
	ld d, a
	ld a, c
	and 1
	or d
	hlcoord 15, 1
	call .PrintDV
	ld a, b
	swap a
	and $f
	call .PrintDV
	ld a, b
	and $f
	call .PrintDV
	ld a, c
	and $f
	call .PrintDV
	ld a, c
	and $f
	call .PrintDV
	ld a, c
	swap a
	and $f
.PrintDV:
	push bc
	push hl
	ld [wStringBuffer2], a
	ld de, wStringBuffer2
	lb bc, 1, 2
	call PrintNum
	pop hl
	ld de, SCREEN_WIDTH * 2
	add hl, de
	pop bc
	ret

.PlaceEVs:
	hlcoord 15, 1
	ld de, wTempMonHPEV
	call .PrintEV
	ld de, wTempMonAtkEV
	call .PrintEV
	ld de, wTempMonDefEV
	call .PrintEV
	ld de, wTempMonSpclAtkEV
	call .PrintEV
	ld de, wTempMonSpclDefEV
	call .PrintEV
	ld de, wTempMonSpdEV
.PrintEV:
	push hl
	lb bc, 1, 3
	call PrintNum
	pop hl
	ld bc, SCREEN_WIDTH * 2
	add hl, bc
	ret

.PrintNextLevel:
	ld a, [wTempMonLevel]
	push af
	cp MAX_LEVEL
	jr z, .AtMaxLevel
	inc a
	ld [wTempMonLevel], a
.AtMaxLevel:
	call PrintLevel
	pop af
	ld [wTempMonLevel], a
	ret

.CalcExpToNextLevel:
	ld a, [wTempMonLevel]
	cp MAX_LEVEL
	jr z, .AlreadyAtMaxLevel
	inc a
	ld d, a
	farcall CalcExpAtLevel
	ld hl, wTempMonExp + 2
	ldh a, [hQuotient + 3]
	sub [hl]
	dec hl
	ld [wExpToNextLevel + 2], a
	ldh a, [hQuotient + 2]
	sbc [hl]
	dec hl
	ld [wExpToNextLevel + 1], a
	ldh a, [hQuotient + 1]
	sbc [hl]
	ld [wExpToNextLevel], a
	ret

.AlreadyAtMaxLevel:
	ld hl, wExpToNextLevel
	xor a
	ld [hli], a
	ld [hli], a
	ld [hl], a
	ret

.StatsTabString:
	db "STATS@"
.DVsTabString:
	db "DVS@"
.EVsTabString:
	db "EVS@"
.HPString:
	db "HP@"
.AttackString:
	db "ATTACK@"
.DefenseString:
	db "DEFENSE@"
.SpAtkString:
	db "SP.ATK@"
.SpDefString:
	db "SP.DEF@"
.SpeedString:
	db "SPEED@"
.ExpPointStr:
	db "EXP. POINTS@"
.ToStr:
	db "TO@"

LoadBondPage:
; Draw the fixed sections first: if the text pool ever runs out, the matchup
; lists are the least important thing to lose.
	call .DrawFriendship
	call .DrawEggGroups
	call .DrawMatchupColumns
	ret

.DrawMatchupColumns:
	ld a, [wBaseSpecies]
	ld [wCurSpecies], a
	call GetBaseData
	ld de, .AtkString
	hlcoord 8, 1
	call PlaceString
	ld d, 1 ; ATK
	ld e, 8
	call .PlaceMatchupColumn

	ld de, .DefString
	hlcoord 14, 1
	call PlaceString
	ld d, 0 ; DEF
	ld e, 14
	jp .PlaceMatchupColumn

.DrawEggGroups:
	ld de, .EggString
	hlcoord 1, 16
	call PlaceString
	ld h, b
	ld l, c
	ld a, [wBaseSpecies]
	ld [wCurSpecies], a
	call GetBaseData
	ld a, [wBaseEggGroups]
	and $f
	push af
	call .PlaceEggGroup
	ld h, b
	ld l, c
	pop af
	ld b, a
	ld a, [wBaseEggGroups]
	swap a
	and $f
	ret z
	cp b
	ret z
	ld a, "/"
	ld [hli], a
	ld a, [wBaseEggGroups]
	swap a
	and $f
	jp .PlaceEggGroup

.DrawFriendship:
	ld de, .BondTabString
	hlcoord 1, 12
	call PlaceString
	ld de, .FriendshipString
	hlcoord 1, 14
	call PlaceString
	hlcoord 16, 14
	lb bc, 1, 3
	ld de, wTempMonHappiness
	call PrintNum

; 8-cell bar, one cell per 32 happiness points, with a partial cell.
	hlcoord 9, 15
	ld a, $40 ; left end cap
	ld [hl], a
	hlcoord 18, 15
	ld a, $41 ; right end cap
	ld [hl], a
	ld a, [wTempMonHappiness]
	ld b, a
	srl b
	srl b
	srl b
	srl b
	srl b
	ld a, [wTempMonHappiness]
	and %11111
	srl a
	srl a
	ld c, a
	hlcoord 10, 15
	ld d, 8
.bar_loop
	ld a, b
	and a
	jr z, .bar_partial
	ld a, $6a ; full HP bar
	ld [hli], a
	dec b
	dec d
	jr nz, .bar_loop
	jr .bar_done
.bar_partial
	ld a, c
	and a
	jr z, .bar_empty
	add $62 ; partial HP bar
	ld [hli], a
	xor a
	ld c, a
	dec d
	jr z, .bar_done
.bar_empty
	ld a, $62 ; empty HP bar
	ld [hli], a
	dec d
	jr nz, .bar_empty
.bar_done
	ret

.PlaceEggGroup:
; a = egg group, hl = destination
	and a
	ret z
	dec a
	push hl
	ld hl, .EggGroupNames
	call GetNthString
	ld d, h
	ld e, l
	pop hl
	jp PlaceString

.PlaceMatchupColumn:
; d = mode (0 = DEF, 1 = ATK), e = column x
	ld a, e
	ld [wTextPoolSpare], a
; bit 0: mode, bit 1: pass (0 = weaknesses, 1 = everything else)
	ld a, d
	ld [wTextPoolSpare + 1], a
	ld b, 2 ; row
.pass_loop
	ld c, NUM_TYPES
.type_loop
	ld a, NUM_TYPES
	sub c
	push bc
	ld c, a
	ld b, 0
	ld hl, PokedexTypeSearchConversionTable
	add hl, bc
	ld a, BANK(PokedexTypeSearchConversionTable)
	call GetFarByte
	pop bc
	call .GetQuarters
	cp 4
	jr z, .next
	cp 5
	jr nc, .high
; immune or resisted: only on the second pass
	ld a, [wTextPoolSpare + 1]
	bit 1, a
	jr z, .next
	jr .print
.high
	ld a, [wTextPoolSpare + 1]
	bit 1, a
	jr nz, .next
.print
	push af
	ld a, b
	cp 7
	jr nc, .overflow
	pop af
	push bc
	call .PlaceMatchupEntry
	pop bc
	inc b
	jr .next
.overflow
; no room for more entries: mark the next row
	pop af
	ld a, [wTextPoolSpare]
	ld c, a
	call Coord2Tile
	ld a, "…"
	newfarcall TextPoolPlaceChar
	ret
.next
	dec c
	jr nz, .type_loop
	ld a, [wTextPoolSpare + 1]
	add a, 2
	ld [wTextPoolSpare + 1], a
	cp 4
	jr c, .pass_loop
	ret

.PlaceMatchupEntry:
; a = quarters, b = row, [wTextPoolSpare] = x
	push af
	push bc
	ld a, [wTextPoolSpare]
	ld c, a
	call Coord2Tile
	pop bc
	pop af
	call .GetMarker
	newfarcall TextPoolPlaceChar
	ld a, " "
	newfarcall TextPoolPlaceChar
	push hl
	ld a, NUM_TYPES
	sub c
	ld hl, .TypeNames
	call GetNthString
	ld d, h
	ld e, l
	pop hl
.name_loop
	ld a, [de]
	cp "@"
	ret z
	newfarcall TextPoolPlaceChar
	inc de
	jr .name_loop

.GetMarker:
	cp 16
	jr z, .m4
	cp 8
	jr z, .m2
	and a
	jr z, .m0
	ld a, "/"
	ret
.m4
	ld a, "4"
	ret
.m2
	ld a, "2"
	ret
.m0
	ld a, "0"
	ret

.GetQuarters:
; a = type, returns a = quarters (0, 1, 2, 4, 8 or 16); preserves bc, de
	push bc
	push de
	ld c, a
	ld a, [wTextPoolSpare + 1]
	bit 0, a
	jr nz, .atk

; DEF: multiply the matchups of both types (neutral is 4 quarters)
	ld a, [wBaseType1]
	ld b, a
	ld a, c
	call .GetMatchupTenths
	call .TenthsToQuarters
	push af
	ld a, [wBaseType1]
	ld b, a
	ld a, [wBaseType2]
	cp b
	jr z, .def_same
	ld a, c
	call .GetMatchupTenths
	call .TenthsToQuarters
	jr .def_combine
.def_same
	ld a, 4
.def_combine
	ldh [hMultiplier], a
	pop af
	ldh [hMultiplicand + 2], a
	xor a
	ldh [hMultiplicand + 0], a
	ldh [hMultiplicand + 1], a
	call Multiply
	ldh a, [hProduct + 3]
	srl a
	srl a
	jr .done

.atk
; ATK: the best of the two types
	ld a, [wBaseType1]
	ld b, a
	ld a, c
	call .GetMatchupTenths
	call .TenthsToQuarters
	ld d, a
	ld a, [wBaseType2]
	ld b, a
	ld a, c
	call .GetMatchupTenths
	call .TenthsToQuarters
	cp d
	jr nc, .done
	ld a, d
.done
	pop de
	pop bc
	ret

.TenthsToQuarters:
	cp 20
	jr z, .tq8
	cp 5
	jr z, .tq2
	cp 10
	jr z, .tq4
	xor a
	ret
.tq8
	ld a, 8
	ret
.tq2
	ld a, 2
	ret
.tq4
	ld a, 4
	ret

.GetMatchupTenths:
; a = attacker, b = defender; returns a = multiplier in tenths; preserves bc, de
	push bc
	push de
	push hl
	ld c, a
	ld d, b
	ld hl, TypeMatchups
.loop
	ld a, BANK(TypeMatchups)
	call GetFarByte
	inc hl
	cp -1
	jr z, .end
	cp -2
	jr z, .loop
	cp c
	jr nz, .skip
	ld a, BANK(TypeMatchups)
	call GetFarByte
	cp d
	jr z, .matched
.skip
	inc hl
	inc hl
	jr .loop
.matched
	inc hl
	ld a, BANK(TypeMatchups)
	call GetFarByte
	jr .got
.end
	ld a, 10
.got
	ld b, a
	ld a, b
	pop hl
	pop de
	pop bc
	ret

.AtkString:
	db "ATK@"
.DefString:
	db "DEF@"
.EggString:
	db "EGG @"
.FriendshipString:
	db "FRIENDSHIP@"
.BondTabString:
	db "BOND@"

; names in PokedexTypeSearchConversionTable order, short enough for a
; six-tile column with a marker in front
.TypeNames:
	db "NORMAL@"
	db "FIRE@"
	db "WATER@"
	db "GRASS@"
	db "ELECT@"
	db "ICE@"
	db "FIGHT@"
	db "POISON@"
	db "GROUND@"
	db "FLYING@"
	db "PSYCH@"
	db "BUG@"
	db "ROCK@"
	db "GHOST@"
	db "DRAGON@"
	db "DARK@"
	db "STEEL@"
	db "FAIRY@"

.EggGroupNames:
	db "MONSTER@"
	db "WATER 1@"
	db "BUG@"
	db "FLYING@"
	db "FIELD@"
	db "FAIRY@"
	db "GRASS@"
	db "HUMAN-LIKE@"
	db "WATER 3@"
	db "MINERAL@"
	db "AMORPHOUS@"
	db "WATER 2@"
	db "DITTO@"
	db "DRAGON@"
	db "UNDISCOVERED@"

IDNoString:
	db "<ID>№.@"

OTString:
	db "OT/@"

StatsScreen_PlaceFrontpic:
	ld hl, wTempMonDVs
	predef GetUnownLetter
	call StatsScreen_GetAnimationParam
	jr c, .egg
	and a
	jr z, .no_cry
	jr .cry

.egg
	jp .AnimateEgg

.no_cry
	jp .AnimateMon

.cry
	call .AnimateMon
	ld a, [wCurPartySpecies]
	call PlayMonCry2
	ret

.AnimateMon:
	ld hl, wStatsScreenFlags
	set STATS_SCREEN_ANIMATE_MON, [hl]
	ld a, [wCurPartySpecies]
	call GetPokemonIndexFromID
	ld a, l
	cp LOW(UNOWN)
	ld a, h
	hlcoord 0, 2
	jp nz, PrepMonFrontpic
	if HIGH(UNOWN) == 0
		and a
	elif HIGH(UNOWN) == 1
		dec a
	else
		cp HIGH(UNOWN)
	endc
	jp nz, PrepMonFrontpic
	xor a
	ld [wBoxAlignment], a
	jp _PrepMonFrontpic

.AnimateEgg:
	ld a, [wCurPartySpecies]
	push hl
	call GetPokemonIndexFromID
	ld a, l
	cp LOW(UNOWN)
	ld a, h
	pop hl
	jr nz, .not_unown_egg
	if HIGH(UNOWN) == 0
		and a
	elif HIGH(UNOWN) == 1
		dec a
	else
		cp HIGH(UNOWN)
	endc
	jr z, .unownegg
.not_unown_egg
	ld a, TRUE
	ld [wBoxAlignment], a
	jr .get_animation
.unownegg
	xor a
	ld [wBoxAlignment], a
	; fallthrough

.get_animation
	ld a, [wCurPartySpecies]
	call IsAPokemon
	ret c
	call StatsScreen_LoadTextboxSpaceGFX
	ld de, vTiles2 tile $00
	predef GetAnimatedFrontpic
	hlcoord 0, 2
	ld d, $0
	ld e, ANIM_MON_MENU
	predef LoadMonAnimation
	ld hl, wStatsScreenFlags
	set STATS_SCREEN_ANIMATE_EGG, [hl]
	ret

StatsScreen_GetAnimationParam:
	ld a, [wMonType]
	ld hl, .Jumptable
	rst JumpTable
	ret

.Jumptable:
	dw .PartyMon
	dw .OTPartyMon
	dw .BoxMon ; unused
	dw .Tempmon ; unused
	dw .Wildmon
	dw .Buffermon

.PartyMon:
	ld a, [wCurPartyMon]
	ld hl, wPartyMon1
	ld bc, PARTYMON_STRUCT_LENGTH
	call AddNTimes
	ld b, h
	ld c, l
	jr .CheckEggFaintedFrzSlp

.OTPartyMon:
	xor a
	ret

.BoxMon:
.Buffermon
.Tempmon:
	ld bc, wTempMonSpecies
	jr .CheckEggFaintedFrzSlp ; utterly pointless

.CheckEggFaintedFrzSlp:
	ld a, [wCurPartySpecies]
	cp EGG
	jr z, .egg
	call CheckFaintedFrzSlp
	jr c, .FaintedFrzSlp
.egg
	xor a
	scf
	ret

.Wildmon:
	ld a, $1
	and a
	ret

.FaintedFrzSlp:
	xor a
	ret

StatsScreen_LoadTextboxSpaceGFX:
	nop
	push hl
	push de
	push bc
	push af
	call DelayFrame
	ldh a, [rVBK]
	push af
	ld a, $1
	ldh [rVBK], a
	ld de, TextboxSpaceGFX
	lb bc, BANK(TextboxSpaceGFX), 1
	ld hl, vTiles2 tile " "
	call Get2bpp
	pop af
	ldh [rVBK], a
	pop af
	pop bc
	pop de
	pop hl
	ret

StatsScreenSpaceGFX: ; unreferenced
INCBIN "gfx/font/space.2bpp"

EggStatsScreen:
	xor a
	ldh [hBGMapMode], a
	ld hl, wCurHPPal
	call SetHPPal
	ld b, SCGB_STATS_SCREEN_HP_PALS
	call GetSGBLayout
	call StatsScreen_PlaceHorizontalDivider
	ld de, EggString
	hlcoord 8, 1
	call PlaceString
	ld de, IDNoString
	hlcoord 8, 3
	call PlaceString
	ld de, OTString
	hlcoord 8, 5
	call PlaceString
	ld de, FiveQMarkString
	hlcoord 11, 3
	call PlaceString
	ld de, FiveQMarkString
	hlcoord 11, 5
	call PlaceString
if DEF(_DEBUG)
	ld de, .PushStartString
	hlcoord 8, 17
	call PlaceString
	jr .placed_push_start

.PushStartString:
	db "▶PUSH START.@"

.placed_push_start
endc
	ld a, [wTempMonHappiness] ; egg status
	ld de, EggSoonString
	cp $6
	jr c, .picked
	ld de, EggCloseString
	cp $b
	jr c, .picked
	ld de, EggMoreTimeString
	cp $29
	jr c, .picked
	ld de, EggALotMoreTimeString
.picked
	hlcoord 1, 9
	call PlaceString
	ld hl, wStatsScreenFlags
	set STATS_SCREEN_ANIMATE_MON, [hl]
	call SetDefaultBGPAndOBP
	call DelayFrame
	hlcoord 0, 0
	call PrepMonFrontpic
	farcall HDMATransferTilemapToWRAMBank3
	call StatsScreen_AnimateEgg

	ld a, [wTempMonHappiness]
	cp 6
	ret nc
	ld de, SFX_2_BOOPS
	call PlaySFX
	ret

EggString:
	db "EGG@"

FiveQMarkString:
	db "?????@"

EggSoonString:
	db   "It's making sounds"
	next "inside. It's going"
	next "to hatch soon!@"

EggCloseString:
	db   "It moves around"
	next "inside sometimes."
	next "It must be close"
	next "to hatching.@"

EggMoreTimeString:
	db   "Wonder what's"
	next "inside? It needs"
	next "more time, though.@"

EggALotMoreTimeString:
	db   "This EGG needs a"
	next "lot more time to"
	next "hatch.@"

StatsScreen_AnimateEgg:
	call StatsScreen_GetAnimationParam
	ret nc
	ld a, [wTempMonHappiness]
	ld e, $7
	cp 6
	jr c, .animate
	ld e, $8
	cp 11
	jr c, .animate
	ret

.animate
	push de
	ld a, $1
	ld [wBoxAlignment], a
	call StatsScreen_LoadTextboxSpaceGFX
	ld de, vTiles2 tile $00
	predef GetAnimatedFrontpic
	pop de
	hlcoord 0, 0
	ld d, $0
	predef LoadMonAnimation
	ld hl, wStatsScreenFlags
	set STATS_SCREEN_ANIMATE_EGG, [hl]
	ret

CopyNickname:
	ld de, wStringBuffer1
	ld bc, MON_NAME_LENGTH
	push de
	call CopyBytes
	pop de
	ret

GetNicknamePointer:
	ld a, [wMonType]
	add a
	ld c, a
	ld b, 0
	add hl, bc
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, [wMonType]
	cp BUFFERMON
	ret z
	ld a, [wCurPartyMon]
	jp SkipNames

CheckFaintedFrzSlp:
	ld hl, MON_HP
	add hl, bc
	ld a, [hli]
	or [hl]
	jr z, .fainted_frz_slp
	ld hl, MON_STATUS
	add hl, bc
	ld a, [hl]
	and 1 << FRZ | SLP_MASK
	jr nz, .fainted_frz_slp
	and a
	ret

.fainted_frz_slp
	scf
	ret
