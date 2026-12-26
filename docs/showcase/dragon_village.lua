-- Dragon showcase, part 2: terrain, lanes and the timber-frame houses.
-- Geometry is collected into one mesh per material (H.B); dragon_main.lua applies the materials at the end.

local B = {}                                   -- material name -> mesh being built
function H.B(name)
  local b = B[name]
  if not b then b = mesh(); B[name] = b end
  return b
end
H.batches = B
H.fireSpots = {}                               -- burning roofs: {x, y, z, size} for the fire part
H.windowLights = {}

-- ---------------------------------------------------------------- terrain
function H.riverZ(x) return 15 + 3.2 * sin(x * 0.07 + 1.0) + 1.5 * sin(x * 0.21) end
function H.gy(x, z)
  local y = 0.18 * (H.fbm(x * 0.09, 0, z * 0.09, 2) - 0.5)
  if z < -47 then
    local back = H.smoothstep(-47, -125, z)
    y = y + back * (7 + 30 * H.fbm(x * 0.018 + 3, 0, z * 0.02, 3)) * (0.55 + 0.45 * H.smoothstep(-20, 90, abs(x)))
  end
  if abs(x) > 52 then
    local side = H.smoothstep(52, 125, abs(x))
    y = y + side * (6 + 20 * H.fbm(x * 0.02, 5, z * 0.03, 2)) * H.smoothstep(40, -30, z)
  end
  local dr = (z - H.riverZ(x)) / 3.6
  if abs(dr) < 3 then y = y - 1.15 * exp(-dr * dr) end
  if z > 26 then y = y + 1.4 * H.smoothstep(26, 60, z) end
  return y
end

-- ---------------------------------------------------------------- lanes (shared with the landmarks part)
local LANE = H.spline({{-22, 44}, {-15, 30}, {-9, 19}, {-3, 10}, {3, 1.5}, {1, -7}, {-7, -13}, {-8, -22}, {0, -29}, {7, -36}, {9, -44}})
local LANE2 = H.spline({{3, 1.5}, {10, -2}, {19, -5}, {28, -3}, {38, -6}})
local LANE3 = H.spline({{-7, -13}, {-17, -12}, {-28, -9}, {-38, -10}})
local LANE4 = H.spline({{0, -29}, {10, -25}, {20, -20}, {30, -22}})
H.lanes = {{LANE, 4.4}, {LANE2, 3.4}, {LANE3, 3.2}, {LANE4, 3.0}}
function H.laneFrame(L, t)                      -- point and unit tangent (x, z)
  local a, b = L(max(0, t - 0.004)), L(min(1, t + 0.004))
  local tx, tz = H.norm(b[1] - a[1], 0, b[2] - a[2])
  local p = L(t)
  return p[1], p[2], tx, tz
end
local laneSamples = {}                          -- cached points along every lane, so distance queries stay cheap
for _, l in ipairs(H.lanes) do
  for i = 0, 28 do local p = l[1](i / 28); laneSamples[#laneSamples + 1] = p[1]; laneSamples[#laneSamples + 1] = p[2] end
end
function H.distToLane(x, z)
  local best = 1e9
  for i = 1, #laneSamples, 2 do
    local dx, dz = laneSamples[i] - x, laneSamples[i + 1] - z
    local d = dx * dx + dz * dz
    if d < best then best = d end
  end
  return sqrt(best)
end

-- ---------------------------------------------------------------- house frame and parts
-- A Frame turns house-local coordinates (x along the ridge, z across) into the world.
function H.Frame(x, y, z, yaw)
  local c, s = cos(yaw), sin(yaw)
  local f = {x = x, y = y, z = z, yaw = yaw}
  function f.p(lx, ly, lz) return x + lx * c + lz * s, y + ly, z - lx * s + lz * c end
  function f.put(name, P, cx, cy, cz, sx, sy, sz, ry, rx, rz)
    local wx, wy, wz = f.p(cx, cy, cz)
    H.obj(H.B(name), P, wx, wy, wz, sx, sy, sz, yaw + (ry or 0), rx or 0, rz or 0)
  end
  function f.box(name, cx, cy, cz, sx, sy, sz, ry, rx, rz) f.put(name, H.box, cx, cy, cz, sx, sy, sz, ry, rx, rz) end
  return f
end
local Frame = H.Frame

-- roof tile: a thin wedge that is thicker at the eave edge (+z)
local TILE = {v = {-.5,0,-.5, .5,0,-.5, .5,.3,-.5, -.5,.3,-.5, -.5,0,.5, .5,0,.5, .5,1,.5, -.5,1,.5},
              f = {{0,1,2,3}, {4,7,6,5}, {0,4,5,1}, {3,2,6,7}, {0,3,7,4}, {1,5,6,2}}}
-- gable end: triangle prism (x thickness 1, base z -.5..+.5, apex y = 1)
local PRISM = {v = {-.5,0,-.5, -.5,0,.5, -.5,1,0, .5,0,-.5, .5,0,.5, .5,1,0}, f = {{0,1,2}, {3,5,4}, {0,3,4,1}, {1,4,5,2}, {0,2,5,3}}}
H.TILE, H.PRISM = TILE, PRISM

-- tiled roof side in frame f: ridge along x (-hx..hx), eave at (z = ez, y = ey), ridge at (z = 0, y = ry).
-- hole = {u0,u1,v0,v1} leaves a burnt-through gap; charred = chance a tile is burnt black.
local function tileSide(f, hx, ez, ey, ry, mats, hole, charred)
  local rise = ry - ey
  local slope = sqrt(rise * rise + ez * ez)
  local alpha = atan(rise, ez)
  local sa, ca = sin(alpha), cos(alpha)
  local tl, tw = 0.42, 0.38
  local rows = floor(slope / (tl * 0.64))
  local cols = floor(2 * hx / tw)
  for r = 0, rows - 1 do
    local s = (r + 0.5) * (slope / rows)
    local off = (r % 2) * 0.5 * tw
    local v = (r + 0.5) / rows
    for c = 0, cols - 1 do
      local u = (c + 0.5) / cols
      if not (hole and u > hole[1] and u < hole[2] and v > hole[3] and v < hole[4]) then
        local lx = -hx + (c + 0.5) * (2 * hx / cols) + off - tw * 0.25
        if lx < hx - 0.05 then
          local nm = mats[1 + floor(H.rand() * #mats)]
          if charred and H.rand() < charred * (1 - v * 0.5) then nm = "char" end
          local pj = (H.rand() - 0.5) * 0.04
          f.put(nm, TILE, lx, ey + s * sa + 0.03 + 0.02 * r, ez - s * ca, tw * 0.95, 0.10, tl * 1.14, 0, alpha + 0.08 + pj, (H.rand() - 0.5) * 0.06)
        end
      end
    end
  end
end

-- thatched roof side: a displaced grid with straw bundles and a thick, ragged eave
local function thatchSide(f, hx, ez, ey, ry, mat)
  local rise = ry - ey
  local slope = sqrt(rise * rise + ez * ez)
  local alpha = atan(rise, ez)
  local sa, ca = sin(alpha), cos(alpha)
  local m = H.B(mat)
  local NU, NV = floor(hx * 2 * 4), 12
  local rows = {}
  for j = -1, NV do
    local ids = {}
    for i = 0, NU do
      local lx = -hx + 2 * hx * i / NU
      local v = max(0, j) / NV
      local bundle = 0.5 + 0.5 * sin(lx * 5.5 + 2.2 * H.vnoise(lx * 0.8, 0, 3))
      local th = 0.20 + 0.09 * bundle + 0.08 * H.vnoise(lx * 1.7, v * 4, 1) + 0.30 * exp(-v * 8)
      local s = v * slope
      if j <= 0 then s = s - 0.06 * H.vnoise(lx * 8, 2, 2) end
      if j == -1 then th = 0.0 end
      local lz = ez - s * ca - th * sa
      local ly = ey + s * sa + th * ca
      ids[i] = m:vert(f.p(lx, ly, lz))
    end
    rows[#rows + 1] = ids
  end
  for j = 1, #rows - 1 do
    for i = 0, NU - 1 do m:face(rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i]) end
  end
end

-- window with frame, mullions, optional glowing pane (face points to +z of frame g, at local (cx, cy, cz))
local function window(f, cx, cy, cz, side, lit, w, h)
  w, h = w or 0.62, h or 0.82
  f.box("timberL", cx, cy, cz + side * 0.04, w + 0.24, h + 0.24, 0.16)
  f.box(lit and "glowW" or "paneD", cx, cy, cz + side * 0.11, w, h, 0.05)
  f.box("timber", cx, cy, cz + side * 0.14, 0.05, h, 0.05)
  f.box("timber", cx, cy + h * 0.1, cz + side * 0.14, w, 0.05, 0.05)
  f.box("timberL", cx, cy - h / 2 - 0.16, cz + side * 0.12, w + 0.4, 0.07, 0.3)
  if lit then local wx, wy, wz = f.p(cx, cy, cz + side * 0.4); H.windowLights[#H.windowLights + 1] = {wx, wy, wz} end
end

-- One timber-frame facade along local x (face at z = zf, outward sign), from y0 up h.
local function facade(f, hx, zf, side, y0, h, braceAlt, plasterName, wins, doorAt)
  local posts = max(2, floor(2 * hx / 1.45) + 1)
  local dx = 2 * hx / (posts - 1)
  for i = 0, posts - 1 do f.box("timber", -hx + i * dx, y0 + h / 2, zf + side * 0.04, 0.16, h, 0.16) end
  f.box("timber", 0, y0 + 0.07, zf + side * 0.04, 2 * hx + 0.1, 0.14, 0.17)
  f.box("timber", 0, y0 + h - 0.08, zf + side * 0.04, 2 * hx + 0.1, 0.18, 0.18)
  f.box("timber", 0, y0 + h * 0.55, zf + side * 0.03, 2 * hx, 0.09, 0.12)
  for i = 0, posts - 2 do
    local cx = -hx + (i + 0.5) * dx
    local lean = ((i + braceAlt) % 2 == 0) and 1 or -1
    local len = sqrt(dx * dx + (h * 0.45) ^ 2)
    local ang = atan(h * 0.45, dx) * lean
    f.box("timber", cx, y0 + h * 0.78, zf + side * 0.03, len * 0.94, 0.09, 0.1, 0, 0, ang)
    if wins and not (doorAt and abs(cx - doorAt) < 0.9) and H.rand() < 0.85 then
      window(f, cx, y0 + h * 0.3, zf, side, H.rand() < 0.6)
    end
  end
end

-- The house builder. spec: w (ridge length), d (depth), floors, roof = "tile" | "thatch", plaster, tiles = {material names},
-- burn = 0 | 1 (roof burning) | 2 (burnt out), chimney = bool
function H.house(x, z, yaw, spec)
  local w, d, floors = spec.w, spec.d, spec.floors
  local y0 = H.gy(x, z)
  local f = Frame(x, y0, z, yaw)
  local h1, h2 = 2.55, 2.3
  local hx, hz = w / 2, d / 2
  local plaster = spec.plaster
  -- stone plinth
  f.box("stone", 0, 0.1, 0, w + 0.3, 0.9, d + 0.3)
  -- ground floor
  f.box(plaster, 0, 0.55 + h1 / 2, 0, w, h1, d)
  facade(f, hx, hz, 1, 0.55, h1, 0, plaster, true, spec.doorX)
  facade(f, hx, -hz, -1, 0.55, h1, 1, plaster, true, nil)
  local sf = {[-1] = Frame(x, y0, z, yaw - PI / 2), [1] = Frame(x, y0, z, yaw + PI / 2)}   -- frames facing the gable ends
  for _, sx in ipairs({-1, 1}) do                -- gable-end walls
    f.box("timber", sx * (hx + 0.04), 0.55 + h1 / 2, 0, 0.16, h1, 0.16 + d, 0, 0, 0)
    window(sf[sx], 0, 0.55 + h1 * 0.55, hx, 1, H.rand() < 0.6, 0.6, 0.8)
  end
  -- door on the front
  local dX = spec.doorX
  f.box("door", dX, 0.55 + 1.0, hz + 0.05, 1.05, 2.0, 0.14)
  f.box("timber", dX, 0.55 + 2.08, hz + 0.08, 1.35, 0.2, 0.2)
  f.box("timber", dX - 0.62, 0.55 + 1.05, hz + 0.08, 0.18, 2.1, 0.2)
  f.box("timber", dX + 0.62, 0.55 + 1.05, hz + 0.08, 0.18, 2.1, 0.2)
  f.box("stone", dX, 0.4, hz + 0.45, 1.6, 0.18, 0.7)
  local top = 0.55 + h1
  local ex = hx
  local ez = hz
  if floors == 2 then                            -- jettied upper storey
    local jo = 0.42
    f.box("timber", 0, top + 0.06, 0, w + 0.1, 0.22, d + 0.2)
    for i = -2, 2 do f.box("timber", i * (w / 5), top - 0.18, hz + 0.1, 0.18, 0.4, 0.5, 0, 0.5) end
    f.box(plaster, 0, top + 0.12 + h2 / 2, 0, w + 0.2, h2, d + 2 * jo - 0.0)
    facade(f, hx + 0.1, hz + jo, 1, top + 0.12, h2, 1, plaster, true, nil)
    facade(f, hx + 0.1, -hz - jo, -1, top + 0.12, h2, 0, plaster, true, nil)
    top = top + 0.12 + h2
    ex = hx + 0.1
    ez = hz + jo
  end
  -- gable-end triangles (plaster with a timber frame)
  local rise = (ez + 0.55) * 0.86
  local ridge = top + rise
  f.put(plaster, H.PRISM, hx + 0.1, top, 0, 0.22, rise, 2 * ez)
  f.put(plaster, H.PRISM, -hx - 0.1, top, 0, 0.22, rise, 2 * ez)
  for _, sx in ipairs({-1, 1}) do
    f.box("timber", sx * (hx + 0.2), top + rise * 0.35, 0, 0.12, 0.14, ez * 1.1)
    f.box("timber", sx * (hx + 0.2), top + rise * 0.5, 0, 0.12, rise, 0.12)
    window(sf[sx], 0, top + rise * 0.32, hx + 0.22, 1, H.rand() < 0.7, 0.5, 0.6)
  end
  -- roof
  local oz = ez + 0.5                            -- eave overhang
  local hxr = ex + 0.45
  local ey = top - 0.18
  local ryr = ridge + 0.1
  local burning = spec.burn and spec.burn > 0
  local holeA, holeB
  if burning then
    local ux = 0.2 + H.rand() * 0.35
    holeA = {ux, ux + 0.25 + H.rand() * 0.2, 0.15, 0.75}
    holeB = {ux + 0.1, ux + 0.35, 0.35, 0.95}
    if spec.burn == 2 then holeA = {0.1, 0.8, 0.0, 0.9}; holeB = {0.15, 0.85, 0.1, 1.0} end
  end
  local mats = spec.tiles
  if spec.roof == "thatch" then
    for _, side in ipairs({1, -1}) do
      local g = Frame(x, y0, z, yaw + (side < 0 and PI or 0))
      thatchSide(g, hxr, oz, ey, ryr, spec.thatch or "thatch")
    end
    f.box("thatchD", 0, ryr + 0.1, 0, hxr * 2 + 0.2, 0.34, 0.5)
    f.box("thatchD", 0, ryr + 0.2, 0, hxr * 2 + 0.3, 0.12, 0.34)
  else
    for _, side in ipairs({1, -1}) do
      local g = Frame(x, y0, z, yaw + (side < 0 and PI or 0))
      tileSide(g, hxr, oz, ey, ryr, mats, (side > 0) and holeA or holeB, burning and (spec.burn == 2 and 0.8 or 0.18) or nil)
    end
    f.box(mats[1], 0, ryr + 0.07, 0, hxr * 2 + 0.2, 0.2, 0.4)
  end
  if burning then                                -- exposed charred rafters and glowing embers under the hole
    local g = Frame(x, y0, z, yaw)
    local sl = sqrt((ryr - ey) ^ 2 + oz * oz)
    local al = atan(ryr - ey, oz)
    local bx = 0
    for k = 1, 9 do
      local lx = -hxr + (k - 0.5) * (2 * hxr / 9)
      if H.rand() < 0.8 then g.box("char", lx, (ey + ryr) / 2 - 0.1, oz / 2 - 0.0, 0.14, 0.16, sl, 0, al, 0) end
    end
    g.box("ember", 0, top + 0.5, 0, hxr * 1.2, 0.1, ez * 1.2)
    local fx, fy, fz = g.p((H.rand() - 0.5) * hxr * 0.8, ryr - 0.2, 0.5)
    H.fireSpots[#H.fireSpots + 1] = {x = fx, y = fy, z = fz, size = (spec.burn == 2 and 1.2 or 1.6) * (0.8 + 0.4 * H.rand()), w = hxr, yaw = yaw}
  end
  -- chimney
  if spec.chimney then
    local cx = (H.rand() < 0.5 and -1 or 1) * hx * 0.5
    local ch = ryr + 0.9 - 0.2
    f.box("stoneD", cx, (top + ch) / 2 - 0.2, 0, 0.85, ch - top + 1.4, 0.85)
    f.box("stone", cx, ch + 0.45, 0, 1.05, 0.22, 1.05)
    f.box("char", cx, ch + 0.58, 0, 0.55, 0.06, 0.55)
  end
  -- stack of firewood / barrel by the wall
  if H.rand() < 0.5 then H.barrel(f.p(hx * (H.rand() * 0.8 - 0.4) + 1, 0, hz + 1.0)) end
  return f
end

-- barrel: two bulged frusta with hoops
function H.barrel(x, y, z, s)
  s = s or 1
  local m, h = H.B("barrel"), H.B("iron")
  H.obj(m, H.frustum(10, 0.36, 0.44, false, true), x, y, z, s, 0.45 * s, s)
  H.obj(m, H.frustum(10, 0.44, 0.36, true, false), x, y + 0.45 * s, z, s, 0.45 * s, s)
  H.obj(h, H.frustum(10, 0.445, 0.445, false, false), x, y + 0.18 * s, z, s, 0.05 * s, s)
  H.obj(h, H.frustum(10, 0.445, 0.445, false, false), x, y + 0.7 * s, z, s, 0.05 * s, s)
end
