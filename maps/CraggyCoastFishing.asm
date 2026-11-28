	object_const_def
	const CRAGGY_COAST_FISHING_FISHER1
	const CRAGGY_COAST_FISHING_FISHER2

CraggyCoastFishing_MapScripts:
	def_scene_scripts

	def_callbacks

DaveTradeEevee:
	faceplayer
	opentext
	trade NPC_TRADE_DAVE
	waitbutton
	closetext
	end

CraggyCoastHouseFisherBattleScript:
	faceplayer
	opentext
	checkevent EVENT_BEAT_FISHER_ARNOLD
	iftrue .AfterBattle
	writetext FisherArnoldLetsBattle
	yesorno
	iffalse .NoBattle
	winlosstext ArnoldWinText, 0
	setlasttalked CRAGGY_COAST_FISHING_FISHER2
	loadtrainer FISHER, ARNOLD
	startbattle
	reloadmapafterbattle
	opentext
	writetext ArnoldLossText
	waitbutton
	closetext
	setevent EVENT_BEAT_FISHER_ARNOLD
	end

.NoBattle
	writetext ArnoldGoodLuck
	waitbutton
	closetext
	end

.AfterBattle
	writetext ArnoldExcitedToFish
	waitbutton
	closetext
	end

FisherArnoldLetsBattle:
	text "Hey there! Haven't seen"
	line "you before."

	para "Where are you coming"
	line "from?"

	para ". . ."

	para "You're in the new BATTLE"
	line "CONFERENCE?"

	para "You must be a good battler"
	line "then."

	para "How about you and I go a"
	line "round?"
	done

ArnoldWinText:
	text "You swamped me!"
	done

ArnoldLossText:
	text "You're pretty good ya'"
	line "know?"

	para "I used to be a decent"
	line "trainer,"

	para "but that's a long time ago"
	line "now."

  para "So I'll treat you like your"
  line "winning in my place!"

	para "Go win it for us, kid!"
	done

ArnoldGoodLuck:
	text "No? Alright, your loss, kid."
	line "I had a lot to show you."
	done

ArnoldExcitedToFish:
	text "How's it going,"
	line "champ-to-be?"

	para "I'm doing fine out here."
	line "The fish are always biting!"

	para "You should take a break"
	line "and fish a while sometimes."
	done

CraggyCoastFishing_MapEvents:
	db 0, 0 ; filler

	def_warp_events
	warp_event 2,  7, CRAGGY_COAST, 6
	warp_event 3,  7, CRAGGY_COAST, 6

	def_coord_events

	def_bg_events

	def_object_events
	object_event  7,  3, SPRITE_FISHING_GURU, SPRITEMOVEDATA_STANDING_LEFT, 0, 0, -1, -1, COLOR_BLUE, OBJECTTYPE_SCRIPT, 0, DaveTradeEevee, -1
	object_event  2,  3, SPRITE_FISHING_GURU, SPRITEMOVEDATA_SPINRANDOM_SLOW, 0, 0, -1, -1, COLOR_BLUE, OBJECTTYPE_SCRIPT, 0, CraggyCoastHouseFisherBattleScript, -1
