# Snake Arena Classic (贪吃蛇大作战 完整版) — Design Plan

## Complete Modes (All 4 Authentic 4399 Modes)
1. **Endless (`endless`)**: 16 snakes total (1 player + 15 AI), continuous AI replenishment, chase record length & kills.
2. **Timed 5:00 (`timed`)**: Authentic 4399 5-minute countdown. Death triggers 3s respawn with 3s spawn shield so players compete until 00:00 for Gold/Silver/Bronze podium trophies + bonus coins.
3. **Team Battle (`team`)**: Red / Blue / Yellow 3 teams (5v5v5 = 15 snakes, 3:00). Authentic friendly-body collision immunity allows cooperative encirclement. Live team score bars and winning-team coin bonus.
4. **Battle Royale (`royale`)**: 16 snakes, multi-stage shrinking poison ring (`1480 -> 1020 -> 640 -> 300 -> 90`), heavy mass drain outside ring leading to elimination until 1 survivor wins.

## Core Simulation Rules
- **No self-collision**: crossing your own tail never kills you.
- **Simultaneous contact resolution**: all wall, enemy-body, head-to-head, and poison eliminations are collected in a single pass before applying deaths/corpses/credits (100% entity-order independent).
- **Swept head capsules + spatial hash grid** (`cell_size = 96.0`) prevent high-speed boost tunneling.
- **Size-scaled handling**: thickness grows smoothly with mass; turn speed scales down slightly as snakes become giants so nimble small snakes can cut off giants and escape.
- **Boost**: 1.88x speed, drains mass above minimum floor (`30.0`), drops glowing tail crumbs, emits speed aura & trail particles.
- **Power-ups**: Magnet (curved suction into mouth), 2x Energy (double mass gain), Energy Shield (survive enemy body impact).
- **Progression & Save**: 6 original skins in a live-animated Skin Workshop, earned coins, per-mode best records, mute preference persisted atomically to `user://snake_arena_save.json` with corrupt-save fallback.
