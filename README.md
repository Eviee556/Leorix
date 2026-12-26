<p align="center">
  <img src="docs/images/hero_dragon.png" alt="A rigged dragon breathing fire onto a medieval village at dusk, modelled, rigged and path-traced in Leorix" width="100%">
</p>

<p align="center">
  A 3D modelling, sculpting, texturing, rigging, animation and path-tracing suite for Windows.<br>
  Written from scratch in C++20 on Vulkan. Exports rigged and animated glTF/GLB for game engines.
</p>

<p align="center">
  <a href="https://github.com/Eviee556/Leorix/releases/latest">Download</a> &nbsp;|&nbsp;
  <a href="#built-for-game-production">Game production</a> &nbsp;|&nbsp;
  <a href="#features">Features</a> &nbsp;|&nbsp;
  <a href="#build-from-source">Build</a> &nbsp;|&nbsp;
  <a href="#command-line">Command line</a> &nbsp;|&nbsp;
  <a href="#documentation">Docs</a> &nbsp;|&nbsp;
  <a href="CHANGELOG.md">Changelog</a>
</p>

<p align="center">
  <a href="https://github.com/Eviee556/Leorix/actions/workflows/build.yml"><img src="https://github.com/Eviee556/Leorix/actions/workflows/build.yml/badge.svg" alt="build status"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-4cc9e0" alt="MIT license"></a>
  <img src="https://img.shields.io/badge/platform-Windows%2010%20%7C%2011-4cc9e0" alt="Windows 10 and 11, x64">
</p>

<br>

<p align="center">
  <img src="docs/media/banner.png" alt="Leorix: a path-traced floating island, the viewport showing the same scene and a weight-painted limb" width="100%">
</p>

<p align="center">
  <img src="docs/media/viewport-turntable.gif" alt="Turntable of a Lua-built floating island in the Leorix viewport, material preview" width="840">
</p>

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/media/path-tracer-convergence.gif" alt="The path tracer converging on a metal knot, a tinted sphere and a box, from 1 to 512 samples per pixel" width="440"><br>
      <sub>The CPU path tracer from 1 to 512 samples per pixel, same scene, no denoiser.</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/media/lua-parameter-sweep.gif" alt="A Lua-built tower whose floors twist further as the TWIST parameter goes from 0 to 180 degrees" width="440"><br>
      <sub>One Lua parameter, <code>TWIST</code>, swept from 0 to 180 degrees. Each frame is a headless render.</sub>
    </td>
  </tr>
  <tr>
    <td colspan="2" align="center">
      <img src="docs/media/workspaces.gif" alt="The Model, Sculpt, UV, Paint and Rig workspaces in turn" width="640"><br>
      <sub>The Model, Sculpt, UV, Paint and Rig workspaces.</sub>
    </td>
  </tr>
</table>

## Controls

<p align="center">
  <img src="docs/media/sliders.png" alt="Leorix sliders: a hairline row per value with the label on the left, the value on the right and a thin track with a square notch underneath" width="840">
</p>

Every slider, drag value and tick box uses one set of widgets: a hairline row with the label on the left, the
value on the right, and a 2px track along the bottom with a filled segment and a square notch. Drag to change a
value, Ctrl+click or double-click to type one, and hold Alt while dragging a drag value for fine steps. Ranges, number formats and
logarithmic scales are unchanged. The code is in `src/app/Widgets.cpp`.

## Built for game production

Leorix is meant for the asset side of a game pipeline: build a prop or a character, rig it, animate it,
and hand an engine-ready file to Unreal, Unity or Godot.

<p align="center">
  <img src="docs/media/pipeline.png" alt="Pipeline: model, UV and paint, rig and animate, export glTF or GLB, then Unreal, Unity or Godot" width="900">
</p>

| | |
|---|---|
| **Rigged and animated glTF/GLB** | The armature goes out as a skin and the keyframes as a baked animation. One armature can deform several meshes, each with its own weights. |
| **Bone naming presets** | Add Humanoid Rig creates 21 bones. Rename Bones switches them between Plain, UE5, Unity, Mixamo and Godot names. |
| **Control rig** | Add Control Rig puts hand and foot IK controls, elbow and knee poles, and hip and chest controls on a humanoid rig. Control objects are not exported; their effect is baked into the bone keys. |
| **Clean quad topology** | Primitives match Blender's vertex and face counts. Quads and n-gons survive edits, OBJ and USDA export, and the `.leorix` round trip. glTF is triangle-only, so GLB export triangulates. |
| **Procedural props from code** | Visual blocks or Lua 5.4 in a sandbox. A script can read `frame`, `time` and `fps` and rebuild geometry every frame. |
| **Headless rendering** | `--headless-render` path-traces a Lua scene or a `.leorix` project with no window and no GPU, for thumbnails and CI. |
| **One file per project** | `.leorix` is a ZIP with a JSON manifest, per-layer PNGs and binary meshes. It stores the whole scene without loss. |

## Features

<table>
  <tr>
    <td width="25%"><img src="docs/media/tile-modelling.png" alt="Two icospheres selected in Object Mode" width="225"></td>
    <td width="25%"><img src="docs/media/tile-sculpting.png" alt="A sphere in Sculpt Mode with the brush palette open" width="225"></td>
    <td width="25%"><img src="docs/media/tile-uv-paint.png" alt="A cube with painted base colour layers in the viewport" width="225"></td>
    <td width="25%"><img src="docs/media/tile-rigging.png" alt="A limb with a two-bone armature and a red to blue weight heatmap" width="225"></td>
  </tr>
  <tr>
    <td width="25%"><img src="docs/media/tile-animation.png" alt="A keyframed two-bone limb bent in Pose Mode" width="225"></td>
    <td width="25%"><img src="docs/media/tile-path-tracing.png" alt="A path-traced metal knot, a sphere and a box on a floor" width="225"></td>
    <td width="25%"><img src="docs/media/tile-scripting.png" alt="A twisted tower built by a Lua script" width="225"></td>
    <td width="25%"><img src="docs/media/tile-export.png" alt="A Lua-built floating island in the viewport, ready to export" width="225"></td>
  </tr>
</table>

**Modelling.** Object and Edit Mode with vertex, edge and face selection and box select. Extrude,
delete and merge keep quads and UVs intact. Grab, rotate and scale take axis constraints and snap to
increments, vertices, edges or faces. 13 non-destructive modifiers, including Subdivision Surface,
Mirror, Array, Solidify, Shrinkwrap, Screw, Voxel Remesh, Decimate and Curve Deform, previewed live.

**Sculpting.** 23 brushes, nine falloff curves, X/Y/Z symmetry, custom image stamps, multiresolution
layers, and one undo step per stroke.

**UVs and texture painting.** Mark seams, unwrap with LSCM or Smart UV Project, pack the islands, and
edit them on the canvas. Painting covers 11 PBR map kinds, each with its own layers and 16 blend modes,
on the 2D canvas or straight onto the model. Undo stores only the 128x128 tiles a stroke touched,
compressed, so long sessions keep a lot of history.

**Rigging and weights.** Armatures with automatic weights and a full Weight Paint mode: eight brushes,
gradient and sample tools, bone locks, mirror and transfer, and a heatmap with contour lines. Pose
Mode, two-bone IK with a pole target, and bone constraints that can target bones or scene objects.

**Animation and physics.** Keyframes with Bezier interpolation and nine easing curves. Rigid bodies
(box, sphere, convex hull) and XPBD cloth with pins that drapes over them, baked to the timeline so
playback is repeatable. Bezier and NURBS curves swept into tubes or along a profile with per-point taper.

**Path tracing.** A multithreaded CPU path tracer with a BVH, glass, emission, parallax occlusion,
multiple importance sampling for area lights, tangent-space normal maps, an edge-aware denoiser and
nine procedural HDRI environments.

**Scripting.** The visual blocks are plain-English (Box, Ball, Copy in a Circle, Put Together) and every
block explains itself. Lua 5.4 runs in a sandbox with no files, no OS and no network, and with
instruction and memory limits so a runaway script cannot freeze the app.

## Specifications

| | |
|---|---|
| Platform | Windows 10 or 11, x64, a GPU with Vulkan |
| Language | C++20, with C for a few vendored single-file libraries |
| Graphics | Vulkan 1.3 through volk, SDL3 for the window, Dear ImGui (docking) for the interface |
| Import | OBJ, FBX (binary and ASCII), glTF, GLB, USDA |
| Export | OBJ, glTF, GLB, USDA |
| Project | `.leorix`, a ZIP with `manifest.json` and `layers/L{ID}_{Map}.png` |
| Images | PNG, JPG and the other stb_image formats; `.hdr` environments |
| Scripting | Lua 5.4 (sandboxed), visual blocks |
| Distribution | One statically linked `leorix.exe`, or a per-user installer |
| License | MIT |

Binary USD (USDC) is detected and reported; export it as USDA first. FBX is import-only.

## Download and install

Download `LeorixNative-Setup.exe` from the [latest release](https://github.com/Eviee556/Leorix/releases/latest)
and run it. It installs for the current user, needs no admin rights, adds a Start menu shortcut and can
be removed from Settings > Apps. Or take `leorix.exe` from the same page: it is statically linked and
runs from wherever you put it.

## Build from source

You need CMake 3.24 or newer, Ninja and MinGW-w64 (the WinLibs build works). Visual Studio and the
Vulkan SDK are not required. CMake downloads every dependency the first time you configure.

```powershell
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build
.\build\leorix.exe
```

Run the tests with `cd build; ctest --output-on-failure`, or `leorix.exe --selftest`. They cover
primitives, an OBJ round trip, edit operations, sculpting, undo and path-tracer convergence.

The installer uses the IExpress tool that ships with Windows:

```sh
sh installer/build_setup.sh                                          # from Git Bash
powershell -ExecutionPolicy Bypass -File installer/build_setup.ps1   # or from PowerShell
```

## Command line

```text
leorix.exe --open model.fbx                 open a mesh or a .leorix project at startup
leorix.exe --brush stamp.png                load an image as a sculpt brush
leorix.exe --convert in.fbx out.glb         convert between formats, no window
leorix.exe --open model.obj --hdri env.hdr --render out.png
                                            open, path-trace to PNG, quit
leorix.exe --headless-render scene.lua out.png [--width W --height H --spp N --denoise S --save p.leorix]
                                            render a Lua scene or .leorix project, no window, no GPU
leorix.exe --selftest                       run the self-test suite
leorix.exe --open model.obj --workspace uv --screenshot ui.png [--size 1600x1000 --frames 24 --split 1]
                                            draw the UI for a few frames, save the window as a PNG, quit.
                                            Workspaces: model, sculpt, uv, paint, rig, render, weight
                                            Camera: --orbit-degrees Y --pitch-degrees P --distance D
```

<details>
<summary><b>Controls and shortcuts</b></summary>

```text
Navigation      Middle-drag orbit, right-drag pan, wheel zoom
                Alt+LMB / Alt+Shift+LMB / Alt+Ctrl+LMB for trackpads and pens
Views           Numpad 1 / 3 / 7 front / right / top (Ctrl for the opposite side)
                Numpad 5 ortho/perspective, Numpad 0 camera view, Numpad . frame selected
Modes           Tab Edit Mode, Ctrl+Space cycles Object > Sculpt > Edit > Retopology > Pose > Weight Paint
Edit Mode       1 / 2 / 3 vertex / edge / face, E extrude, X delete, M merge, Shift+D duplicate faces, P separate,
                U unwrap, drag to box select
                On curves: G move, E extrude an end point, X delete points
Transform       G / R / S with X / Y / Z constraints, Esc cancels, Ctrl toggles snapping
                (rotate snaps in 15 degree steps, 5 with Shift; scale in 0.1 steps)
Objects         Shift+A add, Shift+D duplicate, Ctrl+J join
Textures        Shift+T loads a texture set and sorts files into slots by name
Render          F12 render image
Animation       I insert keyframe
Files           Ctrl+N new, Ctrl+O open, Ctrl+S save, Ctrl+Z / Ctrl+Shift+Z undo / redo
Workspaces      Tabs in the menu bar; F1 both centre tabs, F2 canvas, F3 viewport
```
</details>

<details>
<summary><b>The window layout</b></summary>

Tool settings and the active object's properties (material, modifiers, environment, camera) sit on the
left, next to a narrow labelled tool strip for the 2D paint tools. The scene tree, the texture maps and
the layers are on the right. The 3D viewport and the 2D / UV canvas are two tabs of the same centre
area, with the timeline and render info along the bottom. Six workspace tabs in the menu bar (Model,
Sculpt, UV, Paint, Rig, Render) switch between presets of panels and modes. F1 shows both centre tabs,
F2 and F3 bring the canvas or the viewport to the front, and View > Split puts them side by side.
Panels can be dragged anywhere; View > Reset Window Layout restores this arrangement.
</details>

<details>
<summary><b>Primitive topology (matches Blender's Add Mesh defaults)</b></summary>

```text
Plane      4 v / 1 face       Cube       8 v / 6 faces      Circle    32 v / 1 face
UV Sphere  482 v / 512        Ico Sphere 42 v / 80          Cylinder  64 v / 34
Cone       33 v / 33          Torus      512 v / 512        Grid      121 v / 100
```

Quads stay quads. The mesh is only triangulated for drawing, and every triangle remembers its
polygon, so wireframe, edge selection and OBJ/USDA export all work on the real faces. `--selftest`
checks these counts.
</details>

## Documentation

- [How it's made](docs/ARCHITECTURE.md): architecture, the mesh model, the renderer and path tracer, file formats.
- [Procedural generation tutorials](docs/Leorix_Procedural_Scripting_Guide.docx): 56 illustrated tutorials, from blocks to Lua-built cities and landscapes. The scripts are in [docs/tutorials/lua](docs/tutorials/lua).
- [Visual scripting guide](docs/VISUAL_SCRIPTING.md) and [Lua API reference](docs/SCRIPTING.md).
- [Showcase scene](docs/showcase): the Lua script and project behind the floating island.
- [Feature parity map](PARITY.md): what is done, partial and planned.
- Sources for the images and clips in this README: [docs/media/src](docs/media/src).

Built with [volk](https://github.com/zeux/volk), SDL3, Dear ImGui, tinyobjloader, ufbx, tinygltf, stb,
miniz and Lua 5.4.

## License

[MIT](LICENSE). Copyright 2026 Charlize Pauli.
