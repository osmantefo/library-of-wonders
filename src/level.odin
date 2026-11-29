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
	RUINS,
	CAVES,
}

LEVELS := []Level_Data{
    {name = "The Clockwork Orchard", description = "Follow the old corridor to its far arch.", spawn = {120, 0}, bounds = {0, 0, 5000, 720}, theme = .CORRIDOR},
    {name = "The Drowned Kingdom", description = "Find the lost route through a sunken royal library.", spawn = {100, 450}, bounds = {0, 0, 1800, 600}, theme = .PLACEHOLDER},
    {name = "Atlas of Empires", description = "Trace the rise and fall of kingdoms lost to time.", spawn = {120, 0}, bounds = {0, 0, 7200, 720}, theme = .RUINS},
    {name = "The Cartographer's Chronicle", description = "Chart a route through the forgotten desert ruins.", spawn = {120, 0}, bounds = {0, 0, 7800, 720}, theme = .RUINS},
    {name = "Field Guide to Impossible Beasts", description = "Explore a vast cave system hidden beneath the archive.", spawn = {120, 0}, bounds = {0, 0, 8200, 720}, theme = .CAVES},
    {name = "The Greenhouse at World's End", description = "Find the overgrown grotto beyond the known world.", spawn = {120, 0}, bounds = {0, 0, 8800, 720}, theme = .CAVES},
}

update_level :: proc(game: ^Game_State, dt: f32) {
    if rl.IsKeyPressed(.ESCAPE) {
        game.pause_choice = 0
        game.screen = .PAUSED
        return
    }

    update_platformer_player(game, dt)
	if game.screen != .LEVEL {
    	return
    }
	level := LEVELS[game.active_level]
	game.level_run.elapsed_time += dt
	activate_level_checkpoint(game)
	camera_half_width := game.camera.offset.x / game.camera.zoom
	camera_target_x := level.bounds.width / 2.0
	if level.bounds.width > camera_half_width * 2 {
	    camera_target_x = clamp_f32(game.player.position.x, camera_half_width, level.bounds.width - camera_half_width)
	}
	game.camera.target.x += (camera_target_x - game.camera.target.x) * min_f32(1, dt * 7)
	game.camera.target.y = WINDOW_HEIGHT / 2.0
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

    if game.player.position.x >= level.bounds.width - 90 {
        complete_level(game)
    }
}

render_level :: proc(game: ^Game_State) {
    level := LEVELS[game.active_level]
    rl.ClearBackground(rl.Color{13, 15, 32, 255})

    rl.BeginMode2D(game.camera)
    view_height := f32(WINDOW_HEIGHT) / game.camera.zoom
    view_y := (f32(WINDOW_HEIGHT) - view_height) / 2
    view_bottom := view_y + view_height
	render_level_background(game, level, view_y, view_height)

    ground_y := level_ground_y()
	render_level_ground(game.active_level, level.bounds.width, ground_y, view_bottom)
    if level.theme == .CAVES {
    	render_cave_props(game, level)
    }
	if level.theme == .CORRIDOR {
        render_corridor_torches(game)
        if !game.level_run.relic_collected {
            render_secret_relic(game.level_run.animation_time)
        }
    }
	render_level_platforms(game)
	render_level_checkpoints(game)
	render_level_exit(level, ground_y)

    render_enemies(game)
    render_level_player(game.player, game.assets)

    if level.theme == .CORRIDOR {
        render_corridor_layer(game.assets.corridor_near, 224, level.bounds.width, view_y, view_height)
        render_corridor_layer(game.assets.corridor_foreground, 224, level.bounds.width, view_y, view_height)
	} else if level.theme == .CAVES {
		render_cave_foreground(game, level, view_y, view_height)
    }
    rl.EndMode2D()

    ui_text(game.assets.ui_font, strings.clone_to_cstring(level.name, context.temp_allocator), 520, 20, 24, COLOR_GOLD)
    render_player_health(game)
    if level.theme == .CORRIDOR {
        ui_text(game.assets.ui_font, strings.clone_to_cstring("Move: A/D    Jump: Space/W/Up    Attack: J/X    Esc: pause", context.temp_allocator), 28, WINDOW_HEIGHT - 40, 18, COLOR_TEXT)
        ui_text(game.assets.ui_font, strings.clone_to_cstring("Reach the glowing arch at the end of the corridor", context.temp_allocator), 520, 56, 16, COLOR_MUTED)
    } else {
        ui_text(game.assets.ui_font, strings.clone_to_cstring("Explore, find checkpoints, and reach the far exit", context.temp_allocator), 520, 56, 18, COLOR_MUTED)
        ui_text(game.assets.ui_font, strings.clone_to_cstring(level.description, context.temp_allocator), 28, WINDOW_HEIGHT - 40, 18, COLOR_TEXT)
    }

    render_level_background :: proc(game: ^Game_State, level: Level_Data, view_y, view_height: f32) {
    	switch level.theme {
    	case .CORRIDOR:
    		render_corridor_layer(game.assets.corridor_back, 32, level.bounds.width, view_y, view_height)
    		render_corridor_layer(game.assets.corridor_far, 32, level.bounds.width, view_y, view_height)
    		render_corridor_layer(game.assets.corridor_middle, 80, level.bounds.width, view_y, view_height)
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
    			render_cave_background_layer(game, i, view_y, view_height, f32(0.08+f32(i)*0.1))
    		}
    	case .PLACEHOLDER:
    		rl.DrawRectangle(0, 0, i32(level.bounds.width), WINDOW_HEIGHT, rl.Color{19, 31, 42, 255})
    	}
    }

    render_cave_background_layer :: proc(game: ^Game_State, layer_index: int, view_y, view_height, parallax: f32) {
    	texture := game.assets.cave_backgrounds[layer_index]
    	tile_width := view_height * f32(texture.width) / f32(texture.height)
    	viewport_width := f32(WINDOW_WIDTH) / game.camera.zoom
    	origin_x := game.camera.target.x*(1-parallax)-game.camera.offset.x/game.camera.zoom
    	for tile in 0..<int(viewport_width/tile_width)+3 {
    		x := origin_x+f32(tile)*tile_width
    		rl.DrawTexturePro(texture,
    			rl.Rectangle{0, 0, f32(texture.width), f32(texture.height)},
    			rl.Rectangle{x, view_y, tile_width, view_height},
    			{0, 0}, 0, rl.WHITE)
    	}
    }

    render_cave_foreground :: proc(game: ^Game_State, level: Level_Data, view_y, view_height: f32) {
    	render_cave_background_layer(game, 3, view_y, view_height, 0.72)
    	render_cave_background_layer(game, 4, view_y, view_height, 0.84)
    }

    render_cave_props :: proc(game: ^Game_State, level: Level_Data) {
    	for i in 0..<5 {
    		x := f32(850+i*1680)
    		if x > level.bounds.width-180 {
    			continue
    		}
    		source := rl.Rectangle{16, 16, 280, 168}
    		rl.DrawTexturePro(game.assets.cave_props1, source,
    			rl.Rectangle{x, level_ground_y()-105, 175, 105}, {0, 0}, 0, rl.WHITE)
    	}
    	for i in 0..<4 {
    		x := f32(1700+i*1960)
    		if x > level.bounds.width-200 {
    			continue
    		}
    		rl.DrawTexturePro(game.assets.cave_props2, rl.Rectangle{436, 744, 556, 264},
    			rl.Rectangle{x, level_ground_y()-90, 190, 90}, {0, 0}, 0, rl.WHITE)
    	}
    }

    render_level_ground :: proc(level_id: int, world_width, ground_y, view_bottom: f32) {
    	color := rl.Color{21, 19, 39, 255}
    	top_color := rl.Color{108, 75, 158, 255}
    	if LEVELS[level_id].theme == .RUINS {
    		color = rl.Color{113, 90, 60, 255}
    		top_color = rl.Color{217, 180, 110, 255}
    	} else if LEVELS[level_id].theme == .CAVES {
    		color = rl.Color{48, 37, 39, 255}
    		top_color = rl.Color{113, 82, 75, 255}
    	}
    	for x := f32(0); x < world_width; x += 24 {
    		if !level_has_ground_at(level_id, x+12) {
    			continue
    		}
    		width := min_f32(24, world_width-x)
    		rl.DrawRectangle(i32(x), i32(ground_y), i32(width), i32(view_bottom-ground_y), color)
    		rl.DrawRectangle(i32(x), i32(ground_y), i32(width), 5, top_color)
    	}
    }

    render_level_exit :: proc(level: Level_Data, ground_y: f32) {
    	exit_x := i32(level.bounds.width-120)
    	fill := rl.Color{17, 12, 35, 230}
    	border := COLOR_GOLD
    	if level.theme == .RUINS {
    		fill = rl.Color{115, 82, 51, 230}
    		border = rl.Color{246, 205, 132, 255}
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
