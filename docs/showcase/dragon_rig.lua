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
