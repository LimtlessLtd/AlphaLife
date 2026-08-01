# AlphaLife

An endless-runner / clicker / idle hybrid, designed to be as
over-the-top and hyper-stimulating as possible on purpose. There is no
pause button, failure is frequent, and every failure vibrates the phone.
Built to be entirely Gen Alpha / ADHD-brain-coded: brainrot vocabulary,
constant feedback, zero downtime. "67" amiright fellow skibidi toilets?

## Run it

1. Install [Godot 4.x](https://godotengine.org/) if you don't already have it.
2. Open `project.godot`.
3. Press F5 (Run).
4. You'll land on the animated title screen first — tap/click, press any
   key, or hit Enter/Space to jump into the run (`scripts/title_screen.gd`).

## Controls

- **Left / Right** (arrow keys or A/D): switch lanes
- **Up** (arrow key, W, or Space): jump - clears LOW (red) obstacles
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