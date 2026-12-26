# Showcase: Lantern Isle

![Lantern Isle](../images/hero.png)

A floating island at dusk, just after sunset. A cottage glows from inside. A string of lanterns sags
between iron posts, and a glass orb holds a cyan seed of light. The lawn has tufts and flowers, with
pines, a blossom tree and an autumn tree. Under the rock, violet and cyan crystals glow among
hanging roots, and a waterfall pours off the edge toward a sea of cumulus far below.

Everything in the picture comes from one Lua scene script, [`lantern_isle.lua`](lantern_isle.lua),
and was rendered by Leorix Native's own CPU path tracer. Nothing was modelled by hand, painted over
or edited afterwards.

## How it was made

- **Terrain.** Value noise (fBm) written in the script shapes the grassy top, the rim and the layered
  rock underside, which tapers to a jagged point with strata bands. Darker and yellower lawn patches
  and a few hundred leaning grass blades break up the green.
- **Buildings and props.** Boxes, frusta and noise-displaced blobs built with `mesh()`, `m:vert()` and
  `m:face()`, placed in the cottage's own rotated frame. Crystals are six-sided spikes grown down and
  out from points on the underside.
- **Curves.** The lantern cable, the stream, the hanging roots and the vines are swept tubes made with
  `curve()`, Leorix's curve code with rotation-minimising frames, tapered with `taper`.
- **Materials.** `material{}` sets plaster, timber, roof tiles, iron, glass (`glass=1.5`), and the
  emissive windows, lanterns, crystals, orb seed and fireflies.
- **Light.** `world{preset="Dusk"}` is the built-in dusk sky: a navy zenith, teal mid-sky and a sunset
  glow on the horizon behind the island, with stars only in the dark upper sky. A low, warm sun from
  behind and to the left rims the roof, trees and rock edge. The sky fill is kept low so the windows
  and lanterns pool light on the lawn.
- **Glow without noise.** The clouds, waterfall, foam and orb glass glow softly but use
  `sample_light=false`. The tracer doesn't spend shadow rays on these large, dim surfaces, which keeps
  its light samples for the windows and lanterns.

## Re-render it

```sh
leorix.exe --headless-render docs/showcase/lantern_isle.lua hero.png --width 1920 --height 1080 --spp 2048 --denoise 1.5
```

This runs without opening a window or using the GPU. On a 16-thread desktop CPU it takes about
20 minutes; `--spp 256` gives a quick, grainier preview in a couple of minutes. Add
`--save lantern_isle.leorix` to also write the scene as a project. A copy is already here as
[`lantern_isle.leorix`](lantern_isle.leorix), so you can open it in the app and look around. The
project stores the objects, materials and camera; choose the Dusk environment to match the lighting.

# Showcase: Dragon over a burning village

![Dragon](../images/hero_dragon.png)

A rigged dragon breathes fire across a medieval village at dusk. Everything is procedural Lua, built
with `mesh()`, `m:vert()`, `m:face()` and `curve()` and path-traced by Leorix itself; there are no
imported models or textures.

| File | What it is |
|---|---|
| `dragon_lib.lua` ... `dragon_look.lua` | the scene, in eight parts (helpers, terrain and houses, ground, landmarks, dragon body, fire, layout, rig, look) |
| `build_dragon.sh` | joins the parts into `dragon_scene.lua` (a script can't load other files) |
| `dragon_scene.lua` | the joined script, which is what `--headless-render` reads |
| `dragon_scene.leorix` | the same scene as a project, written by `render_dragon.sh` (about 30 MB, so it is not committed; the rigged body is stored hidden) |
| `dragon_rigged.glb` | the skinned, animated dragon body |
| `render_dragon.sh` | renders the hero image and the three crops |

## What is real geometry

- **Dragon.** Torso, neck and tail are one elliptical sweep with a radius profile, covered by about 12,000
  overlapping scale plates laid in rows (size falls off towards the head and tail, a tenth are bronze, belly
  plates are a separate material), dorsal spines, head with horns, brow ridges, 36 teeth, tongue, glowing
  throat and slit-pupil eyes, claws, and wings with finger bones as tubes and a membrane panel between each pair.
- **Village.** 30+ timber-frame and stone houses, each with posts, rails, braces, windows, a door and a roof of
  individual tiles or displaced thatch; a church with a slate spire, a keep, a crenellated wall with a gate, a
  stone bridge, a well, market stalls, carts, trees, cobbled lanes (individual stones), a stream.
- **Fire.** Leorix has no volumetrics and no particle system, so the flames are geometry: thousands of tapered,
  swaying emissive tongues in four temperature layers (white core, orange, red, sooty), noisy puffs, a glowing
  heart tube inside the jet, and small emissive area lights in the burning roofs, so the fire really lights the
  dragon and the houses. Smoke is a stack of translucent blobs and embers are tiny emissive instances.

## Rig

`dragon_rig.lua` declares a 50-bone skeleton (spine, neck, jaw, tail, both wings down to the finger bones, both
pairs of legs) and keys it at frames 1, 12 and 24. The model is built in its fire-breathing pose, which is
therefore the bind pose (frame 24); frame 1 arches the neck back with the jaw shut and raises the wings, frame 12
is the lunge with the jaw wide open. `--export-glb` binds the skin meshes (body, belly, head, horns, teeth,
claws, tongue, wing bones and membranes) with automatic weights and writes `dragon_rigged.glb`. The scale plates,
spines and eyes are loose instances and are not part of the skin, so the GLB shows the smooth body underneath.

## Re-render

```sh
sh docs/showcase/render_dragon.sh 640
```

This needs a big instruction budget: `--headless-render` lets a script use 2 billion Lua instructions
(the Scripting panel keeps its 100 million limit).
