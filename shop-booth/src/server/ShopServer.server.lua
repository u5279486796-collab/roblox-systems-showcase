-- ServerScriptService.ShedShopServer
-- Shutter open state (nearest player to the counter, with hysteresis), coins (leaderstats) and the shop purchases.
-- The client does every visual (shutter roll, camera, UI, keeper); the server only owns state and money.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local root = RS:WaitForChild("ShedShop")
local Config = require(root:WaitForChild("Config"))
local Remote = root:WaitForChild("Remote")
local shop = workspace:WaitForChild("ShedShop")
local anchor = shop:WaitForChild("Root")
local counterFront = anchor:WaitForChild("CounterFront")
local prompt = anchor:WaitForChild("PromptAtt"):WaitForChild("EnterPrompt")

local ITEMS = {}
for _, it in ipairs(Config.Items) do ITEMS[it.id] = it end

local BUY_RANGE = 16 -- studs from the counter front (the player stands at the counter while shopping)
local BUY_GAP = 0.2 -- seconds between buys per player

local lastBuy = {}
local inShop = {}

local function setup(player)
	local ls = player:FindFirstChild("leaderstats") or Instance.new("Folder")
	ls.Name = "leaderstats"
	local coins = ls:FindFirstChild("Coins") or Instance.new("IntValue")
	coins.Name = "Coins"
	if not coins.Parent then coins.Value = Config.StartCoins end
	coins.Parent = ls
	ls.Parent = player
end

-- bought items are Tools: they land in the hotbar and are held in the hand
local TOOLS = game:GetService("ServerStorage"):WaitForChild("ShedShop"):WaitForChild("Tools")

local function hookTool(tool)
	if tool.Name ~= "Syringe" then return end -- the pistol is hold-only for now (no gun system in this place)
	local used = false
	tool.Activated:Connect(function()
		if used then return end
		local char = tool.Parent
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return end
		used = true
		hum.Health = hum.MaxHealth -- "HEALS AND REGROWS LOST LIMBS": a full heal (no limb system here yet)
		task.delay(0.35, function() tool:Destroy() end)
	end)
end

local function give(player, id)
	local src = TOOLS:FindFirstChild(id)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not (src and backpack) then return false end
	local tool = src:Clone()
	hookTool(tool)
	tool.Parent = backpack
	return true
end

Players.PlayerAdded:Connect(setup)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(setup, p) end
Players.PlayerRemoving:Connect(function(p)
	lastBuy[p] = nil
	inShop[p] = nil
end)

local function distance(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return math.huge end
	local d = hrp.Position - counterFront.WorldPosition
	return Vector3.new(d.X, 0, d.Z).Magnitude
end

-- shutter: open while anyone is near (or inside the shop menu), close once everyone has walked off
local open = false
local function setOpen(v)
	if v == open then return end
	open = v
	shop:SetAttribute("Open", v)
	prompt.Enabled = v
end
shop:SetAttribute("Open", false)
prompt.Enabled = false

task.spawn(function()
	while true do
		local nearest = math.huge
		for _, p in ipairs(Players:GetPlayers()) do
			local d = inShop[p] and 0 or distance(p)
			if d < nearest then nearest = d end
		end
		if not open and nearest <= Config.Shutter.OpenRange then
			setOpen(true)
		elseif open and nearest > Config.Shutter.CloseRange then
			setOpen(false)
		end
		task.wait(0.15)
	end
end)

Remote.OnServerInvoke = function(player, action, arg)
	if typeof(action) ~= "string" then return false, "bad" end
	local coins = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Coins")
	if not coins then return false, "loading" end
	if action == "Enter" then
		if distance(player) > BUY_RANGE then return false, "far" end
		inShop[player] = true
		return true, coins.Value
	elseif action == "Leave" then
		inShop[player] = nil
		lastBuy[player] = nil
		return true, coins.Value
	elseif action == "Buy" then
		if typeof(arg) ~= "string" then return false, "bad" end
		local item = ITEMS[arg]
		if not item then return false, "bad" end
		if not inShop[player] or distance(player) > BUY_RANGE then return false, "far" end
		local now = os.clock()
		if lastBuy[player] and now - lastBuy[player] < BUY_GAP then return false, "slow", coins.Value end
		if coins.Value < item.price then return false, "coins", coins.Value end
		lastBuy[player] = now
		if not give(player, item.id) then return false, "bad", coins.Value end
		coins.Value -= item.price
		return true, coins.Value
	end
	return false, "bad"
end
