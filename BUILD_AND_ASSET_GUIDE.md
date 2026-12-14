# SUKUNA vs MAHAGORA - Game Project

## Overview
Unreal Engine 5 C++ project implementing:
- Sukuna & Mahagora playable characters
- Separate attack options: Cleave, Slash, Dismantle, Hand-to-Hand
- Domain Expansion (Malevolent Shrine) & Fuga movement
- Story Mode with chapters
- Input mapping (Q/W/E/R/F/V)
- Niagara VFX placeholders for domain & fuga

## Project Structure
```
SukunaVsMahagora/
  Source/SukunaVsMahagora/
    Public/         -> Headers
    Private/        -> Implementations
  Content/
    Characters/Sukuna/
    Characters/Mahagora/
    Environments/        <- landscape images / levels
    Effects/Domain/      <- domain VFX
    Effects/Fuga/        <- fuga VFX
    Effects/Attacks/     <- cleave/slash/dismantle VFX
    Animations/          <- Blender FBX animations
    UI/                  <- attack option buttons
    Story/               <- story cutscenes
  Config/DefaultInput.ini
  Blender/               <- Blender source files (.blend)
```

## Extracting Images from Your Videos
No ffmpeg/game engine is installed on this machine, so I could not extract frames directly. To get exact images/actions from your `.mov` files:

1. **Install ffmpeg** (macOS): `brew install ffmpeg`
2. **Extract frames** at the exact timestamps you want:
   ```bash
   ffmpeg -i "Screen Recording ....mov" -ss 00:01:23 -frames:v 1 frame_sukuna_cleave.png
   ffmpeg -i "Screen Recording ....mov" -ss 00:02:10 -frames:v 1 frame_landscape.png
   ffmpeg -i "Screen Recording ....mov" -ss 00:03:45 -frames:v 1 frame_domain.png
   ffmpeg -i "Screen Recording ....mov" -ss 00:04:12 -frames:v 1 frame_fuga.png
   ```
3. Import the PNGs into Unreal via Content Browser -> Import.
4. Use them as textures/sprites or project them onto Blender meshes for exact likeness.

## Blender Pipeline (Character & Landscape)
Inside `Blender/` folder, create `.blend` files:
- `Sukuna.blend` - model + rig, export `Sukuna.fbx` to `Content/Characters/Sukuna/`
- `Mahagora.blend` - model + rig, export `Mahagora.fbx` to `Content/Characters/Mahagora/`
- `Landscape.blend` - environment, export as FBX to `Content/Environments/`
- `Domain.blend` - domain VFX mesh, export to `Content/Effects/Domain/`
- `Fuga.blend` - speed trail mesh, export to `Content/Effects/Fuga/`

Animation exports (FBX):
- `Anim_Cleave.fbx`, `Anim_Slash.fbx`, `Anim_Dismantle.fbx`, `Anim_HandToHand.fbx`
- `Anim_Domain.fbx`, `Anim_Fuga.fbx`

Set Blender FBX export: Forward = -X Forward, Up = Z Up; apply scale/transform before export.

## Unreal Engine Setup
1. Install Unreal Engine 5.3+ from Epic Games Launcher.
2. Copy `SukunaVsMahagora/` folder into your Unreal Projects directory.
3. Right-click `SukunaVsMahagora.uproject` -> "Generate Visual Studio project files" (or open in UE editor, it will prompt to build).
4. Build in Development Editor.
5. Import extracted video frames + FBX animations into Content folders.
6. Create Anim Blueprints for Sukuna/Mahagora, assign attack montages to `AttackDatabase` in `UCombatSettings` (Details panel in editor).
7. Create a new Level, place `SukunaCharacter` and `MahagoraCharacter`, set `AStoryGameMode` as the GameMode.
8. Create UMG UI with 6 buttons mapped to Q/W/E/R/F/V:
   - Q = Cleave, W = Slash, E = Dismantle, R = Hand-to-Hand, F = Domain, V = Fuga
9. Press Play. Each button triggers its exact attack; Domain & Fuga trigger VFX + state changes.

## Controls
| Key | Action |
|-----|--------|
| Q   | Cleave (distant AOE slash) |
| W   | Slash (single target fast) |
| E   | Dismantle (instant cut, high dmg) |
| R   | Hand-to-Hand (melee combo) |
| F   | Domain Expansion |
| V   | Fuga (burst speed) |
| WASD | Move |
| Mouse | Look |

## How Each Option Works (C++ already wired)
- `ASukunaCharacter::Cleave()/Slash()/Dismantle()/HandToHand()` -> `PerformAttack(EAttackType::*)` -> plays animation montage, applies damage via `UAttackComponent`, enforces per-attack cooldown.
- `DomainExpansion_MalevolentShrine()` -> sets `bDomainActive`, spawns domain Niagara VFX, drains 200 cursed energy, lasts 8s.
- `Fuga()` -> sets `bFugaActive`, triples walk speed, spawns fuga VFX, drains 100 cursed energy, lasts 2s.
- Story mode driven by `AStoryGameMode` with chapter tracking.

## Build / Verify
Once UE is installed, in the project folder run:
```
UnrealEditor SukunaVsMahagora.uproject -build
```
Then open the editor and press Play.
