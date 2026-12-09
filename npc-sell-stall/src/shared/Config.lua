-- ReplicatedStorage.FarmerStall.Config
-- Farmer Jeff's sell stall: a studded market stall with a striped awning and a SELL STUFF sign. "Talk" (E) -> Jeff
-- types "Got anything to sell?" above his head, then a numbered list of replies appears on the right of the
-- screen. The reply you pick is typed above YOUR head, then Jeff answers above his. Option 4,
-- "Tell me more about you", plays Jeff's back story.
local Config = {}

Config.Npc = {
	Name = "Jeff",
	-- catalog outfit (R6, classic clothing + accessories)
	Shirt = 135978357950269, -- "Farmer Overalls [+]": red plaid sleeves, denim bib
	Pants = 3952078178, -- "Overalls": light denim
	Hat = 102801020640137, -- "Straw Hat": frayed brim, red band
	Beard = 100554891903488, -- "Brown Beard": short, round the mouth
	Face = 144075659, -- classic Smile
	Skin = Color3.fromRGB(234, 184, 146),
}

Config.Prompt = { Action = "Talk", Key = Enum.KeyCode.E, Gamepad = Enum.KeyCode.ButtonX, Distance = 10 }
Config.TalkRange = 16 -- walk further than this from Jeff and the conversation closes

Config.Text = {
	TypeSpeed = 60, -- characters per second (a short line types in about a third of a second)
	HoldBase = 0.5, -- seconds a finished line stays up...
	HoldPerChar = 0.03, -- ...plus this per character, so the long back-story lines can be read
	Fade = 0.25,
	RowChars = 34, -- characters per row above a head before it wraps
	RowStuds = 0.55, -- height of one row of speech above a head, in studs
}

Config.Greeting = "Got anything to sell?"

-- shown as  #n ["text"]  in this order; number keys pick them too
Config.Options = {
	{ id = "SellAll", text = "I want to sell my inventory" },
	{ id = "SellHeld", text = "I want to sell this" },
	{ id = "Worth", text = "How much is this worth?" },
	{ id = "About", text = "Tell me more about you" },
	{ id = "Bye", text = "Nevermind" },
}

-- {crop} = crop name, {coins} = amount
Config.Replies = {
	Nothing = "I don't see anything...", -- asked about a held item while holding no crop
	NoCrops = "You ain't got anything I can buy!",
	SoldAll = "Pleasure doin' business! That's {coins}¢ for the lot.",
	SoldOne = "Fine {crop}! Here's {coins}¢.",
	Worth = "That {crop}? I'd give you {coins}¢ for it.",
	Bye = "Alright, see ya 'round!",
}

-- option 4: typed one line after another
Config.Backstory = {
	"Name's Jeff. Been farmin' this patch since I was knee-high to a corn stalk.",
	"My grandpappy built this stall with his own two hands... and a whole lotta nails.",
	"One summer a hailstorm flattened every crop for miles. All but one stubborn little carrot.",
	"I sold that carrot for a single coin, planted its seeds, and never looked back.",
	"So whatever you grow, you bring it to ol' Jeff. I pay fair. Mostly.",
}

-- what Jeff buys: price per KG; a crop's weight is rolled when it is handed out
Config.Crops = {
	Carrot = { price = 18, kg = { 0.3, 2.0 } },
	Tomato = { price = 30, kg = { 0.4, 2.5 } },
	Corn = { price = 45, kg = { 0.8, 3.0 } },
	Pumpkin = { price = 120, kg = { 2.0, 8.0 } },
}
Config.DemoCrops = { Enabled = true, Count = 6 } -- test stock in the backpack on every spawn (no farming here yet)
Config.StartCoins = 0
Config.Currency = "¢"

return Config
