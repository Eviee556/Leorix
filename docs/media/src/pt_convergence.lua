-- Scene used for the path tracer convergence clip: a torus knot, a tinted sphere and an emissive bar on a floor.
local PI2 = math.pi * 2
local function floor_slab(s, y)
  local m = mesh()
  local a = m:vert(-s, y, -s); local b = m:vert(s, y, -s); local c = m:vert(s, y, s); local d = m:vert(-s, y, s)
  m:face(a, d, c, b); m:build()
end
local function box(cx, cy, cz, hx, hy, hz)
  local m = mesh(); local v = {}
  for i = 0, 7 do
    v[i] = m:vert(cx + ((i % 2 == 0) and -hx or hx), cy + ((math.floor(i / 2) % 2 == 0) and -hy or hy), cz + ((i < 4) and -hz or hz))
  end
  m:face(v[0], v[2], v[3], v[1]); m:face(v[4], v[5], v[7], v[6])
  m:face(v[0], v[1], v[5], v[4]); m:face(v[2], v[6], v[7], v[3])
  m:face(v[0], v[4], v[6], v[2]); m:face(v[1], v[3], v[7], v[5])
  m:build()
end
local function sphere(cx, cy, cz, r, seg)
  local m = mesh(); local rings = seg // 2; local idx = {}
  for i = 0, rings do
    local th = math.pi * i / rings; idx[i] = {}
    for s = 0, seg - 1 do
      local ph = PI2 * s / seg
      idx[i][s] = m:vert(cx + r * math.sin(th) * math.cos(ph), cy + r * math.cos(th), cz + r * math.sin(th) * math.sin(ph))
    end
  end
  for i = 0, rings - 1 do for s = 0, seg - 1 do
    local n = (s + 1) % seg
    m:face(idx[i][n], idx[i + 1][n], idx[i + 1][s], idx[i][s])
  end end
  m:build()
end

world{preset="Dusk", strength=0.8, exposure=1.0}
camera{eye={4.6, 2.6, 7.2}, target={0, 0.8, 0.2}, lens=40}

material{color={0.16, 0.17, 0.19}, roughness=0.45}
floor_slab(14, 0)

-- torus knot tube
material{color={0.95, 0.55, 0.3}, roughness=0.22, metallic=1.0, smooth=true}
local P, Q, N, S, R = 2, 3, 200, 14, 0.16
local function knot(t) local r = 1 + 0.45 * math.cos(Q * t); return r * math.cos(P * t), 0.45 * math.sin(Q * t) + 1.3, r * math.sin(P * t) end
local function sub(a, b) return {a[1]-b[1], a[2]-b[2], a[3]-b[3]} end
local function cross(a, b) return {a[2]*b[3]-a[3]*b[2], a[3]*b[1]-a[1]*b[3], a[1]*b[2]-a[2]*b[1]} end
local function norm(a) local l = math.sqrt(a[1]^2+a[2]^2+a[3]^2); return {a[1]/l, a[2]/l, a[3]/l} end
local m = mesh(); local ring = {}
for i = 0, N - 1 do
  local t = i / N * PI2; local dt = PI2 / N
  local p = {knot(t)}
  local tg = norm(sub({knot(t + dt)}, {knot(t - dt)}))
  local nm = norm(cross(tg, {0, 1, 0})); local bn = cross(nm, tg)
  ring[i] = {}
  for s = 0, S - 1 do
    local a = s / S * PI2; local c, d = math.cos(a) * R, math.sin(a) * R
    ring[i][s] = m:vert(p[1] + nm[1]*c + bn[1]*d, p[2] + nm[2]*c + bn[2]*d, p[3] + nm[3]*c + bn[3]*d)
  end
end
for i = 0, N - 1 do local n = (i + 1) % N; for s = 0, S - 1 do local k = (s + 1) % S
  m:face(ring[i][s], ring[n][s], ring[n][k], ring[i][k]) end end
m:build()

material{color={0.55, 0.95, 0.85}, roughness=0.02, glass=1.5, smooth=true}
sphere(-1.9, 0.7, 1.4, 0.7, 40)

material{color={0.2, 0.55, 0.9}, roughness=0.35}
box(2.2, 0.35, 1.2, 0.5, 0.35, 0.5)

material{color={1, 1, 1}, emission={1.0, 0.82, 0.6}, strength=6}
box(0, 3.6, -1, 1.6, 0.05, 0.4)
