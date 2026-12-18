; Held berry effects that run between turns and at move ordering.
; Kept in its own bank; it reaches the Effect Commands bank with farcalls.

BlockStarchyCondition:
; Carry means the target's condition was blocked.
	push hl
	push de
	push bc
	farcall GetOpponentItem
	ld a, b
	cp HELD_STARCHY
	jr nz, .not_held
	newfarcall UseOppBerry
	pop bc
	pop de
	pop hl
	scf
	ret
.not_held
	pop bc
	pop de
	pop hl
	and a
	ret

SpicyBoostDamage:
	ld a, [wAttackMissed]
	and a
	ret nz
	ld a, BATTLE_VARS_MOVE_POWER
	call GetBattleVar
	and a
	ret z
	ld a, [wCurDamage]
	ld b, a
	ld a, [wCurDamage + 1]
	or b
	ret z
	call SpicyTargetHP
	ld a, b
	or c
	ret z
	farcall BerrySideHL
	bit 3, [hl]
	jr nz, .boost
	farcall GetUserItem
	ld a, b
	cp HELD_SPICY
	ret nz
.boost
	ld hl, wCurDamage
	ld a, [hli]
	ld b, a
	ld c, [hl]
	srl b
	rr c
	ld a, [hl]
	add c
	ld [hld], a
	ld a, [hl]
	adc b
	ld [hli], a
	jr nc, .check_false_swipe
	ld a, $ff
	ld [hld], a
	ld [hl], a
.check_false_swipe
	ld a, BATTLE_VARS_MOVE_EFFECT
	call GetBattleVar
	cp EFFECT_FALSE_SWIPE
	ret nz
	farcall BattleCommand_FalseSwipe
	ret

SpicyRecordDamage:
	ld a, [wAttackMissed]
	and a
	ret nz
	ld a, BATTLE_VARS_MOVE_POWER
	call GetBattleVar
	and a
	ret z
	ld a, [wCurDamage]
	ld b, a
	ld a, [wCurDamage + 1]
	or b
	ret z
	call SpicyTargetHP
	ld a, b
	or c
	ret z
	farcall BerrySideHL
	bit 3, [hl]
	jr nz, .record
	farcall GetUserItem
	ld a, b
	cp HELD_SPICY
	ret nz
	newfarcall UseUserBerry
	farcall BerrySideHL
	set 3, [hl]
	xor a
	ld [wSpicyDamage], a
	ld [wSpicyDamage + 1], a
.record
	call SpicyTargetHP
	ld a, [wCurDamage]
	cp b
	jr c, .use_damage
	jr nz, .add_damage
	ld a, [wCurDamage + 1]
	cp c
	jr nc, .add_damage
.use_damage
	ld a, [wCurDamage]
	ld b, a
	ld a, [wCurDamage + 1]
	ld c, a
.add_damage
	ld hl, wSpicyDamage + 1
	ld a, [hl]
	add c
	ld [hld], a
	ld a, [hl]
	adc b
	ld [hli], a
	ret nc
	ld a, $ff
	ld [hld], a
	ld [hl], a
	ret

SpicyTargetHP:
	ld a, BATTLE_VARS_SUBSTATUS4_OPP
	call GetBattleVar
	bit SUBSTATUS_SUBSTITUTE, a
	jr nz, .substitute
	ld hl, wEnemyMonHP
	ldh a, [hBattleTurn]
	and a
	jr z, .hp
	ld hl, wBattleMonHP
.hp
	ld a, [hli]
	ld b, a
	ld c, [hl]
	ret
.substitute
	ld hl, wEnemySubstituteHP
	ldh a, [hBattleTurn]
	and a
	jr z, .sub_hp
	ld hl, wPlayerSubstituteHP
.sub_hp
	ld b, 0
	ld c, [hl]
	ret

SpicyRecoil:
	farcall BerrySideHL
	bit 3, [hl]
	ret z
	res 3, [hl]
	farcall HasUserFainted
	ret z
	ld a, [wSpicyDamage]
	ld b, a
	ld a, [wSpicyDamage + 1]
	ld c, a
	srl b
	rr c
	srl b
	rr c
	ld a, b
	or c
	jr nz, .damage
	inc c
.damage
	ld hl, SubtractHPFromUser
	newfarcall CallBattleCore
	ld hl, RecoilText
	jp StdBattleTextbox

BerryMoveStarted:
	ld a, BATTLE_VARS_MOVE_POWER
	call GetBattleVar
	and a
	ret z
	farcall GetUserItem
	ld a, b
	cp HELD_THIN
	jr nz, .rainbow
	newfarcall UseUserBerry
	farcall BerrySideHL
	set 2, [hl]
.rainbow
	farcall GetOpponentItem
	ld a, b
	cp HELD_RAINBOW
	ret nz
	newfarcall UseOppBerry
	farcall BattleCommand_SwitchTurn
	newfarcall TryConversion
	jr c, .conversion_failed
	farcall GetTypeName
	ld hl, TransformedTypeText
	call StdBattleTextbox
	jr .done
.conversion_failed
	farcall PrintButItFailed
.done
	farcall BattleCommand_SwitchTurn
	ret

TurnUseBerry:
	farcall GetUserItem
	ld a, [hl]
	ld [wNamedObjectIndex], a
	farcall BattleCommand_SwitchTurn
	farcall ConsumeHeldItem
	farcall BattleCommand_SwitchTurn
	ld a, [wNamedObjectIndex]
	call GetItemName
	ld hl, BattleText_UsersStringBuffer1Activated
	jp StdBattleTextbox

BerryPrepareOrder:
; Trick Berry: a negative-priority move is treated as normal priority
; and goes first in its bracket; the user is confused after the move.
	ldh a, [hBattleTurn]
	push af
	ld hl, wBerryFirst
	res 1, [hl]
	inc hl
	res 1, [hl]
	xor a
	ldh [hBattleTurn], a
	ld a, [wCurPlayerMove]
	call .side
	ld a, 1
	ldh [hBattleTurn], a
	ld a, [wCurEnemyMove]
	call .side
	pop af
	ldh [hBattleTurn], a
	ret

.side
	and a
	ret z
	call GetMovePriority
	and a
	ret nz
	farcall GetUserItem
	ld a, b
	cp HELD_TRICK
	ret nz
	farcall BerrySideHL
	ld [hl], %11
	ld hl, wBerryFlags
	ldh a, [hBattleTurn]
	and a
	jr nz, .enemy
	set 2, [hl]
	jr .activate
.enemy
	set 3, [hl]
.activate
	farcall GetUserItem
	jp TurnUseBerry

BerryEndMove:
; Called when a move ends; the user is the current turn.
	call SpicyRecoil
	farcall BerrySideHL
	res 0, [hl]
	res 1, [hl]
	res 2, [hl]
	ld hl, wBerryFlags
	ldh a, [hBattleTurn]
	and a
	jr nz, .enemy
	bit 2, [hl]
	ret z
	res 2, [hl]
	jr .confuse
.enemy
	bit 3, [hl]
	ret z
	res 3, [hl]
.confuse
	ld hl, wBattleMonHP
	ld de, wPlayerConfuseCount
	ldh a, [hBattleTurn]
	and a
	jr z, .got_hp
	ld hl, wEnemyMonHP
	ld de, wEnemyConfuseCount
.got_hp
	ld a, [hli]
	or [hl]
	ret z
	ld a, BATTLE_VARS_SUBSTATUS3
	call GetBattleVarAddr
	bit SUBSTATUS_CONFUSED, [hl]
	ret nz
	set SUBSTATUS_CONFUSED, [hl]
	xor a
	ld [de], a
	ld [wNumHits], a
	farcall BattleCommand_SwitchTurn
	ld de, ANIM_CONFUSED
	farcall PlayOpponentBattleAnim
	ld hl, BecameConfusedText
	call StdBattleTextbox
	farcall BattleCommand_SwitchTurn
	ret

BerryBetweenTurns:
; Low-HP berries, Chewy Berry healing and Scary Berry switches.
	ldh a, [hBattleTurn]
	push af
	xor a
	ldh [hBattleTurn], a
	call .side
	ld a, 1
	ldh [hBattleTurn], a
	call .side
	call BerryScarySwitch
	pop af
	ldh [hBattleTurn], a
	ret

.side
	ld hl, wBattleMonHP
	ldh a, [hBattleTurn]
	and a
	jr z, .got_hp
	ld hl, wEnemyMonHP
.got_hp
	ld a, [hli]
	or [hl]
	ret z
	farcall GetUserItem
	ld a, b
	cp HELD_CHEWY
	jr z, .chewy
	cp HELD_TANGY
	jr z, .tangy
	cp HELD_SALTY
	jr nz, .regen
	farcall BerryUserBelowHalf
	jr nc, .regen
	push hl
	farcall BerrySideHL
	set 0, [hl]
	pop hl
	call TurnUseBerry
	jr .regen

.chewy
	farcall BerryUserBelowHalf
	jr nc, .regen
	push hl
	ld hl, wBerryChewy
	ldh a, [hBattleTurn]
	ld c, a
	ld b, 0
	add hl, bc
	ld [hl], 3
	pop hl
	call TurnUseBerry
	jr .regen

.tangy
	farcall BerryUserBelowHalf
	jr nc, .regen
	call TurnUseBerry
.random_stat
	call BattleRandom
	and 7
	cp 5
	jr nc, .random_stat
	or $10
	ld b, a
	xor a
	ld [wAttackMissed], a
	ld [wEffectFailed], a
	farcall RaiseStat
	farcall BattleCommand_StatUpMessage
	xor a
	ld [wAttackMissed], a
	ld [wEffectFailed], a
	ret

.regen
	ld hl, wBerryChewy
	ldh a, [hBattleTurn]
	ld c, a
	ld b, 0
	add hl, bc
	ld a, [hl]
	and a
	ret z
	dec [hl]
	ld hl, wBattleMonHP
	ldh a, [hBattleTurn]
	and a
	jr z, .got_regen_hp
	ld hl, wEnemyMonHP
.got_regen_hp
	ld a, [hli]
	ld b, a
	ld a, [hli]
	ld c, a
	ld a, [hli]
	cp b
	jr nz, .restore
	ld a, [hl]
	cp c
	ret z
.restore
	farcall GetEighthMaxHP
	farcall BattleCommand_SwitchTurn
	farcall RestoreHP
	ld a, CHEWY_BERRY
	ld [wNamedObjectIndex], a
	call GetItemName
	ld hl, BattleText_TargetRecoveredWithItem
	call StdBattleTextbox
	farcall BattleCommand_SwitchTurn
	ret

BerryScarySwitch:
	ld hl, wBerryFlags
	ld a, [hl]
	and %11
	ret z
	ld a, [wBattleMode]
	dec a
	jr nz, .trainer
	res 0, [hl]
	res 1, [hl]
	ret

.trainer
	bit 0, [hl]
	jr z, .check_enemy
	res 0, [hl]
	xor a
	ldh [hBattleTurn], a
	call BerryForcePlayerSwitch
.check_enemy
	ld hl, wBerryFlags
	bit 1, [hl]
	ret z
	res 1, [hl]
	ld a, 1
	ldh [hBattleTurn], a
	jp BerryForceEnemySwitch

BerryForcePlayerSwitch:
	ld hl, wBattleMonHP
	ld a, [hli]
	or [hl]
	ret z
	farcall CheckPlayerHasMonToSwitchTo
	ret c
	farcall GetUserItem
	ld a, b
	cp HELD_SCARY
	ret nz
	call TurnUseBerry
	farcall UpdateBattleMonInParty
	ld c, 20
	call DelayFrames
	hlcoord 9, 7
	lb bc, 5, 11
	call ClearBox
	ld c, 20
	call DelayFrames
	ld a, [wPartyCount]
	ld b, a
	ld a, [wCurBattleMon]
	ld c, a
.random_loop
	call BattleRandom
	and $7
	cp b
	jr nc, .random_loop
	cp c
	jr z, .random_loop
	push af
	push bc
	ld hl, wPartyMon1HP
	call GetPartyLocation
	ld a, [hli]
	or [hl]
	pop bc
	pop de
	jr z, .random_loop
	ld a, d
	ld [wCurPartyMon], a
	ld hl, SwitchPlayerMon
	newfarcall CallBattleCore
	ld hl, DraggedOutText
	call StdBattleTextbox
	ld hl, SpikesDamage
	newfarjp CallBattleCore

BerryForceEnemySwitch:
	ld hl, wEnemyMonHP
	ld a, [hli]
	or [hl]
	ret z
	farcall FindAliveEnemyMons
	ret c
	farcall GetUserItem
	ld a, b
	cp HELD_SCARY
	ret nz
	call TurnUseBerry
	farcall UpdateEnemyMonInParty
	ld c, 20
	call DelayFrames
	hlcoord 1, 0
	lb bc, 4, 10
	call ClearBox
	ld c, 20
	call DelayFrames
	ld a, [wOTPartyCount]
	ld b, a
	ld a, [wCurOTMon]
	ld c, a
.random_loop
	call BattleRandom
	and $7
	cp b
	jr nc, .random_loop
	cp c
	jr z, .random_loop
	push af
	push bc
	ld hl, wOTPartyMon1HP
	call GetPartyLocation
	ld a, [hli]
	or [hl]
	pop bc
	pop de
	jr z, .random_loop
	ld a, d
	inc a
	ld [wEnemySwitchMonIndex], a
	callfar ForceEnemySwitch
	ld hl, DraggedOutText
	call StdBattleTextbox
	ld hl, SpikesDamage
	newfarjp CallBattleCore

CompareMovePriority:
; Compare the priority of the player and enemy's moves.
; Return carry if the player goes first, or z if they match.

	ldh a, [hBattleTurn]
	push af
	xor a
	ldh [hBattleTurn], a
	ld a, [wCurPlayerMove]
	call GetMovePriority
	ld b, a
	ld a, [wBerryFirst]
	bit 1, a
	jr z, .player_thin
	ld a, b
	cp BASE_PRIORITY
	jr nc, .player_thin
	ld b, BASE_PRIORITY
.player_thin
	ld a, [wCurPlayerMove]
	call ThinPriority
.enemy
	push bc
	ld a, 1
	ldh [hBattleTurn], a
	ld a, [wCurEnemyMove]
	call GetMovePriority
	ld b, a
	ld a, [wBerryFirst + 1]
	bit 1, a
	jr z, .enemy_thin
	ld a, b
	cp BASE_PRIORITY
	jr nc, .enemy_thin
	ld b, BASE_PRIORITY
.enemy_thin
	ld a, [wCurEnemyMove]
	call ThinPriority
	pop bc
	ld c, a
	pop de
	ld a, d
	ldh [hBattleTurn], a
	ld a, c
	cp b
	ret

ThinPriority:
; a = move ID, b = priority. Return boosted priority in a and b.
	push af
	push bc
	farcall GetUserItem
	ld a, b
	cp HELD_THIN
	jr nz, .not_held
	pop bc
	pop af
	and a
	jr z, .done
	ld l, a
	ld a, MOVE_POWER
	call GetMoveAttribute
	and a
	jr z, .done
	inc b
.done
	ld a, b
	ret
.not_held
	pop bc
	pop af
	jr .done

GetMovePriority:
; Return the priority (0-3) of move a.

	ld b, a

	; Trick Room goes last.
	call GetMoveIndexFromID
	ld a, h
	if HIGH(TRICK_ROOM)
		cp HIGH(TRICK_ROOM)
	else
		and a
	endc
	jr nz, .not_trick_room
	ld a, l
	sub LOW(TRICK_ROOM)
	ret z

.not_trick_room
	callfar GetMoveEffect
	ld hl, MoveEffectPriorities
.loop
	ld a, [hli]
	cp b
	jr z, .done
	inc hl
	cp -1
	jr nz, .loop

	ld a, BASE_PRIORITY
	ret

.done
	ld a, [hl]
	ret

INCLUDE "data/moves/effects_priorities.asm"
