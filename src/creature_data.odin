package main

import "core:encoding/json"
import "core:fmt"
import "core:os"

CREATURE_COUNT :: 19

Creature_Animation_State :: enum {
	IDLE,
	MOVE,
	ATTACK,
	STRONG_ATTACK,
	HURT,
	DEATH,
	SPECIAL,
}
CREATURE_ANIMATION_STATE_COUNT :: 7

Creature_Type :: enum int {
	FLYING_EYE,
	GOBLIN,
	MUSHROOM,
	SKELETON,
	HOBGOBLIN,
	BLUE_GOLEM,
	ORANGE_GOLEM,
	SKULLWOLF,
	NECROMANCER,
	NIGHTBORNE,
	RAT,
	BAT,
	EVIL_WIZARD,
	EVIL_WIZARD_2,
	FROST_GUARDIAN,
	MECHA_GOLEM,
	BRINGER_OF_DEATH,
	CTHULHU,
	UNDEAD_EXECUTIONER,
}

CREATURE_CONFIG_PATHS :: [CREATURE_COUNT]string{
	"data/enemies/flying_eye.json",
	"data/enemies/goblin.json",
	"data/enemies/mushroom.json",
	"data/enemies/skeleton.json",
	"data/enemies/hobgoblin.json",
	"data/enemies/blue_golem.json",
	"data/enemies/orange_golem.json",
	"data/enemies/skullwolf.json",
	"data/enemies/necromancer.json",
	"data/enemies/nightborne.json",
	"data/enemies/rat.json",
	"data/enemies/bat.json",
	"data/enemies/evil_wizard.json",
	"data/enemies/evil_wizard_2.json",
	"data/enemies/frost_guardian.json",
	"data/enemies/mecha_golem.json",
	"data/enemies/bringer_of_death.json",
	"data/enemies/cthulhu.json",
	"data/enemies/undead_executioner.json",
}

Creature_Animation_Clip :: struct {
	sprite_path:  string,
	frame_width:  int,
	frame_height: int,
	frame_count: int,
	frame_row:    int,
	vertical:     bool,
	fps:          f32,
}

Creature_Config :: struct {
	name:                   string,
	sprite_path:            string,
	projectile_path:        string,
	behavior:               string,
	move_clip:              Creature_Animation_Clip,
	attack_clip:            Creature_Animation_Clip,
	strong_attack_clip:     Creature_Animation_Clip,
	hurt_clip:              Creature_Animation_Clip,
	death_clip:             Creature_Animation_Clip,
	special_clip:           Creature_Animation_Clip,
	laser_charge_clip:      Creature_Animation_Clip,
	laser_clip:             Creature_Animation_Clip,
	frame_width:            int,
	frame_height:           int,
	frame_count:            int,
	frame_row:              int,
	frame_vertical:          bool,
	background_color_key:   [3]u8,
	sprite_facing_reversed:  bool,
	render_width:           f32,
	render_height:          f32,
	render_y_offset:        f32,
	animation_fps:          f32,
	projectile_frame_width: int,
	projectile_frame_height: int,
	projectile_frame_count: int,
	hits_to_kill:            int,
	move_speed:             f32,
	collision_width:        f32,
	collision_height:       f32,
	hover_height:           f32,
	attack_range:           f32,
	aggro_range:            f32,
	attack_damage:          int,
	projectile_damage:      int,
	projectile_speed:       f32,
	patrol_range:           f32,
	orbit_radius:           f32,
	is_boss:                bool,
}

load_creature_catalog :: proc() -> [CREATURE_COUNT]Creature_Config {
	catalog: [CREATURE_COUNT]Creature_Config
	paths := CREATURE_CONFIG_PATHS
	for i in 0..<CREATURE_COUNT {
		path := paths[i]
		data, read_err := os.read_entire_file(path, context.temp_allocator)
		if read_err != nil {
			fmt.panicf("Could not read creature configuration %q: %v", path, read_err)
		}
		if unmarshal_err := json.unmarshal(data, &catalog[i], allocator=context.allocator); unmarshal_err != nil {
			fmt.panicf("Could not parse creature configuration %q: %v", path, unmarshal_err)
		}
		config := catalog[i]
		if config.name == "" ||
		   config.sprite_path == "" ||
		   config.behavior == "" ||
		   config.frame_width <= 0 ||
		   config.frame_height <= 0 ||
		   config.frame_count <= 0 ||
		   config.frame_row < 0 ||
		   config.render_width <= 0 ||
		   config.render_height <= 0 ||
		   config.animation_fps <= 0 ||
		   config.hits_to_kill <= 0 ||
		   config.move_speed < 0 ||
		   config.collision_width <= 0 ||
		   config.collision_height <= 0 ||
		   config.hover_height < 0 ||
		   config.attack_range <= 0 ||
		   config.aggro_range <= 0 ||
		   config.attack_damage <= 0 ||
		   config.patrol_range < 0 ||
		   config.orbit_radius < 0 {
			fmt.panicf("Creature configuration %q contains invalid values", path)
		}
		if config.projectile_path != "" &&
		   (config.projectile_frame_width <= 0 ||
		    config.projectile_frame_height <= 0 ||
		    config.projectile_frame_count <= 0 ||
		    config.projectile_speed <= 0 ||
		    config.projectile_damage <= 0) {
			fmt.panicf("Creature configuration %q has an invalid projectile layout", path)
		}
		clips := [8]Creature_Animation_Clip{
			config.move_clip,
			config.attack_clip,
			config.strong_attack_clip,
			config.hurt_clip,
			config.death_clip,
			config.special_clip,
			config.laser_charge_clip,
			config.laser_clip,
		}
		for clip in clips {
			if clip.frame_count != 0 &&
			   (clip.frame_width <= 0 ||
			    clip.frame_height <= 0 ||
			    clip.frame_count <= 0 ||
			    clip.frame_row < 0 ||
			    clip.fps <= 0) {
				fmt.panicf("Creature configuration %q has an invalid animation clip", path)
			}
		}
	}
	return catalog
}

delete_creature_catalog :: proc(catalog: ^[CREATURE_COUNT]Creature_Config) {
	for i in 0..<CREATURE_COUNT {
		delete(catalog[i].name)
		delete(catalog[i].sprite_path)
		delete(catalog[i].projectile_path)
		delete(catalog[i].behavior)
		delete(catalog[i].move_clip.sprite_path)
		delete(catalog[i].attack_clip.sprite_path)
		delete(catalog[i].strong_attack_clip.sprite_path)
		delete(catalog[i].hurt_clip.sprite_path)
		delete(catalog[i].death_clip.sprite_path)
		delete(catalog[i].special_clip.sprite_path)
		delete(catalog[i].laser_charge_clip.sprite_path)
		delete(catalog[i].laser_clip.sprite_path)
	}
}

creature_animation_clip :: proc(config: Creature_Config, state: Creature_Animation_State) -> Creature_Animation_Clip {
	clip := Creature_Animation_Clip{
		sprite_path = config.sprite_path,
		frame_width = config.frame_width,
		frame_height = config.frame_height,
		frame_count = config.frame_count,
		frame_row = config.frame_row,
		vertical = config.frame_vertical,
		fps = config.animation_fps,
	}
	switch state {
	case .IDLE:
		return clip
	case .MOVE:
		if config.move_clip.frame_count > 0 { clip = config.move_clip }
	case .ATTACK:
		if config.attack_clip.frame_count > 0 { clip = config.attack_clip }
	case .STRONG_ATTACK:
		if config.strong_attack_clip.frame_count > 0 {
			clip = config.strong_attack_clip
		} else if config.attack_clip.frame_count > 0 {
			clip = config.attack_clip
		}
	case .HURT:
		if config.hurt_clip.frame_count > 0 { clip = config.hurt_clip }
	case .DEATH:
		if config.death_clip.frame_count > 0 { clip = config.death_clip }
	case .SPECIAL:
		if config.special_clip.frame_count > 0 { clip = config.special_clip }
	}
	if clip.sprite_path == "" {
		clip.sprite_path = config.sprite_path
	}
	return clip
}

Enemy_Spawn_Config :: struct {
	creature: string,
	x:        f32,
}

Level_Enemy_Roster :: struct {
	enemies: []Enemy_Spawn_Config,
	bosses:  []Enemy_Spawn_Config,
}

Enemy_Roster_Data :: struct {
	levels: [BOOK_COUNT]Level_Enemy_Roster,
}

ENEMY_ROSTER_PATH :: "data/enemy_rosters.json"

load_enemy_rosters :: proc(catalog: [CREATURE_COUNT]Creature_Config) -> Enemy_Roster_Data {
	rosters: Enemy_Roster_Data
	data, read_err := os.read_entire_file(ENEMY_ROSTER_PATH, context.allocator)
	if read_err != nil {
		fmt.panicf("Could not read enemy roster %q: %v", ENEMY_ROSTER_PATH, read_err)
	}
	defer delete(data)
	if unmarshal_err := json.unmarshal(data, &rosters, allocator=context.allocator); unmarshal_err != nil {
		fmt.panicf("Could not parse enemy roster %q: %v", ENEMY_ROSTER_PATH, unmarshal_err)
	}

	for level_id in 0..<BOOK_COUNT {
		roster := rosters.levels[level_id]
		if len(roster.enemies) > MAX_LEVEL_ENEMIES || len(roster.bosses) > MAX_LEVEL_ENEMIES {
			fmt.panicf("Enemy roster for book %d exceeds the active enemy limit", level_id+1)
		}
		if len(roster.bosses) == 0 {
			fmt.panicf("Enemy roster for book %d has no hidden-room boss", level_id+1)
		}
		for spawn in roster.enemies {
			if !enemy_roster_has_creature(spawn.creature, catalog) ||
			   spawn.x <= 0 || spawn.x >= LEVELS[level_id].bounds.width {
				fmt.panicf("Enemy roster for book %d contains an invalid enemy spawn", level_id+1)
			}
		}
		for spawn in roster.bosses {
			type_id, found := creature_type_by_name(spawn.creature, catalog)
			if !found || !catalog[int(type_id)].is_boss || spawn.x <= 0 || spawn.x >= OPTIONAL_ROOM_WIDTH {
				fmt.panicf("Enemy roster for book %d contains an invalid boss spawn", level_id+1)
			}
		}
	}
	return rosters
}

delete_enemy_rosters :: proc(rosters: ^Enemy_Roster_Data) {
	for level_id in 0..<BOOK_COUNT {
		roster := &rosters.levels[level_id]
		for spawn in roster.enemies {
			delete(spawn.creature)
		}
		for spawn in roster.bosses {
			delete(spawn.creature)
		}
		delete(roster.enemies)
		delete(roster.bosses)
	}
}

enemy_roster_has_creature :: proc(name: string, catalog: [CREATURE_COUNT]Creature_Config) -> bool {
	_, found := creature_type_by_name(name, catalog)
	return found
}

creature_type_by_name :: proc(name: string, catalog: [CREATURE_COUNT]Creature_Config) -> (Creature_Type, bool) {
	for i in 0..<CREATURE_COUNT {
		if catalog[i].name == name {
			return Creature_Type(i), true
		}
	}
	return .FLYING_EYE, false
}
