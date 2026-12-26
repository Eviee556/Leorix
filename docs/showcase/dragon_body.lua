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
