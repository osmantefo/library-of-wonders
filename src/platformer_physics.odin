package main

import rl "vendor:raylib"

Level_Platform :: struct {
	bounds: rl.Rectangle,
}

LEVEL_PLATFORM_COUNTS :: [6]int{22, 18, 18, 18, 18, 18}
LEVEL_PLATFORMS := [112]Level_Platform{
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
	{{3120, 680, 220, 24}}, {{4900, 680, 220, 24}},
	{{650, 520, 200, 28}}, {{1030, 450, 190, 28}}, {{1430, 390, 230, 28}},
	{{1950, 500, 220, 28}}, {{2350, 430, 200, 28}}, {{2760, 360, 220, 28}},
	{{3420, 500, 230, 28}}, {{3830, 430, 200, 28}}, {{4240, 360, 220, 28}},
	{{4930, 500, 240, 28}}, {{5360, 430, 200, 28}}, {{5790, 360, 220, 28}},
	{{900, 350, 150, 24}}, {{2600, 300, 160, 24}}, {{4000, 300, 160, 24}}, {{5550, 300, 160, 24}},
	{{3220, 680, 220, 24}}, {{5200, 680, 210, 24}},
	{{690, 500, 220, 28}}, {{1100, 430, 200, 28}}, {{1510, 360, 220, 28}},
	{{2180, 500, 240, 28}}, {{2600, 430, 200, 28}}, {{3020, 350, 220, 28}},
	{{3700, 500, 240, 28}}, {{4140, 430, 200, 28}}, {{4580, 350, 220, 28}},
	{{5260, 500, 240, 28}}, {{5700, 430, 200, 28}}, {{6140, 350, 220, 28}},
	{{900, 330, 160, 24}}, {{2800, 285, 170, 24}}, {{4300, 285, 170, 24}}, {{5860, 290, 170, 24}},
	{{3700, 680, 230, 24}}, {{5680, 680, 230, 24}},
	{{680, 500, 220, 28}}, {{1090, 430, 200, 28}}, {{1500, 350, 220, 28}},
	{{2160, 500, 240, 28}}, {{2600, 420, 200, 28}}, {{3040, 340, 220, 28}},
	{{3740, 500, 240, 28}}, {{4180, 420, 200, 28}}, {{4620, 340, 220, 28}},
	{{5320, 500, 240, 28}}, {{5760, 420, 200, 28}}, {{6200, 340, 220, 28}},
	{{900, 320, 160, 24}}, {{2800, 280, 170, 24}}, {{4400, 270, 170, 24}}, {{6020, 280, 170, 24}},
	{{3740, 680, 240, 24}}, {{5750, 680, 240, 24}},
	{{700, 500, 220, 28}}, {{1120, 420, 200, 28}}, {{1540, 340, 220, 28}},
	{{2240, 500, 240, 28}}, {{2680, 420, 200, 28}}, {{3120, 340, 220, 28}},
	{{3840, 500, 240, 28}}, {{4280, 420, 200, 28}}, {{4720, 340, 220, 28}},
	{{5480, 500, 240, 28}}, {{5920, 420, 200, 28}}, {{6360, 340, 220, 28}},
	{{920, 320, 160, 24}}, {{2880, 280, 170, 24}}, {{4480, 270, 170, 24}}, {{6200, 280, 170, 24}},
	{{3960, 680, 240, 24}}, {{6160, 680, 240, 24}},
}

OPTIONAL_ROOM_WIDTH :: f32(WINDOW_WIDTH)
OPTIONAL_ROOM_BOSS_HEALTH :: 9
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

level_has_ground_at :: proc(level_id: int, world_x: f32) -> bool {
	if level_id == 0 {
		return !(world_x >= 1650 && world_x <= 1800) &&
		       !(world_x >= 3220 && world_x <= 3440) &&
		       !(world_x >= 5050 && world_x <= 5270) &&
		       !(world_x >= 6750 && world_x <= 6960) &&
		       !(world_x >= 7960 && world_x <= 8180)
	}
	if level_id == 1 {
		return !(world_x >= 1700 && world_x <= 1920) &&
		       !(world_x >= 3120 && world_x <= 3340) &&
		       !(world_x >= 4900 && world_x <= 5120) &&
		       !(world_x >= 6100 && world_x <= 6320)
	}
	if level_id == 2 {
		return !(world_x >= 1700 && world_x <= 1900) &&
		       !(world_x >= 3220 && world_x <= 3440) &&
		       !(world_x >= 5200 && world_x <= 5410)
	}
	if level_id == 3 {
		return !(world_x >= 1820 && world_x <= 2050) &&
		       !(world_x >= 3700 && world_x <= 3930) &&
		       !(world_x >= 5680 && world_x <= 5910) &&
		       !(world_x >= 7000 && world_x <= 7210)
	}
	if level_id == 4 {
		return !(world_x >= 1760 && world_x <= 1990) &&
		       !(world_x >= 3740 && world_x <= 3980) &&
		       !(world_x >= 5750 && world_x <= 5990) &&
		       !(world_x >= 7250 && world_x <= 7480)
	}
	if level_id == 5 {
		return !(world_x >= 1840 && world_x <= 2080) &&
		       !(world_x >= 3960 && world_x <= 4200) &&
		       !(world_x >= 6160 && world_x <= 6400) &&
		       !(world_x >= 7680 && world_x <= 7920)
	}
	return true
}

level_has_lower_passage :: proc(level_id: int, world_x: f32) -> bool {
	if level_id == 0 {
		return (world_x >= 3220 && world_x <= 3440) ||
		       (world_x >= 6750 && world_x <= 6960)
	}
	if level_id == 1 {
		return (world_x >= 3120 && world_x <= 3340) ||
		       (world_x >= 4900 && world_x <= 5120)
	}
	if level_id == 2 {
		return (world_x >= 3220 && world_x <= 3440) ||
		       (world_x >= 5200 && world_x <= 5410)
	}
	if level_id == 3 {
		return (world_x >= 3700 && world_x <= 3930) ||
		       (world_x >= 5680 && world_x <= 5910)
	}
	if level_id == 4 {
		return (world_x >= 3740 && world_x <= 3980) ||
		       (world_x >= 5750 && world_x <= 5990)
	}
	if level_id == 5 {
		return (world_x >= 3960 && world_x <= 4200) ||
		       (world_x >= 6160 && world_x <= 6400)
	}
	return false
}

level_support_y :: proc(world_x: f32) -> f32 {
	return level_support_y_for_level(0, world_x)
}

level_support_y_for_level :: proc(level_id: int, world_x: f32) -> f32 {
	support_y := level_ground_y()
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
