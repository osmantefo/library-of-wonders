package main

import "core:encoding/json"
import "core:fmt"
import "core:os"

LEVEL_ITEM_CONFIG_PATH :: "data/level_items.json"

Level_Item_Config :: struct {
	obelisk_frame_width:            int,
	obelisk_frame_height:           int,
	obelisk_effect_frame_width:     int,
	obelisk_effect_frame_height:    int,
	obelisk_frame_count:            int,
	obelisk_effect_frame_duration:  f32,
	obelisk_exit_width:             f32,
	obelisk_exit_height:            f32,
	obelisk_interaction_radius:     f32,
	obelisk_shake_amplitude:        f32,
	obelisk_shake_frequency:        f32,
	scroll_source_x:                f32,
	scroll_closed_source_y:         f32,
	scroll_open_source_y:           f32,
	scroll_source_width:            f32,
	scroll_source_height:           f32,
	scroll_scale:                   f32,
	scroll_bob_amplitude:           f32,
	scroll_bob_frequency:           f32,
	scroll_interaction_radius:      f32,
}

load_level_item_config :: proc() -> Level_Item_Config {
	data, read_err := os.read_entire_file(LEVEL_ITEM_CONFIG_PATH, context.temp_allocator)
	if read_err != nil {
		fmt.panicf("Could not read level item configuration %q: %v", LEVEL_ITEM_CONFIG_PATH, read_err)
	}

	config: Level_Item_Config
	if unmarshal_err := json.unmarshal(data, &config, allocator=context.temp_allocator); unmarshal_err != nil {
		fmt.panicf("Could not parse level item configuration %q: %v", LEVEL_ITEM_CONFIG_PATH, unmarshal_err)
	}

	if config.obelisk_frame_width <= 0 ||
	   config.obelisk_frame_height <= 0 ||
	   config.obelisk_effect_frame_width <= 0 ||
	   config.obelisk_effect_frame_height <= 0 ||
	   config.obelisk_frame_count <= 0 ||
	   config.obelisk_effect_frame_duration <= 0 ||
	   config.obelisk_exit_width <= 0 ||
	   config.obelisk_exit_height <= 0 ||
	   config.obelisk_interaction_radius <= 0 ||
	   config.obelisk_shake_amplitude < 0 ||
	   config.obelisk_shake_frequency <= 0 ||
	   config.scroll_source_x < 0 ||
	   config.scroll_closed_source_y < 0 ||
	   config.scroll_open_source_y < 0 ||
	   config.scroll_source_width <= 0 ||
	   config.scroll_source_height <= 0 ||
	   config.scroll_scale <= 0 ||
	   config.scroll_bob_amplitude < 0 ||
	   config.scroll_bob_frequency <= 0 ||
	   config.scroll_interaction_radius <= 0 {
		fmt.panicf("Level item configuration %q contains invalid values", LEVEL_ITEM_CONFIG_PATH)
	}

	return config
}
