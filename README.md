# NEON SWARM 🔫🛸

A **2D neon arena survival shooter** made entirely with AI, in **Godot 4.7**.

You pilot a tiny ship against endless waves of neon enemies. Collect XP cores, level up,
pick one of three upgrades, and survive — a **boss** shows up every 5th wave.

![icon](icon.svg)

## 🎮 Controls

| Action | Key |
|---|---|
| Move | `WASD` / arrow keys |
| Aim | mouse (you auto-fire) |
| Dash (brief invulnerability) | `SPACE` |
| Pause | `ESC` |
| Mute | `M` |

## 🎁 Releases

Ready-to-play builds are published as **GitHub Releases** — see the
[releases page](https://github.com/typo1creeper/game-by-ai/releases).

| Asset | Platform | How to run |
|---|---|---|
| `neon-swarm-windows.zip` | Windows x86_64 | unzip → double-click `NeonSwarm.exe` |
| `neon-swarm-linux.zip` | Linux x86_64 | unzip → `chmod +x neon_swarm.x86_64 && ./neon_swarm.x86_64` |
| `neon-swarm-web.zip` | Any browser | unzip → `python3 -m http.server` in the folder → open `http://localhost:8000` |

Rebuild everything from source with:

```bash
godot --headless --path . --import
godot --headless --path . --export-release "Web"    build/web/index.html
godot --headless --path . --export-release "Linux"  build/linux/neon_swarm.x86_64
godot --headless --path . --export-release "Windows" build/windows/NeonSwarm.exe
```

## 🕹 Play it

- **In the browser (Web build):** download `neon-swarm-web.zip` from the [latest release](https://github.com/typo1creeper/game-by-ai/releases), unzip it, and serve the folder over HTTP (e.g. `python3 -m http.server`), or just open `index.html`.
- **Desktop:** download `neon-swarm-linux.zip` / `neon-swarm-windows.zip` and run the executable. On Linux you may need `chmod +x neon_swarm.x86_64`.

## 🧪 Run from source

1. Install [Godot 4.7.2](https://godotengine.org/download) (standard build).
2. Open this folder with the Godot editor → it imports automatically.
3. Press **F5** (or click Play).

Command line (headless dev check):

```bash
godot --headless --path . --import          # import assets
godot --headless --path . -s res://tests/parse_all.gd   # parse-check all scripts
godot --headless --path . --quit-after 600 -- --smoke   # smoke test the game
```

## 🎁 Features

- Endless wave survival with scaling difficulty (HP / speed / damage / count)
- 5 enemy types: **Drone**, **Spitter**, **Brute**, **Splitter**, **Boss**
- 10 stackable upgrades: rapid fire, power, multi-shot, piercing, homing, thrusters,
  nanite repair, overclock (crits), gravity well (magnet), shield array
- Dash with i-frames, shield charges, crits, pierce, homing bullets
- Procedurally drawn neon visuals (no image assets), particles, screen shake,
  floating damage numbers, wave banners
- Fully synthesized audio: a chiptune-ish synthwave loop + 12 SFX
  (regenerate with `python3 tools/gen_audio.py`)
- Persistent high score (`user://save.cfg`)
- Pause menu, how-to-play panel, game-over stats screen
- Web / Linux / Windows export presets included

## 🔨 Building / exporting

Open the project in the Godot editor, then **Project ▸ Export**. Export presets for
**Web**, **Linux** and **Windows** are already configured (`export_presets.cfg`).

Headless export (after installing the matching export templates):

```bash
godot --headless --path . --import
godot --headless --path . --export-release "Web" build/web/index.html
godot --headless --path . --export-release "Linux" build/linux/neon_swarm.x86_64
godot --headless --path . --export-release "Windows" build/windows/NeonSwarm.exe
```

`ci/export.yml` is a ready-to-use GitHub Actions workflow that installs Godot,
imports, runs a headless smoke test, and exports all three platforms. To enable it,
move it to `.github/workflows/export.yml` in your fork (the AI bot that made this
project couldn't push workflow files, so it ships in `ci/` instead).

## 🗺 Project layout

```
scenes/          # .tscn scenes (menu, game, game over, entities)
scripts/         # GDScript (autoloads, game logic, UI, entities)
assets/audio/    # generated WAV files
tools/           # gen_audio.py — synthesizes all audio · serve_web.py — preview server
tests/           # parse_all.gd — CI parse checker
ci/export.yml    # GitHub Actions workflow (move to .github/workflows/ to enable)
```

## 🤖 Credits

Made by an AI agent with zero hand-authored art or audio assets.
Everything — code, art (procedural), music and SFX (synthesized) — was generated
as part of this project.

License: MIT (see below).
