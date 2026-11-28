	object_const_def
	const REGISTRATION_CENTER_OFFICER
	const REGISTRATION_CENTER_COOLTRAINERF
	const REGISTRATION_CENTER_SAILOR
	const REGISTRATION_CENTER_ADAM_VOSS

RegistrationCenter_MapScripts:
	def_scene_scripts

	def_callbacks

RegistrationCenterOfficerScript:
	disappear REGISTRATION_CENTER_ADAM_VOSS
	moveobject REGISTRATION_CENTER_ADAM_VOSS, 4, 9
	faceplayer
	opentext
	checkitem ID_CARD
	iftrue .Skip
	writetext RegistrationText
	yesorno
	iffalse .No
	writetext RegistrationSignUp
	waitbutton
	verbosegiveitem ID_CARD
	writetext RegistrationStarterKit
	waitbutton
	verbosegiveitem POTION
	verbosegiveitem CANDY_BAG
	verbosegiveitem EXP_SHARE
	verbosegiveitem TOWN_MAP
	verbosegiveitem TEACHY_TV
	writetext RegistrationGoodLuck
	waitbutton
	closetext
	pause 5
	playsound SFX_ENTER_DOOR
	showemote EMOTE_SHOCK, REGISTRATION_CENTER_OFFICER, 15
	appear REGISTRATION_CENTER_ADAM_VOSS
	turnobject PLAYER, DOWN
	applymovement REGISTRATION_CENTER_ADAM_VOSS, AdamVossWalksToPlayer
	opentext
	writetext AdamVossStandAside
	waitbutton
	closetext
	applymovement PLAYER, PlayerMovesAside
	applymovement REGISTRATION_CENTER_ADAM_VOSS, AdamVossWalksToCounter
	opentext
	writetext AdamVossTalksToOfficer
	waitbutton
	closetext
	pause 10
	turnobject REGISTRATION_CENTER_ADAM_VOSS, RIGHT
	opentext
	writetext AdamVossTalksToPlayer
	waitbutton
	closetext
	pause 5
	turnobject PLAYER, DOWN
	applymovement REGISTRATION_CENTER_ADAM_VOSS, AdamVossWalksToExit
	playsound SFX_EXIT_BUILDING
	disappear REGISTRATION_CENTER_ADAM_VOSS
	pause 5
	applymovement PLAYER, PlayerWalksBackToCounter
	opentext
	writetext OfficerTalksAboutAdamVoss
	waitbutton
	closetext
	setevent EVENT_MET_ADAM_VOSS_AT_REGISTRATION
	setmapscene HERALD_ROUTE, SCENE_HERALD_ROUTE_REGISTRATION
	setmapscene HERALD_LAB, SCENE_HERALD_LAB_POKEDEX
	end

.No
	writetext ComeBackLater
	waitbutton
	closetext
	end

.Skip
	writetext RegistrationGoodLuck
	waitbutton
	closetext
	end

RegistrationCenterCooltrainerFScript:
	jumptextfaceplayer RegistrationCenterCooltrainerFText

RegistrationCenterSailorScript:
	jumptextfaceplayer RegistrationCenterSailorText

AdamVossWalksToPlayer:
	step UP
	step UP
	step UP
	step UP
	step_end

PlayerMovesAside:
	step RIGHT
	turn_head LEFT
	step_end

AdamVossWalksToCounter:
	step UP
	step_end

AdamVossWalksToExit:
	step DOWN
	step DOWN
	step DOWN
	step DOWN
	step DOWN
	step_end

PlayerWalksBackToCounter:
	step LEFT
	turn_head UP
	step_end

RegistrationText:
	text "Hello! Are you here to sign"
	line "up?"
	done

ComeBackLater:
	text "Ah, my mistake. Please come"
	line "back later if you wish."
	done

RegistrationSignUp:
	text "Great! PROF. CAVENDISH"
	line "called ahead with your"
	cont "details."

	para "Your I.D. CARD is already"
	line "made and ready for you."
	done

RegistrationStarterKit:
	text "All participants also get a"
	line "little gift from us!"

	para "Consider it a thank you"
	line "for join -ing us."
	done

RegistrationGoodLuck:
	text "Thank you again, and good"
	line "luck!"
	done

AdamVossStandAside:
	text "Excuse me. Stand aside"
	line "please."
	done

AdamVossTalksToOfficer:
	text "I've just spoken"
	line "with the head org-"
	cont "aniser."

	para "We're cutting off"
	line "registration as of"
	cont "today."

	para "There are plenty"
	line "of trainers that"
	cont "have entered now."

	para "All that's left is"
	line "to see how it"
	cont "turns out."
	done

AdamVossTalksToPlayer:
	text "Ah, I see you've just"
	line "registered."

	para "It looks like you will be"
	line "our very last participant."

	para "...Strange. You remind me"
	line "of some"

	para "trainers I know. I trust"
	line "you'll do very well then."

	para "I look forward to seeing"
	line "you again."
	done

OfficerTalksAboutAdamVoss:
	text "That's ADAM VOSS! He's the"
	line "main benefactor for our"
	cont "tournament!"

	para "Without him, we couldn't"
	line "have done this at all!"

	para "He really likes privacy"
	line "though."

	para "No one's really talked to"
	line "him much since it started."

	para "Anyways, take care and"
	line "good luck!"
	done

RegistrationCenterCooltrainerFText:
	text "The GYM LEADERS don't"
	line "stick to one"

	para "type like in other regions."

	para "They just use what they"
	line "love most!"
	done

RegistrationCenterSailorText:
	text "The GYM CHALLENGES are"
	line "really fun to watch!"

	para "It makes me really excited"
	line "to see how"

	para "the finals will end up!"
	done

RegistrationCenter_MapEvents:
	db 0, 0 ; filler

	def_warp_events
	warp_event 4,  9, HERALD_ROUTE, 1
	warp_event 5,  9, HERALD_ROUTE, 1

	def_coord_events

	def_bg_events

	def_object_events
	object_event  4,  2, SPRITE_OFFICER, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, COLOR_BLUE, OBJECTTYPE_SCRIPT, 0, RegistrationCenterOfficerScript, -1
	object_event  7,  6, SPRITE_COOLTRAINER_F, SPRITEMOVEDATA_WANDER, 0, 0, -1, -1, COLOR_BLUE, OBJECTTYPE_SCRIPT, 0, RegistrationCenterCooltrainerFScript, -1
	object_event  1,  5, SPRITE_SAILOR, SPRITEMOVEDATA_SPINRANDOM_SLOW, 0, 0, -1, -1, COLOR_BLUE, OBJECTTYPE_SCRIPT, 0, RegistrationCenterSailorScript, -1
	object_event  4, -3, SPRITE_ADAM_VOSS, SPRITEMOVEDATA_STANDING_UP, 0, 0, -1, -1, COLOR_BROWN, OBJECTTYPE_SCRIPT, 0, ObjectEvent, EVENT_MET_ADAM_VOSS_AT_REGISTRATION
