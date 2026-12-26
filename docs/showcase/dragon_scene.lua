-- Dragon showcase, part 1 of 5: shared helpers.
-- The five dragon_*.lua parts are joined by build_dragon.sh into dragon_scene.lua, because a Leorix
-- script cannot load another file. Everything is built from m:vert()/m:face() and curve(); nothing is
-- imported, painted or edited afterwards.

local sin, cos, sqrt, floor, abs, min, max, exp, atan = math.sin, math.cos, math.sqrt, math.floor, math.abs, math.min, math.max, math.exp, math.atan
local H = {}                       -- every helper lives here to stay under Lua's 200-locals limit

-- deterministic random numbers and value noise
local seed = 20241225
function H.rand() seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648 end
function H.rr(a, b) return a + (b - a) * H.rand() end
function H.reseed(s) seed = s end
local function hash(x, y, z)
  local h = sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453
  return h - floor(h)
end
local function smooth(t) return t * t * (3 - 2 * t) end
function H.vnoise(x, y, z)
  local xi, yi, zi = floor(x), floor(y), floor(z)
  local xf, yf, zf = smooth(x - xi), smooth(y - yi), smooth(z - zi)
  local function L(a, b, t) return a + (b - a) * t end
  local function c(i, j, k) return hash(xi + i, yi + j, zi + k) end
  return L(L(L(c(0,0,0), c(1,0,0), xf), L(c(0,1,0), c(1,1,0), xf), yf),
           L(L(c(0,0,1), c(1,0,1), xf), L(c(0,1,1), c(1,1,1), xf), yf), zf)
end
function H.fbm(x, y, z, oct)
  local s, a, f = 0, 0.5, 1
  for _ = 1, oct do s = s + a * H.vnoise(x * f, y * f, z * f); a = a * 0.5; f = f * 2.03 end
  return s
end
function H.lerp(a, b, t) return a + (b - a) * t end
function H.clamp(v, lo, hi) return v < lo and lo or (v > hi and hi or v) end
function H.smoothstep(a, b, x) local t = H.clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t) end

-- vectors as plain numbers
function H.norm(x, y, z) local l = sqrt(x * x + y * y + z * z); if l < 1e-9 then return 0, 1, 0 end; return x / l, y / l, z / l end
function H.cross(ax, ay, az, bx, by, bz) return ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx end

-- rotation R = Ry(yaw) * Rx(pitch) * Rz(roll); returns its three columns
function H.rot(yaw, pitch, roll)
  yaw, pitch, roll = yaw or 0, pitch or 0, roll or 0
  local cy, sy, cp, sp, cr, sr = cos(yaw), sin(yaw), cos(pitch), sin(pitch), cos(roll), sin(roll)
  -- Rx*Rz
  local m11, m12, m13 = cr, -sr, 0
  local m21, m22, m23 = cp * sr, cp * cr, -sp
  local m31, m32, m33 = sp * sr, sp * cr, cp
  -- Ry * (Rx*Rz)
  return cy * m11 + sy * m31, m21, -sy * m11 + cy * m31,
         cy * m12 + sy * m32, m22, -sy * m12 + cy * m32,
         cy * m13 + sy * m33, m23, -sy * m13 + cy * m33
end

-- a prefab is {v = {x,y,z, ...}, f = {{i,j,k,...}, ...}} with 0-based indices
-- put() instances it into mesh m: origin o, local axes a, b, c (columns, already scaled)
function H.put(m, P, ox, oy, oz, ax, ay, az, bx, by, bz, cx, cy, cz)
  local V, F = P.v, P.f
  local n = #V // 3
  local id = {}
  for i = 0, n - 1 do
    local x, y, z = V[3 * i + 1], V[3 * i + 2], V[3 * i + 3]
    id[i] = m:vert(ox + ax * x + bx * y + cx * z, oy + ay * x + by * y + cy * z, oz + az * x + bz * y + cz * z)
  end
  for k = 1, #F do
    local f = F[k]
    local a, b, c, d = f[1], f[2], f[3], f[4]
    if d == nil then m:face(id[a], id[b], id[c])
    elseif f[5] == nil then m:face(id[a], id[b], id[c], id[d])
    else local t = {}; for j = 1, #f do t[j] = id[f[j]] end; m:face(table.unpack(t)) end
  end
end
-- instance with position, scale and Euler rotation
function H.obj(m, P, x, y, z, sx, sy, sz, yaw, pitch, roll)
  local ax, ay, az, bx, by, bz, cx, cy, cz = H.rot(yaw, pitch, roll)
  H.put(m, P, x, y, z, ax * sx, ay * sx, az * sx, bx * sy, by * sy, bz * sy, cx * sz, cy * sz, cz * sz)
end

-- prefabs ------------------------------------------------------------------
-- unit cube centred on the origin
H.box = {v = {-.5,-.5,-.5, .5,-.5,-.5, .5,.5,-.5, -.5,.5,-.5, -.5,-.5,.5, .5,-.5,.5, .5,.5,.5, -.5,.5,.5},
         f = {{0,3,2,1}, {4,5,6,7}, {0,1,5,4}, {3,7,6,2}, {0,4,7,3}, {1,2,6,5}}}
-- cube sitting on y = 0
H.pillar = {v = {-.5,0,-.5, .5,0,-.5, .5,1,-.5, -.5,1,-.5, -.5,0,.5, .5,0,.5, .5,1,.5, -.5,1,.5}, f = H.box.f}
-- closed frustum from y=0 (radius r0) to y=1 (radius r1)
function H.frustum(n, r0, r1, capTop, capBot)
  local v, f = {}, {}
  for s = 0, n - 1 do
    local a = 2 * math.pi * s / n
    v[#v + 1] = cos(a) * r0; v[#v + 1] = 0; v[#v + 1] = sin(a) * r0
    v[#v + 1] = cos(a) * r1; v[#v + 1] = 1; v[#v + 1] = sin(a) * r1
  end
  for s = 0, n - 1 do
    local s2 = (s + 1) % n
    f[#f + 1] = {2 * s, 2 * s2, 2 * s2 + 1, 2 * s + 1}
  end
  if capTop ~= false and r1 > 0 then local t = {}; for s = 0, n - 1 do t[#t + 1] = 2 * s + 1 end; f[#f + 1] = t end
  if capBot ~= false and r0 > 0 then local t = {}; for s = n - 1, 0, -1 do t[#t + 1] = 2 * s end; f[#f + 1] = t end
  return {v = v, f = f}
end
-- unit sphere; wob(x,y,z) optionally scales the radius per direction
function H.sphere(seg, rings, wob)
  local v, f = {}, {}
  for r = 0, rings do
    local th = math.pi * r / rings
    for s = 0, seg - 1 do
      local ph = 2 * math.pi * s / seg
      local dx, dy, dz = sin(th) * cos(ph), cos(th), sin(th) * sin(ph)
      local k = wob and wob(dx, dy, dz) or 1
      v[#v + 1] = dx * k; v[#v + 1] = dy * k; v[#v + 1] = dz * k
    end
  end
  for r = 0, rings - 1 do
    for s = 0, seg - 1 do
      local s2 = (s + 1) % seg
      local a, b, c, d = r * seg + s, r * seg + s2, (r + 1) * seg + s2, (r + 1) * seg + s
      if r == 0 then f[#f + 1] = {a, c, d} elseif r == rings - 1 then f[#f + 1] = {a, b, c} else f[#f + 1] = {a, b, c, d} end
    end
  end
  return {v = v, f = f}
end

-- a closed strip tube along a polyline of {x,y,z,r} stations (round cross-section), for beams and limbs
function H.tube(m, pts, sides, capEnds)
  local nrm = #pts
  local rings = {}
  local ux, uy, uz = 0, 1, 0
  for i = 1, nrm do
    local p = pts[i]
    local q0, q1 = pts[max(1, i - 1)], pts[min(nrm, i + 1)]
    local tx, ty, tz = H.norm(q1[1] - q0[1], q1[2] - q0[2], q1[3] - q0[3])
    if abs(ty) > 0.95 then ux, uy, uz = 1, 0, 0 else ux, uy, uz = 0, 1, 0 end
    local nx, ny, nz = H.norm(H.cross(tx, ty, tz, ux, uy, uz))
    local bx, by, bz = H.cross(nx, ny, nz, tx, ty, tz)
    local r = p[4]
    rings[i] = {}
    for s = 0, sides - 1 do
      local a = 2 * math.pi * s / sides
      local ca, sa = cos(a) * r, sin(a) * r
      rings[i][s] = m:vert(p[1] + nx * ca + bx * sa, p[2] + ny * ca + by * sa, p[3] + nz * ca + bz * sa)
    end
  end
  for i = 1, nrm - 1 do
    for s = 0, sides - 1 do
      local s2 = (s + 1) % sides
      m:face(rings[i][s], rings[i + 1][s], rings[i + 1][s2], rings[i][s2])
    end
  end
  if capEnds then
    local a, b = {}, {}
    for s = 0, sides - 1 do a[#a + 1] = rings[1][sides - 1 - s]; b[#b + 1] = rings[nrm][s] end
    m:face(table.unpack(a)); m:face(table.unpack(b))
  end
end

-- Catmull-Rom through control points {x,y,z,...}; returns t in 0..1 evaluator
function H.spline(P)
  local n = #P
  return function(t)
    t = H.clamp(t, 0, 1) * (n - 1)
    local i = min(floor(t), n - 2); local u = t - i
    local p0, p1, p2, p3 = P[max(1, i)], P[i + 1], P[i + 2], P[min(n, i + 3)]
    local out = {}
    for k = 1, #p1 do
      local a, b, c, d = p0[k], p1[k], p2[k], p3[k]
      out[k] = 0.5 * ((2 * b) + (-a + c) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (-a + 3 * b - 3 * c + d) * u * u * u)
    end
    return out
  end
end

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

-- Dragon showcase, part 3: terrain mesh, stream, lanes with cobbles, and the placement of the houses.

-- ---------------------------------------------------------------- terrain mesh (grass and bare earth patches)
do
  local function axis(lo, hi, near0, near1)
    local t, v = {}, lo
    while v < hi do
      t[#t + 1] = v
      local d = (v > near0 and v < near1) and 1.25 or min(9, 1.25 + 0.09 * (min(abs(v - near0), abs(v - near1))))
      v = v + d
    end
    t[#t + 1] = hi
    return t
  end
  local xs, zs = axis(-175, 175, -48, 50), axis(-175, 140, -50, 34)
  local m, ids
  local gm, dm = H.B("grass"), H.B("dirt")
  local nx, nz = #xs, #zs
  local hgt, idG, idD = {}, {}, {}                 -- heights once per grid vertex, vertex ids per mesh on demand
  for j = 1, nz do
    for i = 1, nx do hgt[(j - 1) * nx + i] = H.gy(xs[i], zs[j]) end
  end
  local function vtx(m, ids, i, j)
    local k = (j - 1) * nx + i
    local v = ids[k]
    if not v then v = m:vert(xs[i], hgt[k], zs[j]); ids[k] = v end
    return v
  end
  for j = 1, nz - 1 do
    for i = 1, nx - 1 do
      local cx, cz = (xs[i] + xs[i + 1]) / 2, (zs[j] + zs[j + 1]) / 2
      local bare = false
      if abs(cx) < 70 and cz > -56 and cz < 40 then
        bare = H.fbm(cx * 0.06 + 9, 0, cz * 0.06, 2) > 0.53
        if not bare and H.distToLane(cx, cz) < 6.5 then bare = H.vnoise(cx * 0.25, 4, cz * 0.25) > 0.35 end
      end
      if bare then m = dm; ids = idD else m = gm; ids = idG end
      m:face(vtx(m, ids, i, j), vtx(m, ids, i, j + 1), vtx(m, ids, i + 1, j + 1), vtx(m, ids, i + 1, j))
    end
  end
end

-- ---------------------------------------------------------------- stream
do
  local m = H.B("water")
  local prev
  for x = -175, 175, 3 do
    local zc = H.riverZ(x)
    local a, b = m:vert(x, -0.5, zc - 5.2), m:vert(x, -0.5, zc + 5.2)
    if prev then m:face(prev[1], prev[2], b, a) end
    prev = {a, b}
  end
  -- reeds along the banks
  local r = H.B("reed")
  for k = 1, 260 do
    local x = H.rr(-60, 70)
    local side = H.rand() < 0.5 and -1 or 1
    local z = H.riverZ(x) + side * H.rr(3.3, 4.4)
    local h = H.rr(0.8, 1.7)
    local bx, bz = H.rr(-0.3, 0.3), H.rr(-0.3, 0.3)
    local y = H.gy(x, z)
    local a, b, c = r:vert(x - 0.04, y, z), r:vert(x + 0.04, y, z), r:vert(x + bx, y + h, z + bz)
    r:face(a, b, c); r:face(b, a, c)
  end
end

-- ---------------------------------------------------------------- lanes: dark packed earth ribbon plus individual cobbles
do
  local lm = H.B("lane")
  local stone = H.frustum(6, 0.5, 0.40, true, false)
  local cobbles = {H.B("cobbleA"), H.B("cobbleB"), H.B("cobbleC")}
  for _, l in ipairs(H.lanes) do
    local L, W = l[1], l[2]
    local prev
    local N = 90
    for i = 0, N do
      local x, z, tx, tz = H.laneFrame(L, i / N)
      local nx, nz = -tz, tx
      local wv = W * (0.5 + 0.06 * sin(i * 0.9))
      local ax, az, bx, bz = x + nx * wv, z + nz * wv, x - nx * wv, z - nz * wv
      local pa = lm:vert(ax, H.gy(ax, az) + 0.045, az)
      local pb = lm:vert(bx, H.gy(bx, bz) + 0.045, bz)
      if prev then lm:face(prev[1], pa, pb, prev[2]) end
      prev = {pa, pb}
    end
    local len = N * 1.0
    local count = floor(len * W * 3.2)
    for k = 1, count do
      local t = H.rand()
      local x, z, tx, tz = H.laneFrame(L, t)
      local off = (H.rand() * 2 - 1) * W * 0.5 * (0.92 + 0.1 * sin(t * 90 * 0.9))
      local px, pz = x + (-tz) * off, z + tx * off
      local s = H.rr(0.28, 0.5)
      local ya = atan(tz, tx) + H.rr(-0.4, 0.4)
      H.obj(cobbles[1 + floor(H.rand() * 3)], stone, px, H.gy(px, pz) + 0.04, pz, s, H.rr(0.07, 0.14), s * H.rr(0.8, 1.2), ya, H.rr(-0.05, 0.05), H.rr(-0.05, 0.05))
    end
  end
end

-- ---------------------------------------------------------------- where the houses go
H.placed = {}
local function clear(x, z, r)
  if z < -34 or z > 9 then return false end
  if abs(x - 3) < 10 and abs(z + 2) < 9 then return false end              -- market square
  if sqrt((x + 21) ^ 2 + (z + 24) ^ 2) < 15 + r * 0.3 then return false end  -- church and yard
  if sqrt((x - 34) ^ 2 + (z + 27) ^ 2) < 11 + r * 0.3 then return false end  -- keep
  if abs(z - H.riverZ(x)) < 8 + r then return false end
  if H.distToLane(x, z) < 3.0 then return false end
  for _, p in ipairs(H.placed) do
    if (p[1] - x) ^ 2 + (p[2] - z) ^ 2 < (p[3] + r + 0.8) ^ 2 then return false end
  end
  return true
end
H.clearSpot = clear

local function makeSpec(burn)
  local sp = {w = H.rr(5.2, 8.6), d = H.rr(4.0, 5.4), floors = H.rand() < 0.55 and 2 or 1, chimney = H.rand() < 0.75, burn = burn}
  sp.doorX = H.rr(-1.2, 1.2)
  local pr = H.rand()
  sp.plaster = pr < 0.45 and "plaster" or (pr < 0.75 and "plasterB" or "plasterC")
  if H.rand() < 0.27 and burn == 0 then sp.roof = "thatch"; sp.thatch = H.rand() < 0.5 and "thatch" or "thatchB"
  else
    sp.roof = "tile"
    local q = H.rand()
    sp.tiles = q < 0.4 and {"tileA", "tileA", "tileB", "tileC"} or (q < 0.75 and {"tileB", "tileB", "tileA", "tileE"} or {"tileD", "tileD", "tileE", "tileC"})
  end
  return sp
end

local function addHouse(x, z, yaw, burn)
  local sp = makeSpec(burn)
  H.house(x, z, yaw, sp)
  H.placed[#H.placed + 1] = {x, z, sp.w / 2 * 0.9 + 0.2}
end

-- burning quarter first (to the right, under the fire): hand-placed anchors keep the composition
local burnSpots = {{31, 4.5, 3.14}, {20, 2.0, 3.3}, {45, 3, 3.0}, {26, -8.5, 0.1}, {38, -6.5, 2.9}, {15, -9.0, 3.0}, {41, -14, 0.2}}
for i, b in ipairs(burnSpots) do   -- hand placed, so they are not subject to the usual spacing rules
  addHouse(b[1], b[2], b[3], (i == 6 or i == 7) and 2 or 1)
end
-- houses along the lanes, facing them
for li, l in ipairs(H.lanes) do
  local steps = li == 1 and 30 or 14
  for k = 0, steps do
    local t = 0.04 + 0.92 * k / steps
    local x, z, tx, tz = H.laneFrame(l[1], t)
    for _, sg in ipairs({-1, 1}) do
      local nx, nz = -tz * sg, tx * sg
      local off = l[2] / 2 + 3.4 + H.rr(0.0, 1.8)
      local hx, hz = x + nx * off, z + nz * off
      local yaw = atan(-nx, -nz) + H.rr(-0.12, 0.12)
      if clear(hx, hz, 3.8) and #H.placed < 38 then addHouse(hx, hz, yaw, 0) end
    end
  end
end
-- a few fillers behind the first rows
for _ = 1, 160 do
  if #H.placed >= 38 then break end
  local x, z = H.rr(-44, 48), H.rr(-33, 8)
  if clear(x, z, 3.8) then addHouse(x, z, H.rr(-PI, PI), 0) end
end
print("houses:", #H.placed)

-- Dragon showcase, part 4: church, keep, town wall and gate, bridge, well, market, carts and trees.

-- a course-laid stone wall in frame f: along local x from x0 to x1, height y0..y1, centred on z with thickness th
function H.blockWall(f, names, x0, x1, y0, y1, z, th, ch, bl)
  ch, bl = ch or 0.42, bl or 0.95
  local rows = floor((y1 - y0) / ch + 0.5)
  local rh = (y1 - y0) / rows
  for r = 0, rows - 1 do
    local x = x0 - (r % 2) * bl * 0.5
    while x < x1 do
      local len = bl * H.rr(0.7, 1.3)
      local a, b = max(x, x0), min(x + len, x1)
      if b - a > 0.15 then
        f.box(names[1 + floor(H.rand() * #names)], (a + b) / 2, y0 + (r + 0.5) * rh, z + H.rr(-0.025, 0.025), (b - a) * 0.97, rh * 0.95, th)
      end
      x = x + len
    end
  end
end
-- merlons along local x
function H.merlons(f, name, x0, x1, y, z, th, w, h)
  local x = x0
  while x < x1 do f.box(name, x + w / 2, y + h / 2, z, w, h, th); x = x + w * 2 end
end

-- a round tower with a conical tiled roof (world position, radius, height)
function H.roundTower(x, z, r, h, roofH)
  local y0 = H.gy(x, z) - 0.5
  local seg = 18
  for row = 0, floor(h / 0.5) - 1 do
    local ang = (row % 2) * PI / seg
    H.obj(H.B(row % 3 == 0 and "stoneD" or "stone"), H.frustum(seg, 1, 1, false, false), x, y0 + row * 0.5, z, r * H.rr(0.985, 1.01), 0.5, r * H.rr(0.985, 1.01), ang)
  end
  H.obj(H.B("stone"), H.frustum(seg, 1, 1, true, true), x, y0 + h, z, r + 0.35, 0.5, r + 0.35)
  for k = 0, 11 do
    local a = k / 12 * 2 * PI
    H.obj(H.B("stone"), H.box, x + cos(a) * (r + 0.2), y0 + h + 0.8, z + sin(a) * (r + 0.2), 0.9, 0.9, 0.55, -a)
  end
  -- conical roof as tiled bands
  local bands = floor(roofH / 0.4)
  for b = 0, bands - 1 do
    local t0, t1 = b / bands, (b + 1) / bands
    H.obj(H.B(b % 2 == 0 and "tileA" or "tileC"), H.frustum(seg, 1.0 - t0 * 0.97 + 0.08, 1.0 - t1 * 0.97 + 0.08, false, false), x, y0 + h + 0.4 + t0 * roofH, z, r + 0.5, roofH / bands * 1.15, r + 0.5, b * 0.2)
  end
  local w = H.B("glowW")
  H.obj(w, H.box, x + r * 0.97, y0 + h * 0.62, z, 0.12, 0.8, 0.45, 0)
  return y0
end

-- ---------------------------------------------------------------- church
function H.church(x, z, yaw)
  local y0 = H.gy(x, z) - 0.4
  local f = H.Frame(x, y0, z, yaw)
  local L, W, WH = 19, 8, 7.2
  local sn = {"stone", "stone", "stoneD", "stone"}
  H.blockWall(f, sn, -L / 2 + 3, L / 2, 0, WH, W / 2, 0.7)
  H.blockWall(f, sn, -L / 2 + 3, L / 2, 0, WH, -W / 2, 0.7)
  H.blockWall(f, sn, -L / 2 + 3, L / 2, 0, WH + 0.2, 0, 0.5)   -- core
  -- end wall (east) with a tall window
  local g = H.Frame(x, y0, z, yaw + PI / 2)
  H.blockWall(g, sn, -W / 2, W / 2, 0, WH, -L / 2, 0.7)
  -- steep slate roof: rows of slates on two planes
  local rise = 4.8
  for _, sd in ipairs({1, -1}) do
    local f2 = H.Frame(x, y0, z, yaw + (sd < 0 and PI or 0))
    local ez, ey, ry = W / 2 + 0.5, WH - 0.1, WH + rise
    local slope = sqrt((ry - ey) ^ 2 + ez ^ 2)
    local alpha = atan(ry - ey, ez)
    local rows = floor(slope / 0.3)
    local lo, hi = -L / 2 + 3 - 0.3, L / 2 + 0.4
    local cols = floor((hi - lo) / 0.5)
    for r = 0, rows - 1 do
      local s = (r + 0.5) * slope / rows
      for c = 0, cols - 1 do
        local lx = lo + (c + 0.5 + (r % 2) * 0.5) * (hi - lo) / cols
        if lx < hi then
          f2.put(H.rand() < 0.5 and "tileD" or "tileC", H.TILE, lx, ey + s * sin(alpha) + 0.03 + 0.012 * r, ez - s * cos(alpha), 0.48, 0.08, 0.36, 0, alpha + 0.1, 0)
        end
      end
    end
    f.box("tileD", (lo + hi) / 2, ry + 0.1, 0, hi - lo, 0.2, 0.35)
  end
  f.put("stone", H.PRISM, L / 2 - 0.05, WH, 0, 0.7, rise + 0.1, W + 0.4)
  -- buttresses and lancet windows
  for k = 0, 4 do
    local bx = -L / 2 + 4.2 + k * 3.4
    for _, sd in ipairs({1, -1}) do
      f.box("stone", bx, 2.2, sd * (W / 2 + 0.55), 0.9, 4.4, 1.1)
      f.box("stone", bx, 4.6, sd * (W / 2 + 0.4), 0.9, 1.0, 0.7, 0, sd * -0.5)
      local gl = (k % 2 == 0) and "glowStainA" or "glowStainB"
      f.box("stoneD", bx + 1.7, 3.6, sd * (W / 2 + 0.38), 1.0, 3.2, 0.12)
      f.box(gl, bx + 1.7, 3.6, sd * (W / 2 + 0.43), 0.62, 2.7, 0.08)
      f.box(gl, bx + 1.7, 5.1, sd * (W / 2 + 0.43), 0.34, 0.8, 0.08, 0, 0, 0.78)
    end
  end
  -- west tower
  local tx = -L / 2 + 1.5
  local TW, TH = 6.2, 15
  local ft = H.Frame(x, y0, z, yaw)
  H.blockWall(ft, sn, tx - TW / 2, tx + TW / 2, 0, TH, TW / 2, 0.8, 0.45, 0.9)
  H.blockWall(ft, sn, tx - TW / 2, tx + TW / 2, 0, TH, -TW / 2, 0.8, 0.45, 0.9)
  local fg = H.Frame(x, y0, z, yaw + PI / 2)
  H.blockWall(fg, sn, -TW / 2, TW / 2, 0, TH, -tx - TW / 2, 0.8, 0.45, 0.9)
  H.blockWall(fg, sn, -TW / 2, TW / 2, 0, TH, -tx + TW / 2, 0.8, 0.45, 0.9)
  ft.box("stoneD", tx, TH + 0.2, 0, TW + 0.6, 0.5, TW + 0.6)
  -- belfry: glowing openings on all four faces
  for _, sd in ipairs({1, -1}) do
    ft.box("stoneD", tx, TH - 2.0, sd * (TW / 2 + 0.05), 1.5, 2.6, 0.2)
    ft.box("glowW", tx, TH - 2.0, sd * (TW / 2 + 0.1), 1.1, 2.2, 0.1)
    fg.box("stoneD", 0, TH - 2.0, -tx + sd * (TW / 2 + 0.05), 1.5, 2.6, 0.2)
    fg.box("glowW", 0, TH - 2.0, -tx + sd * (TW / 2 + 0.1), 1.1, 2.2, 0.1)
  end
  -- octagonal slate spire: stacked bands, each narrower
  local bands, SH = 26, 12.5
  for b = 0, bands - 1 do
    local t0, t1 = b / bands, (b + 1) / bands
    local r0, r1 = (TW * 0.62) * (1 - t0) + 0.05, (TW * 0.62) * (1 - t1) + 0.05
    local wx, wy, wz = ft.p(tx, TH + 0.45 + t0 * SH, 0)
    H.obj(H.B(b % 2 == 0 and "tileD" or "tileC"), H.frustum(8, r0, r1, false, false), wx, wy, wz, 1, SH / bands * 1.12, 1, yaw + PI / 8 + (b % 2) * 0.1)
  end
  local sx, sy, sz = ft.p(tx, TH + 0.45 + SH, 0)
  H.obj(H.B("iron"), H.frustum(6, 0.06, 0.02, true, true), sx, sy, sz, 1, 2.4, 1)
  H.obj(H.B("glowW"), H.sphere(8, 5), sx, sy + 2.5, sz, 0.18, 0.18, 0.18)
  -- door and porch
  f.box("door", -L / 2 + 0.2, 1.4, -TW / 2 - 0.15, 0.2, 2.8, 1.8)
  H.fireSpotsChurch = {x = sx, y = sy, z = sz}
end

-- ---------------------------------------------------------------- keep (square tower with turrets)
function H.keep(x, z, yaw)
  local y0 = H.gy(x, z) - 0.4
  local f = H.Frame(x, y0, z, yaw)
  local S, TH = 11, 19
  local sn = {"stone", "stoneD", "stone", "stone"}
  for _, sd in ipairs({1, -1}) do
    H.blockWall(f, sn, -S / 2, S / 2, 0, TH, sd * S / 2, 0.9, 0.5, 1.1)
    local g = H.Frame(x, y0, z, yaw + PI / 2)
    H.blockWall(g, sn, -S / 2, S / 2, 0, TH, sd * S / 2, 0.9, 0.5, 1.1)
  end
  f.box("stoneD", 0, TH + 0.3, 0, S + 1.4, 0.7, S + 1.4)
  H.merlons(f, "stone", -S / 2 - 0.5, S / 2 + 0.5, TH + 0.65, S / 2 + 0.55, 0.7, 1.0, 1.2)
  H.merlons(f, "stone", -S / 2 - 0.5, S / 2 + 0.5, TH + 0.65, -S / 2 - 0.55, 0.7, 1.0, 1.2)
  local g = H.Frame(x, y0, z, yaw + PI / 2)
  H.merlons(g, "stone", -S / 2 - 0.5, S / 2 + 0.5, TH + 0.65, S / 2 + 0.55, 0.7, 1.0, 1.2)
  H.merlons(g, "stone", -S / 2 - 0.5, S / 2 + 0.5, TH + 0.65, -S / 2 - 0.55, 0.7, 1.0, 1.2)
  -- arrow slits and a lit hall window
  for k = 0, 3 do
    for _, sd in ipairs({1, -1}) do
      f.box("paneD", -3 + k * 2, 8 + (k % 2) * 4, sd * (S / 2 + 0.5), 0.35, 1.4, 0.1)
      g.box("paneD", -3 + k * 2, 8 + (k % 2) * 4, sd * (S / 2 + 0.5), 0.35, 1.4, 0.1)
    end
  end
  f.box("glowW", 0, 12.5, S / 2 + 0.5, 1.2, 2.0, 0.12)
  f.box("glowW", 2.5, 12.5, S / 2 + 0.5, 1.2, 2.0, 0.12)
  -- corner turrets with spiked roofs
  for _, cx in ipairs({-1, 1}) do
    for _, cz in ipairs({-1, 1}) do
      local wx, wy, wz = f.p(cx * (S / 2 + 0.3), 0, cz * (S / 2 + 0.3))
      H.obj(H.B("stone"), H.frustum(10, 1, 1, true, true), wx, y0, wz, 1.5, TH + 3.6, 1.5)
      H.obj(H.B("tileD"), H.frustum(10, 1.2, 0.0, false, true), wx, y0 + TH + 3.6, wz, 1.8, 3.2, 1.8)
    end
  end
  -- flagpole with a banner
  local px, py, pz = f.p(0, TH + 1, 0)
  H.obj(H.B("timber"), H.frustum(5, 0.1, 0.06, true, true), px, py, pz, 1, 6.5, 1)
  f.box("bannerR", 0.9, TH + 6.3, 0.0, 1.8, 1.0, 0.05)
end

-- ---------------------------------------------------------------- town wall with gate towers, bridge, well, market
function H.townWall()
  local zw = -40
  local f = H.Frame(0, 0, zw, 0)
  local function seg(x0, x1)
    local y0 = H.gy((x0 + x1) / 2, zw) - 0.6
    local g = H.Frame((x0 + x1) / 2, y0, zw, 0)
    local hl = (x1 - x0) / 2
    H.blockWall(g, {"stone", "stoneD", "stone"}, -hl, hl, 0, 8.4, 0.9, 0.9, 0.5, 1.2)
    H.blockWall(g, {"stone", "stone", "stoneD"}, -hl, hl, 0, 8.4, -0.9, 0.9, 0.5, 1.2)
    g.box("stoneD", 0, 4, 0, hl * 2, 8, 1.2)
    g.box("timberL", 0, 8.5, 0, hl * 2, 0.3, 2.9)
    H.merlons(g, "stone", -hl, hl, 8.65, 1.25, 0.55, 0.9, 1.1)
    H.merlons(g, "stone", -hl, hl, 8.65, -1.25, 0.55, 0.9, 1.1)
  end
  seg(-62, 3.5); seg(14.5, 70)
  -- gate towers
  for _, tx in ipairs({6.5, 11.5}) do
    local y0 = H.gy(tx, zw) - 0.6
    local g = H.Frame(tx, y0, zw - 0.5, 0)
    local sn = {"stone", "stoneD", "stone"}
    H.blockWall(g, sn, -2.5, 2.5, 0, 13, 2.7, 0.8, 0.5, 1.1)
    H.blockWall(g, sn, -2.5, 2.5, 0, 13, -2.7, 0.8, 0.5, 1.1)
    local g2 = H.Frame(tx, y0, zw - 0.5, PI / 2)
    H.blockWall(g2, sn, -2.5, 2.5, 0, 13, 2.7, 0.8, 0.5, 1.1)
    H.blockWall(g2, sn, -2.5, 2.5, 0, 13, -2.7, 0.8, 0.5, 1.1)
    g.box("stoneD", 0, 13.2, 0, 6.6, 0.6, 6.6)
    for k = 0, 3 do H.merlons(g, "stone", -3.1, 3.1, 13.5, (k % 2 == 0 and 1 or -1) * 3.15, 0.6, 0.9, 1.0) end
    for r = 0, 8 do H.obj(H.B(r % 2 == 0 and "tileA" or "tileC"), H.frustum(4, 3.6 - r * 0.36, 3.6 - (r + 1) * 0.36, false, false), tx, y0 + 13.8 + r * 0.55, zw - 0.5, 1, 0.62, 1, PI / 4) end
    g.box("glowW", (tx < 9 and 1 or -1) * 0.0, 9.5, 2.85, 0.5, 1.0, 0.1)
  end
  -- gate arch: voussoir ring, dark doors, portcullis
  local y0 = H.gy(9, zw) - 0.3
  local g = H.Frame(9, y0, zw - 0.5, 0)
  for k = 0, 14 do
    local a = PI * k / 14
    local ang = a + PI / 28
    g.box("stone", cos(ang) * 2.35 * -1, 4.2 + sin(ang) * 2.35, 2.55, 0.85, 0.9, 0.9, 0, 0, ang + PI / 2)
    g.box("stoneD", cos(ang) * 2.35 * -1, 4.2 + sin(ang) * 2.35, -2.55, 0.85, 0.9, 0.9, 0, 0, ang + PI / 2)
  end
  g.box("door", 0, 2.1, 0.3, 4.4, 4.2, 0.35)
  g.box("iron", 0, 2.1, 0.55, 4.4, 0.12, 0.1)
  for k = -2, 2 do g.box("iron", k * 0.85, 2.0, 0.58, 0.1, 4.0, 0.08) end
  g.box("stoneD", 0, 6.8, 0, 10.0, 3.6, 5.3)
  -- torches by the gate
  for _, sx in ipairs({-3.2, 3.2}) do
    local tx, ty, tz = g.p(sx, 3.2, 2.9)
    H.obj(H.B("iron"), H.frustum(5, 0.06, 0.05, true, true), tx, ty - 1, tz, 1, 1.2, 1)
    H.fireSpotsGate = H.fireSpotsGate or {}
    H.fireSpotsGate[#H.fireSpotsGate + 1] = {x = tx, y = ty + 0.2, z = tz}
  end
  -- corner round towers
  H.roundTower(-60, -41, 3.6, 12, 5.5)
  H.roundTower(-26, -41, 3.0, 11, 4.5)
  H.roundTower(32, -41, 3.0, 11, 4.5)
  H.roundTower(66, -41, 3.6, 12, 5.5)
end

function H.bridge()
  local bt, bd = 0.2, 1e9
  for i = 0, 200 do
    local t = i / 200
    local x, z = H.laneFrame(H.lanes[1][1], t)
    local d = abs(z - H.riverZ(x))
    if d < bd and z < 30 and z > 0 then bd, bt = d, t end
  end
  local x, z, tx, tz = H.laneFrame(H.lanes[1][1], bt)
  H.bridgePos = {x, z}
  local yaw = atan(tx, tz) - PI / 2
  local y0 = -0.9
  local f = H.Frame(x, y0, z, yaw)
  local hum = 1.6
  local N = 14
  for i = 0, N - 1 do
    local u0, u1 = i / N, (i + 1) / N
    local x0, x1 = -8 + 16 * u0, -8 + 16 * u1
    local h0, h1 = 1.5 + hum * (1 - ((u0 * 2 - 1) ^ 2)), 1.5 + hum * (1 - ((u1 * 2 - 1) ^ 2))
    local xm, hm = (x0 + x1) / 2, (h0 + h1) / 2
    local len = sqrt((x1 - x0) ^ 2 + (h1 - h0) ^ 2)
    local ang = atan(h1 - h0, x1 - x0)
    f.box("stone", xm, y0 + hm - 0.5 + 0.9, 0, len + 0.05, 0.7, 5.0, 0, 0, ang)
    f.box("stoneD", xm, y0 + hm + 0.2 + 0.9, 2.4, len + 0.05, 0.95, 0.5, 0, 0, ang)
    f.box("stoneD", xm, y0 + hm + 0.2 + 0.9, -2.4, len + 0.05, 0.95, 0.5, 0, 0, ang)
    f.box("cobbleB", xm, y0 + hm - 0.1 + 0.9, 0, len, 0.12, 4.2, 0, 0, ang)
  end
  for k = 0, 11 do   -- arch under the deck
    local a = PI * (k + 0.5) / 12
    f.box("stone", cos(a) * 4.0, y0 + 0.5 + sin(a) * 2.8 + 0.4, 0, 0.8, 0.8, 4.9, 0, 0, a + PI / 2)
  end
  f.box("stone", -6.5, y0 + 0.5, 0, 2.5, 3.2, 5.0)
  f.box("stone", 6.5, y0 + 0.5, 0, 2.5, 3.2, 5.0)
  -- lanterns on the parapet posts
  for _, sd in ipairs({1, -1}) do
    local wx, wy, wz = f.p(-5, y0 + 3.9, sd * 2.4)
    H.obj(H.B("iron"), H.frustum(5, 0.08, 0.06, true, true), wx, wy - 1, wz, 1, 1.1, 1)
    H.obj(H.B("glowW"), H.box, wx, wy + 0.25, wz, 0.3, 0.38, 0.3)
  end
end

function H.well(x, z)
  local y0 = H.gy(x, z)
  local m = H.B("stone")
  for k = 0, 13 do
    local a = k / 14 * 2 * PI
    H.obj(m, H.box, x + cos(a) * 1.15, y0 + 0.5, z + sin(a) * 1.15, 0.5, 1.0, 0.8, -a)
    H.obj(m, H.box, x + cos(a + 0.22) * 1.15, y0 + 1.15, z + sin(a + 0.22) * 1.15, 0.5, 0.5, 0.8, -a - 0.22)
  end
  H.obj(H.B("water"), H.frustum(14, 0.9, 0.9, true, false), x, y0 + 0.6, z, 1, 0.05, 1)
  for _, s in ipairs({-1, 1}) do H.obj(H.B("timber"), H.box, x + s * 1.3, y0 + 1.75, z, 0.16, 2.5, 0.16) end
  H.obj(H.B("timber"), H.frustum(6, 0.07, 0.07, true, true), x, y0 + 2.7, z, 1, 1, 1, 0, 0, PI / 2)
  for _, s in ipairs({-1, 1}) do
    H.obj(H.B("tileB"), H.box, x, y0 + 3.2 + 0.0, z + s * 0.7, 3.2, 0.1, 1.6, 0, s * 0.55)
  end
  H.obj(H.B("barrel"), H.frustum(8, 0.2, 0.17, true, true), x, y0 + 1.4, z, 1, 0.4, 1)
end

function H.cart(x, z, yaw)
  local f = H.Frame(x, H.gy(x, z), z, yaw)
  f.box("timberL", 0, 1.0, 0, 3.0, 0.15, 1.5)
  for _, s in ipairs({-1, 1}) do f.box("timber", 0, 1.35, s * 0.72, 3.0, 0.55, 0.1); f.box("timber", s * 1.45, 1.35, 0, 0.1, 0.55, 1.5) end
  f.box("timber", -2.2, 0.9, 0, 1.8, 0.1, 0.1, 0, 0, 0.1)
  for _, s in ipairs({-1, 1}) do
    local wx = f.p(0.2, 0.6, s * 0.9)
    for sp = 0, 7 do f.box("timber", 0.2, 0.62, s * 0.9, 0.08, 1.05, 0.08, 0, 0, sp * PI / 8) end
    f.put("timberL", H.frustum(14, 0.58, 0.58, false, false), 0.2, 0.62, s * 0.9 - 0.06, 1, 0.12, 1, 0, PI / 2)
    f.put("iron", H.frustum(6, 0.13, 0.13, true, true), 0.2, 0.62, s * 0.9 - 0.1, 1, 0.2, 1, 0, PI / 2)
  end
  for k = 1, 5 do f.put("hay", H.sphere(8, 5), H.rr(-1.1, 1.1), 1.7, H.rr(-0.4, 0.4), 0.6, 0.45, 0.55) end
end

function H.stall(x, z, yaw, cloth)
  local f = H.Frame(x, H.gy(x, z), z, yaw)
  for _, sx in ipairs({-1.4, 1.4}) do for _, sz in ipairs({-0.9, 0.9}) do f.box("timber", sx, 1.3, sz, 0.12, 2.6, 0.12) end end
  f.box("timberL", 0, 0.95, 0.5, 2.8, 0.12, 0.8)
  f.box(cloth, 0, 2.7, 0, 3.2, 0.06, 2.4, 0, 0.18)
  f.box("timber", 0, 0.5, 0.5, 2.6, 0.9, 0.7)
  for k = 1, 6 do f.put("barrelA", H.sphere(6, 4), -1.0 + k * 0.33, 1.1, 0.5, 0.11, 0.1, 0.11) end
end

-- trees: trunk and branches as tubes, foliage as noisy blobs
local blobs = {}
for k = 1, 4 do
  local ox, oy, oz = H.rr(0, 99), H.rr(0, 99), H.rr(0, 99)
  blobs[k] = H.sphere(11, 6, function(dx, dy, dz) return 0.78 + 0.5 * H.vnoise(dx * 2 + ox, dy * 2 + oy, dz * 2 + oz) end)
end
function H.tree(x, z, h, kind)
  local y0 = H.gy(x, z) - 0.2
  local tb, lm = H.B("bark"), H.B(kind == "pine" and "pine" or (H.rand() < 0.3 and "leavesB" or "leaves"))
  if kind == "pine" then
    for k = 0, 4 do
      local t = k / 5
      H.obj(lm, H.frustum(9, 1.0, 0.0, false, true), x, y0 + h * (0.18 + t * 0.62), z, h * 0.3 * (1 - t * 0.8), h * 0.3, h * 0.3 * (1 - t * 0.8), H.rr(0, 3))
    end
    H.obj(tb, H.frustum(6, 0.5, 0.3, true, true), x, y0, z, h * 0.04, h * 0.3, h * 0.04)
    return
  end
  local lean = H.rr(-0.5, 0.5)
  local pts = {}
  for k = 0, 5 do local t = k / 5; pts[#pts + 1] = {x + lean * t * t * h * 0.2, y0 + t * h * 0.55, z + H.rr(-0.04, 0.04) * h * t, h * 0.05 * (1.15 - t * 0.7)} end
  H.tube(tb, pts, 7, false)
  local top = pts[#pts]
  local nb = floor(H.rr(4, 7))
  for b = 1, nb do
    local a = b / nb * 2 * PI + H.rr(-0.4, 0.4)
    local len = h * H.rr(0.28, 0.45)
    local sy = y0 + h * H.rr(0.4, 0.62)
    local ex, ey, ez = top[1] + cos(a) * len, sy + len * H.rr(0.5, 0.95), top[3] + sin(a) * len
    local bp = {{top[1], sy, top[3], h * 0.022}, {(top[1] + ex) / 2, (sy + ey) / 2 + 0.2, (top[3] + ez) / 2, h * 0.014}, {ex, ey, ez, h * 0.006}}
    H.tube(tb, bp, 5, false)
    for q = 1, 3 do
      local r = h * H.rr(0.16, 0.26)
      H.obj(lm, blobs[1 + floor(H.rand() * 4)], ex + H.rr(-0.4, 0.4) * r, ey + H.rr(-0.1, 0.5) * r, ez + H.rr(-0.4, 0.4) * r, r, r * 0.8, r, H.rr(0, 6))
    end
  end
  local r = h * 0.3
  H.obj(lm, blobs[1 + floor(H.rand() * 4)], top[1], top[2] + r * 0.4, top[3], r, r * 0.8, r, H.rr(0, 6))
end

-- Dragon showcase, part 5: the dragon. Scales, spines, teeth, horns and wing bones are real geometry.
-- Dragon-local axes: +X forward, +Y up, +Z the near (camera) side. D.p() maps them into the world.
-- Everything made while skin(true) is on (see dragon_main.lua) is bound to the skeleton at the end of this part.

local D = {S = 0.72, ox = -9.0, oy = 21.0, oz = -6.0}
function D.p(x, y, z) return D.ox + x * D.S, D.oy + y * D.S, D.oz + z * D.S end
function D.tp(x, y, z, r) local a, b, c = D.p(x, y, z); return {a, b, c, r * D.S} end
function D.v(m, x, y, z) return m:vert(D.p(x, y, z)) end                 -- vertex from dragon-local coordinates
D.bones = {}                                                              -- name -> {head, tail, parent}
D.boneList = {}
function D.bone(name, parent, hx, hy, hz, tx, ty, tz)
  D.bones[name] = {hx, hy, hz, tx, ty, tz}
  D.boneList[#D.boneList + 1] = {name, parent, hx, hy, hz, tx, ty, tz}
end

-- ---------------------------------------------------------------- scale plates
-- unit shield: x runs towards the tip (the tail), y out of the skin, z across
local PLATE = {v = {0,.05,-.5, 0,.05,.5, .5,.02,.6, .5,.02,-.6, 1,0,0, 0,.22,0, .45,.32,0, .9,.07,0},
               f = {{0,3,6,5}, {3,4,7,6}, {1,5,6,2}, {2,6,7,4}}}
local SPINE = {v = {-.5,0,-.5, .5,0,-.5, .5,0,.5, -.5,0,.5, 0,1,0}, f = {{0,1,4}, {1,2,4}, {2,3,4}, {3,0,4}}}
local CLAW = H.frustum(6, 0.5, 0.0, false, true)
local FANG = H.frustum(6, 0.5, 0.0, false, true)

-- Evaluate a spline of control points {x,y,z,ry,rz} into n stations with a frame each.
function D.stations(ctrl, n, ref)
  local sp = H.spline(ctrl)
  local st = {}
  for i = 0, n do
    local c = sp(i / n)
    st[#st + 1] = {x = c[1], y = c[2], z = c[3], ry = c[4], rz = c[5] or c[4], t = i / n}
  end
  local ax, ay, az = ref and ref[1] or 0, ref and ref[2] or 1, ref and ref[3] or 0
  local s = 0
  for i, a in ipairs(st) do
    local p, q = st[max(1, i - 1)], st[min(#st, i + 1)]
    local tx, ty, tz = H.norm(q.x - p.x, q.y - p.y, q.z - p.z)
    a.tx, a.ty, a.tz = tx, ty, tz
    local rx, ry_, rz_ = ax, ay, az
    if abs(tx * ax + ty * ay + tz * az) > 0.96 then rx, ry_, rz_ = 1, 0, 0 end
    a.nx, a.ny, a.nz = H.norm(H.cross(rx, ry_, rz_, tx, ty, tz))
    a.ux, a.uy, a.uz = H.cross(tx, ty, tz, a.nx, a.ny, a.nz)
    if i > 1 then s = s + sqrt((a.x - st[i - 1].x) ^ 2 + (a.y - st[i - 1].y) ^ 2 + (a.z - st[i - 1].z) ^ 2) end
    a.s = s
  end
  return st, s
end
-- point on a station's cross-section at angle a (0 = side, pi/2 = up)
local function ringPoint(st, a, off)
  local ca, sa = cos(a), sin(a)
  local ry = st.ry * (sa < 0 and 0.84 or 1)         -- flatter belly
  local o = off or 0
  local x = st.x + st.nx * ca * (st.rz + o) + st.ux * sa * (ry + o)
  local y = st.y + st.ny * ca * (st.rz + o) + st.uy * sa * (ry + o)
  local z = st.z + st.nz * ca * (st.rz + o) + st.uz * sa * (ry + o)
  local gx, gy, gz = st.nx * ca / st.rz + st.ux * sa / ry, st.ny * ca / st.rz + st.uy * sa / ry, st.nz * ca / st.rz + st.uz * sa / ry
  gx, gy, gz = H.norm(gx, gy, gz)
  return x, y, z, gx, gy, gz
end

-- smooth skin tube over the stations; faces under the belly go to the belly mesh
function D.skinTube(st, sides, skinName, bellyName, capStart, capEnd)
  local ms, mb = H.B(skinName), H.B(bellyName or skinName)
  local ids = {[ms] = {}, [mb] = {}}
  local function V(m, i, j)
    local k = i * sides + j
    local t = ids[m]
    local v = t[k]
    if not v then local x, y, z = ringPoint(st[i], 2 * PI * j / sides); v = D.v(m, x, y, z); t[k] = v end
    return v
  end
  for i = 1, #st - 1 do
    for j = 0, sides - 1 do
      local j2 = (j + 1) % sides
      local am = 2 * PI * (j + 0.5) / sides
      local m = (sin(am) < -0.5) and mb or ms
      m:face(V(m, i, j), V(m, i + 1, j), V(m, i + 1, j2), V(m, i, j2))
    end
  end
  local function cap(i, flip)
    local t = {}
    for j = 0, sides - 1 do t[#t + 1] = V(ms, i, flip and (sides - 1 - j) or j) end
    ms:face(table.unpack(t))
  end
  if capStart then cap(1, true) end
  if capEnd then cap(#st, false) end
end

-- cover the stations with overlapping plates, spines and belly bands
-- opt: size(t) -> plate length in local units, spine(t) -> spine height or nil, bellyBand = true
function D.scales(st, total, opt)
  local mats = opt.mats or {"scaleA", "scaleA", "scaleB", "scaleC", "scaleA", "scaleB"}
  local bronze = opt.bronze or "scaleBronze"
  local pm = {}
  for k, n in ipairs(mats) do pm[k] = H.B(n) end
  local bm, sm, bandm = H.B(bronze), H.B("spineM"), H.B("bellyPlate")
  local s, row, k = 0, 0, 1
  local lastBelly
  while s < total do
    while k < #st and st[k + 1].s < s do k = k + 1 end
    local a, b = st[k], st[min(#st, k + 1)]
    local u = (b.s - a.s) > 1e-6 and (s - a.s) / (b.s - a.s) or 0
    local cur = {}
    for _, key in ipairs({"x", "y", "z", "tx", "ty", "tz", "nx", "ny", "nz", "ux", "uy", "uz", "ry", "rz", "t"}) do cur[key] = a[key] + (b[key] - a[key]) * u end
    cur.tx, cur.ty, cur.tz = H.norm(cur.tx, cur.ty, cur.tz)
    local size = opt.size(cur.t)
    local circ = 2 * PI * sqrt((cur.ry ^ 2 + cur.rz ^ 2) / 2)
    local count = max(6, floor(circ / (size * 0.78)))
    local ofs = (row % 2) * 0.5
    for j = 0, count - 1 do
      local ang = 2 * PI * (j + ofs) / count + H.rr(-0.05, 0.05)
      local sa = sin(ang)
      if sa > -0.55 or not opt.bellyBand then
        local px, py, pz, gx, gy, gz = ringPoint(cur, ang)
        -- plate frame: tip towards the tail (-tangent), lifted at the tip
        local tipx, tipy, tipz = -cur.tx, -cur.ty, -cur.tz
        local d = tipx * gx + tipy * gy + tipz * gz
        tipx, tipy, tipz = H.norm(tipx - gx * d, tipy - gy * d, tipz - gz * d)
        local lx, ly, lz = H.cross(gx, gy, gz, tipx, tipy, tipz)
        local lift = 0.30 + H.rr(-0.08, 0.08)
        local cl, sl = cos(lift), sin(lift)
        local L = size * 1.45 * H.rr(0.9, 1.1)
        local Wd = size * H.rr(0.9, 1.1)
        local T = size * 0.55
        local r = H.rand()
        local m = (r < 0.09) and bm or pm[1 + floor(H.rand() * #pm)]
        H.put(m, PLATE, D.ox + px * D.S, D.oy + py * D.S, D.oz + pz * D.S,
              (tipx * cl + gx * sl) * L * D.S, (tipy * cl + gy * sl) * L * D.S, (tipz * cl + gz * sl) * L * D.S,
              (gx * cl - tipx * sl) * T * D.S, (gy * cl - tipy * sl) * T * D.S, (gz * cl - tipz * sl) * T * D.S,
              lx * Wd * D.S, ly * Wd * D.S, lz * Wd * D.S)
      end
    end
    -- dorsal spine
    local sh = opt.spine and opt.spine(cur.t)
    if sh and sh > 0 and row % (opt.spineEvery or 1) == 0 then
      local px, py, pz, gx, gy, gz = ringPoint(cur, PI / 2, size * 0.1)
      local tipx, tipy, tipz = -cur.tx, -cur.ty, -cur.tz
      local d = tipx * gx + tipy * gy + tipz * gz
      tipx, tipy, tipz = H.norm(tipx - gx * d, tipy - gy * d, tipz - gz * d)
      local lean = 0.45
      local ux, uy, uz = H.norm(gx + tipx * lean, gy + tipy * lean, gz + tipz * lean)
      local lx, ly, lz = H.cross(ux, uy, uz, tipx, tipy, tipz)
      local wd = size * 0.9 * D.S
      H.put(sm, SPINE, D.ox + px * D.S, D.oy + py * D.S, D.oz + pz * D.S, lx * wd, ly * wd, lz * wd, ux * sh * D.S, uy * sh * D.S, uz * sh * D.S, tipx * wd * 1.4, tipy * wd * 1.4, tipz * wd * 1.4)
    end
    -- belly plates: raised ribs across the underside
    if opt.bellyBand then
      local mkv = function(ang, off) local x, y, z = ringPoint(cur, ang, off); return D.v(bandm, x, y, z) end
      local nb = 7
      local a0, a1 = PI + 0.5, 2 * PI - 0.5
      local rowA, rowB = {}, {}
      for q = 0, nb do
        local ang = a0 + (a1 - a0) * q / nb
        rowA[q] = mkv(ang, size * 0.12)
      end
      local nxt = {}
      for key, val in pairs(cur) do nxt[key] = val end
      -- the band spans a short step along the body
      for q = 0, nb do
        local ang = a0 + (a1 - a0) * q / nb
        local x, y, z = ringPoint(cur, ang, size * 0.02)
        rowB[q] = bandm:vert(D.ox + (x - cur.tx * size * 0.6) * D.S, D.oy + (y - cur.ty * size * 0.6) * D.S, D.oz + (z - cur.tz * size * 0.6) * D.S)
      end
      for q = 0, nb - 1 do bandm:face(rowA[q], rowA[q + 1], rowB[q + 1], rowB[q]) end
    end
    local step = size * (opt.step or 0.62)
    s = s + step
    row = row + 1
  end
end

-- ---------------------------------------------------------------- torso, neck and tail: one long sweep
D.spineCtrl = {
  {-31, 9.8, 5.4, 0.04, 0.04}, {-28, 7.6, 6.0, 0.14, 0.14}, {-24, 4.8, 5.0, 0.36, 0.38}, {-20, 2.7, 2.9, 0.7, 0.75},
  {-16, 1.2, 1.2, 1.15, 1.2}, {-12, 0.3, 0.2, 1.8, 1.75}, {-8, 0.0, 0.0, 2.4, 2.1}, {-4, 0.3, 0.0, 2.75, 2.3},
  {0, 1.1, 0.0, 2.8, 2.3}, {3.4, 2.6, 0.0, 1.9, 1.6}, {5.9, 4.7, 0.0, 1.3, 1.15}, {8.2, 6.8, 0.0, 1.05, 0.92},
  {10.8, 7.9, 0.0, 0.9, 0.8}, {13.4, 7.4, 0.0, 0.82, 0.74}, {15.3, 6.0, 0.0, 0.85, 0.78},
}
function D.buildBody()
  local st, total = D.stations(D.spineCtrl, 260)
  D.spineStations = st
  D.skinTube(st, 26, "dskin", "dbelly", true, false)
  D.scales(st, total, {
    size = function(t) return 0.40 - 0.16 * H.smoothstep(0.55, 1.0, t) - 0.28 * H.smoothstep(0.5, 0.0, t) end,
    spine = function(t)
      if t < 0.05 then return 0.12 elseif t < 0.58 then return 0.2 + 0.9 * sin(PI * H.smoothstep(0.05, 0.5, t)) * 0.9 end
      return 0.28 + 0.25 * (1 - H.smoothstep(0.58, 0.95, t))
    end,
    bellyBand = true, spineEvery = 2, step = 0.6,
  })
  return st
end

-- ---------------------------------------------------------------- head
-- head frame: origin at the skull base, x along the snout; mapped into dragon-local axes
D.head = {px = 15.3, py = 6.0, ang = -0.66}
D.HS = 1.4                                      -- the head is built at this multiple of the sketch below
function D.hp(x, y, z)
  local c, s, k = cos(D.head.ang), sin(D.head.ang), D.HS
  return D.head.px + k * (c * x - s * y), D.head.py + k * (s * x + c * y), z * k
end
function D.buildHead(jawOpen)
  local hc = {}
  local prof = {   -- x, top, bottom, half width
    {-0.4, 0.72, -0.5, 0.74}, {0.0, 0.78, -0.4, 0.84}, {0.5, 0.72, -0.30, 0.92}, {1.1, 0.62, -0.26, 0.84}, {1.8, 0.48, -0.2, 0.66},
    {2.6, 0.38, -0.16, 0.50}, {3.4, 0.30, -0.14, 0.38}, {4.1, 0.26, -0.12, 0.34}, {4.5, 0.20, -0.10, 0.28}, {4.62, 0.12, -0.06, 0.16}}
  for _, p in ipairs(prof) do
    local cy, ry = (p[2] + p[3]) / 2, (p[2] - p[3]) / 2
    local x, y, z = D.hp(p[1], cy, 0)
    hc[#hc + 1] = {x, y, z, ry * D.HS, p[4] * D.HS}
  end
  local st, total = D.stations(hc, 40)
  D.skinTube(st, 20, "dskin", "dskin", true, true)
  D.scales(st, total, {size = function(t) return 0.2 - 0.06 * t end, step = 0.7, spine = function(t) return t < 0.5 and 0.0 or nil end})
  -- lower jaw swings open by jawOpen radians about the hinge
  local hx, hy = 0.15, -0.38
  local function jp(dx, dy)
    local c, s = cos(jawOpen), sin(jawOpen)
    return D.hp(hx + dx * c + dy * s, hy - dx * s + dy * c, 0)
  end
  local jc = {}
  local jprof = {{0, -0.05, 0.56}, {0.8, -0.1, 0.66}, {1.6, -0.08, 0.55}, {2.4, -0.06, 0.46}, {3.2, -0.04, 0.38}, {3.9, -0.02, 0.28}, {4.2, 0.0, 0.18}}
  for _, p in ipairs(jprof) do
    local x, y, z = jp(p[1], p[2])
    jc[#jc + 1] = {x, y, z, (0.22 - 0.08 * (p[1] / 4.2)) * D.HS, p[3] * 0.8 * D.HS}
  end
  local jst, jtotal = D.stations(jc, 28)
  D.skinTube(jst, 14, "dskin", "dbelly", true, true)
  D.scales(jst, jtotal, {size = function(t) return 0.17 end, step = 0.75})
  D.jaw = jp
  -- teeth, upper and lower, with a pair of long fangs
  local tm = H.B("tooth")
  for side = -1, 1, 2 do
    for k = 0, 8 do
      local ux = 0.9 + k * 0.38
      local half = (prof[min(#prof, 3 + floor(k * 0.7))][4]) * 0.82
      local w = 0.34 - 0.012 * k
      local len = (k == 5) and 0.8 or (0.28 + 0.08 * sin(k * 1.7))
      local x0, y0, z0 = D.hp(ux, -0.2, side * (half - 0.05 * k))
      local x1, y1, z1 = D.hp(ux + 0.04, -0.2 - len, side * (half - 0.05 * k - 0.03))
      H.put(tm, FANG, D.ox + x0 * D.S, D.oy + y0 * D.S, D.oz + z0 * D.S, w * 0.3 * D.S * D.HS, 0, 0, (x1 - x0) * D.S, (y1 - y0) * D.S, (z1 - z0) * D.S, 0, 0, w * 0.3 * D.S * D.HS)
    end
    for k = 0, 8 do
      local ux = 0.9 + k * 0.4
      local x0, y0, z0 = jp(ux, 0.1)
      local x1, y1, z1 = jp(ux + 0.1, 0.1 + 0.3 + 0.1 * sin(k * 2.1))
      local zz = side * (0.62 - 0.05 * k)
      H.put(tm, FANG, D.ox + x0 * D.S, D.oy + y0 * D.S, D.oz + (zz) * D.S, 0.1 * D.S * D.HS, 0, 0, (x1 - x0) * D.S, (y1 - y0) * D.S, 0, 0, 0, 0.1 * D.S * D.HS)
    end
  end
  -- glowing throat, tongue
  local gm = H.B("throat")
  local gx, gy, gz = D.hp(0.9, -0.2, 0)
  H.obj(gm, H.sphere(12, 8), D.ox + gx * D.S, D.oy + gy * D.S, D.oz + gz * D.S, 0.5 * D.S * D.HS, 0.34 * D.S * D.HS, 0.5 * D.S * D.HS, D.head.ang)
  local palate = H.B("palate")
  for q = 1, 3 do
    local x0, y0, z0 = D.hp(1.2 + q * 0.7, -0.14, 0)
    H.obj(palate, H.sphere(8, 5), D.ox + x0 * D.S, D.oy + y0 * D.S, D.oz + z0 * D.S, 0.55 * D.S * D.HS, 0.06 * D.S * D.HS, 0.36 * D.S * D.HS, D.head.ang)
  end
  local tg = {}
  for q = 0, 6 do
    local x, y, z = jp(0.5 + q * 0.5, 0.13 + 0.03 * sin(q))
    tg[#tg + 1] = {D.ox + x * D.S, D.oy + y * D.S, D.oz + z * D.S, (0.15 - 0.018 * q) * D.S * D.HS}
  end
  H.tube(H.B("tongue"), tg, 6, true)
  -- eyes with slit pupils
  for side = -1, 1, 2 do
    local ex, ey, ez = D.hp(1.55, 0.33, side * 0.66)
    H.obj(H.B("eye"), H.sphere(12, 8), D.ox + ex * D.S, D.oy + ey * D.S, D.oz + ez * D.S, 0.2 * D.S * D.HS, 0.17 * D.S * D.HS, 0.2 * D.S * D.HS, D.head.ang)
    local sx, sy, sz = D.hp(1.62, 0.34, side * 0.82)
    H.obj(H.B("pupil"), H.sphere(8, 6), D.ox + sx * D.S, D.oy + sy * D.S, D.oz + sz * D.S, 0.026 * D.S * D.HS, 0.145 * D.S * D.HS, 0.05 * D.S * D.HS, D.head.ang)
    -- brow ridge: a tapered tube over the eye, and a spike behind it
    local b0x, b0y, b0z = D.hp(1.0, 0.50, side * 0.58)
    local b1x, b1y, b1z = D.hp(1.7, 0.56, side * 0.78)
    local b2x, b2y, b2z = D.hp(2.5, 0.38, side * 0.58)
    H.tube(H.B("horn"), {D.tp(b0x, b0y, b0z, 0.10 * D.HS), D.tp(b1x, b1y, b1z, 0.13 * D.HS), D.tp(b2x, b2y, b2z, 0.04 * D.HS)}, 6, false)
    -- nostrils
    local nx, ny, nz = D.hp(4.38, 0.18, side * 0.15)
    H.obj(H.B("pupil"), H.sphere(8, 6), D.ox + nx * D.S, D.oy + ny * D.S, D.oz + nz * D.S, 0.07 * D.S * D.HS, 0.05 * D.S * D.HS, 0.06 * D.S * D.HS, D.head.ang)
  end
  -- horns: two long swept horns, two shorter, cheek and chin spikes
  local function horn(x, y, z, dirs, len, r0, mat)
    local pts, px, py, pz = {}, x, y, z
    for q = 0, 7 do
      local t = q / 7
      local rr_ = r0 * D.HS * (1 - t) ^ 0.9 + 0.004
      pts[#pts + 1] = {D.ox + px * D.S, D.oy + py * D.S, D.oz + pz * D.S, rr_ * D.S}
      local stp = len * D.HS / 7
      px, py, pz = px + (dirs[1] + dirs[4] * t) * stp, py + (dirs[2] + dirs[5] * t) * stp, pz + (dirs[3] + dirs[6] * t) * stp
    end
    H.tube(H.B(mat or "horn"), pts, 7, false)
  end
  for side = -1, 1, 2 do
    local x, y, z = D.hp(0.1, 0.62, side * 0.42)
    local c, s_ = cos(D.head.ang), sin(D.head.ang)
    -- directions are in dragon-local axes: back, up and out, then curving up
    horn(x, y, z, {-0.85, 0.55, side * 0.28, -0.1, 0.55, 0.0}, 3.3, 0.2)
    local x2, y2, z2 = D.hp(0.3, 0.5, side * 0.72)
    horn(x2, y2, z2, {-0.8, 0.3, side * 0.5, 0.0, 0.3, side * 0.2}, 1.8, 0.14)
    local x3, y3, z3 = D.hp(0.1, -0.1, side * 0.9)
    horn(x3, y3, z3, {-0.7, -0.1, side * 0.7, 0.0, 0.0, 0.1}, 1.2, 0.12)
    local x4, y4, z4 = jp(0.4, -0.15)
    horn(x4, y4, side * 0.56, {-0.6, -0.5, side * 0.6, 0, 0, 0}, 0.9, 0.1)
    for q = 1, 3 do
      local x5, y5, z5 = D.hp(0.4 + q * 0.5, 0.58 - q * 0.06, side * (0.45 - q * 0.03))
      horn(x5, y5, z5, {-0.2, 1.0, side * 0.1, -0.3, 0, 0}, 0.5 - q * 0.05, 0.09)
    end
  end
end

-- ---------------------------------------------------------------- limbs
-- a muscular limb: control points with radii, scaled in plates
function D.limb(pts, sidesN, scaleSize)
  local st, total = D.stations(pts, 34, {1, 0, 0})
  D.skinTube(st, sidesN or 12, "dskin", "dbelly", true, true)
  D.scales(st, total, {size = function(t) return (scaleSize or 0.2) * 1.5 end, step = 0.7})
  return st
end
function D.claw(x, y, z, dx, dy, dz, len, w)
  local m = H.B("claw")
  local pts = {}
  local cx, cy, cz = x, y, z
  local nx, ny, nz = H.norm(dx, dy, dz)
  for q = 0, 4 do
    local t = q / 4
    pts[#pts + 1] = {D.ox + cx * D.S, D.oy + cy * D.S, D.oz + cz * D.S, w * (1 - t) ^ 0.8 * D.S + 0.004}
    cx, cy, cz = cx + nx * len / 4, cy + ny * len / 4, cz + nz * len / 4
    ny = ny - 0.2 * t                                              -- hooked
    nx, ny, nz = H.norm(nx, ny, nz)
  end
  H.tube(m, pts, 5, false)
end
function D.buildLegs()
  for side = -1, 1, 2 do
    -- hind leg: thigh, shin, ankle, foot with three toes
    local zz = side
    D.limb({{-11.0, 0.8, zz * 2.0, 2.1, 1.8}, {-12.0, -1.2, zz * 2.8, 1.8, 1.55}, {-12.4, -3.0, zz * 3.0, 1.05, 0.98},
            {-11.6, -4.6, zz * 3.0, 0.62, 0.62}, {-10.2, -6.2, zz * 3.0, 0.56, 0.56}, {-9.4, -6.9, zz * 3.0, 0.52, 0.52}}, 12, 0.22)
    for q = -1, 1 do
      local tx = -8.2
      local pts = {{-9.4, -6.9, zz * 3.0, 0.4, 0.4}, {-8.6, -7.2, zz * (3.0 + q * 0.55), 0.32, 0.32}, {tx, -7.3, zz * (3.0 + q * 0.85), 0.24, 0.24}}
      D.limb(pts, 8, 0.12)
      D.claw(tx + 0.1, -7.3, zz * (3.0 + q * 0.85), 1.0, -0.4, q * zz * 0.2, 1.1, 0.2)
    end
    -- fore leg tucked under the chest, hand forward
    D.limb({{1.2, -0.4, zz * 2.0, 1.3, 1.1}, {2.4, -2.3, zz * 2.4, 1.0, 0.85}, {3.9, -3.3, zz * 2.4, 0.6, 0.56}, {5.2, -3.6, zz * 2.4, 0.46, 0.46}}, 10, 0.17)
    for q = -1, 1 do
      D.limb({{5.2, -3.6, zz * 2.4, 0.32, 0.32}, {5.9, -3.85, zz * (2.4 + q * 0.5), 0.24, 0.24}, {6.4, -4.0, zz * (2.4 + q * 0.7), 0.18, 0.18}}, 7, 0.1)
      D.claw(6.4, -4.0, zz * (2.4 + q * 0.7), 1.0, -0.4, q * zz * 0.2, 0.9, 0.17)
    end
  end
end

-- ---------------------------------------------------------------- wings: bone-and-membrane
function D.wing(side, pose)
  local z = side
  local S = {0.6, 3.0, z * 1.6}
  local E, Wr, T = pose.E, pose.W, {-10.4, 1.4, z * 1.4}
  local tips = pose.tips
  -- bones as tapered tubes; fingers bow outwards a little
  local function bonePts(a, b, r0, r1, bow, n)
    local pts = {}
    local mx, my, mz = (a[1] + b[1]) / 2 + (bow[1] or 0), (a[2] + b[2]) / 2 + (bow[2] or 0), (a[3] + b[3]) / 2 + (bow[3] or 0)
    local sp = H.spline({a, {mx, my, mz}, b})
    for i = 0, n do
      local c = sp(i / n)
      pts[#pts + 1] = {D.ox + c[1] * D.S, D.oy + c[2] * D.S, D.oz + c[3] * D.S, (r0 + (r1 - r0) * (i / n)) * D.S}
    end
    return pts
  end
  local bm = H.B("wingbone")
  H.tube(bm, bonePts(S, E, 0.7, 0.52, {0, 0.4, 0}, 8), 10, true)
  H.tube(bm, bonePts(E, Wr, 0.52, 0.34, {-0.3, 0.2, z * 0.4}, 8), 9, true)
  for _, j in ipairs({E, Wr}) do H.obj(bm, H.sphere(10, 6), D.ox + j[1] * D.S, D.oy + j[2] * D.S, D.oz + j[3] * D.S, 0.58 * D.S, 0.58 * D.S, 0.58 * D.S) end
  local fingers = {}
  for i, tp in ipairs(tips) do
    local bow = {0, 0.5 + 0.1 * i, z * 0.5}
    local len = sqrt((tp[1] - Wr[1]) ^ 2 + (tp[2] - Wr[2]) ^ 2 + (tp[3] - Wr[3]) ^ 2)
    local sp = H.spline({Wr, {(Wr[1] + tp[1]) / 2 + bow[1], (Wr[2] + tp[2]) / 2 + bow[2], (Wr[3] + tp[3]) / 2 + bow[3]}, tp})
    fingers[i] = sp
    local pts = {}
    for q = 0, 12 do local c = sp(q / 12); pts[#pts + 1] = {D.ox + c[1] * D.S, D.oy + c[2] * D.S, D.oz + c[3] * D.S, (0.3 - 0.24 * (q / 12)) * D.S + 0.014} end
    H.tube(bm, pts, 6, true)
    D.claw(tp[1], tp[2], tp[3], (tp[1] - Wr[1]) * 0.2, (tp[2] - Wr[2]) * 0.2, (tp[3] - Wr[3]) * 0.2, 0.5, 0.07)
  end
  -- thumb claw at the wrist
  D.claw(Wr[1], Wr[2], Wr[3], 1.0, 0.3, z * 0.2, 1.2, 0.2)
  -- membrane panels between neighbouring bones; the last runs down to the flank
  local mm, mmD = H.B("membrane"), H.B("membraneD")
  local vm = H.B("wingbone")
  local function panel(f0, f1, scallop, nu, nv, sag, dk)
    dk = dk or 0.18
    local ids = {}
    for j = 0, nv do
      ids[j] = {}
      for i = 0, nu do
        local u, v = i / nu, j / nv
        local vv = v * (1 - scallop * sin(PI * u) ^ 0.9)             -- the trailing edge sweeps in between the fingers
        local a, b = f0(vv), f1(vv)
        local x, y, zc = a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u
        local wr = 0.18 * sin(u * PI * 3 + j * 0.4) * (0.2 + vv) + 0.1 * H.vnoise(x * 0.5, y * 0.5, zc * 0.5)
        y = y - sag * sin(PI * u) * (0.3 + vv * 0.7) + wr * 0.5
        ids[j][i] = {D.v(mm, x, y, zc), D.v(mmD, x, y, zc)}
      end
    end
    for j = 0, nv - 1 do for i = 0, nu - 1 do
      local dark = (j + 0.5) / nv < dk
      local m, k = dark and mmD or mm, dark and 2 or 1
      m:face(ids[j][i][k], ids[j][i + 1][k], ids[j + 1][i + 1][k], ids[j + 1][i][k])
    end end
    -- a couple of thin veins running along the panel
    for _, u in ipairs({0.33, 0.66}) do
      local pts = {}
      for q = 0, 8 do
        local vv = q / 8 * (1 - scallop * sin(PI * u) ^ 0.9)
        local a, b = f0(vv), f1(vv)
        pts[#pts + 1] = {D.ox + (a[1] + (b[1] - a[1]) * u) * D.S, D.oy + (a[2] + (b[2] - a[2]) * u - sag * sin(PI * u) * (0.3 + vv * 0.7)) * D.S + 0.02, D.oz + (a[3] + (b[3] - a[3]) * u) * D.S, (0.06 - 0.03 * q / 8) * D.S}
      end
      H.tube(vm, pts, 4, false)
    end
  end
  for i = 1, #tips - 1 do panel(fingers[i], fingers[i + 1], 0.30, 14, 12, 0.5) end
  local lastBone = function(v) return {Wr[1] + (T[1] - Wr[1]) * v, Wr[2] + (T[2] - Wr[2]) * v, Wr[3] + (T[3] - Wr[3]) * v} end
  panel(fingers[#tips], lastBone, 0.22, 16, 14, 0.9)
  -- forward membrane between the arm and the body
  local armLine = function(v)                                      -- wrist -> elbow -> shoulder
    local a = H.spline({Wr, E, S})(v)
    return a
  end
  panel(armLine, lastBone, 0.0, 14, 14, 0.4, 0.6)
end

-- Dragon showcase, part 6: fire, smoke and embers.
-- Leorix has no volumetrics and no particle system, so the fire is modelled geometry: layered emissive flame
-- tongues (tapered, bent, noisy) around a glowing core, a few emissive area lights hidden in the heat so the fire
-- really lights the dragon and the roofs, smoke as translucent dark blobs, and embers as tiny emissive instances.

local F = {}

-- smoke: dark, translucent, noisy blobs that grow and lean as they rise
local smokeBlobs = {}
for k = 1, 3 do
  local ox, oy, oz = H.rr(0, 50), H.rr(0, 50), H.rr(0, 50)
  smokeBlobs[k] = H.sphere(18, 10, function(dx, dy, dz) return 0.7 + 0.6 * H.vnoise(dx * 1.6 + ox, dy * 1.6 + oy, dz * 1.6 + oz) end)
end
-- one flame tongue: a three-sided tapered blade that leans along (wx,wy,wz) towards its tip
function F.tongue(m, x, y, z, dx, dy, dz, len, w, wx, wy, wz, twist)
  dx, dy, dz = H.norm(dx, dy, dz)
  local ux, uy, uz = H.norm(H.cross(dx, dy, dz, 0.3, 1, 0.2))
  local vx, vy, vz = H.cross(dx, dy, dz, ux, uy, uz)
  local ring, seg = {}, 9
  for i = 0, seg do
    local t = i / seg
    local r = w * sin(PI * (0.10 + 0.9 * t ^ 0.8)) ^ 0.8 * (1 - t) ^ 0.3
    local bend = t * t * len
    local px = x + dx * len * t + wx * bend + ux * sin(twist + t * 6) * 0.2 * len * t
    local py = y + dy * len * t + wy * bend + vy * cos(twist + t * 4.5) * 0.14 * len * t
    local pz = z + dz * len * t + wz * bend
    local ids = {}
    for k = 0, 2 do
      local a = twist + k * 2.0944 + t * 1.5
      ids[k] = m:vert(px + (ux * cos(a) + vx * sin(a)) * r, py + (uy * cos(a) + vy * sin(a)) * r, pz + (uz * cos(a) + vz * sin(a)) * r)
    end
    ring[i] = ids
  end
  for i = 0, seg - 1 do
    for k = 0, 2 do
      local k2 = (k + 1) % 3
      m:face(ring[i][k], ring[i + 1][k], ring[i + 1][k2], ring[i][k2])
    end
  end
end

-- the jet: a spline from the throat to where it breaks up over the roofs
function F.jet()
  local mx, my, mz = D.p(D.hp(3.3, -0.22, 0))
  local P = {{mx, my, mz}, {mx + 4, my - 1.5, mz + 0.2}, {mx + 8, my - 4.8, mz + 0.4}, {mx + 13, my - 9.4, mz + 0.2},
             {mx + 19, my - 12.8, mz - 0.6}, {mx + 26, my - 14.4, mz - 1.8}, {mx + 33, my - 14.8, mz - 3.2}}
  local sp = H.spline(P)
  local function R(t) return 0.28 + 2.6 * t ^ 1.1 end            -- jet radius grows as it spreads
  -- glowing heart: a swollen tube, the main emitter (lights the dragon's jaw, neck and the roofs)
  local pts, pts2 = {}, {}
  for i = 0, 40 do
    local t = i / 40
    local c = sp(t)
    local r = R(t) * (0.42 + 0.3 * sin(PI * min(1, t * 1.6)) ) * (1 - 0.6 * H.smoothstep(0.7, 1, t))
    pts[#pts + 1] = {c[1], c[2], c[3], max(0.06, r)}
    pts2[#pts2 + 1] = {c[1], c[2], c[3], max(0.08, R(t) * 0.62 * (1 - 0.7 * H.smoothstep(0.75, 1, t)))}
  end
  H.tube(H.B("fireHeart"), pts, 10, false)
  H.tube(H.B("fireMid"), pts2, 10, false)
  -- tongues in four temperature layers: white-yellow core near the mouth, orange, red, then sooty tips
  local layers = {H.B("fireCore"), H.B("fireMid"), H.B("fireOut"), H.B("fireDeep")}
  local function pick(t, d)
    local temp = (1 - t * 0.85) * (1 - d * 0.65) + H.rr(-0.08, 0.08)
    return temp > 0.62 and 1 or (temp > 0.36 and 2 or (temp > 0.18 and 3 or 4))
  end
  for k = 1, 2600 do
    local t = (H.rand() ^ 1.15) * 0.97
    local c = sp(t)
    local c2 = sp(min(1, t + 0.02))
    local tx, ty, tz = H.norm(c2[1] - c[1], c2[2] - c[2], c2[3] - c[3])
    local rr_ = R(t)
    local a, d = H.rr(0, 2 * PI), sqrt(H.rand())
    local ux, uy, uz = H.norm(H.cross(tx, ty, tz, 0, 1, 0))
    local vx, vy, vz = H.cross(tx, ty, tz, ux, uy, uz)
    local ox, oy, oz = (ux * cos(a) + vx * sin(a)) * rr_ * d, (uy * cos(a) + vy * sin(a)) * rr_ * d, (uz * cos(a) + vz * sin(a)) * rr_ * d
    local li = pick(t, d)
    local len = (0.5 + 2.0 * t + H.rr(0, 1.1)) * (1 + 0.25 * (li - 1))
    local sp_ = 0.12 + 0.5 * t
    local dx, dy, dz = tx + H.rr(-sp_, sp_) + ox / max(rr_, 0.1) * 0.3, ty + H.rr(-sp_, sp_) + 0.1 + oy / max(rr_, 0.1) * 0.3, tz + H.rr(-sp_, sp_) + oz / max(rr_, 0.1) * 0.3
    F.tongue(layers[li], c[1] + ox, c[2] + oy, c[3] + oz, dx, dy, dz, len, (0.05 + 0.34 * t) * (li == 1 and 0.55 or 1) * H.rr(0.6, 1.3), 0.5, 0.18, 0.0, H.rr(0, 6))
  end
  -- fire puffs give the jet body between the tongues
  local puffs = {}
  for q = 1, 3 do
    local ox, oy, oz = H.rr(0, 50), H.rr(0, 50), H.rr(0, 50)
    puffs[q] = H.sphere(9, 5, function(dx, dy, dz) return 0.7 + 0.55 * H.vnoise(dx * 1.8 + ox, dy * 1.8 + oy, dz * 1.8 + oz) end)
  end
  for k = 1, 90 do
    local t = H.rand() ^ 1.1 * 0.95
    local c = sp(t)
    local d = H.rand()
    local a = H.rr(0, 2 * PI)
    local rr_ = R(t) * d * 0.85
    local r = (0.25 + 1.0 * t) * H.rr(0.7, 1.2)
    local li = pick(t, d)
    H.obj(layers[li <= 2 and 3 or li], puffs[1 + floor(H.rand() * 3)], c[1] + cos(a) * rr_, c[2] + sin(a) * rr_ * 0.8 + 0.15 * t * 6, c[3] + sin(a * 1.7) * rr_, r, r * 0.8, r * 1.2, H.rr(0, 6))
  end
  F.jetSpline = sp
end

-- flames standing on a burning roof, plus a hidden glow light
function F.roofFire(sp, big)
  local sz = sp.size * (big or 1)
  local core, mid, out = H.B("fireCore"), H.B("fireMid"), H.B("fireOut")
  for k = 1, floor(140 * sz) do
    local a, d = H.rr(0, 2 * PI), sqrt(H.rand())
    local ox, oz = cos(a) * d * sp.w * 0.5, sin(a) * d * 1.6
    -- keep the base on the roof: rotate by the house yaw
    local c, s = cos(sp.yaw), sin(sp.yaw)
    local wx, wz = sp.x + ox * c + oz * s, sp.z - ox * s + oz * c
    local layer = d < 0.3 and core or (d < 0.65 and mid or out)
    local h = (1.0 + 2.2 * (1 - d * 0.6)) * sz * H.rr(0.6, 1.25)
    F.tongue(layer, wx, sp.y + H.rr(-0.3, 0.2), wz, H.rr(-0.25, 0.25) + 0.25, 1, H.rr(-0.25, 0.25), h, (0.15 + 0.2 * sz) * H.rr(0.6, 1.2) * (layer == core and 0.6 or 1), 0.25, 0.1, 0.05, H.rr(0, 6))
  end
  for k = 1, floor(4 * sz) do
    local a, d = H.rr(0, 2 * PI), sqrt(H.rand())
    local c, s_ = cos(sp.yaw), sin(sp.yaw)
    local ox, oz = cos(a) * d * sp.w * 0.45, sin(a) * d * 1.4
    local r = H.rr(0.4, 0.9) * sz * (1.1 - d * 0.5)
    H.obj(H.B("fireOut"), smokeBlobs[1 + floor(H.rand() * 3)], sp.x + ox * c + oz * s_, sp.y + H.rr(0.3, 2.2) * sz, sp.z - ox * s_ + oz * c, r, r * 1.3, r)
  end
  -- the hidden light: a small bright emitter low inside the flames
  H.obj(H.B("fireLight"), H.sphere(8, 5), sp.x + 0.3, sp.y + 1.0 * sz, sp.z, 0.7 * sz, 0.6 * sz, 0.7 * sz)
end

function F.smoke(sx, sy, sz_, height, width, count)
  local m1, m2 = H.B("smoke"), H.B("smokeD")
  for k = 1, count do
    local t = H.rand() ^ 0.9
    local y = sy + t * height
    local r = width * (0.35 + 1.3 * t) * H.rr(0.7, 1.2)
    local lean = t * t * height * 0.35
    H.obj(t < 0.35 and m2 or m1, smokeBlobs[1 + floor(H.rand() * 3)], sx + lean + H.rr(-1, 1) * r * 0.6, y, sz_ + H.rr(-1, 1) * r * 0.6, r, r * 0.7, r, H.rr(0, 6))
  end
end

-- embers: tiny emissive octahedra scattered around the jet and drifting up and right from the fires
function F.embers(spots)
  local m = H.B("emberBit")
  local bit = {v = {0, 1, 0, 0, -1, 0, 1, 0, 0, -1, 0, 0, 0, 0, 1, 0, 0, -1}, f = {{0, 2, 4}, {0, 4, 3}, {0, 3, 5}, {0, 5, 2}, {1, 4, 2}, {1, 3, 4}, {1, 5, 3}, {1, 2, 5}}}
  for k = 1, 700 do
    local t = H.rand()
    local px, py, pz
    if H.rand() < 0.55 and F.jetSpline then
      local c = F.jetSpline(t)
      local r = 1.0 + 5 * t
      px, py, pz = c[1] + H.rr(-r, r), c[2] + H.rr(-r, r * 1.4), c[3] + H.rr(-r, r)
    else
      local sp = spots[1 + floor(H.rand() * #spots)]
      local h = H.rand() ^ 1.4 * 24
      px, py, pz = sp.x + h * 0.5 + H.rr(-3, 3), sp.y + h, sp.z + H.rr(-4, 4)
    end
    local s = H.rr(0.03, 0.10)
    H.obj(m, bit, px, py, pz, s * H.rr(0.6, 1.4), s, s, H.rr(0, 6), H.rr(0, 3), H.rr(0, 3))
  end
end

-- torches: a small emitter that really lights the gate and its surroundings
function F.torch(t)
  for k = 1, 6 do F.tongue(H.B("fireMid"), t.x, t.y, t.z, H.rr(-0.2, 0.2), 1, H.rr(-0.2, 0.2), H.rr(0.5, 0.9), 0.1, 0.3, 0, 0, H.rr(0, 6)) end
  H.obj(H.B("fireLight"), H.sphere(6, 4), t.x, t.y + 0.35, t.z, 0.14, 0.2, 0.14)
end

-- Dragon showcase, part 6: scene layout, fire and the dragon build.

-- ---------------------------------------------------------------- landmarks and props
H.church(-40, -27, 0.15)
H.keep(34, -28, 0.1)
H.townWall()
H.bridge()
H.well(3, -2)
H.stall(-3.5, 3.5, 0.4, "clothR"); H.stall(8, 5, -0.3, "clothY"); H.stall(-1, -7, 0.1, "clothB")
H.cart(-12, 6, 0.5); H.cart(14, 9, -2.3)
for _ = 1, 26 do
  local x, z = H.rr(-52, 56), H.rr(-37, 8)
  if H.clearSpot(x, z, 2.5) then H.tree(x, z, H.rr(6, 10), H.rand() < 0.2 and "pine" or "oak") end
end
for _ = 1, 160 do
  local x, z = H.rr(-140, 140), H.rr(-135, -50)
  local y = H.gy(x, z)
  if y > 3 then H.tree(x, z, H.rr(9, 16), "pine") end
end


-- ---------------------------------------------------------------- the dragon
H.reseed(777)
D.S, D.ox, D.oy, D.oz = 1.0, -10.0, 21.0, -10.0
D.buildBody()
D.buildHead(0.30)
D.buildLegs()
D.poseNear = {E = {-2.0, 6.4, 6.4},  W = {2.0, 9.6, 13.5}, tips = {{10, 10.5, 24}, {5, 12.5, 26.5}, {-1, 11.5, 25.5}, {-7.5, 7.5, 21}}}
D.wing(1, D.poseNear)
D.poseFar = {E = {-3.4, 9.0, -4.6}, W = {-2.5, 15.0, -8.0}, tips = {{3.5, 21.5, -14}, {-1.5, 23.5, -16}, {-6.5, 21, -16}, {-10.5, 15, -13}}}
D.wing(-1, D.poseFar)

-- ---------------------------------------------------------------- fire, smoke, embers
H.reseed(4242)
F.jet()
for i, sp in ipairs(H.fireSpots) do
  F.roofFire(sp)
  F.smoke(sp.x, sp.y + 2, sp.z, 36, 2.8, 64)
end
F.embers(H.fireSpots)
for _, t in ipairs(H.fireSpotsGate or {}) do F.torch(t) end


-- Dragon showcase, part 7 of 8: the skeleton and a short breathing animation.
-- The model is built in its fire-breathing pose, so that pose is the bind pose (frame 24). Frame 1 is the
-- anticipation (neck arched back, jaw shut, wings raised) and frame 12 the lunge with the jaw wide open.
-- bone() and key() are collected by the headless render; `--export-glb file.glb` writes the skin and the animation.

do
  local function J(name, parent, a, b)          -- bone from dragon-local a to b
    local ax, ay, az = D.p(a[1], a[2], a[3])
    local bx, by, bz = D.p(b[1], b[2], b[3])
    bone(name, parent, {ax, ay, az}, {bx, by, bz})
  end
  local C = D.spineCtrl
  local function c(i) return {C[i][1], C[i][2], C[i][3]} end
  J("pelvis", nil, {-14, 0.7, 0.4}, {-10, 0.2, 0})
  J("spine1", "pelvis", {-10, 0.2, 0}, {-5, 0.1, 0})
  J("spine2", "spine1", {-5, 0.1, 0}, {0, 1.1, 0})
  J("chest", "spine2", {0, 1.1, 0}, c(10))
  local prev = "chest"
  for i = 1, 5 do
    local nm = "neck" .. i
    J(nm, prev, c(9 + i), c(10 + i))
    prev = nm
  end
  local hx, hy, hz = D.hp(0, 0, 0)
  local mx, my, mz = D.hp(4.6, 0, 0)
  J("head", "neck5", {hx, hy, hz}, {mx, my, mz})
  local jx, jy, jz = D.hp(0.15, -0.38, 0)
  local kx, ky, kz = D.jaw(4.2, 0)
  J("jaw", "head", {jx, jy, jz}, {kx, ky, kz})
  prev = "pelvis"
  for i = 1, 5 do
    local nm = "tail" .. i
    J(nm, prev, c(7 - i), c(6 - i))
    prev = nm
  end
  for _, sd in ipairs({{"L", 1}, {"R", -1}}) do
    local n, z = sd[1], sd[2]
    local pose = (z > 0) and D.poseNear or D.poseFar
    local S = {0.6, 3.0, z * 1.6}
    J("wing_upper." .. n, "chest", S, pose.E)
    J("wing_fore." .. n, "wing_upper." .. n, pose.E, pose.W)
    for i, tp in ipairs(pose.tips) do
      local mid = {(pose.W[1] + tp[1]) / 2, (pose.W[2] + tp[2]) / 2 + 0.5, (pose.W[3] + tp[3]) / 2 + z * 0.4}
      J("finger" .. i .. "a." .. n, "wing_fore." .. n, pose.W, mid)
      J("finger" .. i .. "b." .. n, "finger" .. i .. "a." .. n, mid, tp)
    end
    -- hind leg
    local P = {{-11, 0.8, 2.0 * z}, {-12, -1.2, 2.8 * z}, {-12.4, -3.0, 3.0 * z}, {-11.6, -4.6, 3.0 * z}, {-10.2, -6.2, 3.0 * z}, {-9.4, -6.9, 3.0 * z}}
    J("thigh." .. n, "pelvis", P[1], P[3])
    J("shin." .. n, "thigh." .. n, P[3], P[5])
    J("foot." .. n, "shin." .. n, P[5], P[6])
    J("toes." .. n, "foot." .. n, P[6], {-8.2, -7.3, 3.0 * z})
    -- fore leg
    J("arm." .. n, "chest", {1.2, -0.4, 2.0 * z}, {2.4, -2.3, 2.4 * z})
    J("forearm." .. n, "arm." .. n, {2.4, -2.3, 2.4 * z}, {3.9, -3.3, 2.4 * z})
    J("hand." .. n, "forearm." .. n, {3.9, -3.3, 2.4 * z}, {6.4, -4.0, 2.4 * z})
  end

  -- animation: rotations in degrees about the world axes through each bone's head (Z is the dragon's side axis)
  local function K(frame, name, rx, ry, rz) key(frame, name, {rx or 0, ry or 0, rz or 0}) end
  local function pose(frame, a)
    for i = 1, 5 do K(frame, "neck" .. i, 0, 0, a.neck) end
    K(frame, "head", 0, 0, a.head); K(frame, "jaw", 0, 0, a.jaw); K(frame, "chest", 0, 0, a.chest)
    for i = 1, 5 do K(frame, "tail" .. i, 0, a.tail, 0) end
    K(frame, "wing_upper.L", a.wing, 0, 0); K(frame, "wing_upper.R", -a.wing, 0, 0)
    K(frame, "wing_fore.L", a.fold, 0, 0); K(frame, "wing_fore.R", -a.fold, 0, 0)
  end
  pose(1,  {neck = 9,  head = 20, jaw = 17, chest = 6,  tail = 8, wing = -14, fold = -8})
  pose(12, {neck = -4, head = -8, jaw = -9, chest = -3, tail = -4, wing = 16, fold = 8})
  pose(24, {neck = 0,  head = 0,  jaw = 0,  chest = 0,  tail = 0,  wing = 0,  fold = 0})
end

-- Dragon showcase, final part: materials, camera and world. Meshes were collected per material, so this is where they are built.

-- ---------------------------------------------------------------- materials
local MAT = {
  grass   = {color = {0.10, 0.17, 0.07}, roughness = 0.95, smooth = true},
  dirt    = {color = {0.20, 0.15, 0.10}, roughness = 0.97, smooth = true},
  lane    = {color = {0.16, 0.12, 0.09}, roughness = 0.98},
  cobbleA = {color = {0.34, 0.32, 0.30}, roughness = 0.8},
  cobbleB = {color = {0.27, 0.26, 0.26}, roughness = 0.85},
  cobbleC = {color = {0.38, 0.34, 0.29}, roughness = 0.8},
  water   = {color = {0.03, 0.07, 0.10}, roughness = 0.04, metallic = 0.6, smooth = true},
  reed    = {color = {0.2, 0.25, 0.08}, roughness = 0.9},
  plaster = {color = {0.72, 0.64, 0.50}, roughness = 0.92},
  plasterB = {color = {0.62, 0.50, 0.36}, roughness = 0.92},
  plasterC = {color = {0.66, 0.66, 0.62}, roughness = 0.92},
  timber  = {color = {0.12, 0.075, 0.045}, roughness = 0.8},
  timberL = {color = {0.24, 0.15, 0.085}, roughness = 0.8},
  stone   = {color = {0.42, 0.40, 0.37}, roughness = 0.85},
  stoneD  = {color = {0.26, 0.25, 0.25}, roughness = 0.88},
  tileA   = {color = {0.46, 0.18, 0.11}, roughness = 0.7},
  tileB   = {color = {0.55, 0.27, 0.14}, roughness = 0.62},
  tileC   = {color = {0.32, 0.28, 0.25}, roughness = 0.75},
  tileD   = {color = {0.20, 0.22, 0.26}, roughness = 0.45},
  tileE   = {color = {0.40, 0.22, 0.14}, roughness = 0.8},
  thatch  = {color = {0.50, 0.40, 0.20}, roughness = 1.0},
  thatchB = {color = {0.38, 0.30, 0.16}, roughness = 1.0},
  thatchD = {color = {0.27, 0.20, 0.10}, roughness = 1.0},
  char    = {color = {0.025, 0.022, 0.02}, roughness = 0.95},
  ember   = {color = {0.6, 0.12, 0.03}, emission = {1.0, 0.30, 0.05}, strength = 5, sample_light = false},
  glowW   = {color = {1.0, 0.7, 0.35}, emission = {1.0, 0.62, 0.28}, strength = 5, sample_light = false},
  glowStainA = {color = {0.9, 0.3, 0.2}, emission = {0.95, 0.25, 0.15}, strength = 3, sample_light = false},
  glowStainB = {color = {0.3, 0.5, 0.9}, emission = {0.25, 0.45, 0.95}, strength = 2.5, sample_light = false},
  paneD   = {color = {0.03, 0.04, 0.06}, roughness = 0.08, metallic = 0.5},
  door    = {color = {0.16, 0.1, 0.055}, roughness = 0.85},
  iron    = {color = {0.07, 0.07, 0.08}, metallic = 0.7, roughness = 0.5},
  barrel  = {color = {0.28, 0.17, 0.085}, roughness = 0.8},
  barrelA = {color = {0.5, 0.15, 0.1}, roughness = 0.8},
  hay     = {color = {0.55, 0.42, 0.18}, roughness = 1.0},
  bannerR = {color = {0.6, 0.08, 0.06}, roughness = 0.9},
  clothR  = {color = {0.55, 0.1, 0.07}, roughness = 0.95},
  clothY  = {color = {0.62, 0.45, 0.12}, roughness = 0.95},
  clothB  = {color = {0.12, 0.2, 0.45}, roughness = 0.95},
  bark    = {color = {0.10, 0.07, 0.05}, roughness = 0.95},
  leaves  = {color = {0.07, 0.15, 0.05}, roughness = 0.9, smooth = true},
  leavesB = {color = {0.22, 0.17, 0.05}, roughness = 0.9, smooth = true},
  pine    = {color = {0.04, 0.09, 0.05}, roughness = 0.95},
  -- fire
  fireHeart = {color = {1, 0.6, 0.2}, emission = {1.0, 0.55, 0.14}, strength = 7, smooth = true},
  fireCore  = {color = {1, 0.7, 0.3}, emission = {1.0, 0.64, 0.2}, strength = 5.5, smooth = true},
  fireMid   = {color = {1, 0.4, 0.1}, emission = {1.0, 0.38, 0.06}, strength = 3.0, smooth = true},
  fireDeep  = {color = {0.6, 0.1, 0.03}, emission = {1.0, 0.12, 0.02}, strength = 0.9, sample_light = false, smooth = true, opacity = 0.5},
  fireOut   = {color = {1, 0.25, 0.05}, emission = {1.0, 0.2, 0.03}, strength = 2.0, sample_light = false, smooth = true, opacity = 0.6},
  fireLight = {color = {1, 0.5, 0.15}, emission = {1.0, 0.45, 0.1}, strength = 22, smooth = true},
  emberBit  = {color = {1, 0.4, 0.1}, emission = {1.0, 0.4, 0.06}, strength = 6, sample_light = false},
  smoke     = {color = {0.16, 0.14, 0.13}, roughness = 1.0, opacity = 0.035, emission = {0.30, 0.26, 0.24}, strength = 0.5, sample_light = false, smooth = true},
  smokeD    = {color = {0.10, 0.07, 0.05}, roughness = 1.0, opacity = 0.07, emission = {0.9, 0.35, 0.10}, strength = 0.35, sample_light = false, smooth = true},
  -- dragon
  dskin   = {color = {0.025, 0.045, 0.03}, roughness = 0.5, metallic = 0.1, smooth = true},
  dbelly  = {color = {0.32, 0.21, 0.10}, roughness = 0.55, smooth = true},
  scaleA  = {color = {0.03, 0.065, 0.04}, roughness = 0.34, metallic = 0.22},
  scaleB  = {color = {0.05, 0.085, 0.05}, roughness = 0.42, metallic = 0.2},
  scaleC  = {color = {0.025, 0.05, 0.05}, roughness = 0.3, metallic = 0.25},
  scaleBronze = {color = {0.55, 0.30, 0.12}, roughness = 0.3, metallic = 0.9},
  spineM  = {color = {0.45, 0.26, 0.10}, roughness = 0.35, metallic = 0.7},
  bellyPlate = {color = {0.55, 0.38, 0.16}, roughness = 0.5, metallic = 0.3},
  horn    = {color = {0.13, 0.09, 0.06}, roughness = 0.35, metallic = 0.3, smooth = true},
  tooth   = {color = {0.82, 0.78, 0.66}, roughness = 0.3, smooth = true},
  claw    = {color = {0.10, 0.08, 0.07}, roughness = 0.3, metallic = 0.3, smooth = true},
  eye     = {color = {1.0, 0.55, 0.1}, emission = {1.0, 0.5, 0.08}, strength = 9, sample_light = false, smooth = true},
  pupil   = {color = {0.0, 0.0, 0.0}, roughness = 0.2},
  throat  = {color = {1.0, 0.5, 0.1}, emission = {1.0, 0.45, 0.08}, strength = 40, smooth = true},
  palate  = {color = {0.5, 0.1, 0.05}, emission = {1.0, 0.25, 0.04}, strength = 4, sample_light = false},
  tongue  = {color = {0.5, 0.07, 0.06}, roughness = 0.4, emission = {0.9, 0.2, 0.05}, strength = 1.5, sample_light = false, smooth = true},
  wingbone = {color = {0.16, 0.11, 0.07}, roughness = 0.38, metallic = 0.35, smooth = true},
  membrane = {color = {0.20, 0.07, 0.04}, roughness = 0.6, emission = {0.9, 0.25, 0.05}, strength = 0.10, sample_light = false, opacity = 0.93, sss = 0.6},
  membraneD = {color = {0.07, 0.025, 0.02}, roughness = 0.6, emission = {0.9, 0.2, 0.04}, strength = 0.04, sample_light = false, opacity = 0.96, sss = 0.6},
}
local SKIN = {dskin = true, dbelly = true, horn = true, tooth = true, claw = true, tongue = true, wingbone = true, membrane = true, membraneD = true}
for name, b in pairs(H.batches) do
  local mt = MAT[name]
  if mt then skin(SKIN[name] or false); material(mt); b:build() else print("no material for batch " .. name) end
end
skin(false)

camera{eye = {30, 15, 66}, target = {2, 18, -8}, lens = 32, fstop = 9, focus = 82}
world{preset = "Dusk", strength = 2.0, rotation = 159, sun_elevation = 4, sun_azimuth = -111, sun_strength = 4.0, exposure = 1.1}

