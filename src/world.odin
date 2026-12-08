package main

import rl "vendor:raylib"

HALL_COUNT :: 3
ROOM_COUNT :: HALL_COUNT + 1
FLOOR_COUNT :: 2
BOOKS_PER_HALL :: 2
LIBRARY_FLOOR_Y :: f32(WINDOW_HEIGHT) - 70
LIBRARY_BACKGROUND_GROUND_Y :: f32(WINDOW_HEIGHT) - 50
LIBRARY_GROUND_OFFSET :: LIBRARY_BACKGROUND_GROUND_Y - LIBRARY_FLOOR_Y

HALL_NAMES :: [HALL_COUNT]string{
    "Fiction and Literature",
    "History and Geography",
    "Science and Nature",
}

HALL_COLORS :: [HALL_COUNT]rl.Color{
    {37, 32, 61, 255},
    {43, 34, 51, 255},
    {29, 43, 57, 255},
}

Room :: struct {
    name:       string,
    color:      rl.Color,
    is_lobby:   bool,
    left_room:  int,
    right_room: int,
    floor_y:    [FLOOR_COUNT]f32,
    floor_count: int,
    stairs:     [FLOOR_COUNT-1]Staircase,
    book_ids:   [2]int,
    book_count: int,
}

Staircase :: struct {
    lower_x: f32,
    upper_x: f32,
}

World :: struct {
    rooms: []Room,
    books: []Book_Entrance,
}

HALL_BOOK_TITLES :: [HALL_COUNT][BOOKS_PER_HALL]string{
    {"The Clockwork Orchard", "The Buried Kingdom"},
    {"Atlas of Empires", "The Cartographer's Chronicle"},
    {"Field Guide to Impossible Beasts", "The Greenhouse at World's End"},
}

HALL_BOOK_DESCRIPTIONS :: [HALL_COUNT][BOOKS_PER_HALL]string{
    {"Explore a garden of brass trees and broken timepieces.", "Cross sun-baked ruins and descend into a kingdom hidden beneath the sands."},
    {"Trace the rise and fall of kingdoms lost to time.", "Follow the maps drawn by a restless royal historian."},
    {"Meet creatures found only in unfinished stories.", "Discover a garden growing beyond the edge of the world."},
}

HALL_STAIRS :: [HALL_COUNT]Staircase{
    {lower_x = 300, upper_x = 455},
    {lower_x = 1000, upper_x = 845},
    {lower_x = 960, upper_x = 1115},
}

HALL_BOOK_POSITIONS :: [HALL_COUNT][BOOKS_PER_HALL]rl.Vector2{
    {rl.Vector2{765, 550}, rl.Vector2{715, 250}},
    {rl.Vector2{1090, 550}, rl.Vector2{1080, 250}},
    {rl.Vector2{390, 550}, rl.Vector2{390, 250}},
}

create_world :: proc() -> World {
    hall_names := HALL_NAMES
    hall_colors := HALL_COLORS
    hall_book_titles := HALL_BOOK_TITLES
    hall_book_descriptions := HALL_BOOK_DESCRIPTIONS
    hall_stairs := HALL_STAIRS
	hall_book_positions := HALL_BOOK_POSITIONS
    rooms := make([]Room, ROOM_COUNT, allocator=context.allocator)
    books := make([]Book_Entrance, HALL_COUNT * BOOKS_PER_HALL, allocator=context.allocator)

    rooms[0] = Room{
        name = "The Grand Lobby",
        color = rl.Color{28, 25, 45, 255},
        is_lobby = true,
        left_room = 1,
        right_room = HALL_COUNT,
        floor_y = {LIBRARY_FLOOR_Y, 0},
        floor_count = 1,
    }

    for hall in 0..<HALL_COUNT {
        room_index := hall + 1
        left_room := room_index + 1
        if room_index == HALL_COUNT {
            left_room = 0
        }
        right_room := room_index - 1
        if room_index == 1 {
            right_room = 0
        }

        room := Room{
            name = hall_names[hall],
            color = hall_colors[hall],
            left_room = left_room,
            right_room = right_room,
            floor_y = {LIBRARY_FLOOR_Y, 320},
            floor_count = FLOOR_COUNT,
            stairs = {hall_stairs[hall]},
            book_count = BOOKS_PER_HALL,
        }

        first_book_id := hall * BOOKS_PER_HALL
        room.book_ids[0] = first_book_id
        room.book_ids[1] = first_book_id + 1
        rooms[room_index] = room

        books[first_book_id] = Book_Entrance{
            id = first_book_id,
            room_id = room_index,
            floor_index = 0,
            title = hall_book_titles[hall][0],
            subtitle = hall_book_descriptions[hall][0],
            position = hall_book_positions[hall][0],
            level_id = first_book_id,
            unlocked = true,
        }
        books[first_book_id + 1] = Book_Entrance{
            id = first_book_id + 1,
            room_id = room_index,
            floor_index = 1,
            title = hall_book_titles[hall][1],
            subtitle = hall_book_descriptions[hall][1],
            position = hall_book_positions[hall][1],
            level_id = first_book_id + 1,
            unlocked = true,
        }
    }

    return World{rooms = rooms, books = books}
}
