-- StarterPlayerScripts.ShedShopClient (LocalScript; children: ShopUI, KeeperAnim)
-- Everything you see of the shed shop:
--   * the roller shutter rolls up into its housing when the server opens the shop (someone walked near) and back
--     down when it closes, with a metal rattle
--   * "Enter Shop" (E / ButtonX / tap): stand at the counter, camera eases into the keeper close-up, he waves
--   * SHOP / LEAVE / INVENTORY, the coin panel and buying (server checks and pays out, see ShedShopServer)
--   * the keeper's animation and faces (KeeperAnim); his head follows your mouse while you are near or inside
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
local root = RS:WaitForChild("ShedShop")
local Config = require(root:WaitForChild("Config"))
local Remote = root:WaitForChild("Remote")
local shop = workspace:WaitForChild("ShedShop")
local anchor = shop:WaitForChild("Root")
local prompt = anchor:WaitForChild("PromptAtt"):WaitForChild("EnterPrompt")
local camPoint = anchor:WaitForChild("CamPoint")
local counterFront = anchor:WaitForChild("CounterFront")

local ShopUI = require(script:WaitForChild("ShopUI"))
local KeeperAnim = require(script:WaitForChild("KeeperAnim"))

local camera = workspace.CurrentCamera
local ITEMS = {}
for _, it in ipairs(Config.Items) do ITEMS[it.id] = it end

local faces = {}
for _, v in ipairs(root:WaitForChild("Faces"):GetChildren()) do faces[v.Name] = v.Value end

local inside, busy, buying = false, false, false
local savedFov = 70
local controls
task.spawn(function()
	local ok, pm = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
	end)
	if ok and pm then controls = pm:GetControls() end
end)

local function coinsValue()
	local ls = player:FindFirstChild("leaderstats")
	local c = ls and ls:FindFirstChild("Coins")
	return c and c.Value or 0
end

------------------------------------------------------------------------ shutter
local shutter = shop:WaitForChild("Shutter")
local H = shutter:GetAttribute("Height") or 7
local TOP = shutter:GetAttribute("Top") or 10.6
local slats = {}
for _, p in ipairs(shutter:GetDescendants()) do
	if p:IsA("BasePart") then
		local rel = anchor.CFrame:ToObjectSpace(p.CFrame)
		table.insert(slats, { p = p, rel = rel, y = rel.Y + 0.5, h = p.Size.Y, collide = p.CanCollide, tr = p.Transparency })
	end
end
local roll = Instance.new("NumberValue") -- 0 = down (closed), 1 = rolled up (open)
local function applyRoll(v)
	local up = v * H
	local base = anchor.CFrame
	for _, s in ipairs(slats) do
		s.p.CFrame = base * CFrame.new(0, up, 0) * s.rel
		-- once a slat's bottom is up inside the beam/housing it is hidden (and stops blocking)
		local hidden = (s.y + up - s.h * 0.5) > TOP - 0.02
		s.p.Transparency = hidden and 1 or s.tr
		if s.collide then s.p.CanCollide = not hidden end
	end
end
roll.Changed:Connect(applyRoll)
local rollTween
local tube = shop:FindFirstChild("HousingTube", true)
local shutterSound = tube and tube:FindFirstChild("ShutterSound")
local function setShutter(open, instant)
	local target = open and 1 or 0
	if rollTween then rollTween:Cancel() end
	if instant then
		roll.Value = target
		applyRoll(target)
		return
	end
	local dist = math.abs(target - roll.Value)
	if dist < 0.01 then return end
	rollTween = TweenService:Create(roll, TweenInfo.new(Config.Shutter.Time * dist, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Value = target })
	rollTween:Play()
	if shutterSound then
		shutterSound.PlaybackSpeed = open and 1 or 0.92
		shutterSound:Play()
	end
end
setShutter(shop:GetAttribute("Open") == true, true)
shop:GetAttributeChangedSignal("Open"):Connect(function()
	setShutter(shop:GetAttribute("Open") == true, false)
end)

------------------------------------------------------------------------ keeper
-- His head follows your mouse: he looks out toward the screen point under the cursor. Cursor on him = he looks
-- straight at you (the camera); cursor at the screen edge = he turns about 45 degrees that way. Only while you
-- are inside or within LOOK_RANGE studs of the counter; otherwise he faces front.
local LOOK_RANGE, LOOK_GAIN = 30, 1.4
local keeper
task.spawn(function()
	local model = shop:WaitForChild("Keeper", 30)
	if not model then return end
	local khead = model:WaitForChild("Head", 10)
	if not khead then return end
	keeper = KeeperAnim.new(model, faces, function()
		if not inside then
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if not hrp or (hrp.Position - counterFront.WorldPosition).Magnitude > LOOK_RANGE then return nil end
		end
		local m = UIS:GetMouseLocation()
		local ray = camera:ViewportPointToRay(m.X, m.Y)
		local camPos = camera.CFrame.Position
		local toHead = khead.Position - camPos
		local dist = toHead.Magnitude
		if dist < 0.5 then return nil end
		return camPos + (ray.Direction - toHead.Unit) * dist * LOOK_GAIN
	end)
end)

------------------------------------------------------------------------ UI + flow
local ui
local function inventory()
	local list = {}
	for _, holder in ipairs({ player:FindFirstChild("Backpack"), player.Character }) do
		if holder then
			for _, tool in ipairs(holder:GetChildren()) do
				local id = tool:IsA("Tool") and tool:GetAttribute("ShedItem")
				if id then list[id] = (list[id] or 0) + 1 end
			end
		end
	end
	return list
end

local function resetView()
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = savedFov
	if controls then controls:Enable() end
end

local function enter()
	if inside or busy then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp) or hum.Health <= 0 then return end
	busy = true
	local ok, res = pcall(function() return Remote:InvokeServer("Enter") end)
	if not ok or res ~= true then
		busy = false
		return
	end
	inside = true
	prompt.Enabled = false
	if controls then controls:Disable() end
	hum:Move(Vector3.zero)
	-- stand square to the counter (the camera move hides the step)
	local spot = (anchor.CFrame * CFrame.new(0, 0, 2.6)).Position
	local at = Vector3.new(spot.X, hrp.Position.Y, spot.Z)
	char:PivotTo(CFrame.lookAt(at, at + anchor.CFrame.LookVector))
	savedFov = camera.FieldOfView
	camera.CameraType = Enum.CameraType.Scriptable
	TweenService:Create(camera, TweenInfo.new(Config.Camera.In, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
		CFrame = camPoint.WorldCFrame,
		FieldOfView = Config.Camera.Fov,
	}):Play()
	if keeper then keeper:Wave() end
	task.delay(Config.Camera.In * 0.7, function()
		if inside then ui:ShowButtons() end
	end)
	task.delay(Config.Camera.In, function() busy = false end)
end

local function leave()
	if not inside or busy then return end
	busy = true
	ui:CloseAll()
	task.spawn(function() pcall(function() Remote:InvokeServer("Leave") end) end)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	local goal = camera.CFrame
	if head then
		local out = -anchor.CFrame.LookVector
		goal = CFrame.lookAt(head.Position + out * 9 + Vector3.new(0, 2.4, 0), head.Position + Vector3.new(0, 1, 0))
	end
	local tw = TweenService:Create(camera, TweenInfo.new(Config.Camera.Out, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
		CFrame = goal,
		FieldOfView = savedFov,
	})
	tw:Play()
	tw.Completed:Wait()
	resetView()
	inside = false
	prompt.Enabled = shop:GetAttribute("Open") == true
	busy = false
end

local function buy(id)
	if buying or not inside then return end
	buying = true
	local ok, success, a = pcall(function() return Remote:InvokeServer("Buy", id) end)
	buying = false
	if not ok or not ui then return end
	if success then
		ui:Bought(ITEMS[id].name, a)
		if keeper then
			keeper:Talk(1.1)
			keeper:Nod()
		end
	elseif a == "coins" then
		ui:Fail("NOT ENOUGH COINS")
		if keeper then keeper:Play("tilt", 0.9, -1) end
	end
end

-- with a panel open the camera is turned right so the keeper sits at the left edge, and turns back on BACK
local function pan(open)
	if not inside then return end
	local goal = camPoint.WorldCFrame * (open and CFrame.Angles(0, -Config.Camera.ShopYaw, 0) or CFrame.identity)
	TweenService:Create(camera, TweenInfo.new(Config.Camera.PanTime, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { CFrame = goal }):Play()
end

ui = ShopUI.new(Config, root:WaitForChild("Icons"), {
	parent = player:WaitForChild("PlayerGui"),
	onShop = function()
		ui:OpenShop(coinsValue())
		pan(true)
		if keeper then keeper:Talk(0.7) end
	end,
	onInventory = function()
		ui:OpenInventory(inventory())
		pan(true)
	end,
	onLeave = leave,
	onBack = function()
		ui:Back()
		pan(false)
	end,
	onBuy = buy,
})

prompt.Triggered:Connect(function(who)
	if who == player then enter() end
end)

local function onCharacter(char)
	if inside then
		ui:CloseAll()
		resetView()
		inside, busy = false, false
		prompt.Enabled = shop:GetAttribute("Open") == true
	end
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then onCharacter(player.Character) end
