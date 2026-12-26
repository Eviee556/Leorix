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
