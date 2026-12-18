BattleCommand_Protect:
	farcall BattleCommand_ProtectCore
	ret

PUSHS
SECTION "Protect Move Effects", ROMX

BattleCommand_ProtectCore:
	call ProtectChance
	ret c

	ld a, BATTLE_VARS_SUBSTATUS1
	call GetBattleVarAddr
	set SUBSTATUS_PROTECT, [hl]
	ld a, BATTLE_VARS_SUBSTATUS2
	call GetBattleVarAddr
	res SUBSTATUS_BANEFUL_BUNKER, [hl]
	res SUBSTATUS_SPIKY_SHIELD, [hl]
	ld a, BATTLE_VARS_MOVE_EFFECT
	call GetBattleVar
	cp EFFECT_BANEFULBUNKR
	jr z, .baneful_bunker
	cp EFFECT_SPIKY_SHIELD
	jr nz, .animate
	ld a, BATTLE_VARS_SUBSTATUS2
	call GetBattleVarAddr
	set SUBSTATUS_SPIKY_SHIELD, [hl]
	jr .animate
.baneful_bunker
	ld a, BATTLE_VARS_SUBSTATUS2
	call GetBattleVarAddr
	set SUBSTATUS_BANEFUL_BUNKER, [hl]
.animate

	farcall AnimateCurrentMove

	ld hl, ProtectedItselfText
	call StdBattleTextbox
	ret

ProtectChance:
	ld de, wPlayerProtectCount
	ldh a, [hBattleTurn]
	and a
	jr z, .got_count
	ld de, wEnemyProtectCount
.got_count

	farcall CheckOpponentWentFirst
	jr nz, .failed

; Can't have a substitute.

	ld a, BATTLE_VARS_SUBSTATUS4
	call GetBattleVar
	bit SUBSTATUS_SUBSTITUTE, a
	jr nz, .failed

; Halve the chance of a successful Protect for each consecutive use.

	ld b, $ff
	ld a, [de]
	ld c, a
.loop
	ld a, c
	and a
	jr z, .done
	dec c

	srl b
	ld a, b
	and a
	jr nz, .loop
	jr .failed
.done

.rand
	call BattleRandom
	and a
	jr z, .rand

	dec a
	cp b
	jr nc, .failed

; Another consecutive Protect use.

	ld a, [de]
	inc a
	ld [de], a

	and a
	ret

.failed
	xor a
	ld [de], a
	farcall AnimateFailedMove
	farcall PrintButItFailed
	scf
	ret

CheckJustSlept::
; Returns z if the sleep animation should be skipped because Dark Void
; just caused the sleep.
	ld a, [wFXAnimID]
	cp LOW(ANIM_SLP)
	ret nz
	ld a, [wLastPlayerMove]
	cp DARK_VOID
	ret

ClearOpponentHUD::
; Clears the HUD of the battler that is not taking its turn.
; Used by Dark Void so the enemy mon can sink without dragging its HP bar.
	ldh a, [hBattleTurn]
	and a
	jr nz, .enemy_turn
; player's turn: the opponent is the enemy
	hlcoord 1, 0
	lb bc, 4, 10
	jp ClearBox
.enemy_turn
	hlcoord 9, 7
	lb bc, 5, 11
	jp ClearBox

ApplyProtectContactRetaliation:
	farcall CheckContactMove
	ret c
	ld a, BATTLE_VARS_SUBSTATUS2_OPP
	call GetBattleVar
	bit SUBSTATUS_SPIKY_SHIELD, a
	jr nz, .spiky_shield
	bit SUBSTATUS_BANEFUL_BUNKER, a
	ret z
	farcall GetUserItem
	ld a, b
	cp HELD_PREVENT_POISON
	ret z
	ldh a, [hBattleTurn]
	push af
	farcall SwitchTurnCore
	farcall SafeCheckSafeguard
	jr z, .no_safeguard
	pop af
	ldh [hBattleTurn], a
	ret
.no_safeguard
	pop af
	ldh [hBattleTurn], a
	ld a, BATTLE_VARS_STATUS
	call GetBattleVarAddr
	ld a, [hl]
	and ALL_STATUS
	ret nz
	ld de, wBattleMonType1
	ldh a, [hBattleTurn]
	and a
	jr z, .got_user_types
	ld de, wEnemyMonType1
.got_user_types
	ld a, [de]
	cp POISON
	ret z
	cp STEEL
	ret z
	inc de
	ld a, [de]
	cp POISON
	ret z
	cp STEEL
	ret z
	ld a, BATTLE_VARS_STATUS
	call GetBattleVarAddr
	set PSN, [hl]
	farcall UpdateUserInParty
; The poisoned one is the attacker, so print the text from their side.
	farcall SwitchTurnCore
	ld hl, WasPoisonedText
	call StdBattleTextbox
	farcall SwitchTurnCore
	farcall RefreshBattleHuds
	ret
.spiky_shield
	farcall GetEighthMaxHP
	farcall SubtractHPFromUser
	ret

POPS
