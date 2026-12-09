-- ServerStorage.FarmerStallBuild (Edit time): builds workspace.FarmerStall (studded grass pad, market stall with a
-- red/white awning, SELL STUFF sign, Jeff) + ServerStorage.FarmerStall.Crops (crop tool templates) + the remote.
--   loadstring(ServerStorage.FarmerStallBuild.Source)().Build()
-- Local frame: origin = ground under the middle of the counter front, +Z = toward the customer / spawn.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local M = {}
M.ORIGIN = CFrame.new(0, 0, -26) -- spawn is at the world origin, the stall faces it
M.STUD = "rbxassetid://6348166067" -- 2022 square stud tile (opaque, tinted by Texture.Color3)

local C = {
	grass = Color3.fromRGB(76, 176, 46),
	wood = Color3.fromRGB(110, 78, 60),
	woodDark = Color3.fromRGB(86, 60, 46),
	counter = Color3.fromRGB(108, 106, 112),
	red = Color3.fromRGB(222, 14, 22),
	white = Color3.fromRGB(232, 232, 232),
}

local ALL = Enum.NormalId:GetEnumItems()

local function part(parent, name, size, cf, color, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props then for k, v in pairs(props) do p[k] = v end end
	p.Parent = parent
	return p
end

-- stud tile on the given faces (default all), tinted to the part colour, 1 tile per stud
local function studs(p, faces, tile)
	for _, f in ipairs(faces or ALL) do
		local t = Instance.new("Texture")
		t.Name = "Studs"
		t.Texture = M.STUD
		t.Face = f
		t.StudsPerTileU = tile or 1
		t.StudsPerTileV = tile or 1
		t.Color3 = p.Color
		t.Parent = p
	end
	return p
end

-- studded box from local min/max corners
local function box(parent, name, x0, y0, z0, x1, y1, z1, color, faces)
	local size = Vector3.new(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0))
	local c = Vector3.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	return studs(part(parent, name, size, M.ORIGIN * CFrame.new(c), color), faces)
end

local function folder(parent, name)
	local f = Instance.new(parent:IsA("Model") and "Model" or "Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- ------------------------------------------------------------------ Jeff (R6, catalog outfit)
local function faceTexture(assetId)
	local ok, model = pcall(function() return game:GetService("InsertService"):LoadAsset(assetId) end)
	if not ok or not model then return nil end
	local d = model:IsA("Decal") and model or model:FindFirstChildWhichIsA("Decal", true)
	local tex = d and d.Texture
	model:Destroy()
	return tex
end

local function jeff(parent, Config)
	local N = Config.Npc
	local desc = Instance.new("HumanoidDescription")
	desc.Shirt = N.Shirt
	desc.Pants = N.Pants
	desc.Face = N.Face
	desc.HatAccessory = tostring(N.Hat)
	desc.FaceAccessory = tostring(N.Beard)
	for _, k in ipairs({ "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" }) do
		desc[k] = N.Skin
	end
	local m = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
	m.Name = N.Name
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("LuaSourceContainer") then d:Destroy() end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	local hrp = m:FindFirstChild("HumanoidRootPart")
	-- behind the counter facing the customer at +Z (a CFrame looks down -Z, so turn it round); the generated rig's
	-- pivot is its Head, so place it by the root part
	local want = M.ORIGIN * CFrame.new(0, 3, -1.7) * CFrame.Angles(0, math.pi, 0)
	m:PivotTo(want * (hrp.CFrame:Inverse() * m:GetPivot()))
	-- accessory handles are not moved by their welds in Edit: snap them onto the head first
	for _, w in ipairs(m:GetDescendants()) do
		if w:IsA("Weld") and w.Name == "AccessoryWeld" and w.Part0 and w.Part1 then
			if w.Parent == w.Part0 then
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
			if p.Parent:IsA("Accessory") then p.CanTouch, p.CanQuery, p.Massless = false, false, true end
		end
	end
	local face = m.Head:FindFirstChild("face")
	local tex = faceTexture(N.Face)
	if face and tex then face.Texture = tex end
	-- "E  Jeff  Talk" at his chest
	local att = Instance.new("Attachment")
	att.Name = "PromptAtt"
	att.Position = Vector3.new(0, 0.2, 0)
	att.Parent = m:FindFirstChild("Torso")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TalkPrompt"
	prompt.ActionText = Config.Prompt.Action
	prompt.ObjectText = N.Name
	prompt.KeyboardKeyCode = Config.Prompt.Key
	prompt.GamepadKeyCode = Config.Prompt.Gamepad
	prompt.MaxActivationDistance = Config.Prompt.Distance
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.Parent = att
	m.Parent = parent
	return m
end

-- ------------------------------------------------------------------ crop tools (built from parts, held upright)
local function cropTool(name, parts, grip)
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Grip = grip or CFrame.new(0, -0.2, 0)
	tool:SetAttribute("Crop", name)
	local handle
	for i, d in ipairs(parts) do
		local p = Instance.new("Part")
		p.Name = i == 1 and "Handle" or d.name or "Part"
		p.Size = d.size
		p.Color = d.color
		p.Material = d.mat or Enum.Material.SmoothPlastic
		if d.shape then p.Shape = d.shape end
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
		p.CFrame = d.cf
		p.Parent = tool
		if i == 1 then
			handle = p
		else
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = handle, p
			w.Parent = p
		end
	end
	return tool
end

local function crops(parent)
	local green, dark = Color3.fromRGB(70, 160, 52), Color3.fromRGB(52, 120, 40)
	local Y90 = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis X -> Y
	local list = {
		cropTool("Carrot", {
			{ size = Vector3.new(1.1, 0.42, 0.42), cf = CFrame.new(0, 0, 0) * Y90, color = Color3.fromRGB(240, 128, 28), shape = Enum.PartType.Cylinder },
			{ size = Vector3.new(0.5, 0.3, 0.3), cf = CFrame.new(0, -0.68, 0) * Y90, color = Color3.fromRGB(232, 118, 24), shape = Enum.PartType.Cylinder },
			{ size = Vector3.new(0.2, 0.2, 0.2), cf = CFrame.new(0, -0.95, 0), color = Color3.fromRGB(224, 110, 22), shape = Enum.PartType.Ball },
			{ size = Vector3.new(0.1, 0.7, 0.24), cf = CFrame.new(0.08, 0.85, 0) * CFrame.Angles(0, 0, math.rad(-14)), color = green },
			{ size = Vector3.new(0.1, 0.8, 0.24), cf = CFrame.new(-0.08, 0.9, 0) * CFrame.Angles(0, 0, math.rad(12)), color = dark },
			{ size = Vector3.new(0.24, 0.65, 0.1), cf = CFrame.new(0, 0.82, 0.06) * CFrame.Angles(math.rad(14), 0, 0), color = green },
		}, CFrame.new(0, -0.1, 0)),
		cropTool("Tomato", {
			{ size = Vector3.new(0.95, 0.95, 0.95), cf = CFrame.new(), color = Color3.fromRGB(224, 36, 30), shape = Enum.PartType.Ball },
			{ size = Vector3.new(0.7, 0.06, 0.16), cf = CFrame.new(0, 0.46, 0), color = green },
			{ size = Vector3.new(0.16, 0.06, 0.7), cf = CFrame.new(0, 0.46, 0), color = green },
			{ size = Vector3.new(0.2, 0.08, 0.08), cf = CFrame.new(0, 0.55, 0) * Y90, color = dark, shape = Enum.PartType.Cylinder },
		}, CFrame.new(0, -0.1, 0)),
		cropTool("Corn", {
			{ size = Vector3.new(1.3, 0.5, 0.5), cf = CFrame.new(0, 0.1, 0) * Y90, color = Color3.fromRGB(246, 204, 52), shape = Enum.PartType.Cylinder, mat = Enum.Material.Pebble },
			{ size = Vector3.new(0.12, 1.2, 0.46), cf = CFrame.new(0.26, -0.05, 0) * CFrame.Angles(0, 0, math.rad(-8)), color = green },
			{ size = Vector3.new(0.12, 1.1, 0.46), cf = CFrame.new(-0.26, -0.08, 0) * CFrame.Angles(0, 0, math.rad(8)), color = dark },
			{ size = Vector3.new(0.4, 0.16, 0.16), cf = CFrame.new(0, -0.62, 0) * Y90, color = Color3.fromRGB(120, 150, 70), shape = Enum.PartType.Cylinder },
		}, CFrame.new(0, 0.2, 0)),
		-- pumpkin: a centre ball with four lobes round it reads as the ribbed, squat shape
		cropTool("Pumpkin", {
			{ size = Vector3.new(1.4, 1.4, 1.4), cf = CFrame.new(), color = Color3.fromRGB(236, 120, 22), shape = Enum.PartType.Ball },
			{ size = Vector3.new(1.15, 1.15, 1.15), cf = CFrame.new(0.42, -0.08, 0), color = Color3.fromRGB(226, 110, 18), shape = Enum.PartType.Ball },
			{ size = Vector3.new(1.15, 1.15, 1.15), cf = CFrame.new(-0.42, -0.08, 0), color = Color3.fromRGB(226, 110, 18), shape = Enum.PartType.Ball },
			{ size = Vector3.new(1.15, 1.15, 1.15), cf = CFrame.new(0, -0.08, 0.42), color = Color3.fromRGB(230, 114, 20), shape = Enum.PartType.Ball },
			{ size = Vector3.new(1.15, 1.15, 1.15), cf = CFrame.new(0, -0.08, -0.42), color = Color3.fromRGB(230, 114, 20), shape = Enum.PartType.Ball },
			{ size = Vector3.new(0.4, 0.18, 0.18), cf = CFrame.new(0, 0.78, 0) * Y90, color = Color3.fromRGB(96, 120, 50), shape = Enum.PartType.Cylinder },
		}, CFrame.new(0, -0.3, 0)),
	}
	for _, t in ipairs(list) do t.Parent = parent end
end

-- ------------------------------------------------------------------ build
function M.Build()
	-- require() is cached for the whole Studio session, so an edited Config would be ignored: read it fresh
	local cfgMod = RS:WaitForChild("FarmerStall"):WaitForChild("Config")
	local okCfg, Config = pcall(function() return loadstring(cfgMod.Source)() end)
	if not okCfg or type(Config) ~= "table" then Config = require(cfgMod) end

	local old = workspace:FindFirstChild("FarmerStall")
	if old then old:Destroy() end
	local stall = Instance.new("Model")
	stall.Name = "FarmerStall"
	local O = M.ORIGIN

	-- studded grass pad
	local pad = part(stall, "Pad", Vector3.new(44, 0.2, 40), O * CFrame.new(0, -0.05, 6), C.grass)
	studs(pad, { Enum.NormalId.Top })
	stall.PrimaryPart = pad

	-- frame: 4 studded posts, back ones taller so the awning slopes to the front
	local frame = folder(stall, "Frame")
	local PX, FZ, BZ = 4.1, 1.0, -3.2
	local FRONT_TOP, BACK_TOP = 8.0, 9.0
	for _, sx in ipairs({ -1, 1 }) do
		box(frame, "PostFront", sx * PX - 0.45, 0, FZ - 0.45, sx * PX + 0.45, FRONT_TOP, FZ + 0.45, C.wood)
		box(frame, "PostBack", sx * PX - 0.45, 0, BZ - 0.45, sx * PX + 0.45, BACK_TOP, BZ + 0.45, C.wood)
	end

	-- counter: grey slab across the front, two studded planks under it, a shelf inside
	local counter = folder(stall, "Counter")
	box(counter, "Top", -PX - 0.7, 2.9, -0.2, PX + 0.7, 3.3, FZ + 0.8, C.counter)
	box(counter, "PlankHigh", -PX + 0.45, 1.75, FZ + 0.05, PX - 0.45, 2.75, FZ + 0.55, C.wood)
	box(counter, "PlankLow", -PX + 0.45, 0.45, FZ + 0.05, PX - 0.45, 1.45, FZ + 0.55, C.woodDark)
	box(counter, "Shelf", -PX + 0.45, 1.6, -0.2, PX - 0.45, 1.75, FZ + 0.05, C.woodDark)

	-- awning: red/white stripes running front to back, sloped, with a thick front lip (studs on top and front)
	local awning = folder(stall, "Awning")
	local AX = PX + 1.3 -- half width incl. overhang
	local N = 9
	local sw = AX * 2 / N
	-- the awning's underside rests on the post tops: y(z) = FRONT_TOP + (FZ - z) * k
	local k = (BACK_TOP - FRONT_TOP) / (FZ - BZ)
	local zf, zb = FZ + 1.4, BZ - 0.9
	local yf, yb = FRONT_TOP + (FZ - zf) * k + 0.2, FRONT_TOP + (FZ - zb) * k + 0.2 -- stripe centre line
	local len = math.sqrt((zf - zb) ^ 2 + (yb - yf) ^ 2)
	local tilt = math.atan2(yb - yf, zf - zb)
	for i = 1, N do
		local x = -AX + sw * (i - 0.5)
		local col = (i % 2 == 1) and C.red or C.white
		local mid = O * CFrame.new(x, (yf + yb) / 2, (zf + zb) / 2) * CFrame.Angles(tilt, 0, 0)
		local s = part(awning, "Stripe" .. i, Vector3.new(sw, 0.4, len), mid, col)
		studs(s, { Enum.NormalId.Top, Enum.NormalId.Bottom })
		local lip = part(awning, "Lip" .. i, Vector3.new(sw, 0.9, 0.6), O * CFrame.new(x, yf - 0.25, zf - 0.1), col)
		studs(lip, { Enum.NormalId.Front, Enum.NormalId.Top, Enum.NormalId.Back, Enum.NormalId.Bottom })
		if i == 1 or i == N then studs(lip, { i == 1 and Enum.NormalId.Left or Enum.NormalId.Right }) end
	end
	-- side beams under the awning
	for _, sx in ipairs({ -1, 1 }) do
		local beam = part(frame, "Beam", Vector3.new(0.7, 0.5, len - 1.2),
			O * CFrame.new(sx * PX, (yf + yb) / 2 - 0.45, (zf + zb) / 2) * CFrame.Angles(tilt, 0, 0), C.woodDark)
		studs(beam)
	end

	-- SELL STUFF sign: studded board on a post, front right, turned toward the path and leaning back
	local sign = folder(stall, "Sign")
	local scf = O * CFrame.new(7.6, 0, 3.0) * CFrame.Angles(0, math.rad(-28), 0)
	studs(part(sign, "Post", Vector3.new(0.9, 3.2, 0.9), scf * CFrame.new(0, 1.6, 0), C.wood))
	local board = part(sign, "Board", Vector3.new(6.4, 3.8, 0.7), scf * CFrame.new(0, 4.4, 0.1) * CFrame.Angles(math.rad(-14), 0, 0), C.wood)
	studs(board)
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Text"
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 60
	sg.LightInfluence = 0.6
	sg.Parent = board
	-- the board's Front face points -Z; turn it so the text faces the customer (+Z)
	board.CFrame = board.CFrame * CFrame.Angles(0, math.pi, 0)
	for i, word in ipairs({ "SELL", "STUFF" }) do
		local t = Instance.new("TextLabel")
		t.Name = word
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(0.92, 0.42)
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.fromScale(i == 1 and 0.48 or 0.52, i == 1 and 0.3 or 0.7)
		t.Rotation = 6
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.Text = word
		t.TextColor3 = Color3.fromRGB(240, 240, 240)
		local st = Instance.new("UIStroke")
		st.Name = "UIStroke"
		st.Thickness = 5
		st.Color = Color3.fromRGB(72, 70, 74)
		st.LineJoinMode = Enum.LineJoinMode.Bevel
		st.Parent = t
		t.Parent = sg
	end

	pcall(function() stall.ModelStreamingMode = Enum.ModelStreamingMode.Atomic end)
	stall.Parent = workspace

	-- Jeff behind the counter
	jeff(stall, Config)

	-- remote + crop templates
	local rs = RS:FindFirstChild("FarmerStall")
	if not rs:FindFirstChild("Remote") then
		local r = Instance.new("RemoteFunction")
		r.Name = "Remote"
		r.Parent = rs
	end
	local ss = SS:FindFirstChild("FarmerStall") or Instance.new("Folder")
	ss.Name = "FarmerStall"
	ss.Parent = SS
	local oldCrops = ss:FindFirstChild("Crops")
	if oldCrops then oldCrops:Destroy() end
	crops(folder(ss, "Crops"))

	local n = 0
	for _, d in ipairs(stall:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
	return n
end

return M
