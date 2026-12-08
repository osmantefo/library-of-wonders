package main

import "core:fmt"
import "core:strings"
import rl "vendor:raylib"

SOUND_PACK_ROOT :: "assets/audio/Dark_Fantasy_Soulslike_SFX_Pack/Dark_Fantasy_Soulslike_SFX_Pack/"

Game_Sound :: enum int {
	MENU_OPEN,
	UI_CLICK,
	PLAYER_LIGHT_ATTACK,
	PLAYER_HEAVY_ATTACK,
	PLAYER_HURT,
	PLAYER_DEATH,
	PLAYER_ROLL,
	PLAYER_FOOTSTEP,
	PLAYER_HEAL,
	ENEMY_FLESH_HIT,
	ENEMY_ARMOR_HIT,
	ENEMY_MELEE,
	ENEMY_BITE,
	ENEMY_HEAVY_ATTACK,
	ENEMY_DEATH,
	BOSS_DEATH,
	FIRE_CAST,
	DARK_CAST,
	FIRE_EXPLOSION,
	BOSS_ROAR,
	BOSS_BREATH,
	PORTAL_ACTIVATE,
	BOOKMARK_REACHED,
	PICKUP,
	ENEMY_BEAST_DEATH,
	ENEMY_HEAVY_DEATH,
}

GAME_SOUND_COUNT :: 26
GAME_SOUND_PATHS :: [GAME_SOUND_COUNT]string{
	SOUND_PACK_ROOT + "Interface/open_menu_03.wav",
	SOUND_PACK_ROOT + "Interface/click_01.wav",
	SOUND_PACK_ROOT + "Player/ashen_knight_light_attack_01.wav",
	SOUND_PACK_ROOT + "Player/ashen_knight_heavy_attack_02.wav",
	SOUND_PACK_ROOT + "Player/ashen_knight_hurt_01.wav",
	SOUND_PACK_ROOT + "Interface/you_died_03.wav",
	SOUND_PACK_ROOT + "Player/ashen_knight_dodge_roll_01.wav",
	SOUND_PACK_ROOT + "Player/ashen_knight_footsteps_loop_01.wav",
	SOUND_PACK_ROOT + "Sorcery/healing_miracle_cast_01.wav",
	SOUND_PACK_ROOT + "Weapons/longsword_hit_flesh_01.wav",
	SOUND_PACK_ROOT + "Weapons/longsword_hit_armor_01.wav",
	SOUND_PACK_ROOT + "Enemies/hollow_soldier_attack_01.wav",
	SOUND_PACK_ROOT + "Enemies/plague_hound_bite_01.wav",
	SOUND_PACK_ROOT + "Enemies/giant_knight_slam_01.wav",
	SOUND_PACK_ROOT + "Enemies/hollow_soldier_die_01.wav",
	SOUND_PACK_ROOT + "Interface/enemy_felled_02.wav",
	SOUND_PACK_ROOT + "Sorcery/fire_sorcery_cast_01.wav",
	SOUND_PACK_ROOT + "Sorcery/dark_sorcery_cast_01.wav",
	SOUND_PACK_ROOT + "Sorcery/fire_sorcery_explode_01.wav",
	SOUND_PACK_ROOT + "Enemies/ancient_dragon_roar_01.wav",
	SOUND_PACK_ROOT + "Enemies/ancient_dragon_breathe_fire_01.wav",
	SOUND_PACK_ROOT + "Interface/level_up_02.wav",
	SOUND_PACK_ROOT + "World/fog_gate_pass_03.wav",
	SOUND_PACK_ROOT + "Interface/pick_up_item_01.wav",
	SOUND_PACK_ROOT + "Enemies/plague_hound_die_01.wav",
	SOUND_PACK_ROOT + "Enemies/giant_knight_die_01.wav",
}

Game_Music :: enum int {
	LIBRARY,
	BOOK_1,
	BOOK_2,
	BOOK_3,
	BOOK_4,
	BOOK_5,
	BOOK_6,
	BOSS_BATTLE,
}

GAME_MUSIC_COUNT :: 8
GAME_BOOK_MUSIC_PATHS :: [GAME_MUSIC_COUNT-1]string{
	SOUND_PACK_ROOT + "Music/lament_loop_01.wav",
	SOUND_PACK_ROOT + "Music/bonfire_rest_loop_02.wav",
	SOUND_PACK_ROOT + "Music/main_theme_loop_02.wav",
	SOUND_PACK_ROOT + "Music/main_theme_loop_03.wav",
	SOUND_PACK_ROOT + "Music/boss_battle_loop_03.wav",
	SOUND_PACK_ROOT + "Music/boss_battle_loop_02.wav",
	SOUND_PACK_ROOT + "Music/boss_battle_loop_01.wav",
}

load_game_audio :: proc(assets: ^Game_Assets) {
	sound_paths := GAME_SOUND_PATHS
	for i in 0..<GAME_SOUND_COUNT {
		path := sound_paths[i]
		assets.sounds[i] = rl.LoadSound(strings.clone_to_cstring(path, context.temp_allocator))
		if !rl.IsSoundValid(assets.sounds[i]) {
			fmt.panicf("Could not load sound effect: %s", path)
		}
		rl.SetSoundVolume(assets.sounds[i], 0.72)
	}

	library_path := GAME_MUSIC_PATH
	assets.music_tracks[int(Game_Music.LIBRARY)] = rl.LoadMusicStream(strings.clone_to_cstring(library_path, context.temp_allocator))
	if !rl.IsMusicValid(assets.music_tracks[int(Game_Music.LIBRARY)]) {
		fmt.panicf("Could not load library music: %s", library_path)
	}
	rl.SetMusicVolume(assets.music_tracks[int(Game_Music.LIBRARY)], 0.5)
	assets.music_tracks[int(Game_Music.LIBRARY)].looping = true

	book_music_paths := GAME_BOOK_MUSIC_PATHS
	for i in 0..<len(book_music_paths) {
		path := book_music_paths[i]
		track := int(Game_Music.BOOK_1)+i
		assets.music_tracks[track] = rl.LoadMusicStream(strings.clone_to_cstring(path, context.temp_allocator))
		if !rl.IsMusicValid(assets.music_tracks[track]) {
			fmt.panicf("Could not load game music: %s", path)
		}
		rl.SetMusicVolume(assets.music_tracks[track], 0.5)
		assets.music_tracks[track].looping = true
	}
	assets.current_music_track = -1
	set_game_music(assets, .LIBRARY)
}

unload_game_audio :: proc(assets: Game_Assets) {
	for sound in assets.sounds {
		if rl.IsSoundValid(sound) {
			rl.UnloadSound(sound)
		}
	}
	for music in assets.music_tracks {
		if rl.IsMusicValid(music) {
			rl.UnloadMusicStream(music)
		}
	}
}

set_game_music :: proc(assets: ^Game_Assets, track: Game_Music) {
	track_index := int(track)
	if assets.current_music_track == track_index {
		return
	}
	if assets.current_music_track >= 0 && assets.current_music_track < GAME_MUSIC_COUNT {
		rl.StopMusicStream(assets.music_tracks[assets.current_music_track])
	}
	assets.current_music_track = track_index
	rl.PlayMusicStream(assets.music_tracks[track_index])
}

play_game_sound :: proc(game: ^Game_State, sound: Game_Sound) {
	index := int(sound)
	if index < 0 || index >= GAME_SOUND_COUNT {
		return
	}
	if rl.IsSoundValid(game.assets.sounds[index]) {
		rl.PlaySound(game.assets.sounds[index])
	}
}

update_game_audio :: proc(game: ^Game_State) {
	track := game_music_for_state(game^)
	set_game_music(&game.assets, track)
	rl.UpdateMusicStream(game.assets.music_tracks[int(track)])
}

game_music_for_state :: proc(game: Game_State) -> Game_Music {
	track := Game_Music.LIBRARY
	if game.active_level >= 0 && game.active_level < BOOK_COUNT &&
	   (game.screen == .LEVEL || game.screen == .PAUSED || game.screen == .LEVEL_RESULTS) {
		track = Game_Music(int(Game_Music.BOOK_1)+game.active_level)
		if game.level_run.in_optional_room && !game.level_run.optional_room_cleared {
			for i in 0..<game.level_run.enemy_count {
				enemy := game.level_run.enemies[i]
				if enemy.alive && game.creature_catalog[int(enemy.type_id)].is_boss {
					track = .BOSS_BATTLE
					break
				}
			}
		}
	}
	return track
}

update_player_footstep_audio :: proc(game: ^Game_State, on_foot: bool) {
	player := &game.player
	sound := game.assets.sounds[int(Game_Sound.PLAYER_FOOTSTEP)]
	if !on_foot || !player.is_moving || player.is_attacking ||
	   player.action != .NONE || player.hurt_time > 0 {
		if rl.IsSoundValid(sound) && rl.IsSoundPlaying(sound) {
			rl.StopSound(sound)
		}
		return
	}
	if rl.IsSoundValid(sound) && !rl.IsSoundPlaying(sound) {
		rl.PlaySound(sound)
	}
}

enemy_attack_sound :: proc(type_id: Creature_Type) -> Game_Sound {
	#partial switch type_id {
	case .SKULLWOLF, .RAT, .BAT:
		return .ENEMY_BITE
	case .BLUE_GOLEM, .ORANGE_GOLEM:
		return .ENEMY_HEAVY_ATTACK
	case .NECROMANCER:
		return .DARK_CAST
	}
	return .ENEMY_MELEE
}

enemy_death_sound :: proc(type_id: Creature_Type) -> Game_Sound {
	#partial switch type_id {
	case .SKULLWOLF, .RAT, .BAT:
		return .ENEMY_BEAST_DEATH
	case .BLUE_GOLEM, .ORANGE_GOLEM:
		return .ENEMY_HEAVY_DEATH
	}
	return .ENEMY_DEATH
}

boss_action_sound :: proc(type_id: Creature_Type, action: Boss_Action) -> Game_Sound {
	#partial switch type_id {
	case .EVIL_WIZARD:
		if action == .WIZARD_FIREBALL {
			return .FIRE_CAST
		}
	case .EVIL_WIZARD_2:
		if action == .WIZARD_FIREBALL {
			return .DARK_CAST
		}
	case .BRINGER_OF_DEATH:
		if action == .CAST {
			return .DARK_CAST
		}
		if action == .STRONG_ATTACK {
			return .ENEMY_HEAVY_ATTACK
		}
	case .UNDEAD_EXECUTIONER:
		if action == .SUMMON || action == .TELEPORT {
			return .DARK_CAST
		}
	case .CTHULHU:
		if action == .CTHULHU_WAVE {
			return .BOSS_BREATH
		}
		if action == .STRONG_ATTACK || action == .PHASE_SHIFT {
			return .BOSS_ROAR
		}
	case .MECHA_GOLEM:
		if action == .LASER_CHARGE || action == .PHASE_SHIFT {
			return .BOSS_ROAR
		}
		if action == .ARM_THROW || action == .MELEE || action == .LASER_FIRE {
			return .ENEMY_HEAVY_ATTACK
		}
	case .FROST_GUARDIAN:
		return .ENEMY_HEAVY_ATTACK
	}
	return .ENEMY_MELEE
}

enemy_sprite_should_flip :: proc(facing_left, sprite_facing_reversed: bool) -> bool {
	return (!facing_left) != sprite_facing_reversed
}
