-- Stoa: nameplates in Stoa's hand.
-- Blizzard still builds and drives every plate (so hidden combat values keep
-- working); Stoa changes how they look:
--   * a flat bar in a rounded dark track, and a rounded bone edge around
--     your target instead of Blizzard's frame
--   * colour by what you can do, not red/yellow/green: amber for an enemy,
--     a pale straw for neutral (picked to stand apart from the theme's
--     amber in lightness and hue), blue for friends, and grey only for tapped or
--     dead, as in the base game; enemy players keep class colour
--   * names and cast text in Stoa's sans with a fine outline; the level as
--     a plain number shaded by how hard the fight is
--   * cast bars on a dark ground with a cropped icon; Blizzard's shield
--     still marks a cast you can't interrupt
-- Plates the game won't let addons touch (friendly plates in instances) are
-- left alone.
--
-- Styles (Settings, Nameplate style), all in the theme's colours:
--   Stoa   : the rounded track above
--   Bold   : a heavy dark frame, a bevelled bar, the health value in it
--   Inline : name at the bar's left and health at its right, inside it
--   Brass  : a brass edge and a level badge on the bar's end
--   Slim   : a thin bar under the name, for busy pulls
--   Matte  : the Matte slab's health line: a slim line in a black track
--            with a fine black rim, and the level kept quiet
-- The target can be marked by its edge, by arrows either side, or by a soft
-- glow behind it; plates you aren't targeting can fade, and the target can
-- grow a little (the game's own scale setting).
local _, ns = ...
local Stoa = ns.Stoa
local hooksecurefunc = Stoa.SafeHook
local UI = Stoa.UI

local Plates = Stoa:NewModule("Plates", {
	style = "stoa",
	marker = "glow",
	-- 0 to 100: how much plates you aren't targeting fade while you have one.
	fade = 0,
	fadeChoice = "0",
	-- 100 to 150: the target plate's size, in percent.
	targetScale = 100,
	scaleChoice = "100",
	-- The game's damage numbers over what you hit, in percent of its size.
	-- They're drawn in the world, so no addon can move them; smaller keeps
	-- them from covering the Halo when an enemy stands on you.
	damageText = "75",
})

-- Bar height (nil keeps Blizzard's), edge kind and what's written in it.
local STYLES = {
	stoa = { freeName = true, lineCast = true },
	bold = { height = 16, box = 3, bevel = true, value = "CENTER", nameSize = 2 },
	inline = { height = 18, pill = true, value = "RIGHT", nameInside = true },
	brass = { height = 12, brass = true, bevel = true, badge = true },
	slim = { height = 5, pill = true },
	matte = { height = 7, flush = true, quietLevel = true, freeName = true, lineCast = true },
}

function Plates:Style()
	return STYLES[self.db.style] or STYLES.stoa
end

-- How far the rounded track reaches past the bar's own edges.
local PAD = 2

local guarded = Stoa.safe.guarded

local function isPlate(frame)
	local unit = frame and frame.unit
	return type(unit) == "string" and not Stoa:IsSecret(unit) and unit:find("^nameplate") ~= nil
		and not (frame.IsForbidden and frame:IsForbidden())
end

-- Reads a unit fact, or nil when the game hides it.
local function known(value)
	if Stoa:IsSecret(value) then return nil end
	return value
end

-- Colour ---------------------------------------------------------------------

-- Neutral is not the theme's accent: in some themes the accent sits right
-- next to the danger colour (Graphite uses the same amber for both), so a
-- neutral mob looked hostile. The first of these that is clearly apart from
-- the hostile red, danger and the friendly blue is used.
local NEUTRAL_CANDIDATES = {
	{ 0.91, 0.86, 0.60 }, -- pale straw
	{ 0.80, 0.80, 0.80 }, -- light grey
	{ 0.62, 0.86, 0.70 }, -- sage
}

local function apart(a, b)
	local dr, dg, db = a[1] - b[1], a[2] - b[2], a[3] - b[3]
	return (dr * dr + dg * dg + db * db) > 0.09
end

local function neutralColour()
	local hostile, danger, mana = { Stoa:Color("hostile") }, { Stoa:Color("danger") }, { Stoa:Color("mana") }
	for _, colour in ipairs(NEUTRAL_CANDIDATES) do
		if apart(colour, hostile) and apart(colour, danger) and apart(colour, mana) then return colour end
	end
	return NEUTRAL_CANDIDATES[1]
end
-- Tooltips name neutral units in the same colour.
function Stoa:NeutralColour() return unpack(neutralColour()) end

local function healthToken(frame)
	local unit = frame.unit
	if not known(UnitIsConnected(unit)) or known(UnitIsDead(unit)) then return "muted", 0.6 end
	if known(UnitIsPlayer(unit)) and known(UnitCanAttack("player", unit)) then
		local _, class = UnitClass(unit)
		local color = Stoa:ClassTint() and known(class) and RAID_CLASS_COLORS[class]
		if color then return color end
		return "health"
	end
	if known(UnitIsTapDenied(unit)) and not known(UnitPlayerControlled(unit)) then return "muted", 0.6 end
	local reaction = known(UnitReaction(unit, "player"))
	if reaction and reaction >= 5 then return "mana" end
	if reaction == 4 then
		local c = neutralColour()
		return { r = c[1], g = c[2], b = c[3] }
	end
	return "hostile"
end

local function colourHealth(frame)
	if not frame.stoaDressed or not isPlate(frame) then return end
	local token, alpha = healthToken(frame)
	local r, g, b
	if type(token) == "table" then
		r, g, b = token.r, token.g, token.b
	else
		r, g, b = Stoa:Color(token)
	end
	frame.healthBar:SetStatusBarColor(r, g, b, alpha or 1)
end

local function colourName(frame)
	if not frame.stoaDressed or not isPlate(frame) or not frame.name then return end
	local unit = frame.unit
	if known(UnitIsDead(unit)) or (known(UnitIsTapDenied(unit)) and not known(UnitPlayerControlled(unit))) then
		frame.name:SetVertexColor(Stoa:Color("muted"))
		return
	end
	if known(UnitIsPlayer(unit)) then
		local _, class = UnitClass(unit)
		local color = Stoa:ClassTint() and known(class) and RAID_CLASS_COLORS[class]
		if color then
			frame.name:SetVertexColor(color.r, color.g, color.b)
			return
		end
	end
	frame.name:SetVertexColor(Stoa:Color("text"))
end

-- Type -----------------------------------------------------------------------

-- Keeps the size Blizzard chose (it follows the nameplate size setting),
-- remembered from the first look so the text size setting applies once.
local function sans(fs)
	if not (fs and fs.GetFont) then return end
	if not fs.stoaBaseSize then
		local _, size = fs:GetFont()
		fs.stoaBaseSize = size or Stoa.typeSize.body
	end
	Stoa:SetFont(fs, "sans", fs.stoaBaseSize)
	UI.legible(fs)
end

local function refont(frame)
	sans(frame.name)
	local bar = frame.healthBar
	if bar then
		sans(bar.Text)
		sans(bar.LeftText)
		sans(bar.RightText)
	end
	local cast = frame.CastBarsContainer and frame.CastBarsContainer.castBar
	if cast then
		sans(cast.Text)
		sans(cast.CastTargetNameText)
	end
end

-- Level ----------------------------------------------------------------------
-- The level sits as a plain number beside the bar. Its shade says how hard
-- the fight is by lightness, not green to red: muted for easy, bone for a
-- fair fight, pale gold a few levels up, amber well above you.

local function levelToken(diff)
	local trivial = C_QuestLog and C_QuestLog.GetTrivialRange and C_QuestLog.GetTrivialRange() or 5
	if diff < -trivial or diff <= -3 then return "muted" end
	if diff <= 2 then return "text" end
	if diff <= 4 then return "accent" end
	return "danger"
end

local function colourLevel(frame)
	if not frame.stoaDressed or not isPlate(frame) then return end
	local level = frame.PlayerLevelDiffFrame
	local text = level and level.playerLevelDiffText
	if not (text and level:IsShown()) then return end
	local theirs = known(UnitEffectiveLevel(frame.unit))
	local mine = known(UnitEffectiveLevel("player"))
	if not (theirs and mine) or theirs <= 0 then return end
	local token = known(UnitCanAttack("player", frame.unit)) and levelToken(theirs - mine) or "muted"
	-- The Matte line keeps the level quiet unless the fight is above you.
	if Plates:Style().quietLevel and token ~= "danger" then token = "muted" end
	text:SetText(theirs)
	text:SetTextColor(Stoa:Color(token))
end

-- Target edge ----------------------------------------------------------------

local function isTarget(frame)
	if frame.unit and not Stoa:IsSecret(frame.unit) then
		local same = UnitIsUnit(frame.unit, "target")
		if not Stoa:IsSecret(same) then return same and true or false end
	end
	return frame.IsTarget and frame:IsTarget() or false
end

local function targetEdge(frame)
	local edge = frame.stoaTargetEdge
	if not edge then return end
	local target = isTarget(frame)
	local marker = Plates.db.marker
	if target and marker == "edge" then
		edge:Set(Stoa:Color("text"))
	else
		edge:Clear()
	end
	local parts = frame.stoaParts
	if parts then
		for _, arrow in ipairs(parts.arrows) do arrow:SetShown(target and marker == "arrows") end
		parts.glow:SetShown(target and marker == "glow")
	end
	-- Plates you aren't targeting fade while you have a target.
	local fade = (Plates.db.fade or 0) / 100
	local alpha = 1
	if fade > 0 and not target and UnitExists("target") then alpha = 1 - fade end
	frame:SetAlpha(alpha)
end

-- Style parts -----------------------------------------------------------------
-- Built once per plate, hidden; the chosen style shows its own.

local function arrowTexture(tex, flip)
	local atlas = flip and "common-icon-backarrow" or "common-icon-forwardarrow"
	if not (C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) and pcall(tex.SetAtlas, tex, atlas)) then
		tex:SetTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
		if flip then tex:SetTexCoord(1, 0, 0, 1) end
	end
end

local function buildParts(frame)
	local bar = frame.healthBar
	local parts = { arrows = {} }
	local holder = CreateFrame("Frame", nil, bar)
	holder:SetAllPoints()
	holder:SetFrameLevel(bar:GetFrameLevel() + 2)
	parts.holder = holder

	-- A dark well behind the bar in every style, so the missing health
	-- reads against the fill even over the target glow or bright ground.
	-- (The rulebook's well, in the plates' small corner.)
	local well = UI.pillFill(bar, 0, true)
	well:SetDrawLayer("BACKGROUND", -6)
	well:SetVertexColor(0, 0, 0, UI.SURFACES.well.black)
	parts.well = well

	-- Bold: a dark box well past the bar's edges.
	local box = UI.pillFill(bar, 3, true)
	box:SetDrawLayer("BACKGROUND", -7)
	box:SetVertexColor(0, 0, 0, 0.92)
	parts.box = box
	-- A bevel: light along the top, shade along the foot, over the fill.
	local bevel = holder:CreateTexture(nil, "ARTWORK")
	bevel:SetAllPoints(bar)
	bevel:SetColorTexture(1, 1, 1, 1)
	if bevel.SetGradient and CreateColor then
		bevel:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.35), CreateColor(1, 1, 1, 0.22))
	else
		bevel:SetAlpha(0.12)
	end
	parts.bevel = bevel

	-- Brass: an accent edge and a small level badge on the right.
	-- Two fine rounded lines make the 2px brass edge.
	local brassOuter, brassInner = UI.pillEdge(holder, 2, true), UI.pillEdge(holder, 1, true)
	parts.brass = {
		Set = function(_, r, g, b, a)
			brassOuter:Set(r, g, b, a)
			brassInner:Set(r, g, b, a)
		end,
		Clear = function()
			brassOuter:Clear()
			brassInner:Clear()
		end,
	}
	local badge = CreateFrame("Frame", nil, holder)
	badge:SetSize(26, 18)
	badge:SetPoint("LEFT", bar, "RIGHT", 3, 0)
	local badgeFill = UI.pillFill(badge, 0, true)
	badgeFill:SetVertexColor(0, 0, 0, 0.85)
	badge.edge = UI.pillEdge(badge, 0, true)
	badge.text = UI.text(badge, "sans", Stoa.typeSize.caption, "accent", "CENTER")
	badge.text:SetPoint("CENTER", 0, 0)
	parts.badge = badge

	-- Words inside the bar.
	parts.value = UI.text(holder, "sans", Stoa.typeSize.caption, "text", "CENTER")
	UI.legible(parts.value)
	parts.name = UI.text(holder, "sans", Stoa.typeSize.caption, "text", "LEFT")
	parts.name:SetPoint("LEFT", bar, "LEFT", 5, 0)
	parts.name:SetPoint("RIGHT", bar, "RIGHT", -44, 0)
	parts.name:SetWordWrap(false)
	UI.legible(parts.name)

	-- Target marks.
	for i, flip in ipairs({ false, true }) do
		local arrow = holder:CreateTexture(nil, "OVERLAY")
		arrow:SetSize(14, 22)
		arrowTexture(arrow, flip)
		UI.tint(arrow, "text")
		arrow:SetVertexColor(Stoa:Color("text"))
		if i == 1 then arrow:SetPoint("RIGHT", bar, "LEFT", -6, 0) else arrow:SetPoint("LEFT", bar, "RIGHT", 6, 0) end
		arrow:Hide()
		parts.arrows[i] = arrow
	end
	local glow = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
	glow:SetPoint("TOPLEFT", -22, 16)
	glow:SetPoint("BOTTOMRIGHT", 22, -16)
	glow:SetTexture("Interface\\GLUES\\Models\\UI_Draenei\\GenericGlow64")
	glow:SetBlendMode("ADD")
	UI.tint(glow, "accent", 0.55)
	glow:SetVertexColor(Stoa:Color("accent"))
	glow:SetAlpha(0.55)
	glow:Hide()
	parts.glow = glow

	frame.stoaParts = parts
	return parts
end

local function healthValue(frame)
	local parts = frame.stoaParts
	if not parts or not parts.value:IsShown() then return end
	local ok = pcall(function()
		local now = UnitHealth(frame.unit)
		-- A hidden value can be shown but not shortened.
		parts.value:SetText(not Stoa:IsSecret(now) and AbbreviateLargeNumbers and AbbreviateLargeNumbers(now) or now)
	end)
	if not ok then parts.value:SetText("") end
end

local function plateLevel(frame)
	local parts = frame.stoaParts
	if not (parts and parts.badge:IsShown()) then return end
	local theirs = known(UnitEffectiveLevel(frame.unit))
	if not theirs then parts.badge.text:SetText("") return end
	parts.badge.text:SetText(theirs > 0 and theirs or "??")
end

local function plateName(frame)
	local parts = frame.stoaParts
	if not (parts and parts.name:IsShown()) then return end
	pcall(function() parts.name:SetText(UnitName(frame.unit)) end)
end

local slimCast

-- Shows the chosen style's parts and sizes the bar.
local function applyStyle(frame)
	if not frame.stoaDressed or not isPlate(frame) then return end
	local style = Plates:Style()
	local parts = frame.stoaParts or buildParts(frame)
	local bar = frame.healthBar
	if style.height and not (bar.IsProtected and bar:IsProtected()) then bar:SetHeight(style.height) end
	if style.flush then
		-- The game pins the bar to its container by two corners, so the
		-- bar's own height is ignored: the line is made by the container.
		local box = frame.HealthBarsContainer
		if type(box) == "table" and box.SetHeight and not (box.IsProtected and box:IsProtected()) then
			box:SetHeight(style.height)
		end
	end
	if style.freeName then
		-- Freed from the bar's width, so a long name is never cut short.
		local box = frame.HealthBarsContainer
		if type(box) == "table" and box.GetHeight and frame.name and frame.name.ClearAllPoints then
			frame.name:ClearAllPoints()
			frame.name:SetPoint("BOTTOM", box, "TOP", 0, 3)
			frame.name:SetJustifyH("CENTER")
		end
	end
	slimCast(frame.CastBarsContainer and frame.CastBarsContainer.castBar, style.lineCast and true or false)
	local pill = not style.box and not style.brass and not style.flush
	parts.well:SetVertexColor(0, 0, 0, style.flush and 0.8 or UI.SURFACES.well.black)
	-- The Matte line keeps a fine black rim, so it reads on bright ground
	-- and dark alike.
	if style.flush and not parts.rim then
		parts.rim = UI.pillFill(bar, 1)
		parts.rim:SetDrawLayer("BACKGROUND", -7)
		parts.rim:SetVertexColor(0, 0, 0, 0.95)
	end
	if parts.rim then parts.rim:SetShown(style.flush and true or false) end
	frame.stoaPillFill:SetShown(pill)
	frame.stoaPillEdge:SetShown(pill)
	parts.box:SetShown(style.box and true or false)
	parts.bevel:SetShown(style.bevel and true or false)
	if style.brass then parts.brass:Set(Stoa:Color("accent")) else parts.brass:Clear() end
	parts.badge:SetShown(style.badge and true or false)
	if style.badge then parts.badge.edge:Set(Stoa:Color("accent")) end
	parts.value:ClearAllPoints()
	if style.value == "RIGHT" then
		parts.value:SetPoint("RIGHT", bar, "RIGHT", -5, 0)
	else
		parts.value:SetPoint("CENTER", bar, "CENTER", 0, 0)
	end
	parts.value:SetShown(style.value and true or false)
	guarded(colourLevel, frame)
	parts.name:SetShown(style.nameInside and true or false)
	if frame.name then frame.name:SetAlpha(style.nameInside and 0 or 1) end
	-- The level sits on the badge in the brass style.
	local level = frame.PlayerLevelDiffFrame
	if level then level:SetAlpha(style.badge and 0 or 1) end
	healthValue(frame)
	plateLevel(frame)
	plateName(frame)
	targetEdge(frame)
end

-- Dressing -------------------------------------------------------------------

local function dressCast(cast)
	if not cast or cast.stoaDressed then return end
	cast.stoaDressed = true
	if cast.Background then cast.Background:SetAlpha(0) end
	if cast.Border then cast.Border:SetAlpha(0) end
	if cast.Icon then cast.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
	cast.stoaPill = UI.tint(UI.pillFill(cast, PAD, true), "panel", 0.85)
	local edge = UI.pillEdge(cast, PAD, true)
	edge:Set(0, 0, 0, 0.9)
	cast.stoaPillEdge = edge
end

-- The STOA and Matte styles' cast: a thin line under the health line with the spell's
-- icon and name below it, in place of a tall bright bar with the name
-- inside. The game lays the bar out again whenever plate options change
-- (and applyStyle follows it), so this only needs to set it, not undo it.
local CAST_LINE = 4
function slimCast(cast, slim)
	if not cast or not cast.stoaDressed then return end
	if cast.stoaPill then cast.stoaPill:SetShown(not slim) end
	if cast.stoaPillEdge then
		if slim then cast.stoaPillEdge:Clear() else cast.stoaPillEdge:Set(0, 0, 0, 0.9) end
	end
	if cast.stoaRim then cast.stoaRim:SetShown(slim) end
	-- The glows round the bar (an important cast, a cast at you) are drawn
	-- for a tall bar.
	for _, key in ipairs({ "ImportantCastIndicator", "CastTargetIndicator" }) do
		if cast[key] then cast[key]:SetAlpha(slim and 0 or 1) end
	end
	if not slim or (cast.IsProtected and cast:IsProtected()) then return end
	local box = cast:GetParent()
	if not box then return end
	if not cast.stoaRim then
		cast.stoaRim = UI.pillFill(cast, 1)
		cast.stoaRim:SetDrawLayer("BACKGROUND", -7)
		cast.stoaRim:SetVertexColor(0, 0, 0, 0.95)
	end
	cast:ClearAllPoints()
	cast:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
	cast:SetPoint("TOPRIGHT", box, "TOPRIGHT", 0, 0)
	cast:SetHeight(CAST_LINE)
	if cast.Spark then cast.Spark:SetHeight(CAST_LINE + 2) end
	if cast.Icon then
		cast.Icon:ClearAllPoints()
		cast.Icon:SetPoint("TOPLEFT", cast, "BOTTOMLEFT", 0, -3)
		cast.Icon:SetSize(11, 11)
	end
end

local function dress(frame)
	if frame.stoaDressed then return end
	frame.stoaDressed = true

	local bar = frame.healthBar
	if bar then
		-- The fill keeps the game's own bar art (rounded ends, a soft shade),
		-- which sits a little inside the track. The game puts that art back
		-- each time it lays a plate out, so a plain fill here would only last
		-- until then and leave plates looking two ways.
		if bar.bgTexture then bar.bgTexture:SetAlpha(0) end
		if bar.selectedBorder then bar.selectedBorder:SetAlpha(0) end
		-- A rounded dark track a little larger than the bar sits behind it.
		frame.stoaPillFill = UI.tint(UI.pillFill(bar, PAD, true), "panel", 0.85)
		local edge = UI.pillEdge(bar, PAD, true)
		edge:Set(0, 0, 0, 0.9)
		frame.stoaPillEdge = { SetShown = function(_, shown) if shown then edge:Set(0, 0, 0, 0.9) else edge:Clear() end end }
		frame.stoaTargetEdge = UI.pillEdge(bar, PAD + 1, true)
		if bar.SetIsTarget then hooksecurefunc(bar, "SetIsTarget", function() targetEdge(frame) end) end
	end
	dressCast(frame.CastBarsContainer and frame.CastBarsContainer.castBar)
	local level = frame.PlayerLevelDiffFrame
	if level then
		if level.playerLevelDiffIcon then level.playerLevelDiffIcon:SetAlpha(0) end
		if level.selectedBorder then level.selectedBorder:SetAlpha(0) end
		sans(level.playerLevelDiffText)
	end

	-- Only this plate's new parts: a full theme pass here would reach into
	-- every other plate, some of which the game may have locked away.
	UI.paintNew()
	-- Blizzard sets fonts again whenever plate options change.
	if frame.ApplyFrameOptions then
		hooksecurefunc(frame, "ApplyFrameOptions", function(own)
			refont(own)
			guarded(applyStyle, own)
		end)
	end
	if frame.UpdateAnchors then
		hooksecurefunc(frame, "UpdateAnchors", function(own) guarded(applyStyle, own) end)
	end
	refont(frame)
end

function Plates:Added(unit)
	local plate = C_NamePlate.GetNamePlateForUnit(unit)
	local frame = plate and plate.UnitFrame
	if not frame or (frame.IsForbidden and frame:IsForbidden()) then return end
	dress(frame)
	colourHealth(frame)
	colourName(frame)
	colourLevel(frame)
	if frame.healthBar then guarded(applyStyle, frame) end
	Stoa:Fire("STOA_PLATE_ADDED", unit, frame)
end

-- The health bar of a unit's plate, for marks other modules hang on it.
function Plates:HealthBar(unit)
	local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
	local frame = plate and plate.UnitFrame
	if not frame or (frame.IsForbidden and frame:IsForbidden()) or not frame.stoaDressed then return nil end
	return frame.healthBar
end

local function eachPlate(fn)
	for _, plate in ipairs(C_NamePlate.GetNamePlates and C_NamePlate.GetNamePlates() or {}) do
		local frame = plate.UnitFrame
		if frame and frame.stoaDressed then guarded(fn, frame) end
	end
end

-- Settings changes: restyle every plate on screen.
function Plates:Restyle()
	self:TargetScale()
	self:DamageText()
	eachPlate(applyStyle)
end

function Plates:TargetScale()
	local scale = self.db.targetScale or 100
	if scale ~= 100 then
		Stoa.GameSettings:Set("Plates", "nameplateSelectedScale", tostring(scale / 100))
	else
		Stoa.GameSettings:Restore("nameplateSelectedScale")
	end
end

function Plates:DamageText()
	local size = tonumber(self.db.damageText) or 100
	if size ~= 100 then
		Stoa.GameSettings:Set("Plates", "WorldTextScale", tostring(size / 100))
	else
		Stoa.GameSettings:Restore("WorldTextScale")
	end
end

function Plates:OnEnable()
	-- The Matte look takes its own line style the first time it meets the
	-- plates, unless another style was already chosen.
	if UI.matte() and not self.db.matteOffered then
		self.db.matteOffered = true
		if self.db.style == "stoa" then self.db.style = "matte" end
	end
	if not (C_NamePlate and C_NamePlate.GetNamePlateForUnit) then return end
	if CompactUnitFrame_UpdateHealth then
		hooksecurefunc("CompactUnitFrame_UpdateHealth", function(frame)
			if frame and frame.stoaParts then guarded(healthValue, frame) end
		end)
	end
	Stoa:On("PLAYER_TARGET_CHANGED", function() eachPlate(targetEdge) end)
	Stoa:AfterCombat(function() self:TargetScale(); self:DamageText() end)
	if CompactUnitFrame_UpdateHealthColor then
		hooksecurefunc("CompactUnitFrame_UpdateHealthColor", function(frame) guarded(colourHealth, frame) end)
	end
	if CompactUnitFrame_UpdateName then
		hooksecurefunc("CompactUnitFrame_UpdateName", function(frame)
			guarded(colourName, frame)
			if frame and frame.stoaParts then guarded(plateName, frame) end
		end)
	end
	if CompactUnitFrame_UpdatePlayerLevelDiff then
		hooksecurefunc("CompactUnitFrame_UpdatePlayerLevelDiff", function(frame)
			guarded(colourLevel, frame)
			if frame and frame.stoaParts then guarded(plateLevel, frame) end
		end)
	end
	local driver = _G.NamePlateDriverFrame
	if driver and driver.OnNamePlateAdded then
		hooksecurefunc(driver, "OnNamePlateAdded", function(_, unit) guarded(Plates.Added, Plates, unit) end)
	else
		Stoa:On("NAME_PLATE_UNIT_ADDED", function(unit) C_Timer.After(0, function() guarded(Plates.Added, Plates, unit) end) end)
	end
	Stoa:On("STOA_THEME_CHANGED", function()
		for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
			local frame = plate.UnitFrame
			if frame and frame.stoaDressed then
				guarded(colourHealth, frame)
				guarded(colourName, frame)
				guarded(applyStyle, frame)
			end
		end
	end)
	for _, plate in ipairs(C_NamePlate.GetNamePlates and C_NamePlate.GetNamePlates() or {}) do
		local unit = plate.UnitFrame and plate.UnitFrame.unit
		if unit then guarded(Plates.Added, Plates, unit) end
	end
end
