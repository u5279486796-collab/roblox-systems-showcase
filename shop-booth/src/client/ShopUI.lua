-- StarterPlayerScripts.ShedShopClient.ShopUI
-- The shop's screen UI, built at run time:
--   * SHOP / LEAVE / INVENTORY: dark scuffed plaques with a typewriter font along the bottom, popping in one by one
--   * the SHOP panel: tall black sheet with a rough grey frame that slides in from the right; BACK top-left, big
--     "SHOP" top-right, "COINS n" in pale gold that counts up from 0, item rows (spinning 3D icon, name, small
--     description) sliding in one after another, "BOUGHT <ITEM>" popping in pale green at the bottom
--   * INVENTORY: the same panel listing what you own
-- Every size is in "design px" for a 534 px tall screen and scaled to the real screen with a UIScale.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local UI = {}
UI.__index = UI

local DESIGN_H = 534
local FONT = Enum.Font.SpecialElite
local PANEL_W, PANEL_H = 250, 500
local ROW_X, ROW_Y0, ROW_STEP = 16, 142, 90

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function tw(o, t, props, style, dir, delay)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, delay or 0), props)
	x:Play()
	return x
end

local function text(parent, props)
	local base = {
		BackgroundTransparency = 1,
		Font = FONT,
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
	}
	for k, v in pairs(props) do base[k] = v end
	return make("TextLabel", base, parent)
end

-- seeded "chips" knocked out of a frame's edge so it reads as worn metal / rough paint
local function chips(parent, w, h, n, seed, inset, color)
	local rng = Random.new(seed)
	for _ = 1, n do
		local horizontal = rng:NextNumber() < (w / (w + h))
		local len = rng:NextInteger(3, 9)
		local thick = rng:NextInteger(2, 3)
		local x, y, sx, sy
		if horizontal then
			x, sx, sy = rng:NextInteger(8, w - 12), len, thick
			y = (rng:NextNumber() < 0.5) and -inset or h + inset - thick
		else
			y, sx, sy = rng:NextInteger(8, h - 12), thick, len
			x = (rng:NextNumber() < 0.5) and -inset or w + inset - thick
		end
		make("Frame", { Name = "Chip", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromOffset(sx, sy), Position = UDim2.fromOffset(x, y), ZIndex = 3 }, parent)
	end
end

-- dark plaque button (SHOP / LEAVE / INVENTORY / BACK)
local function plaque(parent, name, w, h, label, size, C)
	local b = make("TextButton", {
		Name = name,
		Size = UDim2.fromOffset(w, h),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.Button,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Selectable = true,
	}, parent)
	make("UIStroke", { Color = Color3.fromRGB(104, 101, 95), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	local inner = make("Frame", { Name = "Inner", BackgroundTransparency = 1, Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4) }, b)
	make("UIStroke", { Color = Color3.fromRGB(60, 58, 54), Thickness = 1 }, inner)
	make("Frame", { Name = "Shine", BackgroundColor3 = Color3.fromRGB(64, 62, 58), BorderSizePixel = 0, Size = UDim2.new(1, -4, 0, 2), Position = UDim2.fromOffset(2, 1) }, b)
	make("Frame", { Name = "Shade", BackgroundColor3 = Color3.fromRGB(16, 16, 15), BorderSizePixel = 0, Size = UDim2.new(1, -4, 0, 3), Position = UDim2.new(0, 2, 1, -4) }, b)
	chips(b, w, h, math.floor((w + h) / 28), #name * 7 + w, 2, Color3.fromRGB(22, 22, 21))
	local l = text(b, {
		Name = "Label",
		Size = UDim2.fromScale(1, 1),
		Text = label,
		TextSize = size,
		TextColor3 = C.Text,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 2,
	})
	local sc = make("UIScale", { Scale = 1 }, b)
	return b, l, sc
end

-- the tall black panel with the rough grey frame
local function panelFrame(parent, name, C)
	local f = make("Frame", {
		Name = name,
		Size = UDim2.fromOffset(PANEL_W, PANEL_H),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = C.Panel,
		BorderSizePixel = 0,
		Visible = false,
	}, parent)
	make("UIStroke", { Color = Color3.fromRGB(132, 129, 122), Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	-- darker worn band just inside the light rim (so the frame reads as scuffed, two-tone metal)
	local band = make("Frame", { Name = "RimShade", BackgroundTransparency = 1, Size = UDim2.new(1, -2, 1, -2), Position = UDim2.fromOffset(1, 1) }, f)
	make("UIStroke", { Color = Color3.fromRGB(52, 50, 47), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, band)
	for _, c in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
		make("Frame", {
			Name = "Corner",
			BackgroundColor3 = Color3.fromRGB(150, 146, 138),
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(9, 9),
			AnchorPoint = Vector2.new(c[1], c[2]),
			Position = UDim2.new(c[1], c[1] == 0 and -5 or 5, c[2], c[2] == 0 and -5 or 5),
			ZIndex = 4,
		}, f)
	end
	chips(f, PANEL_W, PANEL_H, 34, #name, 4, C.Panel)
	local body = make("Frame", { Name = "Body", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4) }, f)
	return f, body
end

-- an icon model spinning in a ViewportFrame
local function iconViewport(box, model, spinners)
	local vp = make("ViewportFrame", {
		Name = "Icon",
		Size = UDim2.new(1, -4, 1, -4),
		Position = UDim2.fromOffset(2, 2),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(160, 160, 160),
		LightColor = Color3.fromRGB(255, 248, 236),
		LightDirection = Vector3.new(-1, -1.5, -1),
	}, box)
	if not model then return vp end
	local m = model:Clone()
	local cf, size = m:GetBoundingBox()
	local base = cf:ToObjectSpace(m:GetPivot())
	m.Parent = vp
	local cam = make("Camera", { FieldOfView = 34 }, vp)
	local r = size.Magnitude / 2
	cam.CFrame = CFrame.new(0, 0, r / math.tan(math.rad(17)) * 1.02)
	vp.CurrentCamera = cam
	local tilt = CFrame.Angles(0, 0, math.rad(35))
	local entry = { model = m, base = base, tilt = tilt, a = math.random() * math.pi * 2 }
	m:PivotTo(CFrame.Angles(0, entry.a, 0) * tilt * base)
	table.insert(spinners, entry)
	return vp
end

function UI.new(Config, icons, callbacks)
	local self = setmetatable({}, UI)
	self.Config = Config
	self.C = Config.Colors
	self.cb = callbacks
	self.icons = icons
	self.spinners = {}
	self.invSpinners = {}
	self.mode = nil
	local C = self.C

	local gui = make("ScreenGui", {
		Name = "ShedShopGui",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 5,
		Enabled = true,
	}, callbacks.parent)
	self.gui = gui
	self.scales = {}

	-- sounds (2D: parented to the gui)
	self.sClick = make("Sound", { Name = "Click", SoundId = "rbxassetid://" .. Config.Sounds.Click, Volume = 0.45 }, gui)
	self.sBuy = make("Sound", { Name = "Buy", SoundId = "rbxassetid://" .. Config.Sounds.Buy, Volume = 0.5 }, gui)

	-- bottom row: SHOP / LEAVE / INVENTORY (widths 140 / 145 / 200, row centred on the screen)
	local row = make("Frame", { Name = "Buttons", BackgroundTransparency = 1, Size = UDim2.fromOffset(530, 62), AnchorPoint = Vector2.new(0.5, 1), Visible = false }, gui)
	table.insert(self.scales, make("UIScale", {}, row))
	self.row = row
	self.buttons = {}
	for _, b in ipairs({ { "Shop", "SHOP", 140, 74.5 }, { "Leave", "LEAVE", 145, 235 }, { "Inventory", "INVENTORY", 200, 425.5 } }) do
		local btn, lbl, sc = plaque(row, b[1], b[3], 58, b[2], 30, C)
		btn.Position = UDim2.fromOffset(b[4], 31)
		sc.Scale = 0
		table.insert(self.buttons, { btn = btn, lbl = lbl, sc = sc, id = b[1] })
		self:_hover(btn, lbl, sc)
		btn.Activated:Connect(function()
			if self.mode ~= "buttons" then return end
			self:_click(sc)
			local f = self.cb["on" .. b[1]]
			if f then f() end
		end)
	end

	-- SHOP panel
	local shop, body = panelFrame(gui, "ShopPanel", C)
	table.insert(self.scales, make("UIScale", {}, shop))
	self.shop = shop
	local back, backLbl, backSc = plaque(body, "Back", 64, 32, "BACK", 18, C)
	back.Position = UDim2.fromOffset(44, 54)
	self:_hover(back, backLbl, backSc)
	back.Activated:Connect(function()
		if self.mode ~= "shop" then return end
		self:_click(backSc)
		if self.cb.onBack then self.cb.onBack() end
	end)
	self.shopBack = back
	text(body, { Name = "Title", Text = "SHOP", TextSize = 52, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromOffset(230, 52), Size = UDim2.fromOffset(150, 52), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.Text })
	self.coinsLbl = text(body, { Name = "Coins", Text = "COINS 0", TextSize = 25, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromOffset(230, 100), Size = UDim2.fromOffset(200, 28), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.Coins })
	make("Frame", { Name = "Divider", BackgroundColor3 = Color3.fromRGB(62, 60, 56), BorderSizePixel = 0, Size = UDim2.fromOffset(212, 2), Position = UDim2.fromOffset(18, 126) }, body)
	self.coinValue = make("NumberValue", { Name = "CoinsShown", Value = 0 }, gui)
	self.coinValue.Changed:Connect(function(v)
		self.coinsLbl.Text = "COINS " .. math.floor(v + 0.5)
	end)

	self.rows = {}
	for i, item in ipairs(Config.Items) do
		local r = self:_row(body, item, ROW_Y0 + (i - 1) * ROW_STEP, self.spinners)
		r.Activated:Connect(function()
			if self.mode ~= "shop" then return end
			self:_click(nil)
			if self.cb.onBuy then self.cb.onBuy(item.id) end
		end)
		table.insert(self.rows, r)
	end
	self.bought = text(body, { Name = "Bought", Text = "", TextSize = 25, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(121, 410), Size = UDim2.fromOffset(240, 30), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.Bought })
	self.boughtSc = make("UIScale", { Scale = 1 }, self.bought)

	-- INVENTORY panel (same sheet)
	local inv, ibody = panelFrame(gui, "InventoryPanel", C)
	table.insert(self.scales, make("UIScale", {}, inv))
	self.inv = inv
	self.invBody = ibody
	local iback, ibackLbl, ibackSc = plaque(ibody, "Back", 64, 32, "BACK", 18, C)
	iback.Position = UDim2.fromOffset(44, 54)
	self:_hover(iback, ibackLbl, ibackSc)
	iback.Activated:Connect(function()
		if self.mode ~= "inventory" then return end
		self:_click(ibackSc)
		if self.cb.onBack then self.cb.onBack() end
	end)
	self.invBack = iback
	text(ibody, { Name = "Title", Text = "INVENTORY", TextSize = 32, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromOffset(230, 52), Size = UDim2.fromOffset(150, 52), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.Text })
	make("Frame", { Name = "Divider", BackgroundColor3 = Color3.fromRGB(62, 60, 56), BorderSizePixel = 0, Size = UDim2.fromOffset(212, 2), Position = UDim2.fromOffset(18, 126) }, ibody)
	self.invEmpty = text(ibody, { Name = "Empty", Text = "NOTHING YET", TextSize = 22, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(121, 200), Size = UDim2.fromOffset(230, 30), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.Desc })

	self:_layout()
	self.vpConn = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		self:_layout()
	end)
	self.spinConn = RunService.RenderStepped:Connect(function(dt)
		if self.mode ~= "shop" and self.mode ~= "inventory" then return end
		for _, list in ipairs({ self.spinners, self.invSpinners }) do
			for _, s in ipairs(list) do
				if s.model.Parent then
					s.a += dt * 1.25
					s.model:PivotTo(CFrame.Angles(0, s.a, 0) * s.tilt * s.base)
				end
			end
		end
	end)
	return self
end

-- one item row: bordered strip with an icon box, the name and the small description (no price shown)
function UI:_row(parent, item, y, spinners, extra)
	local C = self.C
	local r = make("TextButton", {
		Name = item.id,
		Size = UDim2.fromOffset(228, 72),
		Position = UDim2.fromOffset(ROW_X, y),
		BackgroundColor3 = Color3.fromRGB(13, 13, 13),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Selectable = true,
	}, parent)
	r:SetAttribute("Y", y)
	local stroke = make("UIStroke", { Color = Color3.fromRGB(74, 72, 68), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, r)
	local box = make("Frame", { Name = "IconBox", Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = Color3.fromRGB(30, 30, 29), BorderSizePixel = 0 }, r)
	make("UIStroke", { Color = Color3.fromRGB(138, 134, 126), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, box)
	chips(box, 60, 60, 4, #item.id * 13, 2, Color3.fromRGB(40, 40, 38))
	iconViewport(box, self.icons and self.icons:FindFirstChild(item.id), spinners)
	text(r, { Name = "ItemName", Text = item.name, TextSize = 21, Position = UDim2.fromOffset(76, 4), Size = UDim2.fromOffset(150, 24), TextColor3 = C.Text })
	text(r, { Name = "Desc", Text = extra or item.desc, TextSize = 11, Position = UDim2.fromOffset(77, 29), Size = UDim2.fromOffset(150, 40), TextYAlignment = Enum.TextYAlignment.Top, LineHeight = 0.95, TextColor3 = C.Desc })
	r.MouseEnter:Connect(function()
		tw(r, 0.12, { Position = UDim2.fromOffset(ROW_X - 6, y) })
		tw(stroke, 0.12, { Color = Color3.fromRGB(150, 146, 138) })
	end)
	r.MouseLeave:Connect(function()
		tw(r, 0.15, { Position = UDim2.fromOffset(ROW_X, y) })
		tw(stroke, 0.15, { Color = Color3.fromRGB(74, 72, 68) })
	end)
	return r
end

function UI:_hover(btn, lbl, sc)
	btn.MouseEnter:Connect(function()
		if sc.Scale > 0.9 then tw(sc, 0.1, { Scale = 1.06 }) end
		tw(lbl, 0.1, { TextColor3 = Color3.new(1, 1, 1) })
	end)
	btn.MouseLeave:Connect(function()
		if sc.Scale > 0.9 then tw(sc, 0.12, { Scale = 1 }) end
		tw(lbl, 0.12, { TextColor3 = self.C.Text })
	end)
end

function UI:_click(sc)
	self.sClick.PlaybackSpeed = 0.95 + math.random() * 0.1
	self.sClick:Play()
	if sc then
		sc.Scale = 0.93
		tw(sc, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end

function UI:_layout()
	local vp = workspace.CurrentCamera.ViewportSize
	if vp.Y < 10 then return end
	local s = vp.Y / DESIGN_H
	for _, sc in ipairs(self.scales) do sc.Scale = s end
	self.row.Position = UDim2.new(0.5, 0, 1 - 72 / DESIGN_H, 0)
	-- the panel's left edge sits ~60 design px right of the screen centre; keep it on narrow screens
	local w = (PANEL_W + 8) * s
	self.shownX = math.max(8 * s, math.min(vp.X * 0.5 + 60 * s, vp.X - w - 6 * s))
	self.hiddenX = vp.X + 16 * s
	for _, p in ipairs({ self.shop, self.inv }) do
		local open = (p == self.shop and self.mode == "shop") or (p == self.inv and self.mode == "inventory")
		p.Position = UDim2.new(0, open and self.shownX or self.hiddenX, 0.5, 0)
	end
end

function UI:_select(obj)
	if UserInputService.GamepadEnabled then GuiService.SelectedObject = obj end
end

function UI:ShowButtons()
	self.mode = "buttons"
	self.row.Visible = true
	for i, b in ipairs(self.buttons) do
		b.sc.Scale = 0
		tw(b.sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, (i - 1) * 0.08)
	end
	self:_select(self.buttons[1].btn)
end

function UI:HideButtons()
	for i, b in ipairs(self.buttons) do
		tw(b.sc, 0.14, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, (i - 1) * 0.03)
	end
	task.delay(0.22, function()
		if self.mode ~= "buttons" then self.row.Visible = false end
	end)
end

local function slideRows(rows)
	for i, r in ipairs(rows) do
		local y = r:GetAttribute("Y")
		r.Position = UDim2.fromOffset(ROW_X + 250, y)
		tw(r, 0.34, { Position = UDim2.fromOffset(ROW_X, y) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0.12 + (i - 1) * 0.09)
	end
end

function UI:_slideIn(panel)
	panel.Visible = true
	panel.Position = UDim2.new(0, self.hiddenX, 0.5, 0)
	tw(panel, 0.4, { Position = UDim2.new(0, self.shownX, 0.5, 0) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
end

function UI:_slideOut(panel)
	tw(panel, 0.28, { Position = UDim2.new(0, self.hiddenX, 0.5, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.3, function()
		if (panel == self.shop and self.mode ~= "shop") or (panel == self.inv and self.mode ~= "inventory") then
			panel.Visible = false
		end
	end)
end

function UI:OpenShop(coins)
	self.mode = "shop"
	self:HideButtons()
	self.bought.Text = ""
	self:_slideIn(self.shop)
	slideRows(self.rows)
	self:SetCoins(coins, 0, 0.7)
	self:_select(self.rows[1])
end

function UI:OpenInventory(list)
	self.mode = "inventory"
	self:HideButtons()
	for _, c in ipairs(self.invBody:GetChildren()) do
		if c:GetAttribute("Y") then c:Destroy() end
	end
	table.clear(self.invSpinners)
	local rows = {}
	for _, item in ipairs(self.Config.Items) do
		local n = list[item.id]
		if n and n > 0 then
			local r = self:_row(self.invBody, item, ROW_Y0 + #rows * ROW_STEP, self.invSpinners, "OWNED x" .. n)
			table.insert(rows, r)
		end
	end
	self.invEmpty.Visible = #rows == 0
	self:_slideIn(self.inv)
	slideRows(rows)
	self:_select(rows[1] or self.invBack)
end

function UI:Back()
	local p = self.mode == "inventory" and self.inv or self.shop
	self.mode = "buttons"
	self:_slideOut(p)
	task.delay(0.12, function()
		if self.mode == "buttons" then self:ShowButtons() end
	end)
end

function UI:SetCoins(n, from, dur)
	if from then self.coinValue.Value = from end
	if self.coinTween then self.coinTween:Cancel() end
	self.coinTween = tw(self.coinValue, dur or 0.45, { Value = n }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
end

local function pop(lbl, sc, msg, color)
	lbl.Text = msg
	lbl.TextColor3 = color
	sc.Scale = 0.45
	tw(sc, 0.28, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

function UI:Bought(itemName, coins)
	self.sBuy:Play()
	self:SetCoins(coins, nil, 0.45)
	pop(self.bought, self.boughtSc, "BOUGHT " .. itemName, self.C.Bought)
end

function UI:Fail(msg)
	pop(self.bought, self.boughtSc, msg, Color3.fromRGB(214, 150, 128))
end

function UI:CloseAll()
	local was = self.mode
	self.mode = nil
	self:HideButtons()
	if was == "shop" then self:_slideOut(self.shop) end
	if was == "inventory" then self:_slideOut(self.inv) end
	GuiService.SelectedObject = nil
end

function UI:Destroy()
	if self.vpConn then self.vpConn:Disconnect() end
	if self.spinConn then self.spinConn:Disconnect() end
	self.gui:Destroy()
end

return UI
