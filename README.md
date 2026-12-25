<h1 align="center">Leorix Native</h1>

<p align="center">
  A 3D modelling, texturing and rendering app for Windows, written from scratch in C++20 on Vulkan.<br>
  One exe, no installer needed, nothing to set up.
</p>

<p align="center">
  <a href="https://github.com/Eviee556/Leorix/releases/latest">Download</a> ·
  <a href="#build-it-yourself">Build it</a> ·
  <a href="docs/SCRIPTING.md">Scripting</a> ·
  <a href="docs/ARCHITECTURE.md">How it's made</a> ·
  <a href="CHANGELOG.md">Changelog</a>
</p>

<p align="center">
  <img src="docs/images/hero.png" alt="Lantern Isle: a floating island at dusk with a glowing cottage, lanterns, a glass orb and a waterfall above a sea of clouds" width="900"><br>
  <sub>Lantern Isle, path-traced in Leorix from a Lua script. The script and project are in <a href="docs/showcase">docs/showcase</a>.</sub>
</p>

Leorix is a Blender-style workflow in a much smaller package. You model in Object and Edit Mode,
sculpt, unwrap, paint PBR textures on the model, rig it, animate it and render it with a path tracer,
all in one window. It can also build geometry from code: snap together visual blocks if you don't
program, or write Lua if you do.

Every layer is its own code, from the Vulkan swapchain to the BVH to the glTF reader. The design
decisions are written up in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

<p align="center">
  <img src="docs/images/overview.png" alt="Leorix: tool strip and properties on the left, the 3D viewport in material preview in the centre, the scene tree and maps on the right, the render info strip along the bottom" width="900">
</p>

## The window

Tool settings and the active object's properties (material, modifiers, environment, camera) sit on
the left, next to a narrow labelled tool strip for the 2D paint tools. The scene tree, the texture
maps and the layers are on the right. The 3D viewport and the 2D / UV canvas are two tabs of the
same centre area, with the timeline and render info along the bottom. Six workspace tabs in the
menu bar (Model, Sculpt, UV, Paint, Rig, Render) switch between presets of panels and modes. F1
shows both centre tabs, F2 and F3 bring the canvas or the viewport to the front, and View > Split
puts them side by side. Panels can still be dragged anywhere; View > Reset Window Layout restores
this arrangement.

## What's in it

**Modelling.** Object and Edit Mode with vertex, edge and face selection and box select. Extrude,
delete and merge keep quads and UVs intact. Grab, rotate and scale take axis constraints and snap to
increments, vertices, edges or faces. There are 13 non-destructive modifiers, including Subdivision
Surface, Mirror, Array, Solidify, Shrinkwrap, Screw, Voxel Remesh, Decimate and Curve Deform, all
previewed live. Primitives use the same topology as Blender's defaults.

**Sculpting.** 23 brushes, nine falloff curves, X/Y/Z symmetry, custom image stamps, multiresolution
layers, and one undo step per stroke.

**UVs and texture painting.** Mark seams, unwrap with LSCM or Smart UV Project, pack the islands, and
edit them on the canvas. Painting covers 11 PBR map kinds, each with its own layers and 16 blend
modes, on the 2D canvas or straight onto the model. Undo only stores the 128×128 tiles a stroke
touched, compressed, so long sessions keep a lot of history.

**Rendering.** A multithreaded CPU path tracer with a BVH, glass, emission, parallax occlusion,
multiple importance sampling for area lights, tangent-space normal maps, an edge-aware denoiser and
eight procedural HDRI environments. It also runs with no window and no GPU
(`--headless-render`).

**Rigging and animation.** Armatures with automatic weights and a full Weight Paint mode: eight
brushes, gradient and sample tools, bone locks, mirror and transfer, a heatmap with contour lines.
Pose Mode, two-bone IK with a pole target, bone constraints that can target bones or scene objects,
and a one-click humanoid rig with UE5, Unity, Mixamo and Godot naming and an IK control rig. One
armature can deform several meshes. The timeline has Bezier interpolation and nine easing curves.

**Curves and physics.** Bezier and NURBS curves with Auto, Vector, Aligned and Free handles, swept
into tubes or along a profile with per-point taper. Rigid bodies (box, sphere, convex hull) and XPBD
cloth with pins that drapes over them, baked to the timeline so playback is repeatable.

**Scripting.** The visual blocks are plain-English (Box, Ball, Copy in a Circle, Put Together) and
every block explains itself. Lua 5.4 is embedded in a sandbox: no files, no OS, no network, with
instruction and memory limits so a runaway script can't freeze the app. Scripts can read `frame`,
`time` and `fps` and rebuild every frame for procedural animation.

**Files.** Imports OBJ, FBX (binary and ASCII), glTF, GLB and USDA. Exports OBJ, glTF, GLB and USDA,
including rigged and animated glTF for game engines. Quads and n-gons survive the round trip. A
`.leorix` project is a ZIP with a JSON manifest, per-layer PNGs and binary meshes, and it saves the
whole scene without loss.

## Screenshots

| Material preview | Path-traced render |
|:---:|:---:|
| <img src="docs/images/viewport-material.png" alt="A textured cube in material preview with the material panel open" width="440"> | <img src="docs/images/render.png" alt="A glass sphere and an emissive cube, path-traced" width="440"> |
| **Edit Mode** | **UV workspace with seams** |
| <img src="docs/images/edit-mode.png" alt="Edit Mode with one face of a cube selected" width="440"> | <img src="docs/images/uv-paint.png" alt="The UV workspace: the canvas showing the unwrapped islands beside the viewport, seams in red" width="440"> |

<p align="center">
  <img src="docs/images/scripting/torus_knot.png" alt="A torus knot built by a Lua script" width="420"><br>
  <sub>A torus knot built entirely from a Lua script.</sub>
</p>

## Install

Download `LeorixNative-Setup.exe` from the [latest release](https://github.com/Eviee556/Leorix/releases/latest)
and run it. It installs for the current user, needs no admin rights, adds a Start menu shortcut and
can be removed from Settings → Apps. Or grab `leorix.exe` from the same page: it's statically linked
and runs from wherever you put it.

You need Windows 10 or 11 on x64 and a GPU with Vulkan.

## Build it yourself

You need CMake 3.24 or newer, Ninja and MinGW-w64 (I use the WinLibs build). Visual Studio and the
Vulkan SDK are not required. CMake downloads every dependency the first time you configure.

```powershell
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build
.\build\leorix.exe
```

Run the tests with `cd build; ctest --output-on-failure`. They cover primitives, an OBJ round trip,
edit operations, sculpting, undo and path-tracer convergence.

To build the installer, which uses the IExpress tool that ships with Windows:

```sh
sh installer/build_setup.sh                                          # from Git Bash
powershell -ExecutionPolicy Bypass -File installer/build_setup.ps1   # or from PowerShell
```

### Command line

```text
leorix.exe --open model.fbx                 open a mesh at startup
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
```

## Formats

| | |
|---|---|
| Import | OBJ, FBX (binary and ASCII), glTF, GLB, USDA |
| Export | OBJ, glTF, GLB, USDA |
| Project | `.leorix`, a ZIP with `manifest.json` and `layers/L{ID}_{Map}.png` |
| Images | PNG, JPG and the other stb_image formats; `.hdr` environments |

glTF only allows triangles, so a mesh exported to it comes back triangulated. Binary USD (USDC) is
detected and reported; export it as USDA first.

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
                (rotate snaps in 15° steps, 5° with Shift; scale in 0.1 steps)
Objects         Shift+A add, Shift+D duplicate, Ctrl+J join
Textures        Shift+T loads a texture set and sorts files into slots by name
Render          F12 render image
Animation       I insert keyframe
Files           Ctrl+N new, Ctrl+O open, Ctrl+S save, Ctrl+Z / Ctrl+Shift+Z undo / redo
Workspaces      Tabs in the menu bar; F1 both centre tabs, F2 canvas, F3 viewport
```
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

## What it's made of

C++20, with C for a few vendored single-file libraries. Vulkan 1.3 through [volk](https://github.com/zeux/volk),
SDL3 for the window and input, Dear ImGui (docking branch) for the interface, tinyobjloader, ufbx and
tinygltf for mesh files, stb and miniz for images and archives, and Lua 5.4 for scripting.

## Documentation

- [How it's made](docs/ARCHITECTURE.md): architecture, the mesh model, the renderer and path tracer, file formats.
- [Procedural generation tutorials](docs/Leorix_Procedural_Scripting_Guide.docx): 56 illustrated tutorials, from blocks to Lua-built cities and landscapes. The scripts are in [docs/tutorials/lua](docs/tutorials/lua).
- [Visual scripting guide](docs/VISUAL_SCRIPTING.md) and [Lua API reference](docs/SCRIPTING.md).
- [Feature parity map](PARITY.md): what's done, partial and planned.

## Next

A Vulkan ray-tracing backend for the path tracer, per-pixel PBR maps in the viewport, volumetrics,
2.5D diorama scenes and a webcomic mode. The full list is in [PARITY.md](PARITY.md).

## License

[MIT](LICENSE). © 2026 Charlize Pauli.
