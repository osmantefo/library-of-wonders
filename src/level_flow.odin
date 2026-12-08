package main

import "core:fmt"
import "core:strings"
import rl "vendor:raylib"

LEVEL_CHECKPOINTS :: [6][3]f32{
	{2240, 4260, 6800},
	{2100, 4350, 6500},
	{1500, 3900, 6500},
	{1500, 4300, 7900},
	{1500, 5000, 8400},
	{1600, 5200, 9000},
}

start_level_run :: proc(game: ^Game_State, level_id: int) {
	game.active_level = level_id
	game.player.position = LEVELS[level_id].spawn
	game.player.position.y = level_support_y_for_level(level_id, game.player.position.x) - game.player.radius
	game.player.velocity_y = 0
	game.player.coyote_timer = 0
	game.player.jump_buffer_timer = 0
	game.player.grounded = true
	game.player.animation_time = 0
	game.player.is_attacking = false
	game.player.is_crouching = false
	game.player.action = .NONE
	game.player.action_time = 0
	game.player.is_hurt = false
	game.player.hurt_time = 0
	game.player.heal_time = 0
	game.player.health_feedback = .NONE
	game.player.health_feedback_time = 0
	game.player.knockback_x = 0
	game.player.health = game.player.max_health
	game.player.last_hit_enemy = -1
	game.player.last_hit_damage = 0
	game.player.invulnerability_time = 0
	game.camera.target = {game.player.position.x, level_camera_target_y(level_id)}
	game.camera.zoom = 1.0
	if level_id == 0 {
		game.camera.zoom = 0.82
	}
	initialize_level_run(game)
	game.screen = .LEVEL
}

activate_level_checkpoint :: proc(game: ^Game_State) {
	all_checkpoints := LEVEL_CHECKPOINTS
	checkpoint_positions := all_checkpoints[game.active_level]
	if game.level_run.checkpoint_index >= len(checkpoint_positions) {
		return
	}
	checkpoint_x := checkpoint_positions[game.level_run.checkpoint_index]
	if checkpoint_x <= 0 {
		return
	}
	if game.player.position.x < checkpoint_x {
		return
	}

	game.level_run.checkpoint_x = checkpoint_x
	game.level_run.checkpoint_index += 1
	set_message(game, "Bookmark Reached", 2.5)
	play_game_sound(game, .BOOKMARK_REACHED)
}

render_level_checkpoints :: proc(game: ^Game_State) {
	all_checkpoints := LEVEL_CHECKPOINTS
	checkpoint_positions := all_checkpoints[game.active_level]
	for checkpoint_index in 0..<len(checkpoint_positions) {
		checkpoint_x := checkpoint_positions[checkpoint_index]
		if checkpoint_x <= 0 {
			continue
		}
		ground_y := level_support_y_for_level(game.active_level, checkpoint_x)
		active := checkpoint_x <= game.level_run.checkpoint_x
		color := rl.Color{111, 111, 137, 255}
		if active {
			color = COLOR_ACCENT
		}
		rl.DrawRectangle(i32(checkpoint_x - 4), i32(ground_y - 76), 8, 76, rl.Color{39, 34, 57, 255})
		rl.DrawCircle(i32(checkpoint_x), i32(ground_y - 82), 13, rl.Color{20, 17, 33, 220})
		rl.DrawCircleLines(i32(checkpoint_x), i32(ground_y - 82), 13, color)
		rl.DrawCircle(i32(checkpoint_x), i32(ground_y - 82), 5, color)
		rl.DrawText(rl.TextFormat("BOOKMARK %d", i32(checkpoint_index+1)), i32(checkpoint_x - 40), i32(ground_y - 108), 10, rl.WHITE)
		rl.DrawText(rl.TextFormat("B%d", i32(checkpoint_index+1)), i32(checkpoint_x - 7), i32(ground_y - 88), 12, rl.WHITE)
	}
}

update_pause_menu :: proc(game: ^Game_State) {
	if rl.IsKeyPressed(.ESCAPE) {
		play_game_sound(game, .UI_CLICK)
		game.screen = .LEVEL
		return
	}
	if rl.IsKeyPressed(.UP) || rl.IsKeyPressed(.W) {
		game.pause_choice = (game.pause_choice + 2) % 3
		play_game_sound(game, .UI_CLICK)
	}
	if rl.IsKeyPressed(.DOWN) || rl.IsKeyPressed(.S) {
		game.pause_choice = (game.pause_choice + 1) % 3
		play_game_sound(game, .UI_CLICK)
	}
	if !rl.IsKeyPressed(.ENTER) && !rl.IsKeyPressed(.SPACE) {
		return
	}
	play_game_sound(game, .UI_CLICK)

	switch game.pause_choice {
	case 0:
		game.screen = .LEVEL
	case 1:
		restart_from_checkpoint(game)
	case 2:
		return_to_lobby(game, false)
	}
}

restart_from_checkpoint :: proc(game: ^Game_State) {
	set_player_at_checkpoint(game, game.player.max_health)
	game.screen = .LEVEL
	set_message(game, "Restarted from the last bookmark.")
}

respawn_at_checkpoint :: proc(game: ^Game_State) {
	if game.player.action != .DEATH {
		play_game_sound(game, .PLAYER_DEATH)
	}
	if game.level_run.in_optional_room {
		leave_optional_room(game, true)
	}
	respawn_health := game.player.max_health * 3 / 5
	if respawn_health < 1 {
		respawn_health = 1
	}
	set_player_at_checkpoint(game, respawn_health)
	set_message(game, "You were rescued at the last bookmark.")
}

set_player_at_checkpoint :: proc(game: ^Game_State, health: int) {
	player := &game.player
	if game.level_run.in_optional_room {
		player.position = {150, level_ground_y_for_level(game.active_level)-player.radius}
		game.camera.target.x = OPTIONAL_ROOM_WIDTH/2
		game.camera.target.y = level_camera_target_y(game.active_level)
	} else {
		player.position.x = game.level_run.checkpoint_x
		player.position.y = level_support_y_for_level(game.active_level, player.position.x) - player.radius
		game.camera.target.x = player.position.x
		game.camera.target.y = level_camera_target_y(game.active_level)
	}
	player.velocity_y = 0
	player.coyote_timer = 0
	player.jump_buffer_timer = 0
	player.grounded = true
	player.is_attacking = false
	player.attack_time = 0
	player.is_crouching = false
	player.action = .NONE
	player.action_time = 0
	player.is_hurt = false
	player.hurt_time = 0
	player.heal_time = 0
	player.health_feedback = .NONE
	player.health_feedback_time = 0
	player.knockback_x = 0
	player.health = health
	player.last_hit_enemy = -1
	player.last_hit_damage = 0
	player.invulnerability_time = 1.8
	for i in 0..<MAX_ENEMY_PROJECTILES {
		game.level_run.projectiles[i].active = false
	}
	game.level_run.projectile_count = 0
}

update_level_results :: proc(game: ^Game_State) {
	if rl.IsKeyPressed(.ESCAPE) {
		play_game_sound(game, .UI_CLICK)
		return_to_lobby(game, false)
		return
	}
	if rl.IsKeyPressed(.UP) || rl.IsKeyPressed(.W) {
		game.results_choice = (game.results_choice + 1) % 2
		play_game_sound(game, .UI_CLICK)
	}
	if rl.IsKeyPressed(.DOWN) || rl.IsKeyPressed(.S) {
		game.results_choice = (game.results_choice + 1) % 2
		play_game_sound(game, .UI_CLICK)
	}
	if !rl.IsKeyPressed(.ENTER) && !rl.IsKeyPressed(.SPACE) {
		return
	}
	play_game_sound(game, .UI_CLICK)
	if game.results_choice == 0 {
		return_to_lobby(game, false)
	} else {
		start_level_run(game, game.active_level)
	}
}

render_pause_menu :: proc(game: ^Game_State) {
	render_flow_panel(game, "PAUSED")
	options := [3]string{"Resume", "Restart from Bookmark", "Return to Library"}
	for i in 0..<len(options) {
		render_flow_option(game, options[i], i, game.pause_choice, i32(326+i*52))
	}
	render_flow_text(game, strings.clone_to_cstring("Esc to resume", context.temp_allocator), 495, 520, 17, rl.Color{255, 255, 255, 255})
}

render_level_results :: proc(game: ^Game_State) {
	render_flow_panel(game, "BOOK COMPLETE")
	run := game.level_run
	total_seconds := int(run.elapsed_time)
	minutes := total_seconds / 60
	seconds := total_seconds % 60
	render_flow_text(game, strings.clone_to_cstring(LEVELS[game.active_level].name, context.temp_allocator), 420, 238, 24, rl.Color{255, 232, 173, 255})
	render_flow_text(game, strings.clone_to_cstring(fmt.aprintf("Time: %02d:%02d", minutes, seconds), context.temp_allocator), 430, 284, 21, rl.Color{255, 255, 255, 255})
	render_flow_text(game, strings.clone_to_cstring(fmt.aprintf("Damage taken: %d", run.damage_taken), context.temp_allocator), 430, 318, 21, rl.Color{255, 255, 255, 255})
	fable_status := book_fable_status(game.progression.books[game.active_level])
	render_flow_text(game, strings.clone_to_cstring(fable_status, context.temp_allocator), 430, 352, 21, rl.Color{255, 255, 255, 255})
	options := [2]string{"Return to Library", "Replay Book"}
	for i in 0..<len(options) {
		render_flow_option(game, options[i], i, game.results_choice, i32(420+i*48))
	}
}

render_flow_panel :: proc(game: ^Game_State, title: string) {
	rl.DrawRectangle(0, 0, WINDOW_WIDTH, WINDOW_HEIGHT, rl.Color{6, 8, 19, 190})
	panel := rl.Rectangle{330, 170, 620, 410}
	rl.DrawRectangleRec(panel, rl.Color{21, 17, 34, 235})
	draw_ui_nine_slice(game.assets.ui_inventory, {16, 48, 48, 48}, panel, 8, 24, rl.WHITE)
	render_flow_text(game, strings.clone_to_cstring(title, context.temp_allocator), 420, 200, 30, rl.Color{255, 232, 173, 255})
}

render_flow_option :: proc(game: ^Game_State, label: string, index, selected: int, y: i32) {
	color := rl.Color{255, 255, 255, 255}
	if selected == index {
		color = rl.Color{255, 239, 177, 255}
		render_flow_text(game, strings.clone_to_cstring(">", context.temp_allocator), 418, y, 22, color)
	}
	render_flow_text(game, strings.clone_to_cstring(label, context.temp_allocator), 448, y, 22, color)
}

render_flow_text :: proc(game: ^Game_State, text: cstring, x, y, size: i32, color: rl.Color) {
	ui_text(game.assets.ui_font, text, x+2, y+2, size, rl.Color{16, 10, 23, 255})
	ui_text(game.assets.ui_font, text, x, y, size, color)
}
