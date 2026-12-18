TestHouse_MapScripts:
	def_scene_scripts
	def_callbacks

TestHouseNurseScript:
	faceplayer
	opentext
	writetext TestHouseHealQuestionText
	yesorno
	iffalse TestHouseCancel
	special HealParty
	writetext TestHouseHealDoneText
	waitbutton
	closetext
	end

TestHouseMartScript:
	faceplayer
	opentext
	pokemart MARTTYPE_HOUSE, MART_HERALD_COVE
	closetext
	end

TestHouseSwitcherScript:
	faceplayer
	opentext
	writetext TestHouseSwitchText
	yesorno
	iffalse TestHouseCancel
	closetext
	warp TEST_HOUSE_TRAINERS, 2, 6
	end

TestHouseCancel:
	closetext
	end

TestHousePokemonScript:
	faceplayer
	opentext
	writetext TestHousePokemonText
	yesorno
	iftrue TestHouseCancel
	givepoke TRAPINCH, 5
	givepoke TOGEKISS, 5
	givepoke ARON, 5
	givepoke BAGON, 5
	givepoke SURSKIT, 5
	givepoke FLETCHLING, 5
	givepoke KRABBY, 5
	givepoke ODDISH, 5
	givepoke BIDOOF, 5
	givepoke DUDNSPARCE, 5
	givepoke BALTOY, 5
	givepoke CATERPIE, 5
	givepoke CORPHISH, 5
	givepoke MILOTIC, 5
	givepoke CYNDAQUIL, 5
	givepoke COTTONEE, 5
	givepoke SHINX, 5
	givepoke LUCARIO, 5
	givepoke CLODSIRE, 5
	givepoke MISMAGIUS, 5
	givepoke SWABLU, 5
	givepoke LEAFEON, 5
	givepoke GLACEON, 5
	givepoke SYLVEON, 5
	givepoke PINSIR, 5
	givepoke EKANS, 5
	givepoke YANMA, 5
	giveitem CANDY_BAG
	giveitem TEACHY_TV
	closetext
	end


TestHouseEdward:
	faceplayer
	opentext
	writetext TestHouseBattleQuestionText
	yesorno
	iffalse TestHouseCancel
	closetext
	winlosstext TestHouseBattleWonText, 0
	loadtrainer EDWARD, EDWARD1
	startbattle
	reloadmapafterbattle
	end

TestHouseKenji:
	faceplayer
	opentext
	writetext TestHouseBattleQuestionText
	yesorno
	iffalse TestHouseCancel
	closetext
	winlosstext TestHouseBattleWonText, 0
	loadtrainer KENJI, KENJI1
	startbattle
	reloadmapafterbattle
	end

TestHouseBonnie:
	faceplayer
	opentext
	writetext TestHouseBattleQuestionText
	yesorno
	iffalse TestHouseCancel
	closetext
	winlosstext TestHouseBattleWonText, 0
	loadtrainer BONNIE, BONNIE1
	startbattle
	reloadmapafterbattle
	end

TestHouseJason:
	faceplayer
	opentext
	writetext TestHouseBattleQuestionText
	yesorno
	iffalse TestHouseCancel
	closetext
	winlosstext TestHouseBattleWonText, 0
	loadtrainer JASON, JASON1
	startbattle
	reloadmapafterbattle
	end

TestHouseSoten:
	faceplayer
	opentext
	writetext TestHouseBattleQuestionText
	yesorno
	iffalse TestHouseCancel
	closetext
	winlosstext TestHouseBattleWonText, 0
	loadtrainer SOTEN, SOTEN1
	startbattle
	reloadmapafterbattle
	end

TestHouseCara:
	faceplayer
	opentext
	writetext TestHouseBattleQuestionText
	yesorno
	iffalse TestHouseCancel
	closetext
	winlosstext TestHouseBattleWonText, 0
	loadtrainer CARA, CARA1
	startbattle
	reloadmapafterbattle
	end

TestHouseSwitchText:
	text "Switch to the other"
	line "test trainers?"
	done

TestHousePokemonText:
	text "Did I already give"
	line "you #MON?"
	done

TestHouseHealQuestionText:
	text "Shall I heal your"
	line "#MON?"
	done

TestHouseHealDoneText:
	text "Your #MON are"
	line "all healed!"
	done

TestHouseBattleQuestionText:
	text "Ready for a practice"
	line "battle?"
	done

TestHouseBattleWonText:
	text "Good battle!"
	done

TestHouse_MapEvents:
	db 0, 0 ; filler

	def_warp_events
	warp_event 2, 7, HERALD_ROUTE, 3
	warp_event 3, 7, HERALD_ROUTE, 3

	def_coord_events

	def_bg_events

	def_object_events
	object_event  4, 5, SPRITE_NURSE, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_RED, OBJECTTYPE_SCRIPT, 0, TestHouseNurseScript, -1
	object_event 10, 5, SPRITE_COOLTRAINER_F, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_BLUE, OBJECTTYPE_SCRIPT, 0, TestHouseMartScript, -1
	object_event  7, 5, SPRITE_YOUNGSTER, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_GREEN, OBJECTTYPE_SCRIPT, 0, TestHouseSwitcherScript, -1
	object_event  8, 5, SPRITE_YOUNGSTER, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_RED, OBJECTTYPE_SCRIPT, 0, TestHousePokemonScript, -1
	object_event  2, 2, SPRITE_EDWARD, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_RED, OBJECTTYPE_SCRIPT, 0, TestHouseEdward, -1
	object_event  4, 2, SPRITE_KENJI, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_RED, OBJECTTYPE_SCRIPT, 0, TestHouseKenji, -1
	object_event  6, 2, SPRITE_LASS, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_BLUE, OBJECTTYPE_SCRIPT, 0, TestHouseBonnie, -1
	object_event  8, 2, SPRITE_OFFICER, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_PURPLE, OBJECTTYPE_SCRIPT, 0, TestHouseJason, -1
	object_event 10, 2, SPRITE_SAGE, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_BLUE, OBJECTTYPE_SCRIPT, 0, TestHouseSoten, -1
	object_event 12, 2, SPRITE_BEAUTY, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_RED, OBJECTTYPE_SCRIPT, 0, TestHouseCara, -1
