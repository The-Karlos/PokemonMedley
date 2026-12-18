GymTest7_MapScripts:
	def_scene_scripts
	def_callbacks

GymTest7SotenScript:
	faceplayer
	opentext
	writetext .BattleQuestionText
	yesorno
	iffalse .Done
	closetext
	winlosstext .SotenWinText, 0
	loadtrainer SOTEN, SOTEN1
	startbattle
	reloadmapafterbattle
	special HealParty
	opentext
	writetext .MirrorQuestionText
	yesorno
	iffalse .Done
	closetext
	winlosstext .MirrorWinText, 0
	loadtrainer COOLTRAINERM, COOLTRAINERM_AIDEN
	loadvar VAR_BATTLETYPE, BATTLETYPE_MIRROR
	startbattle
	reloadmapafterbattle
	end

.Done:
	closetext
	end

.BattleQuestionText:
	text "Ready for a practice"
	line "battle?"
	done

.SotenWinText:
	text "Good battle!"
	done

.MirrorQuestionText:
	text "Your team is healed!"
	para "Are you ready to"
	line "face your own team?"
	done

.MirrorWinText:
	text "Good battle!"
	done

GymTest7_MapEvents:
	db 0, 0 ; filler

	def_warp_events
	warp_event 1, 0, GYM_HOUSE_TESTER, 7

	def_coord_events

	def_bg_events

	def_object_events
	object_event 5, 4, SPRITE_SAGE, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_BLUE, OBJECTTYPE_SCRIPT, 0, GymTest7SotenScript, -1
