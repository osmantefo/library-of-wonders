## Project

Library of Wonders grew from a small idea I had, into the current dark-fantasy platformer with a library hub, six storybook levels, a knight with a broad set of movement animations, enemies, optional boss rooms, music and sound effects, bookmarks, and saved Fable progress. The most important goal was making the library feel like a place worth returning to, while making each book feel like a separate adventure.

## Three things that went well

### 1. Finding and integrating useful free assets

I really benefited from finding freely usable art and audio packs for the player, enemies, environments, library props, UI, and sound effects. The knight pack gave the player a much more expressive move set than the initial placeholder. Enemy and boss packs supplied distinct visual identities, which made it possible to give the books their own character instead of relying on one repeated enemy. Building around data files for enemy animation clips and tuning made it easier to connect those assets to behavior.

### 2. Establishing asset loading, rendering, and level structure

Getting backgrounds, platforms, characters, and effects to load and layer correctly was a great part of the work. The game moved from a single corridor toward six themed books with separate enemy rosters, different boss rooms, and lower passage routes. Data-driven definitions helped keep creature sprite dimensions, animation clips, hit counts, and attack ranges consistent. Automated tests now exercise all six books and several previously fragile transitions.

The process also exposed how tightly asset dimensions and collision geometry are connected. Animated sprites can look as if they float or split apart when a sheet is interpreted with the wrong frame dimensions or anchor. Fixing those problems required treating loading, animation, rendering scale, ground placement, and collision as one system instead of adjusting only the image.

### 3. Finding a distinctive library aesthetic

The strongest visual result is the contrast between a quiet, inviting archive and the hostile worlds inside its books. The haunted-library backgrounds, shelves, lit books, furniture, librarian, labels, and framed UI helped establish a recognizable hub. The book interactions make the fiction visible: a story is not just selected from a generic list; it is physically shelved in the library and opened by the player.

## Three things that did not go as well

### 1. Making the game fun took longer than adding features

Adding animations and enemies did not automatically make the game engaging. Early encounters could feel too easy, too punishing, or confusing because attacks lacked clear timing and the player could take damage simply by touching a boss. The game needed repeated tuning of attack windups, hit ranges, invulnerability, boss phases, player movement, and health feedback. A future version should prioritize a small number of well-tested encounters before adding more content.

### 2. Level construction and traversal were difficult to reason

Combining layered backgrounds, platforms, pits, vertical shafts, lower passages, camera movement, and boss-room entrances created edge cases that were difficult to see from code alone. Some passages initially had no reliable route back up, and some borders let the player fall out of the playable area. The map assets were useful references, but the final level representation still needed careful code-side collision and transition handling. Future changes should make traversal rules more visual and authorable, and test every entrance and exit as a round trip.

### 3. Balancing enemies was a constant challenge

Enemy size, animation speed, hit count, attack range, and damage all affect the perceived difficulty. A one-hit creature should not be as threatening as a large multi-hit golem, while bosses need clear attack tells and enough downtime for the player to respond. Tuning a value in isolation often created a different problem elsewhere. Data-driven profiles and tests improved consistency, but they cannot replace human playtests across different skill levels.

## Known issues and release risks

- No current crash or progression blocker was reproduced by the automated tests.
- Several older playtest observations need an explicit manual re-check: roll behavior over pits, collision around lower passages.
- The last book map bounds can ocasionally still glitch and not render properly.

## AI disclosure

AI assistants were used during development for various resons like debugging, asset integration, balancing suggestions, test planning, and documentation. The Attribution logs identify Antigravity/Gemini assistance and when it was used.