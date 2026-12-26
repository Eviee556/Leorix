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

