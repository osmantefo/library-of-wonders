package main

import rl "vendor:raylib"

Level_Platform :: struct {
	bounds: rl.Rectangle,
}

Lower_Room_Config :: struct {
	start_x:     f32,
	end_x:       f32,
	entry_x:     f32,
	exit_x:      f32,
	secret_door_x: f32,
	dead_end:    bool,
	enemy_types: [2]Creature_Type,
	enemy_count: int,
}

LEVEL_PLATFORM_COUNTS :: [6]int{21, 22, 22, 22, 25, 25}
LEVEL_PLATFORMS := [137]Level_Platform{
	{{1770, 500, 460, 28}},
	{{2750, 430, 470, 28}},
	{{3700, 490, 500, 28}},
	{{4520, 420, 360, 28}},
	{{620, 520, 220, 28}}, {{1020, 440, 200, 28}}, {{1440, 360, 220, 28}},
	{{2320, 500, 220, 28}}, {{2500, 410, 180, 28}}, {{3300, 500, 220, 28}}, {{3470, 400, 200, 28}},
	{{4250, 500, 220, 28}}, {{4350, 360, 190, 28}}, {{5200, 500, 220, 28}}, {{5580, 420, 200, 28}}, {{5960, 340, 200, 28}},
	{{6450, 500, 220, 28}}, {{6800, 420, 190, 28}}, {{7350, 500, 220, 28}}, {{7740, 420, 190, 28}},
	{{6750, 680, 210, 24}},
	{{650, 520, 220, 28}}, {{1050, 450, 190, 28}}, {{1450, 370, 220, 28}},
	{{2110, 510, 240, 28}}, {{2510, 430, 190, 28}}, {{2890, 350, 200, 28}},
	{{3550, 500, 230, 28}}, {{3950, 420, 190, 28}}, {{4350, 340, 210, 28}},
	{{5050, 500, 240, 28}}, {{5450, 420, 190, 28}}, {{5850, 340, 210, 28}},
	{{6450, 500, 220, 28}}, {{6740, 430, 190, 28}}, {{6900, 350, 170, 28}}, {{7050, 500, 150, 28}},
	{{1610, 850, 980, 24}}, {{4710, 850, 1080, 24}},
	{{2150, 740, 180, 24}}, {{2190, 630, 180, 24}}, {{5530, 740, 180, 24}}, {{5590, 630, 180, 24}},
	{{650, 520, 200, 28}}, {{1030, 450, 190, 28}}, {{1430, 390, 230, 28}},
	{{1950, 500, 220, 28}}, {{2350, 430, 200, 28}}, {{2760, 360, 220, 28}},
	{{3420, 500, 230, 28}}, {{3830, 430, 200, 28}}, {{4240, 360, 220, 28}},
	{{4930, 500, 240, 28}}, {{5360, 430, 200, 28}}, {{5790, 360, 220, 28}},
	{{900, 350, 150, 24}}, {{2600, 300, 160, 24}}, {{4000, 300, 160, 24}}, {{5550, 300, 160, 24}},
	{{1710, 850, 980, 24}}, {{4910, 850, 1080, 24}},
	{{2150, 740, 180, 24}}, {{2190, 630, 180, 24}}, {{5810, 740, 180, 24}}, {{5850, 630, 180, 24}},
	{{690, 500, 220, 28}}, {{1100, 430, 200, 28}}, {{1510, 360, 220, 28}},
	{{2180, 500, 240, 28}}, {{2600, 430, 200, 28}}, {{3020, 350, 220, 28}},
	{{3700, 500, 240, 28}}, {{4140, 430, 200, 28}}, {{4580, 350, 220, 28}},
	{{5260, 500, 240, 28}}, {{5700, 430, 200, 28}}, {{6140, 350, 220, 28}},
	{{900, 330, 160, 24}}, {{2800, 285, 170, 24}}, {{4300, 285, 170, 24}}, {{5860, 290, 170, 24}},
	{{1810, 850, 980, 24}}, {{5510, 850, 1180, 24}},
	{{2560, 740, 180, 24}}, {{2600, 630, 180, 24}}, {{6460, 740, 180, 24}}, {{6500, 630, 180, 24}},
	{{680, 500, 220, 28}}, {{1090, 430, 200, 28}}, {{1500, 350, 220, 28}},
	{{2160, 500, 240, 28}}, {{2600, 420, 200, 28}}, {{3040, 340, 220, 28}},
	{{3740, 500, 240, 28}}, {{4180, 420, 200, 28}}, {{4620, 340, 220, 28}},
	{{5320, 500, 240, 28}}, {{5760, 420, 200, 28}}, {{6200, 340, 220, 28}},
	{{900, 320, 160, 24}}, {{2800, 280, 170, 24}}, {{4400, 270, 170, 24}}, {{6020, 280, 170, 24}},
	{{1660, 850, 1030, 24}}, {{5710, 850, 1280, 24}},
	{{2150, 740, 180, 24}}, {{2190, 630, 180, 24}}, {{6760, 740, 180, 24}}, {{6800, 630, 180, 24}},
	{{210, 850, 500, 24}}, {{370, 740, 180, 24}}, {{330, 630, 180, 24}},
	{{700, 500, 220, 28}}, {{1120, 420, 200, 28}}, {{1540, 340, 220, 28}},
	{{2240, 500, 240, 28}}, {{2680, 420, 200, 28}}, {{3120, 340, 220, 28}},
	{{3840, 500, 240, 28}}, {{4280, 420, 200, 28}}, {{4720, 340, 220, 28}},
	{{5480, 500, 240, 28}}, {{5920, 420, 200, 28}}, {{6360, 340, 220, 28}},
	{{920, 320, 160, 24}}, {{2880, 280, 170, 24}}, {{4480, 270, 170, 24}}, {{6200, 280, 170, 24}},
	{{1860, 850, 1180, 24}}, {{6210, 850, 1380, 24}},
	{{2350, 740, 180, 24}}, {{2390, 630, 180, 24}}, {{7360, 740, 180, 24}}, {{7400, 630, 180, 24}},
	{{230, 850, 500, 24}}, {{410, 740, 180, 24}}, {{370, 630, 180, 24}},
}

OPTIONAL_ROOM_WIDTH :: f32(WINDOW_WIDTH)
OPTIONAL_ROOM_BOSS_HEALTH :: 9
LOWER_PASSAGE_FLOOR_Y :: f32(850)
LOWER_SHAFT_HALF_WIDTH :: f32(105)
LOWER_ROOM_ESCAPE_STEP_COUNT :: 4
LOWER_ROOM_ESCAPE_STEP_HEIGHT :: f32(70)
LOWER_ROOM_DOOR_HALF_WIDTH :: f32(32)
LOWER_ROOM_COUNT :: [6]int{0, 2, 2, 2, 3, 3}
LEVEL_LOWER_ROOMS := [6][3]Lower_Room_Config{
	{},
	{
		{start_x = 1600, end_x = 2600, entry_x = 1850, secret_door_x = 2400, dead_end = true, enemy_types = {.SKELETON, .GOBLIN}, enemy_count = 2},
		{start_x = 4700, end_x = 5800, entry_x = 4900, exit_x = 5650, enemy_types = {.MUSHROOM, .FLYING_EYE}, enemy_count = 2},
		{},
	},
	{
		{start_x = 1700, end_x = 2700, entry_x = 1850, dead_end = true, enemy_types = {.MUSHROOM, .GOBLIN}, enemy_count = 2},
		{start_x = 4900, end_x = 6000, entry_x = 5250, exit_x = 5900, secret_door_x = 5500, enemy_types = {.SKELETON, .GOBLIN}, enemy_count = 1},
		{},
	},
	{
		{start_x = 1800, end_x = 2800, entry_x = 1900, exit_x = 2700, enemy_types = {.GOBLIN, .SKELETON}, enemy_count = 1},
		{start_x = 5500, end_x = 6700, entry_x = 5600, exit_x = 6600, secret_door_x = 6200, enemy_types = {.SKELETON, .MUSHROOM}, enemy_count = 2},
		{},
	},
	{
		{start_x = 200, end_x = 720, entry_x = 580, exit_x = 320, enemy_types = {.MUSHROOM, .SKELETON}, enemy_count = 1},
		{start_x = 1650, end_x = 2750, entry_x = 1900, dead_end = true, enemy_types = {.FLYING_EYE, .SKELETON}, enemy_count = 2},
		{start_x = 5700, end_x = 7000, entry_x = 6000, exit_x = 6900, secret_door_x = 6500, enemy_types = {.GOBLIN, .MUSHROOM}, enemy_count = 2},
	},
	{
		{start_x = 220, end_x = 740, entry_x = 620, exit_x = 340, enemy_types = {.MUSHROOM, .SKELETON}, enemy_count = 1},
		{start_x = 1850, end_x = 3050, entry_x = 2000, dead_end = true, enemy_types = {.SKELETON, .GOBLIN}, enemy_count = 2},
		{start_x = 6200, end_x = 7600, entry_x = 6600, exit_x = 7500, secret_door_x = 7100, enemy_types = {.FLYING_EYE, .SKELETON}, enemy_count = 2},
	},
}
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

level_camera_target_y_for_player :: proc(level_id: int, player_y: f32) -> f32 {
	target_y := level_camera_target_y(level_id)
	if level_id == 0 {
		return target_y
	}
	ground_y := level_ground_y_for_level(level_id)
	if player_y > ground_y+40 {
		return player_y-150
	}
	if player_y < ground_y-170 {
		return player_y+100
	}
	return target_y
}

lower_room_count :: proc(level_id: int) -> int {
	counts := LOWER_ROOM_COUNT
	return counts[level_id]
}

lower_room_at :: proc(level_id, room_index: int) -> Lower_Room_Config {
	rooms := LEVEL_LOWER_ROOMS
	return rooms[level_id][room_index]
}

lower_room_escape_platform :: proc(room: Lower_Room_Config, step_index: int) -> Level_Platform {
	return Level_Platform{{
		room.entry_x-72,
		LOWER_PASSAGE_FLOOR_Y-f32(step_index+1)*LOWER_ROOM_ESCAPE_STEP_HEIGHT,
		144,
		18,
	}}
}

level_ground_blocks_player_for_game :: proc(game: ^Game_State, world_x, player_radius: f32) -> bool {
	if game.level_run.in_optional_room {
		return true
	}
	return level_ground_blocks_player_at(game.active_level, world_x, player_radius)
}

lower_room_shaft_contains :: proc(room: Lower_Room_Config, world_x: f32) -> bool {
	if abs_f32(world_x-room.entry_x) <= LOWER_SHAFT_HALF_WIDTH {
		return true
	}
	return room.exit_x > 0 && abs_f32(world_x-room.exit_x) <= LOWER_SHAFT_HALF_WIDTH
}

lower_room_shaft_clear_for_player :: proc(level_id: int, world_x, player_radius: f32) -> bool {
	clear_half_width := LOWER_SHAFT_HALF_WIDTH-player_radius
	if clear_half_width <= 0 {
		return false
	}
	for room_index in 0..<lower_room_count(level_id) {
		room := lower_room_at(level_id, room_index)
		if abs_f32(world_x-room.entry_x) <= clear_half_width {
			return true
		}
		if room.exit_x > 0 && abs_f32(world_x-room.exit_x) <= clear_half_width {
			return true
		}
	}
	return false
}

lower_room_index_at_x :: proc(level_id: int, world_x: f32) -> int {
	for room_index in 0..<lower_room_count(level_id) {
		room := lower_room_at(level_id, room_index)
		if world_x >= room.start_x && world_x <= room.end_x {
			return room_index
		}
	}
	return -1
}

level_is_open_pit_at :: proc(level_id: int, world_x: f32) -> bool {
	if level_id == 1 {
		return (world_x >= 3300 && world_x <= 3500) ||
		       (world_x >= 6300 && world_x <= 6500)
	}
	if level_id == 2 {
		return (world_x >= 3400 && world_x <= 3650) ||
		       (world_x >= 6600 && world_x <= 6800)
	}
	if level_id == 3 {
		return (world_x >= 3600 && world_x <= 3820) ||
		       (world_x >= 7100 && world_x <= 7340)
	}
	if level_id == 4 {
		return (world_x >= 3800 && world_x <= 4050) ||
		       (world_x >= 7600 && world_x <= 7850)
	}
	if level_id == 5 {
		return (world_x >= 4000 && world_x <= 4250) ||
		       (world_x >= 8300 && world_x <= 8550)
	}
	return false
}

lower_room_shaft_at :: proc(level_id: int, world_x: f32) -> bool {
	for room_index in 0..<lower_room_count(level_id) {
		if lower_room_shaft_contains(lower_room_at(level_id, room_index), world_x) {
			return true
		}
	}
	return false
}

level_has_ground_at :: proc(level_id: int, world_x: f32) -> bool {
	if level_id == 0 {
		return !(world_x >= 1650 && world_x <= 1800) &&
		       !(world_x >= 3220 && world_x <= 3440) &&
		       !(world_x >= 5050 && world_x <= 5270) &&
		       !(world_x >= 6750 && world_x <= 6960) &&
		       !(world_x >= 7960 && world_x <= 8180)
	}
	if level_is_open_pit_at(level_id, world_x) {
		return false
	}
	return !lower_room_shaft_at(level_id, world_x)
}

level_ground_blocks_player_at :: proc(level_id: int, world_x, player_radius: f32) -> bool {
	if level_id == 0 {
		return level_has_ground_at(level_id, world_x)
	}
	if level_is_open_pit_at(level_id, world_x) {
		return false
	}
	for room_index in 0..<lower_room_count(level_id) {
		room := lower_room_at(level_id, room_index)
		if abs_f32(world_x-room.entry_x) <= LOWER_SHAFT_HALF_WIDTH {
			return abs_f32(world_x-room.entry_x) > LOWER_SHAFT_HALF_WIDTH-player_radius
		}
		if room.exit_x > 0 && abs_f32(world_x-room.exit_x) <= LOWER_SHAFT_HALF_WIDTH {
			return abs_f32(world_x-room.exit_x) > LOWER_SHAFT_HALF_WIDTH-player_radius
		}
	}
	return true
}

level_has_lower_passage :: proc(level_id: int, world_x: f32) -> bool {
	if level_id == 0 {
		return (world_x >= 3220 && world_x <= 3440) ||
		       (world_x >= 6750 && world_x <= 6960)
	}
	for room_index in 0..<lower_room_count(level_id) {
		room := lower_room_at(level_id, room_index)
		if world_x >= room.start_x && world_x <= room.end_x {
			return true
		}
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
		if resolve_lower_room_floor_landing(player, previous_y, game.active_level) {
			return true
		}
		if resolve_player_platform_landing_for_level(player, previous_y, game.active_level) {
			return true
		}
		if player.velocity_y < 0 {
			return false
		}
		previous_bottom := previous_y + player.radius
		current_bottom := player.position.y + player.radius
		for room_index in 0..<lower_room_count(game.active_level) {
			room := lower_room_at(game.active_level, room_index)
			for step_index in 0..<LOWER_ROOM_ESCAPE_STEP_COUNT {
				platform := lower_room_escape_platform(room, step_index)
				horizontally_overlaps := player.position.x+player.radius > platform.bounds.x &&
				                         player.position.x-player.radius < platform.bounds.x+platform.bounds.width
				if horizontally_overlaps &&
				   previous_bottom <= platform.bounds.y &&
				   current_bottom >= platform.bounds.y {
					player.position.y = platform.bounds.y-player.radius
					player.velocity_y = 0
					player.grounded = true
					return true
				}
			}
		}
		return false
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

resolve_lower_room_floor_landing :: proc(player: ^Player, previous_y: f32, level_id: int) -> bool {
	if player.velocity_y < 0 {
		return false
	}
	room_index := lower_room_index_at_x(level_id, player.position.x)
	if room_index < 0 {
		return false
	}
	previous_bottom := previous_y+player.radius
	current_bottom := player.position.y+player.radius
	if previous_bottom <= LOWER_PASSAGE_FLOOR_Y && current_bottom >= LOWER_PASSAGE_FLOOR_Y {
		player.position.y = LOWER_PASSAGE_FLOOR_Y-player.radius
		player.velocity_y = 0
		player.grounded = true
		return true
	}
	return false
}

resolve_lower_room_side_walls_for_game :: proc(player: ^Player, previous_x: f32, game: ^Game_State) {
	if !game.level_run.in_optional_room {
		resolve_lower_room_side_walls(player, previous_x, game.active_level)
	}
}

resolve_lower_room_ceiling_for_game :: proc(player: ^Player, previous_y: f32, game: ^Game_State) -> bool {
	if game.level_run.in_optional_room {
		return false
	}
	return resolve_lower_room_ceiling(player, previous_y, game.active_level)
}

resolve_lower_room_side_walls :: proc(player: ^Player, previous_x: f32, level_id: int) {
	ground_y := level_ground_y_for_level(level_id)
	if player.position.y+player.radius <= ground_y {
		return
	}
	for room_index in 0..<lower_room_count(level_id) {
		room := lower_room_at(level_id, room_index)
		movement_left := min_f32(previous_x, player.position.x)
		movement_right := max_f32(previous_x, player.position.x)
		if movement_right+player.radius < room.start_x ||
		   movement_left-player.radius > room.end_x {
			continue
		}
		player.position.x = clamp_f32(
			player.position.x,
			room.start_x+player.radius,
			room.end_x-player.radius,
		)
		return
	}
}

resolve_lower_room_ceiling :: proc(player: ^Player, previous_y: f32, level_id: int) -> bool {
	if player.velocity_y >= 0 {
		return false
	}
	ground_y := level_ground_y_for_level(level_id)
	previous_top := previous_y-player.radius
	current_top := player.position.y-player.radius
	if previous_top < ground_y ||
	   current_top > ground_y ||
	   lower_room_shaft_clear_for_player(level_id, player.position.x, player.radius) {
		return false
	}
	if lower_room_index_at_x(level_id, player.position.x) < 0 {
		return false
	}
	player.position.y = ground_y+player.radius
	player.velocity_y = 0
	return true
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
	for room_index in 0..<lower_room_count(game.active_level) {
		room := lower_room_at(game.active_level, room_index)
		for step_index in 0..<LOWER_ROOM_ESCAPE_STEP_COUNT {
			platform := lower_room_escape_platform(room, step_index)
			render_themed_platform(game.assets, LEVELS[game.active_level].theme, platform.bounds)
		}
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
