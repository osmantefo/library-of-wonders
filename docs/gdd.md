# Library of Wonders - Game Design Document

### Student Name: Abdellatif Osman

### Student ID: 100871671

### Date: 9/25/2026

### Class: CSCI 4160U Game Development

### Repository Link: https://github.com/osmantefo/library-of-wonders

# Description

Description: A platformer game set in a magical library.



# Core Gameplay Loop

The Gameplay Loop: The player sorts books across the different halls of the library. Each book is a platforming level the player explores the area of the book, solve puzzles, and collect items and different relics while exploring. After a number of books, the players fights a floor boss and makes use of their collection of items to unlock more halls and progress forward until he opens the library.



Primary Mechanics: Exploration and puzzle solving. Metroidvania platforming, items collection and progress in separate levels.



Secondary Mechanics: Moving between multiple rooms "library halls" and progressive unlock of more rooms and floors. A boss fight after a set number of levels are complete.



Tertiary Mechanics: Card Deck building for a card boss fight. Skill tree, progression buffs and obtainable skills of sort



# MDA Framework

Mechanics: Linear progression but with player freedom to decide what order to progress in. Hidden rooms. Optional puzzles that might yield secret items or traps instead. Fake items.



Dynamics: PLayers explore different rooms and levels. Solve puzzles and collect items. Track progression and their collection completion. Hoarding of exploration items. Replaying levels to find missing items or spending more time to find secret rooms and puzzles in a level.



Aesthetics: A sense of freedom when picking levels or just roaming the main library. Discovery and exploration during different levels being like an adventure.



# Player Experience

How should they feel? (Incorporate Leblanc’s Taxonomy of pleasures): Fantasy of being a magical librarian. Discovery and Immersion in the different levels to explore. Feel challenged when fighting a floor boss.



Game Inspirations: Castlevania Symphony of the night, Sonic generations, Yugioh Master Duel, The Talos Principle, Library of Ruina



Non-Game Inspirations: A library that has books named after everyone that has died, and opening someone's book makes you experience their life from ReZero



Genre: Metroidvania, Platformer, Puzzle, Deck Builder



Target Audience (Incorporate Bartle’s Taxonomy): Explorers and Achievers



Progression Over Time: Unlocking more rooms, collecting more relics and cards. Clearing more missions to reach floor bosses until fully unlocking the library.



Themes: Fantasy, Adventure



Platform \& Tools: PC, Odin, Raylib



Anything else unusual that needs explaining (if applicable):


# Architecture

## Runtime flow

`main.odin` locates the project data, initializes Raylib, loads JSON settings and graphics/audio resources, constructs `Game_State`, and then updates and renders once per frame. `game_state.odin` owns the active screen and delegates to the title, lobby, or book-level systems. Resource cleanup happens when the main procedure exits.

The hub's room, book, and stair connections are defined in `world.odin`; `lobby.odin` handles movement, floor changes, interactions, and librarian behavior. `lobby_decor.odin` supplies visual dressing and book/hall information panels. The six book layouts and optional boss rooms are defined in `level.odin`, while `level_flow.odin` handles checkpoints, pause/results states, respawn, and completion.

## Gameplay systems

- **Player:** `player.odin` selects animations and draws the character. `platformer.odin` applies movement, jump assistance, attack timing, and hit resolution. `platformer_physics.odin` handles platforms, pits, shafts, lower passages, and themed ground. `player_health.odin` owns health changes, siphon feedback, and the HUD.
- **Enemies:** `creature_data.odin` loads creature profiles and per-book rosters. `enemy.odin` manages enemy/projectile state, collision, death, and drawing. `enemy_ai.odin` updates normal enemy decisions and boss-specific phases and attacks.
- **Progression:** `progression.odin` records cleared books and written Fables in `save/progression.json`. A new game resets that data.
- **Audio and UI:** `audio.odin` selects music by screen/book/boss state and maps action cues to sound effects. `ui.odin` and `rules.odin` provide shared text, dimensions, and colors.

## Data ownership

Player and enemy tuning, sprite paths, animation clips, and enemy placements live in JSON under `data/`. The overall library layout, book-level geometry, and some encounter rules remain Odin code. `world_test.odin` checks the important contracts across those systems; it is a test file, not part of the runtime loop.