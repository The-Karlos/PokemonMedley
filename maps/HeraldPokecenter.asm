	object_const_def
	const HERALD_PC_NURSE
	const HERALD_PC_LASS
	const HERALD_PC_GRANNY

HeraldPokecenter_MapScripts:
	def_scene_scripts

	def_callbacks

HeraldPCNurseScript:
	jumpstd PokecenterNurseScript

HeraldPCLassScript:
	jumptextfaceplayer HeraldPCLassText

HeraldPCGrannyScript:
	jumptextfaceplayer HeraldPCGrannyText

HeraldPCBookshelfScript:
	jumptext HeraldPCBookshelfText

HeraldPCLassText:
	text "Hehehe... I wrote on that"
	line "pompous old man's sign."

	para "I just wanted to buy some"
	line "berries,"

	para "but his lecture got on my"
	line "nerves!"
	done

HeraldPCGrannyText:
	text "Back before this BATTLE"
	line "CONFERENCE came about,"
	cont "there"

	para "weren't as many towns"
	line "here."

	para "Some of them were made"
	line "just for this new"
	cont "tournament!"
	done

HeraldPCBookshelfText:
	text "Magazines to relax with"
	line "after a long day out."
	done

HeraldPokecenter_MapEvents:
	db 0, 0 ; filler

	def_warp_events
	warp_event 6,  7, HERALD_COVE, 3
	warp_event 7,  7, HERALD_COVE, 3

	def_coord_events

	def_bg_events
	bg_event 0,  1, BGEVENT_READ, HeraldPCBookshelfScript
	bg_event 1,  1, BGEVENT_READ, HeraldPCBookshelfScript

	def_object_events
	object_event  6,  1, SPRITE_NURSE, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_RED, OBJECTTYPE_SCRIPT, 0, HeraldPCNurseScript, -1
	object_event  2,  4, SPRITE_LASS, SPRITEMOVEDATA_WANDER, 0, 0, -1, -1, COLOR_RED, OBJECTTYPE_SCRIPT, 0, HeraldPCLassScript, -1
	object_event  9,  5, SPRITE_GRANNY, SPRITEMOVEDATA_STANDING_RIGHT, 0, 0, -1, -1, COLOR_BROWN, OBJECTTYPE_SCRIPT, 0, HeraldPCGrannyScript, -1
