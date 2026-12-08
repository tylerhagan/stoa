-- Stoa: design tokens. Every colour, font and spacing value in the suite comes
-- from here, so a theme swap restyles everything at once.
--
-- Every state carries a label or shape, never colour alone. The themes
-- avoid red against green, but they're made for looks first: measured
-- (Tools/art/cvd_audit.py), some states sit close for colour-blind eyes,
-- such as blue and purple dispels. The colour vision swaps further down
-- are the colour-safe sets, one per kind.
local _, ns = ...
local Stoa = ns.Stoa

local function rgb(hex, alpha)
	local r = tonumber(hex:sub(1, 2), 16) / 255
	local g = tonumber(hex:sub(3, 4), 16) / 255
	local b = tonumber(hex:sub(5, 6), 16) / 255
	return { r, g, b, alpha or 1 }
end

Stoa.themes = {
	Bone = {
		text    = rgb("ECE6DA"),
		muted   = rgb("A39E94"),
		panel   = rgb("111113", 0.92),
		hairline = rgb("ECE6DA", 0.22),
		health  = rgb("E4DCCB"),
		mana    = rgb("6F9BFF"),
		danger  = rgb("F0A04B"),
		hostile = rgb("D13A2E"),
		shield  = rgb("F2D58A", 0.9),
		accent  = rgb("F2D58A"),
		magic   = rgb("6F9BFF"),
		disease = rgb("C9A0FF"),
		classTint = true,
	},
	Tide = {
		text    = rgb("B8C8DC"),
		muted   = rgb("93A7BE"),
		panel   = rgb("0D131A", 0.92),
		hairline = rgb("B8C8DC", 0.2),
		health  = rgb("7FA6D6"),
		mana    = rgb("3F6FD8"),
		danger  = rgb("FFFFFF"),
		hostile = rgb("D13A2E"),
		shield  = rgb("D6E8FF", 0.85),
		accent  = rgb("A9CBFF"),
		magic   = rgb("A9CBFF"),
		disease = rgb("DCE6F2"),
		classTint = false,
	},
	Graphite = {
		text    = rgb("EDEDED"),
		muted   = rgb("A3A3A3"),
		panel   = rgb("111111", 0.92),
		hairline = rgb("EDEDED", 0.2),
		health  = rgb("D4D4D4"),
		mana    = rgb("8A8A8A"),
		danger  = rgb("F2A541"),
		hostile = rgb("D13A2E"),
		shield  = rgb("FFFFFF", 0.75),
		accent  = rgb("F2A541"),
		magic   = rgb("F2A541"),
		disease = rgb("EDEDED"),
		classTint = false,
	},
	-- Black hardware with white legends: neutral and near solid, colour kept
	-- for what means something. Made for the matte console.
	Matte = {
		text    = rgb("E6E8EA"),
		muted   = rgb("8B929A"),
		panel   = rgb("0D0E10", 0.96),
		hairline = rgb("FFFFFF", 0.12),
		health  = rgb("D5D8DC"),
		mana    = rgb("4C9BF5"),
		danger  = rgb("FFC24B"),
		hostile = rgb("E0443A"),
		shield  = rgb("FFFFFF", 0.8),
		accent  = rgb("F2F4F6"),
		magic   = rgb("4C9BF5"),
		disease = rgb("B9A2F2"),
		classTint = false,
		neutralAccent = true,
	},
	-- Made for Slate: flat near-black panels, fine light lines and one
	-- accent kept for what you act on. Ice is pale frost, Ember warm orange.
	Ice = {
		text    = rgb("E9ECEF"),
		muted   = rgb("8E98A2"),
		panel   = rgb("131415", 0.94),
		hairline = rgb("FFFFFF", 0.06),
		health  = rgb("4FB477"),
		mana    = rgb("4C9BF5"),
		danger  = rgb("FFB547"),
		hostile = rgb("E0443A"),
		shield  = rgb("D6EEFF", 0.85),
		-- A pale frost, well clear of mana's blue: the two used to read as
		-- one colour, and the whole console went blue.
		accent  = rgb("B4DDF2"),
		magic   = rgb("6FA8FF"),
		disease = rgb("B9A2F2"),
		classTint = true,
	},
	Ember = {
		text    = rgb("ECE7E2"),
		muted   = rgb("9A928B"),
		panel   = rgb("151413", 0.94),
		hairline = rgb("ECE7E2", 0.06),
		health  = rgb("4FB477"),
		mana    = rgb("4C8FE0"),
		danger  = rgb("F5C04A"),
		hostile = rgb("D9534A"),
		shield  = rgb("FFD3A6", 0.9),
		accent  = rgb("E48A3C"),
		magic   = rgb("4C8FE0"),
		disease = rgb("C9A0FF"),
		classTint = true,
	},

	-- Class themes: the class colour as the accent, the panel and words
	-- tinted toward it. "Class" in the theme list follows whoever you log in.
	Warrior = {
		text    = rgb("EEE6D8"),
		muted   = rgb("A89E90"),
		panel   = rgb("14110E", 0.92),
		hairline = rgb("EEE6D8", 0.22),
		health  = rgb("E2D7C4"),
		mana    = rgb("6F9BFF"),
		danger  = rgb("FF7A45"),
		hostile = rgb("D13A2E"),
		shield  = rgb("E6C9A0", 0.9),
		accent  = rgb("C9A47C"),
		magic   = rgb("6F9BFF"),
		disease = rgb("C9A0FF"),
		classTint = true,
	},
	Paladin = {
		text    = rgb("F2E9EE"),
		muted   = rgb("AC9EA6"),
		panel   = rgb("151014", 0.92),
		hairline = rgb("F2E9EE", 0.22),
		health  = rgb("EADFE3"),
		mana    = rgb("6F9BFF"),
		danger  = rgb("F0A04B"),
		hostile = rgb("D13A2E"),
		shield  = rgb("F7C6DC", 0.9),
		accent  = rgb("F4A3C8"),
		magic   = rgb("6F9BFF"),
		disease = rgb("C9A0FF"),
		classTint = true,
	},
	Hunter = {
		text    = rgb("E9EDE0"),
		muted   = rgb("9EA592"),
		panel   = rgb("10130E", 0.92),
		hairline = rgb("E9EDE0", 0.22),
		health  = rgb("DDE3CF"),
		mana    = rgb("6F9BFF"),
		danger  = rgb("FFD08A"),
		hostile = rgb("D13A2E"),
		shield  = rgb("C9DFA5", 0.9),
		accent  = rgb("93B85E"),
		magic   = rgb("6F9BFF"),
		disease = rgb("C9A0FF"),
		classTint = true,
	},
	Rogue = {
		text    = rgb("EFEDDD"),
		muted   = rgb("A6A390"),
		panel   = rgb("12120D", 0.92),
		hairline = rgb("EFEDDD", 0.22),
		health  = rgb("E4E0C8"),
		mana    = rgb("6F9BFF"),
		danger  = rgb("E8743A"),
		hostile = rgb("D13A2E"),
		shield  = rgb("FFF3A8", 0.9),
		accent  = rgb("F2E06B"),
		magic   = rgb("6F9BFF"),
		disease = rgb("C9A0FF"),
		classTint = true,
	},
	Priest = {
		text    = rgb("F4F3F7"),
		muted   = rgb("A7A5B0"),
		panel   = rgb("121216", 0.92),
		hairline = rgb("F4F3F7", 0.24),
		health  = rgb("E6E4EC"),
		mana    = rgb("6F9BFF"),
		danger  = rgb("F0A04B"),
		hostile = rgb("D13A2E"),
		shield  = rgb("FFFFFF", 0.85),
		accent  = rgb("D2CCF2"),
		magic   = rgb("6F9BFF"),
		disease = rgb("E8C27A"),
		classTint = true,
	},
	Shaman = {
		text    = rgb("E2EAF4"),
		muted   = rgb("95A4B8"),
		panel   = rgb("0C1220", 0.92),
		hairline = rgb("E2EAF4", 0.22),
		health  = rgb("D7E0EC"),
		mana    = rgb("5ED3E6"),
		danger  = rgb("F0A04B"),
		hostile = rgb("D13A2E"),
		shield  = rgb("A8C8FF", 0.9),
		accent  = rgb("4C94FF"),
		magic   = rgb("5ED3E6"),
		disease = rgb("C9A0FF"),
		classTint = true,
	},
	Mage = {
		text    = rgb("E4F0F6"),
		muted   = rgb("96A9B4"),
		panel   = rgb("0C141A", 0.92),
		hairline = rgb("E4F0F6", 0.22),
		health  = rgb("D9E6EE"),
		mana    = rgb("5B7CFF"),
		danger  = rgb("F0A04B"),
		hostile = rgb("D13A2E"),
		shield  = rgb("C4ECFF", 0.9),
		accent  = rgb("7FD3F4"),
		magic   = rgb("5B7CFF"),
		disease = rgb("C9A0FF"),
		classTint = true,
	},
	Warlock = {
		text    = rgb("ECE8F4"),
		muted   = rgb("A49DB4"),
		panel   = rgb("110E17", 0.92),
		hairline = rgb("ECE8F4", 0.22),
		health  = rgb("E1DCEC"),
		mana    = rgb("6F9BFF"),
		danger  = rgb("F0A04B"),
		hostile = rgb("D13A2E"),
		shield  = rgb("D2C6F5", 0.9),
		accent  = rgb("A894E6"),
		magic   = rgb("6F9BFF"),
		disease = rgb("E8C27A"),
		classTint = true,
	},
	Druid = {
		text    = rgb("F1E9DF"),
		muted   = rgb("AA9E90"),
		panel   = rgb("15100C", 0.92),
		hairline = rgb("F1E9DF", 0.22),
		health  = rgb("E6DCCB"),
		mana    = rgb("6F9BFF"),
		danger  = rgb("FFF07A"),
		hostile = rgb("D13A2E"),
		shield  = rgb("FFD3A6", 0.9),
		accent  = rgb("F28A3A"),
		magic   = rgb("6F9BFF"),
		disease = rgb("C9A0FF"),
		classTint = true,
	},
}

Stoa.themeOrder = {
	"Bone", "Tide", "Graphite", "Matte", "Ice", "Ember", "Class",
	"Druid", "Hunter", "Mage", "Paladin", "Priest", "Rogue", "Shaman", "Warlock", "Warrior",
}

-- "Class" follows the character: each class file name to its theme.
local CLASS_THEMES = {
	WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest",
	SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid",
}

-- Spacing scale in pixels (4 px grid) and type sizes. Every piece of text
-- takes one of these as it is, never one plus or minus a point: micro is
-- for words and keys on icons, name for unit names and the console's big
-- numbers.
Stoa.space = { xs = 4, s = 8, m = 12, l = 16, xl = 24, xxl = 36 }
Stoa.typeSize = { micro = 10, caption = 11, body = 12, label = 14, name = 16, page = 17, title = 20, display = 28, hero = 38 }

-- The rare's silver, wherever a rank is drawn (plaques, tooltips, gallery).
Stoa.silver = { 0.79, 0.8, 0.82 }

-- Text size (Stoa.db.textSize): one factor over every size above, chosen
-- in Settings > Look. Whatever the factor, the smallest text keeps at
-- least MIN_PIXELS on the screen, since a low UI scale on a tall monitor
-- can shrink a caption past reading.
Stoa.textScales = { standard = 1, larger = 1.12, largest = 1.25 }
local MIN_PIXELS = 13

local function pointsPerPixel()
	local scale = UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
	local height = GetPhysicalScreenSize and select(2, GetPhysicalScreenSize()) or 768
	return scale * (height / 768)
end

-- A size in points after the text size setting and the floor.
function Stoa:TypeSize(size)
	local factor = Stoa.textScales[self.db and self.db.textSize or "standard"] or 1
	size = size * factor
	local perPixel = pointsPerPixel()
	if perPixel > 0 and size * perPixel < MIN_PIXELS then size = MIN_PIXELS / perPixel end
	return size
end

-- State words and the one colour each takes, everywhere Stoa writes them
-- (badges, tooltips, plaques, cells). Colour never carries a state alone:
-- the word is always there. muted = idle or out of play, text = normal,
-- accent = matched or ready, danger = threat or urgent, hostile = an enemy
-- (its own red, so a hostile reads at a glance among the amber warnings),
-- mana = rest and resource. A word not listed reads in the text colour.
Stoa.states = {
	TRIVIAL = "muted", EASY = "text", EVEN = "accent", HARD = "danger", DEADLY = "danger",
	READY = "accent", VALUE = "text", UPGRADE = "accent", BEST = "accent",
	RESTING = "mana", OOM = "mana", DRINKING = "mana",
	DEAD = "muted", GHOST = "muted", OFFLINE = "muted", AFK = "muted",
	HURT = "accent", STEADY = "muted",
	LOW = "danger", HOSTILE = "hostile", TAUNT = "danger", KICK = "danger", AGGRO = "danger",
	ELITE = "accent", RARE = "text", BOSS = "danger",
}

function Stoa:StateToken(word)
	if type(word) ~= "string" then return "text" end
	return self.states[word:upper()] or "text"
end

-- Fonts. Bundled files go in Media\Fonts. Each kind tries its candidates in
-- order, so a display face dropped in wins over the older one, and the game's
-- own fonts always catch the rest. Scale evens out faces that run small.
local MEDIA = "Interface\\AddOns\\Stoa\\Media\\Fonts\\"
local DISPLAY = { MEDIA .. "TenorSans-Regular.ttf", 1 }
local CORMORANT_SCALE = 1.2
Stoa.fonts = {
	serif = { DISPLAY, { MEDIA .. "CormorantGaramond-SemiBold.ttf", CORMORANT_SCALE }, { "Fonts\\FRIZQT__.TTF", 1 } },
	-- Tenor Sans has no italic, so the upright stands in for it.
	italic = { DISPLAY, { MEDIA .. "CormorantGaramond-SemiBoldItalic.ttf", CORMORANT_SCALE }, { "Fonts\\FRIZQT__.TTF", 1 } },
	-- Tenor Sans at any size, for a monogram (the letter on a coin).
	mark = { DISPLAY, { MEDIA .. "CormorantGaramond-SemiBold.ttf", CORMORANT_SCALE }, { "Fonts\\FRIZQT__.TTF", 1 } },
	sans = { { MEDIA .. "Inter-SemiBold.ttf", 1 }, { STANDARD_TEXT_FONT, 1 } },
	-- The Classic style's headings: the game's own lettering, already in
	-- the client. Friz runs a little larger than Tenor Sans at a size.
	classic = { { "Fonts\\FRIZQT__.TTF", 0.94 }, DISPLAY },
}

-- SetFont raises an error for a missing file, so each candidate is tried in a
-- pcall and the first one that loads wins.
-- Tenor Sans is a display face: below this size (a name in a list, a
-- note) it reads thin, so smaller words are set in Inter.
local DISPLAY_LEAST = 16

function Stoa:SetFont(fontString, kind, size, flags)
	if (kind == "serif" or kind == "italic") and type(size) == "number" and size < DISPLAY_LEAST then kind = "sans" end
	size = self:TypeSize(size)
	-- Outlined text is text over the world; it always gets the same soft
	-- shadow too, so every such word reads the same.
	if flags and flags:find("OUTLINE") then
		fontString:SetShadowColor(0, 0, 0, 0.9)
		fontString:SetShadowOffset(1, -1)
	end
	-- Slate sets every word in Inter, headings too.
	if (kind == "serif" or kind == "italic" or kind == "mark") and self.db and self.db.material == "slate" then kind = "sans" end
	-- Classic letters its headings in the game's own font.
	if (kind == "serif" or kind == "italic" or kind == "mark") and self.db and (self.db.material == "classic" or self.db.material == "forge") then kind = "classic" end
	for _, candidate in ipairs(self.fonts[kind] or self.fonts.sans) do
		local path, scale = candidate[1], candidate[2]
		local ok, loaded = pcall(fontString.SetFont, fontString, path, size * scale, flags or "")
		if ok and loaded ~= false then
			return
		end
	end
	fontString:SetFontObject(GameFontNormal)
end

-- Theme access --------------------------------------------------------------

-- The theme in use, with "Class" resolved to this character's class.
function Stoa:ThemeName()
	local name = self.db and self.db.theme or "Bone"
	if name == "Class" then
		local _, classFile = UnitClass("player")
		name = CLASS_THEMES[classFile] or "Bone"
	end
	return self.themes[name] and name or "Bone"
end

-- Colour vision ------------------------------------------------------------
-- Every theme already pairs each state with a word or a shape. On top of
-- that, a colour vision setting swaps only the state colours (warnings,
-- the accent, mana, dispel types, shields and health) for a set chosen for
-- that kind of colour blindness, leaving the theme's panels and words as
-- they are. Class colours on names are turned off in these modes, since
-- nine classes can't all stay apart for every eye.
--   Red-green (protan, deutan): blue against deep orange and pale yellow.
--   Blue-yellow (tritan): red against teal, with pink and white.
--   No colour (achromat): four steps of lightness, the warning brightest.
-- Each set was picked by search so the states that meet on screen stay
-- apart (colour difference, CIEDE2000) both for the eyes it's for, using
-- the Machado 2009 simulation, and for typical vision, with text tokens at
-- 4.5:1 or more on the panels. Tools/art/cvd_audit.py repeats the check.
Stoa.visions = {
	RedGreen = {
		accent  = rgb("FAED8D"),
		danger  = rgb("E07E02"),
		hostile = rgb("E07E02"),
		mana    = rgb("4296DE"),
		magic   = rgb("4296DE"),
		disease = rgb("F6F7F7"),
		shield  = rgb("FAED8D", 0.85),
		health  = rgb("B1A481"),
	},
	BlueYellow = {
		accent  = rgb("FDFDFD"),
		danger  = rgb("FF3A51"),
		hostile = rgb("FF3A51"),
		mana    = rgb("269AA8"),
		magic   = rgb("269AA8"),
		disease = rgb("F37DB9"),
		shield  = rgb("FDFDFD", 0.85),
		health  = rgb("A48E78"),
	},
	NoColour = {
		text    = rgb("CFCFCF"),
		muted   = rgb("9A9A9A"),
		accent  = rgb("CFCFCF"),
		danger  = rgb("FFFFFF"),
		hostile = rgb("FFFFFF"),
		mana    = rgb("7E7E7E"),
		magic   = rgb("CFCFCF"),
		disease = rgb("7E7E7E"),
		shield  = rgb("FFFFFF", 0.9),
		health  = rgb("A2A2A2"),
	},
}
Stoa.visionOrder = { "Standard", "RedGreen", "BlueYellow", "NoColour" }
Stoa.VISION_LABELS = {
	Standard = "Standard",
	RedGreen = "Red-green (protan, deutan)",
	BlueYellow = "Blue-yellow (tritan)",
	NoColour = "No colour (lightness only)",
}

local blended = {}

-- The theme in use, with the colour vision swaps laid over it.
function Stoa:Theme()
	local name = self:ThemeName()
	local vision = self.db and self.db.vision
	local swaps = vision and self.visions[vision]
	if not swaps then return self.themes[name] end
	local key = name .. ":" .. vision
	if not blended[key] then
		local theme = {}
		for token, value in pairs(self.themes[name]) do theme[token] = value end
		for token, value in pairs(swaps) do theme[token] = value end
		-- A theme whose accent is already white keeps it: white has no hue
		-- to confuse, and it is that theme's whole character.
		if self.themes[name].neutralAccent then
			theme.accent, theme.shield = self.themes[name].accent, self.themes[name].shield
		end
		theme.classTint = false
		blended[key] = theme
	end
	return blended[key]
end

-- Whether names wear class colours. Each theme has its own answer (the
-- plain ones and the colour vision modes say no); the player's choice on
-- the Look page overrides it either way.
function Stoa:ClassTint()
	local pick = self.db and self.db.classNames
	if pick == "on" then return true end
	if pick == "off" then return false end
	return self:Theme().classTint and true or false
end

function Stoa:SetVision(name)
	if name ~= "Standard" and not self.visions[name] then return end
	self.db.vision = name
	self:Fire("STOA_THEME_CHANGED", self.db.theme)
end

-- "daylit" is the accent under the time of day (Modules/Grimoire/Console.lua
-- sets Stoa.daylight): its light moved, and the sky's colour blended in.
local function toHsl(r, g, b)
	local mx, mn = math.max(r, g, b), math.min(r, g, b)
	local h, s, l = 0, 0, (mx + mn) / 2
	if mx ~= mn then
		local d = mx - mn
		s = l > 0.5 and d / (2 - mx - mn) or d / (mx + mn)
		if mx == r then h = (g - b) / d + (g < b and 6 or 0)
		elseif mx == g then h = (b - r) / d + 2
		else h = (r - g) / d + 4 end
		h = h / 6
	end
	return h, s, l
end

local function toRgb(h, s, l)
	local a = s * math.min(l, 1 - l)
	local function f(n)
		local k = (n + h * 12) % 12
		return l - a * math.max(-1, math.min(k - 3, 9 - k, 1))
	end
	return f(0), f(8), f(4)
end

local function clamp(v) return math.max(0, math.min(1, v)) end

local PANEL_LIFT, PANEL_SOLID = 0.055, 0.96
function Stoa:Color(token)
	local theme = self:Theme()
	if token == "daylit" then
		local r, g, b, a = unpack(theme.accent)
		local day = self.daylight
		if not day then return r, g, b, a end
		local h, s, l = toHsl(r, g, b)
		r, g, b = toRgb(h, clamp(s * (1 + day.s)), clamp(l + day.l))
		local m = day.mix or 0
		return r + (day.r - r) * m, g + (day.g - g) * m, b + (day.b - b) * m, a
	end
	-- Slate's matte finish: the panel is a solid charcoal a step lighter
	-- than the theme's near-black, so the world no longer tints the cards.
	if token == "panel" and self.db and self.db.material == "slate" and self.db.slateFinish == "matte" then
		local r, g, b, a = unpack(theme.panel)
		return math.min(1, r + PANEL_LIFT), math.min(1, g + PANEL_LIFT), math.min(1, b + PANEL_LIFT), math.max(a or 1, PANEL_SOLID)
	end
	return unpack(theme[token] or theme.danger)
end

function Stoa:SetTheme(name)
	if not self.themes[name] and name ~= "Class" then return end
	self.db.theme = name
	self:Fire("STOA_THEME_CHANGED", name)
end

function Stoa:CycleTheme()
	local current = self.db.theme
	for i, name in ipairs(self.themeOrder) do
		if name == current then
			self:SetTheme(self.themeOrder[i % #self.themeOrder + 1])
			self:Print("Theme:", self.db.theme)
			return
		end
	end
	self:SetTheme("Bone")
end

-- /stoa vision cycles the colour vision modes; /stoa vision redgreen etc.
Stoa.commands.vision = function(rest)
	local wanted = rest and rest:lower():gsub("[%s%-]", "")
	local pick
	for _, name in ipairs(Stoa.visionOrder) do
		if wanted ~= "" and name:lower() == wanted then pick = name end
	end
	if not pick then
		local current = Stoa.db.vision or "Standard"
		for i, name in ipairs(Stoa.visionOrder) do
			if name == current then pick = Stoa.visionOrder[i % #Stoa.visionOrder + 1] end
		end
	end
	Stoa:SetVision(pick or "Standard")
	Stoa:Print("Colour vision:", Stoa.VISION_LABELS[Stoa.db.vision])
end

