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

local FORGE = {
	SEAL_X = 530, SEAL_Y = 20,
	-- The ring's opening is this much of the painting, its centre a touch
	-- below the middle, the level socket down and to the outside.
	OPENING = 0.83, RING_DROP = 0.009, SOCKET_X = -0.358, SOCKET_Y = -0.357,
	PLATE_W = 330, PLATE_H = 84, PLATE_IN = 8,
	GREEN = { 0.22, 0.62, 0.24 },
	-- Where the name and the two bars sit on the plate, as parts of it.
	NAME = { 0.066, 0.933, 0.08, 0.447 },
	TOP_BAR = { 0.058, 0.941, 0.511, 0.673 },
	LOW_BAR = { 0.058, 0.941, 0.727, 0.892 },
	CAST_W = 360, CAST_H = 45, CAST_Y = 86,
	ICON = { 0.009, 0.081, 0.11, 0.85 },
	CHANNEL = { 0.09, 0.99, 0.13, 0.86 },
	PIP = 18, PIP_GAP = 2, PIP_Y = 6,
	-- The rim: the painting's band (texels 168 to 254 of 256, the wing to
	-- 82), its cap and its rising end, at this many units a texel.
	WING_F = 0.45, WING_TOP = 78, WING_CAP = 40, WING_END = 640, WING_DROP = 6,
	WING_GAP = 170,
}
Console.FORGE = FORGE

local function tex(file) return UI.MEDIA .. "Textures\\" .. file end

-- Pins a region into part of a painted piece, given as fractions of it.
local function inside(region, piece, w, h, box, mirror)
	local x0, x1, y0, y1 = box[1], box[2], box[3], box[4]
	if mirror then x0, x1 = 1 - x1, 1 - x0 end
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", piece, "TOPLEFT", x0 * w, -y0 * h)
	region:SetPoint("BOTTOMRIGHT", piece, "TOPLEFT", x1 * w, -y1 * h)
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

-- The rim, two mirrored halves of one painting: a cap at the outer end,
-- the straight band stretched, and the wing rising at the inner end.
function Console:BuildForgeWing(frame, layer, file)
	local f = FORGE.WING_F
	local h = (256 - FORGE.WING_TOP) * f
	local v0 = FORGE.WING_TOP / 256
	-- The band's foot sits a little into the console.
	local y = (256 - FORGE.WING_TOP) * f - FORGE.WING_DROP - (256 - 254) * f
	local capW, endW = FORGE.WING_CAP * f, (1024 - FORGE.WING_END) * f
	local capU, endU = FORGE.WING_CAP / 1024, FORGE.WING_END / 1024
	for _, side in ipairs({ "LEFT", "RIGHT" }) do
		local left = side == "LEFT"
		local outer = left and "TOPLEFT" or "TOPRIGHT"
		local sign = left and 1 or -1
		local function piece(u0, u1)
			local t = layer(file, -2)
			t:SetHeight(h)
			if left then t:SetTexCoord(u0, u1, v0, 1) else t:SetTexCoord(u1, u0, v0, 1) end
			return t
		end
		local cap = piece(0, capU)
		cap:SetWidth(capW)
		cap:SetPoint(outer, frame, outer, 0, y)
		local wing = piece(endU, 1)
		wing:SetWidth(endW)
		wing:SetPoint(left and "TOPRIGHT" or "TOPLEFT", frame, "TOP", -sign * FORGE.WING_GAP, y)
		local run = piece(capU, endU)
		run:SetPoint(left and "TOPLEFT" or "TOPRIGHT", cap, left and "TOPRIGHT" or "TOPLEFT")
		run:SetPoint(left and "BOTTOMRIGHT" or "BOTTOMLEFT", wing, left and "BOTTOMLEFT" or "BOTTOMRIGHT")
	end
end

-- A ring and its plate; `mirror` turns it round for the target.
function Console:ForgePlaque(owner, anchor, mirror)
	local size = 110
	local ringSize = size / FORGE.OPENING
	local ring = owner:CreateTexture(nil, "OVERLAY", nil, 1)
	ring:SetTexture(tex("ForgeRing"))
	ring:SetSize(ringSize, ringSize)
	ring:SetPoint("CENTER", anchor, "CENTER", 0, FORGE.RING_DROP * ringSize)
	if mirror then ring:SetTexCoord(1, 0, 0, 1) end
	local plate = owner:CreateTexture(nil, "BORDER", nil, 1)
	plate:SetTexture(tex("ForgePlate"))
	plate:SetSize(FORGE.PLATE_W, FORGE.PLATE_H)
	local reach = ringSize / 2 - FORGE.PLATE_IN
	if mirror then
		plate:SetTexCoord(1, 0, 0, 1)
		plate:SetPoint("RIGHT", anchor, "CENTER", -reach, 0)
	else
		plate:SetPoint("LEFT", anchor, "CENTER", reach, 0)
	end
	local name = UI.text(owner, "serif", Stoa.typeSize.label, "text", "CENTER")
	inside(name, plate, FORGE.PLATE_W, FORGE.PLATE_H, FORGE.NAME, mirror)
	local sx = (mirror and -FORGE.SOCKET_X or FORGE.SOCKET_X) * ringSize
	local sy = FORGE.SOCKET_Y * ringSize
	return { ring = ring, plate = plate, name = name, ringSize = ringSize, socketX = sx, socketY = sy }
end

-- Moves a resource bar and its number into a channel of the plate.
local function seat(bar, number, plate, box, mirror)
	inside(bar, plate, FORGE.PLATE_W, FORGE.PLATE_H, box, mirror)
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

function Console:BuildForge(frame)
	if not (self:Art() and self.seal and self.portrait) then return end
	for _, tick in ipairs(self.ringTicks or {}) do tick:Hide() end

	-- You.
	local you = self:ForgePlaque(self.seal, self.portrait, false)
	you.name:SetText(UnitName("player"))
	you.name:SetTextColor(UI.classColor("player"))
	self.forgeYou = you
	seat(self.health, self.healthText, you.plate, FORGE.TOP_BAR)
	UI.unpaint(self.health)
	self.health:SetStatusBarColor(unpack(FORGE.GREEN))
	seat(self.mana, self.manaText, you.plate, FORGE.LOW_BAR)
	-- No captions: the plate says what the bars are.
	local parts = self.resourceParts
	if parts[3] then parts[3]:SetAlpha(0) end
	if parts[6] then parts[6]:SetAlpha(0) end
	local plate = self.levelPlate
	if plate then
		plate.fill:SetVertexColor(0, 0, 0, 0)
		if plate.wash then plate.wash:Hide() end
		if plate.edge then plate.edge:Clear() end
		plate:ClearAllPoints()
		plate:SetPoint("CENTER", self.portrait, "CENTER", you.socketX, you.socketY)
	end

	self:BuildForgeTarget(frame)
	self:BuildForgeCast(frame)
	self:BuildForgePips()
end

-- Your target, mirrored at the other side. It stays up through a fight,
-- standing on the folded console as your seal does.
function Console:BuildForgeTarget(frame)
	local holder = CreateFrame("Frame", nil, frame)
	holder:SetSize(1, 1)
	holder:SetPoint("CENTER", frame, "TOP", FORGE.SEAL_X, FORGE.SEAL_Y)
	holder:SetFrameLevel(self.seal:GetFrameLevel())
	local portrait = round(holder, "ARTWORK", 0, 110)
	portrait:SetPoint("CENTER")
	local t = self:ForgePlaque(holder, portrait, true)
	t.holder, t.portrait = holder, portrait
	t.health = UI.bar(holder, 10, 3, "health")
	t.power = UI.bar(holder, 10, 3, "mana")
	UI.unpaint(t.health)
	UI.unpaint(t.power)
	t.healthText = holder:CreateFontString(nil, "OVERLAY")
	t.powerText = holder:CreateFontString(nil, "OVERLAY")
	UI.paint(t.healthText, "text")
	UI.paint(t.powerText, "text")
	seat(t.health, t.healthText, t.plate, FORGE.TOP_BAR, true)
	seat(t.power, t.powerText, t.plate, FORGE.LOW_BAR, true)
	t.level = UI.text(holder, "serif", Stoa.typeSize.label, "accent", "CENTER")
	t.level:SetPoint("CENTER", portrait, "CENTER", t.socketX, t.socketY)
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

-- The cast bar: always on its plate, the bar filling only while you cast.
-- Blizzard's own cast bar is left as it is.
function Console:BuildForgeCast(frame)
	local holder = CreateFrame("Frame", nil, frame)
	holder:SetSize(FORGE.CAST_W, FORGE.CAST_H)
	holder:SetPoint("CENTER", frame, "TOP", 0, FORGE.CAST_Y)
	holder:SetFrameLevel(self.seal:GetFrameLevel())
	local plate = holder:CreateTexture(nil, "BORDER", nil, 1)
	plate:SetTexture(tex("ForgeCast"))
	plate:SetAllPoints()
	local icon = holder:CreateTexture(nil, "ARTWORK")
	inside(icon, plate, FORGE.CAST_W, FORGE.CAST_H, FORGE.ICON)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local bar = UI.bar(holder, 10, 10, "accent")
	inside(bar, plate, FORGE.CAST_W, FORGE.CAST_H, FORGE.CHANNEL)
	channel(bar)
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

function Console:BuildForgePips()
	local kind, powerType = pipKind()
	if not kind then return end
	local holder = self.forgeCast.holder
	local pips = {}
	for i = 1, 6 do
		local pip = holder:CreateTexture(nil, "ARTWORK", nil, 2)
		pip:SetSize(FORGE.PIP, FORGE.PIP)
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
	local step = FORGE.PIP + FORGE.PIP_GAP
	local holder = self.forgeCast.holder
	for i, pip in ipairs(p.list) do
		if i <= most then
			pip:SetTexture(tex(i <= points and "ForgePipLit" or "ForgePipDark"))
			pip:ClearAllPoints()
			pip:SetPoint("TOP", holder, "BOTTOM", (i - (most + 1) / 2) * step, FORGE.PIP_Y)
			pip:Show()
		else
			pip:Hide()
		end
	end
end

-- Your numbers as "now / most", in the bars.
function Console:ForgeNumbers()
	self.healthText:SetFormattedText("%s / %s", short(UnitHealth("player")), short(UnitHealthMax("player")))
	self.manaText:SetFormattedText("%s / %s", short(UnitPower("player")), short(UnitPowerMax("player")))
	self.manaText:SetTextColor(1, 1, 1)
end
