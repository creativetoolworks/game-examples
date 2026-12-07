# Creative Toolworks — Game Examples

Complete, fully playable Godot 4 arcade games built and verified end-to-end with **[creative-harness](https://github.com/creativetoolworks/creative-harness)**.

- **Play Online**: [https://creativetoolworks.com](https://creativetoolworks.com)
- **Core Toolchain**: [creativetoolworks/creative-harness](https://github.com/creativetoolworks/creative-harness)

---

## Featured Game

### Snake Arena Classic ([`snake-arena/`](./snake-arena))

A complete, commercial-grade tribute to classic arcade snake battles built in Godot 4 (`gl_compatibility`, WebGL2 ready):

- **4 Full Modes**: Endless (classic rectangular arena with 4 real trap corners + 3 pre-grown giant snakes), Timed 5:00 (with 3s respawn & final-10s sprint), 3-Team Battle (5v5v5 Red/Blue/Yellow with friendly-fire immunity, 2,000-point win target & MVP), and Battle Royale (16-snake shrinking poison zone).
- **Continuous Ribbon Renderer & Expressions**: Seamless convex-trapezoid ribbon snakes with specular spine highlights, opening chomp mouth, periodic blinking, boost brows, rosy cheeks, and 6 unlockable skins with live Skin Workshop preview.
- **Dual Themes & 3 Difficulty Tiers**: Switch between Classic Light (warm grid) & Dark Neon (obsidian hex grid), plus Casual / Classic / Hard AI intensity.
- **English Default + Chinese (`EN / 中文`)**: Full live localization across Lobby, HUD, Leaderboard, Banners, Skin Workshop, and End Screens, persisted atomically.
- **Layered Audio & UI Juice**: 15 synthesized SFX & dual BGM (compressed for fast Web delivery), BGM auto-ducking, 3-stage boost loop, and cascading giant-snake death explosions.
- **Deterministic Verification**: Passes **70+ logic assertions** and **real-pixel visual contact sheet checks** with **0 engine errors**.

---

## Real-Pixel Showcase

![Snake Arena Core & Collision](./showcase/snake_arena_core.png)
![Snake Arena Modes (Timed / Team / Royale)](./showcase/snake_arena_modes.png)
![Snake Arena Skin Workshop & Dark Neon Theme](./showcase/snake_arena_shop.png)

---

## Play Locally (Godot 4)

```bash
godot --path snake-arena
```

### Controls
- **Steer**: Move Mouse or `WASD` / Arrow Keys (releasing keys keeps your current heading)
- **Boost**: Hold Left Click / `Space` / bottom-right `⚡ Boost` button
- **Pause**: `Esc`

---

## Verify with `creative-harness`

```bash
# Deterministic logic suite (all 3 test scripts)
creative-harness verify ./snake-arena --suite --mode logic --seed 42 --json

# Real-pixel visual suite with labeled contact sheets
creative-harness verify ./snake-arena --suite --mode visual --seed 42 --json
```

---

## License

MIT © [Creative Toolworks](https://creativetoolworks.com)
