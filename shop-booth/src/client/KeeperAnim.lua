-- StarterPlayerScripts.ShedShopClient.KeeperAnim
-- Client-side keeper animation through Motor6D.Transform (no animation assets): idle breathing and sway, his
-- head follows your mouse (target from ShedShopClient), a wave when you walk in, head tilts now and then, nods
-- after a buy, and he flips between classic faces while he "talks".
local RunService = game:GetService("RunService")

local K = {}
K.__index = K

local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis

-- rotation about an axis given in the joint's Part0 space (torso: +X right, +Y up, -Z front), in the C0 frame
local function rot(j, axis, a)
	return CFrame.fromAxisAngle(j.C0.Rotation:VectorToObjectSpace(axis), a)
end

-- 0 -> 1 -> 0 envelope: smooth rise, hold, smooth fall
local function env(t, dur, rise, fall)
	if t <= 0 or t >= dur then return 0 end
	local e = math.min(math.clamp(t / rise, 0, 1), math.clamp((dur - t) / fall, 0, 1))
	return e * e * (3 - 2 * e)
end

-- smoothstep between { time, value } keys
local function keys(list, t)
	if t <= list[1][1] then return list[1][2] end
	for i = 2, #list do
		local a, b = list[i - 1], list[i]
		if t <= b[1] then
			local u = (t - a[1]) / (b[1] - a[1])
			return a[2] + (b[2] - a[2]) * u * u * (3 - 2 * u)
		end
	end
	return list[#list][2]
end

-- Wave: the right arm swings FORWARD and up beside his head toward you (about
-- the torso's side axis, so it never crosses his body; R6 shoulders pivot at the torso's inner edge, so a swing
-- about the front axis drags the arm through the head), rocks outward twice, comes down through a forward
-- reach, then back to rest. Raise is added to the idle forward angle.
local WAVE_DUR = 1.75
local WAVE_RAISE = { { 0, 0 }, { 0.3, 2.4 }, { 1.05, 2.32 }, { 1.3, 1.3 }, { 1.45, 1.22 }, { 1.75, 0 } }
local WAVE_ROCK = { from = 0.25, to = 1.1, period = 0.38 }
local IDLE_FWD, IDLE_OUT = 0.2, 0.05 -- arms rest a little forward (on the counter) and off the hips

function K.new(model, faces, getLookTarget)
	local torso = model:WaitForChild("Torso", 10)
	local hrp = model:WaitForChild("HumanoidRootPart", 10)
	local head = model:WaitForChild("Head", 10)
	if not (torso and hrp and head) then return nil end
	local self = setmetatable({
		model = model,
		faces = faces,
		target = getLookTarget,
		neck = torso:FindFirstChild("Neck"),
		rs = torso:FindFirstChild("Right Shoulder"),
		ls = torso:FindFirstChild("Left Shoulder"),
		root = hrp:FindFirstChild("RootJoint"),
		face = head:FindFirstChild("face") or head:FindFirstChildWhichIsA("Decal"),
		t = 0,
		yaw = 0,
		pitch = 0,
		gestures = {},
		talkUntil = 0,
		nextFace = 0,
		nextIdle = 2.5 + math.random() * 2,
		faceName = "CheckIt",
	}, K)
	self.conn = RunService.Stepped:Connect(function(_, dt)
		self:_step(dt)
	end)
	return self
end

function K:Play(kind, dur, side)
	table.insert(self.gestures, { kind = kind, t0 = self.t, dur = dur, side = side or 1 })
end

function K:Talk(sec)
	self.talkUntil = math.max(self.talkUntil, self.t + sec)
	self.nextFace = self.t
end

function K:Wave()
	self:Play("wave", WAVE_DUR)
	self:Talk(1.6)
end

function K:Nod()
	self:Play("nod", 0.7)
end

function K:Tilt()
	self:Play("tilt", 1.6, 1)
end

function K:_setFace(name)
	local tex = self.faces[name]
	if self.face and tex and tex ~= "" and name ~= self.faceName then
		self.face.Texture = tex
		self.faceName = name
	end
end

function K:_step(dt)
	if not self.model.Parent then
		self:Destroy()
		return
	end
	self.t += dt
	local t = self.t

	-- look at the target (the point under your mouse, see ShedShopClient); nil = face front
	local wantYaw, wantPitch = 0, 0
	local target = self.target and self.target()
	if target and self.neck and self.neck.Part0 then
		local rel = self.neck.Part0.CFrame:PointToObjectSpace(target) - Vector3.new(0, 1.5, 0)
		if rel.Magnitude > 0.05 then
			wantYaw = math.clamp(math.atan2(-rel.X, -rel.Z), -0.8, 0.8)
			wantPitch = math.clamp(math.atan2(rel.Y, Vector3.new(rel.X, 0, rel.Z).Magnitude), -0.4, 0.35)
		end
	end
	local k = 1 - math.exp(-8 * dt)
	self.yaw += (wantYaw - self.yaw) * k
	self.pitch += (wantPitch - self.pitch) * k

	-- gestures
	local raise, rock, nod, tilt, side = 0, 0, 0, 0, 1
	for i = #self.gestures, 1, -1 do
		local g = self.gestures[i]
		local gt = t - g.t0
		if gt > g.dur then
			table.remove(self.gestures, i)
		elseif g.kind == "wave" then
			raise = math.max(raise, keys(WAVE_RAISE, gt))
			local r = WAVE_ROCK
			local a = env(gt - r.from, r.to - r.from, 0.1, 0.15)
			if a > 0 then
				-- 0 -> 1 -> 0 twice: the raised hand tips outward and back
				rock = a * (0.5 - 0.5 * math.cos((gt - r.from) / r.period * math.pi * 2))
			end
		elseif g.kind == "nod" then
			nod = math.sin(gt / g.dur * math.pi * 2) * env(gt, g.dur, 0.1, 0.15)
		elseif g.kind == "tilt" then
			tilt = env(gt, g.dur, 0.3, 0.4)
			side = g.side
		end
	end
	if t > self.nextIdle then
		self.nextIdle = t + 3.5 + math.random() * 3
		if math.random() < 0.65 then
			-- mostly toward his right (your left)
			self:Play("tilt", 1.3 + math.random() * 0.6, math.random() < 0.7 and 1 or -1)
		else
			self:Nod()
		end
	end

	local breathe = math.sin(t * 1.6)
	if self.neck then
		local yaw = self.yaw * (1 - tilt * 0.6) + math.sin(t * 0.7) * 0.05
		local pitch = self.pitch - tilt * 0.36 - nod * 0.22 + math.sin(t * 1.1) * 0.02
		local roll = -tilt * 0.42 * side + math.sin(t * 0.5) * 0.03
		self.neck.Transform = rot(self.neck, Y, yaw) * rot(self.neck, X, pitch) * rot(self.neck, Z, roll)
	end
	if self.rs then
		-- right arm: forward raise about the torso's side axis (X), then a small tip about the front axis (Z).
		-- With the arm pointing up, NEGATIVE Z tips the hand outward (away from the head); hanging, positive Z
		-- moves it outward, so the idle term fades out as the arm goes up.
		local up = math.clamp(raise / 1.6, 0, 1)
		local out = (IDLE_OUT + breathe * 0.012) * (1 - up) - (0.06 + rock * 0.34) * up
		self.rs.Transform = rot(self.rs, Z, out) * rot(self.rs, X, IDLE_FWD + breathe * 0.01 + raise)
	end
	if self.ls then
		self.ls.Transform = rot(self.ls, Z, -(IDLE_OUT + breathe * 0.012)) * rot(self.ls, X, IDLE_FWD + breathe * 0.01)
	end
	if self.root then
		self.root.Transform = rot(self.root, Y, math.sin(t * 0.45) * 0.03) * rot(self.root, X, -0.02 + breathe * 0.008)
	end

	-- faces: quick flips while talking, a slow change now and then otherwise
	if t < self.talkUntil then
		if t >= self.nextFace then
			local list = { "Smile", "SillyFun", "CheckIt" }
			local pick = list[math.random(1, 3)]
			if pick == self.faceName then pick = list[(table.find(list, pick) % 3) + 1] end
			self:_setFace(pick)
			self.nextFace = t + 0.16 + math.random() * 0.22
		end
	elseif t >= self.nextFace then
		self:_setFace(math.random() < 0.7 and "CheckIt" or "Smile")
		self.nextFace = t + 2.5 + math.random() * 3
	end
end

function K:Destroy()
	if self.conn then
		self.conn:Disconnect()
		self.conn = nil
	end
	for _, j in ipairs({ self.neck, self.rs, self.ls, self.root }) do
		if j and j.Parent then j.Transform = CFrame.identity end
	end
end

return K
