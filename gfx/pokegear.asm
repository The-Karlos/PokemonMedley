SECTION "Pokegear background graphics", ROMX, ALIGN[4]

TownMapGFX::
INCBIN "gfx/pokegear/town_map.2bpp"
TownMapGFXEnd::
	assert TownMapGFXEnd - TownMapGFX == $80 tiles

PokegearFrameGFX::
INCBIN "gfx/pokegear/pokegear_frame.2bpp"
PokegearFrameGFXEnd::
	assert PokegearFrameGFXEnd - PokegearFrameGFX == $30 tiles

PokegearGFX::
INCBIN "gfx/pokegear/pokegear.2bpp"
PokegearGFXEnd::
DEF POKEGEAR_GFX_TILES EQU (PokegearGFXEnd - PokegearGFX) / LEN_2BPP_TILE
	assert POKEGEAR_GFX_TILES >= $30
	assert POKEGEAR_GFX_TILES <= $4f
