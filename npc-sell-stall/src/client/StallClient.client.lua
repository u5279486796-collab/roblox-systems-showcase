-- StarterPlayer.StarterPlayerScripts.FarmerStallClient
-- Jeff's talk flow:
--   Talk (E) -> Jeff types "Got anything to sell?" above his head -> numbered replies pop in on the right of the
--   screen, each gently swaying -> the one you pick is typed above YOUR head -> the server answers -> Jeff types
--   the answer (several lines for "Tell me more about you") -> the talk ends and the prompt comes back.
-- Speech is a BillboardGui sized in studs, so it shrinks with distance. Walk away (Config.TalkRange)
-- or respawn and the talk closes. While you talk Jeff turns his head to you.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local PPS = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local root = RS:WaitForChild("FarmerStall")
local Config = require(root:WaitForChild("Config"))
local Remote = root:WaitForChild("Remote")
local T = Config.Text

local FONT = Enum.Font.Cartoon
local WHITE = Color3.fromRGB(255, 255, 255)
local INK = Color3.fromRGB(0, 0, 0)
local DESIGN_H = 1072 -- sizes below are for a 1072 px tall screen, scaled to the real one
local REF = 100 -- text is measured at 100 px, which is RowStuds tall above a head
local MAX_W = T.RowChars * 50 -- wrap width at REF size (about RowChars characters)
local NPC_UP, PLAYER_UP = 1.8, 1.4 -- studs from head centre to the bottom of the speech (Jeff wears a hat)

local playerGui = player:WaitForChild("PlayerGui")

-- ------------------------------------------------------------------ speech above a head
local speechFolder
local function speech() -- billboards live in PlayerGui; make the folder again if a respawn cleared it
	if not speechFolder or speechFolder.Parent ~= playerGui then
		speechFolder = Instance.new("Folder")
		speechFolder.Name = "FarmerSpeech"
		speechFolder.Parent = playerGui
	end
	return speechFolder
end

local token = 0 -- bumped whenever a talk starts or ends; anything still running for an old token stops

local function alive(my) return my == token end

local function waitFor(seconds, my)
	local t0 = os.clock()
	while os.clock() - t0 < seconds do
		if not alive(my) then return false end
		RunService.Heartbeat:Wait()
	end
	return alive(my)
end

-- types one line above `head`, holds it, fades it; returns false if the talk was closed meanwhile
local function say(head, text, up, my)
	if not head or not head.Parent then return alive(my) end
	local bounds = TextService:GetTextSize(text, REF, FONT, Vector2.new(MAX_W, 10000))
	local wS = (bounds.X / REF) * T.RowStuds * 1.06 + 0.3
	local hS = (bounds.Y / REF) * T.RowStuds * 1.04

	local bb = Instance.new("BillboardGui")
	bb.Name = "Line"
	bb.Adornee = head
	bb.Size = UDim2.new(wS, 0, hS, 0)
	bb.StudsOffsetWorldSpace = Vector3.new(0, up + hS / 2, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 90
	bb.ResetOnSpawn = false

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = FONT
	label.Text = text
	label.TextColor3 = WHITE
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Bottom
	label.MaxVisibleGraphemes = 0
	local stroke = Instance.new("UIStroke")
	stroke.Name = "UIStroke"
	stroke.Color = INK
	stroke.LineJoinMode = Enum.LineJoinMode.Bevel
	stroke.Parent = label
	-- font size follows the billboard's pixel size so the wrap never changes while the camera moves
	local function fit()
		local px = label.AbsoluteSize.Y
		if px <= 0 then return end
		local size = math.clamp(math.floor(px / 1.04 / bounds.Y * REF), 1, 100)
		label.TextSize = size
		stroke.Thickness = math.clamp(size * 0.075, 1, 3.5)
	end
	label:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	label.Parent = bb
	bb.Parent = speech()
	fit()

	-- typewriter
	local n = utf8.len(text) or #text
	local t0 = os.clock()
	local shown = 0
	while shown < n do
		if not alive(my) then bb:Destroy() return false end
		RunService.Heartbeat:Wait()
		shown = math.min(n, math.floor((os.clock() - t0) * T.TypeSpeed))
		label.MaxVisibleGraphemes = shown
	end
	label.MaxVisibleGraphemes = -1
	if not waitFor(T.HoldBase + T.HoldPerChar * n, my) then bb:Destroy() return false end

	-- fade out while drifting up a little
	local info = TweenInfo.new(T.Fade, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(label, info, { TextTransparency = 1 }):Play()
	TweenService:Create(stroke, info, { Transparency = 1 }):Play()
	TweenService:Create(bb, info, { StudsOffsetWorldSpace = bb.StudsOffsetWorldSpace + Vector3.new(0, 0.35, 0) }):Play()
	local ok = waitFor(T.Fade, my)
	bb:Destroy()
	return ok
end

-- ------------------------------------------------------------------ options list (right side of the screen)
local gui = Instance.new("ScreenGui")
gui.Name = "FarmerDialogue"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local ROW, TEXT = 58, 44 -- at 1072 px tall
local list = Instance.new("Frame")
list.Name = "Options"
list.BackgroundTransparency = 1
list.Size = UDim2.fromOffset(620, ROW * #Config.Options)
list.Position = UDim2.fromScale(0.58, 0.527)
list.Visible = false
list.Parent = gui
local listScale = Instance.new("UIScale")
listScale.Parent = list

local rows = {}
local optionsShownAt, optionsToken = 0, -1
local pick -- set below

for i, o in ipairs(Config.Options) do
	local b = Instance.new("TextButton")
	b.Name = "Option" .. i
	b.BackgroundTransparency = 1
	b.AutoButtonColor = false
	b.AnchorPoint = Vector2.new(0, 0.5)
	b.AutomaticSize = Enum.AutomaticSize.X
	b.Size = UDim2.fromOffset(0, ROW - 4)
	b.Position = UDim2.fromOffset(0, (i - 1) * ROW)
	b.Font = FONT
	b.TextSize = TEXT
	b.Text = string.format('#%d ["%s"]', i, o.text)
	b.TextColor3 = WHITE
	b.TextXAlignment = Enum.TextXAlignment.Left
	b.Selectable = true
	local s = Instance.new("UIStroke")
	s.Name = "UIStroke"
	s.Color = INK
	s.Thickness = 3
	s.LineJoinMode = Enum.LineJoinMode.Bevel
	s.Parent = b
	b.MouseEnter:Connect(function() b.TextColor3 = Color3.fromRGB(255, 236, 140) end)
	b.MouseLeave:Connect(function() b.TextColor3 = WHITE end)
	b.Activated:Connect(function() if pick then pick(i) end end)
	b.Parent = list
	rows[i] = { button = b, stroke = s }
end

local function fitList()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	if vp.Y < 10 then return end
	local k = vp.Y / DESIGN_H
	listScale.Scale = k
	-- keep the longest line on screen on narrow windows
	local widest = 0
	for _, r in ipairs(rows) do widest = math.max(widest, r.button.AbsoluteSize.X / math.max(k, 0.01)) end
	local x = math.min(vp.X * 0.58, vp.X - (widest + 24) * k)
	list.Position = UDim2.fromOffset(math.max(8, x), vp.Y * 0.527)
end

local function showOptions(my)
	optionsToken = my
	optionsShownAt = os.clock()
	for _, r in ipairs(rows) do
		r.button.TextColor3 = WHITE
		r.button.TextTransparency = 1
		r.stroke.Transparency = 1
	end
	list.Visible = true
	fitList()
	local last = UIS:GetLastInputType()
	if last == Enum.UserInputType.Gamepad1 or last == Enum.UserInputType.Gamepad2 then
		GuiService.SelectedObject = rows[1].button
	end
end

local function hideOptions()
	list.Visible = false
	optionsToken = -1
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(list) then
		GuiService.SelectedObject = nil
	end
end

-- ------------------------------------------------------------------ coins (bottom left)
local coinGui = Instance.new("ScreenGui")
coinGui.Name = "FarmerCoins"
coinGui.ResetOnSpawn = false
coinGui.IgnoreGuiInset = true
coinGui.Parent = playerGui
local coinFrame = Instance.new("Frame")
coinFrame.Name = "Holder"
coinFrame.BackgroundTransparency = 1
coinFrame.AnchorPoint = Vector2.new(0, 1)
coinFrame.Position = UDim2.new(0, 18, 1, -18)
coinFrame.Size = UDim2.fromOffset(300, 56)
coinFrame.Parent = coinGui
local coinScale = Instance.new("UIScale")
coinScale.Parent = coinFrame
local coinLabel = Instance.new("TextLabel")
coinLabel.Name = "Coins"
coinLabel.BackgroundTransparency = 1
coinLabel.Size = UDim2.fromScale(1, 1)
coinLabel.Font = FONT
coinLabel.TextSize = 46
coinLabel.TextColor3 = Color3.fromRGB(255, 226, 80)
coinLabel.TextXAlignment = Enum.TextXAlignment.Left
coinLabel.Text = "0" .. Config.Currency
local coinStroke = Instance.new("UIStroke")
coinStroke.Name = "UIStroke"
coinStroke.Color = INK
coinStroke.Thickness = 3
coinStroke.LineJoinMode = Enum.LineJoinMode.Bevel
coinStroke.Parent = coinLabel
coinLabel.Parent = coinFrame
local coinPop = Instance.new("UIScale")
coinPop.Parent = coinLabel

local function short(n)
	local units = { "", "K", "M", "B", "T" }
	local i = 1
	while math.abs(n) >= 1000 and i < #units do
		n /= 1000
		i += 1
	end
	if i == 1 then return tostring(math.floor(n)) end
	local s = string.format(n < 10 and "%.2f" or (n < 100 and "%.1f" or "%.0f"), n)
	if s:find("%.") then s = s:gsub("0+$", ""):gsub("%.$", "") end
	return s .. units[i]
end

task.spawn(function()
	local ls = player:WaitForChild("leaderstats", 30)
	local coins = ls and ls:WaitForChild("Coins", 30)
	if not coins then return end
	local last = coins.Value
	local function show()
		coinLabel.Text = short(coins.Value) .. Config.Currency
		if coins.Value > last then
			coinPop.Scale = 1.18
			TweenService:Create(coinPop, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		last = coins.Value
	end
	coins.Changed:Connect(show)
	show()
end)

-- ------------------------------------------------------------------ the talk
local talk = nil -- { prompt, npc, head, root, neck, neckC0 }
local busy = false

local function myHead()
	local c = player.Character
	return c and c:FindFirstChild("Head")
end

local function endTalk()
	token += 1
	busy = false
	hideOptions()
	speech():ClearAllChildren()
	if talk and talk.prompt then talk.prompt.Enabled = true end
	if talk then talk.looking = false end
end

local function startTalk(prompt)
	local npc = prompt:FindFirstAncestorOfClass("Model")
	if not npc then return end
	local head, hrp, torso = npc:FindFirstChild("Head"), npc:FindFirstChild("HumanoidRootPart"), npc:FindFirstChild("Torso")
	if not head or not hrp then return end
	local neck = torso and torso:FindFirstChild("Neck")
	if not talk or talk.npc ~= npc then
		talk = { npc = npc, neck = neck, neckC0 = neck and neck.C0, yaw = 0, pitch = 0 }
	end
	talk.prompt, talk.head, talk.root, talk.looking = prompt, head, hrp, true
	busy = true
	token += 1
	local my = token
	prompt.Enabled = false
	task.spawn(function()
		if not say(head, Config.Greeting, NPC_UP, my) then return end
		showOptions(my)
	end)
end

pick = function(i)
	local o = Config.Options[i]
	if not o or not busy or optionsToken ~= token then return end
	local my = token
	hideOptions()
	task.spawn(function()
		if not say(myHead(), o.text, PLAYER_UP, my) then return end
		local ok, res = pcall(function() return Remote:InvokeServer(o.id) end)
		if not alive(my) then return end
		if not ok or type(res) ~= "table" or type(res.lines) ~= "table" then endTalk() return end
		for _, line in ipairs(res.lines) do
			if not say(talk and talk.head, tostring(line), NPC_UP, my) then return end
		end
		if alive(my) then endTalk() end
	end)
end

PPS.PromptTriggered:Connect(function(prompt)
	if prompt.Name ~= "TalkPrompt" or busy then return end
	local stall = workspace:FindFirstChild("FarmerStall")
	if not stall or not prompt:IsDescendantOf(stall) then return end
	startTalk(prompt)
end)

-- number keys pick a reply too (#1..#5)
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five,
	Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine }
UIS.InputBegan:Connect(function(input, processed)
	if processed or not list.Visible then return end
	for i, k in ipairs(KEYS) do
		if input.KeyCode == k then pick(i) return end
	end
end)

player.CharacterAdded:Connect(function() if busy then endTalk() end end)

-- per frame: options pop in one after another and sway; Jeff looks at you; walking away closes the talk
local function easeOut(a) return 1 - (1 - a) ^ 3 end
RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	if list.Visible then
		fitList()
		for i, r in ipairs(rows) do
			local a = math.clamp((now - optionsShownAt - (i - 1) * 0.07) / 0.2, 0, 1)
			local e = easeOut(a)
			local sway = math.sin(now * 2.1 + i * 1.3) * 5
			r.button.Position = UDim2.fromOffset((1 - e) * 46 + sway, (i - 1) * ROW)
			r.button.TextTransparency = 1 - e
			r.stroke.Transparency = 1 - e
		end
	end

	if talk and talk.neck and talk.neck.Parent and talk.neckC0
		and (talk.looking or math.abs(talk.yaw) + math.abs(talk.pitch) > 0.002) then
		local yaw, pitch = 0, 0
		local mh = myHead()
		local torso = talk.neck.Parent
		if talk.looking and mh then
			local d = torso.CFrame:PointToObjectSpace(mh.Position)
			yaw = math.clamp(math.atan2(-d.X, -d.Z), -1.0, 1.0)
			pitch = math.clamp(math.atan2(d.Y - 1.5, math.sqrt(d.X * d.X + d.Z * d.Z)), -0.35, 0.35)
		end
		local a = 1 - math.exp(-8 * dt)
		talk.yaw += (yaw - talk.yaw) * a
		talk.pitch += (pitch - talk.pitch) * a
		talk.neck.C0 = CFrame.new(0, 1, 0) * CFrame.Angles(0, talk.yaw, 0) * CFrame.Angles(talk.pitch, 0, 0)
			* CFrame.new(0, -1, 0) * talk.neckC0
	end

	if busy and talk and talk.root then
		local c = player.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum or hum.Health <= 0 or not talk.root.Parent
			or (hrp.Position - talk.root.Position).Magnitude > Config.TalkRange then
			endTalk()
		end
	end
end)

-- keep the coin readout the same size on every screen
local function fitCoins()
	local cam = workspace.CurrentCamera
	if cam and cam.ViewportSize.Y > 10 then coinScale.Scale = cam.ViewportSize.Y / DESIGN_H end
end
fitCoins()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitCoins)
