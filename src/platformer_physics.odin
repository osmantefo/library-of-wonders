package main

import rl "vendor:raylib"

Level_Platform :: struct {
	bounds: rl.Rectangle,
}

LEVEL_PLATFORM_COUNTS :: [6]int{22, 28, 28, 28, 29, 29}
LEVEL_PLATFORMS := [164]Level_Platform{
	{{1770, 500, 460, 28}},
	{{2750, 430, 470, 28}},
	{{3700, 490, 500, 28}},
	{{4520, 420, 360, 28}},
	{{620, 520, 220, 28}}, {{1020, 440, 200, 28}}, {{1440, 360, 220, 28}},
	{{2320, 500, 220, 28}}, {{2500, 410, 180, 28}}, {{3300, 500, 220, 28}}, {{3470, 400, 200, 28}},
	{{4250, 500, 220, 28}}, {{4350, 360, 190, 28}}, {{5200, 500, 220, 28}}, {{5580, 420, 200, 28}}, {{5960, 340, 200, 28}},
	{{6450, 500, 220, 28}}, {{6800, 420, 190, 28}}, {{7350, 500, 220, 28}}, {{7740, 420, 190, 28}},
	{{3220, 680, 220, 24}}, {{6750, 680, 210, 24}},
	{{650, 520, 220, 28}}, {{1050, 450, 190, 28}}, {{1450, 370, 220, 28}},
	{{2110, 510, 240, 28}}, {{2510, 430, 190, 28}}, {{2890, 350, 200, 28}},
	{{3550, 500, 230, 28}}, {{3950, 420, 190, 28}}, {{4350, 340, 210, 28}},
	{{5050, 500, 240, 28}}, {{5450, 420, 190, 28}}, {{5850, 340, 210, 28}},
	{{6450, 500, 220, 28}}, {{6740, 430, 190, 28}}, {{6900, 350, 170, 28}}, {{7050, 500, 150, 28}},
	{{1610, 680, 980, 24}}, {{4710, 680, 1080, 24}},
	{{2370, 630, 130, 24}}, {{2490, 600, 110, 24}}, {{5530, 630, 130, 24}}, {{5650, 600, 110, 24}},
	{{760, 430, 200, 24}}, {{920, 360, 240, 24}}, {{1120, 300, 420, 24}},
	{{3470, 390, 220, 24}}, {{3680, 320, 500, 24}}, {{4160, 260, 220, 24}},
	{{650, 520, 200, 28}}, {{1030, 450, 190, 28}}, {{1430, 390, 230, 28}},
	{{1950, 500, 220, 28}}, {{2350, 430, 200, 28}}, {{2760, 360, 220, 28}},
	{{3420, 500, 230, 28}}, {{3830, 430, 200, 28}}, {{4240, 360, 220, 28}},
	{{4930, 500, 240, 28}}, {{5360, 430, 200, 28}}, {{5790, 360, 220, 28}},
	{{900, 350, 150, 24}}, {{2600, 300, 160, 24}}, {{4000, 300, 160, 24}}, {{5550, 300, 160, 24}},
	{{1710, 680, 980, 24}}, {{4910, 680, 1080, 24}},
	{{2470, 630, 130, 24}}, {{2590, 600, 110, 24}}, {{5870, 630, 130, 24}}, {{5990, 600, 110, 24}},
	{{850, 430, 200, 24}}, {{1030, 360, 240, 24}}, {{1260, 300, 420, 24}},
	{{3000, 390, 240, 24}}, {{3220, 320, 480, 24}}, {{3650, 270, 250, 24}},
	{{690, 500, 220, 28}}, {{1100, 430, 200, 28}}, {{1510, 360, 220, 28}},
	{{2180, 500, 240, 28}}, {{2600, 430, 200, 28}}, {{3020, 350, 220, 28}},
	{{3700, 500, 240, 28}}, {{4140, 430, 200, 28}}, {{4580, 350, 220, 28}},
	{{5260, 500, 240, 28}}, {{5700, 430, 200, 28}}, {{6140, 350, 220, 28}},
	{{900, 330, 160, 24}}, {{2800, 285, 170, 24}}, {{4300, 285, 170, 24}}, {{5860, 290, 170, 24}},
	{{1810, 680, 980, 24}}, {{5510, 680, 1180, 24}},
	{{2540, 630, 130, 24}}, {{2660, 600, 110, 24}}, {{6420, 630, 130, 24}}, {{6540, 600, 110, 24}},
	{{950, 420, 200, 24}}, {{1130, 350, 240, 24}}, {{1360, 280, 420, 24}},
	{{3000, 400, 240, 24}}, {{3220, 330, 480, 24}}, {{3650, 270, 250, 24}},
	{{680, 500, 220, 28}}, {{1090, 430, 200, 28}}, {{1500, 350, 220, 28}},
	{{2160, 500, 240, 28}}, {{2600, 420, 200, 28}}, {{3040, 340, 220, 28}},
	{{3740, 500, 240, 28}}, {{4180, 420, 200, 28}}, {{4620, 340, 220, 28}},
	{{5320, 500, 240, 28}}, {{5760, 420, 200, 28}}, {{6200, 340, 220, 28}},
	{{900, 320, 160, 24}}, {{2800, 280, 170, 24}}, {{4400, 270, 170, 24}}, {{6020, 280, 170, 24}},
	{{1660, 680, 1030, 24}}, {{5710, 680, 1280, 24}},
	{{2490, 630, 130, 24}}, {{2610, 600, 110, 24}}, {{6720, 630, 130, 24}}, {{6840, 600, 110, 24}},
	{{900, 400, 200, 24}}, {{1080, 330, 240, 24}}, {{1310, 260, 400, 24}},
	{{4300, 400, 240, 24}}, {{4520, 330, 480, 24}}, {{4960, 260, 220, 24}},
	{{270, 680, 320, 24}},
	{{700, 500, 220, 28}}, {{1120, 420, 200, 28}}, {{1540, 340, 220, 28}},
	{{2240, 500, 240, 28}}, {{2680, 420, 200, 28}}, {{3120, 340, 220, 28}},
	{{3840, 500, 240, 28}}, {{4280, 420, 200, 28}}, {{4720, 340, 220, 28}},
	{{5480, 500, 240, 28}}, {{5920, 420, 200, 28}}, {{6360, 340, 220, 28}},
	{{920, 320, 160, 24}}, {{2880, 280, 170, 24}}, {{4480, 270, 170, 24}}, {{6200, 280, 170, 24}},
	{{1860, 680, 1180, 24}}, {{6210, 680, 1380, 24}},
	{{2780, 630, 130, 24}}, {{2900, 600, 110, 24}}, {{7320, 630, 130, 24}}, {{7440, 600, 110, 24}},
	{{1000, 400, 200, 24}}, {{1180, 330, 240, 24}}, {{1410, 260, 420, 24}},
	{{4700, 400, 240, 24}}, {{4920, 330, 480, 24}}, {{5350, 260, 220, 24}},
	{{310, 680, 320, 24}},
}

OPTIONAL_ROOM_WIDTH :: f32(WINDOW_WIDTH)
OPTIONAL_ROOM_BOSS_HEALTH :: 9
LOWER_PASSAGE_FLOOR_Y :: f32(680)
OPTIONAL_ROOM_PLATFORMS := [5]Level_Platform{
	{{210, 500, 190, 24}},
	{{450, 420, 170, 24}},
	{{720, 350, 190, 24}},
	{{950, 430, 170, 24}},
	{{1040, 520, 160, 24}},
}

play_area_width :: proc(game: ^Game_State) -> f32 {
	if game.level_run.in_optional_room {
		return OPTIONAL_ROOM_WIDTH
	}
	return LEVELS[game.active_level].bounds.width
}

level_platform_start :: proc(level_id: int) -> int {
	platform_counts := LEVEL_PLATFORM_COUNTS
	start := 0
	for i in 0..<level_id {
		start += platform_counts[i]
	}
	return start
}

level_platform_count :: proc(level_id: int) -> int {
	platform_counts := LEVEL_PLATFORM_COUNTS
	return platform_counts[level_id]
}

level_ground_y_for_level :: proc(level_id: int) -> f32 {
	if level_id == 0 {
		return level_ground_y()
	}
	return f32(WINDOW_HEIGHT)-160
}

level_camera_target_y :: proc(level_id: int) -> f32 {
	target_y := f32(WINDOW_HEIGHT)/2
	if level_id != 0 {
		target_y += 30
	}
	return target_y
}

level_has_ground_at :: proc(level_id: int, world_x: f32) -> bool {
	if level_id == 0 {
		return !(world_x >= 1650 && world_x <= 1800) &&
		       !(world_x >= 3220 && world_x <= 3440) &&
		       !(world_x >= 5050 && world_x <= 5270) &&
		       !(world_x >= 6750 && world_x <= 6960) &&
		       !(world_x >= 7960 && world_x <= 8180)
	}
	if level_id == 1 {
		return !(world_x >= 1600 && world_x <= 2600) &&
		       !(world_x >= 3300 && world_x <= 3500) &&
		       !(world_x >= 4700 && world_x <= 5800) &&
		       !(world_x >= 6300 && world_x <= 6500)
	}
	if level_id == 2 {
		return !(world_x >= 1700 && world_x <= 2700) &&
		       !(world_x >= 3400 && world_x <= 3650) &&
		       !(world_x >= 4900 && world_x <= 6000) &&
		       !(world_x >= 6600 && world_x <= 6800)
	}
	if level_id == 3 {
		return !(world_x >= 1800 && world_x <= 2800) &&
		       !(world_x >= 3600 && world_x <= 3820) &&
		       !(world_x >= 5500 && world_x <= 6700) &&
		       !(world_x >= 7100 && world_x <= 7340)
	}
	if level_id == 4 {
		return !(world_x >= 260 && world_x <= 600) &&
		       !(world_x >= 1650 && world_x <= 2750) &&
		       !(world_x >= 3800 && world_x <= 4050) &&
		       !(world_x >= 5700 && world_x <= 7000) &&
		       !(world_x >= 7600 && world_x <= 7850)
	}
	if level_id == 5 {
		return !(world_x >= 300 && world_x <= 650) &&
		       !(world_x >= 1850 && world_x <= 3050) &&
		       !(world_x >= 4000 && world_x <= 4250) &&
		       !(world_x >= 6200 && world_x <= 7600) &&
		       !(world_x >= 8300 && world_x <= 8550)
	}
	return true
}

level_has_lower_passage :: proc(level_id: int, world_x: f32) -> bool {
	if level_id == 0 {
		return (world_x >= 3220 && world_x <= 3440) ||
		       (world_x >= 6750 && world_x <= 6960)
	}
	if level_id == 1 {
		return (world_x >= 1600 && world_x <= 2600) ||
		       (world_x >= 4700 && world_x <= 5800)
	}
	if level_id == 2 {
		return (world_x >= 1700 && world_x <= 2700) ||
		       (world_x >= 4900 && world_x <= 6000)
	}
	if level_id == 3 {
		return (world_x >= 1800 && world_x <= 2800) ||
		       (world_x >= 5500 && world_x <= 6700)
	}
	if level_id == 4 {
		return (world_x >= 260 && world_x <= 600) ||
		       (world_x >= 1650 && world_x <= 2750) ||
		       (world_x >= 5700 && world_x <= 7000)
	}
	if level_id == 5 {
		return (world_x >= 300 && world_x <= 650) ||
		       (world_x >= 1850 && world_x <= 3050) ||
		       (world_x >= 6200 && world_x <= 7600)
	}
	return false
}

level_support_y :: proc(world_x: f32) -> f32 {
	return level_support_y_for_level(0, world_x)
}

level_support_y_for_level :: proc(level_id: int, world_x: f32) -> f32 {
	support_y := level_ground_y_for_level(level_id)
	if !level_has_ground_at(level_id, world_x) {
		support_y = f32(WINDOW_HEIGHT + 500)
	}
	start := level_platform_start(level_id)
	for i in 0..<level_platform_count(level_id) {
		platform := LEVEL_PLATFORMS[start+i]
		if world_x >= platform.bounds.x && world_x <= platform.bounds.x+platform.bounds.width {
			support_y = min_f32(support_y, platform.bounds.y)
		}
	}
	return support_y
}

resolve_player_platform_landing :: proc(player: ^Player, previous_y: f32) -> bool {
	return resolve_player_platform_landing_for_level(player, previous_y, 0)
}

resolve_player_platform_landing_for_game :: proc(player: ^Player, previous_y: f32, game: ^Game_State) -> bool {
	if !game.level_run.in_optional_room {
		return resolve_player_platform_landing_for_level(player, previous_y, game.active_level)
	}
	if player.velocity_y < 0 {
		return false
	}
	previous_bottom := previous_y + player.radius
	current_bottom := player.position.y + player.radius
	for platform in OPTIONAL_ROOM_PLATFORMS {
		horizontally_overlaps := player.position.x+player.radius > platform.bounds.x &&
		                         player.position.x-player.radius < platform.bounds.x+platform.bounds.width
		if horizontally_overlaps && previous_bottom <= platform.bounds.y && current_bottom >= platform.bounds.y {
			player.position.y = platform.bounds.y-player.radius
			player.velocity_y = 0
			player.grounded = true
			return true
		}
	}
	return false
}

resolve_player_platform_landing_for_level :: proc(player: ^Player, previous_y: f32, level_id: int) -> bool {
	if player.velocity_y < 0 {
		return false
	}

	previous_bottom := previous_y + player.radius
	current_bottom := player.position.y + player.radius
	start := level_platform_start(level_id)
	for i in 0..<level_platform_count(level_id) {
		platform := LEVEL_PLATFORMS[start+i]
		top := platform.bounds.y
		horizontally_overlaps := player.position.x+player.radius > platform.bounds.x &&
		                         player.position.x-player.radius < platform.bounds.x+platform.bounds.width
		if horizontally_overlaps && previous_bottom <= top && current_bottom >= top {
			player.position.y = top-player.radius
			player.velocity_y = 0
			player.grounded = true
			return true
		}
	}
	return false
}

render_level_platforms :: proc(game: ^Game_State) {
	if game.level_run.in_optional_room {
		for platform in OPTIONAL_ROOM_PLATFORMS {
			render_themed_platform(game.assets, LEVELS[game.active_level].theme, platform.bounds)
		}
		return
	}
	start := level_platform_start(game.active_level)
	for i in 0..<level_platform_count(game.active_level) {
		platform := LEVEL_PLATFORMS[start+i]
		render_themed_platform(game.assets, LEVELS[game.active_level].theme, platform.bounds)
	}
}

render_themed_platform :: proc(assets: Game_Assets, theme: Level_Theme, bounds: rl.Rectangle) {
	if theme == .RUINS {
		render_ruins_platform(assets, bounds)
	} else if theme == .DESERT_RUINS {
		render_desert_platform(assets, bounds)
	} else if theme == .CAVES {
		render_cave_platform(assets, bounds)
	} else {
		rl.DrawRectangleRec(bounds, rl.Color{44, 37, 63, 255})
		rl.DrawRectangle(i32(bounds.x), i32(bounds.y), i32(bounds.width), 6, rl.Color{141, 110, 190, 255})
		rl.DrawRectangleLinesEx(bounds, 2, rl.Color{91, 77, 123, 255})
	}
}

render_desert_platform :: proc(assets: Game_Assets, bounds: rl.Rectangle) {
	rl.DrawRectangleRec(bounds, rl.Color{111, 71, 45, 255})
	rl.DrawRectangle(i32(bounds.x), i32(bounds.y), i32(bounds.width), 5, rl.Color{239, 183, 108, 255})
	rl.DrawRectangleLinesEx(bounds, 2, rl.Color{73, 48, 37, 255})
	for x := bounds.x; x < bounds.x+bounds.width; x += 16 {
		width := min_f32(16, bounds.x+bounds.width-x)
		rl.DrawTexturePro(
			assets.desert_ruins,
			rl.Rectangle{16, 16, width, 16},
			rl.Rectangle{x, bounds.y+5, width, 16},
			{0, 0},
			0,
			rl.Color{246, 209, 157, 210},
		)
	}
}

render_ruins_platform :: proc(assets: Game_Assets, bounds: rl.Rectangle) {
	rl.DrawRectangleRec(bounds, rl.Color{96, 78, 53, 255})
	rl.DrawRectangle(i32(bounds.x), i32(bounds.y), i32(bounds.width), 7, rl.Color{219, 180, 110, 255})
	rl.DrawRectangleLinesEx(bounds, 2, rl.Color{63, 57, 48, 255})
	tile_width := f32(8)
	for x := bounds.x; x < bounds.x+bounds.width; x += tile_width {
		width := min_f32(tile_width, bounds.x+bounds.width-x)
		rl.DrawTexturePro(
			assets.ruins_tiles,
			rl.Rectangle{0, 32, width, 8},
			rl.Rectangle{x, bounds.y-5, width, 8},
			{0, 0},
			0,
			rl.WHITE,
		)
	}
	for x := bounds.x; x < bounds.x+bounds.width; x += 32 {
		width := min_f32(32, bounds.x+bounds.width-x)
		rl.DrawTexturePro(
			assets.desert_ruins,
			rl.Rectangle{16, 16, width, 16},
			rl.Rectangle{x, bounds.y+8, width, 16},
			{0, 0},
			0,
			rl.Color{225, 203, 160, 185},
		)
	}
}

render_cave_platform :: proc(assets: Game_Assets, bounds: rl.Rectangle) {
	rl.DrawRectangleRec(bounds, rl.Color{54, 43, 46, 255})
	rl.DrawRectangle(i32(bounds.x), i32(bounds.y), i32(bounds.width), 7, rl.Color{125, 92, 82, 255})
	rl.DrawRectangleLinesEx(bounds, 2, rl.Color{31, 24, 31, 255})
	rl.DrawTexturePro(
		assets.cave_main_level,
		rl.Rectangle{16, 96, 48, 16},
		rl.Rectangle{bounds.x, bounds.y-4, bounds.width, 16},
		{0, 0},
		0,
		rl.Color{180, 170, 170, 220},
	)
}
