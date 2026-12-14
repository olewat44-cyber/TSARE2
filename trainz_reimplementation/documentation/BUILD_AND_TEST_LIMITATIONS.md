# BUILD AND TEST LIMITATIONS — Trainz Reimplementation (Godot 3.5)

**Date:** 2026-12-13
**Project:** trainz_reimplementation/ (inside the TSARE2 git repo)
**Godot:** 3.5.stable.official

---

## 1. WHERE THE PROJECT LIVES (AND WHY IT MATTERS)

Earlier work was placed at `/workspace/trainz_reimplementation/`, **outside**
the git repo. The cloud sandbox filesystem is ephemeral (only `/artifacts`
persists), so when the sandbox reset, that project was lost and could not be
committed/pushed.

This rebuild places the project **inside** the repo at
`trainz_reimplementation/` so it is version-controlled and can be pushed to
GitHub (`github.com/olewat44-cyber/TSARE2`). The original reference files
(`base.apk`, `CC206.zip`, `OBJEK REL.zip`) are untouched.

---

## 2. HEADLESS VERIFICATION BLOCKED (ENVIRONMENT)

In this container, Godot 3.5 **cannot initialise its renderer**:

```
OpenGL ES 3.0 Renderer: llvmpipe (LLVM 19.1.7, 256 bits)
Async. shader compilation: OFF
Segmentation fault   (exit 139)
```

The crash happens during engine initialisation, before any scene or script
loads, so `_ready()` never runs and no runtime test output can be produced.
Attempts made (all still exit 139, or abort without a display):

- `--video-driver GLES3` and `GLES2`
- `--audio-driver Dummy` (PulseAudio/ALSA libraries absent)
- `--no-window`, `--disable-render-loop`, `-q`
- `LIBGL_ALWAYS_SOFTWARE=1`, `MESA_LOADER_DRIVER_OVERRIDE=swrast`
- `xvfb-run -a` with various screen arguments
- Without `xvfb-run`: aborts with "X11 Display is not available"

**Consequence:** the importer test (`tests/ImporterTest.tscn`) and the
gameplay scene could not be executed headlessly in this environment. The code
was therefore written defensively to strict Godot 3.5 conventions and checked
by inspection (see section 4). Run the project in the Godot 3.5 editor (or a
machine with a working GL context) to execute the tests interactively.

---

## 3. BUILD DELIVERABLE LIMITATIONS

| Target | Status | Reason |
|--------|--------|--------|
| Windows PC export | Not possible here | No Godot export templates installed; `--export` requires a matching template. |
| Android APK export | Not possible here | No Android SDK/NDK installed; Godot Android export needs the Android toolchain. |

The original APK at `/workspace/app/base.apk` remains a read-only reference
and was not modified. No DRM bypass is performed, and unsupported formats are
reported as such.

---

## 4. WHAT WAS CHECKED BY INSPECTION

- `Directory.open()` compared with `!= OK` everywhere (never `if not dir.open()`,
  since `OK == 0` is falsy — this was the root cause of the earlier
  "Cannot open folder" / config=0 / mesh=0 importer failure).
- No `class_name` globals; autoloads via `get_node("/root/...")`, other
  scripts via `load().new()`.
- Godot 3.5 API surface only: `Spatial`/`MeshInstance`/`Camera`/`SpotLight`,
  `CylinderMesh` + `.set()`, untyped signals, no `:=`, no `Array.join`,
  dotless `get_extension()` comparisons, `Basis.looking_at(dir, up)` (2-arg).
- `String.split(" ", false, 1)` for first-whitespace tokenising in configs.

---

## 5. SUMMARY

Complete (in repo, to be committed):
- Full Godot 3.5 project: systems, train physics, locomotive/carriage,
  railway infrastructure, AI driver, cameras, gameplay, UI, addon importer
- Standalone `tests/ImporterTest.tscn`
- Documentation (this file + `INSPECTION_REPORT.md`)

Blocked (environmental):
- Headless Godot execution (OpenGL segfault at engine init in this container)
- Windows export (no export templates)
- Android export (no Android SDK/NDK)
