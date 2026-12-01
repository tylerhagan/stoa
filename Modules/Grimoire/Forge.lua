-- Stoa: the Forge Style's console pieces.
-- The centre of the console is given over to three plaques: your portrait
-- in a ring with your name and bars on a plate to its right, your target
-- the same way round on the right, and the cast bar between them with its
-- pips under it. Gilded runs a gold-edged rim along the top that rises in
-- wings either side of the cast bar; Riveted keeps its iron rail.
local _, ns = ...
local Stoa = ns.Stoa
local UI = Stoa.UI
local Console = Stoa.modules.Grimoire

-- Each look's crown: positions are in the painting's own pixels (PX
-- wide, its centre line at PX/2), and W units wide on the console. `u`
-- and `v` are where the piece lies on its texture's canvas.
local LOOKS = {
	gilded = {
		FILE = "ForgeCrown", CROWN_W = 840, CROWN_PX = 2154, CROWN_PY = 441,
		U = { 0, 1 }, V = { 46 / 256, 1 },
		RING = { 163.5, 209.5 }, OPENING = 113, LEVEL = { 162, 367 },
		NAME = { 340, 702, 150, 205 },
		TOP_BAR = { 311, 723, 234, 272 },
		LOW_BAR = { 311, 723, 294, 332 },
		CAST = { 837, 1317, 84, 154 },
		PIPS = { 860, 968, 1077, 1186, 1294 }, PIP_Y = 255.5, PIP = 104,
	},
	-- Riveted: no name strip, so the name rides in the health bar.
	riveted = {
		FILE = "ForgeRivetCrown", CROWN_W = 835, CROWN_PX = 854, CROWN_PY = 119,
		U = { 85 / 1024, 939 / 1024 }, V = { 9 / 128, 1 },
		RING = { 66, 58 }, OPENING = 45, LEVEL = { 29, 102 },
		TOP_BAR = { 125, 280, 31, 55 },
		LOW_BAR = { 125, 280, 62, 88 },
		CAST = { 323, 532, 54, 77 },
		PIPS = { 377, 402, 427, 452, 477 }, PIP_Y = 100, PIP = 30,
	},
}

local FORGE = {
	-- How far the rings' centres stand over the console's top line.
	LIFT = 24,
	GREEN = { 0.22, 0.62, 0.24 },
	-- The rim: the painting's band (texels 168 to 254 of 256), its cap at
	-- the outer end, at this many units a texel, running in to the crown.
	WING_F = 0.45, WING_TOP = 78, WING_CAP = 40, WING_END = 640, WING_DROP = 6,
	WING_TUCK = 30,
}
Console.FORGE = FORGE

-- Takes this character's look into FORGE (once the settings are loaded).
function Console:ForgeSetup()
	local look = LOOKS[Stoa.db and Stoa.db.forgeLook == "riveted" and "riveted" or "gilded"]
	if FORGE.look == look then return FORGE end
	for key, value in pairs(look) do FORGE[key] = value end
	FORGE.NAME = look.NAME
	FORGE.look = look
	FORGE.UNIT = FORGE.CROWN_W / FORGE.CROWN_PX
	FORGE.TOP = FORGE.LIFT + FORGE.RING[2] * FORGE.UNIT
	FORGE.SEAL = math.floor(FORGE.OPENING * 2 * FORGE.UNIT)
	FORGE.SEAL_X = (FORGE.CROWN_PX / 2 - FORGE.RING[1]) * FORGE.UNIT
	FORGE.SEAL_Y = FORGE.LIFT
	FORGE.PIP_SIZE = look.PIP * FORGE.UNIT
	return FORGE
end

-- A point of the crown, as an offset from the console's top centre;
-- `mirror` takes it across to the target's side.
local function at(px, py, mirror)
	if mirror then px = FORGE.CROWN_PX - px end
	return (px - FORGE.CROWN_PX / 2) * FORGE.UNIT, FORGE.TOP - py * FORGE.UNIT
end

local function tex(file) return UI.MEDIA .. "Textures\\" .. file end

-- Pins a region over a box of the crown.
local function inside(region, frame, box, mirror)
	local x0, x1 = box[1], box[2]
	if mirror then x0, x1 = FORGE.CROWN_PX - x1, FORGE.CROWN_PX - x0 end
	local left, top = at(x0, box[3])
	local right, bottom = at(x1, box[4])
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", frame, "TOP", left, top)
	region:SetPoint("BOTTOMRIGHT", frame, "TOP", right, bottom)
end

local function round(owner, layer, sublevel, size)
	local face = owner:CreateTexture(nil, layer, nil, sublevel)
	face:SetSize(size, size)
	local mask = owner:CreateMaskTexture()
	mask:SetTexture(UI.CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(face)
	face:AddMaskTexture(mask)
	return face
end

local function channel(bar)
	if bar.track then bar.track:SetColorTexture(0.02, 0.02, 0.02, 0.9) end
end

-- The rim, two mirrored halves of one painting: a cap at the outer end
-- and the straight band stretched in to the crown, which covers its end.
function Console:BuildForgeWing(frame, layer, file)
	self:ForgeSetup()
	local f = FORGE.WING_F
	local h = (256 - FORGE.WING_TOP) * f
	local v0 = FORGE.WING_TOP / 256
	-- The band's foot sits a little into the console.
	local y = (254 - FORGE.WING_TOP) * f - FORGE.WING_DROP
	local capW = FORGE.WING_CAP * f
	local capU, endU = FORGE.WING_CAP / 1024, FORGE.WING_END / 1024
	local reach = FORGE.CROWN_W / 2 - FORGE.WING_TUCK
	for _, left in ipairs({ true, false }) do
		local outer = left and "TOPLEFT" or "TOPRIGHT"
		local function piece(u0, u1)
			local t = layer(file, -2)
			t:SetHeight(h)
			if left then t:SetTexCoord(u0, u1, v0, 1) else t:SetTexCoord(u1, u0, v0, 1) end
			return t
		end
		local cap = piece(0, capU)
		cap:SetWidth(capW)
		cap:SetPoint(outer, frame, outer, 0, y)
		local run = piece(capU, endU)
		run:SetPoint(left and "TOPLEFT" or "TOPRIGHT", cap, left and "TOPRIGHT" or "TOPLEFT")
		run:SetPoint(left and "TOPRIGHT" or "TOPLEFT", frame, "TOP", left and -reach or reach, y)
	end
end

-- Moves a resource bar and its number into a channel of the crown.
local function seat(bar, number, frame, box, mirror)
	inside(bar, frame, box, mirror)
	bar:SetReverseFill(mirror and true or false)
	channel(bar)
	if number then
		-- White over the bar, as on the concepts: in the bar's own colour
		-- it vanished into it.
		UI.unpaint(number)
		number:SetParent(bar)
		number:SetDrawLayer("OVERLAY")
		Stoa:SetFont(number, "sans", Stoa.typeSize.caption)
		number:SetTextColor(1, 1, 1)
		number:SetShadowColor(0, 0, 0, 1)
		number:SetShadowOffset(1, -1)
		number:ClearAllPoints()
		number:SetPoint("CENTER", bar, "CENTER", 0, 0)
		number:SetJustifyH("CENTER")
	end
end

-- The name in its strip; or, with none painted, inside the health bar at
-- the outer end with the number moved to the inner end.
function Console:ForgeName(name, frame, bar, number, mirror)
	if FORGE.NAME then
		inside(name, frame, FORGE.NAME, mirror)
		return
	end
	name:SetParent(bar)
	name:SetDrawLayer("OVERLAY")
	Stoa:SetFont(name, "sans", Stoa.typeSize.caption)
	name:SetShadowColor(0, 0, 0, 1)
	name:SetShadowOffset(1, -1)
	name:ClearAllPoints()
	name:SetPoint(mirror and "RIGHT" or "LEFT", bar, mirror and "RIGHT" or "LEFT", mirror and -6 or 6, 0)
	name:SetJustifyH(mirror and "RIGHT" or "LEFT")
	number:ClearAllPoints()
	number:SetPoint(mirror and "LEFT" or "RIGHT", bar, mirror and "LEFT" or "RIGHT", mirror and 6 or -6, 0)
	number:SetJustifyH(mirror and "LEFT" or "RIGHT")
end

-- The crown: one painting across the console's centre, standing on its
-- top line, over the rim and under the portraits. It stays up through a
-- fight with the plaques it holds.
function Console:BuildForge(frame)
	if not (self:Art() and self.seal and self.portrait) then return end
	self:ForgeSetup()
	for _, tick in ipairs(self.ringTicks or {}) do tick:Hide() end
	local crown = CreateFrame("Frame", nil, frame)
	crown:SetAllPoints()
	crown:SetFrameLevel(frame:GetFrameLevel() + 1)
	-- Your portrait over the crown, its level over that.
	self.seal:SetFrameLevel(crown:GetFrameLevel() + 2)
	if self.levelPlate then self.levelPlate:SetFrameLevel(crown:GetFrameLevel() + 6) end
	local art = crown:CreateTexture(nil, "BORDER")
	art:SetTexture(UI.MEDIA .. "Textures\\" .. FORGE.FILE)
	art:SetTexCoord(FORGE.U[1], FORGE.U[2], FORGE.V[1], FORGE.V[2])
	art:SetSize(FORGE.CROWN_W, FORGE.CROWN_PY * FORGE.UNIT)
	art:SetPoint("TOP", frame, "TOP", 0, FORGE.TOP)
	self.forgeCrown = crown

	-- You.
	local name = UI.text(crown, "serif", Stoa.typeSize.label, "text", "CENTER")
	name:SetText(UnitName("player"))
	name:SetTextColor(UI.classColor("player"))
	self.forgeYou = { name = name }
	self.health:SetParent(crown)
	self.mana:SetParent(crown)
	seat(self.health, self.healthText, frame, FORGE.TOP_BAR)
	seat(self.mana, self.manaText, frame, FORGE.LOW_BAR)
	self:ForgeName(name, frame, self.health, self.healthText)
	UI.unpaint(self.health)
	self.health:SetStatusBarColor(unpack(FORGE.GREEN))
	-- No captions: the crown says what the bars are.
	local parts = self.resourceParts
	if parts[3] then parts[3]:SetAlpha(0) end
	if parts[6] then parts[6]:SetAlpha(0) end
	local plate = self.levelPlate
	if plate then
		plate.fill:SetVertexColor(0, 0, 0, 0)
		if plate.wash then plate.wash:Hide() end
		if plate.edge then plate.edge:Clear() end
		plate:ClearAllPoints()
		plate:SetPoint("CENTER", frame, "TOP", at(FORGE.LEVEL[1], FORGE.LEVEL[2]))
	end

	self:BuildForgeTarget(frame, crown)
	self:BuildForgeCast(frame, crown)
	self:BuildForgePips(frame, crown)
end

-- Your target, in the crown's other pod; only its contents come and go.
function Console:BuildForgeTarget(frame, crown)
	local holder = CreateFrame("Frame", nil, crown)
	holder:SetAllPoints()
	local portrait = round(holder, "ARTWORK", 0, FORGE.SEAL)
	portrait:SetPoint("CENTER", frame, "TOP", at(FORGE.RING[1], FORGE.RING[2], true))
	local name = UI.text(holder, "serif", Stoa.typeSize.label, "text", "CENTER")
	local t = { holder = holder, portrait = portrait, name = name }
	t.health = UI.bar(holder, 10, 3, "health")
	t.power = UI.bar(holder, 10, 3, "mana")
	UI.unpaint(t.health)
	UI.unpaint(t.power)
	t.healthText = holder:CreateFontString(nil, "OVERLAY")
	t.powerText = holder:CreateFontString(nil, "OVERLAY")
	UI.paint(t.healthText, "text")
	UI.paint(t.powerText, "text")
	seat(t.health, t.healthText, frame, FORGE.TOP_BAR, true)
	seat(t.power, t.powerText, frame, FORGE.LOW_BAR, true)
	self:ForgeName(name, frame, t.health, t.healthText, true)
	t.level = UI.text(holder, "serif", Stoa.typeSize.label, "accent", "CENTER")
	t.level:SetPoint("CENTER", frame, "TOP", at(FORGE.LEVEL[1], FORGE.LEVEL[2], true))
	self.forgeTarget = t

	local function update() self:UpdateForgeTarget() end
	local function bars() self:UpdateForgeTargetBars() end
	Stoa:On("PLAYER_TARGET_CHANGED", update)
	Stoa:On("PLAYER_ENTERING_WORLD", update)
	Stoa:OnUnit("UNIT_PORTRAIT_UPDATE", { "target" }, update)
	Stoa:OnUnit("UNIT_NAME_UPDATE", { "target" }, update)
	Stoa:OnUnit("UNIT_LEVEL", { "target" }, update)
	Stoa:OnUnit("UNIT_FACTION", { "target" }, update)
	Stoa:OnUnit("UNIT_HEALTH", { "target" }, bars)
	Stoa:OnUnit("UNIT_MAXHEALTH", { "target" }, bars)
	Stoa:OnUnit("UNIT_POWER_UPDATE", { "target" }, bars)
	Stoa:OnUnit("UNIT_MAXPOWER", { "target" }, bars)
	Stoa:OnUnit("UNIT_DISPLAYPOWER", { "target" }, update)
	update()
end

local function short(value)
	if value == nil then return "" end
	if Stoa:IsSecret(value) then return value end
	if AbbreviateLargeNumbers then return AbbreviateLargeNumbers(value) end
	return value
end

function Console:UpdateForgeTargetBars()
	local t = self.forgeTarget
	if not (t and UnitExists("target")) then return end
	UI.setUnitBar(t.health, "target", "health")
	t.healthText:SetFormattedText("%s / %s", short(UnitHealth("target")), short(UnitHealthMax("target")))
	local max = Stoa:PlainNumber(UnitPowerMax("target"))
	local has = max == nil or max > 0
	t.power:SetShown(has)
	if has then
		UI.setUnitBar(t.power, "target", "power")
		t.powerText:SetFormattedText("%s / %s", short(UnitPower("target")), short(UnitPowerMax("target")))
	end
end

function Console:UpdateForgeTarget()
	local t = self.forgeTarget
	if not t then return end
	local has = UnitExists("target") and true or false
	t.holder:SetShown(has)
	if not has then return end
	SetPortraitTexture(t.portrait, "target")
	t.name:SetText(UnitName("target"))
	local hostile = UnitCanAttack("player", "target")
	if Stoa:IsSecret(hostile) then hostile = false end
	if UnitIsPlayer("target") then
		t.name:SetTextColor(UI.classColor("target"))
	elseif hostile then
		t.name:SetTextColor(Stoa:Color("hostile"))
	else
		t.name:SetTextColor(Stoa:Color("text"))
	end
	if hostile then
		t.health:SetStatusBarColor(Stoa:Color("hostile"))
	else
		t.health:SetStatusBarColor(unpack(FORGE.GREEN))
	end
	local _, token = UnitPowerType("target")
	local color = token and not Stoa:IsSecret(token) and PowerBarColor and PowerBarColor[token]
	if color then
		t.power:SetStatusBarColor(color.r, color.g, color.b)
	else
		t.power:SetStatusBarColor(Stoa:Color("mana"))
	end
	local level = Stoa:PlainNumber(UnitLevel("target"))
	t.level:SetText(level and (level < 0 and "??" or level) or "")
	self:UpdateForgeTargetBars()
end

-- The cast bar, in the crown's frame at the top, filling only while you
-- cast, the spell's icon at its left end. Blizzard's own is left as it is.
function Console:BuildForgeCast(frame, crown)
	local holder = CreateFrame("Frame", nil, crown)
	inside(holder, frame, FORGE.CAST)
	local icon = holder:CreateTexture(nil, "ARTWORK")
	icon:SetPoint("TOPLEFT")
	icon:SetPoint("BOTTOMLEFT")
	icon:SetWidth((FORGE.CAST[4] - FORGE.CAST[3]) * FORGE.UNIT)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local bar = UI.bar(holder, 10, 10, "accent")
	bar:SetPoint("TOPLEFT", icon, "TOPRIGHT", 2, 0)
	bar:SetPoint("BOTTOMRIGHT")
	channel(bar)
	bar.track:SetColorTexture(0, 0, 0, 0)
	local spell = UI.text(bar, "sans", Stoa.typeSize.caption, "text", "LEFT")
	spell:SetPoint("LEFT", bar, "LEFT", 8, 0)
	spell:SetPoint("RIGHT", bar, "RIGHT", -44, 0)
	spell:SetWordWrap(false)
	local timer = UI.text(bar, "sans", Stoa.typeSize.caption, "muted", "RIGHT")
	timer:SetPoint("RIGHT", bar, "RIGHT", -8, 0)
	local c = { holder = holder, icon = icon, bar = bar, spell = spell, timer = timer }
	self.forgeCast = c

	local function update() self:UpdateForgeCast() end
	for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
		"UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START",
		"UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_CHANNEL_UPDATE" }) do
		Stoa:OnUnit(event, { "player" }, update)
	end
	Stoa:On("PLAYER_ENTERING_WORLD", update)
	c.tick = Stoa:GuardUpdate(function() self:TickForgeCast() end)
	update()
end

function Console:UpdateForgeCast()
	local c = self.forgeCast
	if not c then return end
	local name, _, texture, start, finish = UnitCastingInfo("player")
	local channelling = false
	if not name then
		name, _, texture, start, finish = UnitChannelInfo("player")
		channelling = name and true or false
	end
	if Stoa:IsSecret(start) or Stoa:IsSecret(finish) then name = nil end
	if not (name and start and finish and finish > start) then
		c.start = nil
		c.bar:SetValue(0)
		c.icon:Hide()
		c.spell:SetText("")
		c.timer:SetText("")
		c.holder:SetScript("OnUpdate", nil)
		return
	end
	c.start, c.finish, c.channelling = start / 1000, finish / 1000, channelling
	c.icon:SetTexture(texture)
	c.icon:Show()
	c.spell:SetText(name)
	c.holder:SetScript("OnUpdate", c.tick)
	self:TickForgeCast()
end

function Console:TickForgeCast()
	local c = self.forgeCast
	if not (c and c.start) then return end
	local now = GetTime()
	local length = c.finish - c.start
	local done = math.min(math.max((now - c.start) / length, 0), 1)
	c.bar:SetValue(c.channelling and 1 - done or done)
	c.timer:SetFormattedText("%.1f", math.max(c.finish - now, 0))
end

-- Pips under the cast bar: combo points, or holy power where the game has
-- it. Hidden for anyone who has neither.
local function pipKind()
	local _, class = UnitClass("player")
	local types = Enum and Enum.PowerType
	if (class == "ROGUE" or class == "DRUID") then return "combo", types and types.ComboPoints end
	if class == "PALADIN" and types and types.HolyPower then return "holy", types.HolyPower end
	return nil
end

-- The crown has five sockets; fewer points take the middle ones.
function Console:BuildForgePips(frame, crown)
	local kind, powerType = pipKind()
	if not kind then return end
	local pips = {}
	for i, x in ipairs(FORGE.PIPS) do
		local pip = crown:CreateTexture(nil, "ARTWORK", nil, 2)
		pip:SetSize(FORGE.PIP_SIZE, FORGE.PIP_SIZE)
		pip:SetPoint("CENTER", frame, "TOP", at(x, FORGE.PIP_Y))
		pip:SetTexture(tex("ForgePipLit"))
		pips[i] = pip
	end
	self.forgePips = { list = pips, kind = kind, powerType = powerType }
	local function update() self:UpdateForgePips() end
	Stoa:OnUnit("UNIT_POWER_UPDATE", { "player" }, update)
	Stoa:OnUnit("UNIT_MAXPOWER", { "player" }, update)
	Stoa:On("PLAYER_TARGET_CHANGED", update)
	Stoa:On("PLAYER_ENTERING_WORLD", update)
	update()
end

function Console:UpdateForgePips()
	local p = self.forgePips
	if not p then return end
	local points, most
	if p.kind == "combo" then
		local Sign = Stoa.Sign
		points = Sign and Sign.comboPoints and Sign.comboPoints()
		if points == nil and GetComboPoints then points = Stoa:PlainNumber(GetComboPoints("player", "target")) end
		most = p.powerType and Stoa:PlainNumber(UnitPowerMax("player", p.powerType)) or 5
	else
		points = Stoa:PlainNumber(UnitPower("player", p.powerType))
		most = Stoa:PlainNumber(UnitPowerMax("player", p.powerType))
	end
	most = math.min(most and most > 0 and most or 5, #p.list)
	points = points or 0
	local first = math.floor((#p.list - most) / 2) + 1
	for i, pip in ipairs(p.list) do
		local n = i - first + 1
		pip:SetShown(n >= 1 and n <= most and n <= points)
	end
end

-- Your numbers as "now / most", in the bars.
function Console:ForgeNumbers()
	self.healthText:SetFormattedText("%s / %s", short(UnitHealth("player")), short(UnitHealthMax("player")))
	self.manaText:SetFormattedText("%s / %s", short(UnitPower("player")), short(UnitPowerMax("player")))
	self.manaText:SetTextColor(1, 1, 1)
end
