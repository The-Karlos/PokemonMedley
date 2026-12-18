; StartMenu.Items indexes
	const_def
	const STARTMENUITEM_POKEDEX  ; 0
	const STARTMENUITEM_POKEMON  ; 1
	const STARTMENUITEM_PACK     ; 2
	const STARTMENUITEM_STATUS   ; 3
	const STARTMENUITEM_SAVE     ; 4
	const STARTMENUITEM_OPTION   ; 5
	const STARTMENUITEM_EXIT     ; 6
	const STARTMENUITEM_POKEGEAR ; 7
	const STARTMENUITEM_QUIT     ; 8

StartMenu::
	call ClearWindowData

	ld de, SFX_MENU
	call PlaySFX

	farcall ReanchorBGMap_NoOAMUpdate

	ld hl, wStatusFlags2
	bit STATUSFLAGS2_BUG_CONTEST_TIMER_F, [hl]
	ld hl, .MenuHeader
	jr z, .GotMenuData
	ld hl, .ContestMenuHeader

.GotMenuData:
	call LoadMenuHeader
	farcall LoadFonts_KeepWindow
	call .DrawMenuPage
	call SafeUpdateSprites
	call HDMATransferTilemapAndAttrmap_Menu
	call UpdateTimePals
	ld a, SCREEN_HEIGHT_PX
	ldh [hWY], a
	jr .Select

.Reopen:
	call ClearBGPalettes
	call UpdateSprites
	call .DrawMenuPage
	call UpdateTimePals

.Select:
	call .GetInput
	jr c, .Exit
	call ._DrawMenuClockTextBox
	ld a, [wMenuCursorPosition]
	ld [wBattleMenuCursorPosition], a
	call PlayClickSFX
	call PlaceHollowCursor
	call .OpenMenu

; Menu items have different return functions.
; For example, saving exits the menu.
	ld hl, .MenuReturns
	ld e, a
	ld d, 0
	add hl, de
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jp hl

.MenuReturns:
	dw .Reopen
	dw .Exit
	dw .ExitMenuCallFuncCloseText
	dw .ExitMenuRunScriptCloseText
	dw .ExitMenuRunScript
	dw .ReturnEnd
	dw .ReturnRedraw

.Exit:
	ldh a, [hOAMUpdate]
	push af
	ld a, 1
	ldh [hOAMUpdate], a
	call LoadFontsExtra
	pop af
	ldh [hOAMUpdate], a
.ReturnEnd:
	call ExitMenu
.ReturnEnd2:
	call CloseText
	call UpdateTimePals
	ret

.DrawMenuPage:
	xor a
	ldh [hBGMapMode], a
	call .SetUpMenuItems
	ld a, [wBattleMenuCursorPosition]
	ld [wMenuCursorPosition], a
	call ._DrawMenuClockTextBox
	call SetUpMenu
	call .DrawBugContestStatusBox
	call .DrawBugContestStatus
	ld a, $ff
	ld [wTextPoolSpare], a
	call .PrintMenuClock
	jp CGBOnly_CopyTilemapAtOnce

.GetInput:
; Return carry on exit, and no-carry on selection.
	ld a, $ff
	ld [wMenuSelection], a
.loop
	call .PrintMenuClock
	call GetScrollingMenuJoypad
	ld a, [wMenuJoypad]
	cp B_BUTTON
	jr z, .b
	cp A_BUTTON
	jr z, .a
	jr .loop
.a
	call PlayClickSFX
	and a
	ret
.b
	scf
	ret

.ExitMenuRunScript:
	call ExitMenu
	ld a, HMENURETURN_SCRIPT
	ldh [hMenuReturn], a
	ret

.ExitMenuRunScriptCloseText:
	call ExitMenu
	ld a, HMENURETURN_SCRIPT
	ldh [hMenuReturn], a
	jr .ReturnEnd2

.ExitMenuCallFuncCloseText:
	call ExitMenu
	ld hl, wQueuedScriptAddr
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, [wQueuedScriptBank]
	rst FarCall
	jr .ReturnEnd2

.ReturnRedraw:
	call .Clear
	jp .Select

.Clear:
	call ClearBGPalettes
	call ExitMenu
	call ReloadTilesetAndPalettes
	call .DrawMenuPage
	call FinishExitMenu
; FinishExitMenu re-enables sprite updates, so the overworld objects can be
; rebuilt into OAM only now.
	call UpdateSprites
; OAM updates are frozen while a menu is open, so let the rebuilt sprite list
; reach the screen once, then restore the menu's frozen state.
	ldh a, [hOAMUpdate]
	push af
	xor a
	ldh [hOAMUpdate], a
	call DelayFrame
	pop af
	ldh [hOAMUpdate], a
	ret

.MenuHeader:
	db MENU_BACKUP_TILES ; flags
	menu_coords 10, 0, SCREEN_WIDTH - 1, SCREEN_HEIGHT - 1
	dw .MenuData
	db 1 ; default selection

.ContestMenuHeader:
	db MENU_BACKUP_TILES ; flags
	menu_coords 10, 2, SCREEN_WIDTH - 1, SCREEN_HEIGHT - 1
	dw .MenuData
	db 1 ; default selection

.MenuData:
	db STATICMENU_CURSOR | STATICMENU_WRAP | STATICMENU_ENABLE_START ; flags
	dn 0, 0 ; rows, columns
	dw wMenuItemsList
	dw .MenuString
	dw .Items

.Items:
; entries correspond to STARTMENUITEM_* constants
	dw StartMenu_Pokedex,  .PokedexString,  .EmptyDesc
	dw StartMenu_Pokemon,  .PartyString,    .EmptyDesc
	dw StartMenu_Pack,     .PackString,     .EmptyDesc
	dw StartMenu_Status,   .StatusString,   .EmptyDesc
	dw StartMenu_Save,     .SaveString,     .EmptyDesc
	dw StartMenu_Option,   .OptionString,   .EmptyDesc
	dw StartMenu_Exit,     .ExitString,     .EmptyDesc
	dw StartMenu_Pokegear, .PokegearString, .EmptyDesc
	dw StartMenu_Quit,     .QuitString,     .EmptyDesc

.PokedexString:  db "#DEX@"
.PartyString:    db "#MON@"
.PackString:     db "PACK@"
.StatusString:   db "<PLAYER>@"
.SaveString:     db "SAVE@"
.OptionString:   db "OPTION@"
.ExitString:     db "EXIT@"
.PokegearString: db "<POKE>GEAR@"
.QuitString:     db "QUIT@"

.EmptyDesc:
	db "@"

.OpenMenu:
	ld a, [wMenuSelection]
	call .GetMenuEmptyTextPointer
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jp hl

.MenuString:
	push de
	ld a, [wMenuSelection]
	call .GetMenuEmptyTextPointer
	inc hl
	inc hl
	ld a, [hli]
	ld d, [hl]
	ld e, a
	pop hl
	call PlaceString
	ret

.MenuClockText:
	push bc
	push de
	push hl
	call UpdateTime
	ldh a, [hHours]
	ld b, a
	ldh a, [hMinutes]
	ld c, a
	decoord 1, 16
	farcall PrintHoursMins
	pop hl
	pop de
	pop bc
	ret

.GetMenuEmptyTextPointer:
	ld e, a
	ld d, 0
	ld hl, wMenuDataPointerTableAddr
	ld a, [hli]
	ld h, [hl]
	ld l, a
rept 6
	add hl, de
endr
	ret

.SetUpMenuItems:
	xor a
	ld [wWhichIndexSet], a
	call .FillMenuList

	ld hl, wStatusFlags
	bit STATUSFLAGS_POKEDEX_F, [hl]
	jr z, .no_pokedex
	ld a, STARTMENUITEM_POKEDEX
	call .AppendMenuList
.no_pokedex

	ld a, [wPartyCount]
	and a
	jr z, .no_pokemon
	ld a, STARTMENUITEM_POKEMON
	call .AppendMenuList
.no_pokemon

	ld a, [wLinkMode]
	and a
	jr nz, .no_pack
	ld hl, wStatusFlags2
	bit STATUSFLAGS2_BUG_CONTEST_TIMER_F, [hl]
	jr nz, .no_pack
	ld a, STARTMENUITEM_PACK
	call .AppendMenuList
.no_pack

	ld hl, wPokegearFlags
	bit POKEGEAR_OBTAINED_F, [hl]
	jr z, .no_pokegear
	ld a, STARTMENUITEM_POKEGEAR
	call .AppendMenuList
.no_pokegear

	ld a, STARTMENUITEM_STATUS
	call .AppendMenuList

	ld a, [wLinkMode]
	and a
	jr nz, .no_save
	ld hl, wStatusFlags2
	bit STATUSFLAGS2_BUG_CONTEST_TIMER_F, [hl]
	ld a, STARTMENUITEM_QUIT
	jr nz, .write
	ld a, STARTMENUITEM_SAVE
.write
	call .AppendMenuList
.no_save

	ld a, STARTMENUITEM_OPTION
	call .AppendMenuList
	ld a, STARTMENUITEM_EXIT
	call .AppendMenuList
	ld a, c
	ld [wMenuItemsList], a
	ret

.FillMenuList:
	xor a
	ld hl, wMenuItemsList
	ld [hli], a
	ld a, -1
	ld bc, wMenuItemsListEnd - (wMenuItemsList + 1)
	call ByteFill
	ld de, wMenuItemsList + 1
	ld c, 0
	ret

.AppendMenuList:
	ld [de], a
	inc de
	inc c
	ret

.DrawMenuClockTextBox:
	jp ._DrawMenuClockTextBox

.PrintMenuClock:
	call .IsMenuClockOn
	ret z
	call UpdateTime
	ldh a, [hMinutes]
	ld hl, wTextPoolSpare
	cp [hl]
	jr nz, .clock_changed
	ldh a, [hHours]
	inc hl
	cp [hl]
	ret z
.clock_changed
	call ._DrawMenuClockTextBox
	call .MenuClockText
	ldh a, [hMinutes]
	ld [wTextPoolSpare], a
	ldh a, [hHours]
	ld [wTextPoolSpare + 1], a
	ret

._DrawMenuClockTextBox:
	call .IsMenuClockOn
	ret z
	hlcoord 0, 15
	lb bc, 1, 8
	jp Textbox

.IsMenuClockOn:
	ld a, [wOptions2]
	and 1 << MENU_CLOCK
	ret

.DrawBugContestStatusBox:
	ld hl, wStatusFlags2
	bit STATUSFLAGS2_BUG_CONTEST_TIMER_F, [hl]
	ret z
	farcall StartMenu_DrawBugContestStatusBox
	ret

.DrawBugContestStatus:
	ld hl, wStatusFlags2
	bit STATUSFLAGS2_BUG_CONTEST_TIMER_F, [hl]
	jr nz, .contest
	ret
.contest
	farcall StartMenu_PrintBugContestStatus
	ret

StartMenu_Exit:
; Exit the menu.

	ld a, 1
	ret

StartMenu_Quit:
; Retire from the bug catching contest.

	ld hl, .StartMenuContestEndText
	call StartMenuYesNo
	jr c, .DontEndContest
	ld a, BANK(BugCatchingContestReturnToGateScript)
	ld hl, BugCatchingContestReturnToGateScript
	call FarQueueScript
	ld a, 4
	ret

.DontEndContest:
	ld a, 0
	ret

.StartMenuContestEndText:
	text_far _StartMenuContestEndText
	text_end

StartMenu_Save:
; Save the game.

	call BufferScreen
	farcall SaveMenu
	jr nc, .saved
	ld a, 0
	ret

.saved
	ld a, 1
	ret

StartMenu_Option:
; Game options.

	call FadeToMenu
	farcall Option
	ld a, 6
	ret

StartMenu_Status:
; Player status.

	call FadeToMenu
	farcall TrainerCard
	ld a, 6
	ret

StartMenu_Pokedex:
	ld a, [wPartyCount]
	and a
	jr z, .empty

	call FadeToMenu
	farcall Pokedex
	ld a, 6
	ret

.empty
	ld a, 0
	ret

StartMenu_Pokegear:
	call FadeToMenu
	farcall PokeGear
	ld a, 6
	ret

StartMenu_Pack:
	call FadeToMenu
	farcall Pack
	ld a, [wPackUsedItem]
	and a
	jr nz, .used_item
	ld a, 6
	ret

.used_item
	call ExitAllMenus
	ld a, [wItemEffectSucceeded]
	cp 2
	jr z, .used_item_without_script
	ld a, 4
	ret
.used_item_without_script
	ld a, 5
	ret

StartMenu_Pokemon:
	ld a, [wPartyCount]
	and a
	jr z, .return

	call FadeToMenu
	call ClearPalettes ; the fade stops short of pure white
	xor a
	ld [wPartyMenuActionText], a ; Choose a POKéMON.
	jr .menu

.choosemenu
	xor a
	ld [wPartyMenuActionText], a ; Choose a POKéMON.
.menuclear
; The pool tiles of the old screen are rewritten while the new one is drawn,
; so the screen is blanked until the redraw is done.
	call ClearBGPalettes

.menu
	farcall LoadPartyMenuGFX
	farcall InitPartyMenuWithCancel
	farcall InitPartyMenuGFX
	call ClearSprites ; keep the icons hidden until the menu is drawn
	call ClearPalettes
	jr .redraw

.menunoreload
	call ClearBGPalettes
.redraw
	farcall WritePartyMenuTilemap
	farcall PlacePartyMenuText
	call WaitBGMap
	farcall PlaySpriteAnimations
	call SetDefaultBGPAndOBP
	call DelayFrame
.redraw_select
	farcall PartyMenuSelect
	jr c, .return ; if cancelled or pressed B

	call PokemonActionSubmenu
	cp 3
	jr z, .menuclear
	cp 0
	jr z, .actiondone
	cp 1
	jr z, .menunoreload
	cp 2
	jr z, .quit
	cp 4
	jr z, .switchdone

.return
	ld a, 6
	ret

.switchdone
	farcall PlacePartyMenuText
	call CGBOnly_CopyTilemapAtOnce
	farcall PlaySpriteAnimations
	jr .redraw_select

.actiondone
; The stats screen already blanked the screen on its way out.
	ld a, [wMenuSelection]
	cp MONMENUITEM_STATS
	jr nz, .choosemenu
	xor a
	ld [wPartyMenuActionText], a ; Choose a POKéMON.
	jr .menu

.quit
	ld a, b
	push af
	call ExitAllMenus
	pop af
	ret
