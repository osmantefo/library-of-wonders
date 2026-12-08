package main

import "core:testing"
import "core:encoding/json"
import "core:c"
import "core:strings"
import rl "vendor:raylib"

@(test)
test_player_config_loads_from_data_file :: proc(t: ^testing.T) {
    config := load_player_config()

    testing.expect(t, config.move_speed > 0)
    testing.expect(t, config.radius > 0)
    testing.expect_value(t, config.frame_width, 128)
    testing.expect_value(t, config.frame_height, 64)
    testing.expect_value(t, config.idle_frame_count, 8)
    testing.expect_value(t, config.run_frame_count, 8)
    testing.expect(t, config.animation_frame_duration > 0)
    testing.expect(t, config.render_scale > 0)
    testing.expect(t, config.ground_anchor > 0 && config.ground_anchor <= 1)
    testing.expect(t, config.jump_speed > 0 && config.gravity > 0)
    testing.expect(t, config.coyote_time > 0 && config.jump_buffer_time > 0)
    testing.expect(t, config.jump_cut_multiplier > 0 && config.jump_cut_multiplier < 1)
    testing.expect(t, config.crouch_move_multiplier > 0 && config.crouch_move_multiplier < 1)
    testing.expect(t, config.roll_speed > config.move_speed && config.roll_duration > 0)
    testing.expect(t, config.slide_speed > config.move_speed && config.slide_duration > 0)
    jump_apex_height := config.jump_speed * config.jump_speed / (2 * config.gravity)
    jump_airtime := 2 * config.jump_speed / config.gravity
    testing.expect(t, jump_apex_height >= 110 && jump_apex_height <= 130)
    testing.expect(t, jump_airtime >= 0.8 && jump_airtime <= 0.95)
    testing.expect(t, config.attack_frame_count > 0 && config.attack_range > 0)
}

@(test)
test_jump_buffer_coyote_time_and_variable_jump_helpers :: proc(t: ^testing.T) {
	testing.expect_value(t, can_start_buffered_jump(false, 0.1, 0.1), true)
	testing.expect_value(t, can_start_buffered_jump(false, 0, 0.1), false)
	testing.expect_value(t, can_start_buffered_jump(true, 0, 0), false)
	testing.expect(t, abs_f32(apply_jump_cut(-560, 560, 0.68, false)+380.8) < 0.001)
	testing.expect_value(t, apply_jump_cut(-560, 560, 0.68, true), -560.0)
	testing.expect_value(t, apply_jump_cut(220, 560, 0.68, false), 220.0)
}

@(test)
test_gameplay_simulations_cover_all_books :: proc(t: ^testing.T) {
	for simulation in 0..<12 {
		for level_id in 0..<len(LEVELS) {
			ground_y := level_ground_y_for_level(level_id)
			expected_camera_y := level_camera_target_y(level_id)
			if level_id != 0 {
				expected_camera_y = ground_y-120
			}
			testing.expect_value(t, level_camera_target_y_for_player(level_id, ground_y-220), expected_camera_y)

			start := level_platform_start(level_id)
			for platform_index in 0..<level_platform_count(level_id) {
				platform := LEVEL_PLATFORMS[start+platform_index].bounds
				player := Player{
					position = {platform.x+platform.width/2, platform.y-13+4},
					radius = 13,
					velocity_y = 120,
				}
				testing.expect_value(
					t,
					resolve_player_platform_landing_for_level(&player, platform.y-13-4, level_id),
					true,
				)
				testing.expect_value(t, player.position.y, platform.y-player.radius)
			}
		}
	}
}

@(test)
test_enemies_disappear_after_death_in_every_book :: proc(t: ^testing.T) {
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	for level_id in 0..<len(LEVELS) {
		for type_id in 0..<CREATURE_COUNT {
			game := Game_State{
				active_level = level_id,
				screen = .LEVEL,
				creature_catalog = catalog,
			}
			game.level_run.enemy_count = 1
			game.level_run.enemies[0] = Enemy{
				type_id = Creature_Type(type_id),
				health = 1,
				alive = true,
				last_attack_serial = -1,
			}
			testing.expect_value(t, damage_enemy(&game, 0, 1, 0), true)
			death_duration := enemy_death_fade_duration(catalog[type_id])
			testing.expect_value(t, enemy_should_render(game.level_run.enemies[0], death_duration), true)

			for frame in 0..<int(death_duration*60)+1 {
				update_enemies(&game, 1.0/60)
			}
			testing.expect_value(t, enemy_should_render(game.level_run.enemies[0], death_duration), false)
		}
	}
}

@(test)
test_creature_animation_profiles_resolve_valid_clips :: proc(t: ^testing.T) {
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	for type_id in 0..<CREATURE_COUNT {
		config := catalog[type_id]
		for state_index in 0..<CREATURE_ANIMATION_STATE_COUNT {
			clip := creature_animation_clip(config, Creature_Animation_State(state_index))
			testing.expect(t, clip.sprite_path != "")
			testing.expect(t, clip.frame_width > 0 && clip.frame_height > 0)
			testing.expect(t, clip.frame_count > 0 && clip.fps > 0)
		}
	}
	testing.expect_value(t, catalog[int(Creature_Type.NECROMANCER)].attack_clip.frame_width, 128)
	testing.expect_value(t, catalog[int(Creature_Type.BRINGER_OF_DEATH)].strong_attack_clip.frame_count, 8)
	testing.expect_value(t, catalog[int(Creature_Type.FROST_GUARDIAN)].hurt_clip.frame_row, 3)
	nightborne := catalog[int(Creature_Type.NIGHTBORNE)]
	testing.expect_value(t, creature_animation_clip(nightborne, .IDLE).vertical, true)
	testing.expect_value(t, creature_animation_clip(nightborne, .IDLE).frame_count, 9)
	testing.expect_value(t, creature_animation_clip(nightborne, .MOVE).frame_count, 6)
	testing.expect_value(t, creature_animation_clip(nightborne, .ATTACK).frame_count, 12)
}

@(test)
test_nightborne_gifs_decode_as_transparent_frame_strips :: proc(t: ^testing.T) {
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	color_key := catalog[int(Creature_Type.NIGHTBORNE)].background_color_key
	paths := [5]string{
		"assets/texture/enemies/NightBorne/NightBorne_idle.gif",
		"assets/texture/enemies/NightBorne/NightBorne_run.gif",
		"assets/texture/enemies/NightBorne/NightBorne_attack.gif",
		"assets/texture/enemies/NightBorne/NightBorne_hurt.gif",
		"assets/texture/enemies/NightBorne/NightBorne_death..gif",
	}
	expected_frames := [5]c.int{9, 6, 12, 5, 23}
	for i in 0..<len(paths) {
		frame_count: c.int
		path := strings.clone_to_cstring(paths[i], context.temp_allocator)
		image := rl.LoadImageAnim(path, &frame_count)
		testing.expect_value(t, rl.IsImageValid(image), true)
		testing.expect_value(t, frame_count, expected_frames[i])
		testing.expect_value(t, image.width, 240)
		testing.expect_value(t, image.height, 240)
		image.height *= frame_count
		apply_creature_animation_color_key(&image, color_key)
		for frame in 0..<int(frame_count) {
			background_pixel := rl.GetImageColor(image, 0, c.int(frame*240))
			testing.expect_value(t, background_pixel.a, u8(0))
		}
		rl.UnloadImage(image)
	}
}

@(test)
test_boss_attacks_use_one_active_hit_and_phase_invulnerability :: proc(t: ^testing.T) {
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := Game_State{
		creature_catalog = catalog,
		screen = .LEVEL,
		player = Player{health = 100, max_health = 100, position = {80, 120}},
	}
	game.level_run.enemy_count = 1
	game.level_run.enemies[0] = Enemy{
		type_id = .CTHULHU,
		position = {100, 120},
		health = catalog[int(Creature_Type.CTHULHU)].hits_to_kill,
		alive = true,
		facing_left = true,
	}
	boss_attack_player(&game, 0, 100, 80, 14)
	testing.expect_value(t, game.player.health, 90)
	boss_attack_player(&game, 0, 100, 80, 14)
	testing.expect_value(t, game.player.health, 90)

	game.level_run.enemies[0].type_id = .MECHA_GOLEM
	game.level_run.enemies[0].health = catalog[int(Creature_Type.MECHA_GOLEM)].hits_to_kill/2
	game.level_run.enemies[0].boss_invulnerable = 2
	testing.expect_value(t, damage_enemy(&game, 0, 2, 0), false)
	testing.expect_value(t, game.level_run.enemies[0].health, catalog[int(Creature_Type.MECHA_GOLEM)].hits_to_kill/2)
}

@(test)
test_cthulhu_wave_has_the_reduced_hit_radius :: proc(t: ^testing.T) {
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := Game_State{
		creature_catalog = catalog,
		player = Player{health = 100, max_health = 100, position = {205, 100}},
	}
	game.level_run.enemies[0] = Enemy{
		type_id = .CTHULHU,
		position = {100, 100},
		boss_action = .CTHULHU_WAVE,
		boss_action_time = 0.47,
		boss_target = {100, 100},
		health = catalog[int(Creature_Type.CTHULHU)].hits_to_kill,
		alive = true,
	}

	update_boss_ai(&game, 0, 0.02, true, catalog[int(Creature_Type.CTHULHU)], 105, 0)

	testing.expect_value(t, game.player.health, 100)
	testing.expect_value(t, game.level_run.enemies[0].boss_action_hit, true)
}

@(test)
test_wizards_launch_distinct_ranged_fireballs :: proc(t: ^testing.T) {
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	boss_types := [2]Creature_Type{.EVIL_WIZARD, .EVIL_WIZARD_2}
	for type_id in boss_types {
		config := catalog[int(type_id)]
		testing.expect_value(t, config.hits_to_kill, 4)
		game := Game_State{
			active_level = 1,
			creature_catalog = catalog,
			player = Player{position = {400, 491}, health = 100, max_health = 100},
		}
		game.level_run.enemies[0] = Enemy{
			type_id = type_id,
			position = {100, 491},
			health = config.hits_to_kill,
			alive = true,
		}
		update_boss_ai(&game, 0, 1.0/60, true, config, 300, 0)
		testing.expect_value(t, game.level_run.enemies[0].boss_action, Boss_Action.WIZARD_FIREBALL)
		testing.expect_value(t, game.level_run.enemies[0].boss_special_cooldown, 4.0)
		update_boss_ai(&game, 0, 0.35, true, config, 300, 0)
		testing.expect_value(t, game.level_run.projectile_count, 1)
		testing.expect_value(t, game.level_run.projectiles[0].type_id, type_id)
		testing.expect(t, game.level_run.projectiles[0].damage > 0)
	}
}

@(test)
test_player_attacks_can_destroy_executioner_familiars :: proc(t: ^testing.T) {
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := Game_State{
		creature_catalog = catalog,
		player = Player{
			position = {100, 100},
			config = Player_Config{attack_range = 80},
			is_attacking = true,
			attack_kind = .GROUND,
			attack_facing_left = false,
			attack_time = 0.2,
			attack_serial = 1,
		},
	}
	game.level_run.enemy_count = 1
	game.level_run.enemies[0] = Enemy{type_id = .UNDEAD_EXECUTIONER, position = {900, 100}, alive = true}
	game.level_run.projectile_count = 1
	game.level_run.projectiles[0] = Enemy_Projectile{
		type_id = .BAT,
		position = {140, 100},
		source_enemy = 0,
		active = true,
		homing = true,
	}

	update_player_attack(&game)

	testing.expect_value(t, game.level_run.projectiles[0].active, false)
	testing.expect_value(t, game.level_run.projectile_count, 0)
}

@(test)
test_hidden_bosses_start_their_melee_and_ranged_attacks :: proc(t: ^testing.T) {
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	boss_types := [7]Creature_Type{
		.EVIL_WIZARD,
		.EVIL_WIZARD_2,
		.FROST_GUARDIAN,
		.MECHA_GOLEM,
		.BRINGER_OF_DEATH,
		.CTHULHU,
		.UNDEAD_EXECUTIONER,
	}
	for type_id in boss_types {
		config := catalog[int(type_id)]
		game := Game_State{
			active_level = 1,
			creature_catalog = catalog,
			player = Player{position = {130, 491}, health = 100, max_health = 100},
		}
		game.level_run.enemy_count = 1
		game.level_run.enemies[0] = Enemy{
			type_id = type_id,
			position = {100, 491},
			health = config.hits_to_kill,
			alive = true,
		}
		update_boss_ai(&game, 0, 1.0/60, true, config, 30, 0)
		if type_id == .CTHULHU {
			testing.expect_value(t, game.level_run.enemies[0].boss_action, Boss_Action.STRONG_ATTACK)
		} else {
			testing.expect_value(t, game.level_run.enemies[0].boss_action, Boss_Action.MELEE)
		}
	}

	type_id := Creature_Type.BRINGER_OF_DEATH
	config := catalog[int(type_id)]
	game := Game_State{
		active_level = 1,
		creature_catalog = catalog,
		player = Player{position = {500, 491}, health = 100, max_health = 100},
	}
	game.level_run.enemies[0] = Enemy{
		type_id = type_id,
		position = {100, 491},
		health = config.hits_to_kill,
		alive = true,
	}
	update_boss_ai(&game, 0, 1.0/60, true, config, 400, 0)
	testing.expect_value(t, game.level_run.enemies[0].boss_action, Boss_Action.CAST)
	testing.expect_value(t, game.level_run.enemies[0].boss_invulnerable > 0, true)
	for frame in 0..<60 {
		game.level_run.enemies[0].boss_invulnerable = max_f32(0, game.level_run.enemies[0].boss_invulnerable-1.0/60)
		update_boss_ai(&game, 0, 1.0/60, true, config, 400, 0)
	}
	testing.expect_value(t, game.level_run.enemies[0].boss_action, Boss_Action.SPELL)

	type_id = .CTHULHU
	config = catalog[int(type_id)]
	game = Game_State{
		active_level = 1,
		creature_catalog = catalog,
		player = Player{position = {400, 491}, health = 100, max_health = 100},
	}
	game.level_run.enemies[0] = Enemy{type_id = type_id, position = {100, 491}, health = config.hits_to_kill, alive = true}
	update_boss_ai(&game, 0, 1.0/60, true, config, 300, 0)
	testing.expect_value(t, game.level_run.enemies[0].boss_action, Boss_Action.CTHULHU_WAVE)

	type_id = .MECHA_GOLEM
	config = catalog[int(type_id)]
	game = Game_State{
		active_level = 1,
		creature_catalog = catalog,
		player = Player{position = {500, 491}, health = 100, max_health = 100},
	}
	game.level_run.enemies[0] = Enemy{type_id = type_id, position = {100, 491}, health = config.hits_to_kill, alive = true}
	update_boss_ai(&game, 0, 1.0/60, true, config, 400, 0)
	testing.expect_value(t, game.level_run.enemies[0].boss_action, Boss_Action.LASER_CHARGE)
	for frame in 0..<64 {
		update_boss_ai(&game, 0, 1.0/60, true, config, 400, 0)
	}
	testing.expect_value(t, game.level_run.enemies[0].boss_action, Boss_Action.LASER_FIRE)

	type_id = .UNDEAD_EXECUTIONER
	config = catalog[int(type_id)]
	game = Game_State{
		active_level = 1,
		creature_catalog = catalog,
		player = Player{position = {400, 491}, health = 100, max_health = 100},
	}
	game.level_run.enemies[0] = Enemy{type_id = type_id, position = {100, 491}, health = config.hits_to_kill, alive = true}
	update_boss_ai(&game, 0, 1.0/60, true, config, 300, 0)
	testing.expect_value(t, game.level_run.enemies[0].boss_action, Boss_Action.SUMMON)
	for frame in 0..<30 {
		update_boss_ai(&game, 0, 1.0/60, true, config, 300, 0)
	}
	testing.expect_value(t, game.level_run.projectiles[0].homing, true)
}

@(test)
test_mecha_phase_transition_returns_to_ground_with_missing_arm :: proc(t: ^testing.T) {
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := Game_State{
		active_level = 1,
		creature_catalog = catalog,
		player = Player{position = {800, 440}},
	}
	config := catalog[int(Creature_Type.MECHA_GOLEM)]
	game.level_run.enemies[0] = Enemy{
		type_id = .MECHA_GOLEM,
		position = {500, 491},
		support_y = 560,
		health = config.hits_to_kill/2,
		alive = true,
	}
	update_boss_ai(&game, 0, 1.0/60, true, config, 300, 51)
	testing.expect_value(t, game.level_run.enemies[0].boss_phase_two, true)
	testing.expect_value(t, game.level_run.enemies[0].boss_arm_missing, true)
	for frame in 0..<240 {
		game.level_run.enemies[0].boss_invulnerable = max_f32(0, game.level_run.enemies[0].boss_invulnerable-1.0/60)
		update_boss_ai(&game, 0, 1.0/60, true, config, 300, 51)
		if game.level_run.enemies[0].boss_action == .NONE {
			break
		}
	}
	testing.expect_value(t, game.level_run.enemies[0].boss_action, Boss_Action.NONE)
	testing.expect(t, abs_f32(game.level_run.enemies[0].position.y-491) < 2)
	testing.expect_value(t, game.level_run.enemies[0].boss_invulnerable, 0.0)
}

@(test)
test_level_checkpoints_activate_in_order :: proc(t: ^testing.T) {
	game := Game_State{active_level = 0}
	game.level_run.checkpoint_x = 120
	game.player.position.x = 2300

	activate_level_checkpoint(&game)

	testing.expect_value(t, game.level_run.checkpoint_x, 2240.0)
	testing.expect_value(t, game.level_run.checkpoint_index, 1)
	testing.expect_value(t, game.message, "Bookmark Reached")
	game.player.position.x = 4300
	activate_level_checkpoint(&game)
	testing.expect_value(t, game.level_run.checkpoint_x, 4260.0)
	testing.expect_value(t, game.level_run.checkpoint_index, 2)
}

@(test)
test_music_switches_for_books_and_boss_chambers :: proc(t: ^testing.T) {
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := Game_State{screen = .LEVEL, active_level = 0, creature_catalog = catalog}
	for level_id in 0..<BOOK_COUNT {
		game.active_level = level_id
		game.level_run.in_optional_room = false
		testing.expect_value(t, game_music_for_state(game), Game_Music(level_id+1))
	}

	game.active_level = 1
	game.level_run.in_optional_room = true
	game.level_run.optional_room_cleared = false
	game.level_run.enemy_count = 1
	game.level_run.enemies[0] = Enemy{type_id = .EVIL_WIZARD, alive = true}
	testing.expect_value(t, game_music_for_state(game), Game_Music.BOSS_BATTLE)
	game.level_run.enemies[0].alive = false
	testing.expect_value(t, game_music_for_state(game), Game_Music.BOOK_2)
	game.screen = .LOBBY
	testing.expect_value(t, game_music_for_state(game), Game_Music.LIBRARY)
}

@(test)
test_nightborne_attacks_after_windup_and_faces_target :: proc(t: ^testing.T) {
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	player_config := load_player_config()
	game := Game_State{
		active_level = 4,
		creature_catalog = catalog,
		player = Player{position = {100, 100}, radius = player_config.radius, config = player_config, health = 100, max_health = 100, grounded = true},
	}
	config := catalog[int(Creature_Type.NIGHTBORNE)]
	game.level_run.enemy_count = 1
	game.level_run.enemies[0] = Enemy{type_id = .NIGHTBORNE, position = {100, 100}, aggressive = true, alive = true}
	update_nightborne(&game, 0, 1.0/60, config, 0, true)
	testing.expect_value(t, game.player.health, 100)
	testing.expect_value(t, game.level_run.enemies[0].attack_animation, 0.62)

	for frame in 0..<24 {
		game.level_run.enemies[0].attack_animation = max_f32(0, game.level_run.enemies[0].attack_animation-1.0/60)
		game.level_run.enemies[0].melee_cooldown = max_f32(0, game.level_run.enemies[0].melee_cooldown-1.0/60)
		update_nightborne(&game, 0, 1.0/60, config, 0, true)
	}
	testing.expect(t, game.player.health < 100)
	testing.expect_value(t, game.level_run.enemies[0].melee_attack_hit, true)
	testing.expect_value(t, enemy_sprite_should_flip(true, config.sprite_facing_reversed), true)
	testing.expect_value(t, enemy_sprite_should_flip(false, config.sprite_facing_reversed), false)
}

@(test)
test_boss_sorcery_and_summon_audio_mapping :: proc(t: ^testing.T) {
	testing.expect_value(t, boss_action_sound(.EVIL_WIZARD, .WIZARD_FIREBALL), Game_Sound.FIRE_CAST)
	testing.expect_value(t, boss_action_sound(.EVIL_WIZARD_2, .WIZARD_FIREBALL), Game_Sound.DARK_CAST)
	testing.expect_value(t, boss_action_sound(.BRINGER_OF_DEATH, .CAST), Game_Sound.DARK_CAST)
	testing.expect_value(t, boss_action_sound(.UNDEAD_EXECUTIONER, .SUMMON), Game_Sound.DARK_CAST)
}

@(test)
test_platform_landing_and_jump_through :: proc(t: ^testing.T) {
	platform := LEVEL_PLATFORMS[1].bounds
	player := Player{
		position = {platform.x + 30, platform.y - 13 + 4},
		radius = 13,
		velocity_y = 120,
	}

	testing.expect_value(t, resolve_player_platform_landing(&player, platform.y - 13 - 5), true)
	testing.expect_value(t, player.position.y, platform.y - player.radius)
	testing.expect_value(t, player.velocity_y, 0.0)
	testing.expect_value(t, player.grounded, true)

	player.position.y = platform.y - player.radius + 10
	player.velocity_y = -100
	player.grounded = false
	testing.expect_value(t, resolve_player_platform_landing(&player, player.position.y + 5), false)
}

@(test)
test_attack_type_uses_air_and_down_input :: proc(t: ^testing.T) {
	testing.expect_value(t, player_attack_kind_for_input(false, false, false), Player_Attack_Kind.AIR)
	testing.expect_value(t, player_attack_kind_for_input(false, false, true), Player_Attack_Kind.PLUNGE)
	testing.expect_value(t, player_attack_kind_for_input(true, true, true), Player_Attack_Kind.CROUCH)
	testing.expect_value(t, player_attack_kind_for_input(true, false, true), Player_Attack_Kind.GROUND)
}

@(test)
test_attack_rows_are_flipped_to_match_attack_facing :: proc(t: ^testing.T) {
	testing.expect_value(t, should_flip_player_attack(0, false), false)
	testing.expect_value(t, should_flip_player_attack(0, true), true)
	testing.expect_value(t, should_flip_player_attack(4, false), true)
	testing.expect_value(t, should_flip_player_attack(4, true), false)
}

@(test)
test_librarian_walk_moves_slowly_toward_target_and_turns :: proc(t: ^testing.T) {
	librarian := Librarian{
		position = {600, 570},
		target_x = 500,
		walk_speed = 40,
		is_walking = true,
	}

	update_librarian(&librarian, 0.5)

	testing.expect_value(t, librarian.position.x, 580.0)
	testing.expect_value(t, librarian.facing_left, true)
	testing.expect_value(t, librarian.is_walking, true)
}

@(test)
test_damage_and_healing_update_hud_feedback :: proc(t: ^testing.T) {
	game := Game_State{
		player = Player{
			health = 100,
			max_health = 100,
			last_hit_enemy = -1,
			config = Player_Config{siphon_fraction = 0.5},
		},
	}

	apply_player_hit(&game, 2, 25, 1, 0)
	testing.expect_value(t, game.player.health_feedback, Player_Health_Feedback.DAMAGE)
	testing.expect_value(t, game.player.health_feedback_amount, 25)
	testing.expect_value(t, game.player.health_feedback_tier, UI_Animation.MEDIUM_DAMAGE)
	testing.expect_value(t, game.player.health_feedback_start_ratio, 1.0)
	testing.expect_value(t, game.player.health_feedback_end_ratio, 0.75)

	siphon_last_attacker(&game, 2)
	testing.expect_value(t, game.player.health, 87)
	testing.expect_value(t, game.player.health_feedback, Player_Health_Feedback.HEAL)
	testing.expect_value(t, game.player.health_feedback_amount, 12)
	testing.expect_value(t, game.player.health_feedback_tier, UI_Animation.MEDIUM_DAMAGE)
	testing.expect_value(t, game.player.health_feedback_start_ratio, 0.75)
	testing.expect_value(t, game.player.health_feedback_end_ratio, 0.87)
}

@(test)
test_health_meter_frame_and_damage_tiers :: proc(t: ^testing.T) {
	testing.expect_value(t, health_meter_frame(1, 25), 0)
	testing.expect_value(t, health_meter_frame(0.5, 25), 12)
	testing.expect_value(t, health_meter_frame(0, 25), 24)
	testing.expect_value(t, health_feedback_tier_for_amount(10, 100), UI_Animation.MINIMUM_DAMAGE)
	testing.expect_value(t, health_feedback_tier_for_amount(16, 100), UI_Animation.MEDIUM_DAMAGE)
	testing.expect_value(t, health_feedback_tier_for_amount(34, 100), UI_Animation.CRITICAL_DAMAGE)
}

@(test)
test_selected_enemies_spawn_on_platforms :: proc(t: ^testing.T) {
	config := load_player_config()
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := new_game({}, config, catalog)
	defer delete(game.world.rooms)
	defer delete(game.world.books)
	defer delete_enemy_rosters(&game.enemy_rosters)
	game.active_level = 0
	initialize_level_run(&game)

	testing.expect_value(t, game.level_run.enemies[1].support_y, LEVEL_PLATFORMS[0].bounds.y)
	testing.expect_value(t, game.level_run.enemies[3].support_y, LEVEL_PLATFORMS[1].bounds.y)
}

@(test)
test_ground_enemies_stop_before_pits_and_lower_shafts :: proc(t: ^testing.T) {
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := Game_State{active_level = 0, creature_catalog = catalog}
	enemy := Enemy{position = {3190, level_ground_y_for_level(0)}, support_y = level_ground_y_for_level(0)}
	config := catalog[int(Creature_Type.SKELETON)]

	testing.expect_value(t, enemy_can_walk_to_x(&game, &enemy, config, 3210), false)
	testing.expect_value(t, enemy_can_walk_to_x(&game, &enemy, config, 3120), true)
	enemy.support_y = 500
	enemy.position.y = enemy.support_y-config.collision_height/2
	testing.expect_value(t, enemy_can_walk_to_x(&game, &enemy, config, 3210), false)

	game.active_level = 1
	enemy.position = {1700, level_ground_y_for_level(1)}
	enemy.support_y = level_ground_y_for_level(1)
	testing.expect_value(t, enemy_can_walk_to_x(&game, &enemy, config, 1850), false)

	room := lower_room_at(1, 0)
	enemy.position = {room.start_x+(room.end_x-room.start_x)/2, LOWER_PASSAGE_FLOOR_Y-config.collision_height/2}
	enemy.support_y = LOWER_PASSAGE_FLOOR_Y
	testing.expect_value(t, enemy_can_walk_to_x(&game, &enemy, config, enemy.position.x+60), true)
	testing.expect_value(t, enemy_can_walk_to_x(&game, &enemy, config, room.end_x+config.collision_width), false)
}

@(test)
test_book_fable_status_tracks_written_scroll :: proc(t: ^testing.T) {
	testing.expect_value(t, book_fable_status(Book_Progress{}), "Fable unwritten")
	testing.expect_value(t, book_fable_status(Book_Progress{fable_written = true}), "Fable written")
}

@(test)
test_new_game_resets_saved_progression_state :: proc(t: ^testing.T) {
	config := load_player_config()
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := new_game({}, config, catalog)
	defer delete(game.world.rooms)
	defer delete(game.world.books)
	defer delete_enemy_rosters(&game.enemy_rosters)

	game.progression.books[0] = Book_Progress{cleared = true, fable_written = true}
	game.progression.books[4] = Book_Progress{cleared = true}
	game.world.books[0].completed = true
	game.world.books[4].completed = true

	reset_progression_state(&game)

	testing.expect_value(t, game.progression.books[0].cleared, false)
	testing.expect_value(t, game.progression.books[0].fable_written, false)
	testing.expect_value(t, game.progression.books[4].cleared, false)
	testing.expect_value(t, game.world.books[0].completed, false)
	testing.expect_value(t, game.world.books[4].completed, false)
}

@(test)
test_progression_json_round_trip :: proc(t: ^testing.T) {
	expected := Progression{}
	expected.books[0] = Book_Progress{cleared = true, fable_written = true}
	expected.books[4] = Book_Progress{cleared = true}
	data, marshal_error := json.marshal(expected, {pretty = true})
	testing.expect(t, marshal_error == nil)
	if marshal_error != nil {
		return
	}
	defer delete(data)

	actual: Progression
	testing.expect_value(t, decode_progression(data, &actual), true)
	testing.expect_value(t, actual.books[0].cleared, true)
	testing.expect_value(t, actual.books[0].fable_written, true)
	testing.expect_value(t, actual.books[4].cleared, true)
	testing.expect_value(t, actual.books[4].fable_written, false)
}

@(test)
test_clearing_level_keeps_fable_unwritten_until_scroll_is_read :: proc(t: ^testing.T) {
	config := load_player_config()
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := new_game({}, config, catalog)
	defer delete(game.world.rooms)
	defer delete(game.world.books)
	defer delete_enemy_rosters(&game.enemy_rosters)
	game.progression = {}
	game.active_level = 0

	record_level_completion(&game)

	testing.expect_value(t, game.world.books[0].completed, true)
	testing.expect_value(t, game.progression.books[0].cleared, true)
	testing.expect_value(t, game.progression.books[0].fable_written, false)
}

@(test)
test_creature_catalog_has_requested_hit_counts :: proc(t: ^testing.T) {
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)

	testing.expect_value(t, len(catalog), CREATURE_COUNT)
	testing.expect_value(t, catalog[int(Creature_Type.FLYING_EYE)].hits_to_kill, 1)
	testing.expect_value(t, catalog[int(Creature_Type.MUSHROOM)].hits_to_kill, 1)
	testing.expect_value(t, catalog[int(Creature_Type.GOBLIN)].hits_to_kill, 2)
	testing.expect_value(t, catalog[int(Creature_Type.SKELETON)].hits_to_kill, 3)
	testing.expect_value(t, catalog[int(Creature_Type.HOBGOBLIN)].hits_to_kill, 3)
	testing.expect_value(t, catalog[int(Creature_Type.BLUE_GOLEM)].hits_to_kill, 3)
	testing.expect_value(t, catalog[int(Creature_Type.ORANGE_GOLEM)].hits_to_kill, 3)
	testing.expect_value(t, catalog[int(Creature_Type.SKULLWOLF)].hits_to_kill, 1)
}

@(test)
test_enemy_rosters_cover_every_book_and_boss :: proc(t: ^testing.T) {
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	rosters := load_enemy_rosters(catalog)
	defer delete_enemy_rosters(&rosters)
	for level_id in 0..<BOOK_COUNT {
		testing.expect(t, len(rosters.levels[level_id].enemies) >= 6)
		testing.expect(t, len(rosters.levels[level_id].bosses) > 0)
		for spawn in rosters.levels[level_id].bosses {
			type_id, found := creature_type_by_name(spawn.creature, catalog)
			testing.expect_value(t, found, true)
			if found {
				testing.expect_value(t, catalog[int(type_id)].is_boss, true)
			}
		}
	}
	testing.expect_value(t, rosters.levels[0].bosses[0].creature, "Evil Wizard")
	testing.expect_value(t, rosters.levels[0].bosses[1].creature, "Evil Wizard 2")
	testing.expect_value(t, rosters.levels[1].bosses[0].creature, "Frost Guardian")
	testing.expect_value(t, rosters.levels[2].bosses[0].creature, "Mecha-stone Golem")
	testing.expect_value(t, rosters.levels[3].bosses[0].creature, "Bringer of Death")
	testing.expect_value(t, rosters.levels[4].bosses[0].creature, "Cthulhu")
	testing.expect_value(t, rosters.levels[5].bosses[0].creature, "Undead Executioner")
}

@(test)
test_first_level_spawns_its_data_driven_enemy_mix :: proc(t: ^testing.T) {
	config := load_player_config()
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := new_game({}, config, catalog)
	defer delete(game.world.rooms)
	defer delete(game.world.books)
	defer delete_enemy_rosters(&game.enemy_rosters)
	game.active_level = 0
	initialize_level_run(&game)

	testing.expect_value(t, game.level_run.enemy_count, MAX_LEVEL_ENEMIES)
	counts := [CREATURE_COUNT]int{}
	for i in 0..<game.level_run.enemy_count {
		enemy := game.level_run.enemies[i]
		counts[int(enemy.type_id)] += 1
		testing.expect_value(t, enemy.alive, true)
	}
	for type_id in 0..<4 {
		testing.expect_value(t, counts[type_id], 2)
	}
}

@(test)
test_enemy_rosters_work_after_temporary_allocator_reset :: proc(t: ^testing.T) {
	player_config := load_player_config()
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := new_game({}, player_config, catalog)
	defer delete(game.world.rooms)
	defer delete(game.world.books)
	defer delete_enemy_rosters(&game.enemy_rosters)

	free_all(context.temp_allocator)
	game.active_level = 1
	initialize_level_run(&game)

	testing.expect_value(t, game.level_run.enemy_count, len(game.enemy_rosters.levels[1].enemies))
	testing.expect_value(t, game.level_run.enemies[0].type_id, Creature_Type.HOBGOBLIN)
}

@(test)
test_first_book_boss_room_has_two_separate_wizards :: proc(t: ^testing.T) {
	config := load_player_config()
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := new_game({}, config, catalog)
	defer delete(game.world.rooms)
	defer delete(game.world.books)
	defer delete_enemy_rosters(&game.enemy_rosters)
	game.active_level = 0
	game.progression.books[0].fable_written = false
	game.assets.level_item_config = load_level_item_config()
	game.player.radius = config.radius
	game.player.position = {5800, level_ground_y_for_level(0)-config.radius}
	game.player.grounded = true
	game.creature_catalog = catalog

	enter_optional_room(&game)

	testing.expect_value(t, game.level_run.enemy_count, 2)
	testing.expect_value(t, game.player.position.x, OPTIONAL_ROOM_WIDTH/2)
	testing.expect_value(t, game.level_run.enemies[0].type_id, Creature_Type.EVIL_WIZARD)
	testing.expect_value(t, game.level_run.enemies[1].type_id, Creature_Type.EVIL_WIZARD_2)
	testing.expect(t, game.level_run.enemies[0].position.x < game.player.position.x)
	testing.expect(t, game.level_run.enemies[1].position.x > game.player.position.x)
}

@(test)
test_creatures_take_the_configured_number_of_distinct_hits :: proc(t: ^testing.T) {
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	for i in 0..<CREATURE_COUNT {
		config := catalog[i]
		enemy := Enemy{
			type_id = Creature_Type(i),
			health = config.hits_to_kill,
			alive = true,
			last_attack_serial = -1,
		}
		game := Game_State{}
		game.level_run.enemies[0] = enemy
		for hit in 0..<config.hits_to_kill {
			testing.expect_value(t, damage_enemy(&game, 0, hit, 100), true)
			enemy = game.level_run.enemies[0]
			if hit + 1 < config.hits_to_kill {
				testing.expect_value(t, enemy.alive, true)
			}
		}
		testing.expect_value(t, enemy.alive, false)
		testing.expect_value(t, damage_enemy(&game, 0, config.hits_to_kill + 1, 100), false)
	}
}

@(test)
test_level_exit_records_completion_and_returns_to_lobby :: proc(t: ^testing.T) {
	config := load_player_config()
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := new_game({}, config, catalog)
	defer delete(game.world.rooms)
	defer delete(game.world.books)
	defer delete_enemy_rosters(&game.enemy_rosters)
	game.active_level = 0
	game.screen = .LEVEL
	game.lobby_return_position = {345, 555}
	game.lobby_return_floor = 1

	record_level_completion(&game)
	return_to_lobby(&game, false)

	testing.expect_value(t, game.screen, Screen.LOBBY)
	testing.expect_value(t, game.world.books[0].completed, true)
	testing.expect_value(t, game.player.position.x, 345.0)
	testing.expect_value(t, game.player.position.y, 555.0)
	testing.expect_value(t, game.floor_index, 1)
}

@(test)
test_level_exit_interaction_starts_frozen_obelisk_transition :: proc(t: ^testing.T) {
	config := load_level_item_config()
	game := Game_State{
		active_level = 1,
		screen = .LEVEL,
		assets = Game_Assets{level_item_config = config},
		player = Player{
			position = {level_exit_center_x(1)-40, level_ground_y_for_level(1)-13},
			radius = 13,
			velocity_y = 120,
			grounded = true,
			is_moving = true,
		},
	}

	testing.expect_value(t, is_near_level_exit(&game), true)
	start_level_exit_transition(&game)
	testing.expect_value(t, game.level_run.exit_activated, true)
	testing.expect_value(t, game.level_run.exit_animation_time, 0.0)
	testing.expect_value(t, game.player.velocity_y, 0.0)
	testing.expect_value(t, game.player.is_moving, false)

	update_level_exit_transition(&game, config.obelisk_effect_frame_duration)
	testing.expect_value(t, game.screen, Screen.LEVEL)
	testing.expect_value(t, game.level_run.exit_activated, true)
}

@(test)
test_level_item_config_fits_sprite_sheets :: proc(t: ^testing.T) {
	config := load_level_item_config()
	testing.expect_value(t, config.obelisk_frame_count, 14)
	testing.expect(t, config.obelisk_exit_width > 76)
	testing.expect(t, config.obelisk_exit_height > 0)
	testing.expect(t, config.scroll_scale > 1)
	testing.expect(t, config.scroll_interaction_radius > 0)
}

@(test)
test_killing_last_enemy_to_hit_player_siphons_health :: proc(t: ^testing.T) {
	config := load_player_config()
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := new_game({}, config, catalog)
	defer delete(game.world.rooms)
	defer delete(game.world.books)
	defer delete_enemy_rosters(&game.enemy_rosters)
	game.active_level = 0
	game.player.health = 60
	game.player.last_hit_enemy = 2
	game.player.last_hit_damage = 40
	game.level_run.enemies[2] = Enemy{health = 1, alive = true, last_attack_serial = -1}

	testing.expect_value(t, damage_enemy(&game, 2, 1, 100), true)

	testing.expect_value(t, game.player.health, 78)
	testing.expect_value(t, game.player.last_hit_enemy, -1)
}

@(test)
test_killing_other_enemy_does_not_siphon_recent_damage :: proc(t: ^testing.T) {
	config := load_player_config()
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := new_game({}, config, catalog)
	defer delete(game.world.rooms)
	defer delete(game.world.books)
	defer delete_enemy_rosters(&game.enemy_rosters)
	game.active_level = 0
	game.player.health = 60
	game.player.last_hit_enemy = 1
	game.player.last_hit_damage = 30
	game.level_run.enemies[2] = Enemy{health = 1, alive = true, last_attack_serial = -1}

	testing.expect_value(t, damage_enemy(&game, 2, 1, 100), true)

	testing.expect_value(t, game.player.health, 60)
	testing.expect_value(t, game.player.last_hit_enemy, 1)
}

@(test)
test_first_book_death_respawns_at_checkpoint_and_tracks_damage :: proc(t: ^testing.T) {
	config := load_player_config()
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := new_game({}, config, catalog)
	defer delete(game.world.rooms)
	defer delete(game.world.books)
	defer delete_enemy_rosters(&game.enemy_rosters)
	game.active_level = 0
	game.screen = Screen.LEVEL
	game.player.radius = config.radius
	game.player.health = 12
	game.player.grounded = false
	game.level_run.checkpoint_x = 400

	apply_player_hit(&game, 3, 5, -1, 100)
	game.player.invulnerability_time = 0
	apply_player_hit(&game, 3, 7, -1, 100)

	testing.expect_value(t, game.player.health, 0)
	testing.expect_value(t, game.player.action, Player_Action.DEATH)
	update_platformer_player(&game, 0.6)

	testing.expect_value(t, game.player.health, 60)
	testing.expect_value(t, game.screen, Screen.LEVEL)
	testing.expect_value(t, game.player.position.x, 400.0)
	testing.expect_value(t, game.level_run.damage_taken, 12)
	testing.expect_value(t, game.player.last_hit_enemy, -1)
}

@(test)
test_enemies_outside_camera_do_not_advance_their_ai :: proc(t: ^testing.T) {
	config := load_player_config()
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := new_game({}, config, catalog)
	defer delete(game.world.rooms)
	defer delete(game.world.books)
	defer delete_enemy_rosters(&game.enemy_rosters)
	game.active_level = 0
	game.camera.target = {640, WINDOW_HEIGHT/2}
	initialize_level_run(&game)
	enemy := &game.level_run.enemies[7]
	enemy.aggressive = true
	before := enemy.position

	update_enemies(&game, 1.0)

	testing.expect_value(t, enemy.position.x, before.x)
	testing.expect_value(t, enemy.animation_time, 0.0)
}

@(test)
test_goblin_and_skeleton_patrol_while_mushroom_is_stationary :: proc(t: ^testing.T) {
	config := load_player_config()
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := new_game({}, config, catalog)
	defer delete(game.world.rooms)
	defer delete(game.world.books)
	defer delete_enemy_rosters(&game.enemy_rosters)
	game.active_level = 0
	initialize_level_run(&game)
	game.level_run.enemies[1].patrol_pause = 0
	game.level_run.enemies[3].patrol_pause = 0

	mushroom_x := game.level_run.enemies[2].position.x
	goblin_x := game.level_run.enemies[1].position.x
	skeleton_x := game.level_run.enemies[3].position.x
	update_enemy_ai(&game, 2, 0.2)
	update_enemy_ai(&game, 1, 0.2)
	update_enemy_ai(&game, 3, 0.2)

	testing.expect_value(t, game.level_run.enemies[2].position.x, mushroom_x)
	testing.expect(t, game.level_run.enemies[1].position.x != goblin_x)
	testing.expect(t, game.level_run.enemies[3].position.x != skeleton_x)
}

@(test)
test_unseen_aggressive_enemy_waits_until_visible_to_pursue :: proc(t: ^testing.T) {
	config := load_player_config()
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := new_game({}, config, catalog)
	defer delete(game.world.rooms)
	defer delete(game.world.books)
	defer delete_enemy_rosters(&game.enemy_rosters)
	game.active_level = 0
	game.camera.target = {640, WINDOW_HEIGHT/2}
	initialize_level_run(&game)
	enemy := &game.level_run.enemies[1]
	enemy.aggressive = true
	before := enemy.position.x
	game.player.position.x = before - 100

	update_enemy_ai(&game, 1, 0.5, false)

	testing.expect_value(t, enemy.position.x, before)
}

@(test)
test_mushroom_does_not_move_when_hit :: proc(t: ^testing.T) {
	config := load_player_config()
	catalog := load_creature_catalog()
	defer delete_creature_catalog(&catalog)
	game := new_game({}, config, catalog)
	defer delete(game.world.rooms)
	defer delete(game.world.books)
	defer delete_enemy_rosters(&game.enemy_rosters)
	game.active_level = 0
	initialize_level_run(&game)
	mushroom := &game.level_run.enemies[2]
	before := mushroom.position.x

	testing.expect_value(t, damage_enemy(&game, 2, 1, 200), true)

	testing.expect_value(t, mushroom.knockback_x, 0.0)
	testing.expect_value(t, mushroom.position.x, before)
}

@(test)
test_library_room_loop :: proc(t: ^testing.T) {
    world := create_world()
    defer delete(world.rooms)
    defer delete(world.books)

    testing.expect_value(t, len(world.rooms), ROOM_COUNT)
    testing.expect_value(t, len(world.books), HALL_COUNT * BOOKS_PER_HALL)
    testing.expect_value(t, len(LEVELS), HALL_COUNT * BOOKS_PER_HALL)
    testing.expect_value(t, world.rooms[0].is_lobby, true)
    testing.expect_value(t, world.rooms[0].book_count, 0)

    room_index := 0
    for hall in 1..=HALL_COUNT {
        room_index = world.rooms[room_index].left_room
        testing.expect_value(t, room_index, hall)
    }
    testing.expect_value(t, world.rooms[room_index].left_room, 0)

    room_index = 0
    for hall in 1..=HALL_COUNT {
        room_index = world.rooms[room_index].right_room
        testing.expect_value(t, room_index, HALL_COUNT + 1 - hall)
    }
    testing.expect_value(t, world.rooms[room_index].right_room, 0)
}

@(test)
test_halls_have_two_floors_and_open_books :: proc(t: ^testing.T) {
    world := create_world()
    defer delete(world.rooms)
    defer delete(world.books)

	expected_stairs := HALL_STAIRS
	expected_book_positions := HALL_BOOK_POSITIONS
	testing.expect_value(t, world.rooms[0].floor_y[0], LIBRARY_FLOOR_Y)
	testing.expect_value(t, LIBRARY_GROUND_OFFSET, f32(20))
    for hall in 0..<HALL_COUNT {
        room := world.rooms[hall + 1]
        testing.expect_value(t, room.floor_count, FLOOR_COUNT)
        testing.expect_value(t, room.book_count, BOOKS_PER_HALL)
        testing.expect(t, room.floor_y[0] > room.floor_y[1])
		testing.expect_value(t, room.floor_y[0], LIBRARY_FLOOR_Y)
        testing.expect_value(t, len(room.stairs), 1)
		testing.expect_value(t, room.stairs[0], expected_stairs[hall])

        for book_index in 0..<room.book_count {
            book := world.books[room.book_ids[book_index]]
            testing.expect_value(t, book.room_id, hall + 1)
            testing.expect_value(t, book.level_id, book.id)
            testing.expect_value(t, book.unlocked, true)
            if book.id % 2 == 0 {
                testing.expect_value(t, book.floor_index, 0)
            } else {
                testing.expect_value(t, book.floor_index, 1)
            }
			testing.expect_value(t, book.position, expected_book_positions[hall][book_index])
			player_y := room.floor_y[book.floor_index] - 13
			testing.expect(
				t,
				distance_squared(book.position, {book.position.x, player_y}) <
					LOBBY_BOOK_INTERACTION_DISTANCE*LOBBY_BOOK_INTERACTION_DISTANCE,
			)

            @(test)
            test_six_books_map_to_the_ruins_and_cave_halls :: proc(t: ^testing.T) {
            	world := create_world()
            	defer delete(world.rooms)
            	defer delete(world.books)

            	testing.expect_value(t, ROOM_COUNT, 4)
            	testing.expect_value(t, len(world.books), 6)
            	testing.expect_value(t, len(LEVELS), 6)
            	testing.expect_value(t, LEVELS[0].theme, Level_Theme.CORRIDOR)
            	testing.expect_value(t, LEVELS[1].theme, Level_Theme.DESERT_RUINS)
            	testing.expect_value(t, world.rooms[1].name, "Fiction and Literature")
            	testing.expect_value(t, world.rooms[2].name, "History and Geography")
            	testing.expect_value(t, world.rooms[3].name, "Science and Nature")
            	testing.expect_value(t, LEVELS[2].theme, Level_Theme.RUINS)
            	testing.expect_value(t, LEVELS[3].theme, Level_Theme.RUINS)
            	testing.expect_value(t, LEVELS[4].theme, Level_Theme.CAVES)
            	testing.expect_value(t, LEVELS[5].theme, Level_Theme.CAVES)
            	testing.expect_value(t, world.books[2].room_id, 2)
            	testing.expect_value(t, world.books[3].room_id, 2)
            	testing.expect_value(t, world.books[4].room_id, 3)
            	testing.expect_value(t, world.books[5].room_id, 3)
            }

            @(test)
            test_first_hall_levels_have_extended_routes_and_passages :: proc(t: ^testing.T) {
            	testing.expect_value(t, LEVELS[0].bounds.width, 8500.0)
            	testing.expect_value(t, LEVELS[1].bounds.width, 7200.0)
            	testing.expect_value(t, level_platform_count(0), 21)
            	testing.expect_value(t, level_platform_count(1), 22)
            	testing.expect(t, !level_has_ground_at(0, 5100))
            	testing.expect(t, !level_has_ground_at(1, 1800))
            	testing.expect(t, !level_has_ground_at(1, 3400))
            	testing.expect(t, level_has_lower_passage(0, 3300))
            	testing.expect(t, level_has_lower_passage(0, 6800))
            	testing.expect(t, level_has_lower_passage(1, 2000))
            	testing.expect(t, level_has_lower_passage(1, 5000))
            	testing.expect_value(t, LEVEL_CHECKPOINTS[0][2], 6800.0)
            	testing.expect_value(t, LEVEL_CHECKPOINTS[1][2], 6500.0)
            }

            @(test)
            test_new_level_platforms_and_ground_gaps_are_in_bounds :: proc(t: ^testing.T) {
            	for level_id in 1..<6 {
            		expected_platform_count := 22
            		if level_id >= 4 {
            			expected_platform_count = 25
            		}

            		@(test)
            		test_first_book_pit_keeps_its_drop_and_lower_platform :: proc(t: ^testing.T) {
            			testing.expect(t, !level_has_ground_at(0, 3300))
            			testing.expect(t, level_support_y_for_level(0, 3221) > level_ground_y_for_level(0))
            			testing.expect_value(t, level_support_y_for_level(0, 6750), 680.0)
            		}
            		testing.expect_value(t, level_platform_count(level_id), expected_platform_count)
            		testing.expect_value(t, level_support_y_for_level(level_id, 100), level_ground_y_for_level(level_id))
            		testing.expect(t, LEVELS[level_id].bounds.width >= 7200)
            	}
            	testing.expect(t, !level_has_ground_at(1, 1800))
            	testing.expect(t, !level_has_ground_at(2, 1800))
            	testing.expect(t, !level_has_ground_at(3, 1900))
            	testing.expect(t, !level_has_ground_at(4, 1800))
            	testing.expect(t, !level_has_ground_at(5, 6600))
            	testing.expect_value(t, level_support_y_for_level(2, 1500), 390.0)
            	testing.expect_value(t, level_support_y_for_level(4, 1550), 350.0)
            	testing.expect(t, level_has_lower_passage(1, 1800))
            	testing.expect(t, level_has_lower_passage(2, 2000))
            	testing.expect(t, level_has_lower_passage(3, 6000))
            	testing.expect(t, level_has_lower_passage(4, 6200))
            	testing.expect(t, level_has_lower_passage(5, 7000))
            	testing.expect(t, !level_has_ground_at(4, 400))
            	testing.expect(t, level_has_ground_at(5, 450))
            	testing.expect_value(t, level_support_y_for_level(4, 570), LOWER_PASSAGE_FLOOR_Y)
            	testing.expect_value(t, level_support_y_for_level(5, 620), LOWER_PASSAGE_FLOOR_Y)
            	testing.expect_value(t, level_support_y_for_level(1, 1850), LOWER_PASSAGE_FLOOR_Y)
            	testing.expect_value(t, level_ground_y_for_level(2), 560.0)
            	testing.expect_value(t, LEVELS[2].bounds.width, 7600.0)
            	testing.expect_value(t, LEVELS[3].bounds.width, 8400.0)
            	testing.expect_value(t, LEVELS[4].bounds.width, 9000.0)
            	testing.expect_value(t, LEVELS[5].bounds.width, 9600.0)
            }

            @(test)
            test_lower_room_shafts_drop_to_enclosed_floor :: proc(t: ^testing.T) {
            	for level_id in 1..<6 {
            		for room_index in 0..<lower_room_count(level_id) {
            			room := lower_room_at(level_id, room_index)
            			support_y := level_support_y_for_level(level_id, room.entry_x)
            			testing.expect(t, !level_has_ground_at(level_id, room.entry_x))
            			testing.expect_value(t, level_ground_blocks_player_at(level_id, room.entry_x, 13), false)
            			testing.expect_value(
            				t,
            				level_ground_blocks_player_at(level_id, room.entry_x+LOWER_SHAFT_HALF_WIDTH-1, 13),
            				true,
            			)
            			testing.expect_value(t, support_y, LOWER_PASSAGE_FLOOR_Y)

            			player := Player{
            				position = {room.start_x-100, 700},
            				radius = 13,
            				velocity_y = -100,
            			}
            			resolve_lower_room_side_walls(&player, room.start_x+20, level_id)
            			testing.expect_value(t, player.position.x, room.start_x+player.radius)

            			previous_y := f32(580)
            			player.position = {(room.start_x+room.end_x)/2, 540}
            			testing.expect_value(t, resolve_lower_room_ceiling(&player, previous_y, level_id), true)
            			testing.expect_value(t, player.position.y, level_ground_y_for_level(level_id)+player.radius)

            			player.position = {room.entry_x, 540}
            			player.velocity_y = -100
            			testing.expect_value(t, resolve_lower_room_ceiling(&player, previous_y, level_id), false)

            			player.position = {room.entry_x+LOWER_SHAFT_HALF_WIDTH-1, 540}
            			player.velocity_y = -100
            			testing.expect_value(t, resolve_lower_room_ceiling(&player, previous_y, level_id), true)
            		}
            	}
            }

            @(test)
            test_every_lower_room_has_a_safe_floor_and_exit_steps :: proc(t: ^testing.T) {
            	for level_id in 1..<6 {
            		for room_index in 0..<lower_room_count(level_id) {
            			room := lower_room_at(level_id, room_index)
            			game := Game_State{
            				active_level = level_id,
            				player = Player{radius = 13, position = {room.entry_x, LOWER_PASSAGE_FLOOR_Y-2}, velocity_y = 300},
            			}
            			previous_y := LOWER_PASSAGE_FLOOR_Y-30
            			testing.expect_value(t, resolve_player_platform_landing_for_game(&game.player, previous_y, &game), true)
            			testing.expect_value(t, game.player.position.y, LOWER_PASSAGE_FLOOR_Y-game.player.radius)
            			for step_index in 0..<LOWER_ROOM_ESCAPE_STEP_COUNT {
            				platform := lower_room_escape_platform(room, step_index)
            				testing.expect(t, platform.bounds.y < LOWER_PASSAGE_FLOOR_Y)
            				testing.expect(t, platform.bounds.y >= level_ground_y_for_level(level_id))
            				testing.expect_value(t, platform.bounds.x+platform.bounds.width/2, room.entry_x)
            			}
            		}
            	}

            	optional_game := Game_State{
            		active_level = 4,
            		level_run = Level_Run{in_optional_room = true},
            	}
            	testing.expect_value(t, level_ground_blocks_player_for_game(&optional_game, 580, 13), true)
            }

            @(test)
            test_cave_books_start_on_opening_ledges :: proc(t: ^testing.T) {
            	for level_id in 4..<6 {
                        		catalog := load_creature_catalog()
            		game := Game_State{
            			player = Player{radius = 13, max_health = 100},
                        			creature_catalog = catalog,
            		}
                        		game.enemy_rosters = load_enemy_rosters(game.creature_catalog)
            		start_level_run(&game, level_id)
            		testing.expect_value(t, game.player.position.x, 780.0)
            		testing.expect_value(t, game.player.position.y, 487.0)
            		testing.expect_value(t, game.player.grounded, true)
            		delete_enemy_rosters(&game.enemy_rosters)
            		delete_creature_catalog(&catalog)
            	}
            }

            @(test)
            test_optional_guardian_room_round_trip :: proc(t: ^testing.T) {
            	catalog := load_creature_catalog()
            	game := Game_State{
            		active_level = 2,
            		assets = Game_Assets{level_item_config = Level_Item_Config{scroll_interaction_radius = 80}},
            		player = Player{
            			position = {5500, LOWER_PASSAGE_FLOOR_Y-13},
            			radius = 13,
            			health = 40,
            			max_health = 100,
            			last_hit_enemy = -1,
            			grounded = true,
            		},
            		creature_catalog = catalog,
            	}
            	defer delete_creature_catalog(&catalog)
            	game.enemy_rosters = load_enemy_rosters(game.creature_catalog)
            	defer delete_enemy_rosters(&game.enemy_rosters)
            	game.level_run.enemy_count = 1
            	game.level_run.enemies[0] = Enemy{
            		type_id = .GOBLIN,
            		position = {1200, 500},
            		home_x = 1200,
            		health = 2,
            		alive = true,
            	}

            	testing.expect_value(t, is_near_optional_room_entrance(&game), true)
            	enter_optional_room(&game)
            	testing.expect_value(t, game.level_run.in_optional_room, true)
            	testing.expect_value(t, game.level_run.enemy_count, 1)
            	testing.expect_value(t, game.level_run.suspended_enemy_count, 1)
            	testing.expect_value(t, game.level_run.enemies[0].type_id, Creature_Type.MECHA_GOLEM)
            	boss_health := game.creature_catalog[int(Creature_Type.MECHA_GOLEM)].hits_to_kill
            	testing.expect_value(t, game.level_run.enemies[0].health, boss_health)
            	testing.expect_value(t, play_area_width(&game), OPTIONAL_ROOM_WIDTH)

            	leave_optional_room(&game)
            	testing.expect_value(t, game.level_run.in_optional_room, true)

            	for hit in 0..<boss_health {
            		testing.expect_value(t, damage_enemy(&game, 0, hit, 0), true)
            	}
            	complete_optional_room_if_defeated(&game)
            	testing.expect_value(t, game.level_run.optional_room_cleared, true)
            	testing.expect_value(t, game.player.health, 60)

            	game.player.position = {FABLE_SCROLL_X, level_ground_y_for_level(2)-48}
            	testing.expect_value(t, is_near_fable_scroll(&game), true)
            	start_fable_collection(&game)
            	testing.expect_value(t, game.level_run.fable_collection_active, true)

            	leave_optional_room(&game)
            	testing.expect_value(t, game.level_run.in_optional_room, false)
            	testing.expect_value(t, game.level_run.fable_collection_active, false)
            	testing.expect_value(t, game.level_run.enemy_count, 1)
            	testing.expect_value(t, game.level_run.enemies[0].type_id, Creature_Type.GOBLIN)
            	testing.expect_value(t, game.level_run.enemies[0].health, 2)
            	testing.expect_value(t, game.player.position.x, 5500.0)
            	testing.expect_value(t, game.level_run.enemy_count, 1)

            	enter_optional_room(&game)
            	testing.expect_value(t, game.level_run.optional_room_cleared, true)
            	testing.expect_value(t, game.level_run.enemy_count, 0)
            	game.player.position = {FABLE_SCROLL_X, level_ground_y_for_level(2)-48}
            	testing.expect_value(t, is_near_fable_scroll(&game), true)
            	leave_optional_room(&game)

            	game.progression.books[2].fable_written = true
            	game.player.position = {5500, LOWER_PASSAGE_FLOOR_Y-13}
            	testing.expect_value(t, is_near_optional_room_entrance(&game), false)
            	enter_optional_room(&game)
            	testing.expect_value(t, game.level_run.optional_room_cleared, true)
            	testing.expect_value(t, game.level_run.in_optional_room, false)
            	testing.expect_value(t, game.level_run.enemy_count, 1)
            	game.player.position = {FABLE_SCROLL_X, level_ground_y_for_level(2)-48}
            	testing.expect_value(t, is_near_fable_scroll(&game), false)
            }

            @(test)
            test_dying_in_hidden_room_returns_to_checkpoint :: proc(t: ^testing.T) {
            	game := Game_State{
            		active_level = 1,
            		player = Player{radius = 13, max_health = 100},
            		level_run = Level_Run{
            			in_optional_room = true,
            			optional_room_return_position = {2400, LOWER_PASSAGE_FLOOR_Y-13},
            			checkpoint_x = 900,
            			enemy_count = 0,
            			suspended_enemy_count = 1,
            		},
            	}
            	game.level_run.suspended_enemies[0] = Enemy{type_id = .GOBLIN, health = 2, alive = true}

            	respawn_at_checkpoint(&game)

            	testing.expect_value(t, game.level_run.in_optional_room, false)
            	testing.expect_value(t, game.player.position.x, 900.0)
            	testing.expect_value(t, game.level_run.enemy_count, 1)
            	testing.expect_value(t, game.level_run.enemies[0].type_id, Creature_Type.GOBLIN)
            }
        }

        for stair in room.stairs {
            testing.expect(t, stair.lower_x > 0 && stair.lower_x < WINDOW_WIDTH)
            testing.expect(t, stair.upper_x > 0 && stair.upper_x < WINDOW_WIDTH)
        }
    }
}
