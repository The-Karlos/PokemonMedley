BattleCommand_Uturn:
	ld a, [wAttackMissed]
	and a
	ret nz
; Resolve the hit while the attacker is still active, including Destiny Bond.
	ld hl, wEnemyMonHP
	ldh a, [hBattleTurn]
	and a
	jr z, .check_target
	ld hl, wBattleMonHP
.check_target
	ld a, [hli]
	or [hl]
	jr nz, .target_alive
	call BattleCommand_CheckFaint
	jr .recoil
.target_alive
	call BattleCommand_BuildOpponentRage
	call BattleCommand_HeldFlinch
.recoil
	farcall SpicyRecoil
	farcall HasUserFainted
	ret z
	ldh a, [hBattleTurn]
	and a
	jp nz, .EnemyUturn

; Need something to switch to
	call CheckAnyOtherAlivePartyMons
	jp z, FailedUturn

	call UpdateBattleMonInParty

	ld c, 50
	call DelayFrames

; Transition into switchmon menu
	call LoadStandardMenuHeader
	farcall SetUpBattlePartyMenu
	farcall ForcePickSwitchMonInBattle

; Return to battle scene
	call ClearPalettes
	farcall _LoadBattleFontsHPBar
	call CloseWindow
	call ClearSprites
	hlcoord 1, 0
	lb bc, 4, 10
	call ClearBox
	ld b, SCGB_BATTLE_COLORS
	call GetSGBLayout
	call SetDefaultBGPAndOBP
	newfarjp UturnPlayerEntrance

	.EnemyUturn
	; Wildmons don't have anything to switch to
		ld a, [wBattleMode]
		dec a ; WILDMON
		jp z, FailedUturn

		call CheckAnyOtherAliveEnemyMons
		jp z, FailedUturn

		call UpdateEnemyMonInParty
		newfarjp UturnEnemyEntrance

FailedUturn:
	ret z

PUSHS
SECTION "U-turn Entrances", ROMX

UturnPlayerEntrance:
	newfarcall BatonPass_LinkPlayerSwitch
	farcall CheckMobileBattleError
	jr nc, .switch
	newfarjp EndMoveEffect
.switch
	ld a, [wCurBattleMon]
	ld [wLastPlayerMon], a
	ld a, [wCurPartyMon]
	ld [wCurBattleMon], a
	ld a, [wEnemyGoesFirst]
	and a
	jr nz, .skip_pursuit
	ld a, [wEnemyMonHP]
	ld b, a
	ld a, [wEnemyMonHP + 1]
	or b
	jr z, .skip_pursuit
	newfarjp BattleMonEntrance
.skip_pursuit
	ld a, [wCurEnemyMove]
	push af
	xor a
	ld [wCurEnemyMove], a
	newfarcall BattleMonEntrance
	pop af
	ld [wCurEnemyMove], a
	ret

UturnEnemyEntrance:
	newfarcall BatonPass_LinkEnemySwitch
	farcall CheckMobileBattleError
	jr nc, .switch
	newfarjp EndMoveEffect
.switch
	newfarcall NewEnemyMonStatus
	newfarcall ResetEnemyStatLevels
	newfarcall BreakAttraction
	xor a
	ld [wEnemySwitchMonIndex], a
	newfarcall EnemySwitch_SetMode
	newfarcall ResetBattleParticipants
	farcall SetEnemyTurn
	newfarjp SpikesDamage

POPS
