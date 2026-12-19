# Tile Toy

A sliding tile puzzle app styled as the plastic sliding tile toy. This glossary fixes the words used for the board, for what the player does on it, and for the units the app counts.

## Language

### Play

**Slide**:
One player action that moves one tile next to the empty space into it. A tile further along that row or column waits until the tiles between have moved.
_Avoid_: Move (as an action), swipe, step

**Move**:
One tile shifting one cell. It is the only unit for the move counter, for Par and for Shuffle length. Every Slide is one Move.
_Avoid_: Step, turn

**Parking slot**:
The cell outside the grid, directly above the top-right cell, where the Parked tile waits. It is display only, not part of the board state.
_Avoid_: Free cell, spare cell, hole

**Parked tile**:
The picture's top-right piece while it waits in the Parking slot. A Puzzle starts with it already parked. When every other tile is home it slides into the top-right cell on its own. That is not a Move, so it changes no Move count, Par or Undo.
_Avoid_: Missing tile, spare tile

**Shell style**:
The look of the plastic shell the player picks: plain Yellow, one of the four patterned shells (Polka dots, Stripes, Checks, Waves) or Transparent. Every style but Yellow is unlocked by playing.
_Avoid_: Shell color, skin, theme

**Shuffle**:
The seeded random walk of Moves that turns the solved board into the starting board of a Puzzle.
_Avoid_: Scramble, mix

### What is played

**Puzzle**:
An image, a board size, a seed and a Shuffle length, which together fully determine the starting board.
_Avoid_: Game, board, level

**Photo**:
The player's own image, cropped to a square, used as the picture of a Puzzle in My Photos.
_Avoid_: Picture (any Puzzle's image), image

**Level**:
A Puzzle with an id and a Par, listed in a Mode's level list.
_Avoid_: Stage, puzzle

**Par**:
The reference number of Moves for a Level, against which stars are awarded.
_Avoid_: Target, optimal

**Game**:
One play-through of one Puzzle, carrying its Moves, its time and its Slide history.
_Avoid_: Session, run, attempt; also "the game" for the product, which is "the app"

**Mode**:
One of the ways to reach a Puzzle from Home: Journey, Daily Puzzle, My Photos or Quick play. Each Mode keeps at most one unfinished Game.
_Avoid_: Style, variant

### Progress and help

**My Collection**:
The Photos the player has turned into Puzzles, kept on the device with their best Moves and best time per board size. The free version adds one new Photo per calendar date.
_Avoid_: Gallery, album (an album belongs to the Toy Box)

**Album**:
A themed set of pictures in the Toy Box: five Journey albums of 8 images each, and the Daily album of 30. An image is solved once a Level with it has a star, or its Daily Puzzle was solved on a date.
_Avoid_: Stage, gallery

**Stage**:
A group of Journey Levels that share one board size. It is finished when every Level in it has at least one star.
_Avoid_: Album, world, chapter

**Streak**:
The number of consecutive calendar days on which the Daily Puzzle was solved or covered by a Streak freeze.

**Streak freeze**:
A token that covers one missed day so the Streak does not reset.
_Avoid_: Shield, pass

**Hint**:
A guided run of consecutive Slides suggested by the solver, spent from the player's daily allowance.
_Avoid_: Tip (a line of advice), Pointer (the First Game's free guide), help

**First Game**:
The 3x3 Game the app opens on its first launch, shuffled 6 Moves, where the Pointer shows every Slide. It is never saved, earns nothing, and is played only once.
_Avoid_: Tutorial, onboarding, guided game

**Pointer**:
The hand in the First Game that points at the next Slide of a shortest solution and follows the player when they slide elsewhere. Unlike a Hint it is free and always on.
_Avoid_: Hint, guide, cursor

**Tip**:
One line of advice about how to play, shown in a bubble. It never chooses a Slide.
_Avoid_: Hint, message, help

**Stuck**:
A Game that has gone 3 minutes of play time without the grid tiles at home (the empty space and the Parked tile not counted) exceeding their best so far in that Game. It happens at most once a Game, and a Tip then suggests the Hint button.
_Avoid_: blocked, frustrated

**Reminder**:
A notification the device shows by itself 1, 3, 7 or 14 days after the player last opened the app: a new Daily Puzzle is ready, or the Streak is at risk. Reminders are off until the player turns them on, and opening the app starts the days again.
_Avoid_: Push notification, alert, nudge

**Session**:
A stretch of app use that ends once the app has stayed in the background for more than 30 minutes.
_Avoid_: Game, visit

### Purchases

**Full Version**:
The one-time purchase that removes interstitial ads, lifts the daily limits on Hints and new Photos, and unlocks the Transparent shell. Once granted on the device it is never taken back.
_Avoid_: Premium, Pro

**Shop**:
The screen, opened from Home, that sells the Full Version and offers Restore Purchases.
_Avoid_: Store (the app store itself)
