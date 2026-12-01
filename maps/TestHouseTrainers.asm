TestHouseTrainers_MapScripts:
	def_scene_scripts
	def_callbacks

TestHouseTrainersNurseScript:
	faceplayer
	opentext
	writetext TestHouseTrainersHealQuestionText
	yesorno
	iffalse TestHouseTrainersCancel
	special HealParty
	writetext TestHouseTrainersHealDoneText
	waitbutton
	closetext
	end

TestHouseTrainersMartScript:
	faceplayer
	opentext
	pokemart MARTTYPE_HOUSE, MART_HERALD_COVE
	closetext
	end

TestHouseTrainersSwitcherScript:
	faceplayer
	opentext
	writetext TestHouseTrainersSwitchText
	yesorno
	iffalse TestHouseTrainersCancel
	closetext
	warp TEST_HOUSE, 2, 6
	end

TestHouseTrainersCancel:
	closetext
	end

TestHouseTrainersChuck:
	faceplayer
	opentext
	writetext TestHouseTrainersBattleQuestionText
	yesorno
	iffalse TestHouseTrainersCancel
	closetext
	winlosstext TestHouseTrainersBattleWonText, 0
	loadtrainer CHUCK, CHUCK1
	startbattle
	reloadmapafterbattle
	end

TestHouseTrainersClair:
	faceplayer
	opentext
	writetext TestHouseTrainersBattleQuestionText
	yesorno
	iffalse TestHouseTrainersCancel
	closetext
	winlosstext TestHouseTrainersBattleWonText, 0
	loadtrainer CLAIR, CLAIR1
	startbattle
	reloadmapafterbattle
	end

TestHouseTrainersYoungster:
	faceplayer
	opentext
	writetext TestHouseTrainersBattleQuestionText
	yesorno
	iffalse TestHouseTrainersCancel
	closetext
	winlosstext TestHouseTrainersBattleWonText, 0
	loadtrainer YOUNGSTER, KEVIN
	startbattle
	reloadmapafterbattle
	end

TestHouseTrainersLass:
	faceplayer
	opentext
	writetext TestHouseTrainersBattleQuestionText
	yesorno
	iffalse TestHouseTrainersCancel
	closetext
	winlosstext TestHouseTrainersBattleWonText, 0
	loadtrainer LASS, ALEXIS
	startbattle
	reloadmapafterbattle
	end

TestHouseTrainersBlaire:
	faceplayer
	opentext
	writetext TestHouseTrainersBattleQuestionText
	yesorno
	iffalse TestHouseTrainersCancel
	closetext
	winlosstext TestHouseTrainersBattleWonText, 0
	checkevent EVENT_GOT_TRAPINCH_FROM_CAVENDISH
	iftrue .Togepi
	checkevent EVENT_GOT_TOGEPI_FROM_CAVENDISH
	iftrue .Aron
	loadtrainer BLAIRE, BLAIRE_2_TRAPINCH
	sjump TestHouseTrainersStartRivalBattle
.Togepi
	loadtrainer BLAIRE, BLAIRE_2_TOGEPI
	sjump TestHouseTrainersStartRivalBattle
.Aron
	loadtrainer BLAIRE, BLAIRE_2_ARON
	sjump TestHouseTrainersStartRivalBattle

TestHouseTrainersPercy:
	faceplayer
	opentext
	writetext TestHouseTrainersBattleQuestionText
	yesorno
	iffalse TestHouseTrainersCancel
	closetext
	winlosstext TestHouseTrainersBattleWonText, 0
	checkevent EVENT_GOT_TRAPINCH_FROM_CAVENDISH
	iftrue .Aron
	checkevent EVENT_GOT_TOGEPI_FROM_CAVENDISH
	iftrue .Trapinch
	loadtrainer PERCY, PERCY_1_TOGEPI
	sjump TestHouseTrainersStartRivalBattle
.Aron
	loadtrainer PERCY, PERCY_1_ARON
	sjump TestHouseTrainersStartRivalBattle
.Trapinch
	loadtrainer PERCY, PERCY_1_TRAPINCH

TestHouseTrainersStartRivalBattle:
	startbattle
	reloadmapafterbattle
	end

TestHouseTrainersSwitchText:
	text "Switch to the other"
	line "test trainers?"
	done

TestHouseTrainersHealQuestionText:
	text "Shall I heal your"
	line "#MON?"
	done

TestHouseTrainersHealDoneText:
	text "Your #MON are"
	line "all healed!"
	done

TestHouseTrainersBattleQuestionText:
	text "Ready for a practice"
	line "battle?"
	done

TestHouseTrainersBattleWonText:
	text "Good battle!"
	done

TestHouseTrainers_MapEvents:
	db 0, 0 ; filler

	def_warp_events
	warp_event 2, 7, HERALD_ROUTE, 3
	warp_event 3, 7, HERALD_ROUTE, 3

	def_coord_events

	def_bg_events

	def_object_events
	object_event  4, 5, SPRITE_NURSE, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_RED, OBJECTTYPE_SCRIPT, 0, TestHouseTrainersNurseScript, -1
	object_event 10, 5, SPRITE_COOLTRAINER_F, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_BLUE, OBJECTTYPE_SCRIPT, 0, TestHouseTrainersMartScript, -1
	object_event  7, 5, SPRITE_YOUNGSTER, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_GREEN, OBJECTTYPE_SCRIPT, 0, TestHouseTrainersSwitcherScript, -1
	object_event  2, 2, SPRITE_CHUCK, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_RED, OBJECTTYPE_SCRIPT, 0, TestHouseTrainersChuck, -1
	object_event  4, 2, SPRITE_CLAIR, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_BLUE, OBJECTTYPE_SCRIPT, 0, TestHouseTrainersClair, -1
	object_event  6, 2, SPRITE_BAD_RIVAL, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_PURPLE, OBJECTTYPE_SCRIPT, 0, TestHouseTrainersBlaire, -1
	object_event  8, 2, SPRITE_GOOD_RIVAL, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_GREEN, OBJECTTYPE_SCRIPT, 0, TestHouseTrainersPercy, -1
	object_event 10, 2, SPRITE_YOUNGSTER, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_BLUE, OBJECTTYPE_SCRIPT, 0, TestHouseTrainersYoungster, -1
	object_event 12, 2, SPRITE_LASS, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_RED, OBJECTTYPE_SCRIPT, 0, TestHouseTrainersLass, -1
