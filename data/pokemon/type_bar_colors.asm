; Colours of the type bars on the summary screen (gfx/stats/type_bars.png).
; Edit the RGB values freely (each channel 0-31).
; Each type has two colours: the MAIN colour is the body of the bar, and the
; SECONDARY colour is the shaded/second half of the bar. Bars that have no
; shaded half in the art (e.g. NORMAL) ignore their secondary colour.
; The bar text and corners are always white.
; Entries correspond to types (see constants/type_constants.asm).

SummaryTypeBarColors:
	table_width 4
	;  main            secondary
	RGB 18, 18, 14 ;   NORMAL
	RGB 13, 13, 10
	RGB 24, 08, 06 ;   FIGHTING
	RGB 17, 05, 04
	RGB 14, 16, 28 ;   FLYING
	RGB 09, 11, 22
	RGB 20, 08, 20 ;   POISON
	RGB 14, 05, 14
	RGB 24, 20, 10 ;   GROUND
	RGB 17, 13, 06
	RGB 18, 16, 08 ;   ROCK
	RGB 13, 11, 05
	RGB 14, 16, 28 ;   BIRD (unused)
	RGB 09, 11, 22
	RGB 15, 19, 04 ;   BUG
	RGB 10, 14, 02
	RGB 11, 08, 07 ;   DARK
	RGB 06, 04, 04
	RGB 16, 16, 19 ;   STEEL
	RGB 11, 11, 14
	assert_table_length UNUSED_TYPES
	rept UNUSED_TYPES_END - UNUSED_TYPES - 1
		RGB 14, 16, 16 ; ??? (unused type ids)
		RGB 09, 11, 11
	endr
	RGB 14, 16, 16 ;   ??? (CURSE_TYPE)
	RGB 09, 11, 11
	assert_table_length UNUSED_TYPES_END
	RGB 30, 08, 05 ;   FIRE
	RGB 31, 17, 04
	RGB 10, 16, 30 ;   WATER
	RGB 06, 10, 24
	RGB 09, 21, 07 ;   GRASS
	RGB 05, 15, 04
	RGB 25, 20, 02 ;   ELECTRIC
	RGB 19, 14, 01
	RGB 30, 10, 17 ;   PSYCHIC
	RGB 23, 06, 12
	RGB 11, 22, 24 ;   ICE
	RGB 07, 16, 19
	RGB 12, 07, 28 ;   DRAGON
	RGB 24, 08, 06
	RGB 14, 10, 18 ;   GHOST
	RGB 09, 06, 13
	RGB 28, 14, 24 ;   FAIRY
	RGB 21, 09, 18
	assert_table_length TYPES_END
