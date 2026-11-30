package main

import "core:math"
import "core:strings"
import rl "vendor:raylib"

Book_Entrance :: struct {
    id:        int,
    room_id:   int,
    floor_index: int,
    title:     string,
    subtitle:  string,
    position:  rl.Vector2,
    level_id:  int,
    unlocked:  bool,
    completed: bool,
}

Level_Data :: struct {
    name:        string,
    description: string,
    spawn:       rl.Vector2,
    bounds:      rl.Rectangle,
	theme:       Level_Theme,
}

Level_Theme :: enum {
	CORRIDOR,
	PLACEHOLDER,
	DESERT_RUINS,
	RUINS,
	CAVES,
}

LEVELS := []Level_Data{
    {name = "The Clockwork Orchard", description = "Explore the old corridor, its buried passages, and a sealed guardian chamber.", spawn = {120, 0}, bounds = {0, 0, 8500, 720}, theme = .CORRIDOR},
    {name = "The Buried Kingdom", description = "Cross high sandstone galleries and explore long passages beneath the dunes.", spawn = {120, 0}, bounds = {0, 0, 7200, 720}, theme = .DESERT_RUINS},
    {name = "Atlas of Empires", description = "Climb forgotten galleries and uncover a buried route through the empire.", spawn = {120, 0}, bounds = {0, 0, 7600, 720}, theme = .RUINS},
    {name = "The Cartographer's Chronicle", description = "Follow broken map galleries above deep ruins and branching catacombs.", spawn = {120, 0}, bounds = {0, 0, 8400, 720}, theme = .RUINS},
    {name = "Field Guide to Impossible Beasts", description = "Explore an underground cavern with high ledges and drowned passages.", spawn = {780, 0}, bounds = {0, 0, 9000, 720}, theme = .CAVES},
    {name = "The Greenhouse at World's End", description = "Search a vast grotto across layered ledges and deep water-cut passages.", spawn = {780, 0}, bounds = {0, 0, 9600, 720}, theme = .CAVES},
}

OPTIONAL_ROOM_ENTRANCES :: [6]f32{5700, 3540, 2920, 3240, 3420, 3650}

update_level :: proc(game: ^Game_State, dt: f32) {
    if rl.IsKeyPressed(.ESCAPE) {
        game.pause_choice = 0
        game.screen = .PAUSED
        return
    }

	if rl.IsKeyPressed(.E) {
		if game.level_run.in_optional_room {
			if game.player.position.x <= 150 {
				leave_optional_room(game)
			}
		} else if is_near_optional_room_entrance(game) {
			enter_optional_room(game)
		}
	}

    update_platformer_player(game, dt)
	if game.screen != .LEVEL {
    	return
    }
	level := LEVELS[game.active_level]
	activate_lower_room_encounters(game)
	game.level_run.elapsed_time += dt
	if !game.level_run.in_optional_room {
		activate_level_checkpoint(game)
	}
	camera_half_width := game.camera.offset.x / game.camera.zoom
	area_width := play_area_width(game)
	camera_target_x := area_width / 2.0
	if area_width > camera_half_width * 2 {
	    camera_target_x = clamp_f32(game.player.position.x, camera_half_width, area_width - camera_half_width)
	}
	game.camera.target.x += (camera_target_x - game.camera.target.x) * min_f32(1, dt * 7)
	ground_y := level_ground_y_for_level(game.active_level)
	camera_target_y := level_camera_target_y(game.active_level)
	if game.player.position.y > ground_y+40 {
		camera_target_y = game.player.position.y-150
	} else if game.player.position.y < ground_y-170 {
		camera_target_y = game.player.position.y+100
	}
	game.camera.target.y += (camera_target_y-game.camera.target.y)*min_f32(1, dt*6)
	if game.active_level == 0 && !game.level_run.relic_collected {
	    relic_position := rl.Vector2{3160, LEVEL_PLATFORMS[1].bounds.y - 38}
	    if distance_squared(game.player.position, relic_position) <= 46 * 46 {
	        game.level_run.relic_collected = true
	        set_message(game, "You found a secret relic. Reach the exit to keep it.")
	    }
	}
	update_enemies(game, dt)
    if game.screen != .LEVEL {
    	return
    }

	complete_optional_room_if_defeated(game)

    if !game.level_run.in_optional_room && game.player.position.x >= level.bounds.width - 90 {
        complete_level(game)
    }
}

complete_optional_room_if_defeated :: proc(game: ^Game_State) {
	if !game.level_run.in_optional_room ||
	   game.level_run.optional_room_cleared ||
	   game.level_run.enemy_count == 0 ||
	   game.level_run.enemies[0].alive {
		return
	}
	game.level_run.optional_room_cleared = true
	game.player.health = min_int(game.player.max_health, game.player.health+20)
	set_message(game, "Guardian defeated. The chamber's cache restores some health.")
}

is_near_optional_room_entrance :: proc(game: ^Game_State) -> bool {
	if game.active_level < 0 || game.active_level >= len(OPTIONAL_ROOM_ENTRANCES) {
		return false
	}
	entrances := OPTIONAL_ROOM_ENTRANCES
	entrance_x := entrances[game.active_level]
	if entrance_x > 0 &&
	   game.player.grounded &&
	   abs_f32(game.player.position.x-entrance_x) <= 68 &&
	   abs_f32(game.player.position.y-(level_ground_y_for_level(game.active_level)-game.player.radius)) <= 32 {
		return true
	}
	for room_index in 0..<upper_room_count(game.active_level) {
		room := upper_room_at(game.active_level, room_index)
		door_x := room.end_x-48
		if room.boss_door &&
		   game.player.grounded &&
		   abs_f32(game.player.position.x-door_x) <= 56 &&
		   abs_f32(game.player.position.y-(room.floor_y-game.player.radius)) <= 32 {
			return true
		}
	}
	return false
}

enter_optional_room :: proc(game: ^Game_State) {
	if game.level_run.in_optional_room || !is_near_optional_room_entrance(game) {
		return
	}
	game.level_run.optional_room_return_position = game.player.position
	game.level_run.in_optional_room = true
	game.level_run.suspended_enemy_count = game.level_run.enemy_count
	for i in 0..<MAX_LEVEL_ENEMIES {
		game.level_run.suspended_enemies[i] = game.level_run.enemies[i]
	}
	game.level_run.enemy_count = 0
	game.level_run.projectile_count = 0
	for i in 0..<MAX_ENEMY_PROJECTILES {
		game.level_run.projectiles[i].active = false
	}
	ground_y := level_ground_y_for_level(game.active_level)
	game.player.position = {150, ground_y-game.player.radius}
	game.player.velocity_y = 0
	game.player.grounded = true
	game.player.is_attacking = false
	game.player.attack_time = 0
	game.player.is_crouching = false
	game.player.action = .NONE
	game.player.action_time = 0
	game.player.knockback_x = 0
	game.camera.target.x = OPTIONAL_ROOM_WIDTH/2

	if !game.level_run.optional_room_cleared {
		config := game.creature_catalog[int(Creature_Type.SKELETON)]
		game.level_run.enemy_count = 1
		game.level_run.enemies[0] = Enemy{
			type_id = .SKELETON,
			position = {940, level_ground_y_for_level(game.active_level)-config.collision_height/2},
			support_y = level_ground_y_for_level(game.active_level),
			home_x = 940,
			patrol_target = 720,
			health = OPTIONAL_ROOM_BOSS_HEALTH,
			alive = true,
			aggressive = true,
			grounded = true,
			last_attack_serial = -1,
		}
	}
}

leave_optional_room :: proc(game: ^Game_State) {
	if !game.level_run.in_optional_room {
		return
	}
	game.level_run.in_optional_room = false
	game.level_run.enemy_count = game.level_run.suspended_enemy_count
	for i in 0..<MAX_LEVEL_ENEMIES {
		game.level_run.enemies[i] = game.level_run.suspended_enemies[i]
	}
	game.level_run.suspended_enemy_count = 0
	game.player.position = game.level_run.optional_room_return_position
	game.player.velocity_y = 0
	game.player.grounded = true
	game.player.is_attacking = false
	game.player.attack_time = 0
	game.player.is_crouching = false
	game.player.action = .NONE
	game.player.action_time = 0
	game.player.knockback_x = 0
	game.camera.target.x = game.player.position.x
}

render_level :: proc(game: ^Game_State) {
    level := LEVELS[game.active_level]
    rl.ClearBackground(rl.Color{13, 15, 32, 255})

    rl.BeginMode2D(game.camera)
    view_height := f32(WINDOW_HEIGHT) / game.camera.zoom
    view_y := game.camera.target.y - view_height/2
    view_bottom := view_y + view_height
    ground_y := level_ground_y_for_level(game.active_level)
	if game.level_run.in_optional_room {
		render_optional_room_background(game, level, view_y, view_height)
    	render_level_ground(game.active_level, OPTIONAL_ROOM_WIDTH, ground_y, view_bottom, true)
		render_optional_room_frame(game, ground_y)
	} else {
		render_level_background(game, level, view_y, view_height)
    	render_level_ground(game.active_level, level.bounds.width, ground_y, view_bottom, false)
		render_upper_rooms(game, ground_y)
		if level.theme == .CAVES {
			render_cave_props(game, level)
		}
		if level.theme == .CORRIDOR {
			render_corridor_torches(game)
			if !game.level_run.relic_collected {
				render_secret_relic(game.level_run.animation_time)
			}
		}
		render_level_checkpoints(game)
		render_level_exit(level, ground_y)
		render_optional_room_entrance(game, ground_y)
	}
	render_level_platforms(game)
	render_enemies(game)
	render_level_player(game.player, game.assets)

	if !game.level_run.in_optional_room && level.theme == .CORRIDOR {
		render_corridor_layer(game.assets.corridor_near, 224, level.bounds.width, view_y, view_height)
		render_corridor_layer(game.assets.corridor_foreground, 224, level.bounds.width, view_y, view_height)
	} else if level.theme == .CAVES {
		render_cave_foreground(game, view_y, view_height)
	}
    rl.EndMode2D()

    ui_text(game.assets.ui_font, strings.clone_to_cstring(level.name, context.temp_allocator), 520, 20, 24, COLOR_GOLD)
    render_player_health(game)
	if game.level_run.in_optional_room {
		if game.level_run.optional_room_cleared {
			ui_text(game.assets.ui_font, strings.clone_to_cstring("GUARDIAN DEFEATED  |  E - EXIT CHAMBER", context.temp_allocator), 430, 56, 18, COLOR_ACCENT)
		} else {
			ui_text(game.assets.ui_font, strings.clone_to_cstring("OPTIONAL GUARDIAN CHAMBER  |  E - EXIT AT THE LEFT ARCH", context.temp_allocator), 330, 56, 18, COLOR_TEXT)
			render_optional_room_boss_hud(game)
		}
	} else if is_near_optional_room_entrance(game) {
		ui_text(game.assets.ui_font, strings.clone_to_cstring("E - ENTER THE OPTIONAL GUARDIAN CHAMBER", context.temp_allocator), 430, 56, 18, COLOR_ACCENT)
	} else if level.theme == .CORRIDOR {
        ui_text(game.assets.ui_font, strings.clone_to_cstring("Move: A/D    Jump: Space/W/Up    Attack: J/X    Esc: pause", context.temp_allocator), 28, WINDOW_HEIGHT - 40, 18, COLOR_TEXT)
        ui_text(game.assets.ui_font, strings.clone_to_cstring("Reach the glowing arch at the end of the corridor", context.temp_allocator), 520, 56, 16, COLOR_MUTED)
    } else {
        ui_text(game.assets.ui_font, strings.clone_to_cstring("Jump into shafts, explore the lower rooms, and find a way back up", context.temp_allocator), 345, 56, 18, COLOR_MUTED)
        ui_text(game.assets.ui_font, strings.clone_to_cstring(level.description, context.temp_allocator), 28, WINDOW_HEIGHT - 40, 18, COLOR_TEXT)
    }

render_optional_room_background :: proc(game: ^Game_State, level: Level_Data, view_y, view_height: f32) {
	if level.theme == .CAVES {
		for i in 0..<3 {
			render_cave_background_layer(game, i, view_y, view_height, f32(i)*0.08, rl.WHITE)
		}
	} else if level.theme == .DESERT_RUINS {
		render_desert_background(game, OPTIONAL_ROOM_WIDTH, view_y, view_height)
	} else {
		rl.ClearBackground(rl.Color{129, 111, 79, 255})
		texture := game.assets.ruins_sample
		rl.DrawTexturePro(texture,
			rl.Rectangle{54, 48, f32(texture.width-108), f32(texture.height-96)},
			rl.Rectangle{0, view_y, OPTIONAL_ROOM_WIDTH, view_height},
			{0, 0}, 0, rl.Color{220, 207, 176, 255})
	}
}

render_optional_room_frame :: proc(game: ^Game_State, ground_y: f32) {
	color := rl.Color{101, 75, 52, 255}
	accent := rl.Color{231, 195, 128, 255}
	theme := LEVELS[game.active_level].theme
	if theme == .CAVES {
		color = rl.Color{37, 30, 39, 255}
		accent = rl.Color{176, 148, 183, 255}
	} else if theme == .DESERT_RUINS {
		color = rl.Color{119, 71, 43, 255}
		accent = rl.Color{239, 177, 91, 255}
	}
	rl.DrawRectangle(0, 0, 38, i32(ground_y), color)
	rl.DrawRectangle(i32(OPTIONAL_ROOM_WIDTH-38), 0, 38, i32(ground_y), color)
	rl.DrawRectangleLinesEx({42, 72, OPTIONAL_ROOM_WIDTH-84, ground_y-72}, 5, accent)
	for x := f32(200); x < OPTIONAL_ROOM_WIDTH-120; x += 280 {
		rl.DrawRectangle(i32(x), 115, 18, i32(ground_y-115), color)
		rl.DrawRectangle(i32(x-12), 108, 42, 8, accent)
	}
	render_optional_room_door(72, ground_y, accent)
}

render_optional_room_entrance :: proc(game: ^Game_State, ground_y: f32) {
	if game.active_level < 0 || game.active_level >= len(OPTIONAL_ROOM_ENTRANCES) {
		return
	}
	entrances := OPTIONAL_ROOM_ENTRANCES
	x := entrances[game.active_level]
	render_optional_room_door(x, ground_y, rl.Color{230, 189, 112, 255})
}

render_optional_room_door :: proc(x, ground_y: f32, accent: rl.Color) {
	rl.DrawRectangle(i32(x-30), i32(ground_y-110), 60, 110, rl.Color{17, 15, 24, 230})
	rl.DrawRectangleLinesEx({x-30, ground_y-110, 60, 110}, 4, accent)
	rl.DrawRectangle(i32(x-20), i32(ground_y-100), 40, 100, rl.Color{48, 35, 44, 230})
}

render_upper_rooms :: proc(game: ^Game_State, ground_y: f32) {
	theme := LEVELS[game.active_level].theme
	wall_color := rl.Color{74, 58, 45, 255}
	room_tint := rl.Color{24, 19, 30, 150}
	accent := rl.Color{205, 164, 103, 255}
	if theme == .CAVES {
		wall_color = rl.Color{34, 48, 54, 255}
		room_tint = rl.Color{13, 30, 45, 170}
		accent = rl.Color{93, 164, 166, 255}
	} else if theme == .DESERT_RUINS {
		wall_color = rl.Color{105, 68, 43, 255}
		room_tint = rl.Color{79, 45, 31, 145}
		accent = rl.Color{237, 177, 105, 255}
	}

	for room_index in 0..<upper_room_count(game.active_level) {
		room := upper_room_at(game.active_level, room_index)
		width := room.end_x-room.start_x
		rl.DrawRectangle(
			i32(room.start_x),
			i32(room.ceiling_y+18),
			i32(width),
			i32(room.floor_y-room.ceiling_y-18),
			room_tint,
		)
		for x := room.start_x+64; x < room.end_x-32; x += 128 {
			rl.DrawRectangle(i32(x), i32(room.ceiling_y+36), 6, i32(room.floor_y-room.ceiling_y-54), rl.Color{accent.r, accent.g, accent.b, 75})
		}

		render_themed_platform(game.assets, theme, {room.start_x, room.ceiling_y, width, 20})
		render_themed_platform(game.assets, theme, {room.start_x, room.floor_y, width, 28})

		support_x := room.start_x+32
		support := rl.Rectangle{support_x, room.floor_y+24, 24, max_f32(0, ground_y-room.floor_y-24)}
		rl.DrawRectangleRec(support, wall_color)
		rl.DrawRectangleLinesEx(support, 2, accent)
		for y := support.y+24; y < support.y+support.height; y += 28 {
			rl.DrawLine(i32(support.x), i32(y), i32(support.x+support.width), i32(y), accent)
		}

		if room.closed_right {
			right_wall := rl.Rectangle{room.end_x-20, room.ceiling_y+18, 20, room.floor_y-room.ceiling_y-18}
			rl.DrawRectangleRec(right_wall, wall_color)
			rl.DrawRectangleLinesEx(right_wall, 2, accent)
			if room.boss_door {
				render_optional_room_door(room.end_x-48, room.floor_y, accent)
			}
		} else {
			rl.DrawRectangle(i32(room.end_x-8), i32(room.ceiling_y+22), 8, i32(room.floor_y-room.ceiling_y-22), accent)
		}

		entrance_wall_height := max_f32(0, room.floor_y-room.ceiling_y-96)
		rl.DrawRectangle(i32(room.start_x), i32(room.ceiling_y+18), 18, i32(entrance_wall_height), wall_color)
		rl.DrawRectangleLinesEx({room.start_x, room.ceiling_y, 18, entrance_wall_height+18}, 2, accent)
	}
}

render_optional_room_boss_hud :: proc(game: ^Game_State) {
	if game.level_run.enemy_count == 0 || !game.level_run.enemies[0].alive {
		return
	}
	enemy := game.level_run.enemies[0]
	health_ratio := clamp_f32(f32(enemy.health)/f32(OPTIONAL_ROOM_BOSS_HEALTH), 0, 1)
	label := "RUINS WARDEN"
	if LEVELS[game.active_level].theme == .CAVES {
		label = "CAVE SENTINEL"
	} else if LEVELS[game.active_level].theme == .DESERT_RUINS {
		label = "SANDSTONE GUARDIAN"
	}
	ui_text(game.assets.ui_font, strings.clone_to_cstring(label, context.temp_allocator), 530, 98, 18, COLOR_GOLD)
	rl.DrawRectangle(470, 124, 340, 14, rl.Color{31, 23, 30, 255})
	rl.DrawRectangle(472, 126, i32(336*health_ratio), 10, rl.Color{180, 62, 70, 255})
}

    render_level_background :: proc(game: ^Game_State, level: Level_Data, view_y, view_height: f32) {
    	switch level.theme {
    	case .CORRIDOR:
    		render_corridor_layer(game.assets.corridor_back, 32, level.bounds.width, view_y, view_height)
    		render_corridor_layer(game.assets.corridor_far, 32, level.bounds.width, view_y, view_height)
    		render_corridor_layer(game.assets.corridor_middle, 80, level.bounds.width, view_y, view_height)
    	case .DESERT_RUINS:
    		render_desert_background(game, level.bounds.width, view_y, view_height)
    	case .RUINS:
    		rl.ClearBackground(rl.Color{183, 166, 124, 255})
    		texture := game.assets.ruins_sample
    		tile_width := f32(texture.width) * view_height / f32(texture.height)
    		for x := -tile_width; x < level.bounds.width; x += tile_width {
    			rl.DrawTexturePro(texture,
    				rl.Rectangle{54, 48, f32(texture.width-108), f32(texture.height-96)},
    				rl.Rectangle{x, view_y, tile_width, view_height},
    				{0, 0}, 0, rl.WHITE)
    		}
    	case .CAVES:
    		rl.ClearBackground(rl.Color{17, 13, 23, 255})
    		for i in 0..<3 {
    			render_cave_background_layer(game, i, view_y, view_height, f32(0.08+f32(i)*0.1), rl.WHITE)
    		}
    	case .PLACEHOLDER:
    		rl.DrawRectangle(0, 0, i32(level.bounds.width), WINDOW_HEIGHT, rl.Color{19, 31, 42, 255})
    	}
    }

	render_desert_background :: proc(game: ^Game_State, world_width, view_y, view_height: f32) {
		rl.ClearBackground(rl.Color{221, 175, 111, 255})
		horizon := view_y+view_height*0.67
		rl.DrawCircle(i32(world_width*0.77), i32(view_y+view_height*0.22), 43, rl.Color{255, 222, 146, 230})
		rl.DrawRectangle(0, i32(horizon), i32(world_width), i32(view_y+view_height-horizon), rl.Color{190, 133, 79, 255})

		for x := f32(-500); x < world_width+700; x += 1050 {
			rl.DrawTriangle(
				{x, horizon},
				{x+430, horizon-128},
				{x+920, horizon},
				rl.Color{174, 123, 86, 255},
			)
			rl.DrawTriangle(
				{x+420, horizon},
				{x+770, horizon-84},
				{x+1120, horizon},
				rl.Color{203, 151, 94, 255},
			)
		}

		for x := f32(360); x < world_width; x += 1420 {
			rl.DrawRectangle(i32(x), i32(horizon-168), 72, 168, rl.Color{117, 75, 55, 255})
			rl.DrawRectangle(i32(x-14), i32(horizon-180), 100, 18, rl.Color{145, 91, 59, 255})
			rl.DrawRectangle(i32(x+18), i32(horizon-144), 12, 144, rl.Color{174, 111, 66, 255})
			rl.DrawRectangle(i32(x+42), i32(horizon-144), 12, 144, rl.Color{174, 111, 66, 255})
		}

		for x := f32(-240); x < world_width+420; x += 720 {
			rl.DrawTriangle(
				{x, view_y+view_height},
				{x+310, horizon+70},
				{x+760, view_y+view_height},
				rl.Color{225, 168, 96, 255},
			)
		}

		tile := game.assets.desert_ruins
		for x := f32(0); x < world_width; x += 96 {
			rl.DrawTexturePro(
				tile,
				rl.Rectangle{16, 16, 64, 16},
				rl.Rectangle{x, horizon-10, 96, 24},
				{0, 0},
				0,
				rl.Color{238, 193, 128, 180},
			)
		}
	}

    render_cave_background_layer :: proc(game: ^Game_State, layer_index: int, view_y, view_height, parallax: f32, tint: rl.Color) {
    	texture := game.assets.cave_backgrounds[layer_index]
    	tile_width := view_height * f32(texture.width) / f32(texture.height)
    	viewport_width := f32(WINDOW_WIDTH) / game.camera.zoom
		first_tile := int(math.floor(game.camera.target.x*parallax/tile_width))
    	origin_x := game.camera.target.x*(1-parallax)-game.camera.offset.x/game.camera.zoom+f32(first_tile)*tile_width
    	for tile in 0..<int(viewport_width/tile_width)+2 {
    		x := origin_x+f32(tile)*tile_width
    		rl.DrawTexturePro(texture,
    			rl.Rectangle{0, 0, f32(texture.width), f32(texture.height)},
    			rl.Rectangle{x, view_y, tile_width, view_height},
    			{0, 0}, 0, tint)
    	}
    }

    render_cave_foreground :: proc(game: ^Game_State, view_y, view_height: f32) {
		foreground_tint := rl.Color{255, 255, 255, 150}
    	render_cave_background_layer(game, 3, view_y, view_height, 0.72, foreground_tint)
    	render_cave_background_layer(game, 4, view_y, view_height, 0.84, foreground_tint)
    }

    render_cave_props :: proc(game: ^Game_State, level: Level_Data) {
    	for i in 0..<5 {
    		x := f32(850+i*1680)
    		if x > level.bounds.width-180 {
    			continue
    		}
    		source := rl.Rectangle{16, 16, 280, 168}
    		rl.DrawTexturePro(game.assets.cave_props1, source,
    			rl.Rectangle{x, level_ground_y_for_level(game.active_level)-105, 175, 105}, {0, 0}, 0, rl.WHITE)
    	}
    	for i in 0..<4 {
    		x := f32(1700+i*1960)
    		if x > level.bounds.width-200 {
    			continue
    		}
    		rl.DrawTexturePro(game.assets.cave_props2, rl.Rectangle{436, 744, 556, 264},
    			rl.Rectangle{x, level_ground_y_for_level(game.active_level)-90, 190, 90}, {0, 0}, 0, rl.WHITE)
    	}
    }

    render_level_ground :: proc(level_id: int, world_width, ground_y, view_bottom: f32, optional_room: bool) {
    	color := rl.Color{21, 19, 39, 255}
    	top_color := rl.Color{108, 75, 158, 255}
		room_wall_color := rl.Color{54, 43, 35, 255}
		room_color := rl.Color{22, 18, 24, 245}
    	if LEVELS[level_id].theme == .RUINS {
    		color = rl.Color{113, 90, 60, 255}
    		top_color = rl.Color{217, 180, 110, 255}
			room_wall_color = rl.Color{76, 59, 42, 255}
			room_color = rl.Color{34, 26, 22, 245}
    	} else if LEVELS[level_id].theme == .DESERT_RUINS {
    		color = rl.Color{130, 79, 46, 255}
    		top_color = rl.Color{231, 177, 103, 255}
			room_wall_color = rl.Color{92, 54, 35, 255}
			room_color = rl.Color{48, 29, 22, 245}
    	} else if LEVELS[level_id].theme == .CAVES {
    		color = rl.Color{48, 37, 39, 255}
    		top_color = rl.Color{113, 82, 75, 255}
			room_wall_color = rl.Color{26, 47, 55, 255}
			room_color = rl.Color{13, 43, 59, 245}
    	}

		if !optional_room {
			for room_index in 0..<lower_room_count(level_id) {
				room := lower_room_at(level_id, room_index)
				room_height := LOWER_PASSAGE_FLOOR_Y-ground_y+24
				rl.DrawRectangle(i32(room.start_x), i32(ground_y+18), i32(room.end_x-room.start_x), i32(room_height-18), room_color)
				rl.DrawRectangle(i32(room.start_x), i32(ground_y), 24, i32(room_height), room_wall_color)
				rl.DrawRectangle(i32(room.end_x-24), i32(ground_y), 24, i32(room_height), room_wall_color)
				rl.DrawRectangleLinesEx({room.start_x, ground_y, room.end_x-room.start_x, room_height}, 2, top_color)
				render_lower_room_shaft(room.entry_x, ground_y, LOWER_PASSAGE_FLOOR_Y, room_wall_color, top_color)
				if room.exit_x > 0 {
					render_lower_room_shaft(room.exit_x, ground_y, LOWER_PASSAGE_FLOOR_Y, room_wall_color, top_color)
				}
				if LEVELS[level_id].theme == .CAVES {
					rl.DrawRectangle(i32(room.start_x+24), i32(ground_y+12), i32(room.end_x-room.start_x-48), 3, rl.Color{81, 183, 197, 200})
				}
			}
		}

    	for x := f32(0); x < world_width; x += 24 {
    		width := min_f32(24, world_width-x)
			x_center := x+width/2
			room_index := -1
			if !optional_room {
				room_index = lower_room_index_at_x(level_id, x_center)
			}
			has_ground := optional_room || level_has_ground_at(level_id, x_center)
			if room_index >= 0 {
				if has_ground {
					rl.DrawRectangle(i32(x), i32(ground_y), i32(width), 22, color)
					rl.DrawRectangle(i32(x), i32(ground_y), i32(width), 5, top_color)
				}
				continue
			}
			if !has_ground {
				continue
			}
    		rl.DrawRectangle(i32(x), i32(ground_y), i32(width), i32(view_bottom-ground_y), color)
    		rl.DrawRectangle(i32(x), i32(ground_y), i32(width), 5, top_color)
    	}
    }

	render_lower_room_shaft :: proc(x, ground_y, floor_y: f32, wall_color, accent: rl.Color) {
		shaft_left := x-LOWER_SHAFT_HALF_WIDTH
		shaft_right := x+LOWER_SHAFT_HALF_WIDTH
		shaft_height := floor_y-ground_y+24
		rl.DrawRectangle(i32(shaft_left-16), i32(ground_y), 16, i32(shaft_height), wall_color)
		rl.DrawRectangle(i32(shaft_right), i32(ground_y), 16, i32(shaft_height), wall_color)
		rl.DrawRectangleLinesEx({shaft_left-16, ground_y, shaft_right-shaft_left+32, shaft_height}, 2, accent)
	}

    render_level_exit :: proc(level: Level_Data, ground_y: f32) {
    	exit_x := i32(level.bounds.width-120)
    	fill := rl.Color{17, 12, 35, 230}
    	border := COLOR_GOLD
    	if level.theme == .RUINS {
    		fill = rl.Color{115, 82, 51, 230}
    		border = rl.Color{246, 205, 132, 255}
    	} else if level.theme == .DESERT_RUINS {
    		fill = rl.Color{126, 74, 42, 235}
    		border = rl.Color{249, 191, 111, 255}
    	} else if level.theme == .CAVES {
    		fill = rl.Color{37, 27, 38, 230}
    		border = rl.Color{180, 150, 189, 255}
    	}
    	rl.DrawRectangle(exit_x, i32(ground_y-154), 76, 154, fill)
    	rl.DrawRectangleLines(exit_x, i32(ground_y-154), 76, 154, border)
    	rl.DrawRectangle(exit_x+12, i32(ground_y-142), 52, 142, rl.Color{81, 56, 120, 230})
    	rl.DrawCircle(exit_x+58, i32(ground_y-77), 3, border)
    }

}

complete_level :: proc(game: ^Game_State) {
	record_level_completion(game)
	save_progression(game.progression)
	game.results_choice = 0
	game.screen = .LEVEL_RESULTS
}

render_corridor_layer :: proc(texture: rl.Texture2D, tile_width: i32, world_width, view_y, view_height: f32) {
	scale := view_height / 224
	scaled_width := f32(tile_width) * scale
	tile_count := int(world_width / scaled_width) + 1
	for tile in 0..<tile_count {
		x := f32(tile) * scaled_width
		rl.DrawTexturePro(
			texture,
			rl.Rectangle{0, 0, f32(texture.width), f32(texture.height)},
			rl.Rectangle{x, view_y, scaled_width, view_height},
			rl.Vector2{0, 0},
			0,
			rl.WHITE,
		)
	}
}

render_secret_relic :: proc(animation_time: f32) {
	position := rl.Vector2{3160, LEVEL_PLATFORMS[1].bounds.y - 38}
	pulse := 1 + math.sin(animation_time * 3) * 0.12
	rl.DrawCircleV(position, 24 * pulse, rl.Color{112, 221, 246, 40})
	rl.DrawPoly(position, 4, 17 * pulse, 45, rl.Color{135, 231, 255, 255})
	rl.DrawPoly(position, 4, 9 * pulse, 45, rl.Color{247, 249, 216, 255})
}

render_corridor_torches :: proc(game: ^Game_State) {
	texture := game.assets.corridor_torch
	frame := int(game.level_run.animation_time / 0.14) % 4
	for x := f32(760); x < LEVELS[0].bounds.width; x += 960 {
		rl.DrawTexturePro(
			texture,
			rl.Rectangle{f32(frame * 32), 0, 32, 32},
			rl.Rectangle{x, 150, 64, 64},
			rl.Vector2{0, 0},
			0,
			rl.WHITE,
		)
	}
}

return_to_lobby :: proc(game: ^Game_State, completed: bool) {
	if completed {
		record_level_completion(game)
		save_progression(game.progression)
	}
	game.screen = .LOBBY
	game.level_run.in_optional_room = false
	game.player.position = game.lobby_return_position
	game.player.velocity_y = 0
	game.player.grounded = true
	game.player.is_attacking = false
	game.player.is_crouching = false
	game.player.action = .NONE
	game.player.action_time = 0
	game.player.is_hurt = false
	game.player.knockback_x = 0
	game.floor_index = game.lobby_return_floor
	game.camera.target = {WINDOW_WIDTH / 2.0, WINDOW_HEIGHT / 2.0}
	game.camera.zoom = 1.0
	if completed {
		set_message(game, "Level complete. You return to the library.")
	} else {
		set_message(game, "You return to the library.")
	}
}

record_level_completion :: proc(game: ^Game_State) {
	if game.active_level < 0 ||
	   game.active_level >= len(game.world.books) ||
	   game.active_level >= BOOK_COUNT {
		return
	}
	game.world.books[game.active_level].completed = true
	game.progression.books[game.active_level].cleared = true
	if game.active_level == 0 && game.level_run.relic_collected {
		game.progression.books[game.active_level].relics_found = FIRST_BOOK_RELIC_COUNT
	}
}
