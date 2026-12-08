package main

import "core:fmt"
import "core:math"
import "core:strings"
import rl "vendor:raylib"

STAIR_INTERACTION_DISTANCE :: 58.0
LOBBY_BOOK_INTERACTION_DISTANCE :: f32(110)
LIBRARIAN_FRAME_WIDTH :: 231
LIBRARIAN_FRAME_HEIGHT :: 190
PLAYER_IDLE_VISIBLE_HEIGHT :: 47
LIBRARIAN_IDLE_VISIBLE_TOP :: 55
LIBRARIAN_IDLE_VISIBLE_BOTTOM :: 140
LIBRARIAN_RUN_VISIBLE_TOPS :: [8]int{65, 67, 67, 64, 64, 66, 66, 62}
LIBRARIAN_RUN_VISIBLE_BOTTOMS :: [8]int{139, 140, 140, 138, 135, 140, 140, 138}
LIBRARIAN_MIN_X :: 390.0
LIBRARIAN_MAX_X :: 835.0
LIBRARIAN_SPEECH_DURATION :: 4.0
LIBRARIAN_SPEECH_FADE_DURATION :: 0.65
LIBRARIAN_LINES :: [4]string{
	"Every shelf holds a new journey.",
	"Take your time, Keeper.",
	"Quiet halls keep the stories safe.",
	"Mind the older books; they bite.",
}

Librarian :: struct {
	position: rl.Vector2,
	animation_time: f32,
	idle_time: f32,
	target_x: f32,
	walk_speed: f32,
	speech_time: f32,
	speech_index: int,
	is_walking: bool,
	facing_left: bool,
}

new_librarian :: proc(floor_y: f32) -> Librarian {
	return Librarian{
		position = {760, floor_y+LIBRARY_GROUND_OFFSET},
		idle_time = f32(rl.GetRandomValue(3, 6)),
	}
}

update_librarian :: proc(librarian: ^Librarian, dt: f32) {
	librarian.animation_time += dt
	librarian.speech_time = max_f32(0, librarian.speech_time-dt)
	if librarian.is_walking {
		delta := librarian.target_x - librarian.position.x
		step := librarian.walk_speed * dt
		librarian.facing_left = delta < 0
		if abs_f32(delta) <= step {
			librarian.position.x = librarian.target_x
			librarian.is_walking = false
			librarian.idle_time = f32(rl.GetRandomValue(3, 7))
		} else {
			librarian.position.x += sign_f32(delta) * step
		}
		return
	}

	librarian.idle_time -= dt
	if librarian.idle_time > 0 {
		return
	}

	direction := f32(1)
	if rl.GetRandomValue(0, 1) == 0 {
		direction = -1
	}
	distance := f32(rl.GetRandomValue(70, 180))
	librarian.target_x = clamp_f32(librarian.position.x + direction*distance, LIBRARIAN_MIN_X, LIBRARIAN_MAX_X)
	if abs_f32(librarian.target_x-librarian.position.x) < 24 {
		if librarian.position.x < (LIBRARIAN_MIN_X+LIBRARIAN_MAX_X)/2 {
			librarian.target_x = LIBRARIAN_MAX_X
		} else {
			librarian.target_x = LIBRARIAN_MIN_X
		}
	}
	librarian.walk_speed = f32(rl.GetRandomValue(24, 42))
	librarian.is_walking = true
}

update_lobby :: proc(game: ^Game_State, dt: f32) {
    if rl.IsKeyPressed(.ESCAPE) {
		play_game_sound(game, .MENU_OPEN)
        game.screen = .TITLE
        game.current_room = 0
        game.floor_index = 0
        set_message(game, "Returned to the main menu.")
        return
    }

    room := &game.world.rooms[game.current_room]
    update_player(&game.player, dt)
    resolve_room_bounds(&game.player, room^, game.floor_index)
	update_player_footstep_audio(game, game.player.grounded)
	if room.is_lobby {
		update_librarian(&game.librarian, dt)
	}

    if change_room_at_exit(game, room^) {
        return
    }

    if change_floor_at_stairs(game, room^) {
        resolve_room_bounds(&game.player, room^, game.floor_index)
    }

    nearest := nearest_room_book(game, room^, game.floor_index)
    if nearest >= 0 && rl.IsKeyPressed(.E) {
        book := game.world.books[nearest]
        if book.unlocked {
			play_game_sound(game, .UI_CLICK)
            game.lobby_return_position = game.player.position
            game.lobby_return_floor = game.floor_index
            start_level_run(game, book.level_id)
            return
        }
        set_message(game, "This book is sealed.")
		play_game_sound(game, .UI_CLICK)
    } else if room.is_lobby && rl.IsKeyPressed(.E) && distance_squared(game.player.position, game.librarian.position) < STAIR_INTERACTION_DISTANCE*STAIR_INTERACTION_DISTANCE {
		game.librarian.speech_index = int(rl.GetRandomValue(0, i32(len(LIBRARIAN_LINES)-1)))
		game.librarian.speech_time = LIBRARIAN_SPEECH_DURATION
		game.librarian.facing_left = game.player.position.x < game.librarian.position.x
    }
}

change_room_at_exit :: proc(game: ^Game_State, room: Room) -> bool {
    if game.floor_index != 0 {
        return false
    }

    if game.player.position.x <= game.player.radius && (rl.IsKeyDown(.A) || rl.IsKeyDown(.LEFT)) {
        target := room.left_room
        game.current_room = target
        destination := &game.world.rooms[target]
        game.player.position = {WINDOW_WIDTH - game.player.radius - 70, destination.floor_y[0] - game.player.radius}
        set_message(game, fmt.aprintf("Entered %s", destination.name))
        return true
    }

    if game.player.position.x >= WINDOW_WIDTH - game.player.radius && (rl.IsKeyDown(.D) || rl.IsKeyDown(.RIGHT)) {
        target := room.right_room
        game.current_room = target
        destination := &game.world.rooms[target]
        game.player.position = {game.player.radius + 70, destination.floor_y[0] - game.player.radius}
        set_message(game, fmt.aprintf("Entered %s", destination.name))
        return true
    }

    return false
}

change_floor_at_stairs :: proc(game: ^Game_State, room: Room) -> bool {
    if rl.IsKeyPressed(.W) || rl.IsKeyPressed(.UP) {
        for stair_index in 0..<room.floor_count - 1 {
            stair := room.stairs[stair_index]
            if game.floor_index == stair_index && abs_f32(game.player.position.x - stair.lower_x) <= STAIR_INTERACTION_DISTANCE {
                game.floor_index += 1
                game.player.position.x = stair.upper_x
                set_message(game, fmt.aprintf("Climbed to Floor %d.", game.floor_index + 1))
                return true
            }
        }
    }

    if rl.IsKeyPressed(.S) || rl.IsKeyPressed(.DOWN) {
        for stair_index in 0..<room.floor_count - 1 {
            stair := room.stairs[stair_index]
            if game.floor_index == stair_index + 1 && abs_f32(game.player.position.x - stair.upper_x) <= STAIR_INTERACTION_DISTANCE {
                game.floor_index -= 1
                game.player.position.x = stair.lower_x
                set_message(game, fmt.aprintf("Descended to Floor %d.", game.floor_index + 1))
                return true
            }
        }
    }

    return false
}

nearest_room_book :: proc(game: ^Game_State, room: Room, floor_index: int) -> int {
    nearest := -1
	nearest_distance := LOBBY_BOOK_INTERACTION_DISTANCE * LOBBY_BOOK_INTERACTION_DISTANCE
    for book_index in 0..<room.book_count {
        book_id := room.book_ids[book_index]
        book := game.world.books[book_id]
        if book.floor_index != floor_index {
            continue
        }

        distance := distance_squared(game.player.position, book.position)
        if distance < nearest_distance {
            nearest = book_id
            nearest_distance = distance
        }
    }
    return nearest
}

abs_f32 :: proc(value: f32) -> f32 {
    if value < 0 {
        return -value
    }
    return value
}

render_lobby :: proc(game: ^Game_State) {
    room := game.world.rooms[game.current_room]
	nearest_book := nearest_room_book(game, room, game.floor_index)
    rl.ClearBackground(COLOR_BACKGROUND)
    rl.BeginMode2D(game.camera)

	background := game.assets.lobby_background
	rl.DrawTexturePro(
		background,
		rl.Rectangle{0, 0, f32(background.width), f32(background.height)},
		rl.Rectangle{0, 0, WINDOW_WIDTH, WINDOW_HEIGHT},
		{0, 0},
		0,
		rl.WHITE,
	)
	brightness_alpha := u8(28)
	if room.is_lobby {
		brightness_alpha = 16
	}
	rl.DrawRectangle(0, 0, WINDOW_WIDTH, WINDOW_HEIGHT, rl.Color{255, 246, 226, brightness_alpha})
	if room.is_lobby {
		rl.DrawRectangle(0, 0, WINDOW_WIDTH, WINDOW_HEIGHT, rl.Color{13, 9, 28, 16})
	}

    for floor_index in 0..<room.floor_count {
		if floor_index == 1 {
			render_second_floor_lip(background, room.floor_y[floor_index])
		}
    }

    for stair_index in 0..<room.floor_count - 1 {
        render_staircase(room, stair_index)
    }
	if room.is_lobby {
		render_lobby_furniture(game.assets, LIBRARY_BACKGROUND_GROUND_Y)
	}
    render_room_exits(LIBRARY_BACKGROUND_GROUND_Y, game.assets.ui_font)

    for book_index in 0..<room.book_count {
        book_id := room.book_ids[book_index]
        book := game.world.books[book_id]
        render_book(game, book, book_id == nearest_book)
    }
    render_player(game.player, game.assets)
	if room.is_lobby {
		render_librarian(game.librarian, game.assets, game.player.config.render_scale)
	}
    rl.EndMode2D()

    room_name := strings.clone_to_cstring(room.name, context.temp_allocator)
    room_width := ui_text_width(game.assets.ui_font, room_name, 20)
    rl.DrawRectangle(0, 0, WINDOW_WIDTH, 64, rl.Color{12, 11, 27, 235})
    ui_text(game.assets.ui_font, strings.clone_to_cstring("THE GRAND ARCHIVE", context.temp_allocator), 22, 14, 24, COLOR_GOLD)
	if room.is_lobby {
		ui_text(game.assets.ui_font, room_name, i32(f32(WINDOW_WIDTH)-room_width-24), 18, 20, COLOR_TEXT)
	} else {
		name_box_width := min_f32(room_width+24, f32(WINDOW_WIDTH)-320)
		name_box := rl.Rectangle{f32(WINDOW_WIDTH)-name_box_width-18, 12, name_box_width, 40}
		render_lobby_label_box(game.assets.ui_font, room_name, name_box, 20, COLOR_TEXT)
	}

    if room.is_lobby {
        ui_text(game.assets.ui_font, strings.clone_to_cstring("MAIN LOBBY  |  4 ROOMS", context.temp_allocator), 22, 77, 18, COLOR_ACCENT)
    } else {
		floor_titles := [FLOOR_COUNT]string{"WELCOME ARCHIVE", "UPPER GALLERY"}
		status := strings.clone_to_cstring(
			fmt.aprintf("HALL %d / %d  |  FLOOR %d / %d  |  %s", game.current_room, HALL_COUNT, game.floor_index+1, room.floor_count, floor_titles[game.floor_index]),
			context.temp_allocator,
		)
		status_width := min_f32(ui_text_width(game.assets.ui_font, status, 16)+24, f32(WINDOW_WIDTH)-44)
		status_box := rl.Rectangle{22, 76, status_width, 38}
		render_lobby_label_box(game.assets.ui_font, status, status_box, 16, COLOR_ACCENT)
    }

    rl.DrawRectangle(0, WINDOW_HEIGHT - 48, WINDOW_WIDTH, 48, rl.Color{12, 11, 27, 235})
    ui_text(game.assets.ui_font, strings.clone_to_cstring("Move: A/D or Arrows    Stairs: W/S or Up/Down    Book / Librarian: E    Main Menu: Esc", context.temp_allocator), 22, i32(WINDOW_HEIGHT - 33), 16, COLOR_MUTED)

    if game.message_time > 0 {
        width := ui_text_width(game.assets.ui_font, strings.clone_to_cstring(game.message, context.temp_allocator), 20)
        rl.DrawRectangle(i32(WINDOW_WIDTH / 2 - width / 2 - 18), 124, i32(width + 36), 38, rl.Color{12, 11, 27, 230})
        ui_text(game.assets.ui_font, strings.clone_to_cstring(game.message, context.temp_allocator), i32(f32(WINDOW_WIDTH) / 2 - width / 2), 133, 20, COLOR_TEXT)
    }

    if nearest_book >= 0 {
        book := game.world.books[nearest_book]
        hint := fmt.aprintf("E - Open: %s", book.title)
        if !book.unlocked {
            hint = fmt.aprintf("SEALED - %s", book.title)
        }
        ui_text(game.assets.ui_font, strings.clone_to_cstring(hint, context.temp_allocator), 22, i32(WINDOW_HEIGHT - 82), 18, COLOR_ACCENT)
        render_book_info_panel(game, book)
    } else if room.is_lobby {
		if distance_squared(game.player.position, game.librarian.position) < STAIR_INTERACTION_DISTANCE*STAIR_INTERACTION_DISTANCE {
			ui_text(game.assets.ui_font, strings.clone_to_cstring("E - Speak with the Librarian", context.temp_allocator), 22, i32(WINDOW_HEIGHT - 82), 18, COLOR_ACCENT)
		} else {
			ui_text(game.assets.ui_font, strings.clone_to_cstring("Find the Librarian to talk", context.temp_allocator), 22, i32(WINDOW_HEIGHT - 82), 18, COLOR_MUTED)
		}
    }
}

render_staircase :: proc(room: Room, stair_index: int) {
    stair := room.stairs[stair_index]
	lower_y := room.floor_y[stair_index] + LIBRARY_GROUND_OFFSET
    upper_y := room.floor_y[stair_index + 1]
	step_count := 16
    step_width := abs_f32(stair.upper_x - stair.lower_x) / f32(step_count)
    step_height := (lower_y - upper_y) / f32(step_count)

	if stair.upper_x < stair.lower_x {
		rl.DrawTriangle(
			{stair.lower_x, lower_y},
			{stair.upper_x, upper_y},
			{stair.lower_x, upper_y},
			rl.Color{36, 27, 30, 255},
		)
	} else {
		rl.DrawTriangle(
			{stair.lower_x, lower_y},
			{stair.upper_x, upper_y},
			{stair.upper_x, lower_y},
			rl.Color{36, 27, 30, 255},
		)
	}

    for step in 0..<step_count {
		progress := f32(step+1)
		x := stair.lower_x + (stair.upper_x-stair.lower_x)*progress/f32(step_count)
		y := lower_y - progress*step_height
		step_x := x
		if stair.upper_x > stair.lower_x {
			step_x -= step_width
		}
		step_bounds := rl.Rectangle{step_x, y, step_width+2, step_height+1}
		rl.DrawRectangleRec(step_bounds, rl.Color{67, 45, 37, 255})
		rl.DrawRectangle(i32(step_x), i32(y), i32(step_width+2), 3, rl.Color{158, 112, 67, 255})
		rl.DrawLine(i32(step_x), i32(y+3), i32(step_x+step_width+1), i32(y+3), rl.Color{31, 24, 28, 255})
    }

	rail_offset := f32(-13)
	rl.DrawLine(
		i32(stair.lower_x),
		i32(lower_y+rail_offset),
		i32(stair.upper_x),
		i32(upper_y+rail_offset),
		rl.Color{103, 70, 47, 255},
	)
	rl.DrawLine(
		i32(stair.lower_x),
		i32(lower_y+rail_offset-2),
		i32(stair.upper_x),
		i32(upper_y+rail_offset-2),
		rl.Color{196, 146, 86, 255},
	)
	for post_index in 0..<5 {
		progress := f32(post_index)/4
		post_x := stair.lower_x + (stair.upper_x-stair.lower_x)*progress
		post_y := lower_y - (lower_y-upper_y)*progress
		rl.DrawLine(i32(post_x), i32(post_y+rail_offset-2), i32(post_x), i32(post_y+2), rl.Color{104, 71, 48, 255})
	}
}

render_room_exits :: proc(ground_floor_y: f32, font: rl.Font) {
    door_y := ground_floor_y - 108
    door_height := 108
    rl.DrawRectangle(0, i32(door_y), 36, i32(door_height), rl.Color{19, 17, 34, 255})
    rl.DrawRectangleLinesEx({0, door_y, 36, f32(door_height)}, 4, COLOR_ACCENT)
    rl.DrawRectangle(i32(WINDOW_WIDTH - 36), i32(door_y), 36, i32(door_height), rl.Color{19, 17, 34, 255})
    rl.DrawRectangleLinesEx({WINDOW_WIDTH - 36, door_y, 36, f32(door_height)}, 4, COLOR_ACCENT)
    ui_text(font, strings.clone_to_cstring("<", context.temp_allocator), 8, i32(door_y + 34), 32, COLOR_TEXT)
    ui_text(font, strings.clone_to_cstring(">", context.temp_allocator), WINDOW_WIDTH - 30, i32(door_y + 34), 32, COLOR_TEXT)
}

render_librarian :: proc(librarian: Librarian, assets: Game_Assets, player_render_scale: f32) {
	texture := assets.librarian_idle
	frame_count := 6
	frame_duration := f32(0.16)
	if librarian.is_walking {
		texture = assets.librarian_run
		frame_count = 8
		frame_duration = f32(0.12)
	}
	frame := int(librarian.animation_time / frame_duration) % frame_count
	visible_tops := LIBRARIAN_RUN_VISIBLE_TOPS
	visible_bottoms := LIBRARIAN_RUN_VISIBLE_BOTTOMS
	visible_top := LIBRARIAN_IDLE_VISIBLE_TOP
	visible_bottom := LIBRARIAN_IDLE_VISIBLE_BOTTOM
	if librarian.is_walking {
		visible_top = visible_tops[frame]
		visible_bottom = visible_bottoms[frame]
	}
	source_x := f32(frame * LIBRARIAN_FRAME_WIDTH)
	source_width := f32(LIBRARIAN_FRAME_WIDTH)
	if librarian.facing_left {
		source_x += source_width
		source_width = -source_width
	}
	visible_height := f32(PLAYER_IDLE_VISIBLE_HEIGHT) * player_render_scale
	scale := visible_height / f32(visible_bottom-visible_top+1)
	height := f32(LIBRARIAN_FRAME_HEIGHT) * scale
	width := f32(LIBRARIAN_FRAME_WIDTH) * scale
	draw_y := librarian.position.y - f32(visible_bottom+1)*scale
	rl.DrawTexturePro(
		texture,
		rl.Rectangle{source_x, 0, source_width, f32(LIBRARIAN_FRAME_HEIGHT)},
		rl.Rectangle{librarian.position.x-width/2, draw_y, width, height},
		{0, 0},
		0,
		rl.WHITE,
	)

	if librarian.speech_time <= 0 {
		return
	}
	lines := LIBRARIAN_LINES
	line := strings.clone_to_cstring(lines[librarian.speech_index], context.temp_allocator)
	text_width := ui_text_width(assets.ui_font, line, 16)
	bubble_width := clamp_f32(text_width+24, 150, 264)
	bubble_height := f32(34)
	bubble_x := librarian.position.x - bubble_width/2
	bubble_y := librarian.position.y - visible_height - bubble_height - 12
	alpha := u8(255)
	if librarian.speech_time < LIBRARIAN_SPEECH_FADE_DURATION {
		alpha = u8(255 * librarian.speech_time / LIBRARIAN_SPEECH_FADE_DURATION)
	}
	background := rl.Color{12, 10, 27, alpha}
	border := rl.Color{205, 178, 113, alpha}
	rl.DrawRectangleRec({bubble_x, bubble_y, bubble_width, bubble_height}, background)
	rl.DrawRectangleLinesEx({bubble_x, bubble_y, bubble_width, bubble_height}, 2, border)
	rl.DrawLine(i32(librarian.position.x), i32(bubble_y+bubble_height), i32(librarian.position.x), i32(bubble_y+bubble_height+8), border)
	ui_text(assets.ui_font, line, i32(bubble_x+12), i32(bubble_y+8), 16, rl.Color{247, 239, 222, alpha})
}

render_book :: proc(game: ^Game_State, book: Book_Entrance, near: bool) {
	row_y := f32(book.id/BOOKS_PER_HALL)*TINY_LIBRARY_BOOK_COLOR_ROW_HEIGHT
	item_config := game.assets.level_item_config
	source_y := row_y + item_config.scroll_closed_source_y
	width := f32(32)
	height := f32(32)
	pulse := f32(0.5+0.5*math.sin(f32(rl.GetTime())*3+f32(book.id)))
	if near {
		source_y = row_y + item_config.scroll_open_source_y
		width = 38
		height = 38
	}
	alpha := u8(16+pulse*18)
	if near {
		alpha = u8(34+pulse*28)
	}
	rl.DrawCircleV(
		book.position,
		17+pulse*4,
		rl.Color{255, 205, 117, alpha},
	)
	source := rl.Rectangle{
		item_config.scroll_source_x,
		source_y,
		item_config.scroll_source_width,
		item_config.scroll_source_height,
	}
	destination := rl.Rectangle{
		book.position.x-width/2,
		book.position.y-height/2,
		width,
		height,
	}
	tint := rl.Color{255, u8(236+pulse*19), u8(199+pulse*38), 255}
	if !book.unlocked {
		tint = rl.Color{175, 168, 158, 255}
	}
	if book.completed {
		tint = rl.Color{184, 255, 201, 255}
	}
	rl.DrawTexturePro(game.assets.tiny_library_assets, source, destination, {0, 0}, 0, tint)
	shine_x := book.position.x+5+math.sin(f32(rl.GetTime())*5+f32(book.id))*7
	shine_y := book.position.y-height/2+5+math.sin(f32(rl.GetTime())*3+f32(book.id))*3
	rl.DrawCircleV({shine_x, shine_y}, 2+pulse, rl.Color{255, 248, 208, u8(65+pulse*90)})
	if near {
		render_book_title_box(game, book, width, height)
	}

	if book.completed {
		label := book_fable_status(game.progression.books[book.id])
		ui_text(game.assets.ui_font, strings.clone_to_cstring(label, context.temp_allocator), i32(book.position.x-52), i32(book.position.y+height/2+5), 13, COLOR_ACCENT)
    }

}

render_book_title_box :: proc(game: ^Game_State, book: Book_Entrance, book_width, book_height: f32) {
	text := strings.clone_to_cstring(book.title, context.temp_allocator)
	text_width := ui_text_width(game.assets.ui_font, text, 16)
	box_width := clamp_f32(text_width+24, 164, 252)
	box_height := f32(34)
	box_x := clamp_f32(book.position.x-box_width/2, 8, WINDOW_WIDTH-box_width-8)
	book_top := book.position.y-book_height/2
	box_y := book_top-box_height-12
	panel := rl.Rectangle{box_x, box_y, box_width, box_height}
	rl.DrawRectangleRec(panel, rl.Color{12, 9, 23, 235})
	rl.DrawRectangleLinesEx(panel, 2, rl.Color{230, 190, 108, 255})
	rl.DrawLine(i32(book.position.x), i32(box_y+box_height), i32(book.position.x), i32(book_top), rl.Color{230, 190, 108, 230})
	ui_text(game.assets.ui_font, text, i32(box_x+12), i32(box_y+9), 16, rl.Color{255, 240, 205, 255})
}
