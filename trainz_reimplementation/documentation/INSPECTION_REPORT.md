# PHASE 0 - INITIAL INSPECTION REPORT

**Project:** Trainz Simulator Reimplementation (Godot 3.5)
**Date:** 2026-12-13
**Workspace:** /workspace/app (git repo: github.com/olewat44-cyber/TSARE2)
**Target project:** trainz_reimplementation/ (inside this repo)

---

## 1. WORKSPACE CONTENTS (ACTUAL INSPECTION)

No pre-existing analysis reports (APK_ANALYSIS.md, GAME_ARCHITECTURE.md, etc.)
were found in the workspace. Conclusions below come from direct inspection of
the files present:

- `/workspace/app/base.apk` — the original Trainz Simulator mobile APK
  (read-only reference; not modified)
- `/workspace/app/OBJEK REL.zip` — a sample pack of Trainz Simulator add-ons
- `/workspace/app/CC206.zip` — a further sample pack present in the repo
  (not opened during this inspection)

### /workspace/app/base.apk

| Entry | Size | Notes |
|-------|------|-------|
| AndroidManifest.xml | ~8 KB | Android app manifest |
| res/drawable/*.png | ~250 KB | UI textures (bg_main, icon_trainz, logo_generic) |
| res/layout/*.xml | ~4 KB | Android layout XML |
| resources.arsc | 15 KB | Compiled Android resources |
| assets/TrainzResources/scripts/*.gs | ~700 KB | Trainz game scripts (AngelScript-like `.gs`) |
| assets/TrainzResources/.DS_Store | 6 KB | macOS metadata (ignore) |
| lib/armeabi-v7a/libAndroidLoader_ang17tgs.so | ~10 MB | Native loader library |
| lib/armeabi-v7a/libOpenALJava_ang17tgs.so | ~21 MB | OpenAL audio library |

Key `.gs` scripts extracted (informing the reimplementation architecture):

- `train.gs` — Train class: control modes (MANUAL/AUTOPILOT/AUTOMANUAL/SCRIPT),
  brake modes (RELEASE/INITIAL/APPLICATION/HANDLE_OFF/EMERGENCY/LAP), reverser
  traction (FORWARD/NEUTRAL/REVERSE), throttle notches 0-8, track
  occupancy/permits, scheduling, AI scope
- `locomotive.gs` — Locomotive class (extends Vehicle): engine settings
  (throttle, reverser, regulator, dynamic-brake, headlight, injector,
  pantograph, steam-blower, train-auto-brake, train-lap-brake), compressor
  efficiency, cabin data
- `vehicle.gs` — Vehicle class (extends Trackside): coupler flags
  (NONE/FRONT/BACK/BOTH), direction (FORWARD/BACKWARD), engine types
  (NONE/STANDARD/STEAM), vehicle types (LOCOMOTIVE/CARRIAGE/WAGON), mass, bogies
- `bogey.gs` — Bogey class (extends MeshObject): wheel/bogie representation

### /workspace/app/OBJEK REL.zip

Contains 8 add-on package folders, each a typical Trainz content layout
(`config.txt`, a `.im` mesh, JPEG/TGA textures, `.texture.txt` sidecars,
`thumbnail.jpg`):

- `IRC-INDO TR1+sub` — config.txt, relsub.im, track_low*.jpg, *.texture.txt
- `NTD - Rel 1067 001` … `006` — config.txt, `<n>.im`, RTM_0001/0002.jpg,
  *.texture.txt, thumbnail.jpg
- `NTD - TANDON WO` — config.txt, ntd___menara_air_wonokromo.im, rtm_0001..0006
  (.tga + .texture.txt), thumbnail.jpg

These samples are the test corpus for the Trainz Addon Importer
(`tests/ImporterTest.tscn`).

---

## 2. REIMPLEMENTATION ARCHITECTURE (Godot 3.5)

The reimplementation targets **Godot 3.5** (GDScript, `Spatial` not `Node3D`)
and low-end hardware (Windows PC + Android). Layout:

- `scripts/systems/` — `Main.gd` (bootstrapper/input), `Systems.gd` (state
  machine autoload), `ContentManager.gd`, `PhysicsManager.gd`,
  `AddonImporter.gd` (autoloads), `AIDriver.gd`, UI scripts
  (`MainMenu.gd`, `PauseMenu.gd`, `Settings.gd`)
- `scripts/train_physics/` — `TrainConfig.gd` (Resource), `TrainPhysics.gd`
  (integrator), `TrainConsist.gd`
- `scripts/locomotive/Locomotive.gd`, `scripts/carriage/Carriage.gd`
- `scripts/railway/` — `Track.gd`, `Junction.gd`, `Station.gd`,
  `RailwayManager.gd`; `scripts/signaling/Signal.gd`
- `scripts/camera/CameraManager.gd` — Cab/Chase/Trackside/Orbit/Free cameras
- `scripts/gameplay/Gameplay.gd` — demo route builder + manual driving + HUD
- `addons/trainz_content_importer/` — `AddonInspector.gd`, `ImConverter.gd`,
  `DependencyChecker.gd`, `AddonImporterWindow.gd`
- `scenes/` — MainMenu, Gameplay, LoadingScreen, PauseMenu, Settings

Design rules applied for Godot 3.5 robustness:

- No `class_name` globals (avoids parse-order/autoload conflicts); autoloads
  are reached via `get_node("/root/<Name>")`, other scripts via `load().new()`.
- `Directory.open()` results compared with `!= OK` (never `if not dir.open()`,
  since OK == 0 is falsy).
- Meshes built with `CylinderMesh` + `.set()`; no Godot 4 APIs.

---

## 3. KNOWN LIMITATIONS

- `.im` (Trainz IM) geometry is only header-recognised (JIRF magic); a
  placeholder mesh is generated. Full .im decoding is not implemented, and
  affected add-ons are reported as "Requires conversion".
- No DRM bypass; unsupported formats are reported honestly.
- See `BUILD_AND_TEST_LIMITATIONS.md` for environment/build constraints.
