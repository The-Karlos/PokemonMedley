CloseTextWithWeather::
	ldh a, [hOAMUpdate]
	push af
	ld a, [wOverworldWeatherTransition]
	push af
	ld a, OVERWORLD_WEATHER_TRANSITION_ACTIVE
	ld [wOverworldWeatherTransition], a
	ld a, 1
	ldh [hOAMUpdate], a

	call ClearWindowData
	xor a
	ldh [hBGMapMode], a
	call LoadOverworldTilemapAndAttrmapPals
	call HDMATransferTilemapAndAttrmap_Menu
	ld hl, wStateFlags
	res TEXT_STATE_F, [hl]
	xor a
	ldh [hBGMapMode], a
	call SafeUpdateSprites
	ld a, $90
	ldh [hWY], a
	call UpdatePlayerSprite
	farcall InitMapNameSign
	call LoadOverworldFont

	pop af
	ld [wOverworldWeatherTransition], a
	pop af
	ldh [hOAMUpdate], a
	ld hl, wStateFlags
	res TEXT_STATE_F, [hl]
	ret

LoadOverworldFont::
	ld de, OverworldFontGFX
	ld hl, vTiles1
	lb bc, BANK(OverworldFontGFX), $80
	call Get2bpp
	ld de, OverworldFontSpaceGFX
	ld hl, vTiles2 tile " "
	lb bc, BANK(OverworldFontSpaceGFX), 1
	call Get2bpp
	ret

PUSHS
SECTION "Overworld font graphics", ROMX, ALIGN[4]

OverworldFontGFX:
INCBIN "gfx/font/overworld.2bpp"

OverworldFontSpaceGFX:
INCBIN "gfx/font/overworld_space.2bpp"
POPS
