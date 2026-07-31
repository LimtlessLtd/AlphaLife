# AlphaLife

An endless-runner / clicker / idle-game hybrid, designed to be as
over-the-top and hyper-stimulating as possible on purpose. There is no
pause button, failure is frequent, and every failure buzzes the phone.
Built to be entirely Gen Alpha / ADHD-brain-coded: brainrot vocabulary,
constant feedback, zero downtime.

## Run it

1. Install [Godot 4.x](https://godotengine.org/) if you don't already have it.
2. Open `project.godot`.
3. Press F5 (Run).
4. You'll land on the animated title screen first — tap/click, press any
   key, or hit Enter/Space to jump into the run (`scripts/title_screen.gd`).

## Controls

- **Left / Right** (arrow keys or A/D): switch lanes
- **Up** (arrow key, W, or Space): jump - clears LOW (red) obstacles
- **Down** (arrow key or S): slide - ducks under HIGH (blue) obstacles
- Touch: swipe left/right/up/down does the same
- **Tap/click the runner** (a short tap, or any mouse click): the literal
  "cookie clicker" action - a small direct Aura bonus that also feeds your
  combo, on top of (not instead of) lane pickups
- Gold star coins: walk into their lane to collect them

## The loop

- You run forever, in 3 lanes, speeding up fast (difficulty ramps hard in
  the first ~40 seconds, then keeps climbing to its cap).
- Aura pickups *and* tapping/clicking the runner both build one shared
  combo (fast, frequent, unforgiving - like a clicker's click-speed combo):
  every pickup or tap pops a sound blip, a particle burst, and a floating
  phrase; every 5th combo step slams a huge phrase across the screen with
  an escalating shake/flash/jingle that gets more intense the higher the
  combo climbs (tune via `COMBO_MILESTONE_STEP`/`TAP_BONUS` in `main.gd`).
- Missing an obstacle resets your combo, costs Aura, flashes the screen
  red, shakes the camera, bursts particles, slams a roast phrase across
  the screen, plays a buzzer, and calls `Input.vibrate_handheld()`.
- Spend Aura in the always-available SHOP overlay (top-left) on idle
  generators that keep producing Aura/sec even while you're running - the
  SHOP button itself pulses whenever you can afford something, and every
  row live-updates while the panel is open (no need to close/reopen it to
  see newly-affordable upgrades).
- **There is no pause.** Opening the shop, achievement toasts, fail
  feedback - none of it stops the game loop (`get_tree().paused` is never
  set to `true` anywhere in this project, on purpose).

## What's original vs. placeholder

- Runner/obstacle/pickup/generator art is hand-authored flat-vector SVG
  (`assets/sprites/`), rasterized by Godot's own SVG importer - original
  geometric designs, not lifted meme art. Swap any file in that folder for
  real art any time; the scripts just `load()` whatever's at that path.
- Generator names ("Ohio Rizzler", "Sigma Goblin", ...) and phrases
  (`scripts/generators.gd`, `scripts/phrases.gd`) are original,
  brainrot-vocabulary jokes - not lifted meme characters or trademarked
  names/art, so there's no IP risk bundled into the repo. Extend the
  arrays in those two files with your own lines any time; no other code
  needs to change.
- `assets/sounds/` is empty and unused - all current SFX (pickup blip,
  combo-milestone jingle, fail buzzer, purchase chime, achievement chime)
  are synthesized as raw PCM at runtime in `scripts/sfx.gd`, so there's no
  bundled audio and no ripped meme-clip risk. Swap in real `.wav`/`.ogg`
  files by pointing an `AudioStreamPlayer.stream` at them instead of
  `SFX._build(...)` whenever you want mixed/mastered SFX or music.

## Known limitations

- Headless-validated, not hands-on-controller-tested: every system (spawn/
  hit-resolution, fail feedback, tap-to-click, shop purchases, save/load,
  achievements) has been run and exercised via Godot's command line with
  zero script errors, but nobody has actually played it with a keyboard/
  touchscreen yet. Report back what feels off (too easy/hard, obstacle
  density, a visual glitch) and it can be tuned from your description.
- **True haptic vibration is mobile-only.** `Input.vibrate_handheld()`
  only does anything once you export to Android/iOS. On desktop, fails
  fake the "phone buzzed" feeling with a hard screen-shake + red flash,
  plus real controller rumble if a gamepad is connected.
- Single fixed window size assumption (lanes/HUD positions are computed
  once from the viewport size at startup) - resizing the window mid-run
  won't reflow anything.
- Save file: `user://save.json` (Godot's per-user data dir), autosaved
  every 10 seconds. Delete it to reset progress.
