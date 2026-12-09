-- ShopBuild (Edit time): builds workspace.ShedShop + ReplicatedStorage.ShedShop assets from parts, plus a few
-- free Creator Store models kept in ServerStorage.Quarantine (Ivy_A, CRT_TV, CashRegister, Pistol, GrassTufts;
-- not included in this repo).
--   loadstring(src)().Build()           -- whole shop (replaces workspace.ShedShop)
-- Local frame: origin = bottom centre of the wall's front face, +Z = out toward the player, +Y up.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local InsertService = game:GetService("InsertService")

local M = {}

M.ORIGIN = CFrame.new(0, 0, -36) -- wall front face; spawn is at the world origin, ~36 studs in front
M.WALL = { w = 26, h = 15, t = 1.6 } -- wall ~1.7:1, housing top ~2.3 below the wall top
M.OPEN = { x = 6.0, y0 = 3.6, y1 = 10.6 } -- shutter opening (inside the frame posts)
M.ROOM = { x = 6.6, z = -10, floor = 1.0, ceil = 11.8 }
M.SLATS = 14

local C = {
	wall = Color3.fromRGB(182, 181, 186), -- reads as mid grey with the sun behind the wall
	trim = Color3.fromRGB(214, 213, 207),
	slat = Color3.fromRGB(222, 220, 213),
	slatDark = Color3.fromRGB(150, 150, 148),
	ground = Color3.fromRGB(176, 176, 182),
	wood = Color3.fromRGB(122, 74, 42),
	woodDark = Color3.fromRGB(78, 52, 34),
	tan = Color3.fromRGB(150, 140, 112),
	navy = Color3.fromRGB(44, 54, 82),
	navyDark = Color3.fromRGB(36, 44, 68),
	slate = Color3.fromRGB(54, 60, 76),
	steel = Color3.fromRGB(86, 90, 98),
	crate = Color3.fromRGB(152, 142, 84),
	crateDark = Color3.fromRGB(108, 100, 58),
	skin = Color3.fromRGB(242, 241, 236),
	moss = Color3.fromRGB(78, 104, 44),
	mossDark = Color3.fromRGB(52, 72, 34),
	mossLight = Color3.fromRGB(112, 138, 60),
	grime = Color3.fromRGB(70, 74, 58),
	rust = Color3.fromRGB(128, 72, 40),
	brick = Color3.fromRGB(150, 96, 78),
	pipe = Color3.fromRGB(96, 100, 104),
}

local PLASTER = Enum.Material.Plaster
M.COUNTER_BACK = -3.3 -- counter top runs from here (inside) to +0.75 (outside); the keeper stands just behind it

local function part(parent, name, size, cf, color, mat, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props then for k, v in pairs(props) do p[k] = v end end
	p.Parent = parent
	return p
end

-- box from local min/max corners
local function box(parent, name, x0, y0, z0, x1, y1, z1, color, mat, props)
	local size = Vector3.new(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0))
	local c = Vector3.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	return part(parent, name, size, M.ORIGIN * CFrame.new(c), color, mat, props)
end

local function cyl(parent, name, len, dia, cf, color, mat, props)
	local p = part(parent, name, Vector3.new(len, dia, dia), cf, color, mat, props)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function folder(parent, name)
	local f = Instance.new(parent:IsA("Model") and "Model" or "Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function noTouch(p)
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.CastShadow = false
end

-- ------------------------------------------------------------------ crates (olive wood, darker edge battens)
local function crate(parent, name, cf, size)
	local m = Instance.new("Model")
	m.Name = name
	local body = part(m, "Body", size - Vector3.new(0.08, 0.08, 0.08), cf, C.crate, Enum.Material.WoodPlanks)
	local hx, hy, hz = size.X / 2, size.Y / 2, size.Z / 2
	local b = 0.16
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			part(m, "Post", Vector3.new(b, size.Y, b), cf * CFrame.new(sx * (hx - b / 2), 0, sz * (hz - b / 2)), C.crateDark, Enum.Material.Wood)
		end
		for _, sy in ipairs({ -1, 1 }) do
			part(m, "RailX", Vector3.new(size.X, b, b), cf * CFrame.new(0, sy * (hy - b / 2), sx * (hz - b / 2)), C.crateDark, Enum.Material.Wood)
			part(m, "RailZ", Vector3.new(b, b, size.Z), cf * CFrame.new(sx * (hx - b / 2), sy * (hy - b / 2), 0), C.crateDark, Enum.Material.Wood)
		end
	end
	part(m, "LidLine", Vector3.new(size.X + 0.02, 0.05, size.Z + 0.02), cf * CFrame.new(0, hy - 0.32, 0), C.crateDark, Enum.Material.Wood)
	for _, sx in ipairs({ -1, 1 }) do -- rope-handle blocks on the ends
		part(m, "Handle", Vector3.new(0.1, 0.22, 0.6), cf * CFrame.new(sx * (hx + 0.03), hy * 0.25, 0), C.crateDark, Enum.Material.Wood)
	end
	m.PrimaryPart = body
	m.Parent = parent
	return m
end

-- ------------------------------------------------------------------ syringe (shelf prop + shop icon), along +X
local function syringe(parent, name, cf, scale)
	scale = scale or 1
	local m = Instance.new("Model")
	m.Name = name
	local function at(x) return cf * CFrame.new(x * scale, 0, 0) end
	local barrel = cyl(m, "Barrel", 1.0 * scale, 0.26 * scale, at(0), Color3.fromRGB(236, 238, 236), Enum.Material.SmoothPlastic)
	cyl(m, "Scale", 0.5 * scale, 0.27 * scale, at(-0.1), Color3.fromRGB(206, 226, 196), Enum.Material.SmoothPlastic)
	cyl(m, "Tip", 0.16 * scale, 0.24 * scale, at(-0.58), Color3.fromRGB(240, 198, 44), Enum.Material.SmoothPlastic)
	cyl(m, "Hub", 0.12 * scale, 0.1 * scale, at(-0.72), Color3.fromRGB(240, 198, 44), Enum.Material.SmoothPlastic)
	cyl(m, "Needle", 0.42 * scale, 0.035 * scale, at(-0.98), Color3.fromRGB(190, 192, 196), Enum.Material.Metal)
	part(m, "Flange", Vector3.new(0.06, 0.44, 0.12) * scale, at(0.52), Color3.fromRGB(236, 236, 232), Enum.Material.SmoothPlastic)
	cyl(m, "Rod", 0.36 * scale, 0.09 * scale, at(0.72), Color3.fromRGB(236, 236, 232), Enum.Material.SmoothPlastic)
	cyl(m, "Thumb", 0.07 * scale, 0.27 * scale, at(0.92), Color3.fromRGB(110, 188, 72), Enum.Material.SmoothPlastic)
	for _, p in ipairs(m:GetChildren()) do noTouch(p) end
	m.PrimaryPart = barrel
	m.Parent = parent
	return m
end

-- ------------------------------------------------------------------ shopkeeper (R6, catalog shirt + face)
local function faceTexture(assetId)
	local ok, model = pcall(function() return InsertService:LoadAsset(assetId) end)
	if not ok or not model then
		ok, model = pcall(function() return game:GetObjects("rbxassetid://" .. assetId)[1] end)
	end
	if not ok or not model then
		warn("ShopBuild: could not load face " .. assetId)
		return nil
	end
	local d = model:IsA("Decal") and model or model:FindFirstChildWhichIsA("Decal", true)
	local tex = d and d.Texture
	model:Destroy()
	return tex
end

local function keeper(parent, Config, faces)
	local desc = Instance.new("HumanoidDescription")
	desc.Shirt = Config.Shirt
	desc.Face = Config.Faces.CheckIt
	if Config.Cap and Config.Cap ~= 0 then desc.HatAccessory = tostring(Config.Cap) end -- plain catalog cap
	for _, k in ipairs({ "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" }) do
		desc[k] = C.skin
	end
	local m = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
	m.Name = "Keeper"
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("LuaSourceContainer") then d:Destroy() end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.NameDisplayDistance = 0
	local hrp = m:FindFirstChild("HumanoidRootPart")
	-- behind the counter, facing the player (+Z)
	-- (the generated rig's pivot is its Head, so place it by the root part)
	local want = M.ORIGIN * CFrame.new(0, M.ROOM.floor + 3, -4.0) * CFrame.Angles(0, math.pi, 0)
	m:PivotTo(want * (hrp.CFrame:Inverse() * m:GetPivot()))
	-- accessory handles are not moved by their welds in Edit: snap each onto its weld's target first
	for _, w in ipairs(m:GetDescendants()) do
		if w:IsA("Weld") and w.Name == "AccessoryWeld" and w.Part0 and w.Part1 then
			local handle = w.Parent
			if handle == w.Part0 then
				w.Part0.CFrame = w.Part1.CFrame * w.C1 * w.C0:Inverse()
			else
				w.Part1.CFrame = w.Part0.CFrame * w.C0 * w.C1:Inverse()
			end
		end
	end
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = (p == hrp)
			p.CanCollide = false
			if p.Parent:IsA("Accessory") then
				p.CanTouch, p.CanQuery, p.Massless = false, false, true
			end
		end
	end
	local head = m:FindFirstChild("Head")
	local face = head and head:FindFirstChild("face")
	if face and faces.CheckIt then face.Texture = faces.CheckIt end
	m.Parent = parent
	return m
end

-- ------------------------------------------------------------------ exterior weathering
-- Weathered exterior: a real shed body behind the facade (sides,
-- back, roof, parapet coping), a concrete plinth, moss clumps on the coping with strands hanging over the edge and
-- green-black streaks running down the plaster, rust under the shutter housing and the downpipe brackets, damp
-- creeping up from the bottom, cracks from the window corners, plaster flaked off to the brick, a downpipe with a
-- puddle, weeds (store grass mesh, Quarantine.GrassTufts) and moss at the foot. Seeded: a rebuild comes out the
-- same. All of it except the shell walls is non-colliding decoration.
M.SHELL_BACK = -12.4 -- outer back face of the shed body (the room ends at -10.4)
M.PLINTH_H = 0.85
local STAIN_PPS = 28 -- SurfaceGui pixels per stud for the painted stains

-- invisible plane just off a wall face carrying a SurfaceGui; paint on it in studs from its top-left (u right, v down)
local function stainSurface(parent, name, cf, w, h)
	local p = part(parent, name, Vector3.new(w, h, 0.02), cf, C.wall, nil, { Transparency = 1 })
	noTouch(p)
	local g = Instance.new("SurfaceGui")
	g.Name = "Stains"
	g.Face = Enum.NormalId.Back -- +Z of the plane faces out
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = STAIN_PPS
	g.LightInfluence = 1
	g.ClipsDescendants = true
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = p
	return g
end

-- rounded stain; fade nil = flat, "down" = solid at the top fading down, "up" = solid at the bottom fading up
local function blob(g, u, v, w, h, color, alpha, fade, z)
	local P = STAIN_PPS
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.BackgroundTransparency = fade and 0 or alpha
	f.Position = UDim2.fromOffset(math.floor(u * P), math.floor(v * P))
	f.Size = UDim2.fromOffset(math.max(1, math.floor(w * P)), math.max(1, math.floor(h * P)))
	f.ZIndex = z or 1
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, math.floor(math.min(w, h) * P * 0.5))
	c.Parent = f
	if fade then
		local gr = Instance.new("UIGradient")
		gr.Rotation = fade == "down" and 90 or -90
		gr.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, alpha),
			NumberSequenceKeypoint.new(0.4, alpha + (1 - alpha) * 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		gr.Parent = f
	end
	f.Parent = g
	return f
end

-- a run-down streak: one main trail plus thinner ones of other lengths beside it, so the edge is ragged.
-- Streaks from a wall's top start above the canvas (v < 0) so the clip gives them a straight top at the coping.
local function runDown(g, rng, u, v, w, len, color, alpha)
	blob(g, u - w / 2, v, w, len, color, alpha, "down", 2)
	for _ = 1, rng:NextInteger(1, 2) do
		local w2 = w * rng:NextNumber(0.25, 0.55)
		local du = rng:NextNumber(-w * 0.45, w * 0.45)
		local v2 = v < 0 and v or v + len * rng:NextNumber(0, 0.15)
		blob(g, u + du - w2 / 2, v2, w2, len * rng:NextNumber(0.6, 1.35), color, math.min(0.95, alpha + 0.1), "down", 2)
	end
end
local TOP_V = -0.4 -- start of streaks that come from the coping

-- hairline crack: a jittered polyline that thins toward its tip, with an optional branch
local function crack(g, rng, u, v, dir, len, color, branch)
	local P = STAIN_PPS
	local pts = { Vector2.new(u, v) }
	local n = math.max(3, math.floor(len / 0.32))
	local base = math.atan2(dir.Y, dir.X)
	for i = 1, n do
		local ang = base + rng:NextNumber(-0.65, 0.65)
		table.insert(pts, pts[i] + Vector2.new(math.cos(ang), math.sin(ang)) * (len / n))
	end
	for i = 2, #pts do
		local a, b = pts[i - 1], pts[i]
		local mid, d = (a + b) / 2, b - a
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = color
		f.BackgroundTransparency = 0.1 + (i / #pts) * 0.45
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromOffset(mid.X * P, mid.Y * P)
		f.Size = UDim2.fromOffset(d.Magnitude * P + 2, math.max(1, 3 - (i / #pts) * 2))
		f.Rotation = math.deg(math.atan2(d.Y, d.X))
		f.ZIndex = 4
		f.Parent = g
	end
	if branch then
		local k = math.floor(#pts / 2)
		crack(g, rng, pts[k].X, pts[k].Y, Vector2.new(math.cos(base + branch), math.sin(base + branch)), len * 0.45, color)
	end
end

-- damp creeping up from the bottom edge (vBottom = v of the plinth top): a soft band plus narrow wicks of
-- different heights. Every piece reaches a stud below vBottom, so its rounded bottom hides behind the plinth.
local function damp(g, rng, u0, u1, vBottom)
	local band = blob(g, u0, vBottom - 1.2, u1 - u0, 2.2, C.grime, 0.5, "up", 1)
	local corner = band:FindFirstChildOfClass("UICorner") -- the band runs edge to edge: square ends
	if corner then corner:Destroy() end
	local u = u0 - 0.2
	while u < u1 do
		local bw = rng:NextNumber(0.25, 0.9)
		local bh = rng:NextNumber(1.6, 3.6)
		blob(g, u, vBottom - bh + 1, bw, bh, rng:NextNumber() < 0.45 and C.mossDark or C.grime, rng:NextNumber(0.5, 0.7), "up", 1)
		u += bw * rng:NextNumber(0.45, 0.95)
	end
end

-- rain wash: wide, faint trails from the top so the plaster is not one flat tone. maxLen(u) caps a trail's length
local function washes(g, rng, w, count, lenMin, lenMax, maxLen)
	for _ = 1, count do
		local u = rng:NextNumber(0.3, w - 0.3)
		local len = rng:NextNumber(lenMin, lenMax)
		if maxLen then len = math.min(len, maxLen(u)) end
		if len > 0.4 then
			runDown(g, rng, u, TOP_V, rng:NextNumber(0.9, 2.6), len, rng:NextNumber() < 0.5 and C.grime or C.mossDark, rng:NextNumber(0.8, 0.88))
		end
	end
end

-- x biased toward the ends of [-half, half] (moss and weeds gather at the corners)
local function edgeBiased(rng, half)
	local r = rng:NextNumber() * 2 - 1
	local s = r < 0 and -1 or 1
	return s * (1 - (1 - math.abs(r)) ^ 1.7) * half
end

local function mossColor(rng)
	local r = rng:NextNumber()
	return r < 0.35 and C.mossDark or (r < 0.8 and C.moss or C.mossLight)
end

-- a clump of moss on a flat top: a few balls sunk well into it, so only low lumps show
local function mossClump(parent, rng, cf, size)
	for _ = 1, rng:NextInteger(2, 4) do
		local d = size * rng:NextNumber(0.55, 1)
		local off = Vector3.new(rng:NextNumber(-0.5, 0.5) * size, -d * rng:NextNumber(0.28, 0.42), rng:NextNumber(-0.4, 0.4) * size)
		local b = part(parent, "Moss", Vector3.new(d, d, d), cf * CFrame.new(off), mossColor(rng), Enum.Material.Grass, { Shape = Enum.PartType.Ball })
		noTouch(b)
	end
end

-- moss hanging over an edge and down the wall: wide upper strand, narrower lower one, round tip.
-- cf = top of the strand on the wall face (+Z out of the wall)
local function mossStrand(parent, rng, cf, w, len)
	local col = mossColor(rng)
	local up = len * rng:NextNumber(0.45, 0.6)
	local a = part(parent, "MossStrand", Vector3.new(w, up, 0.12), cf * CFrame.new(0, -up / 2, 0.06), col, Enum.Material.Grass)
	local w2 = w * rng:NextNumber(0.5, 0.7)
	local lo = len - up
	local b = part(parent, "MossStrand", Vector3.new(w2, lo, 0.1), cf * CFrame.new(rng:NextNumber(-0.15, 0.15) * w, -up - lo / 2, 0.05), col, Enum.Material.Grass)
	local tip = part(parent, "MossTip", Vector3.new(w2 * 1.15, w2 * 1.15, w2 * 1.15), b.CFrame * CFrame.new(0, -lo / 2, 0), col, Enum.Material.Grass, { Shape = Enum.PartType.Ball })
	for _, p in ipairs({ a, b, tip }) do noTouch(p) end
end

-- plaster flaked off: staggered little bricks inside a ragged oval (the plaster shows between them as mortar)
local function brickPatch(parent, rng, g, x, y, w, h)
	local O = M.ORIGIN
	local BW, BH, GAP = 0.5, 0.22, 0.05
	local rows = math.floor(h / (BH + GAP))
	for r = 0, rows - 1 do
		local by = y - h / 2 + (r + 0.5) * (BH + GAP)
		local shift = (r % 2) * (BW + GAP) / 2
		local bx = x - w / 2 - shift
		while bx < x + w / 2 do
			local cx = bx + BW / 2
			local nx, ny = (cx - x) / (w / 2), (by - y) / (h / 2)
			if nx * nx + ny * ny < rng:NextNumber(0.55, 1.0) then
				local tone = rng:NextNumber(0.8, 1.08)
				local col = Color3.new(math.min(1, C.brick.R * tone), math.min(1, C.brick.G * tone), math.min(1, C.brick.B * tone))
				local b = part(parent, "Brick", Vector3.new(BW, BH, 0.07), O * CFrame.new(cx, by, 0.035), col, Enum.Material.Concrete)
				noTouch(b)
			end
			bx += BW + GAP
		end
	end
end

-- moss carpet along a coping edge: low mossy pads on the top, a lip folding over the front face.
-- cf = on the coping top at the front edge, +X along the edge, +Z out over the edge
local function mossEdge(parent, rng, cf, length, density)
	local s = -length / 2
	while s < length / 2 do
		local len = rng:NextNumber(0.5, 1.6)
		if rng:NextNumber() < density then
			local cx = s + len / 2
			local col = mossColor(rng)
			local th = rng:NextNumber(0.1, 0.2)
			local dp = rng:NextNumber(0.45, 0.95)
			noTouch(part(parent, "MossPad", Vector3.new(len, th, dp), cf * CFrame.new(cx, th / 2 - 0.02, 0.1 - dp / 2), col, Enum.Material.Grass))
			local lip = rng:NextNumber(0.15, 0.45)
			noTouch(part(parent, "MossLip", Vector3.new(len * rng:NextNumber(0.6, 0.95), lip + th, 0.1),
				cf * CFrame.new(cx + rng:NextNumber(-0.1, 0.1), th - (lip + th) / 2, 0.05), col, Enum.Material.Grass))
		end
		s += len * rng:NextNumber(0.85, 1.15)
	end
end

local function exterior(shop, Q)
	local O, W, OP, R = M.ORIGIN, M.WALL, M.OPEN, M.ROOM
	local rng = Random.new(1206)
	local ext = folder(shop, "Exterior")
	local hw = W.w / 2
	local D = M.SHELL_BACK
	local fx = OP.x + 0.7
	local topY = OP.y1 + 0.5
	local capTop = W.h + 0.25
	local sideCol = Color3.fromRGB(170, 169, 174)

	-- shed body behind the facade (the room box sits inside it)
	local shell = folder(ext, "Shell")
	box(shell, "SideL", -hw, 0, D, -hw + 1, W.h, -W.t, sideCol, PLASTER)
	box(shell, "SideR", hw - 1, 0, D, hw, W.h, -W.t, sideCol, PLASTER)
	box(shell, "Back", -hw, 0, D, hw, W.h, D + 1, sideCol, PLASTER)
	box(shell, "Roof", -hw + 1, W.h - 0.6, D + 1, hw - 1, W.h - 0.2, -W.t, Color3.fromRGB(92, 92, 98), Enum.Material.Concrete)
	local capCol = Color3.fromRGB(128, 127, 138)
	box(shell, "CapL", -hw - 0.1, W.h, D - 0.1, -hw + 1.1, capTop, -W.t - 0.1, capCol, PLASTER)
	box(shell, "CapR", hw - 1.1, W.h, D - 0.1, hw + 0.1, capTop, -W.t - 0.1, capCol, PLASTER)
	box(shell, "CapBack", -hw + 1.1, W.h, D - 0.1, hw - 1.1, capTop, D + 1.1, capCol, PLASTER)

	-- plinth round the bottom
	local plinthCol = Color3.fromRGB(122, 122, 128)
	local PH = M.PLINTH_H
	for _, b in ipairs({
		{ -hw - 0.12, 0, 0, hw + 0.12, PH, 0.14 }, -- front
		{ -hw - 0.12, 0, D - 0.12, -hw, PH, 0 }, -- left
		{ hw, 0, D - 0.12, hw + 0.12, PH, 0 }, -- right
		{ -hw - 0.12, 0, D - 0.12, hw + 0.12, PH, D }, -- back
	}) do
		local p = box(ext, "Plinth", b[1], b[2], b[3], b[4], b[5], b[6], plinthCol, Enum.Material.Concrete)
		p.CanCollide = false
	end

	-- painted stains: front facade (u = x + 13, v = 15 - y), both sides and the back
	local front = stainSurface(ext, "StainsFront", O * CFrame.new(0, W.h / 2, 0.012), W.w, W.h)
	local depth = -W.t - D -- side wall length (z -1.6 .. D)
	local sideL = stainSurface(ext, "StainsLeft", O * CFrame.new(-hw - 0.012, W.h / 2, (D - W.t) / 2) * CFrame.Angles(0, -math.pi / 2, 0), depth, W.h)
	local sideR = stainSurface(ext, "StainsRight", O * CFrame.new(hw + 0.012, W.h / 2, (D - W.t) / 2) * CFrame.Angles(0, math.pi / 2, 0), depth, W.h)
	local back = stainSurface(ext, "StainsBack", O * CFrame.new(0, W.h / 2, D - 0.012) * CFrame.Angles(0, math.pi, 0), W.w, W.h)

	-- rain washes from the top; over the window they stop at the housing (the frame area never gets paint)
	local housingV = W.h - (topY + 1.6) -- v of the housing top
	washes(front, rng, W.w, 16, 3, 11, function(u)
		return math.abs(u - hw) < fx + 1.2 and housingV + 0.3 or math.huge
	end)
	for _, g in ipairs({ sideL, sideR, back }) do
		local w = g.Parent.Size.X
		washes(g, rng, w, math.floor(w / 1.6), 3, 11)
		for _ = 1, math.floor(w / 1.5) do
			runDown(g, rng, rng:NextNumber(0.3, w - 0.3), TOP_V, rng:NextNumber(0.25, 0.8), rng:NextNumber(1.6, 5.9),
				rng:NextNumber() < 0.6 and C.mossDark or C.grime, rng:NextNumber(0.3, 0.55))
		end
		damp(g, rng, 0, w, W.h - PH)
	end

	-- moss on the coping: a carpet with a lip over the front edge (thicker at the corners), lumps on it, and
	-- clumps down the side copings near the front
	local moss = folder(ext, "Moss")
	mossEdge(moss, rng, O * CFrame.new(-hw + 3.2, capTop, 0.1), 6.4, 0.95)
	mossEdge(moss, rng, O * CFrame.new(hw - 3.2, capTop, 0.1), 6.4, 0.9)
	mossEdge(moss, rng, O * CFrame.new(0, capTop, 0.1), W.w - 12.8, 0.5)
	for _, sx in ipairs({ -1, 1 }) do -- side copings, front half: +X of the edge frame runs toward the front
		mossEdge(moss, rng, O * CFrame.new(sx * (hw + 0.1), capTop, -W.t - 2.4) * CFrame.Angles(0, sx * math.pi / 2, 0), 4.6, 0.8)
	end
	for _ = 1, 34 do
		local x = edgeBiased(rng, hw - 0.15)
		mossClump(moss, rng, O * CFrame.new(x, capTop, rng:NextNumber(-1.45, 0.12)), rng:NextNumber(0.4, 0.85))
	end
	for _, sx in ipairs({ -1, 1 }) do
		for _ = 1, 12 do
			local z = -W.t - (rng:NextNumber() ^ 1.8) * (depth - 0.5)
			mossClump(moss, rng, O * CFrame.new(sx * (hw - 0.5 + rng:NextNumber(-0.35, 0.5)), capTop, z), rng:NextNumber(0.35, 0.75))
		end
	end
	for _ = 1, 8 do
		mossClump(moss, rng, O * CFrame.new(rng:NextNumber(-hw + 0.5, hw - 0.5), capTop, D + rng:NextNumber(-0.05, 0.9)), rng:NextNumber(0.35, 0.7))
	end

	-- strands over the front edge, each with its stain running on down the plaster
	for i = 1, 22 do
		local x = i <= 5 and rng:NextNumber(-fx + 0.4, fx - 0.4) or edgeBiased(rng, hw - 0.3)
		local overWindow = math.abs(x) < fx + 0.5
		local len = overWindow and rng:NextNumber(0.35, 1.2) or rng:NextNumber(0.5, 2.8)
		local w = rng:NextNumber(0.22, 0.6)
		mossStrand(moss, rng, O * CFrame.new(x, W.h + 0.05, 0), w, len)
		local runLen = overWindow and housingV + 0.3 or len + rng:NextNumber(1.9, 5.2)
		runDown(front, rng, x + hw, TOP_V, w * rng:NextNumber(1.1, 1.8), runLen, rng:NextNumber() < 0.7 and C.mossDark or C.grime, rng:NextNumber(0.28, 0.45))
	end
	-- side strands near the front corners
	for _, sx in ipairs({ -1, 1 }) do
		for _ = 1, 4 do
			local z = -W.t - rng:NextNumber(0.3, 4.5)
			local cf = O * CFrame.new(sx * hw, W.h + 0.05, z) * CFrame.Angles(0, sx * math.pi / 2, 0)
			mossStrand(moss, rng, cf, rng:NextNumber(0.22, 0.5), rng:NextNumber(0.5, 2.0))
		end
	end
	-- more streaks with no strand above them (older stains)
	for _ = 1, 12 do
		local x = rng:NextNumber(-hw + 0.3, hw - 0.3)
		local len = math.abs(x) < fx + 0.5 and housingV + 0.3 or rng:NextNumber(1.6, 6.9)
		runDown(front, rng, x + hw, TOP_V, rng:NextNumber(0.2, 0.7), len, rng:NextNumber() < 0.5 and C.mossDark or C.grime, rng:NextNumber(0.4, 0.62))
	end

	-- rust bleeding from the housing ends, water stains under the counter, damp along the bottom
	for _, sx in ipairs({ -1, 1 }) do
		runDown(front, rng, hw + sx * (fx + 0.5), W.h - (topY + 0.3), 0.36, rng:NextNumber(2.6, 3.8), C.rust, 0.38)
		runDown(front, rng, hw + sx * (fx + 0.75), W.h - (topY + 0.1), 0.16, rng:NextNumber(1.2, 2.2), C.rust, 0.5)
	end
	for _ = 1, 8 do
		local x = rng:NextNumber(-fx + 0.3, fx - 0.3)
		runDown(front, rng, x + hw, W.h - (OP.y0 - 0.45), rng:NextNumber(0.2, 0.55), rng:NextNumber(0.6, 2.0), Color3.fromRGB(86, 80, 66), rng:NextNumber(0.45, 0.62))
	end
	damp(front, rng, 0, W.w, W.h - PH)
	-- moss creeping up the bottom corners
	for _, u0 in ipairs({ 0, W.w - 3.4 }) do
		for _ = 1, 4 do
			local bw, bh = rng:NextNumber(0.8, 1.8), rng:NextNumber(1.0, 2.6)
			blob(front, u0 + rng:NextNumber(0, 3.4 - bw), W.h - PH - bh + 1, bw, bh, C.moss, rng:NextNumber(0.35, 0.55), "up", 3)
		end
	end

	-- cracks from the window corners and one long one low on the left
	local crackCol = Color3.fromRGB(92, 92, 98)
	local cu, cvLow, cvHigh = fx + 0.05, W.h - (OP.y0 - 0.3), W.h - (topY + 1.55)
	crack(front, rng, hw - cu, cvLow, Vector2.new(-1, 0.8), 1.9, crackCol, 0.7)
	crack(front, rng, hw + cu, cvLow, Vector2.new(1, 0.9), 1.5, crackCol)
	crack(front, rng, hw - cu, cvHigh, Vector2.new(-1, -0.6), 1.4, crackCol)
	crack(front, rng, hw + cu, cvHigh, Vector2.new(1, -0.5), 1.8, crackCol, -0.8)
	crack(front, rng, 2.2, W.h - PH, Vector2.new(0.25, -1), 3.2, crackCol, 0.9)
	crack(front, rng, W.w - 4.6, W.h - PH, Vector2.new(-0.3, -1), 2.2, crackCol)

	-- plaster flaked off down to the brick
	local bricks = folder(ext, "Bricks")
	brickPatch(bricks, rng, front, 10.2, 2.3, 2.3, 1.05)
	brickPatch(bricks, rng, front, -10.0, 1.9, 1.7, 0.8)
	brickPatch(bricks, rng, front, 8.7, 8.3, 1.3, 0.75)

	-- downpipe on the right: outlet through the parapet, hopper, pipe with brackets, shoe, puddle
	local pipe = folder(ext, "Downpipe")
	local PX, PZ = hw - 0.75, 0.32
	local metal, metalCol = Enum.Material.Metal, C.pipe
	cyl(pipe, "Outlet", 1.0, 0.3, O * CFrame.new(PX, W.h - 0.45, 0.1) * CFrame.Angles(0, math.rad(90), 0), metalCol, metal)
	box(pipe, "Hopper", PX - 0.42, W.h - 1.25, PZ - 0.2, PX + 0.42, W.h - 0.55, PZ + 0.48, metalCol, Enum.Material.CorrodedMetal)
	box(pipe, "HopperNeck", PX - 0.26, W.h - 1.6, PZ - 0.14, PX + 0.26, W.h - 1.25, PZ + 0.3, metalCol, metal)
	local pTop, pBot = W.h - 1.6, 0.75
	cyl(pipe, "Pipe", pTop - pBot, 0.36, O * CFrame.new(PX, (pTop + pBot) / 2, PZ) * CFrame.Angles(0, 0, math.rad(90)), metalCol, metal)
	for _, y in ipairs({ 2.4, 5.9, 9.4, 12.6 }) do
		box(pipe, "Bracket", PX - 0.24, y - 0.08, PZ - 0.24, PX + 0.24, y + 0.08, PZ + 0.24, Color3.fromRGB(70, 72, 76), Enum.Material.CorrodedMetal)
		box(pipe, "Strap", PX - 0.06, y - 0.06, 0, PX + 0.06, y + 0.06, PZ - 0.2, Color3.fromRGB(70, 72, 76), Enum.Material.CorrodedMetal)
		runDown(front, rng, PX + hw, W.h - y, rng:NextNumber(0.3, 0.5), rng:NextNumber(1.0, 2.4), C.rust, 0.42)
	end
	cyl(pipe, "Shoe", 0.7, 0.36, O * CFrame.new(PX, pBot - 0.2, PZ + 0.2) * CFrame.Angles(math.rad(-45), 0, 0) * CFrame.Angles(0, 0, math.rad(90)), metalCol, metal)
	runDown(front, rng, PX + hw, 0.2, 0.7, W.h - PH - 0.2, C.mossDark, 0.55) -- wet line behind the pipe
	cyl(pipe, "Puddle", 0.04, 2.0, O * CFrame.new(PX - 0.2, 0.07, 1.25) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(52, 58, 56), Enum.Material.Glass, { Transparency = 0.25, Reflectance = 0.15 })
	for _, p in ipairs(pipe:GetDescendants()) do if p:IsA("BasePart") then noTouch(p) end end

	-- moss mats on the ground at the corners and by the pipe
	-- (each mat = several small overlapping pads of mixed greens, so the outline is ragged)
	for _, at in ipairs({ { -hw + 0.7, 0.55, 1.6 }, { -hw - 0.45, -1.1, 1.3 }, { -hw + 2.2, 0.45, 0.9 }, { hw - 1.7, 0.55, 1.3 }, { hw + 0.45, -0.8, 1.2 }, { hw - 0.3, 1.8, 0.8 } }) do
		local groundY = at[2] > 0 and 0.05 or 0 -- the slab in front, the baseplate beside the shed
		for _ = 1, rng:NextInteger(4, 7) do
			local d = at[3] * rng:NextNumber(0.3, 0.6)
			local off = Vector3.new(rng:NextNumber(-0.5, 0.5) * at[3], 0, rng:NextNumber(-0.35, 0.35) * at[3])
			local th = rng:NextNumber(0.04, 0.12)
			local mat = cyl(moss, "MossMat", th, d, O * CFrame.new(Vector3.new(at[1], groundY + th / 2 - 0.01, at[2]) + off) * CFrame.Angles(0, 0, math.rad(90)), mossColor(rng), Enum.Material.Grass)
			noTouch(mat)
		end
	end

	-- weeds along the foot of the wall and a couple up on the coping corners (store grass mesh)
	local tuftSrc = Q:FindFirstChild("GrassTufts")
	local tuft = tuftSrc and tuftSrc:FindFirstChildWhichIsA("MeshPart", true)
	if tuft then
		local weeds = folder(ext, "Weeds")
		local function weed(cf, size)
			local g = tuft:Clone()
			g.Name = "Weed"
			g.Anchored = true
			noTouch(g)
			g.Size = size
			g.CFrame = cf * CFrame.new(0, size.Y / 2, 0)
			g.Parent = weeds
		end
		-- { x, length, height }: thick at the corners, sparse along the middle
		for _, d in ipairs({
			{ -12.5, 2.6, 1.3 }, { -11.0, 1.8, 0.9 }, { -9.6, 1.2, 0.7 }, { -7.8, 0.9, 0.55 }, { -4.6, 1.0, 0.6 },
			{ -1.2, 0.8, 0.45 }, { 2.8, 1.1, 0.6 }, { 5.6, 0.9, 0.5 }, { 8.1, 1.4, 0.75 }, { 9.9, 1.9, 0.95 },
			{ 11.6, 2.4, 1.25 }, { 13.0, 1.6, 1.0 },
		}) do
			local dz = rng:NextNumber(0.9, 1.3)
			local yaw = (rng:NextNumber() < 0.5 and 0 or math.pi) + rng:NextNumber(-0.15, 0.15)
			weed(O * CFrame.new(d[1], 0.05, 0.14 + dz / 2) * CFrame.Angles(0, yaw, 0), Vector3.new(d[2], d[3], dz))
		end
		for _, sx in ipairs({ -1, 1 }) do
			for _, z in ipairs({ -0.9, -2.6, -4.6, -8.5, -11.2 }) do
				local len = rng:NextNumber(1.2, 2.6)
				weed(O * CFrame.new(sx * (hw + 0.6), 0, z) * CFrame.Angles(0, math.pi / 2 + rng:NextNumber(-0.15, 0.15), 0), Vector3.new(len, rng:NextNumber(0.6, 1.2), 1.0))
			end
		end
		weed(O * CFrame.new(-hw + 0.7, capTop - 0.05, -0.8), Vector3.new(1.1, 0.6, 0.9))
		weed(O * CFrame.new(hw - 0.8, capTop - 0.05, -1.2), Vector3.new(0.9, 0.5, 0.8))
	end
end

-- ------------------------------------------------------------------ build
function M.Build()
	-- require() is cached for the whole Studio session, so an edited Config would be ignored: read it fresh
	local cfgMod = RS:WaitForChild("ShedShop"):WaitForChild("Config")
	local okCfg, Config = pcall(function() return loadstring(cfgMod.Source)() end)
	if not okCfg or type(Config) ~= "table" then Config = require(cfgMod) end
	local Q = SS:WaitForChild("Quarantine")
	local old = workspace:FindFirstChild("ShedShop")
	if old then old:Destroy() end
	local shop = Instance.new("Model")
	shop.Name = "ShedShop"
	local O = M.ORIGIN
	local W, OP, R = M.WALL, M.OPEN, M.ROOM

	local root = part(shop, "Root", Vector3.new(1, 1, 1), O * CFrame.new(0, 0.5, 0), C.wall, nil, { Transparency = 1 })
	noTouch(root)
	shop.PrimaryPart = root

	-- ground slab in front + the wall (4 pieces round the opening)
	box(shop, "Ground", -W.w / 2 - 2, -0.15, 0, W.w / 2 + 2, 0.05, 24, C.ground, Enum.Material.Concrete)
	local wall = folder(shop, "Wall")
	local fx = OP.x + 0.7 -- outer edge of the frame posts
	local topY = OP.y1 + 0.5 -- top of the frame beam
	box(wall, "Below", -W.w / 2, 0, -W.t, W.w / 2, OP.y0 - 0.3, 0, C.wall, PLASTER)
	box(wall, "Above", -W.w / 2, topY, -W.t, W.w / 2, W.h, 0, C.wall, PLASTER)
	box(wall, "Left", -W.w / 2, OP.y0 - 0.3, -W.t, -fx, topY, 0, C.wall, PLASTER)
	box(wall, "Right", fx, OP.y0 - 0.3, -W.t, W.w / 2, topY, 0, C.wall, PLASTER)
	box(wall, "Cap", -W.w / 2 - 0.1, W.h, -W.t - 0.1, W.w / 2 + 0.1, W.h + 0.25, 0.1, Color3.fromRGB(128, 127, 138), PLASTER)

	-- window frame + shutter housing
	local frame = folder(shop, "Frame")
	box(frame, "PostL", -fx, OP.y0, -0.25, -OP.x, OP.y1, 0.35, C.trim, Enum.Material.SmoothPlastic)
	box(frame, "PostR", OP.x, OP.y0, -0.25, fx, OP.y1, 0.35, C.trim, Enum.Material.SmoothPlastic)
	box(frame, "Beam", -fx, OP.y1, -0.25, fx, topY, 0.35, C.trim, Enum.Material.SmoothPlastic)
	box(frame, "HousingBack", -fx - 0.3, topY, 0, fx + 0.3, topY + 1.5, 0.45, C.trim, Enum.Material.SmoothPlastic)
	local tube = cyl(frame, "HousingTube", fx * 2 + 0.6, 1.5, O * CFrame.new(0, topY + 0.75, 0.45), C.trim, Enum.Material.SmoothPlastic)
	for _, sx in ipairs({ -1, 1 }) do
		cyl(frame, "HousingCap", 0.12, 1.56, O * CFrame.new(sx * (fx + 0.32), topY + 0.75, 0.45), Color3.fromRGB(196, 195, 189), Enum.Material.SmoothPlastic)
	end
	box(frame, "HousingTop", -fx - 0.3, topY + 0.75, 0, fx + 0.3, topY + 1.5, 0.45, C.trim, Enum.Material.SmoothPlastic)
	local shutterSound = Instance.new("Sound")
	shutterSound.Name = "ShutterSound"
	shutterSound.SoundId = "rbxassetid://" .. Config.Sounds.Shutter
	shutterSound.Volume = 0.6
	shutterSound.RollOffMinDistance = 10
	shutterSound.RollOffMaxDistance = 90
	shutterSound.RollOffMode = Enum.RollOffMode.InverseTapered
	shutterSound.Parent = tube

	-- shutter slats (closed). The client rolls them up into the housing.
	local shutter = folder(shop, "Shutter")
	local sh = (OP.y1 - OP.y0) / M.SLATS
	for i = 1, M.SLATS do
		local y = OP.y0 + sh * (i - 0.5)
		local s = part(shutter, string.format("Slat%02d", i), Vector3.new(OP.x * 2 - 0.04, sh - 0.05, 0.14),
			O * CFrame.new(0, y, 0.12), C.slat, Enum.Material.Metal)
		s:SetAttribute("BaseY", y)
		local groove = part(s, "Groove", Vector3.new(OP.x * 2 - 0.06, 0.05, 0.1), O * CFrame.new(0, y - sh / 2, 0.1), C.slatDark, Enum.Material.Metal)
		groove:SetAttribute("Offset", -sh / 2)
		noTouch(groove)
	end
	local bar = part(shutter, "BottomBar", Vector3.new(OP.x * 2 - 0.04, 0.22, 0.24), O * CFrame.new(0, OP.y0 + 0.11, 0.12), C.slatDark, Enum.Material.Metal)
	bar:SetAttribute("BaseY", OP.y0 + 0.11)
	local handle = part(bar, "Handle", Vector3.new(0.9, 0.1, 0.12), O * CFrame.new(0, OP.y0 + 0.16, 0.28), Color3.fromRGB(70, 70, 72), Enum.Material.Metal)
	handle:SetAttribute("Offset", 0.05)
	noTouch(handle)
	shutter:SetAttribute("Height", OP.y1 - OP.y0)
	shutter:SetAttribute("Top", OP.y1)
	-- invisible pane in the opening: you can't climb over the counter into the room (camera rays ignore it)
	local barrier = box(shop, "Barrier", -OP.x, OP.y0, -0.32, OP.x, OP.y1, -0.22, C.wall, nil, { Transparency = 1 })
	barrier.CanQuery, barrier.CanTouch, barrier.CastShadow = false, false, false

	-- counter (wood top across the opening, sticking out front) + cabinet inside
	local counter = folder(shop, "Counter")
	box(counter, "Top", -fx, OP.y0 - 0.3, M.COUNTER_BACK, fx, OP.y0, 0.75, C.wood, Enum.Material.Wood)
	box(counter, "Edge", -fx, OP.y0 - 0.42, 0.62, fx, OP.y0 - 0.3, 0.75, C.woodDark, Enum.Material.Wood)
	box(counter, "Cabinet", -R.x, R.floor, M.COUNTER_BACK, R.x, OP.y0 - 0.3, -W.t, C.woodDark, Enum.Material.Wood)

	-- room behind the window
	local room = folder(shop, "Room")
	box(room, "Floor", -R.x - 0.4, 0, R.z, R.x + 0.4, R.floor, -W.t, C.woodDark, Enum.Material.WoodPlanks)
	box(room, "Ceiling", -R.x - 0.4, R.ceil, R.z - 0.4, R.x + 0.4, R.ceil + 0.4, -W.t, C.navyDark, PLASTER)
	box(room, "SideL", -R.x - 0.4, 0, R.z - 0.4, -R.x, R.ceil, -W.t, C.tan, PLASTER)
	box(room, "SideR", R.x, 0, R.z - 0.4, R.x + 0.4, R.ceil, -W.t, C.tan, PLASTER)
	-- back wall in bands (slate low, navy, tan behind the TV, navy top)
	local bands = { { 0, 4.9, C.slate }, { 4.9, 7.3, C.navy }, { 7.3, 9.6, C.tan }, { 9.6, R.ceil, C.navyDark } }
	for i, b in ipairs(bands) do
		box(room, "Back" .. i, -R.x, b[1], R.z - 0.4, R.x, b[2], R.z, b[3], PLASTER)
	end

	-- shelves: diamond plate with a front lip and brackets
	local shelves = folder(shop, "Shelves")
	for i, y in ipairs({ 5.0, 7.3, 9.6 }) do
		box(shelves, "Shelf" .. i, -R.x, y - 0.14, R.z, R.x, y, R.z + 1.7, C.steel, Enum.Material.DiamondPlate)
		box(shelves, "Lip" .. i, -R.x, y - 0.3, R.z + 1.7, R.x, y + 0.08, R.z + 1.8, C.steel, Enum.Material.DiamondPlate)
		for _, x in ipairs({ -R.x + 0.6, 0, R.x - 0.6 }) do
			box(shelves, "Bracket", x - 0.06, y - 0.7, R.z, x + 0.06, y - 0.14, R.z + 1.2, Color3.fromRGB(60, 62, 68), Enum.Material.Metal)
		end
	end

	-- props
	local props = folder(shop, "Props")
	-- old TV on the middle shelf, left: wide (about 1.6:1), grey screen on the left, knob strip on
	-- the right, so it is built from parts (the store CRT is boxy)
	local tv = folder(props, "TV")
	local tvCF = O * CFrame.new(-2.85, 7.3 + 0.86, R.z + 1.0)
	part(tv, "Body", Vector3.new(2.7, 1.72, 1.5), tvCF, Color3.fromRGB(58, 58, 60), Enum.Material.SmoothPlastic)
	part(tv, "Bezel", Vector3.new(2.06, 1.46, 0.06), tvCF * CFrame.new(-0.25, 0, 0.76), Color3.fromRGB(38, 38, 40), Enum.Material.SmoothPlastic)
	local screen = part(tv, "Screen", Vector3.new(1.86, 1.28, 0.06), tvCF * CFrame.new(-0.25, 0, 0.79), Color3.fromRGB(150, 158, 156), Enum.Material.Neon, { Transparency = 0.05 })
	part(tv, "Glare", Vector3.new(0.05, 0.5, 0.5), tvCF * CFrame.new(-0.5, 0.12, 0.81) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(235, 240, 236), Enum.Material.Neon, { Shape = Enum.PartType.Cylinder, Transparency = 0.35 })
	part(tv, "Panel", Vector3.new(0.42, 1.46, 0.04), tvCF * CFrame.new(1.04, 0, 0.76), Color3.fromRGB(46, 46, 48), Enum.Material.SmoothPlastic)
	for i, y in ipairs({ 0.38, 0.02 }) do
		cyl(tv, "Knob" .. i, 0.1, 0.2, tvCF * CFrame.new(1.04, y, 0.8) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(150, 150, 150), Enum.Material.Metal)
	end
	part(tv, "Speaker", Vector3.new(0.3, 0.3, 0.04), tvCF * CFrame.new(1.04, -0.45, 0.78), Color3.fromRGB(30, 30, 30), Enum.Material.Fabric)
	local sl = Instance.new("SurfaceLight")
	sl.Face = Enum.NormalId.Front
	sl.Color = Color3.fromRGB(210, 230, 225)
	sl.Brightness = 0.7
	sl.Range = 7
	sl.Angle = 80
	sl.Parent = screen
	screen.CFrame = screen.CFrame * CFrame.Angles(0, math.pi, 0) -- Front face (-Z) out toward the window
	for _, p in ipairs(tv:GetDescendants()) do if p:IsA("BasePart") then noTouch(p) end end
	syringe(props, "ShelfSyringe", O * CFrame.new(2.3, 7.3 + 0.14, R.z + 0.8) * CFrame.Angles(0, math.rad(-6), 0), 0.75)
	crate(props, "CrateLow", O * CFrame.new(4.8, R.floor + 0.95, -6.6), Vector3.new(2.5, 1.9, 1.8))
	crate(props, "CrateTop", O * CFrame.new(4.7, R.floor + 1.9 + 0.7, -6.7) * CFrame.Angles(0, math.rad(8), 0), Vector3.new(1.9, 1.4, 1.5))
	local regSrc = Q:FindFirstChild("CashRegister")
	if regSrc then
		local reg = regSrc:Clone()
		reg.Name = "Till"
		for _, d in ipairs(reg:GetDescendants()) do
			if d:IsA("LuaSourceContainer") then d:Destroy() end
			if d:IsA("BasePart") then d.Anchored = true; noTouch(d) end
		end
		local _, s = reg:GetBoundingBox()
		reg:PivotTo(O * CFrame.new(-4.3, OP.y0 + s.Y / 2, -1.2) * CFrame.Angles(0, math.rad(12), 0))
		reg.Parent = props
	end
	-- ceiling lamp
	local lamp = folder(props, "Lamp")
	cyl(lamp, "Cord", 0.5, 0.06, O * CFrame.new(0, R.ceil - 0.25, -5) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(30, 30, 30))
	cyl(lamp, "Shade", 0.28, 0.9, O * CFrame.new(0, R.ceil - 0.6, -5) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(60, 58, 54), Enum.Material.Metal)
	local bulb = part(lamp, "Bulb", Vector3.new(0.5, 0.5, 0.5), O * CFrame.new(0, R.ceil - 0.82, -5), Color3.fromRGB(255, 226, 150), Enum.Material.Neon, { Shape = Enum.PartType.Ball })
	local pl = Instance.new("PointLight")
	pl.Color = Color3.fromRGB(255, 214, 160)
	pl.Brightness = 0.9
	pl.Range = 14
	pl.Shadows = true
	pl.Parent = bulb
	for _, p in ipairs(lamp:GetDescendants()) do if p:IsA("BasePart") then noTouch(p) end end

	-- hanging ivy (store mesh, Ivy_A) from the top corners
	local ivySrc = Q:FindFirstChild("Ivy_A")
	local ivyMesh = ivySrc and ivySrc:FindFirstChildWhichIsA("MeshPart", true)
	if ivyMesh then
		local ivy = folder(shop, "Ivy")
		-- { x centre, width, height, z, yaw }: left strands to ~80% down the wall (past the
		-- counter), right clump to ~40-50% down
		for i, d in ipairs({
			-- left: a dense curtain from the corner to the window, long strands past the counter
			{ -10.4, 5.4, 12.2, 0.3, 0 }, { -12.0, 3.2, 10.6, 0.46, 180 }, { -8.2, 3.6, 9.6, 0.52, 0 },
			{ -9.4, 4.6, 6.0, 0.62, 180 }, { -11.2, 4.0, 4.6, 0.7, 0 }, { -8.4, 2.4, 11.0, 0.4, 180 },
			-- right: a clump over the corner, hanging about half way
			{ 10.2, 5.6, 6.4, 0.34, 0 }, { 11.8, 2.8, 7.6, 0.5, 180 }, { 8.6, 3.2, 4.8, 0.58, 180 }, { 10.6, 4.4, 3.6, 0.66, 0 },
		}) do
			local v = ivyMesh:Clone()
			v.Name = "Ivy" .. i
			v.Anchored = true
			noTouch(v)
			v.Size = Vector3.new(d[2], d[3], ivyMesh.Size.Z * 1.3)
			v.CFrame = O * CFrame.new(d[1], W.h - d[3] / 2 + 0.2, d[4]) * CFrame.Angles(0, math.rad(d[5]), 0)
			v.Parent = ivy
		end
	end

	-- weathered exterior: shed body, moss, stains, cracks, bricks, downpipe, weeds
	exterior(shop, Q)

	-- prompt + camera point
	local promptAtt = Instance.new("Attachment")
	promptAtt.Name = "PromptAtt"
	promptAtt.CFrame = root.CFrame:ToObjectSpace(O * CFrame.new(0, OP.y0 + 0.9, 0.5))
	promptAtt.Parent = root
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "EnterPrompt"
	prompt.ActionText = Config.Prompt.Text
	prompt.ObjectText = ""
	prompt.KeyboardKeyCode = Config.Prompt.Key
	prompt.GamepadKeyCode = Config.Prompt.Gamepad
	prompt.MaxActivationDistance = Config.Prompt.Distance
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.Enabled = false
	prompt.Parent = promptAtt
	local camAtt = Instance.new("Attachment")
	camAtt.Name = "CamPoint"
	local camPos = Vector3.new(0, R.floor + 4.65, 1.0)
	camAtt.CFrame = root.CFrame:ToObjectSpace(O * CFrame.lookAt(camPos, Vector3.new(0, R.floor + 4.3, -4.0)))
	camAtt.Parent = root
	local front = Instance.new("Attachment")
	front.Name = "CounterFront"
	front.CFrame = root.CFrame:ToObjectSpace(O * CFrame.new(0, 3, 1))
	front.Parent = root

	shop:SetAttribute("Open", false)
	pcall(function() shop.ModelStreamingMode = Enum.ModelStreamingMode.Atomic end) -- arrives whole with streaming on
	shop.Parent = workspace

	-- faces + keeper
	local faces = {}
	for k, id in pairs(Config.Faces) do faces[k] = faceTexture(id) end
	keeper(shop, Config, faces)

	-- ReplicatedStorage assets: faces, item icon models, remote
	local rs = RS:FindFirstChild("ShedShop")
	for _, n in ipairs({ "Faces", "Icons" }) do
		local f = rs:FindFirstChild(n)
		if f then f:Destroy() end
	end
	local fF = folder(rs, "Faces")
	for k, tex in pairs(faces) do
		local v = Instance.new("StringValue")
		v.Name = k
		v.Value = tex or ""
		v.Parent = fF
	end
	local icons = folder(rs, "Icons")
	syringe(icons, "Syringe", CFrame.new(), 1)
	-- store pistol (Quarantine.Pistol = Model > Tool "Pistol"): only its 3 visible mesh parts are used; its own
	-- scripts welded them at run time, so the tool below gets WeldConstraints instead
	local pSrc = Q:FindFirstChild("Pistol")
	pSrc = pSrc and (pSrc:IsA("Tool") and pSrc or pSrc:FindFirstChildWhichIsA("Tool", true))
	local KEEP = { Handle = true, Body = true, Mag = true }
	if pSrc then
		local pm = Instance.new("Model")
		pm.Name = "Pistol"
		for _, d in ipairs(pSrc:GetChildren()) do
			if d:IsA("BasePart") and KEEP[d.Name] then
				local c = d:Clone()
				for _, x in ipairs(c:GetChildren()) do
					if not (x:IsA("DataModelMesh") or x:IsA("Decal") or x:IsA("Texture") or x:IsA("SurfaceAppearance")) then x:Destroy() end
				end
				c.Anchored = true
				noTouch(c)
				c.Parent = pm
			end
		end
		pm.Parent = icons
	end
	if not rs:FindFirstChild("Remote") then
		local r = Instance.new("RemoteFunction")
		r.Name = "Remote"
		r.Parent = rs
	end

	-- tools handed out on a buy (the bought syringe lands in the hotbar and is held upright in the hand)
	local ss = SS:FindFirstChild("ShedShop") or Instance.new("Folder")
	ss.Name = "ShedShop"
	ss.Parent = SS
	local oldTools = ss:FindFirstChild("Tools")
	if oldTools then oldTools:Destroy() end
	local tools = Instance.new("Folder")
	tools.Name = "Tools"
	tools.Parent = ss
	local function toTool(model, name, id, handle, grip)
		local tool = Instance.new("Tool")
		tool.Name = name
		tool.CanBeDropped = false
		tool.RequiresHandle = true
		tool:SetAttribute("ShedItem", id)
		handle.Name = "Handle"
		for _, p in ipairs(model:GetDescendants()) do
			if p:IsA("BasePart") then
				p.Anchored = false
				p.Massless = true
				p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
				if p ~= handle then
					local w = Instance.new("WeldConstraint")
					w.Part0, w.Part1 = handle, p
					w.Parent = p
				end
			end
		end
		for _, c in ipairs(model:GetChildren()) do c.Parent = tool end
		model:Destroy()
		tool.Grip = grip or CFrame.identity
		tool.Parent = tools
		return tool
	end
	-- the syringe runs along the Handle's X; Grip yaw -90 points Handle +X down the arm, so the yellow end is on top
	-- and it stands upright in the hand
	local syr = syringe(workspace, "SyringeTool", CFrame.identity, 0.62)
	toTool(syr, "Syringe", "Syringe", syr:FindFirstChild("Barrel"), CFrame.Angles(0, math.rad(-90), 0))
	if pSrc then
		local pm = Instance.new("Model")
		for _, d in ipairs(pSrc:GetChildren()) do
			if d:IsA("BasePart") and KEEP[d.Name] then
				local c = d:Clone()
				for _, x in ipairs(c:GetChildren()) do
					if not (x:IsA("DataModelMesh") or x:IsA("Decal") or x:IsA("Texture") or x:IsA("SurfaceAppearance")) then x:Destroy() end
				end
				c.Parent = pm
			end
		end
		toTool(pm, "Pistol", "Pistol", pm:FindFirstChild("Handle"), pSrc.Grip)
	end

	local n = 0
	for _, d in ipairs(shop:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
	return n
end

return M
