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

TestHouseBugsy:
	faceplayer
	opentext
	writetext TestHouseBattleQuestionText
	yesorno
	iffalse TestHouseCancel
	closetext
	winlosstext TestHouseBattleWonText, 0
	loadtrainer BUGSY, BUGSY1
	startbattle
	reloadmapafterbattle
	end

TestHouseMorty:
	faceplayer
	opentext
	writetext TestHouseBattleQuestionText
	yesorno
	iffalse TestHouseCancel
	closetext
	winlosstext TestHouseBattleWonText, 0
	loadtrainer MORTY, MORTY1
	startbattle
	reloadmapafterbattle
	end

TestHousePryce:
	faceplayer
	opentext
	writetext TestHouseBattleQuestionText
	yesorno
	iffalse TestHouseCancel
	closetext
	winlosstext TestHouseBattleWonText, 0
	loadtrainer PRYCE, PRYCE1
	startbattle
	reloadmapafterbattle
	end

TestHouseJasmine:
	faceplayer
	opentext
	writetext TestHouseBattleQuestionText
	yesorno
	iffalse TestHouseCancel
	closetext
	winlosstext TestHouseBattleWonText, 0
	loadtrainer JASMINE, JASMINE1
	startbattle
	reloadmapafterbattle
	end

TestHouseSwitchText:
	text "Switch to the other"
	line "test trainers?"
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
	object_event  2, 2, SPRITE_EDWARD, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_RED, OBJECTTYPE_SCRIPT, 0, TestHouseEdward, -1
	object_event  4, 2, SPRITE_KENJI, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_RED, OBJECTTYPE_SCRIPT, 0, TestHouseKenji, -1
	object_event  6, 2, SPRITE_BUGSY, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_BLUE, OBJECTTYPE_SCRIPT, 0, TestHouseBugsy, -1
	object_event  8, 2, SPRITE_MORTY, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_PURPLE, OBJECTTYPE_SCRIPT, 0, TestHouseMorty, -1
	object_event 10, 2, SPRITE_PRYCE, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_BLUE, OBJECTTYPE_SCRIPT, 0, TestHousePryce, -1
	object_event 12, 2, SPRITE_JASMINE, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_RED, OBJECTTYPE_SCRIPT, 0, TestHouseJasmine, -1
