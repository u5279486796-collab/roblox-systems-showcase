-- ReplicatedStorage.ShedShop.Config
-- Walk-up shop booth:
-- grey wall with hanging ivy, a roller shutter that rolls up as you walk near and back down when you leave,
-- a lit back room (diamond-plate shelves, CRT TV, syringe, olive crates, till), a shopkeeper in a striped shirt,
-- red tie and a plain catalog cap whose head follows your mouse. "Enter Shop" cuts the camera to a close-up with
-- SHOP / LEAVE / INVENTORY, SHOP opens the coin panel (count-up coins, spinning item icons, BOUGHT <ITEM> pop).
local Config = {}

Config.StartCoins = 76 -- coins a new player starts with (demo)

-- order = order in the panel. desc keeps its line breaks.
Config.Items = {
	{ id = "Syringe", name = "SYRINGE", desc = "HEALS AND\nREGROWS\nLOST LIMBS", price = 25 },
	{ id = "Pistol", name = "PISTOL", desc = "SHOOTS AND TEARS\nLIMBS OFF", price = 100 },
}

Config.Shutter = {
	OpenRange = 17, -- studs from the counter front: rolls up
	CloseRange = 22, -- rolls back down once everyone is further than this
	Time = 1.25, -- seconds for a full roll
}

Config.Prompt = { Text = "Enter Shop", Key = Enum.KeyCode.E, Gamepad = Enum.KeyCode.ButtonX, Distance = 8 }

Config.Camera = {
	In = 0.55, -- tween into the close-up
	Out = 0.45, -- tween back out on LEAVE
	Fov = 62,
	ShopYaw = 0.45, -- radians: the camera turns right when a panel opens, so he sits at the left edge
	PanTime = 0.4,
}

Config.Faces = { -- classic faces the keeper cycles through (catalog face assets, textures read by ShopBuild)
	CheckIt = 7074786,
	Smile = 144075659,
	SillyFun = 7699174,
}
Config.Shirt = 103265709700015 -- light-blue striped shirt, red striped tie, pocket
-- plain baseball cap (catalog hat, "Baseball Cap" by Luka's Workshop, khaki). Same cap in other colours:
-- black 18221936970, pink 18221920297, light blue 18221906655; plain white 18221928871. 0 = no cap.
Config.Cap = 18221840049

Config.Sounds = { -- ProSoundEffects (Roblox-licensed)
	Shutter = 9116843561, -- Metal Shake Clatter 10
	Click = 9120300134, -- Typewriter Key 2
	Buy = 9113728049, -- Cash Register 2
}

Config.Colors = {
	Text = Color3.fromRGB(236, 233, 226),
	Coins = Color3.fromRGB(214, 196, 140),
	Bought = Color3.fromRGB(200, 222, 156),
	Desc = Color3.fromRGB(188, 186, 180),
	Panel = Color3.fromRGB(10, 10, 10),
	Button = Color3.fromRGB(34, 33, 31),
}

return Config
