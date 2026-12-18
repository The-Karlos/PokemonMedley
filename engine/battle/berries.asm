; Held berry effects. ConsumeHeldItem consumes the item of the
; opponent of hBattleTurn, so the helpers below switch turns around it.

BerryActivatedText:
	ld a, [wNamedObjectIndex]
	call GetItemName
	ld hl, BattleText_UsersStringBuffer1Activated
	jp StdBattleTextbox

UseUserBerry:
; hl = address of the user's item
	ld a, [hl]
	ld [wNamedObjectIndex], a
	call BattleCommand_SwitchTurn
	farcall ConsumeHeldItem
	call BattleCommand_SwitchTurn
	jr BerryActivatedText

UseOppBerry:
; hl = address of the opponent's item
	ld a, [hl]
	ld [wNamedObjectIndex], a
	farcall ConsumeHeldItem
	call BattleCommand_SwitchTurn
	call BerryActivatedText
	jp BattleCommand_SwitchTurn

UseUserBerryIfHeld:
; a = item id
	push af
	call GetUserItem
	pop af
	cp [hl]
	ret nz
	jr UseUserBerry

BerrySideHL:
; hl = wBerryFirst entry for the current turn's side
	ld hl, wBerryFirst
	ldh a, [hBattleTurn]
	and a
	ret z
	inc hl
	ret

BerryUserBelowHalf:
; carry if the user's HP <= half of its max HP
	push hl
	push de
	push bc
	ld hl, wBattleMonHP
	ld de, wBattleMonMaxHP
	ldh a, [hBattleTurn]
	and a
	jr z, .got_hp
	ld hl, wEnemyMonHP
	ld de, wEnemyMonMaxHP
.got_hp
	ld a, [hli]
	ld b, a
	ld a, [hl]
	ld c, a
	sla c
	rl b
	ld a, [de]
	ld h, a
	inc de
	ld a, [de]
	ld l, a
	ld a, l
	sub c
	ld a, h
	sbc b
	ccf
	pop bc
	pop de
	pop hl
	ret

DoubleCurDamage:
	ld hl, wCurDamage + 1
	sla [hl]
	dec hl
	rl [hl]
	ret nc
	ld a, $ff
	ld [hli], a
	ld [hl], a
	ret

BerryDamageMods:
	ld a, [wCurDamage]
	ld b, a
	ld a, [wCurDamage + 1]
	or b
	ret z
	ld a, BATTLE_VARS_SUBSTATUS4_OPP
	call GetBattleVar
	bit SUBSTATUS_SUBSTITUTE, a
	ret nz
	call GetUserItem
	ld a, b
	cp HELD_BINDING_BAND
	jr nz, .not_band
	ld a, BATTLE_VARS_MOVE_EFFECT
	call GetBattleVar
	cp EFFECT_TRAP_TARGET
	jr nz, .check_opp
	call DoubleCurDamage
	jr .check_opp

.not_band
	cp HELD_SPIKY
	jr nz, .check_opp
	ld a, [wCriticalHit]
	dec a
	jr nz, .check_opp
	call DoubleCurDamage
	call GetUserItem
	call UseUserBerry

.check_opp
	call GetOpponentItem
	ld a, b
	cp HELD_CRUNCHY
	ret nz
	ld a, [wTypeModifier]
	and EFFECTIVENESS_MASK
	cp EFFECTIVE + 1
	ret c
	ld hl, wCurDamage
	ld a, [hli]
	ld b, a
	ld c, [hl]
	ld d, b
	ld e, c
	srl d
	rr e
	srl d
	rr e
	ld a, c
	sub e
	ld c, a
	ld a, b
	sbc d
	ld b, a
	or c
	jr nz, .store
	inc c
.store
	ld hl, wCurDamage
	ld a, b
	ld [hli], a
	ld [hl], c
	call GetOpponentItem
	jp UseOppBerry

HolderBoost:
; a = stat to raise; hl = address of the target's item; user is the attacker
	push af
	ld a, [hl]
	ld [wNamedObjectIndex], a
	farcall ConsumeHeldItem
	call BattleCommand_SwitchTurn
	call BerryActivatedText
	pop af
	ld b, a
	xor a
	ld [wAttackMissed], a
	ld [wEffectFailed], a
	call RaiseStat
	call BattleCommand_StatUpMessage
	xor a
	ld [wAttackMissed], a
	ld [wEffectFailed], a
	jp BattleCommand_SwitchTurn

BerryPostHit:
	ld a, [wAttackMissed]
	and a
	ret nz
	ld a, [wCurDamage]
	ld b, a
	ld a, [wCurDamage + 1]
	or b
	ret z
	ld a, BATTLE_VARS_SUBSTATUS4_OPP
	call GetBattleVar
	bit SUBSTATUS_SUBSTITUTE, a
	ret nz
	ld hl, wEnemyMonHP
	ldh a, [hBattleTurn]
	and a
	jr z, .got_hp
	ld hl, wBattleMonHP
.got_hp
	ld a, [hli]
	or [hl]
	ret z
	call GetOpponentItem
	ld a, b
	cp HELD_JUICY
	jr z, .juicy
	cp HELD_PLUMP
	jr z, .plump
	cp HELD_BALLOON
	jr z, .balloon
	cp HELD_HOLLOW
	jr z, .hollow
	cp HELD_SCARY
	ret nz
	ld hl, wBerryFlags
	ldh a, [hBattleTurn]
	and a
	jr nz, .scary_player
	set 1, [hl]
	ret

.scary_player
	set 0, [hl]
	ret

.juicy
	ld a, BATTLE_VARS_MOVE_TYPE
	call GetBattleVar
	cp SPECIAL
	ret c
	ld b, SP_DEFENSE
	jr .boost

.plump
	ld a, BATTLE_VARS_MOVE_TYPE
	call GetBattleVar
	cp SPECIAL
	ret nc
	ld b, DEFENSE
.boost
	push bc
	call GetOpponentItem
	pop bc
	ld a, b
	jp HolderBoost

.balloon
	ld a, [hl]
	ld [wNamedObjectIndex], a
	farcall ConsumeHeldItem
	call GetItemName
	call BattleCommand_SwitchTurn
	ld hl, BattleText_UsersStringBuffer1Popped
	call StdBattleTextbox
	jp BattleCommand_SwitchTurn

.hollow
	call BattleCommand_SwitchTurn
	call BerryUserBelowHalf
	jr c, .hollow_done
	farcall GetHalfMaxHP
	push bc
	call GetUserItem
	call UseUserBerry
	pop bc
	push bc
	farcall SubtractHPFromUser
	pop bc
	ld hl, wPlayerSubstituteHP
	ldh a, [hBattleTurn]
	and a
	jr z, .got_sub_hp
	ld hl, wEnemySubstituteHP
.got_sub_hp
	ld a, b
	and a
	ld a, c
	jr z, .store_sub_hp
	ld a, $ff
.store_sub_hp
	ld [hl], a
	ld a, BATTLE_VARS_SUBSTATUS4
	call GetBattleVarAddr
	set SUBSTATUS_SUBSTITUTE, [hl]
	call BattleCommand_RaiseSub
	ld hl, MadeSubstituteText
	call StdBattleTextbox
	call RefreshBattleHuds
.hollow_done
	jp BattleCommand_SwitchTurn

TryBloodBerry:
	ld hl, wBattleMonHP
	ldh a, [hBattleTurn]
	and a
	jr z, .got_hp
	ld hl, wEnemyMonHP
.got_hp
	ld a, [hli]
	or [hl]
	ret z
	call GetUserItem
	ld a, b
	cp HELD_BLOOD
	ret nz
	call UseUserBerry
	xor a
	ld [wAttackMissed], a
	ld [wEffectFailed], a
	call BattleCommand_AttackUp
	call BattleCommand_StatUpMessage
	xor a
	ld [wAttackMissed], a
	ld [wEffectFailed], a
	ret

TrySourBerry:
; Called while lowering a stat of the opponent. Preserves hl and bc.
; Returns nz if the holder's Sour Berry raised the stat instead.
	push hl
	push bc
	call GetOpponentItem
	ld a, b
	cp HELD_SOUR
	jr nz, .no
	ld a, [wLoweredStat]
	ld b, a
	call BattleCommand_SwitchTurn
	xor a
	ld [wAttackMissed], a
	ld [wEffectFailed], a
	call RaiseStat
	ld a, [wFailedMessage]
	and a
	jr nz, .cant
	call GetUserItem
	call UseUserBerry
	call BattleCommand_StatUpMessage
	xor a
	ld [wEffectFailed], a
	call BattleCommand_SwitchTurn
	pop bc
	pop hl
	ld a, 1
	and a
	ret

.cant
	xor a
	ld [wAttackMissed], a
	ld [wFailedMessage], a
	call BattleCommand_SwitchTurn
.no
	pop bc
	pop hl
	xor a
	ret

TryPowerBerry:
; Returns z if the user's Power Berry skipped the charge turn.
	call GetUserItem
	ld a, b
	cp HELD_POWER
	ret nz
	call UseUserBerry
	xor a
	ret

ApplyIronBallOnSpeed:
; Called from the opposite turn's perspective, like ApplyChoiceScarfOnSpeed.
	call GetOpponentItem
	ld a, b
	cp HELD_IRON_BALL
	ret nz
	ld hl, wBattleMonSpeed
	ldh a, [hBattleTurn]
	and a
	jr nz, .halve
	ld hl, wEnemyMonSpeed
.halve
	ld a, [hl]
	srl a
	ld [hli], a
	ld a, [hl]
	rra
	ld [hl], a
	dec hl
	or [hl]
	ret nz
	inc hl
	ld [hl], 1
	ret

BigRootBoost:
; Raises the drained HP in hDividend by 30% for a Big Root holder.
	call GetUserItem
	ld a, b
	cp HELD_BIG_ROOT
	ret nz
	ldh a, [hDividend]
	ld d, a
	ldh a, [hDividend + 1]
	ld e, a
	xor a
	ldh [hMultiplicand + 0], a
	ld a, d
	ldh [hMultiplicand + 1], a
	ld a, e
	ldh [hMultiplicand + 2], a
	ld a, 13
	ldh [hMultiplier], a
	call Multiply
	ld a, 10
	ldh [hDivisor], a
	ld b, 4
	call Divide
	ldh a, [hQuotient + 2]
	ld d, a
	ldh a, [hQuotient + 3]
	ld e, a
	ld a, d
	ldh [hDividend], a
	ld a, e
	ldh [hDividend + 1], a
	ret

BerryImmune:
; Returns nz if the target is immune to the current move because of its item.
	call GetOpponentItem
	ld a, b
	cp HELD_BALLOON
	jr z, .balloon
	cp HELD_GOGGLES
	jr nz, .no
	ld a, BATTLE_VARS_MOVE_ANIM
	call GetBattleVar
	call GetMoveIndexFromID
	ld b, h
	ld c, l
	ld de, 2
	ld hl, .PowderMoves
	call IsInWordArray
	jr c, .immune
.no
	xor a
	ret

.balloon
	ld a, BATTLE_VARS_MOVE_TYPE
	call GetBattleVar
	cp GROUND
	jr nz, .no
	ld a, BATTLE_VARS_MOVE_POWER
	call GetBattleVar
	and a
	jr z, .no
.immune
	xor a
	ld [wTypeModifier], a
	inc a
	ret

.PowderMoves
	dw POISONPOWDER
	dw STUN_SPORE
	dw SLEEP_POWDER
	dw SPORE
	dw COTTON_SPORE
	dw -1
