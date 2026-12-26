# Changelog

All notable changes to Leorix Native are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added
- `material{}` in scene scripts takes `opacity=` (stochastic cut-out, for smoke and membranes) and `sss=` / `sss_radius=` (subsurface weight and radius).
- `--headless-render` lets a script run 2 billion Lua instructions (the Scripting panel keeps 100 million), so large procedural scenes fit.
- Showcase: a rigged dragon breathing fire on a medieval village (`docs/showcase/dragon_*.lua`, `build_dragon.sh`, `render_dragon.sh`), with a skinned and animated `dragon_rigged.glb`.
- Scene scripts can describe a rig: `skin(on)`, `bone(name, parent, head, tail)` and `key(frame, bone, {rx,ry,rz})`. `--headless-render` binds the `skin()` meshes with automatic weights and `--export-glb file.glb` writes them as a skinned, animated glTF; the same rigged object is stored (hidden) in `--save` projects.
- `--screenshot` can now open a `.leorix` project with `--open`, and takes `--orbit-degrees`, `--pitch-degrees` and `--distance` to place the viewport camera.

### Changed
- Sliders, drag values and tick boxes use new custom widgets (`app/Widgets.cpp`): a hairline row with the label left and the value right-aligned, a 2px track with a filled segment and a square notch, and a square tick box. Double-click now types a value as well as Ctrl+click. Ranges, formats and undo behaviour are unchanged.
- glTF files now name `Leorix Native` as their generator.
- README rewritten with a banner, animated clips and a pipeline diagram; the media and the scripts used to make it are in `docs/media`.

## [0.7.0] - 2026-12-25

### Changed
- New layout. Tool settings and the active object's properties are on the left, the scene tree, maps and layers on the right, and the timeline and render info along the bottom. The 3D viewport is the large centre area, and the 2D / UV canvas is a tab beside it instead of a permanent split pane. F1, F2 and F3 still work, and View > Split restores the side-by-side view.
- Workspace tabs (Model, Sculpt, UV, Paint, Rig, Render) in the middle of the menu bar switch between panel and mode presets.
- The left column of identical icon buttons is now a narrow tool strip with a short text label and shortcut for every 2D tool, in groups separated by rules.
- New chrome. Square corners and one-pixel white hairline borders throughout, flat title strips with a 2px accent underline on the focused panel, flat tabs with an accent top edge, borderless inputs, 6 px scrollbars, and custom section headers and mode toggles. The status bar is a strip of cells divided by hairlines.
- The accent is now signal cyan instead of brass, defined once in `app/Theme.h`. The viewport selection outline and edit-mode highlights follow it, and marked sharp edges are magenta so they stay distinct. Axis colours, the weight heatmap and error red are unchanged.
- The UI font is Bahnschrift, falling back to Segoe UI. The previous font path was written without escaped backslashes and never loaded.
- Window layout is stored in `leorix_layout.ini`, so layouts saved by earlier versions are not reused.
- README screenshots show the new interface.

### Added
- `--screenshot out.png` with `--frames`, `--size`, `--workspace` and `--split`: draws the UI for a few frames, saves the window as a PNG and exits.

## [0.6.0] - 2026-12-25

### Added
- Weight painting toolset: Blur, Average, Sharpen and Multiply brushes; Ctrl inverts Add/Subtract; Accumulate and Front Faces Only; F / Shift+F to drag radius and strength; Sample Weight (also Ctrl+right-click) and linear or radial Gradient tools; Ctrl+click a bone to paint it; a searchable bone list with influence counts and per-bone locks; Auto Normalize; Invert, Levels, Clamp, Smooth with expand, Limit Total, Mirror L > R, Clear, Quantize and Assign to Selected on the active or all bones; Transfer Weights from another mesh; zero-weight colour, contour lines and a weight readout under the cursor. Locks are saved in projects.
- Cloth simulation: XPBD fabric with stretch and bend stiffness, damping, friction and thickness, pinned vertices (Pin Top Edge or the Edit Mode selection), and collisions with rigid bodies, including baked falling ones. It is baked to the timeline alongside rigid bodies, with Free Bake and Apply as Shape. Cloth settings and pins are saved in projects.
- NURBS curves: order 2 to 6, per-point weights, Endpoint or uniform knots, cyclic, and an exact NURBS Circle preset.
- Box select for curve points and handles in curve Edit Mode.
- Bevel profile curves: sweep any curve's shape along another curve instead of a round tube.
- One armature can deform several meshes, each with its own weights (Bind Selected Meshes, or Deformed by on the mesh). Weight Paint and rigged glTF/GLB export work on bound meshes.
- Add Control Rig for humanoid rigs: hand and foot IK controls with elbow and knee poles, plus hip and chest controls, moved in Object Mode.
- Bone constraints can target any scene object.
- Live Unwrap: re-unwraps automatically when seams are marked or cleared.

### Changed
- New interface design. The UI font is now Segoe UI instead of Georgia, the panels use one neutral graphite ramp, and brass is kept for the selection, the active tool and the primary action instead of every heading. Section headings are muted sentence case, controls are rounder with more padding, and the window frame follows the app on Windows 11 instead of the system accent colour.
- Paint undo tiles are compressed with deflate, so long painting sessions keep more history within the undo memory cap.
- Objects have stable ids, so Curve Deform and Shrinkwrap targets survive deleting and joining other objects.
- Undoing a move, rotate or scale on a physics-baked object brings its bake back.

## [0.5.0] - 2026-11-16

### Added
- `installer/build_setup.sh`: builds the installer from Git Bash, with no PowerShell needed.
- Weight Paint mode: Add, Subtract, Replace and Smooth brushes for the active bone with the sculpt falloff curves, X mirror that paints the `.L`/`.R` twin bone, a blue-to-red weight heatmap in the viewport, Normalize All and Clean, and one undo step per stroke. Edited weights are saved in projects.
- Bezier curve editing: Auto, Vector, Aligned and Free handles; a curve Edit Mode with G/R/S, E to extrude an end point and X to delete; cyclic curves; per-point radius for taper; bevel tubes swept with rotation-minimising frames so they never flip; Convert to Mesh; and a Path preset. Curves are saved in projects.
- Rigid-body physics: Active and Passive bodies with Box, Sphere or Convex Hull shapes, mass, friction, bounciness and gravity, baked per timeline frame so playback is repeatable. Bake, Free Bake and Apply Transform at Current Frame are undoable. Physics settings are saved in projects; the bake itself is not, so re-bake after opening.

### Changed
- Existing curves are now Bezier with Auto handles instead of a Catmull-Rom spline, so meshes bent with Curve Deform can shift slightly.

### Fixed
- Curve edits now update meshes bent with Curve Deform.
- Duplicating or moving a physics-baked object no longer snaps it back onto the old baked path.
- Weight Paint X Mirror works on posed rigs and no longer moves centre-line vertices to the mirrored bone.
- Joining into, or sculpting, a curve's tube is refused instead of losing the geometry.
- Physics bakes are capped at 10000 frames so the app can't hang.

## [0.4.0] - 2026-11-15

### Added
- Snapping: rotate snaps in 15° steps (5° with Shift) and scale in 0.1 steps; move can snap to the nearest vertex, edge, edge center or face of other objects, in Object and Edit Mode.
- Skinned glTF/GLB export: armatures export as glTF skins with up to four normalized weights per vertex, and keyframes are baked to glTF animation.
- Rigging: two-bone IK with a pole target, and bone constraints (IK, Track To, Copy Location, Copy Rotation, Limit Rotation) evaluated before skinning.
- Add Humanoid Rig (21 bones, sized to the mesh) and Rename Bones presets for Plain, UE5, Unity, Mixamo and Godot naming.
- UV editing on the 2D canvas: select islands or vertices, then move, rotate and scale them, with undo.
- Smart UV Project: groups faces by angle, unwraps each group with LSCM and packs the islands.
- Painting directly on the 3D model with the Sculpt Mode Paint brush, through the model's UVs, with live material updates and tile undo.
- `.leorix` projects now save the whole 3D scene: meshes, materials and textures, modifier stacks, armatures with constraints and weights, keyframes, cameras and playback settings. Older projects still open.
- Tutorial book: 56 tutorials, with new ones for Mirror, per-copy Random, Copy Upwards, Scatter Randomly, the Time block and Lua animation (`frame`, `time`, `fps`).

### Fixed
- Painting on a posed (skinned) model put paint in the wrong place.
- IK combined with other constraints on the same chain solved against a stale pose.
- Bone constraints were ignored by skinned glTF export.
- Geometry snapping broke an axis constraint (G then X).
- The UV panel's Rotate and Scale could act on another object's UVs.
- Painting on a multiresolution object always reported missing UVs.
- A project manifest with a wrongly typed field could crash on load.

## [0.3.0] - 2026-11-15

### Added
- Block graphs in the visual scripting editor can be saved and loaded.
- Random Number can give each copy its own value, so copied buildings and trees no longer repeat.
- A Time value for Lua scripts and visual blocks, for procedural animation.
- Edit Mode: Shift+D duplicates the selected geometry and P separates it into a new object.
- More beginner blocks in the visual scripting editor.
- Windows installer (`LeorixNative-Setup.exe`), built with `installer/build_setup.ps1`. It installs per user, adds a Start menu shortcut and an optional desktop shortcut, and can be removed from Apps & Features.
- GitHub Actions workflow that builds the app and runs the self-test on Windows.
- `.gitattributes` and this changelog.

### Fixed
- A runaway Lua script could escape the instruction limit by catching the error with nested `pcall`.
- Merge at Center (M) could read past the vertex list after a modifier removed vertices.
- Undo gaps: Lua runs, imports and visual-script builds now each get an undo step, so Ctrl+Z no longer removes the wrong object.
- The path tracer no longer reads textures that are edited or deleted while an F12 render is running.
- Normal-map tangents are cached instead of recomputed every frame.
- A sculpt stroke released outside the viewport is still closed and recorded for undo.
- PARITY.md: multiple importance sampling is listed as done.

## [0.2.0] - 2026-11-15

### Added
- Beginner visual scripting block editor: 17 plain-English blocks, colour-coded Shape and Number wires and a description on every block.
- Normal, Roughness, Metallic and AO maps shade the Material and Rendered viewport modes.
- Edit Mode Extrude (E), Delete (X) and Merge at Center (M), keeping quads and UVs.
- Path tracer: next-event estimation with multiple importance sampling for emissive surfaces, plus tangent-space normal maps.
- Sculpt engine with 23 brushes and one undo step per stroke.
- Undo for map deletion, material parameters and textures, armature edits and keyframes.
- Self-test with asserted results, run by CTest.
- Documentation: README, architecture guide, Lua and visual scripting guides, and a procedural generation tutorial book with 31 Lua tutorial scripts.
- MIT license.

### Fixed
- Only the last path-tracer worker thread marks a render finished, which fixes streaks along the bottom of renders.
- Lua scripts: `m:face()` validates its indices, runaway scripts are capped by instruction and memory limits, and merged script meshes keep their UVs.

### Removed
- Duplicate sources under `src/mesh/`.

## [0.1.0] - 2026-10-15

### Added
- First version: Vulkan/SDL3/ImGui app shell, mesh import and export, modifier stack, UV unwrap, layered PBR texture painting, CPU path tracer, rigging and keyframe animation, Lua scripting and `.leorix` project files.

### Changed
- TransformOp and New Project state moved out of `App`.

[0.7.0]: https://github.com/Eviee556/Leorix/compare/v0.6.0...v0.7.0
[0.6.0]: https://github.com/Eviee556/Leorix/compare/v0.5.0...v0.6.0
[0.5.0]: https://github.com/Eviee556/Leorix/compare/v0.4.0...v0.5.0
[0.4.0]: https://github.com/Eviee556/Leorix/releases/tag/v0.4.0
[0.3.0]: https://github.com/Eviee556/Leorix/releases/tag/v0.3.0
