# SUKUNA vs MAHAGORA - Godot Engine Project

## Platform Choice: Godot Engine
Your system has only **1.3 GB free** disk space. Unreal Engine (~120 GB) and Unity (~40 GB) will not install. Godot Engine (~80 MB single executable) fits and runs on macOS M3 with Apple Silicon support.

## Download Godot
1. Go to https://godotengine.org/download
2. Download **Godot 4.x Standard** (no .NET needed) — ~80 MB `.app`
3. Drag `Godot.app` to `/Applications`
4. Launch Godot -> "Import & Build Project" -> select `GodotSukunaVsMahagora/` folder

## Project Structure
```
GodotSukunaVsMahagora/
  project.godot
  res://scenes/main.tscn          -> Main game scene (Sukuna + Mahagora + UI)
  res://ui/attack_hud.tscn        -> Attack option buttons (Q/W/E/R/F/V)
  res://scripts/
    base_character.gd             -> Shared combat logic (health, domain, fuga)
    sukuna_character.gd           -> Sukuna: cleave, slash, dismantle, hand-to-hand, domain, fuga
    mahagora_character.gd         -> Mahagora: same attack set
    game_manager.gd               -> Story mode chapters
    player_input_handler.gd       -> Key mapping Q/W/E/R/F/V
    attack_data.gd                -> Attack data resource
    combat_settings.gd            -> Cooldowns, domain duration, fuga speed
  res://assets/
    sukuna/                       -> Sukuna textures + FBX/glTF from Blender
    mahagora/                     -> Mahagora textures + FBX/glTF from Blender
    effects/domain/               -> Domain Expansion VFX
    effects/fuga/                 -> Fuga speed VFX
    effects/attacks/              -> Cleave/slash/dismantle/hand-to-hand VFX
    environments/                 -> Landscape backgrounds (from video)
  res/gdextension_interface/      -> C++ GDExtension skeleton (when space allows)
  src/                            -> C++ source files
```

## Controls (exact option mapping)
| Key | Action |
|-----|--------|
| Q   | Cleave (distant AOE slash) |
| W   | Slash (single-target fast) |
| E   | Dismantle (instant cut, high damage) |
| R   | Hand-to-Hand (melee combo) |
| F   | Domain Expansion (Malevolent Shrine) |
| V   | Fuga (burst movement speed) |
| WASD | Move |
| Mouse | Look / aim |

## How to extract exact images from your videos
Install ffmpeg (small, ~5 MB):
```bash
brew install ffmpeg
```
Extract frames at exact timestamps from your 6 `.mov` files:
```bash
ffmpeg -i "Screen Recording ....mov" -ss 00:01:23 -frames:v 1 res://assets/sukuna/sukuna_cleave.png
ffmpeg -i "Screen Recording ....mov" -ss 00:02:10 -frames:v 1 res://assets/sukuna/sukuna_slash.png
ffmpeg -i "Screen Recording ....mov" -ss 00:03:45 -frames:v 1 res://assets/sukuna/sukuna_dismantle.png
ffmpeg -i "Screen Recording ....mov" -ss 00:04:12 -frames:v 1 res://assets/sukuna/sukuna_hand_to_hand.png
ffmpeg -i "Screen Recording ....mov" -ss 00:05:00 -frames:v 1 res://assets/effects/domain/domain_frame.png
ffmpeg -i "Screen Recording ....mov" -ss 00:06:00 -frames:v 1 res://assets/effects/fuga/fuga_frame.png
ffmpeg -i "Screen Recording ....mov" -ss 00:00:30 -frames:v 1 res://assets/environments/landscape.png
```
Import these PNGs into Godot via FileSystem dock (drag & drop). Use them as Sprite2D textures or map onto Blender meshes for exact video likeness.

## Blender Pipeline (Character & Landscape)
Create `.blend` files and export as **glTF 2.0** (Godot-native) or **FBX**:
- `Sukuna.blend` -> export `Sukuna.glb` to `res://assets/sukuna/`
- `Mahagora.blend` -> export `Mahagora.glb` to `res://assets/mahagora/`
- `Landscape.blend` -> export `Landscape.glb` to `res://assets/environments/`
- `Domain.blend` -> export `Domain.glb` to `res://assets/effects/domain/`
- `Fuga.blend` -> export `Fuga.glb` to `res://assets/effects/fuga/`

Blender export: Apply scale/transform before export; Forward = -Z Forward, Up = Y Up (glTF default).

## Assign Assets in Godot Editor
1. Open `res://scenes/main.tscn`
2. Select Sukuna node -> Inspector: drag `sukuna_cleave.png` etc. into animation texture slots
3. Drag domain VFX scene into `domain_vfx` slot, fuga VFX into `fuga_vfx` slot
4. Select Mahagora node -> assign Mahagora assets similarly
5. Select GameManager node -> set total chapters
6. Press **Play** (F5)

## Story Mode
`game_manager.gd` tracks chapters (default 5). Call `start_story_chapter(index)` and `end_story_chapter(bool player_won)` to progress. Sukuna attack options enabled by default.

## C++ GDExtension (optional, when you free space)
`res/gdextension_interface/` and `src/` contain a C++ GDExtension skeleton. Compile when you have Xcode Command Line Tools and ~5 GB free. GDScript version runs without compilation.

## Verify
Open project in Godot -> F5:
- Q/W/E/R -> attack animations play, damage applies, cooldowns enforced
- F -> Domain Expansion (8s, drains cursed energy, VFX spawns)
- V -> Fuga (3× speed for 2s, VFX spawns)
