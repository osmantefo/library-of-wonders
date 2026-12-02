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
    {name = "The Buried Kingdom", description = "Cross sandstone ruins and explore long passages beneath the dunes.", spawn = {120, 0}, bounds = {0, 0, 7200, 720}, theme = .DESERT_RUINS},
    {name = "Atlas of Empires", description = "Explore forgotten ruins and uncover a buried route through the empire.", spawn = {120, 0}, bounds = {0, 0, 7600, 720}, theme = .RUINS},
    {name = "The Cartographer's Chronicle", description = "Follow broken galleries and branching catacombs beneath the ruins.", spawn = {120, 0}, bounds = {0, 0, 8400, 720}, theme = .RUINS},
    {name = "Field Guide to Impossible Beasts", description = "Explore an underground cavern and its drowned passages.", spawn = {780, 0}, bounds = {0, 0, 9000, 720}, theme = .CAVES},
    {name = "The Greenhouse at World's End", description = "Search a vast grotto and its deep, water-cut passages.", spawn = {780, 0}, bounds = {0, 0, 9600, 720}, theme = .CAVES},
}

OPTIONAL_ROOM_ENTRANCES :: [6]f32{5800, 0, 0, 0, 0, 0}
FABLE_SCROLL_X :: OPTIONAL_ROOM_WIDTH/2
FABLE_COLLECTION_DURATION :: f32(1.6)

update_level :: proc(game: ^Game_State, dt: f32) {
	if game.level_run.fable_collection_active {
		update_fable_collection(game, dt)
		return
	}
	if game.level_run.exit_activated {
		update_level_exit_transition(game, dt)
		return
	}

    if rl.IsKeyPressed(.ESCAPE) {
        game.pause_choice = 0
        game.screen = .PAUSED
        return
    }

	if rl.IsKeyPressed(.E) {
		if game.level_run.in_optional_room {
			if game.level_run.optional_room_cleared {
				if is_near_fable_scroll(game) {
					start_fable_collection(game)
				} else if game.player.position.x <= 150 {
					leave_optional_room(game)
				}
			}
		} else if is_near_level_exit(game) {
			start_level_exit_transition(game)
		} else if is_near_optional_room_entrance(game) {
			enter_optional_room(game)
		}
	}
	if game.level_run.exit_activated {
		return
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
	camera_target_y := level_camera_target_y_for_player(game.active_level, game.player.position.y)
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

}

level_exit_center_x :: proc(level_id: int) -> f32 {
	return LEVELS[level_id].bounds.width-82
}

is_near_level_exit :: proc(game: ^Game_State) -> bool {
	if game.active_level < 0 ||
	   game.active_level >= len(LEVELS) ||
	   game.level_run.in_optional_room ||
	   !game.player.grounded {
		return false
	}
	config := game.assets.level_item_config
	return abs_f32(game.player.position.x-level_exit_center_x(game.active_level)) <= config.obelisk_interaction_radius &&
	       abs_f32(game.player.position.y-(level_ground_y_for_level(game.active_level)-game.player.radius)) <= 32
}

start_level_exit_transition :: proc(game: ^Game_State) {
	if game.level_run.exit_activated || !is_near_level_exit(game) {
		return
	}
	game.level_run.exit_activated = true
	game.level_run.exit_animation_time = 0
	game.player.velocity_y = 0
	game.player.grounded = true
	game.player.is_moving = false
	game.player.is_attacking = false
	game.player.attack_time = 0
	game.player.action = .NONE
	game.player.action_time = 0
	game.player.knockback_x = 0
}

update_level_exit_transition :: proc(game: ^Game_State, dt: f32) {
	game.level_run.exit_animation_time += dt
	config := game.assets.level_item_config
	if game.level_run.exit_animation_time >= f32(config.obelisk_frame_count)*config.obelisk_effect_frame_duration {
		complete_level(game)
	}
}

complete_optional_room_if_defeated :: proc(game: ^Game_State) {
	if !game.level_run.in_optional_room ||
	   game.level_run.optional_room_cleared ||
	   game.level_run.enemy_count == 0 {
		return
	}
	for i in 0..<game.level_run.enemy_count {
		if game.level_run.enemies[i].alive {
			return
		}
	}
	game.level_run.optional_room_cleared = true
	game.player.health = min_int(game.player.max_health, game.player.health+20)
	set_message(game, "The guardian falls. An open Fable scroll appears.")
}

is_near_optional_room_entrance :: proc(game: ^Game_State) -> bool {
	if game.active_level < 0 || game.active_level >= len(OPTIONAL_ROOM_ENTRANCES) {
		return false
	}
	entrances := OPTIONAL_ROOM_ENTRANCES
	entrance_x := entrances[game.active_level]
	scroll_radius := game.assets.level_item_config.scroll_interaction_radius
	if entrance_x > 0 &&
	   game.player.grounded &&
	   abs_f32(game.player.position.x-entrance_x) <= scroll_radius &&
	   abs_f32(game.player.position.y-(level_ground_y_for_level(game.active_level)-game.player.radius)) <= 32 {
		return true
	}
	for room_index in 0..<lower_room_count(game.active_level) {
		room := lower_room_at(game.active_level, room_index)
		if room.secret_door_x > 0 &&
		   game.player.grounded &&
		   abs_f32(game.player.position.x-room.secret_door_x) <= game.assets.level_item_config.scroll_interaction_radius &&
		   abs_f32(game.player.position.y-(LOWER_PASSAGE_FLOOR_Y-game.player.radius)) <= 32 {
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
	game.level_run.optional_room_cleared =
		game.level_run.optional_room_cleared || game.progression.books[game.active_level].fable_written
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
	player_start_x := f32(150)
	if game.active_level == 0 {
		player_start_x = OPTIONAL_ROOM_WIDTH/2
	}
	game.player.position = {player_start_x, ground_y-game.player.radius}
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
		roster := game.enemy_rosters.levels[game.active_level]
		for spawn, i in roster.bosses {
			type_id, found := creature_type_by_name(spawn.creature, game.creature_catalog)
			if !found {
				panic("Boss roster refers to a creature missing from the catalog")
			}
			config := game.creature_catalog[int(type_id)]
			ground_y := level_ground_y_for_level(game.active_level)
			game.level_run.enemies[i] = Enemy{
				type_id = type_id,
				position = {spawn.x, ground_y-config.collision_height/2},
				support_y = ground_y,
				home_x = spawn.x,
				patrol_target = spawn.x,
				health = config.hits_to_kill,
				alive = true,
				aggressive = true,
				grounded = true,
				last_attack_serial = -1,
			}
			game.level_run.enemy_count += 1
		}
	}
}

leave_optional_room :: proc(game: ^Game_State, forced: bool = false) {
	if !game.level_run.in_optional_room ||
	   (!forced && !game.level_run.optional_room_cleared) {
		return
	}
	game.level_run.in_optional_room = false
	game.level_run.fable_collection_active = false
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

is_near_fable_scroll :: proc(game: ^Game_State) -> bool {
	if !game.level_run.in_optional_room ||
	   !game.level_run.optional_room_cleared ||
	   game.progression.books[game.active_level].fable_written ||
	   !game.player.grounded {
		return false
	}
	scroll_y := level_ground_y_for_level(game.active_level)-48
	config := game.assets.level_item_config
	return abs_f32(game.player.position.x-FABLE_SCROLL_X) <= config.scroll_interaction_radius &&
	       abs_f32(game.player.position.y-scroll_y) <= config.scroll_interaction_radius
}

start_fable_collection :: proc(game: ^Game_State) {
	if !is_near_fable_scroll(game) {
		return
	}
	game.level_run.fable_collection_active = true
	game.level_run.fable_collection_time = 0
	game.player.velocity_y = 0
	game.player.grounded = true
	game.player.is_moving = false
	game.player.is_attacking = false
	game.player.attack_time = 0
	game.player.action = .NONE
	game.player.action_time = 0
	game.player.knockback_x = 0
}

update_fable_collection :: proc(game: ^Game_State, dt: f32) {
	game.level_run.fable_collection_time += dt
	if game.level_run.fable_collection_time < FABLE_COLLECTION_DURATION {
		return
	}
	game.progression.books[game.active_level].fable_written = true
	saved := save_progression(game.progression)
	leave_optional_room(game)
	if saved {
		set_message(game, "Fable written. You return to the book entrance.", 3.5)
	} else {
		set_message(game, "Fable found, but progress could not be saved.", 3.5)
	}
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
		if game.level_run.optional_room_cleared &&
		   !game.progression.books[game.active_level].fable_written {
			render_optional_room_fable_scroll(game, ground_y)
		}
	} else {
		render_level_background(game, level, view_y, view_height)
    	render_level_ground(game.active_level, level.bounds.width, ground_y, view_bottom, false)
		if level.theme == .CORRIDOR {
			render_corridor_layer(game.assets.corridor_near, 224, level.bounds.width, view_y, view_height)
			render_corridor_layer(game.assets.corridor_foreground, 224, level.bounds.width, view_y, view_height)
		}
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
	}
	render_level_platforms(game)
	render_enemies(game)
	render_level_player(game.player, game.assets)

	if !game.level_run.in_optional_room && level.theme == .CAVES {
		render_cave_foreground(game, view_y, view_height)
	}
	if !game.level_run.in_optional_room {
		render_level_exit(game, ground_y)
		render_optional_room_entrance(game)
		render_lower_room_secret_doors(game)
	}
    rl.EndMode2D()

    ui_text(game.assets.ui_font, strings.clone_to_cstring(level.name, context.temp_allocator), 520, 20, 24, COLOR_GOLD)
    render_player_health(game)
	if game.level_run.in_optional_room {
    	if !game.level_run.optional_room_cleared {
    		ui_text(game.assets.ui_font, strings.clone_to_cstring("THE EXIT IS SEALED  |  DEFEAT THE GUARDIAN", context.temp_allocator), 390, 56, 18, COLOR_TEXT)
    		render_optional_room_boss_hud(game)
    	} else if is_near_fable_scroll(game) {
    		ui_text(game.assets.ui_font, strings.clone_to_cstring("E - READ THE FABLE", context.temp_allocator), 500, 56, 18, COLOR_ACCENT)
    	} else if game.player.position.x <= 150 {
    		ui_text(game.assets.ui_font, strings.clone_to_cstring("E - RETURN TO THE BOOK", context.temp_allocator), 485, 56, 18, COLOR_ACCENT)
		} else {
    		ui_text(game.assets.ui_font, strings.clone_to_cstring("A HIDDEN FABLE AWAITS", context.temp_allocator), 470, 56, 18, COLOR_ACCENT)
		}
	} else if is_near_level_exit(game) && !game.level_run.exit_activated {
		ui_text(game.assets.ui_font, strings.clone_to_cstring("E - ACTIVATE THE OBELISK", context.temp_allocator), 470, 56, 18, COLOR_ACCENT)
	} else if is_near_optional_room_entrance(game) {
		prompt := "E - ENTER THE HIDDEN ROOM"
		if game.active_level != 0 {
			prompt = "E - ENTER THE HIDDEN ROOM"
		}
		ui_text(game.assets.ui_font, strings.clone_to_cstring(prompt, context.temp_allocator), 430, 56, 18, COLOR_ACCENT)
	} else if level.theme == .CORRIDOR {
        ui_text(game.assets.ui_font, strings.clone_to_cstring("Move: A/D    Jump: Space/W/Up    Attack: J/X    Esc: pause", context.temp_allocator), 28, WINDOW_HEIGHT - 40, 18, COLOR_TEXT)
        ui_text(game.assets.ui_font, strings.clone_to_cstring("Reach the obelisk and press E to leave the book", context.temp_allocator), 500, 56, 16, COLOR_MUTED)
    } else {
        ui_text(game.assets.ui_font, strings.clone_to_cstring("Explore the passages, then reach the obelisk to leave", context.temp_allocator), 345, 56, 18, COLOR_MUTED)
        ui_text(game.assets.ui_font, strings.clone_to_cstring(level.description, context.temp_allocator), 28, WINDOW_HEIGHT - 40, 18, COLOR_TEXT)
    }
	if game.level_run.fable_collection_active {
		render_fable_written_banner(game)
	}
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
	if game.level_run.optional_room_cleared {
		render_optional_room_door(72, ground_y, accent)
	}
}

render_optional_room_entrance :: proc(game: ^Game_State) {
	if game.active_level < 0 || game.active_level >= len(OPTIONAL_ROOM_ENTRANCES) {
		return
	}
	entrances := OPTIONAL_ROOM_ENTRANCES
	x := entrances[game.active_level]
	if x > 0 {
		render_scroll_door(game, x, level_ground_y_for_level(game.active_level))
	}
}

render_lower_room_secret_doors :: proc(game: ^Game_State) {
	for room_index in 0..<lower_room_count(game.active_level) {
		room := lower_room_at(game.active_level, room_index)
		if room.secret_door_x <= 0 {
			continue
		}
		render_scroll_door(game, room.secret_door_x, LOWER_PASSAGE_FLOOR_Y)
	}
}

render_scroll_door :: proc(game: ^Game_State, x, floor_y: f32) {
	config := game.assets.level_item_config
	near := game.player.grounded &&
	        abs_f32(game.player.position.x-x) <= config.scroll_interaction_radius &&
	        abs_f32(game.player.position.y-(floor_y-game.player.radius)) <= 32
	source_y := config.scroll_closed_source_y
	if near {
		source_y = config.scroll_open_source_y
	}
	width := config.scroll_source_width*config.scroll_scale
	height := config.scroll_source_height*config.scroll_scale
	bob := f32(math.sin(game.level_run.animation_time*config.scroll_bob_frequency+ x*0.01))*config.scroll_bob_amplitude
	source := rl.Rectangle{
		config.scroll_source_x,
		source_y,
		config.scroll_source_width,
		config.scroll_source_height,
	}
	destination := rl.Rectangle{x-width/2, floor_y-height+bob, width, height}
	rl.DrawTexturePro(game.assets.tiny_library_assets, source, destination, {0, 0}, 0, rl.WHITE)
	if near {
		render_fable_door_bubble(game, x, floor_y-height+bob)
	}
}

render_fable_door_bubble :: proc(game: ^Game_State, x, sprite_top: f32) {
	line := strings.clone_to_cstring("A hidden Fable awaits", context.temp_allocator)
	text_width := ui_text_width(game.assets.ui_font, line, 16)
	bubble_width := clamp_f32(text_width+24, 150, 264)
	bubble_height := f32(34)
	bubble_x := x-bubble_width/2
	bubble_y := sprite_top-bubble_height-10
	background := rl.Color{12, 10, 27, 255}
	border := rl.Color{205, 178, 113, 255}
	rl.DrawRectangleRec({bubble_x, bubble_y, bubble_width, bubble_height}, background)
	rl.DrawRectangleLinesEx({bubble_x, bubble_y, bubble_width, bubble_height}, 2, border)
	rl.DrawLine(i32(x), i32(bubble_y+bubble_height), i32(x), i32(sprite_top), border)
	ui_text(game.assets.ui_font, line, i32(bubble_x+12), i32(bubble_y+8), 16, rl.Color{247, 239, 222, 255})
}

render_optional_room_fable_scroll :: proc(game: ^Game_State, ground_y: f32) {
	config := game.assets.level_item_config
	width := config.scroll_source_width*config.scroll_scale
	height := config.scroll_source_height*config.scroll_scale
	center_y := ground_y-48+f32(math.sin(game.level_run.animation_time*config.scroll_bob_frequency))*config.scroll_bob_amplitude
	source := rl.Rectangle{
		config.scroll_source_x,
		config.scroll_open_source_y,
		config.scroll_source_width,
		config.scroll_source_height,
	}
	destination := rl.Rectangle{
		FABLE_SCROLL_X-width/2,
		center_y-height/2,
		width,
		height,
	}
	rl.DrawCircleV({FABLE_SCROLL_X, center_y}, width*0.8, rl.Color{255, 215, 136, 34})
	rl.DrawTexturePro(game.assets.tiny_library_assets, source, destination, {0, 0}, 0, rl.WHITE)
}

render_fable_written_banner :: proc(game: ^Game_State) {
	panel := rl.Rectangle{280, 265, 720, 120}
	rl.DrawRectangleRec(panel, rl.Color{10, 8, 24, 210})
	rl.DrawRectangleLinesEx(panel, 3, rl.Color{219, 180, 110, 255})
	text := strings.clone_to_cstring("Fable Written", context.temp_allocator)
	width := ui_text_width(game.assets.title_font, text, 56)
	x := i32((f32(WINDOW_WIDTH)-width)/2)
	ui_text(game.assets.title_font, text, x+3, 295, 56, rl.Color{40, 23, 12, 255})
	ui_text(game.assets.title_font, text, x, 292, 56, rl.Color{255, 226, 151, 255})
}

render_optional_room_door :: proc(x, ground_y: f32, accent: rl.Color) {
	rl.DrawRectangle(i32(x-30), i32(ground_y-110), 60, 110, rl.Color{17, 15, 24, 230})
	rl.DrawRectangleLinesEx({x-30, ground_y-110, 60, 110}, 4, accent)
	rl.DrawRectangle(i32(x-20), i32(ground_y-100), 40, 100, rl.Color{48, 35, 44, 230})
}

render_optional_room_boss_hud :: proc(game: ^Game_State) {
	if game.level_run.enemy_count == 0 {
		return
	}
	current_health := 0
	max_health := 0
	boss_count := 0
	label := ""
	for i in 0..<game.level_run.enemy_count {
		enemy := game.level_run.enemies[i]
		config := game.creature_catalog[int(enemy.type_id)]
		if !config.is_boss {
			continue
		}
		boss_count += 1
		max_health += config.hits_to_kill
		if enemy.alive {
			current_health += enemy.health
			label = config.name
		}
	}
	if boss_count == 0 {
		return
	}
	if boss_count > 1 {
		label = "THE EVIL WIZARDS"
	}
	health_ratio: f32 = 0
	if max_health > 0 {
		health_ratio = clamp_f32(f32(current_health)/f32(max_health), 0, 1)
	}
	label_x := i32((f32(WINDOW_WIDTH)-ui_text_width(game.assets.ui_font, strings.clone_to_cstring(label, context.temp_allocator), 18))/2)
	ui_text(game.assets.ui_font, strings.clone_to_cstring(label, context.temp_allocator), label_x, 98, 18, COLOR_GOLD)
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
				rl.DrawRectangle(i32(room.start_x), i32(ground_y+18), 24, i32(room_height-18), room_wall_color)
				rl.DrawRectangle(i32(room.end_x-24), i32(ground_y+18), 24, i32(room_height-18), room_wall_color)
				rl.DrawRectangle(i32(room.start_x), i32(LOWER_PASSAGE_FLOOR_Y), i32(room.end_x-room.start_x), 24, color)
				rl.DrawRectangle(i32(room.start_x), i32(LOWER_PASSAGE_FLOOR_Y), i32(room.end_x-room.start_x), 5, top_color)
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

    render_level_exit :: proc(game: ^Game_State, ground_y: f32) {
		config := game.assets.level_item_config
		center_x := level_exit_center_x(game.active_level)
		shake_x := f32(0)
		frame := int(game.level_run.animation_time*6) % config.obelisk_frame_count
		if game.level_run.exit_activated {
			shake_x = f32(math.sin(game.level_run.exit_animation_time*config.obelisk_shake_frequency))*config.obelisk_shake_amplitude
			frame = int(game.level_run.exit_animation_time/config.obelisk_effect_frame_duration)
			frame = min_int(frame, config.obelisk_frame_count-1)
		}
		source := rl.Rectangle{
			f32(frame*config.obelisk_frame_width),
			0,
			f32(config.obelisk_frame_width),
			f32(config.obelisk_frame_height),
		}
		destination := rl.Rectangle{
			center_x-config.obelisk_exit_width/2+shake_x,
			ground_y-config.obelisk_exit_height,
			config.obelisk_exit_width,
			config.obelisk_exit_height,
		}
		rl.DrawTexturePro(game.assets.obelisk, source, destination, {0, 0}, 0, rl.WHITE)

		if game.level_run.exit_activated {
			effect_source := rl.Rectangle{
				f32(frame*config.obelisk_effect_frame_width),
				0,
				f32(config.obelisk_effect_frame_width),
				f32(config.obelisk_effect_frame_height),
			}
			effect_height := config.obelisk_exit_height*f32(config.obelisk_effect_frame_height)/f32(config.obelisk_frame_height)
			effect_width := config.obelisk_exit_width*f32(config.obelisk_effect_frame_width)/f32(config.obelisk_frame_width)
			effect_destination := rl.Rectangle{
				center_x-effect_width/2+shake_x,
				ground_y-effect_height,
				effect_width,
				effect_height,
			}
			rl.DrawTexturePro(game.assets.obelisk_effects, effect_source, effect_destination, {0, 0}, 0, rl.WHITE)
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
