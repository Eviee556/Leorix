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
