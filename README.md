# Creative Toolworks — Game Examples

Complete, fully playable Godot 4 arcade games built and verified end-to-end with **[creative-harness](https://github.com/creativetoolworks/creative-harness)**.

- **Website**: [https://creativetoolworks.com](https://creativetoolworks.com)
- **Core Toolchain**: [creativetoolworks/creative-harness](https://github.com/creativetoolworks/creative-harness)

---

## Included Games

| Game | Directory | Highlights | Automated Verification |
|---|---|---|---|
| **Snake Arena Classic** (`贪吃蛇大作战`) | [`snake-arena/`](./snake-arena) | 4 complete modes (Endless, Timed 5:00, 3-Team Battle 5v5v5, Battle Royale shrinking zone), continuous ribbon snake renderer with expressions, Light 4399 & Dark Neon themes, 3 difficulty tiers (Casual / Classic / Hard), 6-skin Workshop, 15 layered SFX & dual BGM, atomic save with recovery. | **72/72** logic assertions & **65/65** real-pixel visual assertions (`0` engine errors) |
| **Gold Miner Classic** (`黄金矿工`) | [`gold-miner/`](./gold-miner) | Multi-level claw physics & weight-scaled hauling, Gold/Diamond/Rock/TNT/Mystery Bag items, between-level Shop (Dynamite, Strength Potion, Lucky Clover), stylized custom sprites & mine backdrop, full victory & restart loop. | **23/23** core visual assertions + **15/15** full victory path assertions (`0` engine errors) |

---

## Real-Pixel Showcase

### Snake Arena Classic (`snake-arena/`)
![Snake Arena Core & Collision](./showcase/snake_arena_core.png)
![Snake Arena Modes (Timed / Team / Royale)](./showcase/snake_arena_modes.png)
![Snake Arena Skin Workshop & Dark Neon Theme](./showcase/snake_arena_shop.png)

### Gold Miner Classic (`gold-miner/`)
![Gold Miner Classic Contact Sheet](./showcase/gold_miner_showcase.jpg)

---

## Play Locally (Godot 4)

```bash
# Play Snake Arena Classic
godot --path snake-arena

# Play Gold Miner Classic
godot --path gold-miner
```

### Controls
- **Snake Arena**: Move Mouse or `WASD` / Arrow Keys to steer (releasing keys keeps your heading) · Hold Left Click / `Space` / bottom-right `⚡ 加速` button to boost · `Esc` to pause.
- **Gold Miner**: `Space` / `Down` / Click to launch claw · `Up` / `W` to throw Dynamite while reeling · `Esc` to pause.

---

## Verify with `creative-harness`

Every game ships with deterministic Godot 4 verification suites in `tests/`:

```bash
# Verify Snake Arena Classic (all 3 test scripts, 72 assertions)
creative-harness verify ./snake-arena --suite --mode logic --seed 42 --json
creative-harness verify ./snake-arena --suite --mode visual --seed 42 --json

# Verify Gold Miner Classic
creative-harness verify ./gold-miner --suite --mode logic --seed 42 --json
```

---

## License

MIT © [Creative Toolworks](https://creativetoolworks.com)
