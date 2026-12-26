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
