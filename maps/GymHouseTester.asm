GymHouseTester_MapScripts:
	def_scene_scripts
	def_callbacks

GymHouseTester_MapEvents:
	db 0, 0 ; filler

	def_warp_events
	warp_event 2, 7, HERALD_ROUTE, 4
	warp_event 3, 7, HERALD_ROUTE, 4
	warp_event 1, 0, GYM_TEST_3, 1
	warp_event 3, 0, GYM_TEST_4, 1
	warp_event 5, 0, GYM_TEST_5, 1
	warp_event 7, 0, GYM_TEST_6, 1
	warp_event 9, 0, GYM_TEST_7, 1
	warp_event 9, 2, GYM_TEST_8, 1

	def_coord_events

	def_bg_events

	def_object_events
