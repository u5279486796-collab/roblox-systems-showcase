-- ServerScriptService.FarmerStallServer
-- Server side of Jeff's stall: leaderstats Coins, demo crops in the backpack on spawn (Config.DemoCrops), and the
-- Remote that answers a picked dialogue option. The client only says WHICH option; prices, what you hold and the
-- payout are all worked out here.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local root = RS:WaitForChild("FarmerStall")
local Config = require(root:WaitForChild("Config"))
local Remote = root:WaitForChild("Remote")
local templates = SS:WaitForChild("FarmerStall"):WaitForChild("Crops")
local stall = workspace:WaitForChild("FarmerStall")
local npc = stall:WaitForChild(Config.Npc.Name)
local npcRoot = npc:WaitForChild("HumanoidRootPart")

local OPTIONS = {}
for _, o in ipairs(Config.Options) do OPTIONS[o.id] = o end
local CROP_NAMES = {}
for name in pairs(Config.Crops) do table.insert(CROP_NAMES, name) end
table.sort(CROP_NAMES)
local rng = Random.new()

local function fill(s, crop, coins)
	s = s:gsub("{crop}", crop or "")
	s = s:gsub("{coins}", tostring(coins or 0))
	return s
end

local function value(tool)
	local def = Config.Crops[tool:GetAttribute("Crop")]
	local kg = tool:GetAttribute("Weight")
	if not def or type(kg) ~= "number" then return 0 end
	return math.max(1, math.floor(def.price * kg + 0.5))
end

local function isCrop(tool)
	return tool and tool:IsA("Tool") and Config.Crops[tool:GetAttribute("Crop")] ~= nil and tool:GetAttribute("Weight") ~= nil
end

local function giveCrop(player, name)
	local t = templates:FindFirstChild(name)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not t or not backpack then return end
	local def = Config.Crops[name]
	local kg = math.floor(rng:NextNumber(def.kg[1], def.kg[2]) * 100 + 0.5) / 100
	local tool = t:Clone()
	tool.Name = string.format("%s [%.2f KG]", name, kg) -- e.g. "Carrot [1.25 KG]" in the hotbar
	tool:SetAttribute("Crop", name)
	tool:SetAttribute("Weight", kg)
	tool.Parent = backpack
end

local function coinsOf(player)
	local ls = player:FindFirstChild("leaderstats")
	return ls and ls:FindFirstChild("Coins")
end

local function giveDemoCrops(player)
	if not Config.DemoCrops.Enabled then return end
	player:WaitForChild("Backpack")
	task.wait(0.5)
	for _ = 1, Config.DemoCrops.Count do
		giveCrop(player, CROP_NAMES[rng:NextInteger(1, #CROP_NAMES)])
	end
end

-- reuses leaderstats / Coins if another system already made them, so the stall can share a game's currency
local function setup(player)
	local ls = player:FindFirstChild("leaderstats") or Instance.new("Folder")
	ls.Name = "leaderstats"
	local c = ls:FindFirstChild("Coins") or Instance.new("IntValue")
	c.Name = "Coins"
	if not c.Parent then c.Value = Config.StartCoins end
	c.Parent = ls
	ls.Parent = player
	player.CharacterAdded:Connect(function() giveDemoCrops(player) end)
	if player.Character then task.spawn(giveDemoCrops, player) end
end

Players.PlayerAdded:Connect(setup)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(setup, p) end

-- answer one picked option: returns { lines = {...}, coins = n }
local lastAsk = {}
Remote.OnServerInvoke = function(player, optionId)
	if typeof(optionId) ~= "string" or not OPTIONS[optionId] then return nil end
	local now = os.clock()
	if lastAsk[player] and now - lastAsk[player] < 0.3 then return nil end
	lastAsk[player] = now
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or (hrp.Position - npcRoot.Position).Magnitude > Config.TalkRange + 4 then return nil end
	local coins = coinsOf(player)
	local R = Config.Replies
	local held = char:FindFirstChildOfClass("Tool")

	if optionId == "SellAll" then
		local total, sold = 0, {}
		for _, holder in ipairs({ player:FindFirstChildOfClass("Backpack"), char }) do
			for _, t in ipairs(holder and holder:GetChildren() or {}) do
				if isCrop(t) then
					total += value(t)
					table.insert(sold, t)
				end
			end
		end
		if #sold == 0 then return { lines = { R.NoCrops } } end
		for _, t in ipairs(sold) do t:Destroy() end
		if coins then coins.Value += total end
		return { lines = { fill(R.SoldAll, nil, total) }, coins = coins and coins.Value }
	elseif optionId == "SellHeld" then
		if not isCrop(held) then return { lines = { R.Nothing } } end
		local v, name = value(held), held:GetAttribute("Crop")
		held:Destroy()
		if coins then coins.Value += v end
		return { lines = { fill(R.SoldOne, name, v) }, coins = coins and coins.Value }
	elseif optionId == "Worth" then
		if not isCrop(held) then return { lines = { R.Nothing } } end
		return { lines = { fill(R.Worth, held:GetAttribute("Crop"), value(held)) } }
	elseif optionId == "About" then
		return { lines = Config.Backstory }
	else -- Bye
		return { lines = { R.Bye } }
	end
end

Players.PlayerRemoving:Connect(function(p) lastAsk[p] = nil end)
