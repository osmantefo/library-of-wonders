package main

import "core:strings"
import rl "vendor:raylib"

TINY_LIBRARY_BOOK_COLOR_ROW_HEIGHT :: f32(54)
LOBBY_STONE_BORDER_SOURCE_HEIGHT :: f32(60)
LOBBY_STONE_BORDER_HEIGHT :: f32(40)

TINY_LIBRARY_CHAIR_SOURCE :: rl.Rectangle{196, 0, 40, 64}
TINY_LIBRARY_DESK_SOURCE :: rl.Rectangle{196, 108, 48, 40}
TINY_LIBRARY_BOOK_STACK_SOURCE :: rl.Rectangle{196, 184, 48, 40}

render_lobby_furniture :: proc(assets: Game_Assets, floor_y: f32) {
	texture := assets.tiny_library_assets
	rl.DrawTexturePro(
		texture,
		TINY_LIBRARY_CHAIR_SOURCE,
		rl.Rectangle{628, floor_y-78, 50, 78},
		{0, 0},
		0,
		rl.WHITE,
	)
	rl.DrawTexturePro(
		texture,
		TINY_LIBRARY_DESK_SOURCE,
		rl.Rectangle{680, floor_y-80, 96, 80},
		{0, 0},
		0,
		rl.WHITE,
	)
	rl.DrawTexturePro(
		texture,
		TINY_LIBRARY_BOOK_STACK_SOURCE,
		rl.Rectangle{698, floor_y-126, 60, 50},
		{0, 0},
		0,
		rl.WHITE,
	)
}

render_second_floor_lip :: proc(background: rl.Texture2D, floor_y: f32) {
	rl.DrawTexturePro(
		background,
		rl.Rectangle{0, 0, f32(background.width), LOBBY_STONE_BORDER_SOURCE_HEIGHT},
		rl.Rectangle{0, floor_y, WINDOW_WIDTH, LOBBY_STONE_BORDER_HEIGHT},
		{0, 0},
		0,
		rl.WHITE,
	)
}

render_lobby_label_box :: proc(font: rl.Font, text: cstring, bounds: rl.Rectangle, size: i32, color: rl.Color) {
	background := rl.Color{12, 10, 27, 235}
	border := rl.Color{205, 178, 113, 255}
	rl.DrawRectangleRec(bounds, background)
	rl.DrawRectangleLinesEx(bounds, 2, border)
	text_y := i32(bounds.y+(bounds.height-f32(size))/2)
	ui_text(font, text, i32(bounds.x+12), text_y, size, color)
}

render_book_info_panel :: proc(game: ^Game_State, book: Book_Entrance) {
	panel := rl.Rectangle{22, f32(WINDOW_HEIGHT-154), 650, 66}
	rl.DrawRectangleRec(panel, rl.Color{12, 9, 23, 228})
	rl.DrawRectangleLinesEx(panel, 2, rl.Color{230, 190, 108, 255})
	ui_text(
		game.assets.ui_font,
		strings.clone_to_cstring(book.title, context.temp_allocator),
		i32(panel.x+12),
		i32(panel.y+7),
		18,
		rl.Color{255, 240, 205, 255},
	)
	ui_text(
		game.assets.ui_font,
		strings.clone_to_cstring(book.subtitle, context.temp_allocator),
		i32(panel.x+12),
		i32(panel.y+35),
		14,
		rl.Color{213, 203, 185, 255},
	)
}
