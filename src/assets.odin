package main

import "core:fmt"
import "core:strings"
import "core:c"
import rl "vendor:raylib"

MENU_TEXTURE_PATH :: "assets/texture/menu_screen.png"
PLAYER_ANIMATION_COUNT :: 13
Player_Animation :: enum {
	IDLE,
	RUN,
	JUMP,
	ATTACKS,
	AIR_ATTACK,
	CROUCH_ATTACK,
	CROUCH_IDLE,
	DEATH,
	HEALTH,
	HURT,
	PRAY,
	ROLL,
	SLIDE,
}
PLAYER_ANIMATION_PATHS :: [PLAYER_ANIMATION_COUNT]string{
	"assets/texture/player/knight/Idle.png",
	"assets/texture/player/knight/Run.png",
	"assets/texture/player/knight/Jump.png",
	"assets/texture/player/knight/Attacks.png",
	"assets/texture/player/knight/attack_from_air.png",
	"assets/texture/player/knight/crouch_attacks.png",
	"assets/texture/player/knight/crouch_idle.png",
	"assets/texture/player/knight/Death.png",
	"assets/texture/player/knight/Health.png",
	"assets/texture/player/knight/Hurt.png",
	"assets/texture/player/knight/Pray.png",
	"assets/texture/player/knight/Roll.png",
	"assets/texture/player/knight/Slide.png",
}
PLAYER_ANIMATION_COLUMNS :: [PLAYER_ANIMATION_COUNT]int{2, 2, 2, 8, 2, 2, 2, 2, 2, 2, 4, 2, 4}
PLAYER_ANIMATION_ROWS :: [PLAYER_ANIMATION_COUNT]int{4, 4, 4, 5, 4, 4, 4, 2, 4, 2, 3, 2, 3}
UI_FONT_PATH :: "assets/fonts/monogram/monogram/ttf/monogram-extended.ttf"
TITLE_FONT_PATH :: "assets/fonts/monogram/monogram/ttf/monogram-extended-italic.ttf"
GAME_MUSIC_PATH :: "assets/audio/top-down-fantasy-1.ogg"
CORRIDOR_ASSET_ROOT :: "assets/texture/Cold Corridors Files/Cold Corridors Files/Assets/Layers/"
LIBRARIAN_IDLE_PATH :: "assets/texture/enemies/Wizard Pack/Idle.png"
LIBRARIAN_RUN_PATH :: "assets/texture/enemies/Wizard Pack/Run.png"
OBELISK_TEXTURE_PATH :: "assets/texture/items/Obelisk_demo/Obelisk.png"
OBELISK_EFFECTS_TEXTURE_PATH :: "assets/texture/items/Obelisk_demo/Obelisk_effects.png"
TINY_LIBRARY_ASSETS_PATH :: "assets/texture/TinyLibraryAssets.png"
UI_SPRITE_PATH :: "assets/UI/CrimsonFantasyGU_fixed/CrimsonFantasyGUI/GUISprite.png"
UI_INVENTORY_PATH :: "assets/UI/CrimsonFantasyGU_fixed/CrimsonFantasyGUI/Inventory.png"
UI_ANIMATION_COUNT :: 6
UI_Animation :: enum {
	MINIMUM_DAMAGE,
	MEDIUM_DAMAGE,
	CRITICAL_DAMAGE,
	HEALTH_REGENERATION,
	GENERIC_REGENERATION,
	GENERIC_SPARKS,
}
UI_ANIMATION_PATHS :: [UI_ANIMATION_COUNT]string{
	"assets/UI/CrimsonFantasyGU_fixed/CrimsonFantasyGUI/AnimationSheets/MinimumDamage/MinimumDamage-Sheet.png",
	"assets/UI/CrimsonFantasyGU_fixed/CrimsonFantasyGUI/AnimationSheets/MediumDamage/MediumDamage-Sheet.png",
	"assets/UI/CrimsonFantasyGU_fixed/CrimsonFantasyGUI/AnimationSheets/CriticalDamage/CriticalDamage-Sheet.png",
	"assets/UI/CrimsonFantasyGU_fixed/CrimsonFantasyGUI/AnimationSheets/HealthRegeneration/LifeHealing-Sheet.png",
	"assets/UI/CrimsonFantasyGU_fixed/CrimsonFantasyGUI/AnimationSheets/GenericRegeneration/GenericRegeneration-Sheet.png",
	"assets/UI/CrimsonFantasyGU_fixed/CrimsonFantasyGUI/AnimationSheets/GenericSparks/GenericSparks-Sheet.png",
}
UI_ANIMATION_FRAME_HEIGHTS :: [UI_ANIMATION_COUNT]int{16, 16, 16, 16, 32, 32}
UI_ANIMATION_FRAME_COUNTS :: [UI_ANIMATION_COUNT]int{50, 26, 20, 13, 9, 5}
RUINS_ASSET_ROOT :: "assets/texture/ruins/"
CAVE_ASSET_ROOT :: "assets/texture/PixelFantasy_Caves_1.0/"
LOBBY_BACKGROUND_PATH :: "assets/texture/lobby/Haunted Library/Haunted Library/1920X1080/Haunted Library.png"
CAVE_BACKGROUND_COUNT :: 5
CAVE_BACKGROUND_PATHS :: [CAVE_BACKGROUND_COUNT]string{
	CAVE_ASSET_ROOT + "background1.png",
	CAVE_ASSET_ROOT + "background2.png",
	CAVE_ASSET_ROOT + "background3.png",
	CAVE_ASSET_ROOT + "background4a.png",
	CAVE_ASSET_ROOT + "background4b.png",
}

Game_Assets :: struct {
	menu_background: rl.Texture2D,
	player_animations: [PLAYER_ANIMATION_COUNT]rl.Texture2D,
	librarian_idle: rl.Texture2D,
	librarian_run: rl.Texture2D,
	obelisk: rl.Texture2D,
	obelisk_effects: rl.Texture2D,
	tiny_library_assets: rl.Texture2D,
	level_item_config: Level_Item_Config,
	ui_sprite: rl.Texture2D,
	ui_inventory: rl.Texture2D,
	ui_animations: [UI_ANIMATION_COUNT]rl.Texture2D,
	ruins_sample: rl.Texture2D,
	ruins_tiles: rl.Texture2D,
	cave_backgrounds: [CAVE_BACKGROUND_COUNT]rl.Texture2D,
	cave_main_level: rl.Texture2D,
	cave_props1: rl.Texture2D,
	cave_props2: rl.Texture2D,
	desert_ruins: rl.Texture2D,
	corridor_back:   rl.Texture2D,
	corridor_far:    rl.Texture2D,
	corridor_middle: rl.Texture2D,
	corridor_near:   rl.Texture2D,
	corridor_foreground: rl.Texture2D,
	corridor_torch:  rl.Texture2D,
	lobby_background: rl.Texture2D,
	creatures:       [CREATURE_COUNT]Creature_Assets,
	ui_font:         rl.Font,
	title_font:      rl.Font,
	render_target:   rl.RenderTexture2D,
	sounds:           [GAME_SOUND_COUNT]rl.Sound,
	music_tracks:     [GAME_MUSIC_COUNT]rl.Music,
	current_music_track: int,
}

Creature_Assets :: struct {
	animations: [CREATURE_ANIMATION_STATE_COUNT]rl.Texture2D,
	animation_owned: [CREATURE_ANIMATION_STATE_COUNT]bool,
	projectile: rl.Texture2D,
	laser_charge: rl.Texture2D,
	laser: rl.Texture2D,
}

apply_creature_animation_color_key :: proc(image: ^rl.Image, color_key: [3]u8) {
	if color_key[0] != 0 || color_key[1] != 0 || color_key[2] != 0 {
		rl.ImageColorReplace(
			image,
			rl.Color{color_key[0], color_key[1], color_key[2], 255},
			rl.Color{0, 0, 0, 0},
		)
	}
}

load_creature_animation_texture :: proc(clip: Creature_Animation_Clip, color_key: [3]u8) -> rl.Texture2D {
	path := strings.clone_to_cstring(clip.sprite_path, context.temp_allocator)
	if clip.vertical {
		frame_count: c.int
		image := rl.LoadImageAnim(path, &frame_count)
		if !rl.IsImageValid(image) {
			fmt.panicf("Could not decode creature animation: %s", clip.sprite_path)
		}
		defer rl.UnloadImage(image)
		if frame_count != c.int(clip.frame_count) ||
		   image.width < c.int(clip.frame_width) ||
		   image.height < c.int(clip.frame_height) {
			fmt.panicf("Creature GIF dimensions or frame count do not match its animation clip: %s", clip.sprite_path)
		}
		image.height *= frame_count
		if image.height < c.int(clip.frame_height*(clip.frame_row+clip.frame_count)) {
			fmt.panicf("Creature GIF frame strip is shorter than its animation clip: %s", clip.sprite_path)
		}
		apply_creature_animation_color_key(&image, color_key)
		texture := rl.LoadTextureFromImage(image)
		if !rl.IsTextureValid(texture) {
			fmt.panicf("Could not upload creature animation: %s", clip.sprite_path)
		}
		return texture
	}

	texture := rl.LoadTexture(path)
	if !rl.IsTextureValid(texture) {
		fmt.panicf("Could not load creature animation: %s", clip.sprite_path)
	}
	return texture
}

load_game_assets :: proc(config: Player_Config, creature_catalog: [CREATURE_COUNT]Creature_Config) -> Game_Assets {
	animation_paths := PLAYER_ANIMATION_PATHS
	animation_columns := PLAYER_ANIMATION_COLUMNS
	animation_rows := PLAYER_ANIMATION_ROWS
	ui_animation_paths := UI_ANIMATION_PATHS
	ui_animation_frame_heights := UI_ANIMATION_FRAME_HEIGHTS
	ui_animation_frame_counts := UI_ANIMATION_FRAME_COUNTS
	assets := Game_Assets{
		menu_background = rl.LoadTexture(cstring(MENU_TEXTURE_PATH)),
		corridor_back = rl.LoadTexture(cstring(CORRIDOR_ASSET_ROOT + "back.png")),
		corridor_far = rl.LoadTexture(cstring(CORRIDOR_ASSET_ROOT + "far.png")),
		corridor_middle = rl.LoadTexture(cstring(CORRIDOR_ASSET_ROOT + "middle.png")),
		corridor_near = rl.LoadTexture(cstring(CORRIDOR_ASSET_ROOT + "near.png")),
		corridor_foreground = rl.LoadTexture(cstring(CORRIDOR_ASSET_ROOT + "foreground.png")),
		corridor_torch = rl.LoadTexture(cstring("assets/texture/Cold Corridors Files/Cold Corridors Files/Assets/Torch/torch-sheet.png")),
		lobby_background = rl.LoadTexture(cstring(LOBBY_BACKGROUND_PATH)),
		librarian_idle = rl.LoadTexture(cstring(LIBRARIAN_IDLE_PATH)),
		librarian_run = rl.LoadTexture(cstring(LIBRARIAN_RUN_PATH)),
		obelisk = rl.LoadTexture(cstring(OBELISK_TEXTURE_PATH)),
		obelisk_effects = rl.LoadTexture(cstring(OBELISK_EFFECTS_TEXTURE_PATH)),
		tiny_library_assets = rl.LoadTexture(cstring(TINY_LIBRARY_ASSETS_PATH)),
		level_item_config = load_level_item_config(),
		ui_sprite = rl.LoadTexture(cstring(UI_SPRITE_PATH)),
		ui_inventory = rl.LoadTexture(cstring(UI_INVENTORY_PATH)),
		ruins_sample = rl.LoadTexture(cstring(RUINS_ASSET_ROOT + "sample.png")),
		ruins_tiles = rl.LoadTexture(cstring(RUINS_ASSET_ROOT + "tiles.png")),
		cave_main_level = rl.LoadTexture(cstring(CAVE_ASSET_ROOT + "mainlev_build.png")),
		cave_props1 = rl.LoadTexture(cstring(CAVE_ASSET_ROOT + "props1.png")),
		cave_props2 = rl.LoadTexture(cstring(CAVE_ASSET_ROOT + "props2.png")),
		desert_ruins = rl.LoadTexture(cstring("assets/texture/desert-ruins.png")),
		ui_font = rl.LoadFontEx(cstring(UI_FONT_PATH), 48, nil, 0),
		title_font = rl.LoadFontEx(cstring(TITLE_FONT_PATH), 48, nil, 0),
		render_target = rl.LoadRenderTexture(WINDOW_WIDTH, WINDOW_HEIGHT),
		current_music_track = -1,
	}
	load_game_audio(&assets)
	for i in 0..<PLAYER_ANIMATION_COUNT {
		path := animation_paths[i]
		assets.player_animations[i] = rl.LoadTexture(strings.clone_to_cstring(path, context.temp_allocator))
		if !rl.IsTextureValid(assets.player_animations[i]) {
			fmt.panicf("Could not load player animation: %s", path)
		}
	}
	for i in 0..<UI_ANIMATION_COUNT {
		path := ui_animation_paths[i]
		assets.ui_animations[i] = rl.LoadTexture(strings.clone_to_cstring(path, context.temp_allocator))
		if !rl.IsTextureValid(assets.ui_animations[i]) {
			fmt.panicf("Could not load UI animation: %s", path)
		}
	}
	cave_background_paths := CAVE_BACKGROUND_PATHS
	for i in 0..<CAVE_BACKGROUND_COUNT {
		assets.cave_backgrounds[i] = rl.LoadTexture(strings.clone_to_cstring(cave_background_paths[i], context.temp_allocator))
	}

	if !rl.IsTextureValid(assets.menu_background) {
		panic("Could not load menu background: " + MENU_TEXTURE_PATH)
	}
	if !rl.IsTextureValid(assets.lobby_background) ||
	   assets.lobby_background.width < 1920 ||
	   assets.lobby_background.height < 1080 {
		panic("Could not load the Haunted Library background: " + LOBBY_BACKGROUND_PATH)
	}
	if !rl.IsFontValid(assets.ui_font) {
		panic("Could not load UI font: " + UI_FONT_PATH)
	}
	if !rl.IsFontValid(assets.title_font) {
		panic("Could not load title font: " + TITLE_FONT_PATH)
	}
	if !rl.IsTextureValid(assets.render_target.texture) {
		panic("Could not create the fullscreen render target")
	}
	item_config := assets.level_item_config
	if assets.obelisk.width < i32(item_config.obelisk_frame_width*item_config.obelisk_frame_count) ||
	   assets.obelisk.height < i32(item_config.obelisk_frame_height) ||
	   assets.obelisk_effects.width < i32(item_config.obelisk_effect_frame_width*item_config.obelisk_frame_count) ||
	   assets.obelisk_effects.height < i32(item_config.obelisk_effect_frame_height) ||
	   assets.tiny_library_assets.width < i32(item_config.scroll_source_x+item_config.scroll_source_width) ||
	   assets.tiny_library_assets.height < i32(item_config.scroll_open_source_y+item_config.scroll_source_height) {
		panic("Level item textures do not match data/level_items.json")
	}
	if !rl.IsTextureValid(assets.librarian_idle) {
		panic("Could not load librarian idle sprite: " + LIBRARIAN_IDLE_PATH)
	}
	if !rl.IsTextureValid(assets.librarian_run) {
		panic("Could not load librarian run sprite: " + LIBRARIAN_RUN_PATH)
	}
	if !rl.IsTextureValid(assets.obelisk) {
		panic("Could not load level exit obelisk: " + OBELISK_TEXTURE_PATH)
	}
	if !rl.IsTextureValid(assets.obelisk_effects) {
		panic("Could not load level exit effects: " + OBELISK_EFFECTS_TEXTURE_PATH)
	}
	if !rl.IsTextureValid(assets.tiny_library_assets) {
		panic("Could not load hidden door scroll sprites: " + TINY_LIBRARY_ASSETS_PATH)
	}
	if !rl.IsTextureValid(assets.ui_sprite) {
		panic("Could not load UI sprites: " + UI_SPRITE_PATH)
	}
	if !rl.IsTextureValid(assets.ui_inventory) {
		panic("Could not load inventory UI sprites: " + UI_INVENTORY_PATH)
	}
	if !rl.IsTextureValid(assets.ruins_sample) || !rl.IsTextureValid(assets.ruins_tiles) {
		panic("Could not load ruins level art from " + RUINS_ASSET_ROOT)
	}
	if !rl.IsTextureValid(assets.cave_main_level) ||
	   !rl.IsTextureValid(assets.cave_props1) ||
	   !rl.IsTextureValid(assets.cave_props2) ||
	   !rl.IsTextureValid(assets.desert_ruins) {
		panic("Could not load cave level tiles or props")
	}
	for i in 0..<CAVE_BACKGROUND_COUNT {
		if !rl.IsTextureValid(assets.cave_backgrounds[i]) {
			fmt.panicf("Could not load cave background: %s", cave_background_paths[i])
		}
	}
	corridor_textures := [6]rl.Texture2D{
		assets.corridor_back, assets.corridor_far, assets.corridor_middle,
		assets.corridor_near, assets.corridor_foreground, assets.corridor_torch,
	}
	for texture in corridor_textures {
		if !rl.IsTextureValid(texture) {
			panic("Could not load the Cold Corridors level assets")
		}
	}
	for i in 0..<PLAYER_ANIMATION_COUNT {
		texture := assets.player_animations[i]
		if texture.width < i32(config.frame_width*animation_columns[i]) ||
		   texture.height < i32(config.frame_height*animation_rows[i]) {
			fmt.panicf("Player animation sheet dimensions do not match its 128x64 frame grid: %s", animation_paths[i])
		}
	}
	if assets.librarian_idle.width < 231*6 || assets.librarian_idle.height < 190 ||
	   assets.librarian_run.width < 231*8 || assets.librarian_run.height < 190 {
		panic("Librarian sprite sheets do not match the 231x190 frame layout")
	}
	for i in 0..<UI_ANIMATION_COUNT {
		texture := assets.ui_animations[i]
		if texture.width < 64 || texture.height < i32(ui_animation_frame_heights[i]*ui_animation_frame_counts[i]) {
			fmt.panicf("UI animation sheet dimensions do not match its frame layout: %s", ui_animation_paths[i])
		}
	}
	idle := assets.player_animations[int(Player_Animation.IDLE)]
	run := assets.player_animations[int(Player_Animation.RUN)]
	attacks := assets.player_animations[int(Player_Animation.ATTACKS)]
	idle_frame_total := (idle.width/i32(config.frame_width))*(idle.height/i32(config.frame_height))
	run_frame_total := (run.width/i32(config.frame_width))*(run.height/i32(config.frame_height))
	if idle_frame_total < i32(config.idle_frame_count) ||
	   run_frame_total < i32(config.run_frame_count) ||
	   attacks.width < i32(config.frame_width*config.attack_frame_count) ||
	   attacks.height < i32(config.frame_height*5) {
		panic("Player sprite sheets do not match the 128x64 knight animation layout")
	}
	config_paths := CREATURE_CONFIG_PATHS
	for i in 0..<CREATURE_COUNT {
		for state_index in 0..<CREATURE_ANIMATION_STATE_COUNT {
			state := Creature_Animation_State(state_index)
			clip := creature_animation_clip(creature_catalog[i], state)
			texture: rl.Texture2D
			reused := false
			for previous_state in 0..<state_index {
				previous_clip := creature_animation_clip(creature_catalog[i], Creature_Animation_State(previous_state))
				if previous_clip.sprite_path == clip.sprite_path {
					texture = assets.creatures[i].animations[previous_state]
					reused = true
					break
				}
			}
			if !reused {
				texture = load_creature_animation_texture(clip, creature_catalog[i].background_color_key)
				assets.creatures[i].animation_owned[state_index] = true
			}
			dimensions_invalid := false
			if clip.vertical {
				dimensions_invalid = texture.width < i32(clip.frame_width) ||
				                     texture.height < i32(clip.frame_height*(clip.frame_row+clip.frame_count))
			} else {
				dimensions_invalid = texture.width < i32(clip.frame_width*clip.frame_count) ||
				                     texture.height < i32(clip.frame_height*(clip.frame_row+1))
			}
			if dimensions_invalid {
				fmt.panicf("Creature animation dimensions do not match %s (%v)", config_paths[i], state)
			}
			assets.creatures[i].animations[state_index] = texture
		}
		if creature_catalog[i].projectile_path != "" {
			projectile_path := strings.clone_to_cstring(creature_catalog[i].projectile_path, context.temp_allocator)
			assets.creatures[i].projectile = rl.LoadTexture(projectile_path)
			if !rl.IsTextureValid(assets.creatures[i].projectile) {
				fmt.panicf("Could not load creature projectile: %s", creature_catalog[i].projectile_path)
			}
		}
		if creature_catalog[i].laser_charge_clip.frame_count > 0 {
			clip := creature_catalog[i].laser_charge_clip
			path := strings.clone_to_cstring(clip.sprite_path, context.temp_allocator)
			assets.creatures[i].laser_charge = rl.LoadTexture(path)
			if !rl.IsTextureValid(assets.creatures[i].laser_charge) ||
			   (clip.vertical &&
			    (assets.creatures[i].laser_charge.width < i32(clip.frame_width) ||
			     assets.creatures[i].laser_charge.height < i32(clip.frame_height*(clip.frame_row+clip.frame_count)))) ||
			   (!clip.vertical &&
			    (assets.creatures[i].laser_charge.width < i32(clip.frame_width*clip.frame_count) ||
			     assets.creatures[i].laser_charge.height < i32(clip.frame_height*(clip.frame_row+1)))) {
				fmt.panicf("Creature laser charge animation dimensions do not match %s", config_paths[i])
			}
		}
		if creature_catalog[i].laser_clip.frame_count > 0 {
			clip := creature_catalog[i].laser_clip
			path := strings.clone_to_cstring(clip.sprite_path, context.temp_allocator)
			assets.creatures[i].laser = rl.LoadTexture(path)
			if !rl.IsTextureValid(assets.creatures[i].laser) ||
			   (clip.vertical &&
			    (assets.creatures[i].laser.width < i32(clip.frame_width) ||
			     assets.creatures[i].laser.height < i32(clip.frame_height*(clip.frame_row+clip.frame_count)))) ||
			   (!clip.vertical &&
			    (assets.creatures[i].laser.width < i32(clip.frame_width*clip.frame_count) ||
			     assets.creatures[i].laser.height < i32(clip.frame_height*(clip.frame_row+1)))) {
				fmt.panicf("Creature laser animation dimensions do not match %s", config_paths[i])
			}
		}
		if creature_catalog[i].projectile_path != "" &&
		   (assets.creatures[i].projectile.width < i32(creature_catalog[i].projectile_frame_width * creature_catalog[i].projectile_frame_count) ||
		    assets.creatures[i].projectile.height < i32(creature_catalog[i].projectile_frame_height)) {
			fmt.panicf("Creature projectile dimensions do not match %s", config_paths[i])
		}
	}

	for texture in assets.player_animations {
		rl.SetTextureFilter(texture, .POINT)
	}
	rl.SetTextureFilter(assets.librarian_idle, .POINT)
	rl.SetTextureFilter(assets.librarian_run, .POINT)
	rl.SetTextureFilter(assets.obelisk, .POINT)
	rl.SetTextureFilter(assets.obelisk_effects, .POINT)
	rl.SetTextureFilter(assets.tiny_library_assets, .POINT)
	rl.SetTextureFilter(assets.ui_sprite, .POINT)
	rl.SetTextureFilter(assets.ui_inventory, .POINT)
	rl.SetTextureFilter(assets.ruins_sample, .POINT)
	rl.SetTextureFilter(assets.ruins_tiles, .POINT)
	for texture in assets.cave_backgrounds {
		rl.SetTextureFilter(texture, .POINT)
	}
	rl.SetTextureFilter(assets.cave_main_level, .POINT)
	rl.SetTextureFilter(assets.cave_props1, .POINT)
	rl.SetTextureFilter(assets.cave_props2, .POINT)
	rl.SetTextureFilter(assets.desert_ruins, .POINT)
	rl.SetTextureFilter(assets.lobby_background, .POINT)
	for texture in assets.ui_animations {
		rl.SetTextureFilter(texture, .POINT)
	}
	for creature in assets.creatures {
		for texture in creature.animations {
			if rl.IsTextureValid(texture) {
				rl.SetTextureFilter(texture, .POINT)
			}
		}
		if rl.IsTextureValid(creature.projectile) {
			rl.SetTextureFilter(creature.projectile, .POINT)
		}
		if rl.IsTextureValid(creature.laser_charge) {
			rl.SetTextureFilter(creature.laser_charge, .POINT)
		}
		if rl.IsTextureValid(creature.laser) {
			rl.SetTextureFilter(creature.laser, .POINT)
		}
	}
	for texture in corridor_textures {
		rl.SetTextureFilter(texture, .POINT)
	}
	return assets
}

unload_game_assets :: proc(assets: Game_Assets) {
	rl.UnloadTexture(assets.menu_background)
	for texture in assets.player_animations {
		rl.UnloadTexture(texture)
	}
	rl.UnloadTexture(assets.librarian_idle)
	rl.UnloadTexture(assets.librarian_run)
	rl.UnloadTexture(assets.obelisk)
	rl.UnloadTexture(assets.obelisk_effects)
	rl.UnloadTexture(assets.tiny_library_assets)
	rl.UnloadTexture(assets.ui_sprite)
	rl.UnloadTexture(assets.ui_inventory)
	rl.UnloadTexture(assets.ruins_sample)
	rl.UnloadTexture(assets.ruins_tiles)
	for texture in assets.cave_backgrounds {
		rl.UnloadTexture(texture)
	}
	rl.UnloadTexture(assets.cave_main_level)
	rl.UnloadTexture(assets.cave_props1)
	rl.UnloadTexture(assets.cave_props2)
	rl.UnloadTexture(assets.desert_ruins)
	for texture in assets.ui_animations {
		rl.UnloadTexture(texture)
	}
	rl.UnloadTexture(assets.corridor_back)
	rl.UnloadTexture(assets.corridor_far)
	rl.UnloadTexture(assets.corridor_middle)
	rl.UnloadTexture(assets.corridor_near)
	rl.UnloadTexture(assets.corridor_foreground)
	rl.UnloadTexture(assets.corridor_torch)
	rl.UnloadTexture(assets.lobby_background)
	for creature in assets.creatures {
		for state_index in 0..<CREATURE_ANIMATION_STATE_COUNT {
			texture := creature.animations[state_index]
			if creature.animation_owned[state_index] && rl.IsTextureValid(texture) {
				rl.UnloadTexture(texture)
			}
		}
		if rl.IsTextureValid(creature.projectile) {
			rl.UnloadTexture(creature.projectile)
		}
		if rl.IsTextureValid(creature.laser_charge) {
			rl.UnloadTexture(creature.laser_charge)
		}
		if rl.IsTextureValid(creature.laser) {
			rl.UnloadTexture(creature.laser)
		}
	}
	rl.UnloadFont(assets.ui_font)
	rl.UnloadFont(assets.title_font)
	rl.UnloadRenderTexture(assets.render_target)
	unload_game_audio(assets)
}
