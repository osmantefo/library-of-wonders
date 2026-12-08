package main

import "core:math"
import rl "vendor:raylib"

MAX_LEVEL_ENEMIES :: 8
MAX_ENEMY_PROJECTILES :: 32
ENEMY_DEATH_FADE_DURATION :: f32(0.45)

Boss_Action :: enum {
	NONE,
	MELEE,
	STRONG_ATTACK,
	CTHULHU_WAVE,
	CAST,
	SPELL,
	ARM_THROW,
	WIZARD_FIREBALL,
	LASER_CHARGE,
	LASER_FIRE,
	PHASE_SHIFT,
	TELEPORT,
	SUMMON,
}

Enemy :: struct {
	type_id:            Creature_Type,
	position:           rl.Vector2,
	support_y:          f32,
	velocity_y:         f32,
	grounded:           bool,
	home_x:             f32,
	patrol_target:      f32,
	patrol_index:       int,
	patrol_pause:       f32,
	orbit_phase:        f32,
	aggressive:         bool,
	health:             int,
	facing_left:        bool,
	alive:              bool,
	death_time:         f32,
	hurt_time:          f32,
	knockback_x:        f32,
	animation_time:     f32,
	attack_cooldown:    f32,
	melee_cooldown:     f32,
	melee_attack_hit:   bool,
	attack_animation:   f32,
	animation_state:    Creature_Animation_State,
	boss_action:        Boss_Action,
	boss_action_time:   f32,
	boss_cooldown:      f32,
	boss_special_cooldown: f32,
	boss_spell_tick:    f32,
	boss_target:        rl.Vector2,
	boss_phase_two:     bool,
	boss_arm_missing:   bool,
	boss_action_hit:    bool,
	boss_action_complete: bool,
	boss_invulnerable:  f32,
	boss_attack_variant: int,
	last_attack_serial: int,
}

Enemy_Projectile :: struct {
	type_id:  Creature_Type,
	position: rl.Vector2,
	velocity: rl.Vector2,
	gravity:  f32,
	damage:   int,
	source_enemy: int,
	age:      f32,
	active:   bool,
	homing:   bool,
}

Level_Run :: struct {
	enemies:          [MAX_LEVEL_ENEMIES]Enemy,
	enemy_count:      int,
	projectiles:      [MAX_ENEMY_PROJECTILES]Enemy_Projectile,
	projectile_count: int,
	animation_time:   f32,
	elapsed_time:     f32,
	damage_taken:     int,
	checkpoint_x:     f32,
	checkpoint_index: int,
	finished:         bool,
	in_optional_room: bool,
	optional_room_cleared: bool,
	optional_room_return_position: rl.Vector2,
	lower_room_spawned: [3]bool,
	suspended_enemies: [MAX_LEVEL_ENEMIES]Enemy,
	suspended_enemy_count: int,
	exit_activated: bool,
	exit_animation_time: f32,
	fable_collection_active: bool,
	fable_collection_time: f32,
}

initialize_level_run :: proc(game: ^Game_State) {
	game.level_run = {}
	game.level_run.checkpoint_x = LEVELS[game.active_level].spawn.x
	roster := game.enemy_rosters.levels[game.active_level]
	for spawn, i in roster.enemies {
		type_id, found := creature_type_by_name(spawn.creature, game.creature_catalog)
		if !found {
			panic("Enemy roster refers to a creature missing from the catalog")
		}
		config := game.creature_catalog[int(type_id)]
		support_y := level_support_y_for_level(game.active_level, spawn.x)
		if config.behavior == "flying" || config.behavior == "flying_melee" {
			support_y = level_ground_y_for_level(game.active_level)
		}
		game.level_run.enemies[i] = Enemy{
			type_id = type_id,
			home_x = spawn.x,
			patrol_target = spawn.x-config.patrol_range,
			support_y = support_y,
			position = {
				spawn.x,
				support_y-config.hover_height-config.collision_height/2,
			},
			health = config.hits_to_kill,
			alive = true,
			grounded = true,
			last_attack_serial = -1,
			patrol_pause = 0.6,
			orbit_phase = f32(i) * 1.7,
		}
		game.level_run.enemy_count += 1
	}
}

activate_lower_room_encounters :: proc(game: ^Game_State) {
	if game.level_run.in_optional_room ||
	   game.active_level == 0 ||
	   game.player.position.y <= level_ground_y_for_level(game.active_level)+game.player.radius {
		return
	}

	for room_index in 0..<lower_room_count(game.active_level) {
		if game.level_run.lower_room_spawned[room_index] {
			continue
		}
		room := lower_room_at(game.active_level, room_index)
		if game.player.position.x < room.start_x || game.player.position.x > room.end_x {
			continue
		}

		game.level_run.lower_room_spawned[room_index] = true
		for slot in 0..<room.enemy_count {
			if game.level_run.enemy_count >= MAX_LEVEL_ENEMIES {
				break
			}
			type_id := room.enemy_types[slot]
			config := game.creature_catalog[int(type_id)]
			spawn_x := room.start_x+(room.end_x-room.start_x)*f32(slot+1)/f32(room.enemy_count+1)
			enemy_index := game.level_run.enemy_count
			game.level_run.enemies[enemy_index] = Enemy{
				type_id = type_id,
				position = {spawn_x, LOWER_PASSAGE_FLOOR_Y-config.collision_height/2},
				support_y = LOWER_PASSAGE_FLOOR_Y,
				home_x = spawn_x,
				patrol_target = spawn_x-config.patrol_range,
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

update_enemies :: proc(game: ^Game_State, dt: f32) {
	run := &game.level_run
	run.animation_time += dt

	for i in 0..<run.enemy_count {
		if game.screen != .LEVEL {
			break
		}
		enemy := &run.enemies[i]
		if !enemy.alive {
			enemy.death_time += dt
			enemy.animation_time += dt
			enemy.animation_state = .DEATH
			continue
		}

		visible := enemy_is_in_camera(&game.camera, enemy.position.x, 0)
		config := game.creature_catalog[int(enemy.type_id)]
		previous_x := enemy.position.x
		previous_y := enemy.position.y
		if visible {
			enemy.animation_time += dt
		}
		enemy.hurt_time = max_f32(0, enemy.hurt_time - dt)
		enemy.attack_cooldown = max_f32(0, enemy.attack_cooldown - dt)
		enemy.melee_cooldown = max_f32(0, enemy.melee_cooldown - dt)
		enemy.attack_animation = max_f32(0, enemy.attack_animation - dt)
		enemy.boss_cooldown = max_f32(0, enemy.boss_cooldown-dt)
		enemy.boss_special_cooldown = max_f32(0, enemy.boss_special_cooldown-dt)
		enemy.boss_invulnerable = max_f32(0, enemy.boss_invulnerable-dt)
		if visible && config.behavior != "turret" {
			target_x := enemy.position.x+enemy.knockback_x*dt
			if enemy_type_uses_flying_physics(config) || enemy_can_walk_to_x(game, enemy, config, target_x) {
				enemy.position.x = target_x
			}
		} else if config.behavior == "turret" {
			enemy.knockback_x = 0
		}
		enemy.knockback_x = approach_zero(enemy.knockback_x, 700 * dt)
		previous_attack_animation := enemy.attack_animation
		previous_boss_action := enemy.boss_action
		update_enemy_ai(game, i, dt, visible)
		if config.is_boss {
			if previous_boss_action == .NONE && enemy.boss_action != .NONE {
				play_game_sound(game, boss_action_sound(enemy.type_id, enemy.boss_action))
			}
		} else if previous_attack_animation <= 0 && enemy.attack_animation > 0 {
			play_game_sound(game, enemy_attack_sound(enemy.type_id))
		}
		desired_animation := Creature_Animation_State.IDLE
		if enemy.hurt_time > 0 && enemy.boss_invulnerable <= 0 {
			desired_animation = .HURT
		} else if enemy.boss_action != .NONE {
			if enemy.boss_action == .STRONG_ATTACK {
				desired_animation = .STRONG_ATTACK
			} else if enemy.boss_action == .CTHULHU_WAVE ||
			   enemy.boss_action == .CAST ||
			   enemy.boss_action == .SPELL ||
			   enemy.boss_action == .LASER_CHARGE ||
			   enemy.boss_action == .LASER_FIRE ||
			   enemy.boss_action == .PHASE_SHIFT ||
			   enemy.boss_action == .TELEPORT ||
			   enemy.boss_action == .SUMMON ||
			   (enemy.boss_action == .WIZARD_FIREBALL && enemy.type_id == .EVIL_WIZARD_2) {
				desired_animation = .SPECIAL
			} else if enemy.boss_action == .WIZARD_FIREBALL {
				desired_animation = .ATTACK
			} else if enemy.boss_action == .MELEE || enemy.boss_action == .ARM_THROW {
				desired_animation = .ATTACK
			}
		} else if enemy.attack_animation > 0 {
			desired_animation = .ATTACK
		} else if abs_f32(enemy.position.x-previous_x) > 0.1 ||
		          abs_f32(enemy.position.y-previous_y) > 0.1 {
			desired_animation = .MOVE
		}
		if enemy.animation_state != desired_animation {
			enemy.animation_state = desired_animation
			enemy.animation_time = 0
		}
		enemy.position.x = clamp_f32(enemy.position.x, 48, play_area_width(game) - 48)
		if !game.level_run.in_optional_room &&
		   enemy.position.y > level_ground_y_for_level(game.active_level) {
			room_index := lower_room_index_at_x(game.active_level, enemy.home_x)
			if room_index >= 0 {
				room := lower_room_at(game.active_level, room_index)
				enemy.position.x = clamp_f32(enemy.position.x, room.start_x+config.collision_width/2, room.end_x-config.collision_width/2)
				enemy.position.y = clamp_f32(
					enemy.position.y,
					level_ground_y_for_level(game.active_level)+config.collision_height/2,
					LOWER_PASSAGE_FLOOR_Y-config.collision_height/2,
				)
			}
		}
		update_enemy_vertical_motion(enemy, config, dt, game)
	}

	update_enemy_vertical_motion :: proc(enemy: ^Enemy, config: Creature_Config, dt: f32, game: ^Game_State) {
		if config.behavior == "flying" || config.behavior == "flying_melee" ||
		   (enemy.type_id == .CTHULHU && enemy.boss_phase_two) ||
		   (enemy.type_id == .MECHA_GOLEM && enemy.boss_action == .PHASE_SHIFT) {
			return
		}
		level_id := game.active_level
		if config.behavior == "turret" {
			enemy.position.y = enemy.support_y - config.collision_height / 2
			enemy.velocity_y = 0
			enemy.grounded = true
			return
		}

		previous_y := enemy.position.y
		enemy.velocity_y += 1700 * dt
		enemy.position.y += enemy.velocity_y * dt
		ground_y := level_ground_y_for_level(level_id)
		previous_bottom := previous_y+config.collision_height/2
		current_bottom := enemy.position.y+config.collision_height/2
		room_index := -1
		floor_y := ground_y
		if game.level_run.in_optional_room {
			floor_y = ground_y
		} else {
			room_index = lower_room_index_at_x(level_id, enemy.position.x)
			if room_index >= 0 {
				floor_y = LOWER_PASSAGE_FLOOR_Y
			}
		}
		if (game.level_run.in_optional_room || room_index >= 0 || level_has_ground_at(level_id, enemy.position.x)) &&
		   previous_bottom <= ground_y &&
		   current_bottom >= floor_y {
			enemy.position.y = floor_y-config.collision_height/2
			enemy.support_y = floor_y
			enemy.velocity_y = 0
			enemy.grounded = true
			return
		}
		if room_index >= 0 &&
		   previous_bottom <= LOWER_PASSAGE_FLOOR_Y &&
		   current_bottom >= LOWER_PASSAGE_FLOOR_Y {
			enemy.position.y = LOWER_PASSAGE_FLOOR_Y-config.collision_height/2
			enemy.support_y = LOWER_PASSAGE_FLOOR_Y
			enemy.velocity_y = 0
			enemy.grounded = true
			return
		}
		if enemy.velocity_y < 0 {
			enemy.grounded = false
			return
		}
		start := level_platform_start(level_id)
		for i in 0..<level_platform_count(level_id) {
			platform := LEVEL_PLATFORMS[start+i]
			overlaps := enemy.position.x + config.collision_width / 2 > platform.bounds.x &&
			            enemy.position.x - config.collision_width / 2 < platform.bounds.x + platform.bounds.width
			if overlaps && previous_bottom <= platform.bounds.y && current_bottom >= platform.bounds.y {
				enemy.position.y = platform.bounds.y - config.collision_height / 2
				enemy.support_y = platform.bounds.y
				enemy.velocity_y = 0
				enemy.grounded = true
				return
			}
		}
		if enemy.position.y > LOWER_PASSAGE_FLOOR_Y+config.collision_height {
			enemy.position.x = enemy.home_x
			enemy.position.y = enemy.support_y-config.collision_height/2
			enemy.velocity_y = 0
			enemy.grounded = true
			return
		}
		if enemy.position.y > f32(WINDOW_HEIGHT+140) {
			enemy.position.x = enemy.home_x
			enemy.position.y = enemy.support_y-config.collision_height/2
			enemy.velocity_y = 0
			enemy.grounded = true
			return
		}
		enemy.grounded = false
	}

	if game.screen != .LEVEL {
		return
	}
	update_enemy_projectiles(game, dt)
}

spawn_enemy_projectile :: proc(game: ^Game_State, enemy_index: int, bomb: bool) -> bool {
	run := &game.level_run
	enemy_config := game.creature_catalog[int(run.enemies[enemy_index].type_id)]
	if enemy_config.projectile_path == "" {
		return false
	}
	for i in 0..<MAX_ENEMY_PROJECTILES {
		if run.projectiles[i].active {
			continue
		}
		enemy := run.enemies[enemy_index]
		config := game.creature_catalog[int(enemy.type_id)]
		delta := game.player.position - enemy.position
		distance := math.sqrt(delta.x * delta.x + delta.y * delta.y)
		if distance < 1 {
			distance = 1
		}
		velocity := rl.Vector2{delta.x / distance * config.projectile_speed, delta.y / distance * config.projectile_speed}
		gravity := f32(0)
		damage := config.projectile_damage
		if bomb {
			velocity = {sign_f32(delta.x) * config.projectile_speed, -250}
			gravity = 560
		}
		run.projectiles[i] = Enemy_Projectile{
			type_id = enemy.type_id,
			position = enemy.position,
			velocity = velocity,
			gravity = gravity,
			damage = damage,
			source_enemy = enemy_index,
			active = true,
		}
		run.projectile_count += 1
		enemy_ref := &run.enemies[enemy_index]
		enemy_ref.attack_animation = 0.55
		return true
	}
	return false
}

update_enemy_projectiles :: proc(game: ^Game_State, dt: f32) {
	run := &game.level_run
	for i in 0..<MAX_ENEMY_PROJECTILES {
		projectile := &run.projectiles[i]
		if !projectile.active {
			continue
		}
		config := game.creature_catalog[int(projectile.type_id)]
		if projectile.homing {
			delta := game.player.position-projectile.position
			distance := max_f32(1, math.sqrt(delta.x*delta.x+delta.y*delta.y))
			projectile.velocity = {delta.x/distance*150, delta.y/distance*150}
		}
		projectile.position.x += projectile.velocity.x * dt
		projectile.position.y += projectile.velocity.y * dt
		projectile.velocity.y += projectile.gravity * dt
		projectile.age += dt
		if projectile.age >= 6 ||
		   projectile.position.x < 0 ||
		   projectile.position.x > play_area_width(game) ||
		   projectile.position.y > LOWER_PASSAGE_FLOOR_Y+80 {
			projectile.active = false
			run.projectile_count -= 1
			continue
		}

		hit_radius_x := f32(config.projectile_frame_width)/2
		hit_radius_y := f32(config.projectile_frame_height)/2
		if projectile.homing {
			hit_radius_x = 18
			hit_radius_y = 18
		} else if projectile.type_id == .EVIL_WIZARD || projectile.type_id == .EVIL_WIZARD_2 {
			hit_radius_x = 20
			hit_radius_y = 20
		}
		if abs_f32(projectile.position.x-game.player.position.x) < hit_radius_x+game.player.radius &&
		   abs_f32(projectile.position.y-game.player.position.y) < hit_radius_y+game.player.radius {
			if projectile.type_id == .EVIL_WIZARD || projectile.type_id == .EVIL_WIZARD_2 {
				play_game_sound(game, .FIRE_EXPLOSION)
			}
			apply_player_hit(game, projectile.source_enemy, projectile.damage, sign_f32(projectile.velocity.x), game.player.config.hit_knockback)
			projectile.active = false
			run.projectile_count -= 1
		}
	}
}

render_enemies :: proc(game: ^Game_State) {
	run := game.level_run
	for i in 0..<run.enemy_count {
		enemy := run.enemies[i]
		config := game.creature_catalog[int(enemy.type_id)]
		death_duration := enemy_death_fade_duration(config)
		if !enemy_should_render(enemy, death_duration) {
			continue
		}
		if !enemy.alive {
			render_enemy_death_effect(enemy, death_duration)
		}
		state := enemy.animation_state
		if !enemy.alive {
			state = .DEATH
		}
		clip := creature_animation_clip(config, state)
		texture := game.assets.creatures[int(enemy.type_id)].animations[int(state)]
		frame_index := int(enemy.animation_time*clip.fps)
		if state == .IDLE || state == .MOVE {
			frame_index %= clip.frame_count
		} else {
			frame_index = min_int(frame_index, clip.frame_count-1)
		}
		source_width := f32(clip.frame_width)
		source_x := f32(frame_index)*source_width
		source_y := f32(clip.frame_row*clip.frame_height)
		if clip.vertical {
			source_x = 0
			source_y = f32((clip.frame_row+frame_index)*clip.frame_height)
		}
		if enemy_sprite_should_flip(enemy.facing_left, config.sprite_facing_reversed) {
			source_x += source_width
			source_width = -source_width
		}
		tint := rl.WHITE
		if enemy.hurt_time > 0 && enemy.boss_invulnerable <= 0 {
			tint = rl.Color{255, 88, 88, 255}
		} else if !enemy.alive {
			alpha := u8(clamp_f32(255 * (1 - enemy.death_time / death_duration), 0, 255))
			tint = rl.Color{190, 190, 190, alpha}
		}
		rl.DrawTexturePro(
			texture,
			rl.Rectangle{source_x, source_y, source_width, f32(clip.frame_height)},
			rl.Rectangle{
				enemy.position.x-config.render_width/2,
				enemy.position.y-config.render_height/2+config.render_y_offset,
				config.render_width,
				config.render_height,
			},
			rl.Vector2{0, 0},
			0,
			tint,
		)
		if enemy.alive && enemy.boss_action == .SPELL {
			rl.DrawCircleLines(
				i32(enemy.boss_target.x),
				i32(enemy.boss_target.y),
				42+math.sin(enemy.boss_action_time*8)*5,
				rl.Color{196, 75, 235, 230},
			)
			rl.DrawCircleLines(i32(enemy.boss_target.x), i32(enemy.boss_target.y), 27, rl.Color{240, 158, 255, 220})
		} else if enemy.alive && enemy.boss_action == .CTHULHU_WAVE {
			radius := 18+enemy.boss_action_time*110
			rl.DrawCircleLines(i32(enemy.boss_target.x), i32(enemy.boss_target.y), radius, rl.Color{97, 236, 153, 235})
			rl.DrawCircleLines(i32(enemy.boss_target.x), i32(enemy.boss_target.y), radius*0.72, rl.Color{161, 255, 198, 180})
		} else if enemy.alive && enemy.boss_action == .LASER_CHARGE {
			laser_clip := config.laser_charge_clip
			laser_texture := game.assets.creatures[int(enemy.type_id)].laser_charge
			if laser_clip.frame_count > 0 && rl.IsTextureValid(laser_texture) {
				frame := min_int(int(enemy.boss_action_time*laser_clip.fps), laser_clip.frame_count-1)
				source := rl.Rectangle{
					f32(frame*laser_clip.frame_width),
					f32(laser_clip.frame_row*laser_clip.frame_height),
					f32(laser_clip.frame_width),
					f32(laser_clip.frame_height),
				}
				if laser_clip.vertical {
					source.x = 0
					source.y = f32((laser_clip.frame_row+frame)*laser_clip.frame_height)
				}
				x_offset := f32(44)
				if enemy.facing_left {
					x_offset = -x_offset
				}
				rl.DrawTexturePro(
					laser_texture,
					source,
					rl.Rectangle{enemy.position.x+x_offset-45, enemy.position.y-70, 90, 60},
					rl.Vector2{0, 0},
					0,
					rl.WHITE,
				)
			}
		} else if enemy.alive && enemy.boss_action == .LASER_FIRE {
			laser_clip := config.laser_clip
			laser_texture := game.assets.creatures[int(enemy.type_id)].laser
			if laser_clip.frame_count > 0 && rl.IsTextureValid(laser_texture) {
				frame := min_int(int(enemy.boss_action_time*laser_clip.fps), laser_clip.frame_count-1)
				source_width := f32(laser_clip.frame_width)
				source_x := f32(frame*laser_clip.frame_width)
				source_y := f32(laser_clip.frame_row*laser_clip.frame_height)
				if laser_clip.vertical {
					source_x = 0
					source_y = f32((laser_clip.frame_row+frame)*laser_clip.frame_height)
				}
				dest_x := enemy.position.x
				beam_left := enemy.boss_target.x < enemy.position.x
				if beam_left {
					source_x += source_width
					source_width = -source_width
					dest_x -= 760
				}
				rl.DrawTexturePro(
					laser_texture,
					rl.Rectangle{
						source_x,
						source_y,
						source_width,
						f32(laser_clip.frame_height),
					},
					rl.Rectangle{dest_x, enemy.position.y-42, 760, 84},
					rl.Vector2{0, 0},
					0,
					rl.WHITE,
				)
			}
		}
		if enemy.alive && enemy.type_id == .MECHA_GOLEM && enemy.boss_arm_missing {
			arm_side := f32(1)
			if enemy.facing_left {
				arm_side = -1
			}
			stump := rl.Vector2{
				enemy.position.x+arm_side*config.render_width*0.28,
				enemy.position.y-8,
			}
			rl.DrawCircleV(stump, 13, rl.Color{45, 43, 48, 245})
			rl.DrawCircleLines(i32(stump.x), i32(stump.y), 14, rl.Color{149, 133, 116, 255})
		}
	}

	for i in 0..<MAX_ENEMY_PROJECTILES {
		projectile := run.projectiles[i]
		if !projectile.active {
			continue
		}
		config := game.creature_catalog[int(projectile.type_id)]
		if projectile.type_id == .EVIL_WIZARD || projectile.type_id == .EVIL_WIZARD_2 {
			dark := projectile.type_id == .EVIL_WIZARD_2
			pulse := 1+math.sin(projectile.age*22)*0.12
			outer := rl.Color{255, 91, 28, 125}
			middle := rl.Color{255, 151, 44, 245}
			core := rl.Color{255, 238, 151, 255}
			if dark {
				outer = rl.Color{103, 44, 193, 145}
				middle = rl.Color{172, 87, 255, 245}
				core = rl.Color{236, 203, 255, 255}
			}
			rl.DrawCircleV(projectile.position, 17*pulse, outer)
			rl.DrawCircleV(projectile.position, 10*pulse, middle)
			rl.DrawCircleV(projectile.position, 5*pulse, core)
		} else if projectile.homing {
			clip := creature_animation_clip(config, .MOVE)
			texture := game.assets.creatures[int(projectile.type_id)].animations[int(Creature_Animation_State.MOVE)]
			frame := int(projectile.age*clip.fps)%clip.frame_count
			source_width := f32(clip.frame_width)
			source_x := f32(frame)*source_width
			if projectile.velocity.x > 0 {
				source_x += source_width
				source_width = -source_width
			}
			rl.DrawTexturePro(
				texture,
				rl.Rectangle{source_x, f32(clip.frame_row*clip.frame_height), source_width, f32(clip.frame_height)},
				rl.Rectangle{projectile.position.x-32, projectile.position.y-27, 64, 54},
				rl.Vector2{0, 0},
				0,
				rl.Color{225, 205, 255, 255},
			)
		} else if config.projectile_frame_count > 0 {
			texture := game.assets.creatures[int(projectile.type_id)].projectile
			frame_index := int(projectile.age/0.08)%config.projectile_frame_count
			source_width := f32(config.projectile_frame_width)
			source_x := f32(frame_index)*source_width
			if projectile.velocity.x > 0 {
				source_x += source_width
				source_width = -source_width
			}
			scale := f32(1.4)
			rl.DrawTexturePro(
				texture,
				rl.Rectangle{source_x, 0, source_width, f32(config.projectile_frame_height)},
				rl.Rectangle{
					projectile.position.x-f32(config.projectile_frame_width)*scale/2,
					projectile.position.y-f32(config.projectile_frame_height)*scale/2,
					f32(config.projectile_frame_width)*scale,
					f32(config.projectile_frame_height)*scale,
				},
				rl.Vector2{0, 0},
				0,
				rl.WHITE,
			)
		}
	}
}

enemy_type_uses_flying_physics :: proc(config: Creature_Config) -> bool {
	return config.behavior == "flying" || config.behavior == "flying_melee"
}

enemy_death_fade_duration :: proc(config: Creature_Config) -> f32 {
	clip := creature_animation_clip(config, .DEATH)
	return max_f32(ENEMY_DEATH_FADE_DURATION, f32(clip.frame_count)/clip.fps)
}

enemy_should_render :: proc(enemy: Enemy, death_duration: f32) -> bool {
	return enemy.alive || enemy.death_time < death_duration
}

render_enemy_death_effect :: proc(enemy: Enemy, death_duration: f32) {
	progress := clamp_f32(enemy.death_time/death_duration, 0, 1)
	alpha := u8(190*(1-progress))
	radius := 10+progress*28
	rl.DrawCircleLines(i32(enemy.position.x), i32(enemy.position.y), radius, rl.Color{255, 218, 147, alpha})
	for particle in 0..<4 {
		angle := f32(particle)*math.PI/2+enemy.death_time*4
		position := rl.Vector2{
			enemy.position.x+math.cos(angle)*radius,
			enemy.position.y+math.sin(angle)*radius,
		}
		rl.DrawCircleV(position, max_f32(1, 4*(1-progress)), rl.Color{255, 240, 197, alpha})
	}
}

max_f32 :: proc(a, b: f32) -> f32 {
	if a > b {
		return a
	}
	return b
}

approach_zero :: proc(value, amount: f32) -> f32 {
	if value > 0 {
		return max_f32(0, value - amount)
	}
	return -max_f32(0, -value - amount)
}

sign_f32 :: proc(value: f32) -> f32 {
	if value < 0 {
		return -1
	}
	if value > 0 {
		return 1
	}
	return 0
}
