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
