-- Stoa: the welcome page.
-- Shown once per character, a few seconds into the first login, out of
-- combat: a short wizard that walks through where to start (by hand, from a
-- saved setup or as Stoa ships), what each spec plays, the look, what a
-- fight does to the console, how much of Stoa to use and the other addons
-- Stoa found. /stoa welcome brings it back.
local _, ns = ...
local Stoa = ns.Stoa
local UI = Stoa.UI

local Welcome = {}
Stoa.Welcome = Welcome

local WIDTH, HEIGHT = 860, 600
local HEADER, FOOTER = 64, 62
local RAIL = 190
local PAD = Stoa.space.xl
local STEP_ORDER = { "start", "specs", "look", "combat", "preset", "frames", "addons", "ready" }
local CLASS_DEFAULT_WORD = "  (class default)"
local WELCOME_THEMES = { "Bone", "Tide", "Graphite", "Matte", "Ice", "Ember", "Class" }
local WELCOME_THEME_SET = {}
for _, name in ipairs(WELCOME_THEMES) do WELCOME_THEME_SET[name] = true end

local function slotRole(slot)
	local chosen = Stoa.char.roles["slot" .. slot]
	if chosen and chosen ~= "AUTO" then return chosen, false end
	return Stoa:DefaultRole(), true
end

-- Presets ---------------------------------------------------------------------
-- Four starting points. Every preset first puts the settings any preset
-- touches back to their defaults, then applies its own changes, so picking
-- one after another never leaves leftovers. Skins and the like only change
-- after /reload.
-- Full is how Stoa ships; the other two are described against it, so the
-- page says exactly what a choice takes away.
local PRESET_WORDS = {
	full = { "Full", "Everything on, as STOA ships: tooltip details, the quest line, At a glance, every bar row out of combat, and STOA's look on windows, bags, tooltips, the top of the screen and nameplates." },
	slim = { "Slim", "The console as one plain line: level, health and mana, and a word each for Ready, Journey and Company, whose pages open on hover. Chat and the bars stand above it; no At a glance." },
	minimal = { "Minimal", "No console. Health and mana rest as two faint arcs around your character and the Halo rises in a fight; the target and party rest faint out of combat. STOA's look and comforts stay." },
	quiet = { "Quiet", "Fewer words than Full: no tooltip details, quest line or At a glance; the Cooldown Manager's rows hidden; the click grid folded for healers, hidden otherwise. STOA's look stays." },
	classic = { "Classic feel", "Blizzard's own windows, bags, character sheet, spellbook and talents, experience bar, tooltips, top of screen and nameplates instead of STOA's. The console, Halo, frames and words stay as in Full." },
	taer = { "Same as Designer", "Full as its designer plays it: painted frames, three bar rows, a longer calm, the loot feed in the world, faded nameplates, quests accepted for you and the designer's Edit Mode layout." },
}

-- Same as Designer's own changes against Full ("taer" in saved settings).
-- "db" means the account settings. It also switches to the designer's Edit
-- Mode layout (Modules/QoL/Layout.lua) when the page finishes.
local TAER = {
	{ "db", "theme", "Bone" }, { "db", "ornament", "painted" }, { "db", "calm", "8" },
	{ "CombatBar", "rows", "3" }, { "CombatBar", "healerRows", "3" },
	{ "Comforts", "acceptQuests", true },
	{ "Loot", "show", "WORLD" },
	{ "Manager", "enabled", true },
	{ "Plates", "fade", 25 }, { "Plates", "fadeChoice", "25" }, { "Plates", "marker", "glow" },
	{ "Social", "declineStrangerGuildInvites", false },
}
local ACCOUNT_DEFAULTS = { ornament = "plain", calm = "5" }
-- Kept when leaving the preset: a theme is the player's own pick.
local KEEP_ON_LEAVE = { theme = true }
local SKINS = { "Windows", "MoreWindows", "Bags", "Character", "XPBar", "Tooltip", "Top", "Plates" }

-- Settings every preset resets: { module, key }.
local TOUCHED = {
	{ "Tooltip", "unitDetails" }, { "Kit", "questLine" }, { "Party", "clickGrid" },
	{ "Tally", "enabled" },
	{ "Grimoire", "slim" }, { "Grimoire", "enabled" },
	{ "Halo", "restArcs" }, { "Halo", "restFade" }, { "Party", "restFade" },
	{ "Party", "strips" }, { "Halo", "targetStrip" },
	{ "Spellbook", "layout" }, { "Spellbook", "talents" },
}

local function playsHealer()
	for slot = 1, 2 do
		if slotRole(slot) == "HEALER" then return true end
	end
	return false
end

-- What each preset changes, as { module, key, value }.
local function changesFor(name)
	local list = {}
	if name == "slim" then
		list[#list + 1] = { "Grimoire", "slim", true }
		list[#list + 1] = { "Party", "strips", true }
		list[#list + 1] = { "Halo", "targetStrip", true }
	elseif name == "minimal" then
		list[#list + 1] = { "Grimoire", "enabled", false }
		list[#list + 1] = { "Halo", "restArcs", true }
		list[#list + 1] = { "Halo", "restFade", true }
		list[#list + 1] = { "Party", "restFade", true }
		list[#list + 1] = { "Party", "strips", true }
		list[#list + 1] = { "Halo", "targetStrip", true }
	elseif name == "quiet" then
		list[#list + 1] = { "Tooltip", "unitDetails", false }
		list[#list + 1] = { "Kit", "questLine", false }
		-- The grid only matters to healers, who keep it folded.
		list[#list + 1] = { "Party", "clickGrid", playsHealer() and "fold" or "hidden" }
		list[#list + 1] = { "Tally", "enabled", false }
	elseif name == "classic" then
		for _, module in ipairs(SKINS) do list[#list + 1] = { module, "enabled", false } end
		list[#list + 1] = { "Spellbook", "layout", false }
		list[#list + 1] = { "Spellbook", "talents", false }
	elseif name == "taer" then
		for _, change in ipairs(TAER) do list[#list + 1] = change end
	end
	return list
end

local function setValue(module, key, value)
	if module == "db" then
		if key == "theme" then
			if value and Stoa.db.theme ~= value then Stoa:SetTheme(value) end
			return
		end
		Stoa.db[key] = value
		return
	end
	local m = Stoa.modules[module]
	if m and m.db then m.db[key] = value end
end

local function defaultOf(module, key)
	if module == "db" then return ACCOUNT_DEFAULTS[key] end
	local m = Stoa.modules[module]
	if key == "enabled" then
		-- Most modules start on; a few (the Cooldown Manager) start off.
		if m and m.defaults and m.defaults.enabled ~= nil then return m.defaults.enabled end
		return true
	end
	return m and m.defaults[key]
end

-- Returns true, or false for a name that isn't a preset.
function Welcome:ApplyPreset(name)
	if not PRESET_WORDS[name] then return false end
	for _, entry in ipairs(TOUCHED) do setValue(entry[1], entry[2], defaultOf(entry[1], entry[2])) end
	-- Leaving Taer puts its own changes back; other presets leave those
	-- settings as the player set them.
	if Stoa.db.preset == "taer" and name ~= "taer" then
		for _, entry in ipairs(TAER) do
			if not (entry[1] == "db" and KEEP_ON_LEAVE[entry[2]]) then
				setValue(entry[1], entry[2], defaultOf(entry[1], entry[2]))
			end
		end
	end
	for _, module in ipairs(SKINS) do setValue(module, "enabled", true) end
	local comforts = Stoa.modules.Comforts
	if comforts and comforts.db then
		for key, value in pairs(comforts.defaults) do comforts.db[key] = value end
	end
	for _, change in ipairs(changesFor(name)) do setValue(change[1], change[2], change[3]) end
	Stoa.db.preset = name
	-- (How much, below, sets this again after a preset.)
	Stoa.db.around = nil
	-- Until the next reload the page asks for one.
	self.applied = name
	-- The settings these change are read when the UI loads.
	local party = Stoa.modules.Party
	if party and party.SetGridMode and party.db then party:SetGridMode(party.db.clickGrid) end
	return true
end

-- How much, as two answers ------------------------------------------------------
-- The console (full, slim or none) and everything around it (standard or
-- quiet). Each pair starts from the preset that carries its Edit Mode
-- layout, then sets the parts Quiet means, so any console goes with either.
local QUIET_ON = {
	{ "Party", "strips", true }, { "Halo", "targetStrip", true },
	{ "Halo", "restFade", true }, { "Party", "restFade", true },
	{ "Tooltip", "unitDetails", false }, { "Kit", "questLine", false },
	{ "Tally", "enabled", false },
}

function Welcome:Mix()
	local console = Stoa.modules.Grimoire
	local db = console and console.db
	local shape = "full"
	if db and db.enabled == false then shape = "none" elseif db and db.slim then shape = "slim" end
	local around = Stoa.db.around
	if around ~= "standard" and around ~= "quiet" then
		local party = Stoa.modules.Party
		around = ((party and party.db and party.db.strips) or Stoa.db.preset == "quiet") and "quiet" or "standard"
	end
	return shape, around
end

function Welcome:ApplyMix(shape, around)
	local base = shape == "slim" and "slim" or shape == "none" and "minimal" or (around == "quiet" and "quiet" or "full")
	self:ApplyPreset(base)
	for _, entry in ipairs(QUIET_ON) do
		if around == "quiet" then
			setValue(entry[1], entry[2], entry[3])
		else
			setValue(entry[1], entry[2], defaultOf(entry[1], entry[2]))
		end
	end
	-- The grid only matters to healers, who keep it folded when quiet.
	setValue("Party", "clickGrid", around == "quiet" and (playsHealer() and "fold" or "hidden") or defaultOf("Party", "clickGrid"))
	Stoa.db.around = around
	local party = Stoa.modules.Party
	if party and party.SetGridMode and party.db then party:SetGridMode(party.db.clickGrid) end
end

-- The wizard ------------------------------------------------------------------
-- One window, a step at a time: where to start, what each spec plays, the
-- look, what happens in a fight, how much of Stoa, the other addons Stoa
-- found (only when it found some) and a last look before finishing. A step
-- rail on the left goes back to any step already seen. Choices that need a
-- reload (a preset, the ornament, the Halo on or off, another addon turned
-- off, a saved setup) wait for Finish, which reloads once.

local BODY_X = RAIL + PAD
local BODY_W = WIDTH - BODY_X - PAD
local BODY_TOP = HEADER + 22
local GAP = 10

local STEP_TITLES = {
	start = "Welcome", specs = "Your specs", look = "Look", combat = "In combat",
	preset = "How much", frames = "Target and frames", addons = "Other addons", ready = "Ready",
}
local CLASS_THEME_ORDER = { "Warrior", "Paladin", "Hunter", "Rogue", "Priest", "Shaman", "Mage", "Warlock", "Druid" }
local VISION_WORDS = { Standard = "Standard", RedGreen = "Red-green", BlueYellow = "Blue-yellow", NoColour = "No colour" }
local COMBAT_ORDER = { "fold", "open", "none" }
local COMBAT_WORDS = {
	fold = { "Fold the console, the Halo rises", "Chat and pages fold to a thin line; health, mana and your spells gather around your character." },
	open = { "Keep the console open, the Halo rises too", "Everything stays where it is; the Halo adds itself around your character." },
	none = { "Keep the console open, no Halo", "For players who use other unit frames. STOA looks the same in and out of a fight." },
}
local CALMS = { "1", "3", "5", "8" }
local MAX_SETUPS = 4

local function halo()
	return Stoa.modules.Halo and Stoa.modules.Halo.db
end

-- The combat choice as one word: the console and the Halo go together, so
-- the console never folds with no Halo to take its place.
local function combatChoice()
	local db = halo()
	if db and db.enabled == false then return "none" end
	return Stoa.db.combatConsole == "open" and "open" or "fold"
end

local function setCombat(choice)
	local db = halo()
	if db then db.enabled = choice ~= "none" end
	Stoa.db.combatConsole = choice
	local console = Stoa.modules.Grimoire
	if console and console.Refold then console:Refold() end
end

local function themeWord(name)
	return name == "Class" and "Your class" or name
end

-- A wide choice: a title in the sans and a line under it in muted.
local function card(parent, width, height, title, onClick)
	local button = UI.button(parent, title, width, onClick)
	button:SetHeight(height)
	button.text:ClearAllPoints()
	button.text:SetPoint("TOPLEFT", 16, -11)
	button.text:SetPoint("RIGHT", -16, 0)
	button.text:SetJustifyH("LEFT")
	Stoa:SetFont(button.text, "sans", Stoa.typeSize.label)
	local sub = UI.text(button, "sans", Stoa.typeSize.body, "muted")
	sub:SetPoint("TOPLEFT", button.text, "BOTTOMLEFT", 0, -4)
	sub:SetPoint("RIGHT", -16, 0)
	sub:SetJustifyV("TOP")
	button.sub = sub
	return button
end

local function lede(parent, text)
	local fs = UI.text(parent, "sans", Stoa.typeSize.label, "muted")
	fs:SetWidth(BODY_W - 40)
	fs:SetJustifyV("TOP")
	fs:SetText(text)
	return fs
end

-- Steps ------------------------------------------------------------------------

local builders = {}

local START_WORDS = "A handful of choices and your screen is ready. Each can be changed later in settings, and /stoa welcome brings this back."
local UPDATE_WORDS = "STOA 2.2 brings a third look, Slate. Here are all three; yours is marked. Nothing changes unless you pick another."
-- Which release's looks the update card last showed (once per account).
local LOOKS_EDITION = "2.2"
-- The two look cards with their pictures (built further down).
local materialCards

function builders.start(self, step)
	local hello = UI.text(step, "serif", Stoa.typeSize.display, "text")
	hello:SetPoint("TOPLEFT")
	hello:SetText("Welcome to STOA")
	step.hello = hello
	local words = lede(step, START_WORDS)
	words:SetPoint("TOPLEFT", hello, "BOTTOMLEFT", 0, -10)
	step.words = words
	step.top = 92
	if Stoa:MediaMissing() then
		local warn = lede(step, Stoa.RESTART_NOTE)
		warn:SetTextColor(Stoa:Color("danger"))
		warn:SetPoint("TOPLEFT", words, "BOTTOMLEFT", 0, -6)
		step.top = 116
	end
	step.cards = {}
	local options = {
		{ "guided", "Set it up with me", "A few short steps, about a minute." },
		{ "saved", "Use a saved setup", "Every character you play saves its setup when it logs out. Pick one to copy its frames, At a glance and combat rows." },
		{ "ships", "Start as STOA ships", "Full, the theme you have now and your class's usual roles. Nothing else to choose." },
	}
	for _, option in ipairs(options) do
		local id = option[1]
		local button = card(step, BODY_W, id == "saved" and 62 or 54, option[2], function()
			self.start = id
			if id == "saved" and not self.setup and self.setups[1] then self.setup = self.setups[1].key end
			self:Refresh()
		end)
		button.sub:SetText(option[3])
		button.id = id
		step.cards[#step.cards + 1] = button
	end
	-- For someone who already plays with STOA: every look is on the first
	-- page, so a new one is seen before anything is closed.
	-- Nothing changes unless the other look is picked.
	step.materialCards = materialCards(self, step, -step.top, function(material)
		local same = material == self.opened.material
		self.start = same and "keep" or "new"
		-- Back on their own look, their own theme too.
		if same and self.opened.theme and Stoa.db.theme ~= self.opened.theme then Stoa:SetTheme(self.opened.theme) end
	end)
	step.whole = UI.button(step, "Run the whole setup", 190, function()
		self.start = "guided"
		self:Move(1)
	end)
	step.whole:SetHeight(30)
	step.wholeNote = UI.text(step, "sans", Stoa.typeSize.caption, "muted")
	step.wholeNote:SetPoint("LEFT", step.whole, "RIGHT", 12, 0)
	step.wholeNote:SetText("Every step, starting from what you have now.")
	step.setupRows = {}
	for i = 1, MAX_SETUPS do
		local row = UI.button(step, "", BODY_W - 32, function(button)
			self.setup = button.key
			self:Refresh()
		end)
		row:SetHeight(28)
		row.text:ClearAllPoints()
		row.text:SetPoint("LEFT", 26, 0)
		row.text:SetJustifyH("LEFT")
		row.dot = UI.circle(row, "ARTWORK", 1, 8)
		row.dot:SetPoint("LEFT", 12, 0)
		row.what = UI.text(row, "sans", Stoa.typeSize.caption, "muted")
		row.what:SetPoint("LEFT", 170, 0)
		row.what:SetPoint("RIGHT", -12, 0)
		step.setupRows[i] = row
	end
end

function builders.specs(self, step)
	local words = lede(step, "STOA lays out the screen for the role you play. Each spec keeps its own layout, combat rows and At a glance lines, and switches with your spec.")
	words:SetPoint("TOPLEFT")
	local width = math.floor((BODY_W - 3 * 8) / 4)
	self.roleRows = {}
	for slot = 1, 2 do
		local y = -64 - (slot - 1) * 66
		local label = UI.caption(step, slot == 1 and "First spec plays" or "Second spec plays")
		label:SetPoint("TOPLEFT", 0, y)
		local note = UI.caption(step, "")
		note:SetPoint("LEFT", label, "RIGHT", 0, 0)
		local row = { note = note, buttons = {} }
		for i, role in ipairs(Stoa.ROLES) do
			local button = UI.button(step, Stoa.ROLE_LABELS[role], width, function()
				Stoa:SetRoleForSlot(slot, role)
				self:Refresh()
			end)
			button:SetHeight(30)
			button:SetPoint("TOPLEFT", (i - 1) * (width + 8), y - 18)
			row.buttons[role] = button
		end
		self.roleRows[slot] = row
	end
	local hint = lede(step, "Healers get their group frames beside the Halo and click-casting; tanks get a threat word and their own combat rows.")
	hint:SetPoint("TOPLEFT", 0, -208)
	Stoa:SetFont(hint, "sans", Stoa.typeSize.body)
	-- For a healing spec only: what the cards do under the mouse, and where
	-- to change it. The feature healers praise most and find last.
	local label = UI.caption(step, "Healing by click")
	label:SetPoint("TOPLEFT", 0, -262)
	local clicks = lede(step, "Your party cards cast when you click them, with their own bindings that leave your action bar keys alone. The click grid beside the cards shows what each click casts. Change them under Settings > Click bindings or /stoa clicks, and move the cards and the grid with /stoa unlock.")
	clicks:SetPoint("TOPLEFT", 0, -280)
	Stoa:SetFont(clicks, "sans", Stoa.typeSize.body)
	self.healerWords = { label, clicks }
end

-- Slate's preview: the console as separate rounded cards over the world,
-- a plain round portrait, and the same window and target, flat.
local function slatePreview(view, palette, piece, skin, words)
	for i, spec in ipairs({ { 92, "BOTTOMLEFT", 10 }, { 70, "BOTTOM", 0 }, { 92, "BOTTOMRIGHT", -10 } }) do
		local cardPiece = piece(spec[1], 28, spec[2], spec[3], 8)
		skin(cardPiece, "BACKGROUND", "CardFill.tga", nil, palette.panel, 0.94)
		skin(cardPiece, "BORDER", "CardEdge.tga", nil, palette.text, 0.14)
		if i ~= 2 then
			local row = cardPiece:CreateTexture(nil, "ARTWORK")
			row:SetSize(spec[1] - 30, 3)
			row:SetPoint("LEFT", 10, 0)
			row:SetColorTexture(palette.muted[1], palette.muted[2], palette.muted[3], 0.45)
		end
	end
	local disc = UI.circle(view, "ARTWORK", 2, 26)
	disc:SetPoint("BOTTOM", 0, 26)
	disc:SetColorTexture(palette.accent[1], palette.accent[2], palette.accent[3], 0.5)
	local window = piece(126, 76, "TOPLEFT", 12, -12)
	skin(window, "BACKGROUND", "WindowFill.tga", 12, palette.panel, 1)
	skin(window, "BORDER", "WindowEdge.tga", 12, palette.text, 0.14)
	local title = words(window, "sans", 12, "Character", palette.text)
	title:SetPoint("TOPLEFT", 12, -10)
	for i = 1, 2 do
		local row = window:CreateTexture(nil, "ARTWORK")
		row:SetSize(i == 1 and 90 or 64, 3)
		row:SetPoint("TOPLEFT", 12, -28 - i * 13)
		row:SetColorTexture(palette.muted[1], palette.muted[2], palette.muted[3], 0.45)
	end
	local target = piece(126, 44, "TOPRIGHT", -12, -28)
	skin(target, "BACKGROUND", "CardFill.tga", nil, palette.panel, 0.97)
	skin(target, "BORDER", "CardEdge.tga", nil, palette.text, 0.14)
	local name = words(target, "sans", 10, "Plains Buzzard", palette.text)
	name:SetPoint("TOPLEFT", 10, -8)
	local bar = piece(98, 9, "BOTTOMLEFT", target, "BOTTOMLEFT", 10, 9)
	skin(bar, "ARTWORK", "PlateFill.tga", 5, palette.hostile, 1)
	return view
end

-- A look drawn small from the art STOA already ships (no screenshot): a
-- window, a target and a strip of console in Leather, Matte black or
-- Slate. Its colours are the look's own, whatever theme is on.
local function lookPreview(parent, kind)
	local matte = kind == "matte"
	local view = CreateFrame("Frame", nil, parent)
	local palette = Stoa.themes[matte and "Matte" or kind == "slate" and "Ember" or "Bone"]
	local function piece(width, height, ...)
		local frame = CreateFrame("Frame", nil, view)
		frame:SetSize(width, height)
		frame:SetPoint(...)
		return frame
	end
	local function skin(frame, layer, file, margin, colour, alpha)
		local tex = UI.sliced(frame, layer, file, 0, margin, true)
		if tex and colour then tex:SetVertexColor(colour[1], colour[2], colour[3], alpha or 1) end
		return tex
	end
	local function words(frame, face, size, text, colour)
		local fs = frame:CreateFontString(nil, "OVERLAY")
		Stoa:SetFont(fs, face, size)
		fs:SetText(text)
		fs:SetTextColor(colour[1], colour[2], colour[3])
		return fs
	end
	local world = view:CreateTexture(nil, "BACKGROUND", nil, -8)
	world:SetAllPoints()
	world:SetColorTexture(0.17, 0.20, 0.21, 1)
	if kind == "slate" then return slatePreview(view, palette, piece, skin, words) end

	-- The console: leather under a brass line, or grained black under a
	-- fine light.
	local console = piece(10, 46, "BOTTOMLEFT")
	console:SetPoint("BOTTOMRIGHT")
	local hide = console:CreateTexture(nil, "BACKGROUND", nil, -6)
	hide:SetAllPoints()
	local rim = console:CreateTexture(nil, "ARTWORK")
	rim:SetPoint("TOPLEFT")
	rim:SetPoint("TOPRIGHT")
	if matte then
		hide:SetColorTexture(0.085, 0.09, 0.095, 1)
		local grain = console:CreateTexture(nil, "BACKGROUND", nil, -5)
		grain:SetAllPoints()
		grain:SetTexture(UI.GRAIN, "REPEAT", "REPEAT")
		-- The Smooth finish, one texel to the pixel near enough.
		grain:SetTexCoord(0, 2.3, 0, 0.36)
		grain:SetAlpha(0.07)
		rim:SetHeight(1)
		rim:SetColorTexture(1, 1, 1, 0.2)
	elseif kind == "classic" then
		-- The wall this character would get: stone, or timber for the Horde.
		local wall = UI.classicWall()
		hide:SetTexture(UI.MEDIA .. "Textures\\" .. UI.classicTile())
		hide:SetTexCoord(0, wall == "timber" and 0.3 or 0.6, 0, wall == "basalt" and 0.09 or 0.18)
		rim:SetHeight(1)
		rim:SetColorTexture(palette.accent[1], palette.accent[2], palette.accent[3], 0.55)
	else
		hide:SetTexture(UI.MEDIA .. "Textures\\ConsoleLeather")
		hide:SetTexCoord(0.2, 0.39, 0.3, 0.37)
		rim:SetHeight(1)
		rim:SetColorTexture(palette.accent[1], palette.accent[2], palette.accent[3], 0.55)
	end
	for i = 1, 2 do
		local well = piece(104, 26, i == 1 and "LEFT" or "RIGHT", console, i == 1 and "LEFT" or "RIGHT", i == 1 and 12 or -12, -2)
		skin(well, "BACKGROUND", matte and "SharpPlateFill.tga" or "PlateFill.tga", 5, { 0, 0, 0 }, 0.45)
	end
	-- The seal: the console's own medallion with its brass line, or the
	-- matte bezel, each around a coloured disc with a head and shoulders.
	local disc
	if matte then
		local bezel = console:CreateTexture(nil, "ARTWORK", nil, 1)
		bezel:SetSize(46, 46)
		bezel:SetPoint("CENTER", console, "TOP", 0, -5)
		bezel:SetTexture(UI.MEDIA .. "Textures\\MatteBezel")
		-- Solid behind the bezel, so the world doesn't show through it.
		local back = UI.circle(console, "ARTWORK", 0, 40)
		back:SetPoint("CENTER", bezel)
		back:SetColorTexture(0.085, 0.09, 0.095, 1)
		disc = UI.circle(console, "ARTWORK", 2, 26)
		disc:SetPoint("CENTER", bezel)
		disc:SetColorTexture(0.16, 0.24, 0.34, 1)
	else
		local seat
		local classic = kind == "classic"
		local arch = classic and (UI.forge() and "ForgeRing" or ("Classic" .. UI.classicWall():gsub("^%l", string.upper) .. "Arch"))
		for i, file in ipairs(classic and { arch } or { "ConsoleMedallion", "ConsoleMedallionLines" }) do
			local art = console:CreateTexture(nil, "ARTWORK", nil, i)
			-- Classic's arch is half the medallion's width, its trim painted in.
			art:SetSize(classic and 68 or 136, 68)
			art:SetPoint("CENTER", console, "TOP", 0, -1)
			art:SetTexture(UI.MEDIA .. "Textures\\" .. file)
			if i == 2 then art:SetVertexColor(palette.accent[1], palette.accent[2], palette.accent[3], 1) end
			seat = art
		end
		disc = UI.circle(console, "ARTWORK", 3, 28)
		disc:SetPoint("CENTER", seat, "CENTER", 0, -1)
		disc:SetColorTexture(0.3, 0.2, 0.14, 1)
	end
	local head = UI.circle(console, "ARTWORK", 4, 9)
	head:SetPoint("CENTER", disc, "CENTER", 0, 4)
	local shoulders = UI.circle(console, "ARTWORK", 4, 20)
	shoulders:SetPoint("CENTER", disc, "CENTER", 0, -12)
	-- (The shoulders stay inside the disc.)
	local inside = console:CreateMaskTexture()
	inside:SetTexture(UI.CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	inside:SetAllPoints(disc)
	shoulders:AddMaskTexture(inside)
	for _, part in ipairs({ head, shoulders }) do
		part:SetColorTexture(palette.text[1], palette.text[2], palette.text[3], 0.85)
	end

	-- A window with its title and two rows.
	local window = piece(126, 76, "TOPLEFT", 12, -12)
	skin(window, "BACKGROUND", matte and "SharpWindowFill.tga" or "WindowFill.tga", 12, palette.panel, 1)
	skin(window, "BORDER", matte and "SharpWindowEdge.tga" or "WindowEdge.tga", 12, palette.text, matte and 0.12 or 0.22)
	local title = words(window, "serif", 13, "Character", palette.text)
	title:SetPoint("TOPLEFT", 12, -10)
	for i = 1, 2 do
		local row = window:CreateTexture(nil, "ARTWORK")
		row:SetSize(i == 1 and 90 or 64, 3)
		row:SetPoint("TOPLEFT", 12, -28 - i * 13)
		row:SetColorTexture(palette.muted[1], palette.muted[2], palette.muted[3], 0.45)
	end

	-- A target.
	local target = piece(126, 44, "TOPRIGHT", -12, -28)
	skin(target, "BACKGROUND", matte and "MatteCardFill.tga" or "CardFill.tga", matte and UI.MATTE_SLICE or nil, palette.panel, 0.97)
	skin(target, "BORDER", matte and "MatteCard.tga" or "CardEdge.tga", matte and UI.MATTE_SLICE or nil, (not matte) and palette.accent or nil, 0.5)
	local name = words(target, "sans", 10, "Plains Buzzard", palette.text)
	name:SetPoint("TOPLEFT", 10, -8)
	local bar = piece(98, 9, "BOTTOMLEFT", target, "BOTTOMLEFT", 10, 9)
	if matte then
		local fill = bar:CreateTexture(nil, "ARTWORK")
		fill:SetAllPoints()
		fill:SetColorTexture(palette.hostile[1], palette.hostile[2], palette.hostile[3], 1)
	else
		skin(bar, "ARTWORK", "PlateFill.tga", 5, palette.hostile, 1)
	end
	return view
end

local MATERIALS = {
	{ "leather", "Leather", "Tooled leather and brass, warm round corners." },
	{ "matte", "Matte black", "Moulded black hardware, sharp corners." },
	{ "slate", "Slate", "Flat and modern: rounded cards, one sans." },
	{ "classic", "Classic", "A carved wall and an arch, the game's own letters." },
}
-- The previews are drawn for a half-width card and scaled into a third.
local PREVIEW_W = 290
local GRAINS = { { "satin", "Satin" }, { "soft", "Soft" }, { "smooth", "Smooth" }, { "fine", "Fine" } }
local PREVIEW_H = 150

-- `picked(material)` runs after a card sets the look.
materialCards = function(self, step, top, picked)
	local MATERIALS = MATERIALS
	if not Stoa:ShowsUnfinishedStyles() then MATERIALS = { MATERIALS[1], MATERIALS[2], MATERIALS[3] } end
	local half = math.floor((BODY_W - GAP * (#MATERIALS - 1)) / #MATERIALS)
	local cards = {}
	for i, entry in ipairs(MATERIALS) do
		local button = card(step, half, PREVIEW_H + 70, entry[2], function()
			Stoa.db.material = entry[1]
			-- Matte black hides the painted frames, and its own theme suits
			-- it; Slate takes Ember and the Halo's ground line.
			local stock = WELCOME_THEME_SET[Stoa.db.theme] and Stoa.db.theme ~= "Class"
			if entry[1] == "matte" and stock then Stoa:SetTheme("Matte") end
			if entry[1] == "slate" and stock and Stoa.db.theme ~= "Ice" then Stoa:SetTheme("Ember") end
			if entry[1] == "slate" then
				local halo = Stoa.modules.Halo and Stoa.modules.Halo.db
				if halo then
					halo.arcStyle = "line"
					if (halo.shape or "arcs") == "arcs" and not halo.arcsOnSlate then halo.shape, halo.shapeBySlate = "line", true end
				end
			else
				-- Another card after Slate takes back the line it brought.
				local halo = Stoa.modules.Halo and Stoa.modules.Halo.db
				if halo and halo.shapeBySlate and halo.shape == "line" then halo.shape = "arcs" end
				if halo then halo.shapeBySlate = nil end
			end
			if (entry[1] == "leather" or entry[1] == "classic") and (Stoa.db.theme == "Matte" or Stoa.db.theme == "Ice" or Stoa.db.theme == "Ember") then Stoa:SetTheme("Bone") end
			if picked then picked(entry[1]) end
			self:Refresh()
		end)
		button:SetPoint("TOPLEFT", (i - 1) * (half + GAP), top)
		button.sub:SetWordWrap(true)
		local view = lookPreview(button, entry[1])
		local scale = (half - 16) / PREVIEW_W
		view:SetScale(scale)
		view:SetSize(PREVIEW_W, PREVIEW_H)
		view:SetPoint("TOPLEFT", 8 / scale, -8 / scale)
		button.text:ClearAllPoints()
		button.text:SetPoint("TOPLEFT", 14, -(PREVIEW_H + 16))
		button.text:SetPoint("RIGHT", -14, 0)
		button.sub:SetText(entry[3])
		-- "Yours now", on the first page of version 2.
		button.tag = UI.text(button, "sans", Stoa.typeSize.caption, "muted", "RIGHT")
		button.tag:SetPoint("TOPRIGHT", -14, -(PREVIEW_H + 18))
		cards[entry[1]] = button
	end
	return cards
end

function builders.look(self, step)
	-- The three looks, always side by side.
	self.materialCards = materialCards(self, step, 0)
	local top = -(PREVIEW_H + 70 + 14)

	local label = UI.caption(step, "Theme")
	label:SetPoint("TOPLEFT", 0, top)
	self.themeButtons = {}
	local wide = math.floor((BODY_W - (#WELCOME_THEMES - 1) * 8) / #WELCOME_THEMES)
	for i, name in ipairs(WELCOME_THEMES) do
		local button = UI.button(step, themeWord(name), wide, function()
			Stoa:SetTheme(name)
			self:Refresh()
		end)
		button:SetHeight(28)
		button:SetPoint("TOPLEFT", (i - 1) * (wide + 8), top - 18)
		-- A dot of the theme's accent, as the class themes have, beside the
		-- word as one centred pair, so a long name never runs into it.
		local dot = UI.circle(button, "ARTWORK", 1, 8)
		button.text:ClearAllPoints()
		button.text:SetPoint("CENTER", 7, 0)
		dot:SetPoint("RIGHT", button.text, "LEFT", -6, 0)
		local accent = Stoa.themes[name] and Stoa.themes[name].accent
		if name == "Class" then
			local _, class = UnitClass("player")
			local colour = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
			accent = colour and { colour.r, colour.g, colour.b }
		end
		if accent then dot:SetColorTexture(accent[1], accent[2], accent[3], 1) else dot:Hide() end
		self.themeButtons[name] = button
	end
	-- Every class theme, each with a dot of its own accent.
	local small = math.floor((BODY_W - 4 * 6) / 5)
	for i, name in ipairs(CLASS_THEME_ORDER) do
		local button = UI.button(step, name, small, function()
			Stoa:SetTheme(name)
			self:Refresh()
		end)
		local column, line = (i - 1) % 5, math.floor((i - 1) / 5)
		button:SetPoint("TOPLEFT", column * (small + 6), top - 52 - line * 30)
		local dot = UI.circle(button, "ARTWORK", 1, 8)
		button.text:ClearAllPoints()
		button.text:SetPoint("CENTER", 7, 0)
		dot:SetPoint("RIGHT", button.text, "LEFT", -6, 0)
		local accent = Stoa.themes[name] and Stoa.themes[name].accent
		if accent then dot:SetColorTexture(accent[1], accent[2], accent[3], 1) end
		self.themeButtons[name] = button
	end
	top = top - 52 - 60 - 12

	-- One row, two short lists: the finish that goes with the look picked
	-- above (Leather's ornament, Matte's grain), and colour vision.
	local third = math.floor((BODY_W - 2 * GAP) / 3)
	local quarter = math.floor((third - 2 * 6) / 3)
	self.finishLabel = UI.caption(step, "Ornament")
	self.finishLabel:SetPoint("TOPLEFT", 0, top)
	self.ornamentButtons, self.grainButtons = {}, {}
	for i, entry in ipairs({ { "plain", "Plain" }, { "painted", "Painted" } }) do
		local button = UI.button(step, entry[2], quarter, function()
			Stoa.db.ornament = entry[1]
			self:Refresh()
		end)
		button:SetHeight(28)
		button:SetPoint("TOPLEFT", (i - 1) * (quarter + 6), top - 18)
		self.ornamentButtons[entry[1]] = button
	end
	-- Four grains share the room of the two ornaments' three.
	local grainW = math.floor((third - (#GRAINS - 1) * 4) / #GRAINS)
	for i, entry in ipairs(GRAINS) do
		local button = UI.button(step, entry[2], grainW, function()
			Stoa.db.grain = entry[1]
			UI.paintGrain()
			self:Refresh()
		end)
		button:SetHeight(28)
		button:SetPoint("TOPLEFT", (i - 1) * (grainW + 4), top - 18)
		self.grainButtons[entry[1]] = button
	end
	local vision = UI.caption(step, "Colour vision")
	vision:SetPoint("TOPLEFT", third + 2 * GAP, top)
	self.visionButtons = {}
	local count = #Stoa.visionOrder
	local each = math.floor((BODY_W - third - 2 * GAP - (count - 1) * 6) / count)
	for i, name in ipairs(Stoa.visionOrder) do
		local button = UI.button(step, VISION_WORDS[name] or name, each, function()
			Stoa:SetVision(name)
			self:Refresh()
		end)
		button:SetHeight(28)
		button:SetPoint("TOPLEFT", third + 2 * GAP + (i - 1) * (each + 6), top - 18)
		self.visionButtons[name] = button
	end
end

function builders.combat(self, step)
	local label = UI.caption(step, "When a fight starts")
	label:SetPoint("TOPLEFT")
	step.top = 18
	step.cards = {}
	for _, id in ipairs(COMBAT_ORDER) do
		local button = card(step, BODY_W, 54, COMBAT_WORDS[id][1], function()
			setCombat(id)
			self:Refresh()
		end)
		button.sub:SetText(COMBAT_WORDS[id][2])
		button.id = id
		step.cards[#step.cards + 1] = button
	end
	-- Only folding has a way back to tune.
	local nested = CreateFrame("Frame", nil, step)
	nested:SetSize(BODY_W - 32, 68)
	local after = UI.text(nested, "sans", Stoa.typeSize.body, "text")
	after:SetPoint("TOPLEFT", 0, -7)
	after:SetText("Open again after")
	self.calmButtons = {}
	for i, seconds in ipairs(CALMS) do
		local button = UI.button(nested, seconds .. " s", 56, function()
			Stoa.db.calm = seconds
			self:Refresh()
		end)
		button:SetPoint("TOPLEFT", 130 + (i - 1) * 62, 0)
		self.calmButtons[seconds] = button
	end
	local group = UI.button(nested, "Wait for your group", 180, function()
		Stoa.db.calmGroup = not Stoa.db.calmGroup
		self:Refresh()
	end)
	group:SetPoint("TOPLEFT", 0, -36)
	local groupNote = UI.text(nested, "sans", Stoa.typeSize.caption, "muted")
	groupNote:SetPoint("LEFT", group, "RIGHT", 12, 0)
	groupNote:SetPoint("RIGHT", 0, 0)
	groupNote:SetText("Between pulls, stays folded while anyone near you still fights.")
	self.groupButton = group
	step.nested = nested
	local note = UI.text(step, "sans", Stoa.typeSize.body, "muted")
	note:SetWidth(BODY_W)
	note:SetJustifyV("TOP")
	step.note = note
end

-- Six cards share the step, so each is a little shorter than the others'.

local CONSOLES = {
	{ "full", "Full", "The whole console with its pages." },
	{ "slim", "Slim", "The console as one line." },
	{ "none", "None", "No console; health and mana as two faint arcs." },
}
local AROUNDS = {
	{ "standard", "Standard", "Target and party as cards, tooltip details, the quest line and At a glance." },
	{ "quiet", "Quiet", "The slim version of everything: target and party as strips that fade at rest, and fewer words on tooltips and the console." },
}
local SHAPE_H = 62

-- A small drawing of the screen for a console choice.
local function shapeView(parent, shape)
	local view = CreateFrame("Frame", nil, parent)
	local world = view:CreateTexture(nil, "BACKGROUND")
	world:SetAllPoints()
	world:SetColorTexture(0.17, 0.20, 0.21, 1)
	local height = shape == "full" and 22 or shape == "slim" and 7 or 0
	if height > 0 then
		local band = view:CreateTexture(nil, "ARTWORK")
		band:SetPoint("BOTTOMLEFT")
		band:SetPoint("BOTTOMRIGHT")
		band:SetHeight(height)
		band:SetColorTexture(0.07, 0.075, 0.08, 1)
		local rim = view:CreateTexture(nil, "OVERLAY")
		rim:SetPoint("BOTTOMLEFT", band, "TOPLEFT")
		rim:SetPoint("BOTTOMRIGHT", band, "TOPRIGHT")
		rim:SetHeight(1)
		rim:SetColorTexture(1, 1, 1, 0.25)
	end
	-- The character, with health and mana beside it where there's no console.
	local figure = UI.circle(view, "ARTWORK", 1, 8)
	figure:SetPoint("CENTER", 0, 10)
	figure:SetColorTexture(1, 1, 1, 0.5)
	if shape == "none" then
		for side = -1, 1, 2 do
			local arc = view:CreateTexture(nil, "ARTWORK")
			arc:SetSize(2, 20)
			arc:SetPoint("CENTER", figure, "CENTER", side * 12, 0)
			if side < 0 then arc:SetColorTexture(0.9, 0.87, 0.8, 0.8) else arc:SetColorTexture(0.44, 0.61, 1, 0.8) end
		end
	end
	return view
end

function builders.preset(self, step)
	local third = math.floor((BODY_W - 2 * GAP) / 3)
	local half = math.floor((BODY_W - GAP) / 2)
	local label = UI.caption(step, "The console")
	label:SetPoint("TOPLEFT")
	self.consoleCards, self.aroundCards = {}, {}
	for i, entry in ipairs(CONSOLES) do
		local button = card(step, third, SHAPE_H + 70, entry[2], function()
			local _, around = self:Mix()
			self:ApplyMix(entry[1], around)
			self:Refresh()
		end)
		button:SetPoint("TOPLEFT", (i - 1) * (third + GAP), -18)
		local view = shapeView(button, entry[1])
		view:SetPoint("TOPLEFT", 8, -8)
		view:SetPoint("TOPRIGHT", -8, -8)
		view:SetHeight(SHAPE_H)
		button.text:ClearAllPoints()
		button.text:SetPoint("TOPLEFT", 14, -(SHAPE_H + 16))
		button.text:SetPoint("RIGHT", -14, 0)
		button.sub:SetText(entry[3])
		self.consoleCards[entry[1]] = button
	end
	local top = -(18 + SHAPE_H + 70 + 16)
	local second = UI.caption(step, "Everything around it")
	second:SetPoint("TOPLEFT", 0, top)
	for i, entry in ipairs(AROUNDS) do
		local button = card(step, half, 84, entry[2], function()
			local shape = self:Mix()
			self:ApplyMix(shape, entry[1])
			self:Refresh()
		end)
		button:SetPoint("TOPLEFT", (i - 1) * (half + GAP), top - 18)
		button.sub:SetText(entry[3])
		self.aroundCards[entry[1]] = button
	end
	top = top - 18 - 84 - 14
	-- The parts one by one live in settings. The page stays up behind the
	-- settings window.
	local mix = UI.button(step, "Mix your own", 150, function()
		Stoa:OpenSettings("setup")
		local window = Stoa.SettingsWindow and Stoa.SettingsWindow.page
		if window and window:IsShown() then window:Raise() end
	end)
	mix:SetPoint("TOPLEFT", 0, top)
	local note = UI.text(step, "sans", Stoa.typeSize.caption, "muted")
	note:SetPoint("LEFT", mix, "RIGHT", 12, 0)
	note:SetPoint("RIGHT", step, "RIGHT", 0, 0)
	note:SetText("Opens Settings, Setup, to switch the parts one by one. Classic feel and Same as Designer are there too.")
end

-- Target and frames: the things most people change in their first hour.
-- Every one is read when the UI loads, so Finish's reload settles them.
local TARGETS = { { "compact", "Compact" }, { "full", "Full" }, { "words", "Words only" } }
local TARGET_SUBS = {
	compact = "A small block: name, type and a slim health line.",
	full = "The larger plaque, with the target's portrait.",
	words = "No panel: a name and a bar over the world.",
}
local PLATE_STYLES = { { "stoa", "STOA" }, { "bold", "Bold" }, { "inline", "Inline" }, { "brass", "Brass" }, { "slim", "Slim" }, { "matte", "Matte" } }
local TEXT_SIZES = { { "standard", "Standard" }, { "larger", "Larger" }, { "largest", "Largest" } }
local TARGET_H = 46

-- A target drawn small: the block, the plaque or bare words.
local function targetView(parent, kind)
	local view = CreateFrame("Frame", nil, parent)
	local world = view:CreateTexture(nil, "BACKGROUND")
	world:SetAllPoints()
	world:SetColorTexture(0.17, 0.20, 0.21, 1)
	local width, height = kind == "full" and 104 or 84, kind == "full" and 32 or 22
	local panel = view:CreateTexture(nil, "BORDER")
	panel:SetSize(width, height)
	panel:SetPoint("CENTER")
	panel:SetColorTexture(0.07, 0.075, 0.08, kind == "words" and 0 or 1)
	local name = view:CreateTexture(nil, "ARTWORK")
	name:SetSize(kind == "full" and 52 or 44, 3)
	name:SetPoint("TOPLEFT", panel, "TOPLEFT", kind == "full" and 30 or 8, kind == "full" and -9 or -6)
	name:SetColorTexture(1, 1, 1, 0.75)
	local bar = view:CreateTexture(nil, "ARTWORK")
	bar:SetSize(kind == "full" and 64 or 68, kind == "full" and 6 or 3)
	bar:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, kind == "full" and -5 or -4)
	bar:SetColorTexture(0.88, 0.27, 0.23, 1)
	if kind == "full" then
		local portrait = UI.circle(view, "ARTWORK", 1, 20)
		portrait:SetPoint("LEFT", panel, "LEFT", 6, 0)
		portrait:SetColorTexture(1, 1, 1, 0.3)
	end
	return view
end

local function moduleDb(name)
	local m = Stoa.modules[name]
	return m and m.db
end

function builders.frames(self, step)
	local third = math.floor((BODY_W - 2 * GAP) / 3)
	local label = UI.caption(step, "Target")
	label:SetPoint("TOPLEFT")
	self.targetCards = {}
	for i, entry in ipairs(TARGETS) do
		local button = card(step, third, TARGET_H + 66, entry[2], function()
			local halo = moduleDb("Halo")
			if halo then
				halo.targetStrip = entry[1] == "words"
				if entry[1] ~= "words" then
					if Stoa.db.material == "matte" then halo.targetFull = entry[1] == "full" else halo.targetCompact = entry[1] == "compact" end
				end
			end
			self.touched = true
			self:Refresh()
		end)
		button:SetPoint("TOPLEFT", (i - 1) * (third + GAP), -18)
		local view = targetView(button, entry[1])
		view:SetPoint("TOPLEFT", 8, -8)
		view:SetPoint("TOPRIGHT", -8, -8)
		view:SetHeight(TARGET_H)
		button.text:ClearAllPoints()
		button.text:SetPoint("TOPLEFT", 14, -(TARGET_H + 14))
		button.text:SetPoint("RIGHT", -14, 0)
		button.sub:SetText(TARGET_SUBS[entry[1]])
		self.targetCards[entry[1]] = button
	end
	self.targetNote = UI.text(step, "sans", Stoa.typeSize.caption, "muted")
	self.targetNote:SetPoint("TOPLEFT", 0, -(18 + TARGET_H + 66 + 6))
	local top = -(18 + TARGET_H + 66 + 30)

	-- A row of small buttons under a caption; returns the buttons by value.
	local function row(caption, entries, y, onPick, x, width)
		local heading = UI.caption(step, caption)
		heading:SetPoint("TOPLEFT", x or 0, y)
		local buttons = {}
		local room = width or BODY_W
		local each = math.floor((room - (#entries - 1) * 6) / #entries)
		for i, entry in ipairs(entries) do
			local button = UI.button(step, entry[2], each, function()
				onPick(entry[1])
				self.touched = true
				self:Refresh()
			end)
			button:SetHeight(28)
			button:SetPoint("TOPLEFT", (x or 0) + (i - 1) * (each + 6), y - 18)
			buttons[entry[1]] = button
		end
		return buttons
	end
	local half = math.floor((BODY_W - 2 * GAP) / 2)
	self.partyButtons = row("Party", { { "cards", "Cards" }, { "strips", "Strips" } }, top, function(value)
		local party = moduleDb("Party")
		if party then party.strips = value == "strips" end
	end, 0, half)
	self.restButtons = row("Out of combat, target and party", { { "stay", "Stay" }, { "fade", "Fade" } }, top, function(value)
		local halo, party = moduleDb("Halo"), moduleDb("Party")
		if halo then halo.restFade = value == "fade" end
		if party then party.restFade = value == "fade" end
	end, half + 2 * GAP, half)
	top = top - 60
	self.plateButtons = row("Nameplates", PLATE_STYLES, top, function(value)
		local plates = moduleDb("Plates")
		if plates then plates.style = value end
	end)
	top = top - 60
	self.sizeButtons = row("Text size", TEXT_SIZES, top, function(value)
		Stoa.db.textSize = value
	end, 0, half)
end

function builders.addons(self, step)
	local words = lede(step, "STOA found these addons. Each keeps working; say who looks after what.")
	words:SetPoint("TOPLEFT")
	step.rows = {}
end

function builders.ready(self, step)
	local done = UI.text(step, "serif", Stoa.typeSize.display, "text")
	done:SetPoint("TOPLEFT")
	done:SetText("You're set")
	step.lines = {}
	local half = math.floor((BODY_W - 24) / 2)
	for i = 1, 10 do
		local column, line = (i - 1) % 2, math.floor((i - 1) / 2)
		local key = UI.text(step, "sans", Stoa.typeSize.body, "muted")
		key:SetPoint("TOPLEFT", column * (half + 24), -52 - line * 24)
		local value = UI.text(step, "sans", Stoa.typeSize.body, "text", "RIGHT")
		value:SetPoint("TOPRIGHT", step, "TOPLEFT", column * (half + 24) + half, -52 - line * 24)
		value:SetPoint("LEFT", key, "RIGHT", 8, 0)
		step.lines[i] = { key = key, value = value }
	end
	local try = UI.caption(step, "Try it before a real fight")
	try:SetPoint("TOPLEFT", 0, -186)
	local page = self.page
	local tries = {
		{ "Sample party", function() Stoa.commands.test("") end },
		-- END COMBAT brings the page back at this step (STOA_PRACTICE below).
		{ "Practice combat", function() Welcome.trying = "combat"; page:Hide(); Stoa.commands.combat("") end },
		{ "Move frames", function() Welcome.trying = "movers"; page:Hide(); Stoa:ToggleMovers() end },
	}
	for i, entry in ipairs(tries) do
		local button = UI.button(step, entry[1], 140, entry[2])
		button:SetHeight(30)
		button:SetPoint("TOPLEFT", (i - 1) * 148, -204)
	end
	local reloadNote = UI.text(step, "sans", Stoa.typeSize.body, "muted")
	reloadNote:SetPoint("TOPLEFT", 0, -252)
	reloadNote:SetWidth(BODY_W)
	step.reloadNote = reloadNote
end

-- The window ---------------------------------------------------------------------

function Welcome:Build()
	local page = CreateFrame("Frame", "StoaWelcomePage", UIParent)
	UI.riseOnShow(page)
	page:SetSize(WIDTH, HEIGHT)
	page:SetPoint("CENTER", 0, 40)
	page:SetFrameStrata("DIALOG")
	page:EnableMouse(true)
	page:SetMovable(true)
	page:SetClampedToScreen(true)
	page:RegisterForDrag("LeftButton")
	page:SetScript("OnDragStart", page.StartMoving)
	page:SetScript("OnDragStop", page.StopMovingOrSizing)
	-- Hidden before OnHide is set: hiding the new page must not count as
	-- closing it (that marked the character welcomed and broke the build,
	-- so the first login's page never showed).
	page:Hide()
	page:SetScript("OnHide", function() self:Closed() end)
	UI.windowPanel(page, 0.97, { header = HEADER, footer = FOOTER })
	self.page = page

	-- The wordmark, in the theme's accent (white with alpha, 1024x256; the
	-- letters fill 4-1020 across and 32-224 down).
	local mark = page:CreateTexture(nil, "ARTWORK")
	mark:SetTexture(UI.MEDIA .. "Textures\\Wordmark")
	mark:SetSize(104, 26)
	mark:SetPoint("LEFT", page, "TOPLEFT", PAD - 1, -HEADER / 2)
	UI.tint(mark, "accent")
	local title = UI.text(page, "serif", Stoa.typeSize.title, "text")
	title:SetPoint("LEFT", mark, "RIGHT", 14, -1)
	self.title = title

	local skip = CreateFrame("Button", nil, page)
	skip:SetSize(200, 24)
	skip:SetPoint("RIGHT", page, "TOPRIGHT", -PAD + 4, -HEADER / 2)
	local skipText = UI.text(skip, "sans", Stoa.typeSize.body, "muted", "RIGHT")
	skipText:SetAllPoints()
	skipText:SetText("Skip, use what's chosen so far")
	skip:SetScript("OnEnter", function() skipText:SetTextColor(Stoa:Color("text")) end)
	skip:SetScript("OnLeave", function() skipText:SetTextColor(Stoa:Color("muted")) end)
	skip:SetScript("OnClick", function() self:Go("ready") end)
	self.skip = skip

	-- The step rail.
	local rule = page:CreateTexture(nil, "BORDER")
	Stoa.UI.pixel(rule, "width")
	rule:SetPoint("TOPLEFT", RAIL, -HEADER)
	rule:SetPoint("BOTTOMLEFT", RAIL, FOOTER)
	UI.paint(rule, "hairline", 0.12)
	self.railRows = {}
	for i, id in ipairs(STEP_ORDER) do
		local row = CreateFrame("Button", nil, page)
		row:SetSize(RAIL - PAD, 30)
		row.dot = UI.circle(row, "ARTWORK", 1, 22)
		row.dot:SetPoint("LEFT")
		row.number = row:CreateFontString(nil, "OVERLAY")
		Stoa:SetFont(row.number, "sans", Stoa.typeSize.caption)
		row.number:SetPoint("CENTER", row.dot, "CENTER", 0, 0)
		row.name = row:CreateFontString(nil, "OVERLAY")
		Stoa:SetFont(row.name, "sans", Stoa.typeSize.body)
		row.name:SetPoint("LEFT", row.dot, "RIGHT", 10, 0)
		row.name:SetText(STEP_TITLES[id] == "Welcome" and "Start" or STEP_TITLES[id])
		row.id = id
		row:SetScript("OnClick", function() if self.seen[id] then self:Go(id) end end)
		self.railRows[id] = row
	end

	-- Each step's own frame.
	self.steps = {}
	for _, id in ipairs(STEP_ORDER) do
		local step = CreateFrame("Frame", nil, page)
		step:SetPoint("TOPLEFT", BODY_X, -BODY_TOP)
		step:SetSize(BODY_W, HEIGHT - BODY_TOP - FOOTER - 16)
		step:Hide()
		builders[id](self, step)
		self.steps[id] = step
	end

	local back = UI.button(page, "Back", 96, function() self:Move(-1) end)
	back:SetHeight(30)
	back:SetPoint("LEFT", page, "BOTTOMLEFT", PAD, FOOTER / 2)
	self.back = back
	local counter = UI.text(page, "sans", Stoa.typeSize.caption, "muted")
	counter:SetPoint("LEFT", back, "RIGHT", 14, 0)
	self.counter = counter
	local nextButton = UI.button(page, "Next", 150, function() self:Move(1) end, true)
	nextButton:SetHeight(30)
	nextButton:SetPoint("RIGHT", page, "BOTTOMRIGHT", -PAD, FOOTER / 2)
	self.next = nextButton

	UI.applyTheme()
end

-- The steps in play: Other addons only when Stoa found some.
function Welcome:Order()
	-- "Show me what's new" walks only the new parts.
	if self.start == "new" then return { "start", "look", "frames", "ready" } end
	local list = {}
	for _, id in ipairs(STEP_ORDER) do
		if id ~= "addons" or #self.addonRows > 0 then list[#list + 1] = id end
	end
	return list
end

function Welcome:Go(id)
	local changed = self.current ~= id
	self.current = id
	self.seen[id] = true
	self:Refresh()
	-- Each step eases in from a little to the right (or left, going back).
	local step = changed and self.steps and self.steps[id]
	if step then
		step.stoaIn = step.stoaIn or UI.intro(step, 8, 0, UI.MOTION.open)
		step.stoaIn:Play()
	end
end

function Welcome:Move(by)
	local order = self:Order()
	local index = 1
	for i, id in ipairs(order) do if id == self.current then index = i end end
	if by > 0 and self.current == "ready" then return self:Finish() end
	-- A saved setup or Stoa as it ships has nothing in between.
	if self.start == "keep" and by > 0 then
		self.page:Hide()
		return
	end
	if self.start ~= "guided" and self.start ~= "new" and (self.current == "start" or self.current == "ready") then
		return self:Go(by > 0 and "ready" or "start")
	end
	self:Go(order[math.max(1, math.min(#order, index + by))])
end

-- Other addons -----------------------------------------------------------------------
-- One row per job another addon shares with Stoa, and one per addon Stoa
-- can dress. A look for an addon that also shares a job joins that row
-- ("Bagnon, in Stoa's look").

local DOT_CLASSES = { PRIEST = true, WARLOCK = true, DRUID = true, HUNTER = true }

local function lookFor(folder)
	if not Stoa.Looks then return nil end
	for _, look in ipairs(Stoa.Looks.list) do
		if look.folder == folder and Stoa.Looks:Ready(look) then return look end
	end
end

function Welcome:GatherAddons()
	local rows = {}
	local covered = {}
	for _, companion in ipairs(Stoa.Companions and Stoa.Companions:Loaded() or {}) do
		local row = { name = companion.name, note = companion.note or "Works beside STOA. Where both do a small job, its switch wins." }
		-- Does It Die: who marks the nameplates is asked here, so the
		-- question after login (Lethal:AskPlates) need not come up.
		local Lethal = companion.folder == "DoesItDie" and Stoa.modules.Lethal
		if Lethal and Lethal.db and Lethal:Available() then
			local owner = Lethal:PlateOwner()
			row.plates = Lethal
			row.note = "Tracks your DoTs; STOA shows their damage left and a kill skull on the target plaque. Say who marks the nameplates."
			row.options = { { "stoa", "STOA's marks" }, { "theirs", "Does It Die's" } }
			if not Stoa.db.askedDotPlates then
				row.choice = "stoa"
			elseif owner ~= "off" then
				row.choice = owner
			end
		end
		rows[#rows + 1] = row
	end
	local Conflicts = Stoa.Conflicts
	for _, entry in ipairs(Conflicts and Conflicts:Found() or {}) do
		if not entry.rule.suite then
			local them = Conflicts.names(entry.loaded)
			local look = #entry.loaded == 1 and lookFor(entry.loaded[1][1])
			local row = { name = them, note = "Both look after " .. entry.rule.job .. ".", entry = entry, look = look or nil, options = {} }
			if entry.rule.look then
				row.note = them .. " stays on either way. Whose look should the chat wear?"
				row.options[1] = { "ours", "STOA's look" }
				row.options[2] = { "theirs", them .. "'s look" }
			elseif look then
				covered[look.key] = true
				row.options[1] = { "look", them .. ", in STOA's look" }
				row.options[2] = { "theirs", them .. " as it is" }
			else
				row.options[1] = { "theirs", "Keep " .. them }
			end
			if not entry.rule.look then row.options[#row.options + 1] = { "ours", "Use STOA's" } end
			local saved = Conflicts:Saved(entry)
			if entry.rule.look and saved then
				row.choice = saved
			elseif saved == "theirs" then
				row.choice = (look and Stoa.Looks:IsOn(look)) and "look" or "theirs"
			else
				row.choice = row.options[1][1]
			end
			rows[#rows + 1] = row
		end
	end
	for _, look in ipairs(Stoa.Looks and Stoa.Looks.list or {}) do
		if not covered[look.key] and Stoa.Looks:Ready(look) then
			rows[#rows + 1] = {
				name = look.name, note = "STOA can dress " .. look.what .. " in its type and colours.", look = look,
				options = { { "look", "STOA's look" }, { "theirs", "Leave it" } },
				choice = "look",
			}
		end
	end
	-- A suggestion, not a choice: classes that lean on DoTs hear about
	-- Does It Die, which STOA draws on the target card and nameplates.
	local _, class = UnitClass("player")
	if DOT_CLASSES[class] and not (C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("DoesItDie")) then
		rows[#rows + 1] = {
			name = "Does It Die",
			note = "Worth installing: it works out whether your DoTs will finish a target, and STOA shows it on the target card and nameplates.",
		}
	end
	return rows
end

local ROW_HEIGHT = 66
local MAX_ADDON_ROWS = 4

function Welcome:BuildAddonRows()
	local step = self.steps.addons
	for _, frame in ipairs(step.rows) do frame:Hide() end
	for i, row in ipairs(self.addonRows) do
		if i > MAX_ADDON_ROWS then break end
		local frame = step.rows[i]
		if not frame then
			frame = CreateFrame("Frame", nil, step)
			frame:SetSize(BODY_W, ROW_HEIGHT - 8)
			frame:SetPoint("TOPLEFT", 0, -38 - (i - 1) * ROW_HEIGHT)
			UI.well(frame, 0)
			frame.name = UI.text(frame, "serif", Stoa.typeSize.label, "text")
			frame.name:SetPoint("TOPLEFT", 14, -9)
			frame.note = UI.text(frame, "sans", Stoa.typeSize.caption, "muted", "RIGHT")
			frame.note:SetPoint("TOPRIGHT", -14, -11)
			frame.note:SetPoint("LEFT", frame.name, "RIGHT", 12, 0)
			frame.buttons = {}
			step.rows[i] = frame
		end
		frame.name:SetText(row.name)
		frame.note:SetText(row.note)
		for _, button in ipairs(frame.buttons) do button:Hide() end
		local x = 14
		for j, option in ipairs(row.options or {}) do
			local button = frame.buttons[j]
			if not button then
				button = UI.button(frame, "", 100)
				frame.buttons[j] = button
			end
			button.text:SetText(option[2])
			local width = math.max(100, math.ceil(button.text:GetStringWidth()) + 28)
			button:SetWidth(width)
			button:ClearAllPoints()
			button:SetPoint("BOTTOMLEFT", x, 8)
			x = x + width + 8
			button:SetScript("OnClick", function()
				row.choice = option[1]
				self:Refresh()
			end)
			button:Show()
		end
		frame.row = row
		frame:Show()
	end
end

-- Applies the answers; true when one needs a reload.
function Welcome:SettleAddons()
	local reload = false
	for i, row in ipairs(self.addonRows) do
		if i > MAX_ADDON_ROWS then break end
		if row.entry then
			if Stoa.Conflicts:Settle(row.entry, row.choice == "ours" and "ours" or "theirs") then reload = true end
		end
		if row.plates and row.choice then
			row.plates:SetPlateOwner(row.choice)
			Stoa.db.askedDotPlates = true
		end
		if row.look then
			Stoa.Looks:Set(row.look, row.choice == "look")
			row.look.offered = true
		end
	end
	return reload
end

-- Finishing ------------------------------------------------------------------------

function Welcome:NeedsReload()
	if self.start == "saved" and self.setup then return true end
	if self.applied or self.touched then return true end
	if not self.opened then return false end
	if Stoa.db.ornament ~= self.opened.ornament then return true end
	if (Stoa.db.material or "leather") ~= self.opened.material then return true end
	local db = halo()
	if db and (db.enabled ~= false) ~= self.opened.halo then return true end
	for i, row in ipairs(self.addonRows) do
		if i <= MAX_ADDON_ROWS and row.entry and row.choice == "ours" then return true end
	end
	return false
end

-- Switches Edit Mode to the layout the preset wants: the designer's for
-- Same as Designer; back to Stoa's when leaving it from the designer's.
function Welcome:FollowLayout()
	local layout = Stoa.modules.Layout
	if not (layout and layout.enabled and layout.Kind and layout.Apply) then return end
	local kind = layout:Kind()
	if kind == "designer" or layout:OnStoa("designer") then
		xpcall(layout.Apply, Stoa.catch, layout, true, kind)
	end
	-- The slim console's own layout (the bars above the line) is not applied
	-- here: switching Edit Mode layouts in the same click made the game
	-- refuse the reload that follows. Layout.lua switches to it, and back,
	-- at the next login or reload instead.
end

-- Finish always reloads, so every choice, the preset's settings and its
-- Edit Mode layout take hold together.
-- Each settling step is guarded on its own: one failing (another addon's
-- switch, a layout the game won't take) is recorded for /stoa report,
-- and the reload still happens, so the page never leaves the player with
-- a chat line and no reload.
local function step(fn, ...)
	return select(2, xpcall(fn, Stoa.catch, ...))
end

function Welcome:Finish()
	if self.finished then return end
	step(self.SettleAddons, self)
	self.finished = true
	Stoa.char.welcomed = true
	if self.start == "ships" then
		step(function()
			for slot = 1, 2 do Stoa:SetRoleForSlot(slot, "AUTO") end
			if (Stoa.db.preset or "full") ~= "full" then self:ApplyPreset("full") end
		end)
	end
	if self.start == "saved" and self.setup and step(Stoa.Setups.Load, Stoa.Setups, self.setup) then return end
	if self.applied then step(self.FollowLayout, self) end
	-- The Finish button reloads with its own click (UI.button); the page
	-- stays up for it.
	if self.next.reloads then return end
	self.page:Hide()
	Stoa:Reload()
end

-- Closed by Finish, Escape or a Try it button.
function Welcome:Closed()
	Stoa.char.welcomed = true
	-- Practice combat brings the page back; nothing is settled yet.
	if self.trying == "combat" then return end
	if not self.finished and self:NeedsReload() and self.start ~= "saved" then
		if self.trying then
			Stoa:Print("Some of your choices take effect after /reload.")
		else
			-- Closed without Finish: the choices made still need a reload.
			if self.applied then step(self.FollowLayout, self) end
			self.finished = true
			Stoa:Reload()
			return
		end
	end
	-- Anything the page didn't settle is asked about now (Core/Conflicts.lua).
	if Stoa.Conflicts then C_Timer.After(1, function() Stoa.Conflicts:Next() end) end
end

-- Refresh ----------------------------------------------------------------------------

local function choose(map, chosen)
	for name, button in pairs(map) do button:SetSelected(name == chosen) end
end

function Welcome:RefreshStart(step)
	local update = self.mode == "update"
	step.hello:SetText(update and "Welcome to STOA 2.2" or "Welcome to STOA")
	step.words:SetText(update and UPDATE_WORDS or START_WORDS)
	for name, button in pairs(step.materialCards) do
		button:SetShown(update)
		button:SetSelected(update and (Stoa.db.material or "leather") == name)
		button.tag:SetText(self.opened.material == name and "YOURS NOW" or name == "slate" and "NEW" or "")
	end
	step.whole:SetShown(update)
	step.wholeNote:SetShown(update)
	step.whole:ClearAllPoints()
	step.whole:SetPoint("TOPLEFT", 0, -(step.top + PREVIEW_H + 70 + 16))
	local y = step.top
	for _, button in ipairs(step.cards) do
		local shown = (not update) and (button.id ~= "saved" or #self.setups > 0)
		button:SetShown(shown)
		if shown then
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", 0, -y)
			button:SetSelected(self.start == button.id)
			y = y + button:GetHeight() + GAP
			if button.id == "saved" then
				for i, row in ipairs(step.setupRows) do
					local entry = (not update) and self.start == "saved" and self.setups[i]
					row:SetShown(entry and true or false)
					if entry then
						local setup = entry.setup
						local _, classFile = UnitClass("player")
						local same = setup.class == classFile
						row.key = entry.key
						row.text:SetText(setup.name or entry.key)
						local colour = setup.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[setup.class]
						if colour then row.dot:SetColorTexture(colour.r, colour.g, colour.b, 1) else row.dot:SetColorTexture(Stoa:Color("muted")) end
						row.what:SetText(same and "Same class: everything, roles and click-casting too" or "Another class: frames and At a glance; roles stay yours")
						row:ClearAllPoints()
						row:SetPoint("TOPLEFT", 16, -(y - GAP + 4))
						row:SetSelected(self.setup == entry.key)
						y = y + 32
					end
				end
				if self.start == "saved" then y = y + 6 end
			end
		end
	end
end

function Welcome:RefreshCombat(step)
	local choice = combatChoice()
	local y = step.top
	for _, button in ipairs(step.cards) do
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", 0, -y)
		button:SetSelected(button.id == choice)
		y = y + button:GetHeight() + GAP
		if button.id == "fold" then
			step.nested:SetShown(choice == "fold")
			if choice == "fold" then
				step.nested:ClearAllPoints()
				step.nested:SetPoint("TOPLEFT", 16, -(y - 2))
				y = y + step.nested:GetHeight() + 6
			end
		end
	end
	choose(self.calmButtons, Stoa.db.calm or "5")
	self.groupButton:SetSelected(Stoa.db.calmGroup ~= false)
	step.note:ClearAllPoints()
	step.note:SetPoint("TOPLEFT", 0, -(y + 4))
	local seconds = tonumber(Stoa.db.calm) or 3
	local words
	if choice == "fold" then
		words = ("After a fight the console opens again once things have been calm for %d %s%s"):format(seconds,
			seconds == 1 and "second" or "seconds", Stoa.db.calmGroup ~= false and " and your group has stopped fighting." or ".")
	elseif choice == "open" then
		words = "The console stays open through fights; the Halo comes and goes."
	else
		words = "Nothing changes when a fight starts."
	end
	local db = halo()
	if db and (db.enabled ~= false) ~= self.opened.halo then words = words .. " Turning the Halo on or off takes effect on Finish." end
	step.note:SetText(words)
end

function Welcome:Summary()
	local lines = {}
	local function add(key, value) lines[#lines + 1] = { key, value } end
	if self.start == "saved" and self.setup then
		local name = self.setup
		for _, entry in ipairs(self.setups) do if entry.key == self.setup then name = entry.setup.name or entry.key end end
		add("Setup", name .. "'s, loaded on Finish")
		add("Theme", themeWord(Stoa.db.theme or "Bone"))
		return lines
	end
	for slot = 1, 2 do
		local role = slotRole(slot)
		add(slot == 1 and "First spec" or "Second spec", Stoa.ROLE_LABELS[role] or role)
	end
	add("Look", Stoa.db.material == "matte" and "Matte black" or Stoa.db.material == "slate" and "Slate" or "Leather")
	add("Theme", themeWord(Stoa.db.theme or "Bone"))
	if (Stoa.db.material or "leather") == "leather" or Stoa.db.material == "classic" or Stoa.db.material == "forge" then add("Ornament", Stoa.db.ornament == "painted" and "Painted" or "Plain") end
	add("Colour vision", VISION_WORDS[Stoa.db.vision or "Standard"] or "Standard")
	local choice = combatChoice()
	add("In combat", choice == "fold" and ("Fold, " .. (Stoa.db.calm or "5") .. " s" .. (Stoa.db.calmGroup ~= false and ", waits for group" or ""))
		or choice == "open" and "Console open, Halo" or "Console open, no Halo")
	local shape, around = self:Mix()
	add("Console", shape == "slim" and "Slim" or shape == "none" and "None" or "Full")
	add("Around it", around == "quiet" and "Quiet" or "Standard")
	local halo, party = moduleDb("Halo") or {}, moduleDb("Party") or {}
	local fullTarget = Stoa.db.material == "matte" and halo.targetFull or Stoa.db.material ~= "matte" and not halo.targetCompact
	add("Target", halo.targetStrip and "Words only" or fullTarget and "Full" or "Compact")
	add("Party", party.strips and "Strips" or "Cards")
	for i, row in ipairs(self.addonRows) do
		if i <= MAX_ADDON_ROWS and row.options and #lines < 10 then
			for _, option in ipairs(row.options) do
				if option[1] == row.choice then add(row.name, option[2]) end
			end
		end
	end
	return lines
end

function Welcome:Refresh()
	if not self.page then return end
	local current = self.current
	for id, step in pairs(self.steps) do step:SetShown(id == current) end
	self.title:SetText(STEP_TITLES[current])

	-- The rail: the current step filled in the accent, seen steps quiet, the
	-- rest faint.
	local order = self:Order()
	local y = -(HEADER + 22)
	for _, id in ipairs(STEP_ORDER) do self.railRows[id]:Hide() end
	for i, id in ipairs(order) do
		local row = self.railRows[id]
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", self.page, "TOPLEFT", PAD - 4, y)
		row.number:SetText(i)
		local r, g, b = Stoa:Color("text")
		if id == current then
			row.dot:SetColorTexture(Stoa:Color("accent"))
			row.number:SetTextColor(Stoa:Color("panel"))
			row.name:SetTextColor(r, g, b, 1)
		elseif self.seen[id] then
			row.dot:SetColorTexture(r, g, b, 0.16)
			row.number:SetTextColor(r, g, b, 1)
			row.name:SetTextColor(r, g, b, 1)
		else
			row.dot:SetColorTexture(r, g, b, 0.06)
			row.number:SetTextColor(Stoa:Color("muted"))
			row.name:SetTextColor(Stoa:Color("muted"))
		end
		row:Show()
		y = y - 34
	end

	local step = self.steps[current]
	if current == "start" then
		self:RefreshStart(step)
	elseif current == "specs" then
		for slot, row in ipairs(self.roleRows) do
			local role, isDefault = slotRole(slot)
			choose(row.buttons, role)
			row.note:SetText(isDefault and CLASS_DEFAULT_WORD or "")
		end
		local heals = playsHealer()
		for _, part in ipairs(self.healerWords or {}) do part:SetShown(heals) end
	elseif current == "look" then
		local matte = Stoa.db.material == "matte"
		local slate = Stoa.db.material == "slate"
		local classic = Stoa.db.material == "classic" or Stoa.db.material == "forge"
		choose(self.materialCards, matte and "matte" or slate and "slate" or classic and "classic" or "leather")
		choose(self.themeButtons, Stoa.db.theme)
		-- Slate has neither ornament nor grain.
		self.finishLabel:SetText(matte and "GRAIN" or "ORNAMENT")
		self.finishLabel:SetShown(not slate)
		for _, button in pairs(self.ornamentButtons) do button:SetShown(not matte and not slate) end
		for _, button in pairs(self.grainButtons) do button:SetShown(matte) end
		choose(self.ornamentButtons, Stoa.db.ornament == "painted" and "painted" or "plain")
		choose(self.grainButtons, self.grainButtons[Stoa.db.grain] and Stoa.db.grain or "soft")
		choose(self.visionButtons, Stoa.db.vision or "Standard")
	elseif current == "combat" then
		self:RefreshCombat(step)
	elseif current == "preset" then
		local shape, around = self:Mix()
		choose(self.consoleCards, shape)
		choose(self.aroundCards, around)
	elseif current == "frames" then
		local halo, party, plates = moduleDb("Halo") or {}, moduleDb("Party") or {}, moduleDb("Plates") or {}
		local matte = Stoa.db.material == "matte"
		-- Each look keeps its own size: Matte starts Compact, Leather Full.
		local full = not matte and not halo.targetCompact or matte and halo.targetFull
		self.targetNote:SetText("")
		choose(self.targetCards, halo.targetStrip and "words" or (full and "full" or "compact"))
		choose(self.partyButtons, party.strips and "strips" or "cards")
		choose(self.restButtons, (halo.restFade or party.restFade) and "fade" or "stay")
		choose(self.plateButtons, plates.style or "stoa")
		choose(self.sizeButtons, Stoa.db.textSize or "standard")
	elseif current == "addons" then
		for _, frame in ipairs(step.rows) do
			if frame:IsShown() and frame.row then
				for j, option in ipairs(frame.row.options or {}) do
					if frame.buttons[j] then frame.buttons[j]:SetSelected(option[1] == frame.row.choice) end
				end
			end
		end
	elseif current == "ready" then
		local lines = self:Summary()
		for i, line in ipairs(step.lines) do
			local entry = lines[i]
			line.key:SetText(entry and entry[1] or "")
			line.value:SetText(entry and entry[2] or "")
		end
		step.reloadNote:SetText("Finish reloads the interface once, so every choice takes hold.")
	end

	-- Header and footer.
	self.skip:SetShown(current ~= "start" and current ~= "ready" and (self.start == "guided" or self.start == "new"))
	self.back:SetShown(current ~= "start")
	local index
	for i, id in ipairs(order) do if id == current then index = i end end
	-- The same number the side list gives the step.
	self.counter:SetText((current ~= "start" and current ~= "ready") and ("Step %d of %d"):format(index, #order) or "")
	local word = "Next"
	if current == "ready" then
		word = "Finish and reload"
	elseif current == "start" and self.start == "keep" then
		word = "Keep my setup"
	elseif current == "start" and self.start ~= "guided" and self.start ~= "new" then
		word = "Continue"
	end
	self.next:SetReloads(current == "ready")
	self.next.text:SetText(word)
	self.next:SetWidth(math.max(120, math.ceil(self.next.text:GetStringWidth()) + 36))
	self.next:SetMain()
end

-- `mode` "update": the looks card for someone who already plays with STOA
-- (shown once per account for each release that adds a look).
function Welcome:Show(mode)
	if InCombatLockdown() then
		Stoa:AfterCombat(function() Welcome:Show(mode) end)
		return
	end
	self.mode = mode
	Stoa.db.v2Offered = true
	Stoa.db.looksOffered = LOOKS_EDITION
	if not self.page then self:Build() end
	-- The first showing on a character ignores Escape, so a key pressed to
	-- clear a quest window or a cinematic at login can't close it unseen;
	-- it closes from its own buttons. Opened again later, Escape closes it.
	local escapes = false
	for i = #UISpecialFrames, 1, -1 do
		if UISpecialFrames[i] == "StoaWelcomePage" then
			if Stoa.char.welcomed then escapes = true else table.remove(UISpecialFrames, i) end
		end
	end
	if Stoa.char.welcomed and not escapes then table.insert(UISpecialFrames, "StoaWelcomePage") end
	local db = halo()
	self.opened = { ornament = Stoa.db.ornament, material = Stoa.db.material or "leather", theme = Stoa.db.theme, halo = not (db and db.enabled == false) }
	self.applied = nil
	self.touched = nil
	self.finished = nil
	self.trying = nil
	self.start = mode == "update" and "keep" or "guided"
	self.setups = Stoa.Setups and Stoa.Setups:List() or {}
	while #self.setups > MAX_SETUPS do table.remove(self.setups) end
	self.setup = nil
	self.addonRows = self:GatherAddons()
	self:BuildAddonRows()
	self.seen = {}
	self.current = "start"
	self.seen.start = true
	self:Refresh()
	self.page:Show()
end

-- Until this character has been through the page (or while it's open), it
-- asks about other addons itself.
function Welcome:Pending()
	if self.page and self.page:IsShown() then return true end
	return Stoa.char ~= nil and not Stoa.char.welcomed
end

Stoa.commands.welcome = function(rest)
	Welcome:Show(strtrim(rest or ""):lower() == "update" and "update" or nil)
end

-- Back from practice combat: the page again, at its last step, as it was.
function Welcome:Resume()
	self.trying = nil
	if not self.page or self.finished then return end
	if InCombatLockdown() then
		Stoa:AfterCombat(function() Welcome:Resume() end)
		return
	end
	self:Refresh()
	self.page:Show()
end

Stoa:On("STOA_PRACTICE", function(on)
	if not on and Welcome.trying == "combat" then Welcome:Resume() end
end)

Stoa:On("STOA_READY", function()
	-- A character already set up, on an account that hasn't seen this
	-- release's looks yet, gets the card once; a new character gets the setup.
	local mode
	if Stoa.char.welcomed then
		if Stoa.db.looksOffered == LOOKS_EDITION then return end
		mode = "update"
	end
	-- Let the world and the rest of the UI settle first.
	-- A companion's own welcome page (Core/Companions.lua) goes first.
	C_Timer.After(5, function()
		Stoa.Companions:AfterWelcomes(function() Welcome:Show(mode) end)
	end)
end)

-- A theme picked here repaints the page at once.
Stoa:On("STOA_THEME_CHANGED", function()
	if Welcome.page and Welcome.page:IsShown() then Welcome:Refresh() end
end)

-- /stoa preset full|slim|minimal|quiet|classic|designer
Stoa.commands.preset = function(rest)
	local name = strtrim(rest or ""):lower()
	if name == "classic feel" then name = "classic" end
	if name == "designer" or name == "same as designer" then name = "taer" end
	if Welcome:ApplyPreset(name) then
		Welcome:FollowLayout()
		Stoa:Print(PRESET_WORDS[name][1] .. " set. Type /reload to finish.")
		if Welcome.page then Welcome:Refresh() end
	else
		local now = Stoa.db.preset and PRESET_WORDS[Stoa.db.preset] and PRESET_WORDS[Stoa.db.preset][1] or "none"
		Stoa:Print("Presets: full, slim, minimal, quiet, classic or designer. Now: " .. now .. ".")
	end
end
