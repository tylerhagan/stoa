-- Stoa: the Halo, the combat state.
-- When combat starts the Grimoire console folds away and the Halo rises
-- around your character: health on the left arc, mana on the right, your
-- spec's signature in the slot at its foot, your target beside it and your
-- cast below. The top of the ring stays open so your name shows through. It fades out again once combat has been calm for a moment.
--
-- The Halo never takes the mouse, so it can't block clicks on the world.
local _, ns = ...
local Stoa = ns.Stoa
local UI = Stoa.UI

local Halo = Stoa:NewModule("Halo", {
	-- The target as a strip: no panel, a small portrait, words over the
	-- world, level with the Halo. Off brings back the solid plaque.
	targetStrip = false,
	-- Matte: the target as the full plaque with its portrait (the size of
	-- the leather one) instead of the smaller slab.
	targetFull = false,
	-- Leather: the small block in place of the plaque.
	targetCompact = false,
	hidePlayerFrame = true,
	hideTargetFrame = true,
	-- Who your target is targeting, as a small line at the plaque's right.
	targetOfTarget = true,
	-- Your focus as a small block under the target of target.
	focusFrame = true,
	-- Your own shield, draining as it soaks up damage, under the health
	-- number (and beside the console's medallion while it is open).
	shield = true,
	-- Your class's kept-up buff as a mark that empties (Mark.lua), under
	-- the power number and on the medallion.
	classMark = true,
	scale = 1,
	-- Quiet mana play: the five-second rule and regen ticks, the cost of
	-- the spell you are casting, and a druid's mana while shapeshifted.
	manaRule = true,
	castCost = true,
	formMana = true,
	-- Out of combat: health and mana stay as two faint arcs (for players
	-- with no console to read them from), and the target plaque rests faint.
	restArcs = false,
	restFade = false,
	-- The arcs' drawing: an ARC_STYLES key.
	arcStyle = "tube",
	-- How health and power are drawn round you in a fight: "arcs" (the two
	-- tall arcs) or "line" (two straight bars on one line under you, either
	-- side of the cooldown slot).
	shape = "arcs",
	-- Ground line: a bar and its number go away while full (or, for rage,
	-- empty) and come back the moment that changes.
	lineQuiet = false,
	-- Set once the one-time move from Line to Tube (2.0) has been looked at.
	arcTube = false,
})

-- The arc drawings (Tools/art/halo_arcs.py): `file` goes between HaloArc
-- and the side in the texture's name.
local ARC_STYLES = {
	line = { file = "" },
	blade = { file = "Blade" },
	visor = { file = "Visor" },
	gauge = { file = "Gauge" },
	tube = { file = "Tube" },
}

local function arcStyle()
	return ARC_STYLES[Halo.db and Halo.db.arcStyle] or ARC_STYLES.line
end

local function arcFile(side)
	return UI.MEDIA .. "Textures\\HaloArc" .. arcStyle().file .. side
end

local REST_ARCS = 0.4
local REST_FADE = 0.45

local SIZE = 300
local FADE_IN = 0.2
local FADE_OUT = 0.5
local SIGNATURE_SIZE = 36
local AURA_SIZE = 22
local AURA_COUNT = 8

-- Signature spells: the one cooldown each spec lives around. The first
-- spell the character knows is shown; only spells with a cooldown are
-- listed, so the slot stays empty until there's a timer worth watching.
local SIGNATURES = {
	PRIEST = {
		RANGED = { 8092 },              -- Mind Blast
		HEALER = { 1240721, 17 },       -- Penance, Power Word: Shield
	},
	PALADIN = {
		MELEE = { 679, 20271 },         -- Holy Strike, Judgement
		TANK = { 1311015, 679, 20271 }, -- Templar's Bulwark, Holy Strike, Judgement
		HEALER = { 20473, 20216, 633 }, -- Holy Shock, Divine Favor, Lay on Hands
	},
	DRUID = {
		TANK = { 417141, 5229 },        -- Berserk, Enrage
		MELEE = { 417141, 5217 },       -- Berserk, Tiger's Fury
		RANGED = { 29166 },             -- Innervate
		HEALER = { 18562, 17116 },      -- Swiftmend, Nature's Swiftness
	},
	-- Mage picks by talent tree (Mage.lua); these are for before it can.
	MAGE = {
		RANGED = { 12042, 11129, 11426, 2136 }, -- Arcane Power, Combustion, Ice Barrier, Fire Blast
	},
	-- Classes without a signature of their own: one cooldown each.
	WARRIOR = {
		MELEE = { 12294, 23881, 1680 }, -- Mortal Strike, Bloodthirst, Whirlwind
		TANK = { 23922, 6572, 2565 },   -- Shield Slam, Revenge, Shield Block
	},
	ROGUE = {
		MELEE = { 13750, 13877, 14177, 5277 }, -- Adrenaline Rush, Blade Flurry, Cold Blood, Evasion
	},
	HUNTER = {
		RANGED = { 19434, 3044 },       -- Aimed Shot, Arcane Shot
		MELEE = { 2973, 3044 },         -- Raptor Strike, Arcane Shot
	},
	WARLOCK = {
		RANGED = { 17962, 17877, 6789 }, -- Conflagrate, Shadowburn, Death Coil
	},
	SHAMAN = {
		RANGED = { 16166, 8042 },       -- Elemental Mastery, Earth Shock
		MELEE = { 17364, 8042 },        -- Stormstrike, Earth Shock
		HEALER = { 16188, 16190 },      -- Nature's Swiftness, Mana Tide Totem
		TANK = { 8042 },                -- Earth Shock
	},
}

-- Self-buffs each class keeps up, by role. A reminder shows as a word
-- when the buff is missing (and the spell is known); seals only matter in
-- a fight, since they don't last between pulls. Matched by name, with
-- spell IDs only to check the spell is learned.
local REMINDERS = {
	PALADIN = {
		{ word = "NO AURA", suffix = " Aura", spell = 465 },             -- Devotion Aura
		{ word = "NO SEAL", prefix = "Seal of ", combat = true, show = true, mark = true },
		{ word = "NO FURY", name = "Righteous Fury", spell = 25780, roles = { TANK = true } },
	},
	PRIEST = {
		{ word = "NO INNER FIRE", name = "Inner Fire", spell = 588, mark = true },
		{ word = "NO SHADOWFORM", name = "Shadowform", spell = 15473, roles = { RANGED = true } },
	},
	DRUID = {
		{ word = "NO MARK", name = "Mark of the Wild", spell = 1126 },
	},
	MAGE = {
		{ word = "NO ARMOR", suffix = " Armor", spell = 168 },           -- Frost, Ice, Mage or Molten Armor
		{ word = "NO INTELLECT", name = "Arcane Intellect", spell = 1459 },
	},
}

-- Channels whose ticks are worth seeing, by spell name: Mind Flay does
-- most of its damage on the last of three, so it shouldn't be clipped.
local CHANNEL_TICKS = {}
local function addTicks(spellID, count)
	local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
	if name then CHANNEL_TICKS[name] = count end
end

local function knows(spellID)
	if IsPlayerSpell and IsPlayerSpell(spellID) then return true end
	return IsSpellKnown and IsSpellKnown(spellID) or false
end

-- Build ---------------------------------------------------------------------

local function arc(parent, side, token)
	local file = arcFile(side)
	local sb = CreateFrame("StatusBar", nil, parent)
	sb:SetSize(SIZE / 2, SIZE)
	sb:SetOrientation("VERTICAL")
	sb:SetStatusBarTexture(file)
	UI.paint(sb, token)
	local track = sb:CreateTexture(nil, "BACKGROUND")
	track:SetAllPoints()
	track:SetTexture(file)
	-- A dark track, so the arc reads over snow and bright sky as well as
	-- over dark ground.
	UI.tint(track, "panel", 0.55)
	sb:SetMinMaxValues(0, 1)
	sb:SetValue(1)
	return sb
end

-- The ground line: two straight bars on the Halo's bottom line, health
-- left of the cooldown slot and power right of it. Health empties toward
-- the slot's side last, so both bars are fullest where they meet.
-- Two shapes share this geometry. "line": the bars are the frame, numbers
-- at their outer ends. "numbers": the numbers are the frame, large over a
-- hairline bar each, and the coins move past the power bar's outer end
-- (top is the room the shape takes above its bars; below says the coins
-- can't sit over the bar).
local LINES = {
	line = { width = 120, height = 8, gap = 28, y = 8, top = 4 },
	numbers = { width = 84, height = 4, gap = 28, y = 8, top = 34, below = true, numbers = true },
}
Halo.LINE = {}
for key, value in pairs(LINES.line) do Halo.LINE[key] = value end
local LINE = Halo.LINE

function Halo:Line()
	return LINES[self.db.shape] ~= nil
end

-- Called before anything is built, so every piece reads the chosen shape.
function Halo:PickLine()
	local spec = LINES[self.db.shape]
	if not spec then return end
	for key in pairs(LINE) do LINE[key] = nil end
	for key, value in pairs(spec) do LINE[key] = value end
end

local LINE_ALPHA = 0.82

-- The side rail: both bars as short uprights together on your left (the
-- target docks on the right), with the numbers and coins beyond them. x
-- and bottom are from the Halo's centre; the health rail is the nearer.
Halo.RAIL = { x = 74, bottom = -52, width = 6, height = 48, gap = 6 }
local RAIL = Halo.RAIL

function Halo:Rail()
	return self.db.shape == "rail"
end

local RAIL_ALPHA = 0.8
local function railBar(parent, token, index)
	local sb = CreateFrame("StatusBar", nil, parent)
	sb:SetSize(RAIL.width, RAIL.height)
	sb:SetOrientation("VERTICAL")
	sb:SetStatusBarTexture(UI.WHITE)
	UI.barShade(sb)
	UI.paint(sb, token)
	-- Uprights stand against whatever is behind you (green on jungle,
	-- blue on sky), so each gets a dark groove with rounded ends.
	local track = UI.pillFill(sb, 2)
	track:SetVertexColor(0.03, 0.04, 0.05)
	track:SetAlpha(0.6)
	sb:SetAlpha(RAIL_ALPHA)
	sb.stoaAlpha = RAIL_ALPHA
	sb:SetMinMaxValues(0, 1)
	sb:SetValue(1)
	sb:SetPoint("BOTTOMRIGHT", parent, "CENTER", -(RAIL.x + (index - 1) * (RAIL.width + RAIL.gap)), RAIL.bottom)
	return sb
end

-- The ground line swells toward the signature and ends in a bite that
-- follows it at the gap the flat ends kept (LineFlareLeft/Right.tga,
-- Tools/art/line_flare.py: a 128x16 space flush with the bar's outer
-- end). The bar reaches FLARE.reach closer than LINE.gap and stands
-- FLARE.tall, so the mask has the room; everything placed from LINE's own
-- numbers stays where it was. A hairline is too thin to flare.
local FLARE = { tall = 12, reach = 6, art = { 128, 16 }, seat = 128, file = "LineFlare" }
local function flared()
	return LINE.height >= 6
end
Halo.LineFlared = flared
-- Numbers first's hairlines taper the same way, slimmer: 4 tall for most
-- of the run, swelling to 8 into the same bite (LineTaperLeft/Right.tga,
-- the same script).
local TAPER = { tall = 8, reach = 6, art = { 128, 16 }, file = "LineTaper" }
-- The same in every style, so the shape you pick looks the same in each.
local function shaped()
	if LINE.numbers then return TAPER end
	return flared() and FLARE or nil
end

local function lineBar(parent, token, reverse)
	local sb = CreateFrame("StatusBar", nil, parent)
	local flare = shaped()
	local reach = flare and flare.reach or 0
	sb:SetSize(LINE.width + reach, flare and flare.tall or LINE.height)
	sb:SetStatusBarTexture(UI.WHITE)
	UI.barShade(sb)
	UI.paint(sb, token)
	if reverse and sb.SetReverseFill then sb:SetReverseFill(true) end
	-- A dark groove a pixel proud of the bar, so it reads over snow and
	-- bright sky as well as over dark ground.
	local track = sb:CreateTexture(nil, "BACKGROUND")
	track:SetPoint("TOPLEFT", -1, 1)
	track:SetPoint("BOTTOMRIGHT", 1, -1)
	-- Flared, the groove is the bar's outline: darker, so the whole shape
	-- holds when the bar is part empty.
	track:SetColorTexture(0.04, 0.05, 0.06, flare and 0.85 or 0.6)
	if flare then
		local outer = reverse and "LEFT" or "RIGHT"
		local artW, artH = flare.art[1], flare.art[2]
		for _, piece in ipairs({ { sb:GetStatusBarTexture(), 0 }, { track, 1 } }) do
			local tex, proud = piece[1], piece[2]
			local mask = sb:CreateMaskTexture()
			-- A mask doesn't flip by its texture coordinates, so each side
			-- has its own art.
			mask:SetTexture(UI.MEDIA .. "Textures\\" .. flare.file .. (reverse and "Left" or "Right"), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			mask:SetSize(artW + 2 * proud, artH + 2 * proud)
			mask:SetPoint(outer, sb, outer, reverse and -proud or proud, 0)
			tex:AddMaskTexture(mask)
			if proud == 0 then sb.stoaFillMask = mask end
		end
	end
	-- A little of the world shows through, like the console's own bars.
	sb:SetAlpha(LINE_ALPHA)
	sb:SetMinMaxValues(0, 1)
	sb:SetValue(1)
	if reverse then
		sb:SetPoint("RIGHT", parent, "BOTTOM", -(LINE.gap - reach), LINE.y)
	else
		sb:SetPoint("LEFT", parent, "BOTTOM", LINE.gap - reach, LINE.y)
	end
	return sb
end

-- Hide while full: a bar that is full (rage: empty) says nothing, so it and
-- its number go clear. A hidden value counts as not full.
local function quiet(self, bar, text, current, max, emptyIsRest)
	if not ((self:Line() or self:Rail()) and self.db.lineQuiet) then return end
	local known = not Stoa:IsSecret(current) and not Stoa:IsSecret(max) and type(current) == "number" and type(max) == "number" and max > 0
	local resting = known and ((emptyIsRest and current <= 0) or (not emptyIsRest and current >= max))
	local alpha = resting and 0 or 1
	if bar.stoaQuiet == alpha then return end
	bar.stoaQuiet = alpha
	UI.fade(bar, alpha * (bar.stoaAlpha or LINE_ALPHA), 0.15)
	text:SetAlpha(alpha)
end

function Halo:Build()
	local frame = CreateFrame("Frame", "StoaHalo", UIParent)
	frame:SetSize(SIZE, SIZE)
	frame:SetPoint("CENTER", UIParent, "CENTER", 0, -40)
	frame:SetScale(self.db.scale)
	frame:SetFrameStrata("LOW")
	frame:EnableMouse(false)
	frame:SetAlpha(0)
	self.frame = frame

	self:PickLine()
	local line = self:Line()
	local rail = self:Rail()
	local health, mana
	if rail then
		health = railBar(frame, "health", 1)
		mana = railBar(frame, "mana", 2)
	elseif line then
		health = lineBar(frame, "health", true)
		mana = lineBar(frame, "mana")
	else
		health = arc(frame, "Left", "health")
		health:SetPoint("LEFT")
		mana = arc(frame, "Right", "mana")
		mana:SetPoint("RIGHT")
	end
	self.health, self.mana = health, mana

	local numberSize = line and LINE.numbers and Stoa.typeSize.display or Stoa.typeSize.title
	-- Beside the tapered bars the numbers step down, so neither outweighs the other.
	if line and not LINE.numbers and flared() then numberSize = Stoa.typeSize.page end
	local healthText = UI.text(frame, "serif", numberSize, "text", "RIGHT")
	local manaText = UI.text(frame, "serif", numberSize, "mana", "LEFT")
	if rail then
		-- Beside the rails, at their foot: health over power.
		manaText:SetJustifyH("RIGHT")
		manaText:SetPoint("BOTTOMRIGHT", mana, "BOTTOMLEFT", -8, -2)
		healthText:SetPoint("BOTTOMRIGHT", manaText, "TOPRIGHT", 0, 4)
	elseif line and LINE.numbers then
		-- The numbers are the frame: large, each over its hairline.
		-- Tapered, the bar is taller than the hairline at its outer end, where
		-- the numbers stand: they keep their gap to the hairline.
		local sink = shaped() and (TAPER.tall - LINE.height) / 2 or 0
		healthText:SetPoint("BOTTOMRIGHT", health, "TOPRIGHT", 0, 3 - sink)
		manaText:SetPoint("BOTTOMLEFT", mana, "TOPLEFT", 0, 3 - sink)
	elseif line then
		-- The numbers stand at the bars' outer ends.
		healthText:SetPoint("RIGHT", health, "LEFT", -10, 0)
		manaText:SetPoint("LEFT", mana, "RIGHT", 10, 0)
	else
		healthText:SetPoint("BOTTOMRIGHT", frame, "BOTTOM", -SIZE * 0.3, 6)
		manaText:SetPoint("BOTTOMLEFT", frame, "BOTTOM", SIZE * 0.3, 6)
	end
	-- The numbers are what you read mid-fight, so they get a fine outline.
	Stoa:SetFont(healthText, "serif", numberSize, "OUTLINE")
	Stoa:SetFont(manaText, "serif", numberSize, "OUTLINE")
	self.healthText, self.manaText = healthText, manaText
	self:BuildManaPlay(frame, mana, manaText)

	-- Your shield under the health number, as the druid's form mana sits
	-- under the power number.
	if self.db.shield then
		local shield = UI.shieldGauge(frame, 22)
		if rail then
			-- The power number sits under the health number here, so the
			-- shield goes under both, flush with their right edge, and the
			-- class mark stands beside it.
			shield:SetPoint("TOPRIGHT", manaText, "BOTTOMRIGHT", 1, -3)
		else
			shield:SetPoint("TOPRIGHT", healthText, "BOTTOMRIGHT", 1, -3)
		end
		self.shield = shield
	end
	-- And your class mark under the power number, mirroring it.
	if self.db.classMark and Stoa.Mark then
		local mark = Stoa.Mark.attach(frame, 22)
		if mark and rail and self.shield then
			mark:SetPoint("RIGHT", self.shield, "LEFT", -4, 0)
		elseif mark and rail then
			mark:SetPoint("TOPRIGHT", manaText, "BOTTOMRIGHT", 1, -3)
		elseif mark then
			mark:SetPoint("TOPLEFT", manaText, "BOTTOMLEFT", -1, -3)
		end
		self.classMark = mark
	end

	self:BuildSignature(frame)
	self:BuildTarget(frame)
	self:BuildCast(frame)

	UI.applyTheme()
	-- Out of a fight the Halo is hidden, so its box says so: otherwise it
	-- looks as if moving it made it vanish.
	Stoa:RegisterMover("halo", frame, "Halo", { note = "shows in a fight" })

	-- Everything here floats over the world, so its words are made legible
	-- over snow and bright sky.
	local function shade(region)
		for _, child in ipairs({ region:GetRegions() }) do
			if child.IsObjectType and child:IsObjectType("FontString") and not child.stoaPlain then UI.legible(child) end
		end
	end
	for _, region in ipairs({ frame, self.target, self.cast }) do shade(region) end
end

-- Mana play on the right arc (shared with the console, see Power.dress).
-- The arc is a half circle that fills upwards, so a fraction along it maps
-- to a height, and the dot sits on the circle at that height. A druid's
-- hidden mana gets a slim bar and number under the power number.
local ARC_RADIUS = SIZE / 2 - 8

function Halo:BuildManaPlay(frame, arcBar, manaText)
	local form = UI.bar(frame, 70, 2, "mana")
	form:SetPoint("TOPLEFT", manaText, "BOTTOMLEFT", 0, -4)
	local number = UI.caption(frame, "")
	number:SetPoint("TOPLEFT", form, "BOTTOMLEFT", 0, -3)
	form:Hide()
	local db = self.db
	if self:Rail() then
		-- On the upright bar: a fraction along it is a height from its foot.
		self.manaPlay = Stoa.Power.dress(arcBar, {
			enabled = function(key) return db[key] end,
			place = function(tex, f)
				tex:ClearAllPoints()
				tex:SetPoint("CENTER", arcBar, "BOTTOM", 0, f * RAIL.height)
			end,
			shade = function(tex, from, to)
				tex:ClearAllPoints()
				tex:SetPoint("BOTTOMLEFT", arcBar, "BOTTOMLEFT", 0, from * RAIL.height)
				tex:SetPoint("TOPRIGHT", arcBar, "BOTTOMRIGHT", 0, to * RAIL.height)
			end,
			form = {
				bar = form,
				show = function(_, raw) number:SetText(raw) number:Show() end,
				hide = function() number:Hide() end,
			},
		})
		return
	end
	if self:Line() then
		-- On the straight bar: a fraction along it is a distance from its left.
		self.manaPlay = Stoa.Power.dress(arcBar, {
			enabled = function(key) return db[key] end,
			place = function(tex, f)
				tex:ClearAllPoints()
				tex:SetPoint("CENTER", arcBar, "LEFT", f * arcBar:GetWidth(), 0)
			end,
			shade = function(tex, from, to)
				tex:ClearAllPoints()
				tex:SetPoint("TOPLEFT", arcBar, "TOPLEFT", from * arcBar:GetWidth(), 0)
				tex:SetPoint("BOTTOMRIGHT", arcBar, "BOTTOMLEFT", to * arcBar:GetWidth(), 0)
			end,
			form = {
				bar = form,
				show = function(_, raw) number:SetText(raw) number:Show() end,
				hide = function() number:Hide() end,
			},
		})
		return
	end
	self.manaPlay = Stoa.Power.dress(arcBar, {
		texture = arcFile("Right"),
		enabled = function(key) return db[key] end,
		place = function(tex, f)
			local y = f * SIZE - SIZE / 2
			local tall = y / (arcStyle().ry or 1)
			local x = math.sqrt(math.max(ARC_RADIUS * ARC_RADIUS - tall * tall, 0))
			tex:ClearAllPoints()
			tex:SetPoint("CENTER", arcBar, "LEFT", x, y)
		end,
		shade = function(tex, from, to)
			tex:ClearAllPoints()
			tex:SetPoint("BOTTOMLEFT", arcBar, "BOTTOMLEFT", 0, from * SIZE)
			tex:SetPoint("TOPRIGHT", arcBar, "BOTTOMRIGHT", 0, to * SIZE)
			-- Crop the arc's art to the same band so the shade keeps its curve.
			tex:SetTexCoord(0, 1, 1 - to, 1 - from)
		end,
		form = {
			bar = form,
			show = function(_, raw) number:SetText(raw) number:Show() end,
			hide = function() number:Hide() end,
		},
	})
end

function Halo:BuildSignature(frame)
	local slot = CreateFrame("Frame", nil, frame)
	slot:SetSize(SIGNATURE_SIZE + 8, SIGNATURE_SIZE + 8)
	slot:SetPoint("CENTER", frame, "BOTTOM", 0, 8)
	self.signature = slot

	-- The ground line (and Numbers first) runs in under a dark seat in the
	-- groove's tone, which makes the bars and the signature one object.
	-- Every style; only Slate's bars flare into it.
	if self:Line() then
		-- On the Halo itself, so it lies behind the bars: a disc and two
		-- fading bands (LineSeat.tga), and the bars start at the disc's edge.
		local seat = frame:CreateTexture(nil, "BACKGROUND")
		seat:SetTexture(UI.MEDIA .. "Textures\\LineSeat")
		seat:SetVertexColor(0.04, 0.05, 0.06)
		seat:SetSize(FLARE.seat, FLARE.seat)
		seat:SetPoint("CENTER", slot, "CENTER")
		slot.seat = seat
	end
	local ring = UI.circle(slot, "BORDER", 0, SIGNATURE_SIZE + 4, "accent")
	ring:SetPoint("CENTER")
	local gap = UI.circle(slot, "BORDER", 1, SIGNATURE_SIZE + 2, "panel")
	gap:SetPoint("CENTER")
	-- Spell icons carry a square frame of their own. Cropping into the art
	-- before the circle mask fills the circle edge to edge, like CSS
	-- object-fit: cover.
	local icon = UI.circle(slot, "ARTWORK", 0, SIGNATURE_SIZE)
	icon:SetPoint("CENTER")
	icon:SetTexCoord(0.1, 0.9, 0.1, 0.9)
	slot.icon = icon
	-- Painted: a leather and brass ring instead of the accent line.
	if UI.ornate() then
		ring:Hide()
		gap:Hide()
		local _, brass = UI.coinFrame(slot, SIGNATURE_SIZE)
		UI.tint(brass, "accent")
	end

	local cooldown = CreateFrame("Cooldown", nil, slot, "CooldownFrameTemplate")
	cooldown:SetAllPoints(icon)
	cooldown:SetSwipeTexture(UI.CIRCLE_MASK)
	cooldown:SetDrawEdge(false)
	cooldown:SetDrawBling(false)
	if cooldown.SetUseCircularEdge then cooldown:SetUseCircularEdge(true) end
	cooldown:SetHideCountdownNumbers(false)
	slot.cooldown = cooldown
	slot:Hide()
end

-- The target sits at the Halo's upper right, opposite the tank watch, on a
-- plaque with a round portrait medallion breaking its right edge (the level
-- on a badge at its foot): kind, name, a rounded health bar carrying the
-- percent and the health, a fine power line, the hostile and threat words,
-- its cast and a row of auras. Elite and rare targets get a gold or a
-- silver edge and the word. Like the cast bar it is parented to UIParent,
-- so it stays with you out of combat as well. It's a secure unit button, so
-- right click opens the unit menu (focus, invite, inspect, trade) like
-- Blizzard's target frame.
local TARGET_WIDTH = 294
local TARGET_HEIGHT = 100
local TARGET_PAD = 14
-- Room on the right for the part of the medallion inside the plaque.
local TARGET_COIN_SPACE = UI.PLAQUE_MEDALLION_SPACE
-- The health bar: its size matches the pill drawn in TargetBar.tga
-- (Tools/art/plaque_dock.py), which masks it to round ends.
local TARGET_BAR_W = TARGET_WIDTH - TARGET_PAD - TARGET_COIN_SPACE
local TARGET_BAR_H = 14
local TARGET_CAST_H = 14
local TARGET_MARK = 16
-- Matte: at the Halo the plaque is a slab, the same moulded block as the
-- docked one: no portrait, the level, name and cue on one line over the
-- bar, and the threat and KICK words on a line just under the block.
-- The health is a slim line with its percent and amount at its right end,
-- so the name has the whole line above; the hostile word steps out (the
-- red line says it).
local SLAB_WIDTH, SLAB_HEIGHT, SLAB_PAD = 244, 50, 11
local SLAB_BAR_W = SLAB_WIDTH - SLAB_PAD * 2
local SLAB_BAR_H = 8
local SLAB_NAME_W = SLAB_BAR_W - 30
-- The most the type words take on the block's top line, so the name
-- beside them always shows.
local SLAB_CUE_MOST = 96
-- Room at the bar's right end for the numbers.
local SLAB_NUM_W = 84
local FULL_MATTE_BAR_H = 10
-- Under the block: the aura icons, close to it, then the cast. The words
-- (threat, KICK, a friend's tags) stand on top of the block instead, so
-- nothing under it leaves a gap when there are no auras.
local SLAB_AURA_Y = 6
local SLAB_CAST_Y = SLAB_AURA_Y + 22 + 6
local SLAB_OVER = 5
-- Matte, docked: the block on the console is the slab's twin: the same
-- line of level, name and creature type over the same slim health line,
-- set in the taller block the dial's tab gives it.
local DOCK_SLIM_NAME_Y, DOCK_SLIM_BAR_Y = -14, -34
-- Its rows run a little longer than the old docked bar, so long names fit.
local DOCK_SLIM_BAR_W = 256
-- Rank on the slab: a coloured word standing on the block's top left
-- (gold ELITE or BOSS, silver RARE). KICK steps in beside it.
local SLAB_GOLD = { 0.87, 0.70, 0.36 }
local function slabWord(word, color)
	return ("|cff%02x%02x%02x%s|r"):format(
		math.floor(color[1] * 255), math.floor(color[2] * 255), math.floor(color[3] * 255), word)
end

-- Out of combat, on the full console with its art, the plaque docks on the
-- gold rim on the mana side, beside the bars you read there: as tall as the
-- medallion, its left end fitted round it, no portrait (the level joins the
-- caption), its right end sweeping down to the rim (UI.plaque's
-- SetDocked). The target of target stands behind that sweep as a lower
-- slab of its own. In a fight it moves to the Halo's upper right as the
-- full plaque. A spot set with the movers wins.
local TARGET_DOCK_Y = -1
-- Where the words start, from the plaque's left end, clear of the medallion.
local TARGET_DOCK_TEXT = 60
-- Without the console's art there's no medallion to fit round: the plaque
-- rests a little above the console instead.
local TARGET_REST_Y = 14
-- Slate, resting: a twin of your card. The name over the race and class
-- on the left, the health bar (its power line under it) on the right with
-- the numbers below.
local TWIN_W, TWIN_NAME_W, TWIN_GAP = 340, 124, 12
-- Its target's target is a line inside it, under the bar, left of the numbers.
local TWIN_TOT_W, TWIN_TOT_H = 104, 14
local TWIN_BAR_Y, TWIN_NUM_Y = -13, -37
local SLATE_REST_GAP = 10   -- Slate: from your card to the target
local TWIN_W_LEAST, TWIN_W_MOST = 260, 440

-- The aura row hangs under the plaque at the Halo, and sits on top of it
-- while it rests on the console, where under it would run over the gold
-- edge. Out of combat only: the plaque is secure.
function Halo:PlaceTargetAuras()
	local icons = self.target and self.target.auras
	if not (icons and icons[1]) or InCombatLockdown() then return end
	icons[1]:ClearAllPoints()
	-- The cast sits next to the plaque and the auras past it, so a cast
	-- starting never moves them.
	local cast = self.target.castBar
	cast:ClearAllPoints()
	local step = TARGET_CAST_H + 6
	if self.targetResting then
		local left = self.targetTextLeft or TARGET_PAD
		cast:SetPoint("BOTTOMLEFT", self.target, "TOPLEFT", left, 6)
		icons[1]:SetPoint("BOTTOMLEFT", self.target, "TOPLEFT", left, 6 + step)
	elseif self.db.targetStrip then
		-- Without the panel they follow the bar, leaving one line for the
		-- threat and KICK words between them.
		cast:SetPoint("TOPLEFT", self.target.hp, "BOTTOMLEFT", 0, -26)
		icons[1]:SetPoint("TOPLEFT", self.target.hp, "BOTTOMLEFT", 0, -26 - step)
	elseif self.targetSlab then
		-- Under the line of words that hangs below the slab.
		cast:SetPoint("TOPLEFT", self.target, "BOTTOMLEFT", SLAB_PAD, -SLAB_CAST_Y)
		icons[1]:SetPoint("TOPLEFT", self.target, "BOTTOMLEFT", SLAB_PAD, -SLAB_AURA_Y)
	else
		cast:SetPoint("TOPLEFT", self.target, "BOTTOMLEFT", TARGET_PAD, -6)
		icons[1]:SetPoint("TOPLEFT", self.target, "BOTTOMLEFT", TARGET_PAD, -6 - step)
	end
	icons.placed = true
end

-- The twin runs from your card to the right end of the bars' card under
-- it, so the two cards' ends line up.
function Halo:TwinWidth()
	local console = Stoa.modules.Grimoire
	local right, you = console and console.barsCardRight, console and console.YOU_CARD
	if not (right and you) then return TWIN_W end
	return math.floor(math.max(TWIN_W_LEAST, math.min(TWIN_W_MOST, right - you.width / 2 - SLATE_REST_GAP)) + 0.5)
end

function Halo:PlaceTarget()
	local target, frame = self.target, self.frame
	if not target or InCombatLockdown() then return end
	if Stoa:HasSavedPosition("target") then
		-- Moved by hand it never docks, but Matte still makes it the slab.
		self.targetSlab = self:SlabWanted()
		if self.targetSlab and target.hp then
			target.plaque:SetPlain(true)
			self:LayoutTarget(nil)
			self:PlaceTargetAuras()
			self:PlaceTargetOfTarget(nil)
		end
		return
	end
	local console = Stoa.modules.Grimoire
	local edge = console and console.enabled and console.frame
	self.targetTwin = false
	target:ClearAllPoints()
	-- In a group the cards sit under the Halo, over the resting spot, so
	-- the plaque keeps its Halo spot there in and out of combat.
	-- The slim console keeps that spot for the action bars.
	-- Riding, the console folds to its travel line: no rim to sit on.
	if edge and not console.db.slim and not console.riding and Stoa:GetState() == Stoa.STATE_WORLD and not IsInGroup() then
		-- Pinned to the screen where the open console's top edge sits, never
		-- to the console itself: it folds in a fight, and a secure frame
		-- anchored to it would make that fold a blocked action.
		self.targetResting = true
		-- Matte: a block that comes out of the console's dial.
		local matte = console.Matte and console:Matte() or false
		self.targetDocks = matte or console.Art and console:Art() or false
		if self.targetDocks then
			target:SetPoint("BOTTOMLEFT", UIParent, "BOTTOM", matte and console.MATTE_DOCK_X or UI.PLAQUE_SOCKET_X, console:OpenHeight() + TARGET_DOCK_Y)
			self.targetTextLeft = matte and console.MATTE_DOCK_TEXT or TARGET_DOCK_TEXT
		elseif console.youCard and console.YOU_CARD then
			-- Slate: a twin of your card, on its line, right beside it (the
			-- form chips stand on the card's other side).
			local you = console.YOU_CARD
			target:SetPoint("BOTTOMLEFT", UIParent, "BOTTOM", you.width / 2 + SLATE_REST_GAP, console:OpenHeight() + you.y - you.height / 2)
			self.targetTextLeft = nil
			self.targetTwin = self:SlabWanted()
		else
			local gap = 150 * (console.ART_SCALE or 0.556) + 22
			target:SetPoint("BOTTOMLEFT", UIParent, "BOTTOM", gap, console:OpenHeight() + TARGET_REST_Y)
			self.targetTextLeft = nil
		end
	elseif self.db.targetStrip then
		-- Level with the Halo, mirroring the party strips on its left.
		target:SetPoint("LEFT", frame, "RIGHT", 52 - TARGET_PAD, -6)
		self.targetResting = false
	else
		target:SetPoint("BOTTOMLEFT", frame, "RIGHT", 52, 36)
		self.targetResting = false
	end
	-- Docked, the corner starts rounding just past the health bar: there's
	-- no portrait to leave room for.
	local docks = self.targetResting and self.targetDocks
	local barEnd = (self.targetTextLeft or TARGET_PAD) + (docks and self:DockSlim() and DOCK_SLIM_BAR_W or TARGET_BAR_W)
	local curve = barEnd + 14
	if self.targetResting and self.targetDocks then curve = barEnd + 14 - UI.PLAQUE_JOIN_FLAT end
	target.plaque:SetDocked(self.targetResting and self.targetDocks, curve)
	self.targetSlab = not target.plaque.docked and self:SlabWanted()
	target.plaque:SetPlain(self.targetSlab)
	-- Matte: the docked block starts behind the dial, so clicks there stay
	-- the dial's.
	local behind = target.plaque.docked and UI.matte() and console.MATTE_DOCK_TEXT - TARGET_PAD or 0
	target:SetHitRectInsets(behind, 0, 0, 0)
	self:LayoutTarget(target.plaque.docked and curve or nil)
	self:PlaceTargetOfTarget(target.plaque.docked and curve or nil)
	target:SetAlpha(self:TargetAlpha())
	self:PlaceTargetAuras()
	-- The level moves between the caption and the medallion's badge.
	if target.caption then self:UpdateTarget() end
end

-- Lays the plaque's words and bar out: docked (the full plaque's rows
-- between the medallion and the rounded corner, `curve` being where the
-- corner's art starts) or the full plaque. Out of combat only.
function Halo:LayoutTarget(curve)
	local target = self.target
	if not (target and target.hp) then return end
	local docked = curve ~= nil
	local slab = not docked and self.targetSlab or false
	local twin = slab and self.targetTwin and self:TwinWidth() or false
	local twinW = twin or TWIN_W
	if docked == target.laidDocked and slab == target.laidSlab and twin == target.laidTwin and (not docked or curve == target.laidCurve) then return end
	target.laidDocked, target.laidCurve, target.laidSlab, target.laidTwin = docked, curve, slab, twin
	for _, part in ipairs({ target.caption, target.cue, target.name, target.hp }) do part:ClearAllPoints() end
	target.cue:SetJustifyH(twin and "LEFT" or "RIGHT")
	target.cue:SetWidth(twin and TWIN_NAME_W or 0)
	target.cue:SetWordWrap(false)
	-- Slim: the slab's rows, at the Halo or docked in Matte.
	local slim = slab or docked and self:DockSlim() or false
	local left = docked and self.targetTextLeft or SLAB_PAD
	local twinBar = twinW - SLAB_PAD * 2 - TWIN_NAME_W - TWIN_GAP
	local barW = twin and twinW - SLAB_PAD * 2 or slab and SLAB_BAR_W or slim and DOCK_SLIM_BAR_W or TARGET_BAR_W
	target.nameWidth = twin and TWIN_NAME_W - 22 or slab and SLAB_NAME_W or TARGET_BAR_W
	-- Matte's full plaque: a slimmer square bar with its numbers beside it.
	local beside = not slim and target.hp.square or false
	local short = slim or beside
	target.hp:SetSize(twin and twinBar or short and barW - SLAB_NUM_W or barW, slim and SLAB_BAR_H or beside and FULL_MATTE_BAR_H or TARGET_BAR_H)
	if target.hp.rim then target.hp.rim:SetShown(not slim) end
	-- Leather's rounded bar: its ends keep their shape at either size.
	if target.hp.fitMask then target.hp:fitMask() end
	-- On the slab the power line runs the health line's full length.
	target.power:SetWidth(twin and twinBar or short and barW - SLAB_NUM_W or barW - 16)
	target.power:ClearAllPoints()
	target.power:SetPoint("TOP", target.hp, "BOTTOM", 0, slim and -3 or -4)
	-- The numbers: inside the bar, or beside the name over the slim one.
	local percent, amount = target.hp.percent, target.hp.amount
	percent:ClearAllPoints()
	amount:ClearAllPoints()
	if twin then
		percent:SetPoint("RIGHT", target, "TOPLEFT", left + barW, TWIN_NUM_Y)
		amount:SetPoint("RIGHT", percent, "LEFT", -6, 0)
	elseif slim then
		percent:SetPoint("RIGHT", target, "TOPLEFT", left + barW, (slab and -29 or DOCK_SLIM_BAR_Y) - 4)
		amount:SetPoint("RIGHT", percent, "LEFT", -6, 0)
	elseif beside then
		UI.numbersBeside(target.hp, SLAB_NUM_W)
	else
		percent:SetPoint("LEFT", 10, 0)
		amount:SetPoint("LEFT", percent, "RIGHT", 8, 0)
	end
	if target.threat and target.kick then
		target.threat:ClearAllPoints()
		target.kick:ClearAllPoints()
		if slim then
			target.threat:SetPoint("BOTTOMRIGHT", target, "TOPLEFT", left + barW, SLAB_OVER)
			target.rankWord:ClearAllPoints()
			target.rankWord:SetPoint("BOTTOMLEFT", target, "TOPLEFT", left, SLAB_OVER)
			target.kick:SetPoint("BOTTOMLEFT", target.rankWord, "BOTTOMRIGHT", 0, 0)
		else
			target.threat:SetPoint("TOPRIGHT", target.hp, "BOTTOMRIGHT", 0, -12)
			target.kick:SetPoint("TOPLEFT", target.hp, "BOTTOMLEFT", 0, -12)
		end
	end
	if target.pips and target.pips.pips[1] then
		local first = target.pips.pips[1]
		first:ClearAllPoints()
		if slim then
			first:SetPoint("BOTTOMLEFT", target, "TOPLEFT", left, SLAB_OVER)
		else
			first:SetPoint("TOPLEFT", target.hp, "BOTTOMLEFT", 0, -12)
		end
	end
	-- The raid mark sits on the block's top edge: its left corner, or
	-- docked (where that corner is behind the dial) over the bar's end.
	target.markCorner = slab and 2 or slim and left + barW or false
	if target.mark then self:PlaceTargetMark() end
	if twin then
		target:SetSize(twinW, SLAB_HEIGHT)
		target.caption:SetPoint("TOPLEFT", SLAB_PAD, -10)
		target.name:SetPoint("LEFT", target.caption, "RIGHT", 6, 0)
		target.cue:SetPoint("TOPLEFT", SLAB_PAD, -30)
		target.hp:SetPoint("TOPLEFT", SLAB_PAD + TWIN_NAME_W + TWIN_GAP, TWIN_BAR_Y)
	elseif slab then
		target:SetSize(SLAB_WIDTH, SLAB_HEIGHT)
		-- The level leads the line, the name beside it, the cue at the end.
		target.caption:SetPoint("TOPLEFT", SLAB_PAD, -10)
		target.cue:SetPoint("TOPRIGHT", -SLAB_PAD, -10)
		-- The name runs from the level to the creature type, however long
		-- either is.
		target.name:SetPoint("LEFT", target.caption, "RIGHT", 6, 0)
		target.name:SetPoint("RIGHT", target.cue, "LEFT", -8, 0)
		target.hp:SetPoint("TOPLEFT", SLAB_PAD, -29)
	elseif slim then
		target:SetSize(curve + UI.PLAQUE_JOIN_SPAN, UI.plaqueDockHeight())
		target.caption:SetPoint("TOPLEFT", left, DOCK_SLIM_NAME_Y)
		target.cue:SetPoint("TOPRIGHT", target, "TOPLEFT", left + barW, DOCK_SLIM_NAME_Y)
		target.name:SetPoint("LEFT", target.caption, "RIGHT", 6, 0)
		target.name:SetPoint("RIGHT", target.cue, "LEFT", -8, 0)
		target.hp:SetPoint("TOPLEFT", left, DOCK_SLIM_BAR_Y)
	elseif docked then
		target:SetSize(curve + UI.PLAQUE_JOIN_SPAN, UI.plaqueDockHeight())
		-- Set high, so the bar keeps clear of the console's gold rim.
		-- Matte: the block is lower, so the rows sit closer.
		local tight = UI.matte()
		local top = tight and -7 or -9
		target.caption:SetPoint("TOPLEFT", left, top)
		target.cue:SetPoint("TOPRIGHT", target, "TOPLEFT", left + TARGET_BAR_W, top)
		target.caption:SetPoint("RIGHT", target.cue, "LEFT", -8, 0)
		target.name:SetPoint("TOPLEFT", left, tight and -19 or -22)
		target.name:SetWidth(TARGET_BAR_W)
		target.hp:SetPoint("TOPLEFT", left, tight and -36 or -40)
	else
		target:SetSize(TARGET_WIDTH, TARGET_HEIGHT)
		target.caption:SetPoint("TOPLEFT", TARGET_PAD, -12)
		target.cue:SetPoint("TOPRIGHT", -TARGET_COIN_SPACE, -12)
		target.caption:SetPoint("RIGHT", target.cue, "LEFT", -8, 0)
		target.name:SetPoint("TOPLEFT", TARGET_PAD, -26)
		target.name:SetWidth(TARGET_BAR_W)
		target.hp:SetPoint("TOPLEFT", TARGET_PAD, -48)
	end
	self:UpdateTargetPower()
	self:UpdateTargetPips()
	self:UpdateTargetMark()
end

function Halo:BuildTarget(frame)
	local target = CreateFrame("Button", "StoaTarget", UIParent, "SecureUnitButtonTemplate")
	target:SetFrameStrata("LOW")
	target:SetSize(TARGET_WIDTH, TARGET_HEIGHT)
	-- Over your head it fought with the game's own nameplate.
	target:SetPoint("BOTTOMLEFT", frame, "RIGHT", 52, 36)
	target:SetAttribute("unit", "target")
	target:SetAttribute("type1", "target")
	target:SetAttribute("type2", "togglemenu")
	target:RegisterForClicks("AnyUp")
	target:SetScript("OnEnter", function(button)
		GameTooltip_SetDefaultAnchor(GameTooltip, button)
		GameTooltip:SetUnit("target")
		button:SetAlpha(self:TargetAlpha())
	end)
	target:SetScript("OnLeave", function(button)
		GameTooltip_Hide()
		-- The mouse still counts as over the plaque during this script.
		C_Timer.After(0, function() button:SetAlpha(self:TargetAlpha()) end)
	end)
	-- Any target, in or out of combat. A dead one stays, dimmed and saying
	-- DEAD, so the plaque always matches what you have targeted.
	-- Another addon's unit frames were kept (Core/Conflicts.lua): theirs shows
	-- the target, so the plaque stays away.
	local theirs = Stoa.Conflicts and Stoa.Conflicts:SteppedAside("Target")
	RegisterStateDriver(target, "visibility", theirs and "hide" or "[@target,exists] show; hide")
	self.target = target
	-- A friendly target's debuffs you can remove: the game draws their
	-- marks just above the plaque's top left corner, in a fight too (see
	-- Party:BuildDispelBox).
	local party = Stoa.modules.Party
	if party and party.BuildDispelBox then
		xpcall(party.BuildDispelBox, Stoa.catch, party, target, "target", "TOPLEFT", 22, 17, 1.6)
	end
	-- The medallion faces away from the Halo, balancing the card.
	local plaque = UI.plaque(target, "RIGHT", { medallion = true })
	target.plaque = plaque
	-- Matte: a new target's block comes out of the dial. Only its art
	-- moves; the secure button itself is never animated.
	-- Its words follow once the block is most of the way out.
	target:HookScript("OnShow", function()
		if not plaque:PlayDock() then return end
		if not target.dockWords then
			target.dockWords = {}
			for _, part in ipairs({ target.caption, target.cue, target.name, target.hp }) do
				if part then table.insert(target.dockWords, UI.intro(part, 8, 0, UI.DOCK_OUT * 0.5, UI.DOCK_OUT * 0.5)) end
			end
		end
		for _, g in ipairs(target.dockWords) do
			g:Stop()
			g:Play()
		end
	end)
	self:BuildTargetCast(target)
	Stoa:RegisterMover("target", target, "Target plaque", {
		default = function() self:PlaceTarget() end,
	})
	self:PlaceTarget()
	for _, event in ipairs({ "STOA_STATE_CHANGED", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE" }) do
		Stoa:On(event, function()
			if not InCombatLockdown() then self:PlaceTarget() end
		end)
	end
	Stoa:On("PLAYER_REGEN_ENABLED", function() self:PlaceTarget() end)

	local caption = UI.caption(target, "")
	caption:SetPoint("TOPLEFT", TARGET_PAD, -12)
	-- The caption stops short of the cue word: a long one (level, rank and
	-- creature type on a docked plaque) is cut, never run under HOSTILE.
	caption:SetJustifyH("LEFT")
	caption:SetWordWrap(false)
	-- Hostile targets get a word as well as a colour.
	local cue = UI.caption(target, "")
	cue:SetPoint("TOPRIGHT", -TARGET_COIN_SPACE, -12)
	-- One step below title size, so most creature names fit whole.
	local name = UI.text(target, "serif", Stoa.typeSize.name, "text", "LEFT")
	name:SetPoint("TOPLEFT", TARGET_PAD, -26)
	name:SetWidth(TARGET_BAR_W)
	name:SetWordWrap(false)
	-- The health bar: rounded, slim, carrying the percent and the health
	-- inside it (shared with the tank watch).
	local hp = UI.plaqueBar(target, TARGET_BAR_W, TARGET_BAR_H)
	hp:SetPoint("TOPLEFT", TARGET_PAD, -48)
	local words, health, amount = hp.words, hp.percent, hp.amount
	target.healthWords = words
	-- Mana, rage or energy as a fine line under the bar.
	local power = UI.bar(target, TARGET_BAR_W - 16, 3, "mana")
	power:SetPoint("TOP", hp, "BOTTOM", 0, -4)
	-- Threat, in words: tanks hear when they are losing it, everyone else
	-- when they are taking it.
	local threat = UI.caption(target, "")
	threat:SetPoint("TOPRIGHT", hp, "BOTTOMRIGHT", 0, -12)
	-- KICK, when the target is casting something you can interrupt (Kit.lua).
	local kick = UI.text(target, "sans", Stoa.typeSize.caption, "danger", "LEFT")
	kick:SetPoint("TOPLEFT", hp, "BOTTOMLEFT", 0, -12)
	kick:Hide()
	target.kick = kick
	target.name, target.hp, target.cue, target.health = name, hp, cue, health
	target.amount, target.power = amount, power
	-- On a friend: your buffs on them as the party cards' tags.
	target.pips = UI.pipRow(target, hp, 12)
	target.threat, target.caption = threat, caption
	-- Matte: these stand on top of the slab, over the world.
	local rankWord = UI.caption(target, "")
	target.rankWord = rankWord
	if self:SlabWanted() then UI.legible(threat); UI.legible(kick); UI.legible(rankWord) end
	if self.db.targetStrip then
		plaque:SetBare(true)
		for _, fs in ipairs({ caption, cue, name, threat, kick }) do UI.legible(fs) end
	end

	if self.db.targetOfTarget then self:BuildTargetOfTarget(target) end
	if self.db.focusFrame then self:BuildFocus(target) end

	-- Auras: on a friend, their buffs, yours first; on an enemy, the
	-- debuffs you put there. Rounded icons with a sweep for time left.
	target.auras = {}
	local mask = UI.MEDIA .. "Textures\\ButtonMask"
	for i = 1, AURA_COUNT do
		local icon = CreateFrame("Frame", nil, target)
		icon:SetSize(AURA_SIZE, AURA_SIZE)
		if i > 1 then icon:SetPoint("LEFT", target.auras[i - 1], "RIGHT", 4, 0) end
		local tex = icon:CreateTexture(nil, "ARTWORK")
		tex:SetAllPoints()
		tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		local m = icon:CreateMaskTexture()
		m:SetAllPoints()
		m:SetTexture(mask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		tex:AddMaskTexture(m)
		icon.texture = tex
		local cooldown = CreateFrame("Cooldown", nil, icon, "CooldownFrameTemplate")
		cooldown:SetAllPoints()
		cooldown:SetSwipeTexture(mask)
		cooldown:SetDrawEdge(false)
		cooldown:SetDrawBling(false)
		cooldown:SetHideCountdownNumbers(true)
		cooldown:SetReverse(true)
		icon.cooldown = cooldown
		local count = UI.text(icon, "sans", Stoa.typeSize.caption, "text", "RIGHT")
		count:SetPoint("BOTTOMRIGHT", -1, 1)
		UI.legible(count)
		icon.count = count
		-- Hover for the aura's tooltip, as on the game's own buff icons.
		icon:EnableMouse(true)
		icon:SetScript("OnEnter", function(self)
			if not (self.auraFilter and self.auraIndex) then return end
			GameTooltip_SetDefaultAnchor(GameTooltip, self)
			local shown = false
			if self.auraInstanceID and GameTooltip.SetUnitBuffByAuraInstanceID then
				local by = self.auraFilter:find("HARMFUL") and GameTooltip.SetUnitDebuffByAuraInstanceID or GameTooltip.SetUnitBuffByAuraInstanceID
				shown = pcall(by, GameTooltip, "target", self.auraInstanceID)
			end
			if not shown then pcall(GameTooltip.SetUnitAura, GameTooltip, "target", self.auraIndex, self.auraFilter) end
			GameTooltip:Show()
		end)
		icon:SetScript("OnLeave", GameTooltip_Hide)
		icon:Hide()
		target.auras[i] = icon
	end
	self:PlaceTarget()
end

-- The target's cast: a small rounded bar with the spell and the time left,
-- beside the plaque (above it when docked, under it at the Halo). Warm
-- while it can be interrupted, grey when it can't. Runs only while the
-- target is casting.
function Halo:BuildTargetCast(target)
	local cast = UI.bar(target, TARGET_BAR_W, TARGET_CAST_H, "accent")
	cast.track:Hide()
	local fill = UI.pillFill(cast, 0)
	UI.tint(fill, "panel", 0.92)
	UI.pillEdge(cast, 0):Set(Stoa:Color("hairline"))
	local spell = UI.text(cast, "sans", Stoa.typeSize.caption, "text", "LEFT")
	spell:SetPoint("LEFT", 8, 0)
	spell:SetPoint("RIGHT", -36, 0)
	spell:SetWordWrap(false)
	UI.legible(spell)
	local left = UI.text(cast, "sans", Stoa.typeSize.caption, "text", "RIGHT")
	left:SetPoint("RIGHT", -8, 0)
	UI.legible(left)
	cast.spell, cast.left = spell, left
	cast:Hide()
	target.castBar = cast
end

function Halo:StartTargetCast(channel)
	local cast = self.target and self.target.castBar
	if not cast then return end
	local name, text, _, startMS, endMS, _, _, flag = (channel and UnitChannelInfo or UnitCastingInfo)("target")
	if channel then flag = select(7, UnitChannelInfo("target")) end
	if name == nil then return self:StopTargetCast() end
	local label = name
	if text and not Stoa:IsSecret(text) and text ~= "" then label = text end
	cast.spell:SetText(label)
	local locked = not Stoa:IsSecret(flag) and flag == true
	cast:SetStatusBarColor(Stoa:Color(locked and "muted" or "accent"))
	cast.left:SetText("")
	cast:SetScript("OnUpdate", nil)
	if not Stoa:IsSecret(startMS) and not Stoa:IsSecret(endMS) then
		local finish = endMS / 1000
		cast:SetMinMaxValues(startMS / 1000, finish)
		cast:SetScript("OnUpdate", Stoa:GuardUpdate(function(bar)
			local now = GetTime()
			bar:SetValue(channel and finish - (now - startMS / 1000) or now)
			bar.left:SetFormattedText("%.1f", math.max(finish - now, 0))
		end))
	elseif cast.SetTimerDuration then
		local getDuration = channel and UnitChannelDuration or UnitCastingDuration
		if getDuration then pcall(cast.SetTimerDuration, cast, getDuration("target")) end
	end
	cast:Show()
end

function Halo:StopTargetCast()
	local cast = self.target and self.target.castBar
	if not cast then return end
	cast:SetScript("OnUpdate", nil)
	cast:Hide()
end

-- What the target is casting now, if anything (on a new target, or after
-- a stop that may have belonged to an earlier cast).
function Halo:UpdateTargetCast()
	if not UnitExists("target") then return self:StopTargetCast() end
	local function busy(info)
		local name = info("target")
		return Stoa:IsSecret(name) or name ~= nil
	end
	if busy(UnitCastingInfo) then return self:StartTargetCast(false) end
	if busy(UnitChannelInfo) then return self:StartTargetCast(true) end
	self:StopTargetCast()
end

-- The cast bar is parented to UIParent rather than the Halo, so it shows for
-- casts out of combat too, such as the pull, while the Halo is faded out.
function Halo:BuildCast(frame)
	local cast = UI.bar(UIParent, 200, 3, "accent")
	cast:SetFrameStrata("LOW")
	self.castFrame = frame
	-- A soft dark haze behind the line and its label, feathered to nothing
	-- at the edges: unseen over dark ground, and what keeps a thin gold
	-- line readable over sand, snow and bright sky without a hard outline.
	-- (A flat plate, as under the buff timers, was far too heavy here.)
	local haze = cast:CreateTexture(nil, "BACKGROUND", nil, -1)
	haze:SetTexture(UI.MEDIA .. "Textures\\SparkleGlow")
	haze:SetVertexColor(0, 0, 0, 0.55)
	haze:SetSize(300, 64)
	haze:SetPoint("CENTER", cast, "CENTER", 0, 9)
	cast.haze = haze
	local spell = UI.text(cast, "italic", Stoa.typeSize.label, "text", "CENTER")
	spell:SetPoint("BOTTOM", cast, "TOP", 0, 4)
	-- The haze carries it, so a shadow alone and no outline.
	spell.stoaPlain = true
	spell:SetShadowColor(0, 0, 0, 0.9)
	spell:SetShadowOffset(1, -1)
	cast.spell = spell
	-- Tick marks for channels whose ticks matter. The bar drains towards
	-- the left, so each tick lands where the fill edge will be; the last
	-- tick, at the left end, gets a notch of its own.
	cast.ticks = {}
	for i = 1, 2 do
		local tick = cast:CreateTexture(nil, "OVERLAY")
		tick:SetSize(1, 9)
		UI.paint(tick, "text", 0.9)
		tick:Hide()
		cast.ticks[i] = tick
	end
	local notch = cast:CreateTexture(nil, "OVERLAY")
	notch:SetSize(3, 11)
	notch:SetPoint("CENTER", cast, "LEFT", 0, 0)
	UI.paint(notch, "accent")
	notch:Hide()
	cast.notch = notch
	cast:Hide()
	self.cast = cast
	Stoa:RegisterMover("cast", cast, "Cast bar", { default = function() self:PlaceCast() end })

	-- Missing self-buffs, and your seal, under the cast bar.
	local reminders = UI.caption(frame, "")
	self.reminders = reminders
	self:PlaceCast()
end

-- Where the cast bar and the reminder words go: for everyone, under the
-- Halo; for a healer, above its foot, clear of the slot and the coin row
-- (Sign), so the group's rows can stand right under the line
-- (Party's ROW_TOP).
local CAST_UNDER, REMINDERS_UNDER = -40, -50
local CAST_ABOVE, REMINDERS_ABOVE = 56, 82
function Halo:PlaceCast()
	local frame, cast, reminders = self.castFrame, self.cast, self.reminders
	if not frame then return end
	local healer = Stoa:GetRole() == "HEALER"
	if cast and not Stoa:HasSavedPosition("cast") then
		cast:ClearAllPoints()
		if healer then
			cast:SetPoint("BOTTOM", frame, "BOTTOM", 0, CAST_ABOVE)
		else
			cast:SetPoint("TOP", frame, "BOTTOM", 0, CAST_UNDER)
		end
	end
	if reminders then
		reminders:ClearAllPoints()
		if healer then
			reminders:SetPoint("BOTTOM", frame, "BOTTOM", 0, REMINDERS_ABOVE)
		else
			reminders:SetPoint("TOP", frame, "BOTTOM", 0, REMINDERS_UNDER)
		end
	end
end

-- Updates -------------------------------------------------------------------

-- The straight shapes are small, so the corner of your eye gets colour and
-- movement instead of size: health turns amber under half and red under a
-- quarter (bar and number), and a hit for an eighth of your health or more
-- flashes the bar once. Unreadable health leaves everything as it was.
local HIT_SHARE = 0.12
local function healthToken(share)
	if share <= 0.25 then return "hostile" end
	if share <= 0.5 then return "danger" end
	return "health"
end

function Halo:HealthHit()
	local bar = self.health
	local flash = bar.stoaFlash
	if not flash then
		flash = bar:CreateTexture(nil, "OVERLAY")
		flash:SetPoint("TOPLEFT", -3, 3)
		flash:SetPoint("BOTTOMRIGHT", 3, -3)
		flash:SetColorTexture(1, 1, 1, 1)
		flash:SetBlendMode("ADD")
		flash:SetAlpha(0)
		local group = flash:CreateAnimationGroup()
		local fade = group:CreateAnimation("Alpha")
		fade:SetFromAlpha(0.8)
		fade:SetToAlpha(0)
		fade:SetDuration(0.3)
		flash.group = group
		bar.stoaFlash = flash
	end
	flash.group:Stop()
	flash.group:Play()
end

function Halo:HealthMood()
	if not (self:Line() or self:Rail()) then return end
	local health, max = UnitHealth("player"), UnitHealthMax("player")
	if Stoa:IsSecret(health) or Stoa:IsSecret(max) or type(health) ~= "number" or type(max) ~= "number" or max <= 0 then return end
	local share = health / max
	local token = healthToken(share)
	if token ~= self.healthToken then
		self.healthToken = token
		self.health:SetStatusBarColor(Stoa:Color(token))
		self.healthText:SetTextColor(Stoa:Color(token == "health" and "text" or token))
	end
	self:SeatMood()
	local last = self.healthShare
	self.healthShare = share
	if last and last - share >= HIT_SHARE then self:HealthHit() end
end

-- The dark seat under the signature (the tapered ground line) carries
-- danger: red under a quarter health, amber while an enemy is on you in a
-- group (a tank holding one is the calm case), its own dark tone otherwise. Dead or
-- a ghost, the danger is over: the seat goes back to dark.
function Halo:SeatMood()
	local seat = self.signature and self.signature.seat
	if not seat then return end
	local token
	if UnitIsDeadOrGhost and Stoa.safe.plain(UnitIsDeadOrGhost("player")) then
		token = nil
	elseif self.healthToken == "hostile" then
		token = "hostile"
	elseif self.seatAggro then
		token = "danger"
	end
	if token == self.seatToken then return end
	self.seatToken = token
	if token then
		local r, g, b = Stoa:Color(token)
		seat:SetVertexColor(r, g, b)
	else
		seat:SetVertexColor(0.04, 0.05, 0.06)
	end
	-- The new tone comes up out of a brief dip rather than snapping. An
	-- animation's alpha lets go when it ends, so the seat can't stay faint.
	local ease = seat.stoaEase
	if not ease then
		ease = seat:CreateAnimationGroup()
		local fade = ease:CreateAnimation("Alpha")
		fade:SetFromAlpha(0.35)
		fade:SetToAlpha(1)
		fade:SetDuration(UI.MOTION.grow)
		fade:SetSmoothing("OUT")
		seat.stoaEase = ease
	end
	ease:Stop()
	ease:Play()
end

-- A form's look (Forms.lua: Shadowform) smokes the signature's edge: the
-- form's shade hugs the ring, slowly breathing; the face stays clear. The
-- only standing motion on the Halo, so it stays low and slow. Stepping
-- in, the smoke also drifts briefly out along the bars and clears.
local SEAT_BREATH, SEAT_BREATH_LOW, SEAT_BREATH_HIGH = 1.8, 0.3, 1
local EDGE_SMOKE_OUT = 4  -- where the smoke peaks, out from the face
local BAR_SMOKE = { alpha = 0.55, rise = 0.4, hold = 1.0, clear = 1.4 }

-- The brief drift over one bar: thickest by the signature, clear at the
-- bar's far end. It covers the bar's fill only, so it keeps the fill's shape.
local function barSmoke(bar, shade, nearRight)
	if not (bar and bar.GetStatusBarTexture) then return end
	local fill = bar:GetStatusBarTexture()
	local smoke = bar.stoaFormSmoke
	if not smoke then
		smoke = bar:CreateTexture(nil, "ARTWORK", nil, 7)
		smoke:SetColorTexture(1, 1, 1, 1)
		smoke:SetAllPoints(fill)
		if bar.stoaFillMask then smoke:AddMaskTexture(bar.stoaFillMask) end
		local drift = smoke:CreateAnimationGroup()
		local rise = drift:CreateAnimation("Alpha")
		rise:SetFromAlpha(0)
		rise:SetToAlpha(1)
		rise:SetDuration(BAR_SMOKE.rise)
		rise:SetOrder(1)
		local hold = drift:CreateAnimation("Alpha")
		hold:SetFromAlpha(1)
		hold:SetToAlpha(1)
		hold:SetDuration(BAR_SMOKE.hold)
		hold:SetOrder(2)
		local clear = drift:CreateAnimation("Alpha")
		clear:SetFromAlpha(1)
		clear:SetToAlpha(0)
		clear:SetDuration(BAR_SMOKE.clear)
		clear:SetSmoothing("IN")
		clear:SetOrder(3)
		drift:SetScript("OnFinished", function() smoke:Hide() end)
		smoke.drift = drift
		bar.stoaFormSmoke = smoke
	end
	-- The colour goes on the texture itself too, so if the gradient doesn't
	-- take, the worst case is the shade, never white.
	smoke:SetColorTexture(shade[1], shade[2], shade[3], 1)
	UI.setGradient(smoke, { "HORIZONTAL", nearRight and 0 or 1, nearRight and 1 or 0 }, shade[1], shade[2], shade[3], BAR_SMOKE.alpha)
	smoke.drift:Stop()
	smoke:Show()
	smoke.drift:Play()
end

function Halo:SeatForm(look)
	local slot = self.signature
	if not (slot and slot.icon) then return end
	local smoke = slot.edgeSmoke
	local shade = type(look) == "table" and look.shade
	local was = self.formShade
	self.formShade = shade
	if not shade then
		if smoke then
			smoke.breath:Stop()
			smoke:Hide()
		end
		return
	end
	if not smoke then
		smoke = self.frame:CreateTexture(nil, "BACKGROUND", nil, -1)
		smoke:SetTexture(UI.MEDIA .. "Textures\\RingGlow")
		-- The glow peaks 55/77 of the way out: set that on the signature's
		-- own edge, so the smoke hugs the ring rather than standing off it.
		local size = (SIGNATURE_SIZE / 2 + EDGE_SMOKE_OUT) / (55 / 77) * 2
		smoke:SetSize(size, size)
		smoke:SetPoint("CENTER", slot, "CENTER")
		local breath = smoke:CreateAnimationGroup()
		breath:SetLooping("BOUNCE")
		local fade = breath:CreateAnimation("Alpha")
		fade:SetFromAlpha(SEAT_BREATH_LOW)
		fade:SetToAlpha(SEAT_BREATH_HIGH)
		fade:SetDuration(SEAT_BREATH)
		fade:SetSmoothing("IN_OUT")
		smoke.breath = breath
		slot.edgeSmoke = smoke
	end
	smoke:SetVertexColor(shade[1], shade[2], shade[3])
	smoke:Show()
	if not smoke.breath:IsPlaying() then smoke.breath:Play() end
	-- Only on the way in: health on the left (the signature at its right
	-- end), mana on the right.
	if not was and self:Line() then
		barSmoke(self.health, shade, true)
		barSmoke(self.mana, shade, false)
	end
end

function Halo:SeatThreat()
	local status = InCombatLockdown() and UnitThreatSituation and UnitThreatSituation("player")
	if Stoa:IsSecret(status) then status = nil end
	-- Only in a group: alone, every enemy is on you and the amber says nothing.
	self.seatAggro = status == 3 and Stoa:GetRole() ~= "TANK" and IsInGroup and IsInGroup() or nil
	self:SeatMood()
end

function Halo:UpdateHealth()
	UI.setUnitBar(self.health, "player", "health")
	if self.rest then UI.setUnitBar(self.rest.health, "player", "health") end
	self.healthText:SetText(UnitHealth("player"))
	self:HealthMood()
	quiet(self, self.health, self.healthText, UnitHealth("player"), UnitHealthMax("player"))
end

-- The right arc is whatever your power is: mana blue, rage red, energy
-- yellow, so a druid's form change reads at a glance.
local POWER_TOKENS = { [1] = "rage", [3] = "energy" }

function Halo:UpdatePower()
	UI.setUnitBar(self.mana, "player", "power")
	if self.rest then UI.setUnitBar(self.rest.mana, "player", "power") end
	self.manaText:SetText(UnitPower("player"))
	local kind = UnitPowerType and Stoa:PlainNumber((UnitPowerType("player")))
	local token = kind and POWER_TOKENS[kind] or "mana"
	if token ~= self.powerToken then
		-- Once the arc wears another colour it leaves the theme's passes,
		-- which would paint it mana again, and is coloured here only.
		if token ~= "mana" and not self.powerOwn then
			self.powerOwn = true
			UI.unpaint(self.mana)
			UI.unpaint(self.manaText)
			if self.rest then UI.unpaint(self.rest.mana) end
		end
		self.powerToken = token
		self.mana:SetStatusBarColor(Stoa:Color(token))
		if self.rest then self.rest.mana:SetStatusBarColor(Stoa:Color(token)) end
		self.manaText:SetTextColor(Stoa:Color(token))
	end
	-- Rage rests empty; everything else rests full.
	quiet(self, self.mana, self.manaText, UnitPower("player"), UnitPowerMax("player"), kind == 1)
end

function Halo:UpdateSignature()
	local slot = self.signature
	local role = Stoa:GetRole()
	local _, classFile = UnitClass("player")
	local list = SIGNATURES[classFile] and SIGNATURES[classFile][role] or {}

	slot.spellID = Stoa.signatureFor and Stoa.signatureFor() or nil
	for _, spellID in ipairs(slot.spellID and {} or list) do
		if knows(spellID) then
			slot.spellID = spellID
			break
		end
	end

	-- Until the spec's spell is learned the slot stays empty rather than
	-- showing a blank ring.
	if slot.spellID then
		slot.icon:SetTexture(C_Spell.GetSpellTexture(slot.spellID))
		slot.icon:SetTexCoord(0.1, 0.9, 0.1, 0.9)
		slot:Show()
		self:UpdateCooldown()
	else
		slot.cooldown:Clear()
		slot:Hide()
	end
end

-- Cooldown values may be secret in combat. Newer clients hand out a duration
-- object the swipe can take directly; otherwise plain numbers are used, and
-- a refused value just leaves the swipe empty.
function Halo:UpdateCooldown()
	local slot = self.signature
	if not slot.spellID then return end
	local cooldown = slot.cooldown
	if C_Spell.GetSpellCooldownDuration and cooldown.SetCooldownFromDurationObject then
		local ok = pcall(function()
			cooldown:SetCooldownFromDurationObject(C_Spell.GetSpellCooldownDuration(slot.spellID))
		end)
		if ok then return end
	end
	pcall(function()
		local info = C_Spell.GetSpellCooldown(slot.spellID)
		if info then cooldown:SetCooldown(info.startTime, info.duration) end
	end)
end

-- Small unit blocks beside the target plaque: your target's target, and
-- your focus under it. A caption, a name and a thin health line; click to
-- target them. The game sends no events for the target's target, so both
-- are read a few times a second while they show.
local TOT_WIDTH = 124
local TOT_TIGHT_W = 150
local CHIP_HEIGHT = 38
function Halo:BuildUnitChip(name, unit, caption, parent)
	local chip = CreateFrame("Button", name, parent, "SecureUnitButtonTemplate")
	chip:SetSize(TOT_WIDTH, CHIP_HEIGHT)
	-- It follows the target's look: a small panel of its own beside the
	-- solid plaque, bare words beside the strip.
	local bare = self.db.targetStrip
	-- Past the medallion breaking the plaque's edge.
	chip.gap = (bare and 14 or 18) + UI.PLAQUE_MEDALLION_OUT
	-- Room between the two blocks: their panels reach 10 past each edge.
	chip.stack = bare and 16 or 28
	if not bare then
		-- Matte: the same moulded block as the slab beside it.
		local matte = UI.matte()
		-- Leather beside its Compact target: the card's rounder corner,
		-- so the two blocks match.
		local card = not matte and self:SlabWanted()
		local fill = matte and UI.sliced(chip, "BACKGROUND", "MatteCardFill.tga", 10, UI.MATTE_SLICE)
			or card and UI.sliced(chip, "BACKGROUND", "CardFill.tga", 10)
			or UI.pillFill(chip, 10)
		local alpha = matte and 0.97 or 0.9
		UI.tint(fill, "panel", alpha)
		local r, g, b = Stoa:Color("panel")
		fill:SetVertexColor(r, g, b, alpha)
		if matte then
			local lines = UI.sliced(chip, "BACKGROUND", "MatteCard.tga", 10, UI.MATTE_SLICE)
			if lines then
				lines:SetDrawLayer("BACKGROUND", 1)
				-- Hidden with the fill when the chip docks on the console.
				chip.stoaMould = lines
			end
		end
		local edge = UI.pillEdge(chip, 10)
		local cardEdge = card and UI.sliced(chip, "BORDER", "CardEdge.tga", 10)
		if cardEdge then
			cardEdge:Hide()
			edge = {
				Set = function(_, r2, g2, b2, a2) cardEdge:SetVertexColor(r2, g2, b2, a2 or 1); cardEdge:Show() end,
				Clear = function() cardEdge:Hide() end,
			}
		end
		if matte then edge:Clear() else edge:Set(Stoa:Color("hairline")) end
		chip.fill, chip.edge = fill, edge
	end
	chip:SetAttribute("unit", unit)
	chip:SetAttribute("type1", "target")
	chip:SetAttribute("type2", "togglemenu")
	chip:RegisterForClicks("AnyUp")
	RegisterStateDriver(chip, "visibility", "[@" .. unit .. ",exists] show; hide")
	chip:SetScript("OnEnter", function(button)
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
		pcall(GameTooltip.SetUnit, GameTooltip, unit)
		GameTooltip:Show()
	end)
	chip:SetScript("OnLeave", function() GameTooltip:Hide() end)
	local label = UI.caption(chip, caption)
	label:SetPoint("TOPLEFT")
	local who = UI.text(chip, "sans", Stoa.typeSize.body, "text", "LEFT")
	who:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -4)
	who:SetWidth(TOT_WIDTH)
	who:SetWordWrap(false)
	local hp = UI.bar(chip, TOT_WIDTH, 3, "health")
	hp:SetPoint("TOPLEFT", who, "BOTTOMLEFT", 0, -4)
	if bare then
		for _, fs in ipairs({ label, who }) do UI.legible(fs) end
	end
	chip.unit, chip.name, chip.hp, chip.label = unit, who, hp, label
	-- Beside the Matte slab the chip is as tall as it, its rows closer.
	function chip:SetTight(on)
		who:ClearAllPoints()
		hp:ClearAllPoints()
		if on then
			-- One line: the caption, then the name, over the health line.
			who:SetPoint("LEFT", label, "RIGHT", 6, 0)
			who:SetWidth(TOT_TIGHT_W - 68)
			hp:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -8)
			hp:SetWidth(TOT_TIGHT_W)
		else
			who:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -4)
			who:SetWidth(TOT_WIDTH)
			hp:SetPoint("TOPLEFT", who, "BOTTOMLEFT", 0, -4)
			hp:SetWidth(TOT_WIDTH)
		end
	end
	Stoa:NewTicker(0.2, function()
		if chip:IsVisible() then self:UpdateUnitChip(chip) end
	end)
	return chip
end

function Halo:BuildTargetOfTarget(target)
	local chip = self:BuildUnitChip("StoaTargetTarget", "targettarget", "Targeting", target)
	chip:SetPoint("TOPLEFT", target, "TOPRIGHT", chip.gap, -TARGET_PAD)
	target.tot = chip
	-- The docked plaque casts its shadow on it while it shows.
	chip:HookScript("OnShow", function() target.plaque:SetShadow(true) end)
	chip:HookScript("OnHide", function() target.plaque:SetShadow(false) end)
	target.plaque:SetShadow(chip:IsShown())
	self:PlaceTargetOfTarget(target.plaque.docked and target.plaque.curve or nil)
end

-- Docked, the target of target is a lower slab standing on the rim behind
-- the plaque, its left end tucked under the plaque's sweep and its words
-- starting where the sweep has passed; `curve` is where the plaque's own
-- curve starts. Otherwise the small panel beside the plaque. Out of combat
-- only: the chip is secure.
local TOT_TUCK = 20    -- how far its left end sits under the plaque
local TOT_DOCK_TEXT = 82 -- its words, from its left end, past the sweep
function Halo:PlaceTargetOfTarget(curve)
	local target = self.target
	local chip = target and target.tot
	if not chip or InCombatLockdown() then return end
	local docked = curve ~= nil
	if docked and not chip.slab then chip.slab = UI.plaqueStep(chip) end
	chip:ClearAllPoints()
	chip.label:ClearAllPoints()
	if docked then
		local left = curve + UI.PLAQUE_JOIN_SPAN - TOT_TUCK
		-- Its corner starts rounding just past its words.
		-- Matte ends are straight, so the words start just past the tuck.
		local textLeft = UI.matte() and TOT_TUCK + 12 or TOT_DOCK_TEXT
		local stepCurve = textLeft + (self:SlabWanted() and TOT_TIGHT_W or TOT_WIDTH) + 10 - UI.PLAQUE_STEP_FLAT
		-- Behind the plaque: a lower strata than its LOW.
		chip:SetFrameStrata("BACKGROUND")
		chip:SetSize(stepCurve + UI.PLAQUE_STEP_SPAN, UI.PLAQUE_STEP_H)
		chip:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", left, 0)
		chip.slab:Layout(stepCurve)
		chip.label:SetPoint("TOPLEFT", textLeft, self:SlabWanted() and -11 or -6)
	else
		chip:SetFrameStrata("LOW")
		if self.targetSlab and self.targetTwin then
			chip:SetSize(TWIN_TOT_W, TWIN_TOT_H)
			chip:SetPoint("TOPLEFT", target, "TOPLEFT", SLAB_PAD + TWIN_NAME_W + TWIN_GAP, TWIN_NUM_Y + TWIN_TOT_H / 2)
			chip:SetFrameLevel(target:GetFrameLevel() + 5)
			chip.label:SetPoint("LEFT")
		elseif self.targetSlab then
			-- Its panel reaches 10 past each edge: level with the slab's
			-- top and foot, a small gap between the two blocks.
			chip:SetSize(TOT_TIGHT_W, SLAB_HEIGHT - 20)
			chip:SetPoint("TOPLEFT", target, "TOPRIGHT", 16, -10)
			chip.label:SetPoint("TOPLEFT", 0, -5)
		else
			chip:SetSize(TOT_WIDTH, CHIP_HEIGHT)
			chip:SetPoint("TOPLEFT", target, "TOPRIGHT", chip.gap, -TARGET_PAD)
			chip.label:SetPoint("TOPLEFT")
		end
	end
	-- Matte: one line over the health line, docked or beside the slab.
	chip:SetTight(docked and self:SlabWanted() or not docked and self.targetSlab or false)
	-- Slate's twin: just a mark and the name, on the target's own card.
	local inside = not docked and self.targetSlab and self.targetTwin or false
	chip.said = chip.said or chip.label:GetText()
	chip.label:SetText(inside and ">" or chip.said)
	chip.hp:SetAlpha(inside and 0 or 1)
	if inside then chip.name:SetWidth(TWIN_TOT_W - 14) end
	if chip.slab then chip.slab:SetShown(docked) end
	if chip.fill then
		chip.fill:SetShown(not docked and not inside)
		if chip.stoaMould then chip.stoaMould:SetShown(not docked) end
		if docked or inside or UI.matte() then chip.edge:Clear() else chip.edge:Set(Stoa:Color("hairline")) end
	end
end

-- Your focus, under the target's target, there with or without a target.
-- Its own mover, so it can go anywhere.
function Halo:BuildFocus(target)
	local chip = self:BuildUnitChip("StoaFocus", "focus", "Focus", UIParent)
	chip:SetFrameStrata("LOW")
	local function place()
		chip:ClearAllPoints()
		chip:SetPoint("TOPLEFT", target, "TOPRIGHT", self.targetSlab and 16 or chip.gap, -TARGET_PAD - CHIP_HEIGHT - chip.stack)
	end
	place()
	self.focus = chip
	Stoa:RegisterMover("focus", chip, "Focus", { default = place })
	Stoa:On("PLAYER_FOCUS_CHANGED", function() self:UpdateUnitChip(chip) end)
end

function Halo:UpdateTargetOfTarget()
	local chip = self.target and self.target.tot
	if chip then self:UpdateUnitChip(chip) end
end

function Halo:UpdateUnitChip(chip)
	local unit = chip.unit
	if not UnitExists(unit) then return end
	local plain = Stoa.safe.plain
	-- You, said plainly: on an enemy it is the thing to know at a glance.
	if plain(UnitIsUnit(unit, "player")) then
		local hostile = plain(UnitCanAttack("player", "target"))
		chip.name:SetText("YOU")
		chip.name:SetTextColor(Stoa:Color(hostile and "danger" or "accent"))
	else
		chip.name:SetText(UnitName(unit))
		chip.name:SetTextColor(UI.classColor(unit))
	end
	UI.setUnitBar(chip.hp, unit, "health")
	local foe = plain(UnitCanAttack("player", unit))
	chip.hp:SetStatusBarColor(Stoa:Color(foe and "hostile" or "health"))
end

-- The target's raid mark at the right end of its name line; the name
-- gives it room while it shows.
-- On the slab the mark rides the block's top left corner, as on the party
-- cards, since the name line is full.
function Halo:PlaceTargetMark()
	local target = self.target
	target.mark:ClearAllPoints()
	if target.markCorner then
		target.mark:SetPoint("CENTER", target, "TOPLEFT", target.markCorner, -2)
	else
		target.mark:SetPoint("LEFT", target.name, "LEFT", (target.nameWidth or TARGET_BAR_W) - TARGET_MARK, 0)
	end
end

function Halo:UpdateTargetMark()
	local target = self.target
	if not (target and target.name) then return end
	if not target.mark then
		target.mark = UI.raidMark(target, TARGET_MARK)
		self:PlaceTargetMark()
	end
	local shown = target.mark:Update("target")
	target.name:SetWidth((target.nameWidth or TARGET_BAR_W) - (shown and not target.markCorner and TARGET_MARK + 6 or 0))
end

-- The slab's rows: at the Halo in Matte, and on Matte's docked block.
function Halo:TargetSlim()
	local docked = self.target and self.target.plaque.docked
	if docked then return self:DockSlim() end
	return self.targetSlab or false
end

-- The smaller target, unless the words were chosen: Matte's own unless
-- its full plaque was picked, and Leather's when Compact was.
function Halo:SlabWanted()
	if self.db.targetStrip then return false end
	if UI.matte() then return not self.db.targetFull end
	return self.db.targetCompact and true or false
end

-- Matte's docked block takes the slab's rows; Leather's docked plaque
-- keeps its own.
function Halo:DockSlim()
	return UI.matte() and self:SlabWanted()
end

function Halo:ResetTargetName()
	local fs = self.target and self.target.name
	if not fs or not UnitExists("target") then return end
	-- The slab's line is lower, so its name is a step smaller.
	Stoa:SetFont(fs, "serif", self:TargetSlim() and Stoa.typeSize.label or Stoa.typeSize.name)
	fs:SetText("")
	fs:SetText(UnitName("target"))
end

function Halo:UpdateTarget()
	local target = self.target
	-- Showing and hiding is the unit watch's job, as the frame is secure.
	if not UnitExists("target") then return end
	-- The removable-debuff marks are for someone you can help. On an
	-- enemy the game would mark your own magic and disease effects there.
	-- By alpha, never Show or Hide: the box holds the game's own protected
	-- marks, and showing or hiding it in a fight is a blocked action.
	if target.dispelBox then
		local friend = Stoa.safe.plain(UnitCanAttack("player", "target")) == false
		target.dispelBox:SetAlpha(friend and 1 or 0)
		local party = Stoa.modules.Party
		if party and party.AnchorDispel then
			if friend then party:AnchorDispel(target) else party:UnanchorDispel(target) end
		end
	end
	local name = UnitName("target")
	target.name:SetText(name)
	-- The first time the serif face is drawn the game may not have loaded
	-- it yet and the string comes out empty, and it can come out empty
	-- while still measuring wide, so the width can't be trusted. The face
	-- and the words are set again a moment later, clearing first, since the
	-- game skips a SetText with the same words.
	C_Timer.After(0.1, function() self:ResetTargetName() end)
	target.name:SetTextColor(UI.classColor("target"))
	self:UpdateTargetMark()
	UI.setUnitBar(target.hp, "target", "health")
	UI.setHealthPercent(target.health, "target", nil, true)
	self:UpdateTargetAmount()
	self:UpdateTargetPower()
	SetPortraitTexture(target.plaque.portrait, "target")

	-- Level on the medallion's badge, kind on the caption; elite and rare
	-- say so and change the plaque's line.
	local plain = Stoa.safe.plain
	local rank = plain(UnitClassification("target"))
	local level = plain(UnitLevel("target"))
	local kind = plain(UnitCreatureType("target"))
	-- The full plaque keeps its rows but speaks like the slab: rank as
	-- coloured words, the rest quiet, and no HOSTILE (the red bar says it).
	local quiet = not self:TargetSlim()
	local words = {}
	if quiet then
		if rank == "rare" or rank == "rareelite" then words[#words + 1] = slabWord("RARE", Stoa.silver) end
		if rank == "elite" or rank == "rareelite" then words[#words + 1] = slabWord("ELITE", SLAB_GOLD) end
		if rank == "worldboss" then words[#words + 1] = slabWord("BOSS", SLAB_GOLD) end
	else
		if rank == "elite" or rank == "worldboss" then words[#words + 1] = "ELITE" end
		if rank == "rare" or rank == "rareelite" then words[#words + 1] = "RARE" end
	end
	-- Flagged for PvP while you are not: hitting it (or helping it) would
	-- flag you too, so the plaque says so in the warning colour.
	local flags = plain(UnitIsPVP("target")) and not plain(UnitIsPVP("player")) or false
	local pvpWord = flags and slabWord("PVP", { Stoa:Color("danger") }) or nil
	local levelText = level and (level < 0 and "??" or tostring(level)) or nil
	-- Docked there's no portrait, so the level leads the caption.
	local slab = self:TargetSlim()
	if slab then
		-- On the slab the level leads the line, the creature type takes
		-- its right end, and rank is a word on top of the block.
		target.plaque:SetLevel(nil)
		words = { levelText or "" }
	elseif target.plaque.docked then
		target.plaque:SetLevel(nil)
		-- Just the number, as on tooltips: the word cost the room the
		-- creature type needs.
		if levelText then table.insert(words, 1, levelText) end
	else
		target.plaque:SetLevel(levelText)
	end
	-- The game calls creatures without a type "Not specified": say nothing.
	local unspecified = Stoa.creatureIs("target", "Not specified") or kind == (rawget(_G, "UNKNOWN") or "")
	if plain(UnitIsPlayer("target")) then
		-- A player has no creature type: their race and class instead.
		local race, class = plain((UnitRace("target"))), plain((UnitClass("target")))
		if race then words[#words + 1] = race:upper() end
		if class then words[#words + 1] = class:upper() end
	elseif kind and not unspecified then
		words[#words + 1] = kind:upper()
	end
	local slabKind, slabLast
	if slab then
		local marks = {}
		if rank == "rare" or rank == "rareelite" then marks[#marks + 1] = slabWord("RARE", Stoa.silver) end
		if rank == "elite" or rank == "rareelite" then marks[#marks + 1] = slabWord("ELITE", SLAB_GOLD) end
		if rank == "worldboss" then marks[#marks + 1] = slabWord("BOSS", SLAB_GOLD) end
		if pvpWord then marks[#marks + 1] = pvpWord end
		-- The trailing gap keeps KICK, which follows it, a word away.
		target.rankWord:SetText(#marks > 0 and table.concat(marks, " ") .. "   " or "")
		slabKind = UI.join({ unpack(words, 2) })
		slabLast = #words > 2 and words[#words] or nil
		words = { words[1] }
	else
		target.rankWord:SetText("")
		-- The quiet plaque says PVP at its top right instead.
		if pvpWord and not quiet then words[#words + 1] = pvpWord end
	end
	target.caption:SetText(UI.join(words))
	local plaqueRank = (rank == "rare" or rank == "rareelite") and "rare"
		or (rank == "elite" or rank == "worldboss") and "elite" or nil
	target.plaque:SetRank(plaqueRank)
	target.caption:SetTextColor(Stoa:Color(plaqueRank and "accent" or "muted"))
	if plaqueRank == "rare" then target.caption:SetTextColor(unpack(Stoa.silver)) end
	-- The slab's diamonds carry the rank; its level stays quiet.
	if slab or quiet then target.caption:SetTextColor(Stoa:Color("muted")) end

	-- A dead target says so in words and steps back, rather than reading as
	-- a hostile at zero.
	local dead = UnitIsDead("target")
	if Stoa:IsSecret(dead) then dead = false end
	local hostile = not dead and UnitCanAttack("player", "target")
	if Stoa:IsSecret(hostile) then hostile = false end
	target.hp:SetStatusBarColor(Stoa:Color(hostile and "hostile" or "health"))
	local cue = dead and "DEAD" or hostile and "HOSTILE" or ""
	-- The slab's numbers stand where the cue would: only DEAD is said.
	if slab and not dead then cue = slabKind or "" end
	if quiet and not dead then cue = flags and "PVP" or "" end
	target.cue:SetText(cue)
	-- On the block the name keeps its room: a long race and class drops
	-- to the class alone, and anything still too long is cut short.
	if slab and not self.targetTwin and not dead then
		target.cue:SetWidth(0)
		if (target.cue:GetStringWidth() or 0) > SLAB_CUE_MOST and slabLast then target.cue:SetText(slabLast) end
		if (target.cue:GetStringWidth() or 0) > SLAB_CUE_MOST then target.cue:SetWidth(SLAB_CUE_MOST) end
	end
	if quiet and cue == "PVP" then
		target.cue:SetTextColor(Stoa:Color("danger"))
	else
		target.cue:SetTextColor(Stoa:Color((dead or slab) and "muted" or Stoa:StateToken(cue)))
	end
	if target.plaque.SetReaction then target.plaque:SetReaction(hostile and "hostile" or nil) end
	target.hp:SetShown(not dead)
	target.power:SetShown(not dead and target.power.hasPower and not target.plaque.docked or false)
	target:SetAlpha(self:TargetAlpha(dead))
	self:UpdateTargetAuras()
	self:UpdateTargetOfTarget()
	if dead then
		target.threat:SetText("")
	else
		self:UpdateThreat()
	end
end

-- The health itself beside the percent, as the game gives it.
function Halo:UpdateTargetAmount()
	local fs = self.target and self.target.amount
	if fs then UI.setHealthAmount(fs, "target") end
end

-- The power line, in the power's own colour; hidden for a target with none.
function Halo:UpdateTargetPower()
	local power = self.target and self.target.power
	if not power then return end
	local max = UnitPowerMax("target")
	local has = Stoa:IsSecret(max)
	if not has then
		max = Stoa:PlainNumber(max)
		has = max ~= nil and max > 0
	end
	power.hasPower = has
	if not has or self.target.plaque.docked then return power:Hide() end
	UI.setUnitBar(power, "target", "power")
	-- Matte: no track, so a target with an empty pool (most beasts) shows
	-- no stray dark line under its health.
	if power.track and UI.matte() then power.track:Hide() end
	local kind = UnitPowerType and Stoa:PlainNumber((UnitPowerType("target")))
	power:SetStatusBarColor(Stoa:Color(kind and POWER_TOKENS[kind] or "mana"))
	local dead = UnitIsDead("target")
	power:SetShown(Stoa:IsSecret(dead) or not dead)
end

-- A debuff you can dispel, your Shield, Renew and the like on a friendly
-- target, as the same tags the party cards carry. Nothing on an enemy or the dead.
function Halo:UpdateTargetPips()
	local row = self.target and self.target.pips
	if not row then return end
	local pips = {}
	local party = Stoa.modules.Party
	if party and party.enabled and party.AuraPips and UnitExists("target") then
		local hostile, dead = UnitCanAttack("player", "target"), UnitIsDead("target")
		if Stoa:IsSecret(hostile) then hostile = true end
		if Stoa:IsSecret(dead) then dead = false end
		-- Docked, there's no room under the bar: it's on the rim.
		local docked = self.target.plaque.docked
		if not hostile and not dead and not docked then
			-- A debuff you can remove leads, as on the party cards.
			local dispel = party.DispelFor and party:DispelFor("target")
			if dispel then pips[1] = { dispel.word, dispel.token } end
			party:AuraPips("target", pips)
		end
	end
	UI.setPips(row, pips)
end

-- Fills the target's aura icons. Values can be secret in combat; textures
-- and counts still take them, and the sweep is skipped if the times can't
-- be read.
function Halo:UpdateTargetAuras()
	self:UpdateTargetPips()
	local icons = self.target.auras
	if not icons then return end
	local hostile = UnitCanAttack("player", "target")
	if Stoa:IsSecret(hostile) then hostile = false end
	local found, seen = {}, {}
	local function collect(filter)
		if Stoa:AurasHidden() or not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
		for i = 1, 40 do
			if #found >= AURA_COUNT then return end
			local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "target", i, filter)
			if not ok or not aura then return end
			-- Your own buffs come first, so skip them on the second pass.
			local id = aura.auraInstanceID
			if Stoa:IsSecret(id) then id = nil end
			local key = id or (filter .. i)
			if not seen[key] then
				seen[key] = true
				found[#found + 1] = { aura = aura, filter = filter, index = i, id = id }
			end
		end
	end
	if UnitExists("target") then
		if hostile then
			collect("HARMFUL|PLAYER")
		else
			collect("HELPFUL|PLAYER")
			collect("HELPFUL")
		end
	end
	-- From the card's inner edge, under it or above it (PlaceTargetAuras).
	if not icons.placed then self:PlaceTargetAuras() end
	for i, icon in ipairs(icons) do
		local slot = found[i]
		local aura = slot and slot.aura
		if aura then
			icon.auraFilter, icon.auraIndex, icon.auraInstanceID = slot.filter, slot.index, slot.id
			if GameTooltip.IsOwned and GameTooltip:IsOwned(icon) then icon:GetScript("OnEnter")(icon) end
			icon.texture:SetTexture(aura.icon)
			icon.count:SetText("")
			pcall(function()
				local n = aura.applications
				if Stoa:IsSecret(n) then return end
				icon.count:SetText(n and n > 1 and n or "")
			end)
			icon.cooldown:Clear()
			pcall(function()
				if Stoa:IsSecret(aura.duration) or Stoa:IsSecret(aura.expirationTime) then return end
				if aura.duration and aura.duration > 0 then
					icon.cooldown:SetCooldown(aura.expirationTime - aura.duration, aura.duration)
				end
			end)
			icon:Show()
		else
			icon.auraFilter, icon.auraIndex, icon.auraInstanceID = nil, nil, nil
			if GameTooltip.IsOwned and GameTooltip:IsOwned(icon) then GameTooltip:Hide() end
			icon:Hide()
		end
	end
end

local THREAT_WORDS = {
	TANK = { [0] = "NO AGGRO", [1] = "NO AGGRO", [2] = "LOSING AGGRO", [3] = "HOLDING AGGRO" },
	OTHER = { [2] = "NEAR AGGRO", [3] = "AGGRO ON YOU" },
}

function Halo:UpdateThreat()
	local threat = self.target.threat
	local status = UnitExists("target") and UnitThreatSituation("player", "target")
	if not status or Stoa:IsSecret(status) then
		threat:SetText("")
		return
	end
	local isTank = Stoa:GetRole() == "TANK"
	local words = isTank and THREAT_WORDS.TANK or THREAT_WORDS.OTHER
	local text = words[status] or ""
	-- Close to pulling the enemy off the tank: say so, with the number when
	-- the game lets us read it.
	if not isTank then
		local ok, tanking, _, scaled = pcall(UnitDetailedThreatSituation, "player", "target")
		scaled = ok and Stoa:PlainNumber(scaled)
		if type(scaled) == "number" and scaled >= 90 and not Stoa:IsSecret(tanking) and tanking ~= true then
			text = "PULLING AGGRO " .. math.floor(scaled + 0.5) .. "%"
		end
	end
	threat:SetText(text)
	-- Holding aggro as a tank is the calm case; everything else is a warning.
	local calm = isTank and status == 3
	threat:SetTextColor(Stoa:Color(calm and "muted" or "danger"))
end

-- Reminders ----------------------------------------------------------------

-- Your own buff names, or nil when any of them is hidden (secret) and a
-- missing buff can't be told from an unreadable one.
local function ownBuffNames()
	if Stoa:AurasHidden() then return nil end
	if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return nil end
	local names = {}
	for i = 1, 40 do
		local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
		if not ok then return nil end
		if not aura then break end
		if Stoa:IsSecret(aura.name) then return nil end
		names[#names + 1] = aura.name
	end
	return names
end

local function matching(names, rule)
	for _, name in ipairs(names) do
		if rule.name and name == rule.name then return name end
		if rule.prefix and name:sub(1, #rule.prefix) == rule.prefix then return name end
		if rule.suffix and name:sub(-#rule.suffix) == rule.suffix then return name end
	end
end

-- Missing buffs as words, plus the seal you're running, shortened.
function Halo:Reminders()
	local _, classFile = UnitClass("player")
	local rules = REMINDERS[classFile]
	if not rules then return {}, nil end
	local names = ownBuffNames()
	if not names then return {}, nil end
	local role = Stoa:GetRole()
	local inCombat = Stoa:GetState() == Stoa.STATE_COMBAT
	local missing, active = {}, nil
	-- The class mark shows these itself, empty and dimmed.
	-- In a fight that's the Halo's mark; out of one, the medallion's.
	local console = Stoa.modules.Grimoire
	local marked
	if inCombat then marked = self.classMark ~= nil
	else marked = console and console.sealMark ~= nil and not (console.db and console.db.slim) end
	for _, rule in ipairs(rules) do
		local applies = (not rule.roles or rule.roles[role])
			and (not rule.spell or knows(rule.spell))
			and (not rule.combat or inCombat)
		if applies then
			local found = matching(names, rule)
			if not found then
				if not (rule.mark and marked) then missing[#missing + 1] = rule.word end
			elseif rule.show and rule.prefix then
				active = found:sub(#rule.prefix + 1):upper()
			end
		end
	end
	return missing, active
end

function Halo:UpdateReminders()
	local missing, active = self:Reminders()
	-- Pet words (Pet.lua) join the missing buffs: CALL PET, FEED, PET LOW.
	if Stoa.Pet and Stoa.Pet.Words then
		local words = {}
		for _, word in ipairs(missing) do words[#words + 1] = word end
		local ok, pet = pcall(Stoa.Pet.Words, Stoa.Pet)
		for _, word in ipairs(ok and pet or {}) do words[#words + 1] = word end
		missing = words
	end
	local line = self.reminders
	local parts = {}
	local warn = Stoa:Hex("danger")
	for _, word in ipairs(missing) do parts[#parts + 1] = warn .. word .. "|r" end
	if active then parts[#parts + 1] = active end
	line:SetText(UI.join(parts, true))
	-- The console shows what's missing out of combat.
	Stoa.missingBuffs = missing
	Stoa:Fire("STOA_REMINDERS_CHANGED")
end

-- Cast bar. Plain times drive it with GetTime; secret times use the client's
-- duration object when there is one.
function Halo:StartCast(channel)
	local cast = self.cast
	local name, text, _, startMS, endMS = (channel and UnitChannelInfo or UnitCastingInfo)("player")
	if not name then
		self:StopCast()
		return
	end
	-- The display text is what Blizzard's own bar shows ("Opening" rather
	-- than the internal "Opening - No Text").
	local label = name
	if text and not Stoa:IsSecret(text) and text ~= "" then label = text end
	if not Stoa:IsSecret(label) then label = label:gsub(" %- No Text$", "") end
	cast.spell:SetText(label)
	cast:SetScript("OnUpdate", nil)
	self:SetTicks(channel and not Stoa:IsSecret(name) and CHANNEL_TICKS[name] or nil)

	if not Stoa:IsSecret(startMS) and not Stoa:IsSecret(endMS) then
		cast:SetMinMaxValues(startMS / 1000, endMS / 1000)
		cast:SetScript("OnUpdate", Stoa:GuardUpdate(function(bar)
			local now = GetTime()
			if channel then
				bar:SetValue(endMS / 1000 - (now - startMS / 1000))
			else
				bar:SetValue(now)
			end
		end))
	elseif cast.SetTimerDuration then
		local getDuration = channel and UnitChannelDuration or UnitCastingDuration
		if getDuration then pcall(cast.SetTimerDuration, cast, getDuration("player")) end
	end
	cast:Show()
end

-- Shows evenly spaced tick marks for a channel of this many ticks.
function Halo:SetTicks(count)
	local cast = self.cast
	-- A width the fight hides can't be multiplied; the last one read stands in.
	local width = Stoa:PlainNumber(cast:GetWidth())
	if width and width > 0 then cast.plainWidth = width else width = cast.plainWidth end
	if not width then count = nil end
	for i, tick in ipairs(cast.ticks) do
		local shown = count and i < count
		if shown then
			tick:ClearAllPoints()
			tick:SetPoint("CENTER", cast, "LEFT", width * (count - i) / count, 0)
		end
		tick:SetShown(shown and true or false)
	end
	cast.notch:SetShown(count and true or false)
end

function Halo:StopCast()
	self.cast:SetScript("OnUpdate", nil)
	self.cast:Hide()
end

-- Showing and hiding --------------------------------------------------------

function Halo:SetShown(shown)
	local t = Stoa.TRANSITION
	local seconds = shown and (t and t.into or FADE_IN) or (t and t.out or FADE_OUT)
	UI.fade(self.frame, shown and 1 or 0, seconds)
	-- The resting arcs trade places with the Halo.
	if self.rest then UI.fade(self.rest, shown and 0 or REST_ARCS, seconds) end
	if self.target then self.target:SetAlpha(self:TargetAlpha()) end
end

-- The plaque: dimmed for a dead target, and (Settings: Fade frames out of
-- combat) resting faint out of a fight until the mouse is over it.
function Halo:TargetAlpha(dead)
	if dead == nil then
		dead = UnitIsDead("target")
		if Stoa:IsSecret(dead) then dead = false end
	end
	-- Docked it is part of the console, which doesn't fade.
	local docked = self.target and self.target.plaque.docked
	-- Matte: the docked block is one piece with the tab beside the
	-- medallion, so a dead target dims its words and bar, not the block.
	local solid = docked and UI.matte()
	local alpha = dead and not solid and 0.6 or 1
	if self.target and self.target.hp then
		local words = dead and solid and 0.45 or 1
		for _, part in ipairs({ self.target.caption, self.target.cue, self.target.name, self.target.hp }) do
			part:SetAlpha(words)
		end
	end
	local console = Stoa.modules.Grimoire
	if console and console.UpdateTargetCone then console:UpdateTargetCone(dead) end
	if self.db.restFade and not docked and Stoa:GetState() ~= Stoa.STATE_COMBAT
		and not (self.target and self.target:IsMouseOver()) then
		alpha = alpha * REST_FADE
	end
	return alpha
end

-- Two faint arcs in the Halo's place while it rests: the same health and
-- power, nothing else. On its own frame, so the Halo's fade doesn't take
-- them with it.
function Halo:BuildRest()
	local rest = CreateFrame("Frame", "StoaHaloRest", UIParent)
	rest:SetAllPoints(self.frame)
	rest:SetScale(self.db.scale)
	rest:SetFrameStrata("LOW")
	rest:EnableMouse(false)
	if self:Rail() then
		rest.health = railBar(rest, "health", 1)
		rest.mana = railBar(rest, "mana", 2)
	elseif self:Line() then
		rest.health = lineBar(rest, "health", true)
		rest.mana = lineBar(rest, "mana")
	else
		rest.health = arc(rest, "Left", "health")
		rest.health:SetPoint("LEFT")
		rest.mana = arc(rest, "Right", "mana")
		rest.mana:SetPoint("RIGHT")
	end
	rest:SetAlpha(Stoa:GetState() == Stoa.STATE_COMBAT and 0 or REST_ARCS)
	self.rest = rest
	UI.applyTheme()
	-- Built after the power arc left the theme's passes: follow it.
	if self.powerOwn then
		UI.unpaint(rest.mana)
		self.powerToken = nil
		self:UpdatePower()
	end
end

-- Blizzard frames that repeat what the seal and Halo show.
-- The game hands some of these back to the screen itself: Edit Mode puts
-- the cast bar on the screen again whenever a layout is applied (a fresh
-- profile, a layout switch), which left two cast bars. So each frame is
-- watched and put away again when that happens.
local function putAway(blizzard)
	if blizzard:GetParent() ~= UI.hidden then blizzard:SetParent(UI.hidden) end
end

local function hideBlizzard(frames)
	return function()
		for _, blizzard in ipairs(frames) do
			if blizzard then
				putAway(blizzard)
				if not blizzard.stoaPutAway then
					blizzard.stoaPutAway = true
					hooksecurefunc(blizzard, "SetParent", function(frame, parent)
						if parent == UI.hidden then return end
						Stoa:AfterCombat(function() xpcall(putAway, Stoa.catch, frame) end)
					end)
				end
			end
		end
	end
end

-- The game's totem bar is a child of the player frame, so hiding that
-- would take a Shaman's totems with it. It moves under the Halo instead,
-- where the game can still lay it out.
function Halo:KeepTotems()
	local totems = TotemFrame
	if not totems or self.totemsKept then return end
	local _, classFile = UnitClass("player")
	if classFile ~= "SHAMAN" then return end
	self.totemsKept = true
	totems:SetParent(UIParent)
	local function place()
		if InCombatLockdown and InCombatLockdown() then return end
		local _, relativeTo = totems:GetPoint(1)
		if relativeTo == self.frame then return end
		totems:ClearAllPoints()
		totems:SetPoint("TOP", self.frame, "BOTTOM", 0, -8)
	end
	place()
	Stoa:On("PLAYER_TOTEM_UPDATE", place)
	Stoa:On("STOA_STATE_CHANGED", place)
end

-- Lifecycle -----------------------------------------------------------------

function Halo:OnEnable()
	addTicks(15407, 3) -- Mind Flay
	-- The party strips and the target without a panel belong to Slim and
	-- Minimal; Full keeps the cards and the plaque. Both were on for
	-- everyone for a while and saved that way, so once per character they
	-- are set from the console in use: on for Slim or no console, else off.
	if not Stoa.char.stripsByConsole then
		Stoa.char.stripsByConsole = true
		local console, party = Stoa.modules.Grimoire, Stoa.modules.Party
		local small = console and (not Stoa:IsModuleEnabled("Grimoire") or (console.db and console.db.slim)) and true or false
		self.db.targetStrip = small
		if party and party.db then party.db.strips = small end
	end
	self:Build()
	if self.db.restArcs then self:BuildRest() end

	self:UpdateHealth()
	self:UpdatePower()
	self:UpdateSignature()
	self:UpdateTarget()
	self.frame:SetAlpha(Stoa:GetState() == Stoa.STATE_COMBAT and 1 or 0)

	if self.db.hidePlayerFrame then
		Stoa:AfterCombat(function()
			xpcall(hideBlizzard({ PlayerFrame, PlayerCastingBarFrame }), Stoa.catch)
			xpcall(function() self:KeepTotems() end, Stoa.catch)
		end)
	end
	if self.db.hideTargetFrame and not (Stoa.Conflicts and Stoa.Conflicts:SteppedAside("Target")) then
		Stoa:AfterCombat(function()
			-- Blizzard's focus frame goes only when STOA shows the focus.
			xpcall(hideBlizzard(self.db.focusFrame and { TargetFrame, FocusFrame } or { TargetFrame }), Stoa.catch)
		end)
	end

	Stoa:On("STOA_STATE_CHANGED", function(state)
		self:SetShown(state == Stoa.STATE_COMBAT)
		self:UpdateReminders()
	end)
	Stoa:On("STOA_ROLE_CHANGED", function()
		self:PlaceCast()
		self:UpdateSignature()
		self:UpdateReminders()
	end)
	Stoa:OnUnit("UNIT_DISPLAYPOWER", { "player", "target" }, function(unit)
		if unit == "player" then self:UpdatePower() end
		if unit == "target" then self:UpdateTargetPower() end
	end)
	Stoa:On("STOA_THEME_CHANGED", function()
		self.powerToken = nil
		self.healthToken = nil
		self:UpdatePower()
		self:UpdateHealth()
		self:UpdateTarget()
		-- The seat's tone is a theme colour too; false matches no tone,
		-- so it is painted again.
		self.seatToken = false
		self:SeatMood()
	end)
	Stoa:OnUnit("UNIT_AURA", { "player", "target" }, function(unit)
		if unit == "player" then self:UpdateReminders() end
		if unit == "target" then self:UpdateTargetAuras() end
	end)
	Stoa:On("PLAYER_ENTERING_WORLD", function()
		self:UpdateHealth()
		self:UpdatePower()
		self:UpdateSignature()
		self:UpdateReminders()
	end)
	Stoa:On("SPELLS_CHANGED", function() self:UpdateSignature() end)
	Stoa:On("SPELL_UPDATE_COOLDOWN", function() self:UpdateCooldown() end)

	Stoa:OnUnit("UNIT_HEALTH", { "player", "target" }, function(unit)
		if unit == "player" then self:UpdateHealth() end
		if unit == "target" then self:UpdateTarget() end
	end)
	Stoa:OnUnit("UNIT_MAXHEALTH", { "player", "target" }, function(unit)
		if unit == "player" then self:UpdateHealth() end
	end)
	if self.shield then
		Stoa:OnUnit("UNIT_ABSORB_AMOUNT_CHANGED", { "player" }, function(unit)
			if unit == "player" then self.shield:Update("player", true) end
		end)
		for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
			Stoa:On(event, function() self.shield:Update("player") end)
		end
		-- A fresh shield on you (any absorb: Power Word: Shield, an Aegis,
		-- a Ward, a Barrier) is the gauge's new top, even in a fight.
		-- The classic ones are known by the game's own names for them, in
		-- any language; in English the words catch the rest.
		local ABSORB = Stoa.english and { "Shield", "Barrier", "Ward", "Aegis" } or {}
		local shields
		local function absorbing(aura)
			local id = aura and aura.spellId
			if not id or Stoa:IsSecret(id) then return false end
			local name = Stoa.Spells and Stoa.Spells.name(id)
			if type(name) ~= "string" then return false end
			if not shields then
				shields = {}
				for _, spell in ipairs({
					{ 17, "Power Word: Shield" }, { 11426, "Ice Barrier" }, { 1463, "Mana Shield" }, { 543, "Fire Ward" },
					{ 6143, "Frost Ward" }, { 6229, "Shadow Ward" }, { 7812, "Sacrifice" },
				}) do
					shields[Stoa.Spells.localName(spell[1], spell[2])] = true
				end
			end
			if shields[name] then return true end
			for _, word in ipairs(ABSORB) do
				if name:find(word, 1, true) then return true end
			end
			return false
		end
		-- In a fight the game can hide the whole list (a secret), so any
		-- read of it is guarded and a hidden list is simply skipped.
		local function freshShield(info)
			if Stoa:IsSecret(info) or type(info) ~= "table" then return false end
			local added = info.addedAuras
			if Stoa:IsSecret(added) or type(added) ~= "table" then return false end
			for _, aura in ipairs(added) do
				if not Stoa:IsSecret(aura) and absorbing(aura) then return true end
			end
			return false
		end
		Stoa:OnUnit("UNIT_AURA", { "player" }, function(unit, info)
			local ok, yes = pcall(freshShield, info)
			if ok and yes then self.shield:Remeasure("player") end
		end)
		-- Your own shield cast lands on you when you target yourself, an
		-- enemy or nobody: the hidden list can't tell, the cast can.
		local plain = function(v) return Stoa.safe.plain(v) end
		Stoa:OnUnit("UNIT_SPELLCAST_SUCCEEDED", { "player" }, function(_, _, spellID)
			if not spellID or Stoa:IsSecret(spellID) or not absorbing({ spellId = spellID }) then return end
			local onYou = not UnitExists("target") or plain(UnitIsUnit("target", "player"))
				or (UnitCanAssist and plain(UnitCanAssist("player", "target")) == false)
			if onYou then self.shield:Remeasure("player") end
		end)
	end
	Stoa:OnUnit("UNIT_POWER_UPDATE", { "player", "target" }, function(unit)
		if unit == "player" then self:UpdatePower() end
		if unit == "target" then self:UpdateTargetPower() end
	end)
	Stoa:OnUnit("UNIT_MAXPOWER", { "player", "target" }, function(unit)
		if unit == "player" then self:UpdatePower() end
		if unit == "target" then self:UpdateTargetPower() end
	end)
	Stoa:On("PLAYER_TARGET_CHANGED", function()
		self:UpdateTarget()
		self:UpdateTargetCast()
	end)
	Stoa:On("RAID_TARGET_UPDATE", function() self:UpdateTargetMark() end)
	-- A PvP flag going up or down, yours or the target's.
	Stoa:OnUnit("UNIT_FACTION", { "player", "target" }, function() self:UpdateTarget() end)
	-- A creature not yet seen this session has no name until the game has
	-- looked it up, a moment after targeting; fill it in when it arrives.
	Stoa:OnUnit("UNIT_NAME_UPDATE", { "target" }, function(unit)
		if unit == "target" then self:UpdateTarget() end
	end)
	Stoa:On("UNIT_THREAT_SITUATION_UPDATE", function()
		self:UpdateThreat()
		self:SeatThreat()
	end)
	Stoa:On("PLAYER_REGEN_ENABLED", function() self:SeatThreat() end)
	Stoa:On("STOA_FORM_LOOK", function(look) self:SeatForm(look) end)
	self:SeatForm(Stoa.Forms and Stoa.Forms.look)
	for _, event in ipairs({ "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do
		Stoa:On(event, function() self:SeatMood() end)
	end
	Stoa:OnUnit("UNIT_THREAT_LIST_UPDATE", { "target" }, function() self:UpdateThreat() end)

	local function onCast(channel)
		return function(unit)
			if unit == "player" then self:StartCast(channel) end
			if unit == "target" then self:StartTargetCast(channel) end
		end
	end
	-- A stop, fail or interrupt can belong to another cast than the one on
	-- the bar: pressing a spell while one is casting fails that press, and
	-- the game says so. Blizzard's bar checks the cast's ID; this asks the
	-- game what is casting now and keeps the bar while it is.
	local function onStop(unit)
		if unit == "target" then return self:UpdateTargetCast() end
		if unit ~= "player" then return end
		-- A hidden name still means something is casting.
		local function busy(info)
			local name = info("player")
			return Stoa:IsSecret(name) or name ~= nil
		end
		if busy(UnitCastingInfo) or busy(UnitChannelInfo) then return end
		self:StopCast()
	end
	Stoa:OnUnit("UNIT_SPELLCAST_START", { "player", "target" }, onCast(false))
	Stoa:OnUnit("UNIT_SPELLCAST_DELAYED", { "player", "target" }, onCast(false))
	Stoa:OnUnit("UNIT_SPELLCAST_CHANNEL_START", { "player", "target" }, onCast(true))
	Stoa:OnUnit("UNIT_SPELLCAST_CHANNEL_UPDATE", { "player", "target" }, onCast(true))
	Stoa:OnUnit("UNIT_SPELLCAST_STOP", { "player", "target" }, onStop)
	Stoa:OnUnit("UNIT_SPELLCAST_FAILED", { "player", "target" }, onStop)
	Stoa:OnUnit("UNIT_SPELLCAST_INTERRUPTED", { "player", "target" }, onStop)
	Stoa:OnUnit("UNIT_SPELLCAST_CHANNEL_STOP", { "player", "target" }, onStop)
end
