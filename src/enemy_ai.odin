package main

import "core:math"
import rl "vendor:raylib"

boss_scaled_damage :: proc(damage: int) -> int {
	scaled := damage*3/4
	if scaled < 1 {
		return 1
	}
	return scaled
}

enemy_is_in_camera :: proc(camera: ^rl.Camera2D, world_x, margin: f32) -> bool {
	half_width := camera.offset.x / camera.zoom
	return abs_f32(world_x - camera.target.x) <= half_width + margin
}

update_enemy_ai :: proc(game: ^Game_State, enemy_index: int, dt: f32, visible: bool = true) {
	enemy := &game.level_run.enemies[enemy_index]
	config := game.creature_catalog[int(enemy.type_id)]
	delta_x := game.player.position.x - enemy.position.x
	distance_x := abs_f32(delta_x)
	distance_y := abs_f32(game.player.position.y - enemy.position.y)
	enemy.facing_left = delta_x < 0

	if config.is_boss {
		update_boss_ai(game, enemy_index, dt, visible, config, distance_x, distance_y)
		return
	}

	switch config.behavior {
	case "flying":
		if visible {
			update_flying_eye(game, enemy_index, dt, config, distance_x)
		}
	case "flying_melee":
		if visible {
			update_flying_melee(game, enemy_index, dt, config, distance_x, distance_y)
		}
	case "turret":
		if visible {
			update_mushroom(game, enemy_index, config, distance_x, distance_y)
		}
	case "bomber":
		update_goblin(game, enemy_index, dt, config, distance_x, visible)
	case "ranged":
		update_ranged_creature(game, enemy_index, dt, config, distance_x, visible)
	case "melee":
		update_skeleton(game, enemy_index, dt, config, distance_x, visible)
	}
}

update_boss_ai :: proc(
	game: ^Game_State,
	enemy_index: int,
	dt: f32,
	visible: bool,
	config: Creature_Config,
	distance_x, distance_y: f32,
) {
	enemy := &game.level_run.enemies[enemy_index]
	if enemy.boss_action != .NONE {
		enemy.boss_action_time += dt
		switch enemy.boss_action {
		case .MELEE:
			if !enemy.boss_action_hit &&
			   enemy.boss_action_time >= 0.28 &&
			   enemy.boss_action_time <= 0.58 {
				reach := config.attack_range + 18
				if enemy.type_id == .FROST_GUARDIAN {
					reach = config.attack_range
				} else if enemy.type_id == .BRINGER_OF_DEATH {
					reach = 92
				}
				boss_attack_player(game, enemy_index, reach, 68, config.attack_damage)
			}
			if enemy.boss_action_time >= 0.72 {
				cooldown := f32(1.05)
				if enemy.type_id == .FROST_GUARDIAN {
					if f32(enemy.health)/f32(config.hits_to_kill) <= 0.25 {
						cooldown = 0.55
					} else {
						cooldown = 1.65
					}
				} else if enemy.type_id == .BRINGER_OF_DEATH {
					cooldown = 1.8
				}
				finish_boss_action(enemy, cooldown)
			}
		case .STRONG_ATTACK:
			if !enemy.boss_action_hit && enemy.boss_action_time >= 0.42 && enemy.boss_action_time <= 0.72 {
				reach := f32(118)
				if enemy.type_id == .BRINGER_OF_DEATH {
					reach = 190
				}
				boss_attack_player(game, enemy_index, reach, 92, config.attack_damage+8)
			}
			if enemy.boss_action_time >= 0.9 {
				cooldown := f32(1.35)
				if enemy.type_id == .BRINGER_OF_DEATH {
					cooldown = 2.8
				}
				finish_boss_action(enemy, cooldown)
			}
		case .CTHULHU_WAVE:
			if !enemy.boss_action_hit && enemy.boss_action_time >= 0.48 {
				enemy.boss_action_hit = true
				if abs_f32(game.player.position.x-enemy.boss_target.x) <= 100 &&
				   abs_f32(game.player.position.y-enemy.boss_target.y) <= 75 {
					apply_player_hit(game, enemy_index, boss_scaled_damage(config.attack_damage+6), sign_f32(game.player.position.x-enemy.boss_target.x), 300)
				}
			}
			if enemy.boss_action_time >= 0.9 {
				finish_boss_action(enemy, 1.5)
			}
		case .CAST:
			enemy.boss_invulnerable = max_f32(enemy.boss_invulnerable, 0.1)
			if enemy.boss_action_time >= 0.9 {
				enemy.boss_action = .SPELL
				enemy.boss_action_time = 0
				enemy.boss_spell_tick = 0
			}
		case .SPELL:
			enemy.boss_invulnerable = max_f32(enemy.boss_invulnerable, 0.1)
			enemy.boss_spell_tick += dt
			if enemy.boss_spell_tick >= 0.52 {
				enemy.boss_spell_tick = 0
				if abs_f32(game.player.position.x-enemy.boss_target.x) <= 68 &&
				   abs_f32(game.player.position.y-enemy.boss_target.y) <= 72 {
					apply_player_hit(game, enemy_index, boss_scaled_damage(6), sign_f32(game.player.position.x-enemy.boss_target.x), 220)
				}
			}
			if enemy.boss_action_time >= 2.35 {
				enemy.boss_invulnerable = 0
				finish_boss_action(enemy, 2.4)
			}
		case .ARM_THROW:
			if !enemy.boss_action_hit && enemy.boss_action_time >= 0.38 {
				enemy.boss_action_hit = true
				if spawn_enemy_projectile(game, enemy_index, false) {
					for i in 0..<MAX_ENEMY_PROJECTILES {
						projectile := &game.level_run.projectiles[i]
						if projectile.active && projectile.source_enemy == enemy_index {
							projectile.velocity = {sign_f32(enemy.boss_target.x-enemy.position.x)*360, 0}
							projectile.damage = boss_scaled_damage(config.projectile_damage)
							break
						}
					}
				}
			}
			if enemy.boss_action_time >= 0.85 {
				finish_boss_action(enemy, enemy.boss_phase_two ? 1.25 : 2.0)
			}
		case .WIZARD_FIREBALL:
			if !enemy.boss_action_hit && enemy.boss_action_time >= 0.34 {
				enemy.boss_action_hit = true
				spawn_wizard_fireball(game, enemy_index)
			}
			if enemy.boss_action_time >= 0.82 {
				finish_boss_action(enemy, 0.35)
			}
		case .LASER_CHARGE:
			if enemy.boss_action_time >= 1.05 {
				enemy.boss_action = .LASER_FIRE
				enemy.boss_action_time = 0
				enemy.boss_action_hit = false
			}
		case .LASER_FIRE:
			if !enemy.boss_action_hit && enemy.boss_action_time <= 0.12 {
				enemy.boss_action_hit = true
				if sign_f32(game.player.position.x-enemy.position.x) == sign_f32(enemy.boss_target.x-enemy.position.x) &&
				   abs_f32(game.player.position.y-enemy.position.y) <= 72 &&
				   abs_f32(game.player.position.x-enemy.position.x) <= 760 {
					apply_player_hit(game, enemy_index, boss_scaled_damage(32), sign_f32(game.player.position.x-enemy.position.x), 340)
				}
			}
			if enemy.boss_action_time >= 0.25 {
				finish_boss_action(enemy, enemy.boss_phase_two ? 0.9 : 2.8)
			}
		case .PHASE_SHIFT:
			enemy.boss_invulnerable = max_f32(enemy.boss_invulnerable, 0.1)
			phase_duration := f32(1.35)
			if enemy.type_id == .MECHA_GOLEM {
				phase_duration = 3.0
				ground_target := level_ground_y_for_level(game.active_level)-config.collision_height/2
				if enemy.boss_action_time < 1.45 {
					enemy.position.y = move_towards(enemy.position.y, ground_target-155, 150*dt)
				} else {
					enemy.position.y = move_towards(enemy.position.y, ground_target, 170*dt)
				}
			} else {
				enemy.position.y = move_towards(enemy.position.y, game.player.position.y-115, 100*dt)
			}
			if enemy.boss_action_time >= phase_duration {
				enemy.boss_invulnerable = 0
				finish_boss_action(enemy, 0.6)
			}
		case .TELEPORT:
			enemy.boss_invulnerable = max_f32(enemy.boss_invulnerable, 0.1)
			if enemy.boss_action_time >= 0.45 && !enemy.boss_action_complete {
				enemy.boss_action_complete = true
				offset := f32(220)
				if enemy.facing_left {
					offset = -offset
				}
				enemy.position.x = clamp_f32(game.player.position.x+offset, 60, play_area_width(game)-60)
				enemy.support_y = level_ground_y_for_level(game.active_level)
				enemy.position.y = enemy.support_y-config.collision_height/2
				enemy.velocity_y = 0
				enemy.grounded = true
			}
			if enemy.boss_action_time >= 0.85 {
				enemy.boss_invulnerable = 0
				finish_boss_action(enemy, 2.8)
			}
		case .SUMMON:
			if enemy.boss_action_time >= 0.45 && !enemy.boss_action_complete {
				enemy.boss_action_complete = true
				spawn_executioner_familiar(game, enemy_index)
			}
			if enemy.boss_action_time >= 0.9 {
				finish_boss_action(enemy, 2.8)
			}
		case .NONE:
		}
		return
	}

	if enemy.hurt_time > 0 && enemy.type_id == .FROST_GUARDIAN {
		hp_ratio := f32(enemy.health)/f32(config.hits_to_kill)
		if hp_ratio > 0.25 {
			return
		}
	}

	hp_ratio := f32(enemy.health)/f32(config.hits_to_kill)
	if (enemy.type_id == .CTHULHU || enemy.type_id == .MECHA_GOLEM) &&
	   hp_ratio <= 0.5 && !enemy.boss_phase_two {
		enemy.boss_phase_two = true
		enemy.boss_action = .PHASE_SHIFT
		enemy.boss_action_time = 0
		enemy.boss_action_complete = false
		enemy.boss_invulnerable = 1.4
		if enemy.type_id == .MECHA_GOLEM {
			enemy.boss_arm_missing = true
			enemy.boss_invulnerable = 3.0
		}
		return
	}

	if enemy.type_id == .CTHULHU && enemy.boss_phase_two {
		enemy.orbit_phase += dt*1.6
		target_x := game.player.position.x+math.cos(enemy.orbit_phase)*190
		target_y := game.player.position.y-118+math.sin(enemy.orbit_phase*0.8)*55
		enemy.position.x = move_towards(enemy.position.x, target_x, 86*dt)
		enemy.position.y = move_towards(enemy.position.y, target_y, 76*dt)
	}

	if enemy.type_id == .EVIL_WIZARD || enemy.type_id == .EVIL_WIZARD_2 ||
	   enemy.type_id == .FROST_GUARDIAN || enemy.type_id == .MECHA_GOLEM ||
	   enemy.type_id == .UNDEAD_EXECUTIONER || enemy.type_id == .BRINGER_OF_DEATH {
		chase_speed := config.move_speed
		if enemy.type_id == .FROST_GUARDIAN && hp_ratio <= 0.25 {
			chase_speed *= 1.6
		}
		move_direction := sign_f32(game.player.position.x-enemy.position.x)
		should_move := distance_x > config.attack_range*0.72
		if enemy.type_id == .EVIL_WIZARD || enemy.type_id == .EVIL_WIZARD_2 {
			should_move = distance_x > config.attack_range*1.4
			if distance_x < config.attack_range*0.72 {
				move_direction *= -1
				should_move = true
			}
		}
		if should_move && enemy_can_walk_to_x(game, enemy, config,
			enemy.position.x+move_direction*chase_speed*dt) {
			enemy.position.x += move_direction*chase_speed*dt
		}
	}

	if enemy.boss_cooldown > 0 {
		return
	}
	#partial switch enemy.type_id {
	case .EVIL_WIZARD, .EVIL_WIZARD_2:
		if distance_x <= config.attack_range+22 && distance_y <= config.collision_height+game.player.radius {
			begin_boss_action(enemy, .MELEE, 0)
		} else if distance_x <= config.aggro_range && enemy.boss_special_cooldown <= 0 {
			begin_boss_action(enemy, .WIZARD_FIREBALL, 0)
			enemy.boss_special_cooldown = 4.0
		}
	case .FROST_GUARDIAN:
		if distance_x <= config.attack_range+22 {
			begin_boss_action(enemy, .MELEE, 0)
		}
	case .CTHULHU:
		if distance_x <= 160 && distance_y <= 130 {
			begin_boss_action(enemy, .STRONG_ATTACK, 0)
			enemy.boss_attack_variant = 1
		} else if distance_x <= config.attack_range {
			begin_boss_action(enemy, .CTHULHU_WAVE, 0)
			enemy.boss_attack_variant = 2
			enemy.boss_target = game.player.position
		}
	case .BRINGER_OF_DEATH:
		if distance_x <= 130 {
			if enemy.boss_attack_variant == 0 {
				enemy.boss_attack_variant = 1
				begin_boss_action(enemy, .MELEE, 0)
				enemy.boss_cooldown = 1.8
			} else {
				enemy.boss_attack_variant = 0
				begin_boss_action(enemy, .STRONG_ATTACK, 0)
				enemy.boss_cooldown = 2.8
			}
		} else if enemy.boss_special_cooldown <= 0 {
			enemy.boss_action = .CAST
			enemy.boss_action_time = 0
			enemy.boss_target = game.player.position
			enemy.boss_invulnerable = 3.3
			enemy.boss_cooldown = 1
			enemy.boss_special_cooldown = 6.5
		}
	case .MECHA_GOLEM:
		if distance_x <= config.attack_range+30 {
			begin_boss_action(enemy, .MELEE, 0)
			enemy.boss_cooldown = 1.8
		} else if enemy.boss_special_cooldown <= 0 {
			enemy.boss_target = game.player.position
			if enemy.boss_phase_two || distance_x > 360 {
				enemy.boss_action = .LASER_CHARGE
			} else {
				enemy.boss_action = .ARM_THROW
			}
			enemy.boss_action_time = 0
			enemy.boss_action_hit = false
			if hp_ratio <= 0.25 {
				enemy.boss_cooldown = 0.8
				enemy.boss_special_cooldown = 1.55
			} else if enemy.boss_phase_two {
				enemy.boss_cooldown = 1.0
				enemy.boss_special_cooldown = 2.1
			} else if hp_ratio <= 0.75 {
				enemy.boss_cooldown = 1.4
				enemy.boss_special_cooldown = 3.7
			} else {
				enemy.boss_cooldown = 1.6
				enemy.boss_special_cooldown = 5.2
			}
		}
	case .UNDEAD_EXECUTIONER:
		if distance_x <= config.attack_range+20 {
			begin_boss_action(enemy, .MELEE, 0)
			enemy.boss_cooldown = 1.05
		} else if enemy.boss_special_cooldown <= 0 {
			enemy.boss_special_cooldown = 5.2
			if enemy.boss_attack_variant == 0 {
				enemy.boss_attack_variant = 1
				enemy.boss_action = .SUMMON
			} else {
				enemy.boss_attack_variant = 0
				enemy.boss_action = .TELEPORT
			}
			enemy.boss_action_time = 0
			enemy.boss_action_complete = false
		}
	case:
	}
}

spawn_wizard_fireball :: proc(game: ^Game_State, enemy_index: int) {
	for i in 0..<MAX_ENEMY_PROJECTILES {
		if game.level_run.projectiles[i].active {
			continue
		}
		enemy := game.level_run.enemies[enemy_index]
		config := game.creature_catalog[int(enemy.type_id)]
		delta := game.player.position-enemy.position
		distance := max_f32(1, math.sqrt(delta.x*delta.x+delta.y*delta.y))
		speed := config.projectile_speed
		game.level_run.projectiles[i] = Enemy_Projectile{
			type_id = enemy.type_id,
			position = {enemy.position.x, enemy.position.y-20},
			velocity = {delta.x/distance*speed, delta.y/distance*speed},
			damage = boss_scaled_damage(config.projectile_damage),
			source_enemy = enemy_index,
			active = true,
		}
		game.level_run.projectile_count += 1
		return
	}
}

begin_boss_action :: proc(enemy: ^Enemy, action: Boss_Action, cooldown: f32) {
	enemy.boss_action = action
	enemy.boss_action_time = 0
	enemy.boss_action_hit = false
	enemy.boss_action_complete = false
	enemy.boss_cooldown = cooldown
}

finish_boss_action :: proc(enemy: ^Enemy, cooldown: f32) {
	enemy.boss_action = .NONE
	enemy.boss_action_time = 0
	enemy.boss_action_hit = false
	enemy.boss_action_complete = false
	enemy.boss_cooldown = cooldown
}

boss_attack_player :: proc(
	game: ^Game_State,
	enemy_index: int,
	range_x, range_y: f32,
	damage: int,
) {
	enemy := &game.level_run.enemies[enemy_index]
	if enemy.boss_action_hit {
		return
	}
	player := game.player.position
	dx := player.x-enemy.position.x
	in_front := (enemy.facing_left && dx <= 0) || (!enemy.facing_left && dx >= 0)
	if abs_f32(dx) <= range_x &&
	   abs_f32(player.y-enemy.position.y) <= range_y &&
	   in_front {
		enemy.boss_action_hit = true
		apply_player_hit(game, enemy_index, boss_scaled_damage(damage), sign_f32(dx), game.player.config.hit_knockback)
	}
}

spawn_executioner_familiar :: proc(game: ^Game_State, enemy_index: int) {
	for i in 0..<MAX_ENEMY_PROJECTILES {
		if game.level_run.projectiles[i].active {
			continue
		}
		enemy := game.level_run.enemies[enemy_index]
		delta := game.player.position-enemy.position
		distance := max_f32(1, math.sqrt(delta.x*delta.x+delta.y*delta.y))
		game.level_run.projectiles[i] = Enemy_Projectile{
			type_id = .BAT,
			position = enemy.position,
			velocity = {delta.x/distance*135, delta.y/distance*135},
			damage = boss_scaled_damage(12),
			source_enemy = enemy_index,
			active = true,
			homing = true,
		}
		game.level_run.projectile_count += 1
		return
	}
}

update_flying_eye :: proc(game: ^Game_State, enemy_index: int, dt: f32, config: Creature_Config, distance_x: f32) {
	enemy := &game.level_run.enemies[enemy_index]
	distance_y := abs_f32(game.player.position.y - enemy.position.y)

	enemy.orbit_phase += dt * 1.6
	target_x := game.player.position.x + math.cos(enemy.orbit_phase) * config.orbit_radius
	target_y := game.player.position.y - 95 + math.sin(enemy.orbit_phase * 0.8) * 30
	enemy.position.x = move_towards(enemy.position.x, target_x, config.move_speed * 1.8 * dt)
	enemy.position.y = move_towards(enemy.position.y, target_y, config.move_speed * dt)
	enemy.facing_left = game.player.position.x < enemy.position.x

	if distance_x <= config.attack_range && enemy.attack_cooldown <= 0 {
		if spawn_enemy_projectile(game, enemy_index, false) {
			enemy.attack_cooldown = 1.8
			enemy.attack_animation = 0.55
		}
	}
	if distance_x < config.collision_width/2+32 && distance_y < config.collision_height/2+48 {
		enemy_melee_player(game, enemy_index, config.attack_damage, 0.9)
	}
}

update_flying_melee :: proc(game: ^Game_State, enemy_index: int, dt: f32, config: Creature_Config, distance_x, distance_y: f32) {
	enemy := &game.level_run.enemies[enemy_index]
	if distance_x <= config.aggro_range {
		enemy.aggressive = true
	}
	if !enemy.aggressive {
		return
	}
	enemy.orbit_phase += dt*1.4
	target_x := game.player.position.x+sign_f32(enemy.position.x-game.player.position.x)*config.orbit_radius
	target_y := game.player.position.y-48+math.sin(enemy.orbit_phase)*22
	enemy.position.x = move_towards(enemy.position.x, target_x, config.move_speed*dt)
	enemy.position.y = move_towards(enemy.position.y, target_y, config.move_speed*0.8*dt)
	enemy.facing_left = game.player.position.x < enemy.position.x
	if distance_x < config.attack_range && distance_y < config.collision_height+game.player.radius {
		enemy_melee_player(game, enemy_index, config.attack_damage, 1.0)
	}
}

update_mushroom :: proc(game: ^Game_State, enemy_index: int, config: Creature_Config, distance_x, distance_y: f32) {
	enemy := &game.level_run.enemies[enemy_index]
	enemy.position.y = enemy.support_y - config.collision_height/2
	enemy.facing_left = game.player.position.x < enemy.position.x
	in_contact := distance_x < config.collision_width/2+game.player.radius &&
	              distance_y < config.collision_height/2+game.player.radius+20
	if in_contact {
		enemy_melee_player(game, enemy_index, config.attack_damage, 0.72)
		return
	}

	if distance_x <= config.attack_range && enemy.attack_cooldown <= 0 {
		if spawn_enemy_projectile(game, enemy_index, false) {
			enemy.attack_cooldown = 2.0
			enemy.attack_animation = 0.55
		}
	}
}

update_ranged_creature :: proc(game: ^Game_State, enemy_index: int, dt: f32, config: Creature_Config, distance_x: f32, visible: bool) {
	enemy := &game.level_run.enemies[enemy_index]
	if visible && !enemy.aggressive && distance_x <= config.aggro_range {
		enemy.aggressive = true
	}
	if !enemy.aggressive {
		if enemy.patrol_pause > 0 {
			enemy.patrol_pause -= dt
			return
		}
		if move_patrol_enemy(game, enemy, config, enemy.patrol_target, config.move_speed*0.45, dt) {
			enemy.patrol_target = enemy.home_x-(enemy.patrol_target-enemy.home_x)
			enemy.patrol_pause = 0.8
		}
		return
	}
	if !visible {
		return
	}

	delta_x := game.player.position.x-enemy.position.x
	enemy.facing_left = delta_x < 0
	if distance_x < config.attack_range*0.55 {
		target_x := enemy.position.x-sign_f32(delta_x)*config.move_speed*dt
		if enemy_can_walk_to_x(game, enemy, config, target_x) {
			enemy.position.x = target_x
		}
	} else if distance_x > config.attack_range*0.9 {
		target_x := enemy.position.x+sign_f32(delta_x)*config.move_speed*dt
		if enemy_can_walk_to_x(game, enemy, config, target_x) {
			enemy.position.x = target_x
		}
	}
	if distance_x <= config.attack_range && enemy.attack_cooldown <= 0 {
		if spawn_enemy_projectile(game, enemy_index, false) {
			enemy.attack_cooldown = 2.2
			enemy.attack_animation = 0.7
		}
	}
	if distance_x <= config.collision_width/2+game.player.radius+8 {
		enemy_melee_player(game, enemy_index, config.attack_damage, 1.2)
	}
}

update_goblin :: proc(game: ^Game_State, enemy_index: int, dt: f32, config: Creature_Config, distance_x: f32, visible: bool) {
	enemy := &game.level_run.enemies[enemy_index]
	if visible && !enemy.aggressive && distance_x <= config.aggro_range {
		enemy.aggressive = true
	}
	if !enemy.aggressive {
		if enemy.patrol_pause > 0 {
			enemy.patrol_pause -= dt
			return
		}
		if move_patrol_enemy(game, enemy, config, enemy.patrol_target, config.move_speed*0.65, dt) {
			if enemy.patrol_target <= enemy.home_x-config.patrol_range {
				enemy.patrol_target = enemy.home_x + config.patrol_range
			} else {
				enemy.patrol_target = enemy.home_x - config.patrol_range
			}
			enemy.patrol_pause = 0.45
		}
		return
	}
	if !visible {
		return
	}

	delta_x := game.player.position.x - enemy.position.x
	enemy.facing_left = delta_x < 0
	if distance_x > config.attack_range+config.collision_width/2 {
		target_x := enemy.position.x+sign_f32(delta_x)*config.move_speed*dt
		if enemy_can_walk_to_x(game, enemy, config, target_x) {
			enemy.position.x = target_x
		}
	}
	if distance_x > config.attack_range+36 && distance_x < 360 && enemy.attack_cooldown <= 0 {
		if spawn_enemy_projectile(game, enemy_index, true) {
			enemy.attack_cooldown = 2.8
			enemy.attack_animation = 0.7
		}
	}
	enemy_melee_player(game, enemy_index, config.attack_damage, 1.0)
}

update_skeleton :: proc(game: ^Game_State, enemy_index: int, dt: f32, config: Creature_Config, distance_x: f32, visible: bool) {
	enemy := &game.level_run.enemies[enemy_index]
	if enemy.type_id == .NIGHTBORNE {
		update_nightborne(game, enemy_index, dt, config, distance_x, visible)
		return
	}
	if visible && !enemy.aggressive && distance_x <= config.aggro_range {
		enemy.aggressive = true
	}
	if enemy.aggressive {
		if !visible {
			return
		}
		delta_x := game.player.position.x - enemy.position.x
		enemy.facing_left = delta_x < 0
		if distance_x > config.attack_range+config.collision_width/2 {
			target_x := enemy.position.x+sign_f32(delta_x)*config.move_speed*dt
			if enemy_can_walk_to_x(game, enemy, config, target_x) {
				enemy.position.x = target_x
			}
		}
		enemy_melee_player(game, enemy_index, config.attack_damage, 1.15)
		return
	}

	if enemy.patrol_pause > 0 {
		enemy.patrol_pause -= dt
		return
	}

	if move_patrol_enemy(game, enemy, config, enemy.patrol_target, config.move_speed*0.55, dt) {
		enemy.patrol_index = (enemy.patrol_index + 1) % 4
		switch enemy.patrol_index {
		case 0: enemy.patrol_target = enemy.home_x - config.patrol_range
		case 1: enemy.patrol_target = enemy.home_x
		case 2: enemy.patrol_target = enemy.home_x + config.patrol_range
		case 3: enemy.patrol_target = enemy.home_x + config.patrol_range*0.45
		}
		enemy.patrol_pause = 1.35
	}
}

update_nightborne :: proc(game: ^Game_State, enemy_index: int, dt: f32, config: Creature_Config, distance_x: f32, visible: bool) {
	enemy := &game.level_run.enemies[enemy_index]
	if visible && !enemy.aggressive && distance_x <= config.aggro_range {
		enemy.aggressive = true
	}
	if !enemy.aggressive {
		if enemy.patrol_pause > 0 {
			enemy.patrol_pause -= dt
			return
		}
		if move_patrol_enemy(game, enemy, config, enemy.patrol_target, config.move_speed*0.55, dt) {
			enemy.patrol_target = enemy.home_x-(enemy.patrol_target-enemy.home_x)
			enemy.patrol_pause = 0.8
		}
		return
	}
	if !visible {
		return
	}

	delta_x := game.player.position.x-enemy.position.x
	enemy.facing_left = delta_x < 0
	in_attack_range := distance_x <= config.attack_range &&
	                   abs_f32(game.player.position.y-enemy.position.y) <= config.collision_height/2+game.player.radius+22
	if !in_attack_range {
		if enemy.attack_animation <= 0 {
			target_x := enemy.position.x+sign_f32(delta_x)*config.move_speed*dt
			if enemy_can_walk_to_x(game, enemy, config, target_x) {
				enemy.position.x = target_x
			}
		}
		return
	}

	if enemy.attack_animation <= 0 && enemy.melee_cooldown <= 0 {
		enemy.attack_animation = 0.62
		enemy.melee_cooldown = 1.15
		enemy.melee_attack_hit = false
	}
	if !enemy.melee_attack_hit && enemy.attack_animation > 0 && enemy.attack_animation <= 0.30 {
		enemy.melee_attack_hit = true
		if abs_f32(game.player.position.x-enemy.position.x) <= config.attack_range &&
		   abs_f32(game.player.position.y-enemy.position.y) <= config.collision_height/2+game.player.radius+22 {
			apply_player_hit(
				game,
				enemy_index,
				config.attack_damage,
				sign_f32(game.player.position.x-enemy.position.x),
				game.player.config.hit_knockback,
			)
		}
	}
}

move_patrol_enemy :: proc(game: ^Game_State, enemy: ^Enemy, config: Creature_Config, target_x, speed, dt: f32) -> bool {
	delta_x := target_x - enemy.position.x
	enemy.facing_left = delta_x < 0
	if abs_f32(delta_x) <= speed*dt {
		enemy.position.x = target_x
		return true
	}
	next_x := enemy.position.x+sign_f32(delta_x)*speed*dt
	if !enemy_can_walk_to_x(game, enemy, config, next_x) {
		return true
	}
	enemy.position.x = next_x
	return false
}

enemy_can_walk_to_x :: proc(game: ^Game_State, enemy: ^Enemy, config: Creature_Config, target_x: f32) -> bool {
	start_x := enemy.position.x
	step_count := int(abs_f32(target_x-start_x)/8)+1
	half_width := config.collision_width/2
	for step in 0..<(step_count+1) {
		x := start_x+(target_x-start_x)*f32(step)/f32(step_count)
		if !enemy_walk_support_at(game, enemy, x-half_width) ||
		   !enemy_walk_support_at(game, enemy, x) ||
		   !enemy_walk_support_at(game, enemy, x+half_width) {
			return false
		}
	}
	return true
}

enemy_walk_support_at :: proc(game: ^Game_State, enemy: ^Enemy, x: f32) -> bool {
	if game.level_run.in_optional_room {
		return x >= 0 && x <= play_area_width(game)
	}
	if lower_room_index_at_x(game.active_level, x) >= 0 {
		return enemy.support_y >= LOWER_PASSAGE_FLOOR_Y-1
	}
	if enemy.support_y >= LOWER_PASSAGE_FLOOR_Y-1 {
		return false
	}
	return level_has_ground_at(game.active_level, x)
}

enemy_melee_player :: proc(game: ^Game_State, enemy_index: int, damage: int, cooldown: f32) {
	enemy := &game.level_run.enemies[enemy_index]
	config := game.creature_catalog[int(enemy.type_id)]
	if enemy.melee_cooldown > 0 {
		return
	}
	if abs_f32(game.player.position.x-enemy.position.x) > config.attack_range ||
	   abs_f32(game.player.position.y-enemy.position.y) > config.collision_height/2+game.player.radius+22 {
		return
	}

	enemy.melee_cooldown = cooldown
	enemy.attack_animation = 0.5
	knockback_direction := sign_f32(game.player.position.x-enemy.position.x)
	if knockback_direction == 0 && enemy.facing_left {
		knockback_direction = 1
	} else if knockback_direction == 0 {
		knockback_direction = -1
	}
	apply_player_hit(game, enemy_index, damage, knockback_direction, game.player.config.hit_knockback)
}

move_towards :: proc(value, target, amount: f32) -> f32 {
	delta := target - value
	if abs_f32(delta) <= amount {
		return target
	}
	return value + sign_f32(delta)*amount
}
