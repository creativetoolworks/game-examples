# Gold Miner Classic (2 Levels + Inter-Level Shop) — Design Plan

## Core Gameplay Loop
- **Viewport**: `800x480` (landscape classic mine layout: top sky/miner surface `y: 0..108`, rich underground mine `y: 108..480`).
- **Controls**:
  - `fire_hook` (`Space`, `Down`, `S`, or click on mine area): launch the swinging claw along its current angle.
  - `use_dynamite` (`Up`, `W`, `E`, or click HUD `DynamiteButton`): while reeling in a grabbed item, blow it up instantly and retract at fast empty speed.
- **Claw Physics**:
  - Swings smoothly between `-72°` and `+72°` around the winch pivot `(400, 96)` at `88°/s`.
  - Extends at `420 px/s`; hitting viewport boundary retracts empty at `540 px/s`.
  - Grabbing an item attaches it to the claw tip and retracts at `base_speed / item.weight` (multiplied by `1.8x` if Strength Drink is active).
- **Mine Items**:
  - `gold_big`: value `$500`, weight `4.0` (heavy, slow reel), radius `28`
  - `gold_med`: value `$250`, weight `2.4`, radius `20`
  - `gold_small`: value `$100`, weight `1.3`, radius `14`
  - `stone`: value `$20`, weight `4.8` (very heavy trap!), radius `24`
  - `diamond`: value `$600`, weight `1.0` (fast & precious!), radius `13`
  - `tnt`: value `$1`, weight `1.0` — on grab, immediately detonates in `115px` blast radius, destroying nearby items/stones with an expanding flash ring and retracts empty!
- **Progression & Win/Lose**:
  - **Level 1**: Target `$650`, Timer `60s`. Clearing target when timer expires (or clearing all valuable items early once target met) opens **Inter-Level Shop**.
  - **Inter-Level Shop**:
    - **Strength Drink** (`$200`): `1.8x` reel speed during Level 2 (`strength_active = true`).
    - **Dynamite** (`$150`, stackable): `+1` dynamite to destroy unwanted heavy rocks mid-reel.
    - **Next Level** button starts Level 2 carrying over remaining money & purchased items.
  - **Level 2**: Target `$1650`, Timer `60s`, richer diamond + TNT + rock layout. Reaching target finishes the run with **VICTORY!**; running out of time below target enters **GAME OVER**.
  - **Restart**: Resets `level = 1`, `money = 0`, `dynamite = 0`, `strength_active = false`, `run_count += 1`, and rebuilds Level 1 cleanly.

## Verification Invariants
1. Title screen renders cleanly with zero HUD/panel overlap; real GUI click on `StartButton` starts Level 1.
2. Aiming and firing the claw grabs `BigGold` -> reels back -> credits exact `+$500` with popup feedback.
3. Grabbing `TNT` detonates nearby rocks/items and returns claw cleanly without getting stuck.
4. Reaching Level 1 target and completing level transitions to `shop` phase.
5. In `shop`, real GUI clicks buy `Strength Drink` (`-$200`) and `Dynamite` (`-$150`), updating balances accurately and disabling already-bought Strength Drink.
6. Clicking `NextLevelButton` enters Level 2 with `strength_active == true` and `dynamite == 1`; using dynamite while reeling a heavy rock destroys the rock and decrements `dynamite` to `0`.
7. Running out of time below target enters `game_over`; clicking `RestartButton` resets all money, items, level, and entities cleanly.
