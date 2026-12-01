Font5VWFWidths:
	table_width 1, Font5VWFWidths
	db 4 ; space
	db 6, 6, 6, 6, 6, 6, 6, 6, 4, 6, 6, 6, 6, 6, 6, 6 ; $80-$8f
	db 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 7, 6, 6, 6, 7, 5 ; $90-$9f
	db 6, 6, 6, 6, 6, 6, 6, 6, 3, 6, 6, 3, 6, 7, 6, 6 ; $a0-$af
	db 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 1, 1, 1, 1, 1, 1 ; $b0-$bf
	db 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 6, 9 ; $c0-$cf
	db 7, 6, 8, 8, 8, 8, 8, 9, 8, 9, 8, 8, 5, 8, 7, 8 ; $d0-$df
	db 6, 8, 8, 8, 8, 8, 5, 3, 3, 8, 6, 8, 7, 7, 8, 8 ; $e0-$ef
	db 7, 7, 8, 8, 5, 7, 5, 4, 5, 5, 5, 5, 5, 5, 5, 5 ; $f0-$ff
	assert_table_length LAST_VWF_CHAR - FIRST_VWF_CHAR + 1

Font5VWFCharacterGFX:
	table_width LEN_1BPP_TILE, Font5VWFCharacterGFX
INCBIN "gfx/font/space.1bpp"
INCBIN "gfx/font/font5.1bpp"
	assert_table_length LAST_VWF_CHAR - FIRST_VWF_CHAR + 1
