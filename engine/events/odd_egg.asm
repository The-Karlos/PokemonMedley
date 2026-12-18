_GiveOddEgg:
; The Egg Ticket service is no longer available.
	xor a
	ld [wScriptVar], a
	ret

INCLUDE "data/events/odd_eggs.asm"
