-- Stoa: the Grimoire console, the world state.
-- A full-width ink panel along the bottom of the screen. Your portrait seal
-- rises out of its centre with health and mana either side; the left page
-- holds margin notes, the right page your fellowship and who is online.
-- In combat it folds to a thin spine.
--
-- The console sits on the BACKGROUND strata so Blizzard's action bars,
-- placed in its centre with Edit Mode, draw on top of it. Housing.lua moves
-- chat onto the left page.
local _, ns = ...
local Stoa = ns.Stoa

local Console = Stoa:NewModule("Grimoire", {
	height = 150,
	-- The old four slots, read once to make the shelf (Console:Shelf),
	-- which then holds the right side's cards in order.
	slot1 = "ready",
	slot2 = "journey",
	slot3 = "company",
	slot4 = "empty",
	-- The slim console: one plain line, with the pages on a card that
	-- opens over the readouts.
	slim = false,
	houseChat = true,
	hideBarArt = true,
	houseMenu = true,
	art = true,
	-- Quiet mana play on the mana bar, as on the Halo.
	manaRule = true,
	castCost = true,
	formMana = true,
	-- Faint lines between the console's sections.
	dividers = true,
	-- On a mount, the console folds to a travel line (Riding.lua).
	riding = true,
	-- The console's gold follows the game's time of day.
	daylight = true,
})

local SPINE_HEIGHT = 22
local SLIM_HEIGHT = 44
local SLIM_SEAL = 36
local ARCH_SIZE = 220
-- The matte console's arch: a boss just wider than the portrait's recess.
-- Matte has no arch: the bezel stands half out of the shell on its own
-- round body, like a thumbstick, centred MATTE_SEAL_Y above the top edge.
-- The body runs a few units past the bezel's rim, so the rim's shadow
-- falls on solid shell and not as a see-through band over the world.
local MATTE_ARCH = 116
-- The matte seal: a little smaller than the plain one and set higher, so
-- its bezel ends above the bars' well. The bezel's texture is drawn
-- BEZEL_SCALE times the portrait's width (128 for the 76 it was drawn at).
local MATTE_SEAL, MATTE_SEAL_Y = 68, 20
-- Matte: the shield sits in a socket left of the bezel, at the head of the
-- health row, and the class mark in one on the right, at the head of mana.
-- From the portrait's centre.
local CREST_SOCKET_MARK, CREST_SOCKET_X, CREST_SOCKET_Y = 18, 68, -32 - MATTE_SEAL_Y
local BEZEL_SCALE = 128 / 76
-- Matte: health and mana sit down in the shell either side of the bezel,
-- as in the leather, over the bars' well: RESOURCE_OUT from the console's
-- centre and RESOURCE_DROP under its rim, each bar in a thin slot.
local MATTE_RESOURCE_W, MATTE_RESOURCE_OUT, MATTE_RESOURCE_DROP = 170, 94, -32
-- A tab always stands on the rim beside the dial, a quarter lower than
-- it, with a cone for the target's portrait (BuildTargetCone; art from
-- Tools/art/matte_dock.py). The docked target starts under the tab's
-- rounded corner and runs on from it, its words just past the cone.
local MATTE_TAB_W, MATTE_TAB_H, MATTE_TAB_END = 128, 59, 122
local CONE_X, CONE_Y, CONE_R = 86, 28, 17
Console.MATTE_DOCK_X = MATTE_TAB_END - 16
Console.MATTE_DOCK_TEXT = 18
local SEAL_SIZE = 76
local ART_SEAL_SIZE = 110

-- The leather panel art: a repeating leather tile for the panel, a gold
-- top edge along it, and the medallion around the seal, all cut from one
-- painting and drawn at one scale so the medallion's flares run straight
-- into the edge's lines. Texel sizes below are in the painting's pixels;
-- the top of the panel is texel 37 of the edge strip and 257 of the
-- medallion, and the leather starts 17 texels down, under the gold lines.
-- Tools/art/console_cut.py cuts the edge and medallion from the painting
-- (Tools/art/source/console-basis-flourish.png, cut with ring 124, width
-- 1024 and "frame") and prints these rows.
local ART_HEIGHT = 176
local ART_SCALE = 0.556
Console.ART_SCALE = ART_SCALE
-- The leather tile (Tools/art/leather_tile.py) is drawn one texel per screen
-- pixel, so its grain stays sharp at any UI scale.
local LEATHER_W, LEATHER_H = 2048, 512
local EDGE_H, EDGE_TOP, LEATHER_TOP = 64, 36, 10
local MEDALLION_WIDTH, MEDALLION_LINE = 1024, 257
-- The ring's centre row in the medallion texture; the seal sits on it.
local MEDALLION_CENTRE = 267.6
local MEDALLION_SCALE = ART_SCALE
-- The structure the sections sit in: a cornice under the trim line, a
-- plinth along the foot, and between them a recessed bay for each section
-- (ClassicBay, sliced), with the bare wall left standing as a pier between
-- neighbours. The course is 256x16 texels: twelve rows of moulding and
-- four of thrown shadow.
-- Classic's measures, in one table: the chunk is near its 200 locals.
local CLASSIC = {
	COURSE_W = 256,
	COURSE_H = 16,
	CORNICE_TOP = -5,
	PLINTH = 8,
	BAY_TOP = -19,
	BAY_BOTTOM = 13,
	BAY_PAD = 12,
	PIER = 16,
	END = 18,
	BUTTRESS = 14,
	BUTTRESS_RISE = 16,
	BUTTRESS_CAP = 4,
	GATE_W = 310,
	GATE_H = 62,
	GATE_SINK = 3,
	WALK_W = 233,
	WALK_H = 116.5,
	WALK_LINE = 2.4,
	GATEHOUSE_W = 364.5,
	GATEHOUSE_H = 182.3,
	GATEHOUSE_DROP = 52,
	JAMB = 12,
	JAMB_LAP = 10,
	WINDOW_TOP = -5,
	PANEL_SLICE = 15,
	PANEL_TOP = -11,
	PANEL_BOTTOM = 8,
	PANEL_PAD = 16,
	PILASTER_W = 14,
	FILL_MIN = 40,
	FILLERS = 4,
	PILASTERS = 9,
	LEDGES = 3,
	LEDGE_H = 5,
	LEDGE_DROP = 3,
	LEDGE_INSET = 8,
	COLUMNS = 5,
	ARCH_W = 512,
	POST = 32,
	POST_SINK = 3,
	GAUGE_W = 170,
	GAUGE_H = 12,
	GAUGE_Y = -38,
	GAUGE_SINK = 9,
	PLAQUE_W = 64,
	PLAQUE_H = 48,
	PLAQUE_GAP = 8,
	LINTEL = 6,
	-- Basalt: the crown's foot below the top line, and the coloured line
	-- along the foot of each plate (chat, At a glance, the bars, then the
	-- page columns in order).
	CROWN_SINK = 3,
	FOOT_H = 12,
	FOOT_GLOW = 10,
	FEET = {
		{ 0.42, 0.49, 0.56 }, { 0.45, 0.72, 0.86 }, { 0.42, 0.49, 0.56 },
		{ 0.62, 0.45, 0.86 }, { 0.86, 0.68, 0.32 }, { 0.45, 0.72, 0.86 }, { 0.42, 0.74, 0.48 }, { 0.82, 0.45, 0.45 },
	},
}
-- The features that give the wall its levels, where the wall has them
-- painted (classic_cut.py): the gatehouse parapet over health and mana, a turret at each end, in two
-- mirrored halves that meet behind the arch; a window round At a glance
-- and each page (jambs in the piers, an arched head under the trim line, a
-- sill on the plinth); and a pilaster on each pier between two plain bays.
-- The outermost recesses stop this short of the screen's edges.
-- Seen from above (where painted): the rampart's top runs along the
-- console, its brass line on the console's top edge, repeating every
-- WALK_W; the texture is WALK_H tall and the line stands LINE over its
-- foot. The gatehouse stands on it over the portrait, GATEHOUSE_W across
-- and _H tall, its foot on the row of the portrait's centre (the arch's
-- ring draws the opening's lower half).
-- The window's texture is 512 across: a jamb in each outer eighth. A jamb
-- stands JAMB wide in its pier and laps LAP over the opening.
-- The window is painted deep, its reveals stepping back into the dark:
-- each side's run (surround and reveal) is JAMB + LAP wide.
-- Where painted, chat and the bars sit in a sunken panel (a stone frame
-- round a dark face), sliced so the frame keeps its width; it stands from
-- under the cornice to the plinth and pads its content a little more.
-- A gap between bays this much wider than its pier is built up: a blind
-- panel with a pilaster each side, so no stretch of wall stands bare.
-- The ledges under the rows of buttons on the bars' board.
-- The most page columns the right side holds (the slots and This week).
local CLASSIC_FILES = {
	stone = { tile = "ClassicStone", tileW = 256, tileH = 256, edge = "ClassicStoneEdge", medallion = "ClassicStoneArch", centre = 264.5, course = "ClassicStoneCourse",
		window = "ClassicStoneWindow", pilaster = "ClassicStonePilaster", panel = "ClassicStonePanel",
		walkway = "ClassicStoneWalkway", gatehouse = "ClassicStoneGatehouse" },
	-- Iron and slate: slate wall, a riveted iron rail for the cornice, each
	-- bay a recessed panel in a bevelled iron frame.
	basalt = { tile = "ClassicBasalt", tileW = 512, tileH = 512, medallion = "ClassicBasaltArch", centre = 264.5, course = "ClassicBasaltCourse",
		panel = "ClassicBasaltPanel", panelSlice = 14, allPanels = true,
		-- The rail stands railH tall, a repeat every railW; no plinth; a
		-- joint block on the rail where two panels meet; a badge under the
		-- level.
		railH = 26, railW = 208, railTop = 16, joint = "ClassicBasaltJoint", jointW = 208, badge = "ClassicBasaltBadge" },
	-- Forge, gilded: dark stone, each bay in the gilded panel, the gold-
	-- edged rim along the top rising in wings at the centre (ForgeWing, a
	-- half: mirrored for the right); no cornice or plinth of its own.
	gilded = { tile = "ClassicBasalt", tileW = 512, tileH = 512, centre = 264.5, course = "ClassicBasaltCourse", noCourse = true,
		panel = "ForgePanel", panelSlice = 16, allPanels = true, wing = "ForgeWing" },
	timber = { tile = "ClassicTimber", tileW = 1024, tileH = 256, edge = "ClassicTimberEdge", medallion = "ClassicTimberArch", centre = 257.3, post = "ClassicTimberPost", course = "ClassicTimberCourse" },
}
-- Forge, riveted: the iron rail and joints, each window a screwed slate plate.
-- Chat sits in the kit's chat frame, the console's left end: its
-- crenellated top risen to the rail, sliced at the margins it was cut with.
-- The slate is darkened near black; every other bay a dark well in the
-- chat frame's iron edge.
CLASSIC_FILES.riveted = setmetatable({ panel = "ForgeRivetWell", panelSlice = 21, tint = { 0.2, 0.2, 0.22 }, course = "ForgeRivetRail", railW = 712,
	chat = "ForgeRivetChat", chatSlice = { 55, 45, 18, 13 }, chatRise = 30 }, { __index = CLASSIC_FILES.basalt })
-- How far either side of centre the medallion's shoulders reach.
local FOLD_SECONDS = 0.3
local MAX_NOTES = 4
local NOTE_SECONDS = 30

local UI = Stoa.UI
local paint, circle, line, text, caption, bar = UI.paint, UI.circle, UI.line, UI.text, UI.caption, UI.bar
local setUnitBar, classColor = UI.setUnitBar, UI.classColor

-- Build ---------------------------------------------------------------------

-- The slim console is always plain: the leather is cut for the full height.
function Console:Art()
	return self.db.art and not self.db.slim and not self:Matte() and not self:Slate()
end

function Console:Matte()
	return UI.matte()
end

function Console:Slate()
	return UI.slate()
end

function Console:Build()
	local db = self.db
	local space = Stoa.space
	local slim = db.slim
	-- The slim console has no arch, so its top line runs straight across.
	local matte = self:Matte()
	local archSize = matte and MATTE_ARCH or ARCH_SIZE
	local archY = matte and MATTE_SEAL_Y or 0
	-- Where the arch's circle crosses the top edge.
	local archGap = slim and 0 or math.sqrt((archSize / 2) ^ 2 - archY ^ 2)

	local frame = CreateFrame("Frame", "StoaConsole", UIParent)
	frame:SetFrameStrata("BACKGROUND")
	frame:SetPoint("BOTTOMLEFT")
	frame:SetPoint("BOTTOMRIGHT")
	frame:SetHeight(self:OpenHeight())
	self.frame = frame

	-- Ink panel and its top hairlines. The top line is split around the arch
	-- so it doesn't cut across it.
	local bg = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
	bg:SetAllPoints()
	paint(bg, "panel")

	local leftEdge = line(frame)
	leftEdge:SetPoint("TOPLEFT")
	leftEdge:SetPoint("TOPRIGHT", frame, "TOP", -archGap, 0)
	local rightEdge = line(frame)
	rightEdge:SetPoint("TOPRIGHT")
	-- Matte: the right half starts past the tab beside the dial.
	rightEdge:SetPoint("TOPLEFT", frame, "TOP", matte and not slim and MATTE_TAB_END or archGap, 0)
	local inner = line(frame, "hairline", 0.1)
	inner:SetPoint("TOPLEFT", 0, -5)
	inner:SetPoint("TOPRIGHT", 0, -5)

	-- The arch: a hairline circle behind a panel circle, both centred on the
	-- console's top edge; the panel hides their lower halves.
	local archRing = circle(frame, "BACKGROUND", -8, archSize + 2, "hairline")
	archRing:SetPoint("CENTER", frame, "TOP", 0, archY)
	local arch = circle(frame, "BACKGROUND", -7, archSize, "panel")
	arch:SetPoint("CENTER", frame, "TOP", 0, archY)

	-- When folded the arch fades away and this hairline closes the gap, so the
	-- spine reads as one clean line.
	local bridge = line(frame)
	bridge:SetPoint("TOPLEFT", leftEdge, "TOPRIGHT")
	bridge:SetPoint("TOPRIGHT", rightEdge, "TOPLEFT")
	bridge:SetAlpha(0)
	self.archParts = { archRing, arch }
	self.bridge = bridge
	-- Parts drawn only while the console is folded, when the art is on.
	self.flatParts = {}

	if slim then
		archRing:Hide()
		arch:Hide()
		inner:Hide()
		self.archParts = {}
	end

	if self:Art() then
		-- The leather panel replaces the drawn panel, lines and arch while
		-- open; folded, the drawn spine takes over again.
		archRing:Hide()
		arch:Hide()
		self.archParts = self:BuildArt(frame)
		self.flatParts = { bg, leftEdge, rightEdge, inner }
	elseif self:Matte() then
		self:BuildMatte(frame, bg, { leftEdge, rightEdge, archRing }, inner, arch, archSize, archY)
	elseif self:Slate() then
		self:BuildSlate(frame, { bg, leftEdge, rightEdge, inner, archRing, arch, bridge })
	end

	if matte and not slim then self:BuildTargetCone(frame) end
	self:BuildSeal(frame)
	self:BuildNotes(frame, space)
	self:BuildFellowship(frame, space)
	if slim then self:BuildSlim(frame) else self:BuildDividers(frame) end

	UI.applyTheme()
	Stoa:On("STOA_THEME_CHANGED", function()
		self:UpdateSeal()
		self:UpdateFellowship()
	end)
end

-- Where the pages start: below the leather's gold top border when it's on.
function Console:PageInset()
	if self:Art() then return Stoa.space.xxl, -26, 20 end
	return Stoa.space.xxl, -Stoa.space.xl, 20
end

-- The console's height when open.
-- Slate's cards stand a line taller than the well, so Journey keeps its
-- quest and trainer lines under the pace row with air beneath them.
local SLATE_TALLER = 20
function Console:OpenHeight()
	if self.db.slim then return SLIM_HEIGHT end
	if self:Art() then return ART_HEIGHT end
	return self.db.height + (self:Slate() and SLATE_TALLER or 0)
end

-- Slate: no slab along the bottom. Full is the console's zones (chat, At
-- a glance, the bars, each page) as separate rounded cards standing over
-- the world, placed by PlaceDividers and fading with the pages; Slim is
-- one rounded bar lifted off the screen's edges. Both are flat: the
-- panel colour and a fine light edge, in the card pieces every STOA card
-- wears, so Slate adds no art.
-- Only a breath of light at the edge: the cards are shaped by their fill
-- and shadow, not an outline (a brighter line read as white over the world).
local SLATE_EDGE = 0.045
-- A soft drop shadow under each card (Tools/art/slate_shadow.py), so it
-- stands over bright ground without a dark ring round it: laid
-- SLATE_SHADOW out from the card and SLATE_DROP lower.
local SLATE_SHADOW, SLATE_SHADOW_A, SLATE_DROP, SLATE_SHADOW_SLICE = 22, 0.45, 6, 28
local SLATE_INSET, SLATE_LIFT = 10, 6
-- Slate's matte finish (UI.slateMatte): each card is the target plaque's
-- twin: its fill strength and edge, no shadow and no lit top.
local SLATE_MATTE = { fill = 0.97, edge = 0.06 }
-- Matte's caption tab: a card with a heading (At a glance, the pages)
-- starts lower, at tabTop, and its heading stands in a small tab rising
-- `tall` over that top edge, `pad` either side of the words.
local SLATE_TAB = { top = -36, tall = 17, pad = 9 }

-- The portrait stands a little higher, clear of the bars' card.
local SLATE_SEAL_Y = 14
-- Slate, full: the medallion is a card of your own over the bars' card,
-- like the others: your portrait flat at its left with your level, your
-- name and class, then health and mana as thin bars with their numbers,
-- and your shield and class mark at its right end while they show.
local YOU_W, YOU_H, YOU_Y = 360, 50, -9
-- The portrait stands in the middle, a little taller than the card, with
-- health on its left wing and mana on its right.
local YOU_SEAL, YOU_PAD, YOU_GAP = 60, 12, 12
local YOU_VALUE_W, YOU_CREST = 34, 18
local YOU_BAR_H, YOU_BAR_APART = 4, 8
-- For pieces pinned to the screen beside the card (the form chips): its
-- size and its centre's height over the console's top edge.
Console.YOU_CARD = { width = YOU_W, height = YOU_H, y = YOU_Y }

local function slatePlate(owner, layer)
	local fill = UI.sliced(owner, layer or "BACKGROUND", "CardFill.tga")
	local edge = UI.sliced(owner, layer or "BACKGROUND", "CardEdge.tga")
	if not fill then
		fill = owner:CreateTexture(nil, layer or "BACKGROUND")
		fill:SetAllPoints()
		fill:SetColorTexture(1, 1, 1)
	end
	fill:SetDrawLayer(layer or "BACKGROUND", -3)
	UI.tint(fill, "panel")
	-- A tint waits for the next theme pass, and a card made later (At a
	-- glance shows once its numbers are in) would stay white till then.
	fill:SetVertexColor(Stoa:Color("panel"))
	-- The matte finish: the plaque's fill strength and edge, unlit, with
	-- no shadow.
	local matte = UI.slateMatte()
	if matte then
		UI.tint(fill, "panel", SLATE_MATTE.fill)
		local r, g, b = Stoa:Color("panel")
		fill:SetVertexColor(r, g, b, SLATE_MATTE.fill)
	end
	local edgeAlpha = matte and SLATE_MATTE.edge or SLATE_EDGE
	if edge then
		edge:SetDrawLayer(layer or "BACKGROUND", -2)
		UI.tint(edge, "text", edgeAlpha)
		local r, g, b = Stoa:Color("text")
		edge:SetVertexColor(r, g, b, edgeAlpha)
	end
	local shadow = not matte and UI.sliced(owner, layer or "BACKGROUND", "SlateShadow.tga", SLATE_SHADOW, SLATE_SHADOW_SLICE) or nil
	if shadow then
		shadow:SetDrawLayer(layer or "BACKGROUND", -4)
		shadow:SetVertexColor(1, 1, 1, SLATE_SHADOW_A)
		shadow.stoaOutset, shadow.stoaDrop = SLATE_SHADOW, SLATE_DROP
		shadow:ClearAllPoints()
		shadow:SetPoint("TOPLEFT", -SLATE_SHADOW, SLATE_SHADOW - SLATE_DROP)
		shadow:SetPoint("BOTTOMRIGHT", SLATE_SHADOW, -SLATE_SHADOW - SLATE_DROP)
	end
	-- Follows the fill wherever the card is placed. Matte is unlit: its
	-- ledge's catch takes the light's place, and the lip is a part placed
	-- with the card (its stoaDrop).
	local light = UI.topLight(owner, "text", 0.07, fill)
	local lip
	if matte then
		local catch
		lip, catch = UI.ledge(owner, fill, layer)
		light = catch or light
	end
	return fill, edge, shadow, light, lip
end

-- Other modules' cards on the console (the pet's) wear the same plate.
Console.SlatePlate = slatePlate

function Console:BuildSlate(frame, drawn)
	for _, part in ipairs(drawn) do
		UI.unpaint(part)
		part:Hide()
	end
	self.archParts = {}
	if self.db.slim then
		-- One rounded bar, off the screen's edges. It stays through a
		-- fight, folded to the spine's height.
		frame:ClearAllPoints()
		frame:SetPoint("BOTTOMLEFT", SLATE_INSET, SLATE_LIFT)
		frame:SetPoint("BOTTOMRIGHT", -SLATE_INSET, SLATE_LIFT)
		slatePlate(frame)
		return
	end
	-- Up to four zone cards and one per page column, made as they're needed.
	self.wells = {}
	-- Matte: cards with a heading start lower, under its tab (TabCaption).
	self.tabbed = UI.slateMatte() or nil
	self.slateCard = function(i)
		local well = self.wells[i]
		if well then return well end
		-- On a frame of its own, which fades with the pages: a texture's
		-- alpha is its colour's, so fading the parts themselves set the
		-- faint edge and the shadow to full strength (a white outline).
		local holder = CreateFrame("Frame", nil, frame)
		holder:SetAllPoints(frame)
		holder:SetFrameLevel(frame:GetFrameLevel())
		local fill, edge, shadow, light, lip = slatePlate(holder)
		-- (No shadow under Matte: its lip takes the slot.)
		well = { fill, edge, shadow or lip, shadow and lip or nil }
		well.light = light
		for _, part in ipairs(well) do
			part:ClearAllPoints()
			part:Hide()
		end
		if light then light:Hide() end
		self:AddPage(holder)
		self.wells[i] = well
		return well
	end
end

-- The matte console: the drawn panel made near solid, a grain over it one
-- texel to the pixel, a little light along the top and quiet edges, as one
-- moulded piece of black hardware. Uses the plain console's layout.
-- Matte: the tab beside the dial and the cone set in it. The cone is dark
-- and empty until you have a target, then holds its portrait, wherever the
-- target's own plaque is showing. It fades with the arch when the console
-- folds.
-- `mirror` builds the same tab on the dial's left (the pet's, Pet.lua).
function Console:BuildCone(frame, mirror)
	local holder = CreateFrame("Frame", nil, frame)
	holder:SetSize(MATTE_TAB_W, MATTE_TAB_H)
	holder:SetPoint(mirror and "BOTTOMRIGHT" or "BOTTOMLEFT", frame, "TOP", 0, -1)
	local tab = holder:CreateTexture(nil, "BACKGROUND")
	tab:SetTexture(UI.MEDIA .. "Textures\\MatteTab")
	tab:SetAllPoints()
	tab:SetVertexColor(Stoa:Color("panel"))
	UI.tint(tab, "panel", 1)
	-- The same faint light along its top as the docked plaque's.
	local lines = holder:CreateTexture(nil, "BACKGROUND", nil, 1)
	lines:SetTexture(UI.MEDIA .. "Textures\\MatteTabLines")
	lines:SetAllPoints()
	lines:SetVertexColor(1, 1, 1, 0.05)
	-- Unsnapped like the docked block that runs on from it.
	UI.unsnap(tab)
	UI.unsnap(lines)
	if mirror then
		tab:SetTexCoord(1, 0, 0, 1)
		lines:SetTexCoord(1, 0, 0, 1)
	end
	-- The cone stands on its own frame above the docked target block (a
	-- LOW button that starts under the cone's right edge), so the block
	-- runs on beneath the bezel and never cuts it.
	local face = CreateFrame("Frame", nil, holder)
	face:SetAllPoints()
	face:SetFrameStrata("LOW")
	face:SetFrameLevel(30)
	local size = CONE_R * 2
	local bezel = face:CreateTexture(nil, "BORDER")
	bezel:SetTexture(UI.MEDIA .. "Textures\\MatteBezel")
	bezel:SetSize(size * BEZEL_SCALE, size * BEZEL_SCALE)
	bezel:SetPoint("CENTER", holder, mirror and "BOTTOMRIGHT" or "BOTTOMLEFT", mirror and -CONE_X or CONE_X, CONE_Y + 1)
	local pit = circle(face, "BORDER", 1, size + 4)
	pit:SetColorTexture(0, 0, 0, 0.55)
	pit:SetPoint("CENTER", bezel)
	local rim = circle(face, "ARTWORK", 0, size + 3, "text")
	rim:SetPoint("CENTER", bezel)
	local portrait = face:CreateTexture(nil, "ARTWORK", nil, 1)
	portrait:SetSize(size, size)
	portrait:SetPoint("CENTER", bezel)
	local round = face:CreateMaskTexture()
	round:SetTexture(UI.CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	round:SetAllPoints(portrait)
	portrait:AddMaskTexture(round)
	table.insert(self.archParts, holder)
	return { holder = holder, portrait = portrait, rim = rim }
end

function Console:BuildTargetCone(frame)
	self.cone = self:BuildCone(frame)
	local function update() self:UpdateTargetCone() end
	Stoa:On("PLAYER_TARGET_CHANGED", update)
	Stoa:On("PLAYER_ENTERING_WORLD", update)
	Stoa:OnUnit("UNIT_PORTRAIT_UPDATE", { "target" }, update)
	update()
end

-- `dead` (from the Halo, which knows) greys the portrait out.
function Console:UpdateTargetCone(dead)
	local cone = self.cone
	if not cone then return end
	local has = UnitExists("target") and true or false
	if has and dead == nil then SetPortraitTexture(cone.portrait, "target") end
	if dead ~= nil then cone.dead = dead and true or false end
	if not has then cone.dead = false end
	cone.portrait:SetDesaturated(cone.dead or false)
	cone.portrait:SetAlpha(cone.dead and 0.5 or 1)
	cone.rim:SetAlpha(cone.dead and 0.4 or 1)
	cone.portrait:SetShown(has)
	cone.rim:SetShown(has)
end

function Console:BuildMatte(frame, bg, edges, inner, arch, archSize, archY)
	local slim = self.db.slim
	UI.unpaint(bg)
	paint(bg, "panel", 0.98)
	UI.unpaint(arch)
	paint(arch, "panel", 0.98)
	inner:Hide()
	for _, edge in ipairs(edges) do
		UI.unpaint(edge)
		paint(edge, "hairline", 0.07)
	end

	-- The top edge is rounded over, not cut: no line, only light that
	-- falls off a few units down each half of the face.
	for i = 1, 2 do
		local bevel = frame:CreateTexture(nil, "BACKGROUND", nil, -5)
		bevel:SetPoint("TOPLEFT", edges[i], "BOTTOMLEFT")
		bevel:SetPoint("TOPRIGHT", edges[i], "BOTTOMRIGHT")
		bevel:SetHeight(7)
		bevel:SetColorTexture(1, 1, 1, 1)
		UI.setGradient(bevel, { "VERTICAL", 0, 1 }, 1, 1, 1, 0.06)
	end

	local light = frame:CreateTexture(nil, "BACKGROUND", nil, -5)
	light:SetPoint("TOPLEFT")
	light:SetPoint("BOTTOMRIGHT")
	light:SetColorTexture(1, 1, 1, 1)
	-- Lit from above: the shell is a shade lighter at its top edge.
	UI.setGradient(light, { "VERTICAL", 0, 1 }, 1, 1, 1, 0.075)

	local grains = {}
	local function grain(sublevel)
		local tex = frame:CreateTexture(nil, "BACKGROUND", nil, sublevel)
		tex:SetTexture(UI.GRAIN, "REPEAT", "REPEAT")
		grains[#grains + 1] = tex
		return tex
	end
	local body = grain(-4)
	body:SetAllPoints()
	if not slim then
		-- The arch's own grain: the half of its circle above the top edge.
		local cap = grain(-4)
		cap:SetSize(archSize, archSize / 2 + archY)
		cap:SetPoint("BOTTOM", frame, "TOP")
		local round = frame:CreateMaskTexture()
		round:SetTexture(UI.CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		round:SetSize(archSize, archSize)
		round:SetPoint("CENTER", frame, "TOP", 0, archY)
		cap:AddMaskTexture(round)
		-- Fades with the arch inside its own strength (see the fold).
		cap.stoaGrainCap = true
		table.insert(self.archParts, cap)
	end
	self.grains = grains
	if not slim then self:BuildWells(frame) end

	local function tile()
		for _, tex in ipairs(grains) do UI.fitGrain(tex) end
	end
	tile()
	frame:HookScript("OnSizeChanged", tile)
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do
		Stoa:On(event, tile)
	end
	self:PaintMatte()
end

-- Wells: each of the console's zones (chat, At a glance, the bars, the
-- pages) sits in a smooth rounded recess sunk into the rough shell: a
-- darker ground, a shadow under its top lip and a lit line under its
-- bottom edge, all in one sliced piece (Tools/art/matte_parts.py) that
-- fades with the pages. Placed by PlaceDividers.
function Console:BuildWells(frame)
	self.wells = {}
	for i = 1, 4 do
		local fill = frame:CreateTexture(nil, "BACKGROUND", nil, -3)
		fill:SetTexture(UI.MEDIA .. "Textures\\MatteWell")
		if fill.SetTextureSliceMargins then
			fill:SetTextureSliceMargins(12, 12, 12, 12)
			if fill.SetTextureSliceMode and Enum and Enum.UITextureSliceMode then
				fill:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
			end
		end
		fill:Hide()
		self:AddPage(fill)
		self.wells[i] = { fill }
	end
end

-- `zones` is up to four { left, right } spans from the console's left.
local WELL_PAD, WELL_BOTTOM = 12, 8
-- The bars' well starts lower, under the bezel's foot.
local WELL_BARS, WELL_BARS_TOP = 3, -48
-- The cards stand from a little under the console's top to SLATE_BOTTOM
-- over the screen's foot. The chat's tabs stand on the chat card's top.
local SLATE_PAD, SLATE_TOP, SLATE_BOTTOM = 10, -8, 8
Console.SLATE_TOP = SLATE_TOP
-- The bars' card hugs the bars, so the portrait, health and mana stand
-- over the world above it rather than in an empty band of card. The
-- bars stand where Edit Mode puts them, so the card's top comes down to
-- leave the same air above the upper row as there is under the lower one.
local SLATE_BARS_TOP = -62
-- The air kept between two cards, and the least a card pads its content.
local SLATE_AIR, SLATE_PAD_LEAST, SLATE_AIR_LEAST = 20, 6, 10
-- Fourth slot and joined pages (one table: the file is near Lua's limit
-- of 200 locals in one function).
--   joinedPad: how much pages joined on one card pad its outer edges.
--   seamInset: the seams' air above and below.
--   place: a slot's place from the left, as players see it.
local FOURTH = { joinedPad = 16, seamInset = 16, place = { 2, 3, 4, 1 } }
function Console:PlaceWells(zones, top)
	if not self.wells then return end
	if self.bays then return self:PlaceBays(zones) end
	if self.slateCard then
		-- Zones first, then the page columns, each its own card.
		local spans = {}
		for i = 1, 3 do spans[#spans + 1] = zones[i] or false end
		for _, span in ipairs(self.columnSpans or {}) do spans[#spans + 1] = span end
		local used = {}
		-- Each card's edges first, then air between neighbours: the cards
		-- float, with the world between them, not one band.
		local rects = {}
		for i, zone in ipairs(spans) do
			if zone and zone[2] - zone[1] > 40 then
				local pad = math.min(zone.pad or SLATE_PAD, math.floor(((zone.gap or 40) - SLATE_AIR) / 2))
				pad = math.max(SLATE_PAD_LEAST, pad)
				rects[#rects + 1] = { i = i, left = zone[1] - pad, right = zone[2] + pad, from = zone[1], to = zone[2] }
			end
		end
		table.sort(rects, function(a, b) return a.left < b.left end)
		for n = 2, #rects do
			local a, b = rects[n - 1], rects[n]
			-- Where two cards are tight, the air between them thins first
			-- (to SLATE_AIR_LEAST); only then do the cards pad less, so
			-- numbers don't end up against a card's edge.
			local short = SLATE_AIR_LEAST - (b.left - a.right)
			if short > 0 then
				-- Each gives half, but never past its own content.
				a.right = math.max(a.to + SLATE_PAD_LEAST, a.right - short / 2)
				b.left = math.min(b.from - SLATE_PAD_LEAST, b.left + short / 2)
			end
		end
		-- The pages stand on one card together, a thin seam between each,
		-- rather than a card apiece.
		local seams = {}
		if self.db.joinPages ~= false then
			local joined, kept
			for _, rect in ipairs(rects) do
				if rect.i > 3 then
					if joined then
						seams[#seams + 1] = math.floor((joined.to + rect.from) / 2 + 0.5)
						joined.right, joined.to = rect.right, rect.to
					else
						joined = rect
						kept = kept or {}
						kept[#kept + 1] = rect
					end
				else
					kept = kept or {}
					kept[#kept + 1] = rect
				end
			end
			rects = kept or rects
			if joined and #seams > 0 then
				-- The joined card keeps the widest pad the pages had.
				joined.left = math.min(joined.left, joined.from - FOURTH.joinedPad)
				joined.right = math.max(joined.right, joined.to + FOURTH.joinedPad)
			end
			self.joinedAt = joined and joined.i
		else
			self.joinedAt = nil
		end
		-- The bars' card stands centred in its gaps: its neighbours draw
		-- back until the air either side is the same, at least SLATE_AIR,
		-- as far as their own content lets them. A card never reaches in
		-- towards the bars (an empty slot leaves its gap as it is), and
		-- none draws back past its full pad: the air gives way first.
		for n = 2, #rects - 1 do
			if rects[n].i == WELL_BARS then
				local a, bars, b = rects[n - 1], rects[n], rects[n + 1]
				local air = math.max(SLATE_AIR, math.min(bars.left - a.right, b.left - bars.right))
				air = math.min(air, bars.left - a.to - SLATE_PAD, b.from - SLATE_PAD - bars.right)
				a.right = math.min(a.right, bars.left - air)
				b.left = math.max(b.left, bars.right + air)
				break
			end
		end
		for _, rect in ipairs(rects) do
			local i = rect.i
			local well = self.slateCard(i)
			used[i] = true
			if i == WELL_BARS then
				-- The resting target ends where this card does (Halo.lua).
				local width = Stoa:PlainNumber(self.frame:GetWidth())
				local right = width and math.floor(rect.right + 0.5) - width / 2
				if right and right ~= self.barsCardRight then
					self.barsCardRight = right
					local halo = Stoa.modules.Halo
					if halo and halo.enabled and halo.PlaceTarget and not InCombatLockdown() then halo:PlaceTarget() end
				end
			end
			for _, part in ipairs(well) do
				local out, drop = part.stoaOutset or 0, part.stoaDrop or 0
				part:ClearAllPoints()
				part:SetPoint("TOPLEFT", self.frame, "TOPLEFT", math.floor(rect.left + 0.5) - out, (i == WELL_BARS and SLATE_BARS_TOP or (self.tabbed and (i == 2 or i > WELL_BARS)) and SLATE_TAB.top or SLATE_TOP) + out - drop)
				part:SetPoint("BOTTOMRIGHT", self.frame, "BOTTOMLEFT", math.floor(rect.right + 0.5) + out, SLATE_BOTTOM - out - drop)
			end
		end
		for i, well in pairs(self.wells) do
			for _, part in ipairs(well) do part:SetShown(used[i] == true) end
			if well.light then well.light:SetShown(used[i] == true) end
		end
		self:PlaceSeams(seams)
		return
	end
	for i, well in ipairs(self.wells) do
		local zone = zones[i]
		local on = zone and zone[2] - zone[1] > 40
		if on then
			local fill = well[1]
			fill:ClearAllPoints()
			fill:SetPoint("TOPLEFT", self.frame, "TOPLEFT", math.floor(zone[1] - WELL_PAD + 0.5), i == WELL_BARS and WELL_BARS_TOP or top + 8)
			fill:SetPoint("BOTTOMRIGHT", self.frame, "BOTTOMLEFT", math.floor(zone[2] + WELL_PAD + 0.5), WELL_BOTTOM)
		end
		for _, part in ipairs(well) do part:SetShown(on and true or false) end
	end
end

-- Classic: a bay for each zone, from under the cornice to over the plinth.
-- Neighbours grow towards each other until a pier of bare wall, PIER wide,
-- is all that stands between them.
function Console:PlaceBays(zones)
	-- Chat and the bars are plain bays; At a glance and each page column
	-- (the whole right side where the columns aren't known) are windows.
	local spans = { zones[1] or false, zones[2] or false, zones[3] or false }
	local columns = self.columnSpans
	if zones[4] and columns and #columns > 0 then
		for n = 1, math.min(CLASSIC.COLUMNS, #columns) do spans[3 + n] = columns[n] end
	else
		spans[4] = zones[4] or false
	end
	local windows, pilasters, joints = self.windows, self.pilasters or {}, self.joints or {}
	local rects, used = {}, {}
	for i, zone in ipairs(spans) do
		if zone and zone[2] - zone[1] > 40 then
			local bay = self.bays[i]
			local pad = bay and bay.stoaPanel and CLASSIC.PANEL_PAD or CLASSIC.BAY_PAD
			rects[#rects + 1] = { bay = bay, window = windows and i ~= 1 and i ~= 3, left = zone[1] - pad, right = zone[2] + pad }
		end
	end
	table.sort(rects, function(a, b) return a.left < b.left end)
	-- The ends stay on the screen, a window's jamb and all.
	local width = Stoa:PlainNumber(self.frame:GetWidth())
	if width and #rects > 0 then
		local first, last = rects[1], rects[#rects]
		first.left = math.max(first.left, CLASSIC.END + (first.window and CLASSIC.JAMB or 0))
		last.right = math.min(last.right, width - CLASSIC.END - (last.window and CLASSIC.JAMB or 0))
	end
	local stood, filled, fillers = 0, 0, self.fillers or {}
	local function stand(x)
		stood = stood + 1
		local joint = joints[stood]
		if joint then
			joint:ClearAllPoints()
			joint:SetPoint("CENTER", self.frame, "TOPLEFT", math.floor(x + 0.5), self.jointY)
			joint:Show()
		end
		local pilaster = pilasters[stood]
		if pilaster then
			x = math.floor(x + 0.5)
			pilaster:ClearAllPoints()
			pilaster:SetPoint("TOP", self.frame, "TOPLEFT", x, CLASSIC.WINDOW_TOP)
			pilaster:SetPoint("BOTTOM", self.frame, "BOTTOMLEFT", x, 0)
			pilaster:Show()
		end
	end
	for n = 2, #rects do
		local a, b = rects[n - 1], rects[n]
		-- A window's jamb is its pier; two windows stand jamb to jamb.
		local pier = (a.window and CLASSIC.JAMB or 0) + (b.window and CLASSIC.JAMB or 0)
		local plain = pier == 0
		if plain then pier = CLASSIC.PIER end
		local filler = fillers[filled + 1]
		if filler and b.left - a.right >= pier + CLASSIC.FILL_MIN + 2 * CLASSIC.PIER then
			-- Wide: a blind panel between two pilasters.
			local from = a.right + (a.window and CLASSIC.JAMB or 0) + CLASSIC.PIER
			local to = b.left - (b.window and CLASSIC.JAMB or 0) - CLASSIC.PIER
			stand(from - CLASSIC.PIER / 2)
			stand(to + CLASSIC.PIER / 2)
			filled = filled + 1
			local top, bottom = CLASSIC.BAY_TOP, CLASSIC.BAY_BOTTOM
			if filler.stoaPanel then top, bottom = CLASSIC.PANEL_TOP, CLASSIC.PANEL_BOTTOM end
			filler:ClearAllPoints()
			filler:SetPoint("TOPLEFT", self.frame, "TOPLEFT", math.floor(from + 0.5), top)
			filler:SetPoint("BOTTOMRIGHT", self.frame, "BOTTOMLEFT", math.floor(to + 0.5), bottom)
			filler:Show()
		else
			local mid = (a.right + b.left) / 2
			if plain then stand(mid) end
			a.right, b.left = mid - pier / 2, mid + pier / 2
		end
	end
	for n = filled + 1, #fillers do fillers[n]:Hide() end
	for n = stood + 1, #pilasters do pilasters[n]:Hide() end
	for n = stood + 1, #joints do joints[n]:Hide() end
	local framed, boardLeft, boardRight = 0, nil, nil
	for _, rect in ipairs(rects) do
		local bay = rect.bay
		local left, right = math.floor(rect.left + 0.5), math.floor(rect.right + 0.5)
		-- A window is painted with its own dark opening: no recess behind it.
		if not rect.window then
			used[bay] = true
			if bay == self.bays[3] then boardLeft, boardRight = left, right end
			bay:ClearAllPoints()
			local top, bottom = CLASSIC.BAY_TOP, CLASSIC.BAY_BOTTOM
			if bay.stoaPanel then top, bottom = CLASSIC.PANEL_TOP, CLASSIC.PANEL_BOTTOM end
			bay:SetPoint("TOPLEFT", self.frame, "TOPLEFT", left, top + (bay.stoaRise or 0))
			bay:SetPoint("BOTTOMRIGHT", self.frame, "BOTTOMLEFT", right, bottom)
			bay:Show()
			if bay.stoaFoot then
				bay.stoaFoot:Show()
				bay.stoaFoot.stoaGlow:Show()
			end
		end
		if rect.window then
			framed = framed + 1
			local parts = windows[framed]
			if parts then
				local edges = { left - CLASSIC.JAMB, left + CLASSIC.JAMB_LAP, right - CLASSIC.JAMB_LAP, right + CLASSIC.JAMB }
				for n, part in ipairs(parts) do
					part:ClearAllPoints()
					part:SetPoint("TOPLEFT", self.frame, "TOPLEFT", edges[n], CLASSIC.WINDOW_TOP)
					part:SetPoint("BOTTOMRIGHT", self.frame, "BOTTOMLEFT", edges[n + 1], 0)
					part:Show()
				end
			end
		end
	end
	for _, bay in ipairs(self.bays) do
		if not used[bay] then
			bay:Hide()
			if bay.stoaFoot then
				bay.stoaFoot:Hide()
				bay.stoaFoot.stoaGlow:Hide()
			end
		end
	end
	self:PlaceLedges(boardLeft, boardRight)
	for n = framed + 1, windows and #windows or 0 do
		for _, part in ipairs(windows[n]) do part:Hide() end
	end
end

-- Slate: the hairlines between pages that share one card. On the card's
-- own frame, so they fade with it.
function Console:PlaceSeams(seams)
	self.seams = self.seams or {}
	local well = self.joinedAt and self.wells[self.joinedAt]
	local holder = well and well[1] and well[1]:GetParent()
	for n, x in ipairs(holder and seams or {}) do
		local seam = self.seams[n]
		if not seam or seam:GetParent() ~= holder then
			if seam then seam:Hide() seam.light:Hide() end
			-- A groove pressed between the pages: a dark line with a light
			-- one beside it, for depth.
			seam = holder:CreateTexture(nil, "ARTWORK")
			seam:SetColorTexture(0, 0, 0, 0.5)
			seam.light = holder:CreateTexture(nil, "ARTWORK")
			seam.light:SetColorTexture(1, 1, 1, 0.07)
			self.seams[n] = seam
		end
		for i, tex in ipairs({ seam, seam.light }) do
			tex:ClearAllPoints()
			tex:SetWidth(1)
			tex:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x - 2 + i, SLATE_TOP - FOURTH.seamInset)
			tex:SetPoint("BOTTOMLEFT", self.frame, "BOTTOMLEFT", x - 2 + i, SLATE_BOTTOM + FOURTH.seamInset)
		end
		seam:Show()
		seam.light:Show()
	end
	for n = (holder and #seams or 0) + 1, #self.seams do self.seams[n]:Hide() self.seams[n].light:Hide() end
end

-- The grain's strength (the Grain setting).
function Console:PaintMatte()
	local alpha = UI.grainAlpha()
	for _, tex in ipairs(self.grains or {}) do tex:SetVertexColor(1, 1, 1, alpha * (tex.stoaCapFade or 1)) end
end

-- Lays the leather along the console: the tile repeating edge to edge
-- (not stretched, so the grain keeps its size), the gold edge on top and
-- the medallion over the centre. Gold layers take the theme accent.
-- Classic: the same pieces cut from the heritage paintings (Tools/art/
-- classic_cut.py): a tile of stone or timber, the trim line along the top,
-- and the arch over the portrait, half the medallion's width. Its gold and
-- iron are as painted, so there are no lines for the theme to colour.
-- `centre` is the row of the arch's opening, where the portrait sits: on
-- the trim line, as in Leather's medallion.
-- `post` is the small block standing on the wall at each end of the
-- console, clear of the chat tabs, which start at the page inset.
local LEATHER_FILES = { tile = "ConsoleLeather", edge = "ConsoleEdge", edgeLines = "ConsoleEdgeLines", medallion = "ConsoleMedallion", medallionLines = "ConsoleMedallionLines" }

function Console:BuildArt(frame)
	local parts = {}
	local classic = UI.classic()
	local files = classic and CLASSIC_FILES[UI.forge() and UI.classicWall() == "basalt" and "riveted" or UI.classicWall()] or LEATHER_FILES
	local tileW, tileH = files.tileW or LEATHER_W, files.tileH or LEATHER_H
	local function layer(file, sublevel)
		local tex = frame:CreateTexture(nil, "BACKGROUND", nil, sublevel)
		if file then tex:SetTexture(UI.MEDIA .. "Textures\\" .. file) end
		parts[#parts + 1] = tex
		return tex
	end
	local function gold(base, file, sublevel)
		-- Classic's trim is painted into its pieces.
		if not file then return end
		local lines = layer(file, sublevel)
		lines:SetAllPoints(base)
		-- Painted by PaintDaylit: the theme's gold, lit from above.
		self.daylitParts = self.daylitParts or {}
		local part = { region = lines, vertex = true }
		lines.stoaDaylit = part
		table.insert(self.daylitParts, part)
	end

	local leather = layer(files.tile, -6)
	leather:SetTexture(UI.MEDIA .. "Textures\\" .. files.tile, "REPEAT", "REPEAT")
	leather:SetPoint("TOPLEFT", 0, -LEATHER_TOP * ART_SCALE)
	leather:SetPoint("BOTTOMRIGHT")
	if files.tint then leather:SetVertexColor(files.tint[1], files.tint[2], files.tint[3]) end
	local function tileLeather()
		local width, height = leather:GetWidth(), leather:GetHeight()
		if not width or width <= 0 then return end
		-- One texel of leather to one pixel of screen, so the grain is as
		-- crisp as it was painted at any resolution or UI scale; the
		-- painting's own scale if the screen can't be asked.
		local perUnit = 1 / ART_SCALE
		local screenHeight = GetPhysicalScreenSize and select(2, GetPhysicalScreenSize())
		local scale = leather:GetEffectiveScale()
		if screenHeight and screenHeight > 0 and scale and scale > 0 then
			perUnit = scale * screenHeight / 768
		end
		leather:SetTexCoord(0, width * perUnit / tileW, 0, height * perUnit / tileH)
	end
	tileLeather()
	frame:HookScript("OnSizeChanged", tileLeather)
	-- The scale isn't settled until the world is in, and can change after.
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do
		Stoa:On(event, tileLeather)
	end

	local edge = layer(files.edge, -5)
	-- The walkway carries its own line.
	if files.walkway then edge:Hide() end
	edge:SetHeight(EDGE_H * ART_SCALE)
	edge:SetPoint("TOPLEFT", 0, EDGE_TOP * ART_SCALE)
	edge:SetPoint("TOPRIGHT", 0, EDGE_TOP * ART_SCALE)
	gold(edge, files.edgeLines, -4)

	-- Forge: the portrait sits on its plaque, not under an arch (no
	-- texture at all: the fold shows the console's parts again).
	local medallion = layer(not UI.forge() and files.medallion or nil, -3)
	local width = classic and CLASSIC.ARCH_W or MEDALLION_WIDTH
	medallion:SetSize(width * MEDALLION_SCALE, 512 * MEDALLION_SCALE)
	medallion:SetPoint("TOP", frame, "TOP", 0, MEDALLION_LINE * MEDALLION_SCALE)
	gold(medallion, files.medallionLines, -2)

	if files.course then
		local courses = {}
		for i = 1, 2 do
			local course = layer(files.course, -4)
			course:SetTexture(UI.MEDIA .. "Textures\\" .. files.course, "REPEAT", "CLAMP")
			courses[i] = course
		end
		courses[1]:SetPoint("TOPLEFT", 0, CLASSIC.CORNICE_TOP)
		courses[1]:SetPoint("TOPRIGHT", 0, CLASSIC.CORNICE_TOP)
		courses[2]:SetPoint("BOTTOMLEFT")
		courses[2]:SetPoint("BOTTOMRIGHT")
		-- One texel to one pixel along its run, as the wall.
		local function run()
			local width = frame:GetWidth()
			if not width or width <= 0 then return end
			local perUnit = 1 / ART_SCALE
			local screenHeight = GetPhysicalScreenSize and select(2, GetPhysicalScreenSize())
			local scale = frame:GetEffectiveScale()
			if screenHeight and screenHeight > 0 and scale and scale > 0 then
				perUnit = scale * screenHeight / 768
			end
			local across = width * perUnit / CLASSIC.COURSE_W
			-- The cornice throws its shadow down the wall; the plinth is
			-- the moulding alone, its shadow rows left off.
			courses[1]:SetHeight(CLASSIC.COURSE_H / perUnit)
			courses[1]:SetTexCoord(0, across, 0, 1)
			courses[2]:SetHeight(CLASSIC.PLINTH)
			courses[2]:SetTexCoord(0, across, 0, 0.75)
			if files.noCourse then
				courses[1]:Hide()
				courses[2]:Hide()
			end
			if files.railH then
				-- Standing on the console's top edge, most of it above.
				courses[1]:SetPoint("TOPLEFT", 0, files.railTop)
				courses[1]:SetPoint("TOPRIGHT", 0, files.railTop)
				courses[1]:SetHeight(files.railH)
				courses[1]:SetTexCoord(0, width / files.railW, 0, 1)
				courses[2]:Hide()
			end
		end
		run()
		frame:HookScript("OnSizeChanged", run)
		for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do
			Stoa:On(event, run)
		end
		self.bays = {}
		local function paged(tex)
			tex:Hide()
			self:AddPage(tex)
			return tex
		end
		-- Chat, At a glance, the bars, and up to five page columns.
		for i = 1, 3 + CLASSIC.COLUMNS do
			local bay = frame:CreateTexture(nil, "BACKGROUND", nil, -5)
			-- Chat (1) and the bars (3) are panels where the wall has them.
			local panel = files.panel and (files.allPanels or i == 1 or i == 3) and true
			local chat = i == 1 and files.chat
			bay:SetTexture(UI.MEDIA .. "Textures\\" .. (chat or panel and files.panel or "ClassicBay"))
			bay.stoaPanel = panel
			bay.stoaRise = chat and files.chatRise
			local slice = panel and (files.panelSlice or CLASSIC.PANEL_SLICE) or 12
			local margins = chat and files.chatSlice or { slice, slice, slice, slice }
			if bay.SetTextureSliceMargins then
				bay:SetTextureSliceMargins(margins[1], margins[2], margins[3], margins[4])
				if bay.SetTextureSliceMode and Enum and Enum.UITextureSliceMode then
					bay:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
				end
			end
			self.bays[i] = paged(bay)
			if files.foot then
				local foot = paged(frame:CreateTexture(nil, "BACKGROUND", nil, -4))
				local colour = CLASSIC.FEET[i] or CLASSIC.FEET[1]
				-- A band along the card's rounded foot (classic_cut.py card_foot),
				-- its ends sliced so the corners keep their curve.
				foot:SetTexture(UI.MEDIA .. "Textures\\" .. files.foot)
				if foot.SetTextureSliceMargins then
					foot:SetTextureSliceMargins(12, 0, 12, 0)
					if foot.SetTextureSliceMode and Enum and Enum.UITextureSliceMode then
						foot:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
					end
				end
				foot:SetVertexColor(colour[1], colour[2], colour[3], 0.9)
				foot:SetHeight(CLASSIC.FOOT_H)
				foot:SetPoint("BOTTOMLEFT", bay, "BOTTOMLEFT")
				foot:SetPoint("BOTTOMRIGHT", bay, "BOTTOMRIGHT")
				-- Its light rising a little way up the card.
				local glow = paged(frame:CreateTexture(nil, "BACKGROUND", nil, -4))
				glow:SetColorTexture(1, 1, 1, 1)
				glow:SetHeight(CLASSIC.FOOT_GLOW)
				glow:SetPoint("BOTTOMLEFT", foot, "BOTTOMLEFT", 4, 3)
				glow:SetPoint("BOTTOMRIGHT", foot, "BOTTOMRIGHT", -4, 3)
				if glow.SetGradient and CreateColor then
					pcall(glow.SetGradient, glow, "VERTICAL", CreateColor(colour[1], colour[2], colour[3], 0.22), CreateColor(colour[1], colour[2], colour[3], 0))
				else
					glow:SetVertexColor(colour[1], colour[2], colour[3], 0.08)
				end
				foot.stoaGlow = glow
				bay.stoaFoot = foot
			end
		end
		-- Blind panels for the gaps between bays.
		self.fillers = {}
		for i = 1, CLASSIC.FILLERS do
			local filler = frame:CreateTexture(nil, "BACKGROUND", nil, -5)
			filler:SetTexture(UI.MEDIA .. "Textures\\" .. (files.panel or "ClassicBay"))
			filler.stoaPanel = files.panel and true
			local slice = files.panel and (files.panelSlice or CLASSIC.PANEL_SLICE) or 12
			if filler.SetTextureSliceMargins then
				filler:SetTextureSliceMargins(slice, slice, slice, slice)
				if filler.SetTextureSliceMode and Enum and Enum.UITextureSliceMode then
					filler:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
				end
			end
			self.fillers[i] = paged(filler)
		end
		-- A stone ledge under each row of buttons, so they stand on a shelf.
		self.ledges = {}
		for i = 1, CLASSIC.LEDGES do
			local face = paged(frame:CreateTexture(nil, "BACKGROUND", nil, -2))
			face:SetColorTexture(0.24, 0.23, 0.22, 1)
			face:SetHeight(CLASSIC.LEDGE_H)
			local lit = paged(frame:CreateTexture(nil, "BACKGROUND", nil, -1))
			lit:SetColorTexture(0.44, 0.42, 0.39, 1)
			lit:SetHeight(1)
			lit:SetPoint("TOPLEFT", face, "TOPLEFT")
			lit:SetPoint("TOPRIGHT", face, "TOPRIGHT")
			local shade = paged(frame:CreateTexture(nil, "BACKGROUND", nil, -1))
			shade:SetColorTexture(0, 0, 0, 0.8)
			shade:SetHeight(2)
			shade:SetPoint("TOPLEFT", face, "BOTTOMLEFT")
			shade:SetPoint("TOPRIGHT", face, "BOTTOMRIGHT")
			self.ledges[i] = { face, lit, shade }
		end
		if files.window then
			self.windows = {}
			for i = 1, 1 + CLASSIC.COLUMNS do
				local runs = {}
				for n, from in ipairs({ 0, 0.125, 0.875 }) do
					local part = frame:CreateTexture(nil, "BACKGROUND", nil, -3)
					part:SetTexture(UI.MEDIA .. "Textures\\" .. files.window)
					part:SetTexCoord(from, n == 2 and 0.875 or from + 0.125, 0, 1)
					runs[n] = paged(part)
				end
				self.windows[i] = runs
			end
		end
		if files.pilaster then
			self.pilasters = {}
			for i = 1, CLASSIC.PILASTERS do
				local pilaster = frame:CreateTexture(nil, "BACKGROUND", nil, -3)
				pilaster:SetTexture(UI.MEDIA .. "Textures\\" .. files.pilaster)
				pilaster:SetWidth(CLASSIC.PILASTER_W)
				self.pilasters[i] = paged(pilaster)
			end
		end
		if files.joint then
			self.joints = {}
			for i = 1, CLASSIC.PILASTERS do
				local joint = frame:CreateTexture(nil, "BACKGROUND", nil, -3)
				joint:SetTexture(UI.MEDIA .. "Textures\\" .. files.joint)
				joint:SetSize(files.jointW, files.jointW / 2)
				self.joints[i] = paged(joint)
			end
			self.jointY = files.railTop - files.railH / 2
		end
		-- Placed with Matte's wells (PlaceDividers).
		self.wells = self.bays
	end

	if files.walkway then
		local walk = layer(nil, -2)
		walk:SetTexture(UI.MEDIA .. "Textures\\" .. files.walkway, "REPEAT", "CLAMP")
		walk:SetHeight(CLASSIC.WALK_H)
		walk:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, -CLASSIC.WALK_LINE)
		walk:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, -CLASSIC.WALK_LINE)
		local function run()
			local width = frame:GetWidth()
			if width and width > 0 then walk:SetTexCoord(0, width / CLASSIC.WALK_W, 0, 1) end
		end
		run()
		frame:HookScript("OnSizeChanged", run)
	end
	if files.gatehouse then
		local gatehouse = layer(files.gatehouse, -1)
		-- Built lower than painted, so the medallion rises out of its top:
		-- the foot stays put and the painting's lower courses are left out.
		local drop = CLASSIC.GATEHOUSE_DROP
		gatehouse:SetSize(CLASSIC.GATEHOUSE_W, CLASSIC.GATEHOUSE_H - drop)
		gatehouse:SetTexCoord(0, 1, 0, 1 - drop / CLASSIC.GATEHOUSE_H)
		gatehouse:SetPoint("BOTTOM", frame, "TOP", 0, (MEDALLION_LINE - files.centre) * MEDALLION_SCALE)
	end
	if files.wing then self:BuildForgeWing(frame, layer, files.wing) end
	if files.crown then
		-- Basalt's low crown over the portrait, its foot on the top line.
		local crown = layer(files.crown, -4)
		crown:SetSize(CLASSIC.GATEHOUSE_W, CLASSIC.GATEHOUSE_H)
		crown:SetPoint("BOTTOM", frame, "TOP", 0, -CLASSIC.CROWN_SINK)
	end
	if files.gate then
		for i = 1, 2 do
			local gate = layer(files.gate, -4)
			gate:SetSize(CLASSIC.GATE_W, CLASSIC.GATE_H)
			-- Each half's clean end at the centre, its turret outermost.
			if i == 1 then
				gate:SetPoint("BOTTOMRIGHT", frame, "TOP", 0, -CLASSIC.GATE_SINK)
			else
				gate:SetPoint("BOTTOMLEFT", frame, "TOP", 0, -CLASSIC.GATE_SINK)
				gate:SetTexCoord(1, 0, 0, 1)
			end
		end
	end

	-- A buttress at each screen edge, so the wall ends built, not cut:
	-- coursed stone a little lighter than the wall, risen past the
	-- rampart's top with a capstone, and lit on its top and outer faces.
	if classic then
		for i = 1, 2 do
			local left = i == 1
			local pier = layer(nil, 1)
			pier:SetTexture(UI.MEDIA .. "Textures\\" .. files.tile, "REPEAT", "REPEAT")
			pier:SetTexCoord(left and 0.1 or 0.6, (left and 0.1 or 0.6) + CLASSIC.BUTTRESS / files.tileW, 0, (ART_HEIGHT + CLASSIC.BUTTRESS_RISE) / files.tileH)
			local tint = files.tint or { 1, 1, 1 }
			pier:SetVertexColor(1.18 * tint[1], 1.16 * tint[2], 1.12 * tint[3])
			pier:SetWidth(CLASSIC.BUTTRESS)
			local side = left and "LEFT" or "RIGHT"
			pier:SetPoint("TOP" .. side, frame, "TOP" .. side, 0, CLASSIC.BUTTRESS_RISE)
			pier:SetPoint("BOTTOM" .. side, frame, "BOTTOM" .. side, 0, 0)
			local cap = layer(nil, 2)
			cap:SetColorTexture(0.29, 0.28, 0.26, 1)
			cap:SetHeight(CLASSIC.BUTTRESS_CAP)
			cap:SetPoint("BOTTOM" .. side, pier, "TOP" .. side, 0, 0)
			cap:SetWidth(CLASSIC.BUTTRESS + 3)
			local lit = layer(nil, 3)
			lit:SetColorTexture(0.5, 0.48, 0.44, 1)
			lit:SetHeight(1)
			lit:SetPoint("TOPLEFT", cap, "TOPLEFT")
			lit:SetPoint("TOPRIGHT", cap, "TOPRIGHT")
			-- The inner face falls into shade against the wall.
			local inner = layer(nil, 2)
			inner:SetColorTexture(0, 0, 0, 0.7)
			inner:SetWidth(2)
			local face = left and "RIGHT" or "LEFT"
			inner:SetPoint("TOP" .. face, pier, "TOP" .. face, 0, 0)
			inner:SetPoint("BOTTOM" .. face, pier, "BOTTOM" .. face, 0, 0)
			local under = layer(nil, 2)
			under:SetColorTexture(0, 0, 0, 0.75)
			under:SetHeight(2)
			under:SetPoint("TOPLEFT", pier, "TOPLEFT")
			under:SetPoint("TOPRIGHT", pier, "TOPRIGHT")
		end
	end

	if files.post then
		for i = 1, 2 do
			local post = layer(files.post, -2)
			post:SetSize(CLASSIC.POST, CLASSIC.POST)
			-- Standing on the trim line; the right end is the left's mirror.
			if i == 1 then
				post:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, -CLASSIC.POST_SINK)
			else
				post:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, -CLASSIC.POST_SINK)
				post:SetTexCoord(1, 0, 0, 1)
			end
		end
	end
	return parts
end


-- A faint reflection over the portrait, as if it sat under glass: a cap of
-- light across the top, the portrait's circle cut by a larger circle set
-- above it, fading downwards. Its colour follows the time of day
-- (PaintDaylit): moonlight at night, warm at dawn and dusk.
function Console:BuildGlass(seal, size)
	local glass = seal:CreateTexture(nil, "ARTWORK", nil, 3)
	glass:SetSize(size, size)
	glass:SetPoint("CENTER")
	glass:SetColorTexture(1, 1, 1, 1)
	local round = seal:CreateMaskTexture()
	round:SetTexture(UI.CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	round:SetAllPoints(glass)
	glass:AddMaskTexture(round)
	local cap = seal:CreateMaskTexture()
	cap:SetTexture(UI.CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	cap:SetSize(size * 1.3, size * 1.3)
	cap:SetPoint("CENTER", glass, "CENTER", -size * 0.08, size * 0.52)
	glass:AddMaskTexture(cap)
	self.glass = glass
	self:PaintGlass()
end

function Console:PaintGlass()
	local glass = self.glass
	if not glass then return end
	-- Slate's card keeps the portrait flat.
	glass:SetShown(self.db.daylight ~= false and not self.youCard)
	local light = Stoa.daylight
	local m = light and light.mix or 0
	local r, g, b = 1, 0.98, 0.94
	if light then
		r, g, b = 1 + (light.r - 1) * 0.7, 1 + (light.g - 1) * 0.7, 1 + (light.b - 1) * 0.7
	end
	-- Strongest under the moon; barely there at midday.
	local alpha = 0.06 + 0.10 * math.min(1, m / 0.6)
	if CreateColor and glass.SetGradient then
		pcall(glass.SetGradient, glass, "VERTICAL", CreateColor(r, g, b, 0), CreateColor(r, g, b, alpha))
	else
		glass:SetColorTexture(r, g, b, alpha * 0.6)
	end
end

function Console:BuildSeal(frame)
	-- With the leather art the seal sits in the art's arch, a size larger,
	-- and the arch's own gold ring stands in for the seal's outer rings.
	local art, slim = self:Art(), self.db.slim
	local matteSeal = self:Matte() and not slim
	local you = self:Slate() and not slim
	local size = slim and SLIM_SEAL or art and (UI.forge() and self:ForgeSetup().SEAL or ART_SEAL_SIZE) or matteSeal and MATTE_SEAL or you and YOU_SEAL or SEAL_SIZE
	local card
	if you then
		card = CreateFrame("Frame", nil, frame)
		card:SetSize(YOU_W, YOU_H)
		card:SetPoint("CENTER", frame, "TOP", 0, YOU_Y)
		card:SetFrameLevel(frame:GetFrameLevel() + 1)
		slatePlate(card)
		self:AddPage(card)
		self.youCard = card
	end
	local seal = CreateFrame("Frame", nil, frame)
	seal:SetSize(size + 12, size + 12)
	-- Slim: the seal sits in the line, its head just over the top edge.
	-- Classic's arch has its own centre row.
	local centre = art and UI.classic() and CLASSIC_FILES[UI.classicWall()].centre or MEDALLION_CENTRE
	local sealY = slim and -14 or art and (MEDALLION_LINE - centre) * MEDALLION_SCALE or matteSeal and MATTE_SEAL_Y or you and YOU_Y or self:Slate() and SLATE_SEAL_Y or 6
	local sealX = UI.forge() and art and -self.FORGE.SEAL_X or 0
	if UI.forge() and art then sealY = self.FORGE.SEAL_Y end
	seal:SetPoint("CENTER", frame, "TOP", sealX, sealY)
	if card then seal:SetFrameLevel(card:GetFrameLevel() + 1) end
	self.seal = seal

	-- Click the seal to target yourself; right click for your unit menu.
	-- It's a secure button, so it's pinned to the screen where the open seal
	-- sits rather than to the console (which folds in combat), and steps
	-- away in combat when the console folds.
	local button = CreateFrame("Button", "StoaSealButton", UIParent, "SecureUnitButtonTemplate")
	button:SetSize(size, size)
	button:SetPoint("CENTER", UIParent, "BOTTOM", sealX, self:OpenHeight() + sealY)
	button:SetFrameStrata("LOW")
	button:SetAttribute("unit", "player")
	button:SetAttribute("type1", "target")
	button:SetAttribute("type2", "togglemenu")
	-- Shift-click opens your Characters window (a custom action: the secure
	-- template calls the "_characters" function for it; out of combat only,
	-- as the button is).
	button:SetAttribute("shift-type1", "characters")
	button:SetAttribute("_characters", function()
		if Stoa.Alts and Stoa.Alts.Toggle then Stoa.Alts:Toggle() end
	end)
	button:RegisterForClicks("AnyUp")
	button:SetScript("OnEnter", function(self)
		GameTooltip_SetDefaultAnchor(GameTooltip, self)
		GameTooltip:SetUnit("player")
		local mr, mg, mb = Stoa:Color("muted")
		local ar, ag, ab = Stoa:Color("accent")
		GameTooltip:AddDoubleLine("Shift-click", "Characters", mr, mg, mb, ar, ag, ab)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", GameTooltip_Hide)
	RegisterStateDriver(button, "visibility", "[combat] hide; show")

	if not art then
		-- Matte: the portrait sits in a moulded bezel (slim: a dark recess)
		-- in place of the hairline.
		local matte = self:Matte()
		if matte and not slim then
			-- A moulded bezel (Tools/art/matte_bezel.py): a deep lip, a
			-- smooth channel for the level ring's ticks, a raised rim.
			-- The medallion is its own solid body: a full disc under the
			-- bezel, above the console and the tab, so none of the shell's
			-- edges, grain or light reads through the bezel's shading.
			seal:SetFrameLevel(frame:GetFrameLevel() + 3)
			local body = circle(seal, "BACKGROUND", -2, MATTE_ARCH, "panel", 1)
			body:SetPoint("CENTER")
			local bezel = seal:CreateTexture(nil, "BORDER", nil, 0)
			bezel:SetTexture(UI.MEDIA .. "Textures\\MatteBezel")
			bezel:SetSize(size * BEZEL_SCALE, size * BEZEL_SCALE)
			bezel:SetPoint("CENTER")
		else
			-- Slate's card: the same disc, so the portrait breaks the card's
			-- top and foot as one round body.
			if you then seal:SetFrameLevel(frame:GetFrameLevel() + 3) end
			local outer = circle(seal, "BORDER", 0, size + (matte and 14 or 12), not matte and "hairline" or nil)
			if matte then outer:SetColorTexture(0, 0, 0, 0.85) end
			outer:SetPoint("CENTER")
			local gap = circle(seal, "BORDER", 1, size + 10, "panel")
			gap:SetPoint("CENTER")
		end
	end
	local ring = circle(seal, "BORDER", 2, size + 4)
	ring:SetPoint("CENTER")
	if you then
		-- Slate's card: a neutral hairline, never the accent.
		ring:SetColorTexture(1, 1, 1, 0.14)
	else
		self.daylitParts = self.daylitParts or {}
		-- The ring hugs the portrait, so it only takes a touch of the sky.
		table.insert(self.daylitParts, { region = ring, weight = 0.3 })
	end

	local portrait = circle(seal, "ARTWORK", 0, size)
	portrait:SetPoint("CENTER")
	self.portrait = portrait
	self:BuildGlass(seal, size)

	-- The progress ring, the level plate, the moment glow (BuildRing).
	self:BuildRing(seal, portrait, size)

	-- Your shield and your class mark at the top of the ring, opposite the
	-- level plate: one alone sits centred, both sit side by side (the
	-- Halo's settings; slim leaves them to the Halo).
	local halo = Stoa.modules.Halo
	if not slim and halo and halo.db then
		local crest = art and 24 or matteSeal and CREST_SOCKET_MARK or you and YOU_CREST or 22
		self.crestSize, self.crestPortrait = crest, portrait
		if matteSeal then
			-- A small round socket for each, set in the shell between the
			-- bezel and the bars: dark when its mark is out.
			for _, sign in ipairs({ -1, 1 }) do
				local socket = circle(seal, "BACKGROUND", 0, CREST_SOCKET_MARK + 8)
				socket:SetColorTexture(0, 0, 0, 0.45)
				socket:SetPoint("CENTER", portrait, "CENTER", sign * CREST_SOCKET_X, CREST_SOCKET_Y)
			end
		end
		if halo.db.shield then
			local shield = UI.shieldGauge(seal, crest)
			shield:SetFrameLevel(seal:GetFrameLevel() + 6)
			self.sealShield = shield
		end
		if halo.db.classMark and Stoa.Mark then
			local mark = Stoa.Mark.attach(seal, crest, function() self:PlaceCrest() end)
			if mark then mark:SetFrameLevel(seal:GetFrameLevel() + 6) end
			self.sealMark = mark
		end
		self:PlaceCrest()
		self:CrestTooltips()
	end

	-- In an inn or a city: a small word across the foot of the portrait, in
	-- the rested blue the experience bar uses.
	local rest = UI.badge(seal, "RESTING")
	rest:SetFrameLevel(seal:GetFrameLevel() + 4)
	if card then
		-- Just above the portrait, clear of your face.
		rest:SetPoint("BOTTOM", portrait, "TOP", 0, 5)
	else
		rest:SetPoint("BOTTOM", portrait, "BOTTOM", 0, math.floor(size * 0.1) + 4)
	end
	rest:Hide()
	self.restMark = rest

	-- Without the art the role sits under the seal. With it, the role and
	-- any missing self-buffs go on the right page (see BuildFellowship), so
	-- nothing floats over the world.
	local role = text(seal, "italic", Stoa.typeSize.label, "accent", "CENTER")
	role:SetPoint("TOP", seal, "BOTTOM", 0, -2)
	-- Slate: the Ready card says the role; under the seal it would sit
	-- on the bars' card.
	role:SetShown(not art and not slim and not self:Matte() and not self:Slate())
	self.roleText = role

	if slim then
		-- The level reads on the line's left, so the plate (which would hang
		-- under the line) steps aside.
		self.levelPlate:Hide()
		self:BuildSlimResources(frame, seal)
		return
	end

	if art then
		self:BuildResources(frame)
		-- The crest stands at the bars' outer ends, so place it again now
		-- they're built.
		self:PlaceCrest()
		return
	end

	if card then
		-- A form's look (Forms.lua: Shadowform) tints the card: the
		-- portrait's ring in the form's bright colour, and its dark one
		-- washed over the card.
		local formRing = circle(seal, "BORDER", 3, size + 4)
		formRing:SetPoint("CENTER")
		formRing:Hide()
		local wash = UI.sliced(card, "BACKGROUND", "CardFill.tga")
		if wash then
			wash:SetDrawLayer("BACKGROUND", -1)
			wash:Hide()
		end
		self.youForm = { ring = formRing, wash = wash }
		Stoa:On("STOA_FORM_LOOK", function(look) self:PaintForm(look) end)
		self:PaintForm(Stoa.Forms and Stoa.Forms.look)
		self:PlaceFormChips()
		self:BuildYou(card)
		return
	end

	-- Health on the left, filling towards the seal; mana on the right.
	local matte = self:Matte()
	local resourceH = self:Slate() and 4 or 3
	local health = bar(frame, matte and MATTE_RESOURCE_W or 150, resourceH, "health")
	health:SetReverseFill(true)
	-- Matte: the values are as small as their captions, one line over the bar.
	local valueFont, valueSize = matte and "sans" or "serif", matte and Stoa.typeSize.caption or Stoa.typeSize.title
	local healthText = text(frame, valueFont, valueSize, "text", "RIGHT")
	healthText:SetPoint("BOTTOMRIGHT", health, "TOPRIGHT", 0, matte and 5 or 4)
	local healthCap = caption(frame, "Health")

	local mana = bar(frame, matte and MATTE_RESOURCE_W or 150, resourceH, "mana")
	local manaText = text(frame, valueFont, valueSize, "mana")
	manaText:SetPoint("BOTTOMLEFT", mana, "TOPLEFT", 0, matte and 5 or 4)
	local manaCap = caption(frame, "Mana")

	self.health, self.healthText = health, healthText
	self.mana, self.manaText = mana, manaText
	self.resourceParts = { health, healthText, healthCap, mana, manaText, manaCap }
	if matte then
		-- The caption over the bar's outer end, the value over its seal
		-- end, and a slot under each bar: a dark groove with a faint lit
		-- lower lip, like a meter set into the shell.
		health:SetPoint("RIGHT", frame, "TOP", -MATTE_RESOURCE_OUT, MATTE_RESOURCE_DROP)
		healthCap:SetPoint("BOTTOMLEFT", health, "TOPLEFT", 0, 5)
		mana:SetPoint("LEFT", frame, "TOP", MATTE_RESOURCE_OUT, MATTE_RESOURCE_DROP)
		manaCap:SetPoint("BOTTOMRIGHT", mana, "TOPRIGHT", 0, 5)
		for _, meter in ipairs({ health, mana }) do
			-- One dark groove the bar fills: no lighter track inside it,
			-- which read as an outline round an empty bar.
			if meter.track then meter.track:Hide() end
			local slot = frame:CreateTexture(nil, "BACKGROUND", nil, -3)
			slot:SetAllPoints(meter)
			slot:SetColorTexture(0, 0, 0, 0.6)
			table.insert(self.resourceParts, slot)
		end
	else
		health:SetPoint("RIGHT", seal, "LEFT", -24, -4)
		healthCap:SetPoint("TOPRIGHT", health, "BOTTOMRIGHT", 0, -5)
		mana:SetPoint("LEFT", seal, "RIGHT", 24, -4)
		manaCap:SetPoint("TOPLEFT", mana, "BOTTOMLEFT", 0, -5)
	end
	self:BuildManaPlay(mana, manaCap)
end

-- Slate's card for you: name and class beside the portrait, then health
-- over mana, each a thin bar with its number at the right.
function Console:BuildYou(card)
	local inner = YOU_SEAL / 2 + YOU_GAP
	-- Your name over the health wing, your class over the mana wing.
	local name = text(card, "sans", Stoa.typeSize.body, "text", "LEFT")
	name:SetPoint("LEFT", card, "LEFT", YOU_PAD, YOU_BAR_APART)
	name:SetWidth(YOU_W / 2 - inner - YOU_PAD - YOU_VALUE_W - 6)
	name:SetWordWrap(false)
	local sub = text(card, "sans", Stoa.typeSize.caption, "muted", "RIGHT")
	sub:SetWordWrap(false)
	self.youName, self.youSub = name, sub

	local function meter(token, colour)
		local value = text(card, "sans", Stoa.typeSize.caption, colour, "RIGHT")
		value:SetWidth(YOU_VALUE_W)
		value:SetWordWrap(false)
		return bar(card, 60, YOU_BAR_H, token), value
	end
	local health, healthText = meter("health", "text")
	local mana, manaText = meter("mana", "mana")
	self.health, self.healthText = health, healthText
	self.mana, self.manaText = mana, manaText
	-- The card fades as one, so its parts need no fade of their own.
	self.resourceParts = {}
	self:PlaceYouBars(0)
	-- The mana bar's five second rule and spirit ticks; their caption
	-- has no place on the card.
	local manaCap = caption(card, "Mana")
	manaCap:Hide()
	self:BuildManaPlay(mana, manaCap)
	-- The shield and class mark were placed before the bars were made.
	self:PlaceCrest()
end

-- Smoke, not colour: the card goes near black with only a breath of the
-- form's shade in it, and the portrait's ring a dim ash of its colour.
local YOU_FORM_WASH, YOU_FORM_TINT = 0.6, 0.18
local YOU_FORM_RING = 0.35
function Console:PaintForm(look)
	local parts = self.youForm
	if not parts then return end
	local ring = type(look) == "table" and look.ring
	local shade = type(look) == "table" and look.shade
	parts.ring:SetShown(ring and true or false)
	if ring then
		local k = YOU_FORM_RING
		local grey = 0.34
		parts.ring:SetVertexColor(grey + (ring[1] - grey) * k, grey + (ring[2] - grey) * k, grey + (ring[3] - grey) * k, 1)
	end
	if parts.wash then
		parts.wash:SetShown(shade and true or false)
		if shade then
			local k = YOU_FORM_TINT
			parts.wash:SetVertexColor(shade[1] * k, shade[2] * k, shade[3] * k, YOU_FORM_WASH)
		end
	end
end

-- The bars run from the name to the card's right end, short of your
-- shield and class mark while they show there.
function Console:PlaceYouBars(crests)
	local card = self.youCard
	if not (card and self.health) then return end
	crests = crests or self.youCrests or 0
	self.youCrests = crests
	local inner = YOU_SEAL / 2 + YOU_GAP
	local right = YOU_PAD + (crests > 0 and crests * (YOU_CREST + 4) + 4 or 0)
	local wing = YOU_W / 2 - inner
	-- Left wing: the name, health's number by the portrait, its bar below.
	self.healthText:ClearAllPoints()
	self.healthText:SetJustifyH("RIGHT")
	self.healthText:SetPoint("RIGHT", card, "CENTER", -inner, YOU_BAR_APART)
	self.health:ClearAllPoints()
	self.health:SetPoint("LEFT", card, "LEFT", YOU_PAD, -YOU_BAR_APART)
	self.health:SetPoint("RIGHT", card, "CENTER", -inner, -YOU_BAR_APART)
	-- Right wing, its mirror: mana's number by the portrait, your class
	-- at the far end; the bar stops short of the shield and class mark.
	self.manaText:ClearAllPoints()
	self.manaText:SetJustifyH("LEFT")
	self.manaText:SetPoint("LEFT", card, "CENTER", inner, YOU_BAR_APART)
	self.mana:ClearAllPoints()
	self.mana:SetPoint("LEFT", card, "CENTER", inner, -YOU_BAR_APART)
	self.mana:SetPoint("RIGHT", card, "RIGHT", -right, -YOU_BAR_APART)
	self.youSub:ClearAllPoints()
	self.youSub:SetPoint("RIGHT", card, "RIGHT", -YOU_PAD, YOU_BAR_APART)
	self.youSub:SetWidth(math.max(20, wing - YOU_PAD - YOU_VALUE_W - 6))
end

-- With the art: health and mana sit down in the leather either side of
-- the medallion, _ O _, a little above the ring's foot. The number sits
-- nearest the seal, the caption at the outer end, and the bar fills
-- towards the seal.
local RESOURCE_WIDTH = 170
-- Out to the brackets either side of the ring.
local RING_RADIUS = 150 * ART_SCALE
local RESOURCE_Y = -44

function Console:BuildResources(frame)
	local gap = RING_RADIUS + 22
	local function resource(side, token, label)
		local inner = side == "left" and "RIGHT" or "LEFT"
		local outer = side == "left" and "LEFT" or "RIGHT"
		local sign = side == "left" and -1 or 1
		local barFrame = bar(frame, RESOURCE_WIDTH, 3, token)
		barFrame:SetPoint(inner, frame, "TOP", sign * gap, RESOURCE_Y)
		if side == "left" then barFrame:SetReverseFill(true) end
		local number = text(frame, "serif", Stoa.typeSize.title, token == "health" and "text" or "mana", inner)
		number:SetPoint("BOTTOM" .. inner, barFrame, "TOP" .. inner, 0, 4)
		local cap = caption(frame, label)
		cap:SetPoint("BOTTOM" .. outer, barFrame, "TOP" .. outer, 0, 5)
		return barFrame, number, cap
	end
	local health, healthText, healthCap = resource("left", "health", "Health")
	local mana, manaText, manaCap = resource("right", "mana", "Mana")
	self.health, self.healthText = health, healthText
	self.mana, self.manaText = mana, manaText
	self.resourceParts = { health, healthText, healthCap, mana, manaText, manaCap }
	if UI.forge() then
		self:BuildForge(frame)
	elseif UI.classic() then
		self:CarveGauge(frame, "left", health, healthText, healthCap)
		self:CarveGauge(frame, "right", mana, manaText, manaCap)
	end
	self:BuildManaPlay(mana, manaCap)
end

-- Classic: each resource is cut into the wall, a gate's arm: a channel
-- sunk in the stone with a lintel over it and a thin brass rim, the bar
-- running dark inside it, and its number on a plaque of its own at the
-- outer end.

function Console:CarveGauge(frame, side, barFrame, number, cap)
	local inner = side == "left" and "RIGHT" or "LEFT"
	local outer = side == "left" and "LEFT" or "RIGHT"
	local sign = side == "left" and -1 or 1
	local brassR, brassG, brassB = UI.classicTrim()
	local panel = UI.classicPanel()
	local function sunk(slice)
		local tex = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
		tex:SetTexture(UI.MEDIA .. "Textures\\" .. panel)
		if tex.SetTextureSliceMargins then
			tex:SetTextureSliceMargins(slice, slice, slice, slice)
			if tex.SetTextureSliceMode and Enum and Enum.UITextureSliceMode then
				tex:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
			end
		end
		return tex
	end
	-- The channel.
	barFrame:ClearAllPoints()
	barFrame:SetSize(CLASSIC.GAUGE_W, CLASSIC.GAUGE_H)
	barFrame:SetPoint(inner, frame, "TOP", sign * (RING_RADIUS + 22), CLASSIC.GAUGE_Y)
	if barFrame.track then barFrame.track:SetColorTexture(0.03, 0.03, 0.03, 0.95) end
	local channel = sunk(15)
	channel:SetPoint("TOPLEFT", barFrame, "TOPLEFT", -CLASSIC.GAUGE_SINK, CLASSIC.GAUGE_SINK)
	channel:SetPoint("BOTTOMRIGHT", barFrame, "BOTTOMRIGHT", CLASSIC.GAUGE_SINK, -CLASSIC.GAUGE_SINK)
	-- The brass rim: a sheet a texel proud of the bar all round.
	local rim = frame:CreateTexture(nil, "BACKGROUND", nil, 3)
	rim:SetColorTexture(brassR, brassG, brassB, 0.85)
	rim:SetPoint("TOPLEFT", barFrame, "TOPLEFT", -1, 1)
	rim:SetPoint("BOTTOMRIGHT", barFrame, "BOTTOMRIGHT", 1, -1)
	-- The lintel: a lit top face over a dark underside.
	local lintel = frame:CreateTexture(nil, "BORDER", nil, 2)
	lintel:SetColorTexture(0.27, 0.26, 0.25, 1)
	lintel:SetPoint("BOTTOMLEFT", channel, "TOPLEFT", -5, 0)
	lintel:SetPoint("BOTTOMRIGHT", channel, "TOPRIGHT", 5, 0)
	lintel:SetHeight(CLASSIC.LINTEL)
	local lit = frame:CreateTexture(nil, "BORDER", nil, 3)
	lit:SetColorTexture(0.42, 0.40, 0.37, 1)
	lit:SetPoint("TOPLEFT", lintel, "TOPLEFT")
	lit:SetPoint("TOPRIGHT", lintel, "TOPRIGHT")
	lit:SetHeight(1)
	local shade = frame:CreateTexture(nil, "BORDER", nil, 3)
	shade:SetColorTexture(0, 0, 0, 0.8)
	shade:SetPoint("TOPLEFT", lintel, "BOTTOMLEFT")
	shade:SetPoint("TOPRIGHT", lintel, "BOTTOMRIGHT")
	shade:SetHeight(2)
	-- The sign, at the channel's outer end: a raised stone tablet with the
	-- word and the number cut into it.
	local wall = UI.classicTile()
	local signFrame = CreateFrame("Frame", nil, frame)
	signFrame:SetSize(CLASSIC.PLAQUE_W, CLASSIC.PLAQUE_H)
	signFrame:SetPoint(inner, channel, outer, sign * CLASSIC.PLAQUE_GAP, 0)
	local cast = frame:CreateTexture(nil, "BACKGROUND", nil, 3)
	cast:SetColorTexture(0, 0, 0, 0.55)
	cast:SetPoint("TOPLEFT", signFrame, "TOPLEFT", 2, -3)
	cast:SetPoint("BOTTOMRIGHT", signFrame, "BOTTOMRIGHT", 3, -3)
	local tablet = frame:CreateTexture(nil, "BACKGROUND", nil, 4)
	tablet:SetTexture(UI.MEDIA .. "Textures\\" .. wall)
	tablet:SetTexCoord(0.1, 0.1 + CLASSIC.PLAQUE_W / 256, 0.3, 0.3 + CLASSIC.PLAQUE_H / 256)
	tablet:SetVertexColor(1.35, 1.32, 1.28)
	tablet:SetAllPoints(signFrame)
	local bevels = {}
	for _, edge in ipairs({ { "TOP", 0.85, 0.82, 0.76, 0.45 }, { "LEFT", 0.85, 0.82, 0.76, 0.3 },
		{ "BOTTOM", 0, 0, 0, 0.75 }, { "RIGHT", 0, 0, 0, 0.6 } }) do
		local t = frame:CreateTexture(nil, "BORDER", nil, 4)
		t:SetColorTexture(edge[2], edge[3], edge[4], edge[5])
		local across = edge[1] == "TOP" or edge[1] == "BOTTOM"
		local a = across and (edge[1] .. "LEFT") or ("TOP" .. edge[1])
		local b = across and (edge[1] .. "RIGHT") or ("BOTTOM" .. edge[1])
		t:SetPoint(a, signFrame, a)
		t:SetPoint(b, signFrame, b)
		if across then t:SetHeight(edge[1] == "BOTTOM" and 2 or 1) else t:SetWidth(edge[1] == "RIGHT" and 2 or 1) end
		bevels[#bevels + 1] = t
	end
	-- Cut letters: lit from above, so each stroke's shadow falls on its
	-- upper edge.
	for _, fs in ipairs({ number, cap }) do
		fs:SetShadowColor(0, 0, 0, 0.95)
		fs:SetShadowOffset(-1, 1)
	end
	number:ClearAllPoints()
	number:SetJustifyH("CENTER")
	number:SetPoint("BOTTOM", signFrame, "BOTTOM", 0, 5)
	cap:ClearAllPoints()
	cap:SetJustifyH("CENTER")
	cap:SetPoint("TOP", signFrame, "TOP", 0, -6)
	if side == "left" then self.healthSign = signFrame else self.manaSign = signFrame end
	local parts = self.resourceParts
	for _, part in ipairs({ channel, rim, lintel, lit, shade, signFrame, cast, tablet, unpack(bevels) }) do parts[#parts + 1] = part end
end

-- Slim: health and mana in the line either side of the seal. Reading out
-- from the seal: the number, the bar (filling towards the seal), the word.
local SLIM_BAR = 170
local SLIM_NUMBER = 52

function Console:BuildSlimResources(frame, seal)
	local function resource(side, token, label)
		local inner = side == "left" and "RIGHT" or "LEFT"
		local outer = side == "left" and "LEFT" or "RIGHT"
		local sign = side == "left" and -1 or 1
		local number = text(frame, "serif", Stoa.typeSize.title, token == "health" and "text" or "mana", inner)
		number:SetWidth(SLIM_NUMBER)
		number:SetPoint(inner, seal, outer, sign * 14, -8)
		local barFrame = bar(frame, SLIM_BAR, 3, token)
		barFrame:SetPoint(inner, number, outer, sign * 10, 0)
		if side == "left" then barFrame:SetReverseFill(true) end
		local cap = caption(frame, label)
		cap:SetPoint(inner, barFrame, outer, sign * 12, 0)
		return barFrame, number, cap
	end
	local health, healthText, healthCap = resource("left", "health", "Health")
	local mana, manaText, manaCap = resource("right", "mana", "Mana")
	self.health, self.healthText = health, healthText
	self.mana, self.manaText = mana, manaText
	self.resourceParts = { health, healthText, healthCap, mana, manaText, manaCap }
	self:BuildManaPlay(mana, manaCap)
end

-- Slim: the line's two ends. On the left your level and experience; on the
-- right one short readout each for Ready, Journey and Company. The three
-- full columns live on a card that opens above the readouts while the
-- mouse is over them (or the card), and closes when it leaves.
local SLIM_READ_GAP = 34
local CARD_PAD = 16
local CARD_LIFT = 40

function Console:BuildSlim(frame)
	local inset = self:PageInset()
	local Figures = Stoa.Figures

	-- Left: level, the experience bar, your share of the level.
	local left = CreateFrame("Frame", nil, frame)
	left:SetPoint("LEFT", frame, "TOPLEFT", inset, -SLIM_HEIGHT / 2)
	left:SetSize(360, SLIM_HEIGHT - 8)
	local level = text(left, "serif", Stoa.typeSize.title, "text")
	level:SetPoint("LEFT")
	local xp = Figures.xp(left, 180, 4)
	xp:SetPoint("LEFT", level, "RIGHT", 14, 0)
	local share = caption(left, "")
	share:SetPoint("LEFT", xp, "RIGHT", 12, 0)
	left:EnableMouse(true)
	left:SetScript("OnEnter", function(own)
		local keys = self.xpKeyWords
		if not keys then return end
		GameTooltip:SetOwner(own, "ANCHOR_TOP")
		GameTooltip:AddLine("Experience")
		for _, key in ipairs(keys) do
			local r, g, b = Stoa:Color(key[1])
			GameTooltip:AddLine(key[2], r, g, b)
		end
		GameTooltip:Show()
	end)
	left:SetScript("OnLeave", function() GameTooltip:Hide() end)
	self.slimLevel, self.slimXP, self.slimShare = level, xp, share
	-- Slate: resting reads here as a word; a badge has no room on the
	-- small seal.
	if self:Slate() then
		local rest = caption(left, "Resting")
		rest:SetPoint("LEFT", share, "RIGHT", 14, 0)
		rest:SetTextColor(Stoa:Color("mana"))
		rest:Hide()
		self.slimRest = rest
	end

	-- Right: the readouts, laid right to left so Company keeps the corner.
	local right = CreateFrame("Frame", nil, frame)
	right:SetPoint("RIGHT", frame, "TOPRIGHT", -inset, -SLIM_HEIGHT / 2)
	right:SetSize(10, SLIM_HEIGHT - 8)
	local reads = {}
	local function readout(key, label)
		local button = CreateFrame("Button", nil, right)
		button:SetHeight(SLIM_HEIGHT - 8)
		local cap = caption(button, label)
		cap:SetPoint("LEFT")
		local value = text(button, "serif", Stoa.typeSize.name, "text")
		value:SetPoint("LEFT", cap, "RIGHT", 8, 0)
		local note = text(button, "sans", Stoa.typeSize.body, "muted")
		note:SetPoint("LEFT", value, "RIGHT", 8, 0)
		button.cap, button.value, button.note = cap, value, note
		reads[key] = button
		return button
	end
	readout("ready", "Ready")
	readout("journey", "Journey")
	local company = readout("company", "Company")
	company:SetScript("OnClick", function()
		if Stoa.modules.Roster then Stoa.modules.Roster:Toggle() end
	end)
	self.slimReads, self.slimRight = reads, right

	-- The card: the right page as it is on the full console, on a panel.
	local card = CreateFrame("Frame", "StoaConsoleCard", UIParent)
	-- Above the quest tracker, which otherwise reads through the card.
	card:SetFrameStrata("HIGH")
	card.stoaRise = UI.intro(card, 0, 6, UI.MOTION.open)
	card:HookScript("OnShow", function(own) own.stoaRise:Play() end)
	card:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", -inset + CARD_PAD, CARD_LIFT)
	card:EnableMouse(true)
	if self:Slate() then
		slatePlate(card)
	else
		local fill = card:CreateTexture(nil, "BACKGROUND")
		fill:SetAllPoints()
		paint(fill, "panel")
		for _, edge in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" } }) do
			local rule = line(card)
			rule:SetPoint(edge[1])
			rule:SetPoint(edge[2])
		end
	end
	card:Hide()
	self.slimCard = card
	local page = self.rightPage
	page:SetParent(card)
	page:ClearAllPoints()
	page:SetPoint("TOPLEFT", card, "TOPLEFT", CARD_PAD, -CARD_PAD)

	-- Open while the mouse is on a readout or the card; a short grace so
	-- the mouse can cross the gap between them.
	local leftAt
	local function over()
		if card:IsShown() and card:IsMouseOver() then return true end
		return right:IsVisible() and right:IsMouseOver()
	end
	card:SetScript("OnUpdate", Stoa:GuardUpdate(function()
		if over() then leftAt = nil return end
		leftAt = leftAt or GetTime()
		if GetTime() - leftAt > 0.35 then card:Hide() end
	end))
	for _, button in pairs(reads) do
		button:SetScript("OnEnter", function()
			if frame:GetHeight() < SLIM_HEIGHT - 1 then return end
			leftAt = nil
			card:Show()
		end)
	end

	self.resourceParts[#self.resourceParts + 1] = left
	self.resourceParts[#self.resourceParts + 1] = right
	self:UpdateSlim()
end

-- Sizes each readout to its words and lays them out from the right.
function Console:LayoutSlim()
	local reads, right = self.slimReads, self.slimRight
	if not reads then return end
	-- What each side has between the screen edge and health or mana.
	local width = Stoa:PlainNumber(self.frame:GetWidth()) or 0
	local room = width / 2 - self:PageInset() - (SLIM_SEAL / 2 + 14 + SLIM_NUMBER + 10 + SLIM_BAR + 12 + 70)
	local x = 0
	for _, key in ipairs({ "company", "ready", "journey" }) do
		local button = reads[key]
		local note = button.note:GetText()
		local wide = button.cap:GetStringWidth() + 8 + button.value:GetStringWidth()
			+ ((note and note ~= "") and (8 + button.note:GetStringWidth()) or 0)
		wide = math.max(20, wide)
		-- On a narrow screen the readouts drop out from the inside.
		local fits = x == 0 or x + wide <= room
		button:SetShown(fits)
		if fits then
			button:SetWidth(wide)
			button:ClearAllPoints()
			button:SetPoint("RIGHT", right, "RIGHT", -x, 0)
			x = x + wide + SLIM_READ_GAP
		end
	end
	right:SetWidth(math.max(10, x - SLIM_READ_GAP))
	local levelWide = self.slimLevel:GetStringWidth()
	self.slimXP:SetShown(self.slimXPWanted and levelWide + 14 + 180 + 12 + 40 <= room)
	self.slimShare:SetShown(self.slimXP:IsShown())
end

-- The readouts say in a few words what the card's columns say in full.
function Console:UpdateSlim()
	local reads = self.slimReads
	if not reads then return end
	-- Ready: bag room, and gear wear once it matters.
	local free = self.bags and self.bags.free:GetText() or ""
	reads.ready.value:SetText(free)
	reads.ready.value:SetTextColor(self.bags.free:GetTextColor())
	local wear = self.gear and self.gear.value:GetText() or ""
	reads.ready.note:SetText(wear ~= "" and ("Gear " .. wear) or "")
	reads.ready.note:SetTextColor(self.gear.value:GetTextColor())
	-- Journey: what's next at the trainer, else the pace.
	local training = self.trainerShort or self.trainerFull or ""
	local pace = self.pace and self.pace:IsShown() and self.pace.toLevel:GetText() or ""
	local cap = self.pace and self.pace.toLevelCap:GetText() or ""
	if training ~= "" then
		reads.journey.value:SetText(training)
		reads.journey.note:SetText("")
	elseif pace ~= "" then
		reads.journey.value:SetText(pace)
		reads.journey.note:SetText(cap)
	else
		reads.journey.value:SetText(self.levelText and self.levelText:GetText() or "")
		reads.journey.note:SetText("")
	end
	-- Company: your party, or who's online.
	local party = GetNumSubgroupMembers and Stoa:PlainNumber(GetNumSubgroupMembers()) or 0
	if party > 0 then
		reads.company.value:SetText((party + 1) .. " in party")
		reads.company.note:SetText("")
	else
		local online = self.onlineCount and self.onlineCount:GetText() or ""
		reads.company.value:SetText((online:gsub(" friends? online", " online")))
		reads.company.note:SetText("")
	end
	-- Left: level and experience.
	local level = Stoa:PlainNumber(UnitLevel("player")) or 0
	local maxLevel = GetMaxPlayerLevel and GetMaxPlayerLevel()
	local atMax = maxLevel and level >= maxLevel
	self.slimLevel:SetText("Level " .. level)
	self.slimXPWanted = not atMax
	if not atMax then
		local xp, xpMax = Stoa:PlainNumber(UnitXP("player")), Stoa:PlainNumber(UnitXPMax("player"))
		if xp and xpMax and xpMax > 0 then
			local rested = Stoa:PlainNumber(GetXPExhaustion and GetXPExhaustion()) or 0
			local kit = Stoa.modules.Kit
			local rate = kit and kit.enabled and kit.Rate and kit:Rate()
			self.slimXP:Set(xp / xpMax, math.min(xp + rested, xpMax) / xpMax, rate and (xp + rate) / xpMax or nil)
			self.slimShare:SetText(math.floor(xp / xpMax * 100) .. "%")
		end
	end
	self:LayoutSlim()
end

-- Mana play on the mana bar (shared with the Halo, see Power.dress): a
-- spark along it for the five-second rule, a shade over what the cast will
-- spend, and, for a druid in a form, a hairline of mana under the bar with
-- the amount in the caption.
function Console:BuildManaPlay(mana, manaCap)
	local db = self.db
	local form = bar(mana, 150, 1, "mana")
	form:SetPoint("TOPLEFT", mana, "BOTTOMLEFT", 0, -1)
	form:SetPoint("TOPRIGHT", mana, "BOTTOMRIGHT", 0, -1)
	form:Hide()
	-- In a fight the game can hide the bar's width (the slim line's bar is
	-- sized by the game's layout); the last width read in the open stands in.
	local lastWidth
	local function barWidth()
		local width = Stoa:PlainNumber(mana:GetWidth())
		if width and width > 0 then lastWidth = width end
		return lastWidth
	end
	self.manaPlay = Stoa.Power.dress(mana, {
		enabled = function(key) return db[key] end,
		place = function(tex, f)
			local width = barWidth()
			if not width then return end
			tex:ClearAllPoints()
			tex:SetPoint("CENTER", mana, "LEFT", f * width, 0)
		end,
		shade = function(tex, from, to)
			local width = barWidth()
			if not width then return end
			tex:ClearAllPoints()
			tex:SetPoint("TOPLEFT", mana, "TOPLEFT", from * width, 0)
			tex:SetPoint("BOTTOMRIGHT", mana, "BOTTOMLEFT", to * width, 0)
		end,
		form = {
			bar = form,
			show = function(current) manaCap:SetText(UI.spaced(current and ("Mana " .. current) or "Mana")) end,
			hide = function() manaCap:SetText(UI.spaced("Mana")) end,
		},
	})
end

function Console:BuildNotes(frame, space)
	local inset, top, rowGap = self:PageInset()
	local page = CreateFrame("Frame", nil, frame)
	page:SetPoint("TOPLEFT", inset, top)
	page:SetSize(420, 110)
	self.leftPage = page

	-- No heading and no "nothing" line: the page is blank until there is a
	-- note, and a note reads as one without a label.
	self.notes = {}
	for i = 1, MAX_NOTES do
		local fs = text(page, "italic", Stoa.typeSize.label, "text")
		fs:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -(i - 1) * rowGap)
		fs:SetPoint("RIGHT", page, "RIGHT")
		fs:SetWordWrap(false)
		self.notes[i] = fs
	end
	self.noteLog = {}
end

-- The right page: three short columns about you, out of combat.
--   Ready: your role, any self-buff you're missing, gear wear as ten cells
--     and bag room as one column per bag.
--   Journey: level and experience, with rest and where an hour at your pace
--     gets you marked on the bar, and the pace as a small line chart.
--   Company: your party, or who's online when you travel alone.
local COLUMN_WIDTH = 196
local COLUMN_GAP = 40

-- A page's caption is the handle of its slot: a chevron shows beside it
-- under the mouse, and a click lists what the slot can hold. Only the
-- caption takes the click, never the page.
local SLOT_DOT, SLOT_DOT_GAP = 5, 4
-- The game's quest list stands in a higher layer than the console, and its
-- frame (and quests faded out where they'd run over the console) still
-- took the mouse over the right-hand cards: Company's caption only
-- answered along its foot. The console's own buttons there stand in the
-- quest list's layer, well above its levels; windows are higher still.
local OVER_TRACKER_LEVEL = 200
function Console.OverTracker(button, lift)
	button:SetFrameStrata("LOW")
	button:SetFrameLevel(OVER_TRACKER_LEVEL + (lift or 0))
end
local function slotHandle(parent, heading)
	local handle = CreateFrame("Button", nil, parent)
	handle.heading = heading
	handle:SetPoint("TOPLEFT", heading, "TOPLEFT", -4, 5)
	handle:SetPoint("BOTTOMRIGHT", heading, "BOTTOMRIGHT", 20, -5)
	-- Above anything else on the page that takes the mouse: Company's
	-- whole column is a button, and it lay over half of this one.
	handle:SetFrameLevel(parent:GetFrameLevel() + 6)
	Console.OverTracker(handle, 6)
	local chevron = UI.glyph(handle, "Chevron", 10, "text")
	chevron:SetPoint("LEFT", heading, "RIGHT", 5, 0)
	chevron:Hide()
	-- Slate: no chevron. A row of dots stands at the card's top right, one
	-- for each of STOA's pages the slot can hold, the one it holds lit: the
	-- card reads as one of several before the mouse is near. The lit dot
	-- takes the accent under the mouse. Not where the slot can't change.
	local slate = UI.slate()
	local dots = {}
	local function rest(own, hot)
		chevron:Hide()
		if not slate then return end
		local held
		for kind, col in pairs(Console.pageColumns or {}) do
			if col == own.column then held = kind end
		end
		local show = held and not (Console.slimCard or Console.db.freeRight)
		local n = 0
		if show then
			for _, entry in ipairs(Console.SLOT_KINDS) do
				if entry[4] == "STOA" or entry[4] == "Level 60" then
					n = n + 1
					local dot = dots[n]
					if not dot then
						dot = UI.circle(own, "ARTWORK", 1, SLOT_DOT)
						dot:SetTexture("Interface\\Buttons\\WHITE8x8")
						dots[n] = dot
					end
					dot.stoaKind = entry[1]
				end
			end
		end
		local r, g, b = Stoa:Color("muted")
		local ar, ag, ab = Stoa:Color("accent")
		for i, dot in ipairs(dots) do
			dot:SetShown(i <= n)
			if i <= n then
				dot:ClearAllPoints()
				dot:SetPoint("RIGHT", heading.stoaDotAt or heading, "LEFT", COLUMN_WIDTH - (n - i) * (SLOT_DOT + SLOT_DOT_GAP), 0)
				if dot.stoaKind ~= held then
					-- Darker than the card, so the other pages read as
					-- holes pressed into it rather than marks drawn on it.
					dot:SetVertexColor(0, 0, 0, hot and 0.7 or 0.5)
				elseif hot then
					dot:SetVertexColor(ar, ag, ab, 1)
				else
					dot:SetVertexColor(r, g, b, 0.9)
				end
			end
		end
		-- Ready's count of jobs stands clear of the dots, just left of the
		-- first one (the badge is placed again whenever its count changes).
		if own.column then
			own.column.stoaFirstDot = n > 0 and dots[1] or nil
			Console.PlaceJobBadge(own.column)
		end
	end
	if slate then handle:SetScript("OnShow", function(own) rest(own) end) end
	handle.Rest = rest
	handle:SetScript("OnEnter", function(own)
		if not Console:CanPick() then return end
		if slate then rest(own, true) else chevron:Show() end
		-- A slot holding a meter keeps its caption unseen: the window's
		-- own title stands in the same spot, and the two ran together.
		heading:SetAlpha(own.dock and 0 or 1)
		heading:SetTextColor(Stoa:Color("text"))
		Console:ShelfHover(own)
		GameTooltip:SetOwner(own, "ANCHOR_TOP")
		GameTooltip:AddLine("Change this card")
		GameTooltip:AddLine("Click to choose what it holds. The arrows above move it, the cross takes it off.", 0.7, 0.7, 0.7, true)
		GameTooltip:Show()
	end)
	handle:SetScript("OnLeave", function(own)
		rest(own)
		Console:ShelfLeave()
		heading:SetTextColor(Stoa:Color("muted"))
		if own.empty then heading:SetAlpha(0) end
		GameTooltip:Hide()
	end)
	handle:SetScript("OnClick", function(own)
		GameTooltip:Hide()
		Console:PickSlot(own)
	end)
	return handle
end

-- Matte (full console): the heading rises into a tab on its card's top
-- edge (the card starts lower, PlaceWells), and the rule, with everything
-- under it, stays where it was. `where` is a second string in the tab.
-- The page dots and Ready's count move down to the rule's line.
function Console.TabCaption(col, heading, rule, where)
	if not (UI.slateMatte() and not Console.db.slim) then return end
	Console.tabbed = true
	local T = SLATE_TAB
	-- Where the card's top now lies, from the heading's old top.
	local _, pageTop = Console:PageInset()
	local cardTop = T.top - pageTop
	heading:ClearAllPoints()
	heading:SetPoint("BOTTOMLEFT", col, "TOPLEFT", 0, cardTop + math.floor((T.tall - Stoa.typeSize.caption) / 2) + 1)
	rule:ClearAllPoints()
	rule:SetPoint("TOPLEFT", col, "TOPLEFT", 0, -(Stoa.typeSize.caption + 6))
	if rule.SetWidth and col.GetWidth then rule:SetPoint("RIGHT", col, "RIGHT") end
	local tab = UI.sliced(col, "BACKGROUND", "CardTop.tga", 0, 6)
	if not tab then return end
	tab:ClearAllPoints()
	tab:SetPoint("BOTTOMLEFT", col, "TOPLEFT", -T.pad, cardTop - 1)
	tab:SetPoint("TOP", col, "TOP", 0, cardTop + T.tall)
	tab:SetPoint("RIGHT", where or heading, "RIGHT", T.pad, 0)
	UI.tint(tab, "panel", SLATE_MATTE.fill)
	local r, g, b = Stoa:Color("panel")
	tab:SetVertexColor(r, g, b, SLATE_MATTE.fill)
	local catch = col:CreateTexture(nil, "BACKGROUND", nil, 1)
	catch:SetTexture(UI.WHITE)
	UI.pixel(catch, "height")
	catch:SetPoint("TOPLEFT", tab, "TOPLEFT", 4, -1)
	catch:SetPoint("TOPRIGHT", tab, "TOPRIGHT", -4, -1)
	UI.tint(catch, "text", UI.LEDGE.catch)
	heading.stoaDotAt, col.stoaTabbed, col.stoaTab = rule, true, tab
end

local function column(col, label)
	-- Slate: captions stay quiet, so the accent is left for where you are
	-- and what wants doing.
	-- Classic: the heading centred over its window, like a carved title.
	local heading = UI.caption(col, label)
	local rule = line(col)
	if UI.classic() then
		heading:SetPoint("TOP", col, "TOPLEFT", COLUMN_WIDTH / 2, 0)
		rule:SetPoint("TOP", heading, "BOTTOM", 0, -6)
	else
		heading:SetPoint("TOPLEFT", col, "TOPLEFT", 0, 0)
		rule:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -6)
	end
	rule:SetWidth(COLUMN_WIDTH)
	-- Slate: the card is the section, so no rule under its heading.
	if UI.slate() then rule:SetAlpha(0) end
	Console.TabCaption(col, heading, rule)
	local handle = slotHandle(col, heading)
	handle.column = col
	-- A page's whole heading row takes the mouse, up to its tools.
	handle:SetPoint("BOTTOMRIGHT", heading, "BOTTOMLEFT", COLUMN_WIDTH, -5)
	handle:Rest()
	return rule
end

function Console:BuildFellowship(frame, space)
	local inset, top, rowGap = self:PageInset()
	local page = CreateFrame("Frame", nil, frame)
	page:SetPoint("TOPRIGHT", -inset, top)
	page:SetSize(COLUMN_WIDTH * 3 + COLUMN_GAP * 2, 110)
	self.rightPage = page
	-- Each column on its own frame, so a narrow screen can drop one
	-- (FitPages) and close the others up to the right.
	local readyCol, journeyCol, companyCol = CreateFrame("Frame", nil, page), CreateFrame("Frame", nil, page), CreateFrame("Frame", nil, page)
	for _, col in ipairs({ readyCol, journeyCol, companyCol }) do col:SetSize(COLUMN_WIDTH, 110) end
	self.pageColumns = { ready = readyCol, journey = journeyCol, company = companyCol }

	-- Ready.
	local ready = column(readyCol, "Ready")
	-- The page's lead lines are a step under the title size, and what they
	-- gave up is air before the line below.
	local role = text(readyCol, "serif", Stoa.typeSize.page, UI.slate() and "text" or "accent")
	role:SetPoint("TOPLEFT", ready, "BOTTOMLEFT", 0, -6)
	-- Click the role to switch spec (SpecSwitch.lua).
	local roleHit = CreateFrame("Button", nil, readyCol)
	roleHit:SetPoint("TOPLEFT", role, -2, 2)
	roleHit:SetPoint("BOTTOMRIGHT", role, 2, -2)
	roleHit:SetScript("OnClick", function(own)
		local switch = Stoa.modules.SpecSwitch
		if switch and not InCombatLockdown() then switch:Toggle(own) end
	end)
	roleHit:SetScript("OnEnter", function() role:SetAlpha(0.8) end)
	roleHit:SetScript("OnLeave", function() role:SetAlpha(1) end)
	-- Small jobs (Jobs below): a gold diamond and "3 small jobs", the list
	-- on hover. Nothing shows when there's nothing to do.
	local note = CreateFrame("Button", nil, readyCol)
	note:SetSize(COLUMN_WIDTH, 13)
	note:SetPoint("TOPLEFT", role, "BOTTOMLEFT", 0, -6)
	note:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	local mark = note:CreateTexture(nil, "ARTWORK")
	mark:SetSize(5, 5)
	mark:SetPoint("LEFT", 1, 0)
	mark:SetRotation(math.rad(45))
	local words = text(note, "sans", Stoa.typeSize.label, "accent")
	words:SetPoint("LEFT", mark, "RIGHT", 6, 0)
	words:SetWordWrap(false)
	note.mark, note.words = mark, words
	note:SetScript("OnEnter", function(own)
		if own.tip then Stoa.modules.Tips:ShowTooltip(own, own.tip) else self:ShowJobs(own) end
	end)
	note:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- Right-click: the new spells are seen, stop listing them. On a tip,
	-- click opens where it lives and right-click marks it as got.
	note:SetScript("OnClick", function(own, mouse)
		local tip = own.tip
		if tip then
			GameTooltip:Hide()
			if mouse == "RightButton" then
				Stoa.modules.Tips:GotIt(tip)
				self:UpdateJobs()
			else
				Stoa.modules.Tips:Open(tip)
			end
			return
		end
		if mouse ~= "RightButton" then return end
		Stoa.char.newSpells = nil
		self:UpdateJobs()
		if own:IsMouseOver() and own:IsShown() then self:ShowJobs(own) end
	end)
	-- Gear: the most worn piece as ten cells, its share on the right.
	local Figures = Stoa.Figures
	local gear = CreateFrame("Button", nil, readyCol)
	gear:SetSize(COLUMN_WIDTH, 12)
	-- Slate: a little lower, so Gear and Bags share their lines with
	-- Journey's two rows on the card beside them.
	gear:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, UI.slate() and -12 or -8)
	local gearLabel = text(gear, "sans", Stoa.typeSize.body, "muted")
	gearLabel:SetPoint("LEFT")
	gearLabel:SetText("Gear")
	local gearValue = text(gear, "sans", Stoa.typeSize.body, "text", "RIGHT")
	gearValue:SetPoint("RIGHT")
	-- Room for "100%" with air before it.
	local cells = Figures.segments(gear, 10, COLUMN_WIDTH - 40 - 44, 6)
	cells:SetPoint("LEFT", gear, "LEFT", 40, 0)
	gear.cells, gear.value = cells, gearValue
	-- Bags: one column per bag, the free count to the right.
	local bags = CreateFrame("Button", nil, readyCol)
	bags:SetSize(COLUMN_WIDTH, 22)
	bags:SetPoint("TOPLEFT", gear, "BOTTOMLEFT", 0, -9)
	local columns = Figures.columns(bags, 5, 6, 22, 3)
	columns:SetPoint("BOTTOMLEFT")
	local free = text(bags, "serif", Stoa.typeSize.name, "text")
	free:SetPoint("BOTTOMLEFT", columns, "BOTTOMRIGHT", 8, 9)
	local of = text(bags, "sans", Stoa.typeSize.caption, "muted")
	of:SetPoint("BOTTOMLEFT", columns, "BOTTOMRIGHT", 8, -1)
	bags.columns, bags.free, bags.of = columns, free, of
	-- Slate: the bags are a row like Gear above them, "Bags" on the left
	-- and "5 free of 26" on the right, on the same 20 pitch as every other
	-- line on the cards (At a glance's rows set it).
	if UI.slate() then
		bags:SetHeight(12)
		bags:ClearAllPoints()
		bags:SetPoint("TOPLEFT", gear, "BOTTOMLEFT", 0, -8)
		columns:SetAlpha(0)
		local bagsLabel = text(bags, "sans", Stoa.typeSize.body, "muted")
		bagsLabel:SetPoint("LEFT")
		bagsLabel:SetText("Bags")
		Stoa:SetFont(of, "sans", Stoa.typeSize.body)
		of:ClearAllPoints()
		of:SetPoint("RIGHT")
		Stoa:SetFont(free, "sans", Stoa.typeSize.body)
		free:ClearAllPoints()
		free:SetPoint("RIGHT", of, "LEFT", -4, 0)
	end
	-- Hover explains, click opens (the same as At a glance's lines).
	for button, key in pairs({ [gear] = "durability", [bags] = "bags" }) do
		button:SetScript("OnEnter", function(own)
			local glance = Stoa.modules.Tally
			if glance and glance.ShowDetail then glance:ShowDetail(own, key) end
			-- Opening the character sheet from STOA's code taints it (an
			-- error on the player frame's health text), so a secure button
			-- that clicks the game's Character button covers this one.
			if glance and glance.CoverRow then glance:CoverRow(own, key) end
		end)
		button:SetScript("OnLeave", function() GameTooltip:Hide() end)
		button:SetScript("OnClick", function()
			local glance = Stoa.modules.Tally
			if glance and glance.Open and not InCombatLockdown() then glance:Open(key) end
		end)
	end
	-- Group buffs you could cast that someone near you lacks.
	local groupBuffs = text(readyCol, "sans", Stoa.typeSize.body, "accent")
	groupBuffs:SetPoint("TOPLEFT", bags, "BOTTOMLEFT", 0, UI.slate() and -8 or -5)
	groupBuffs:SetWidth(COLUMN_WIDTH)
	groupBuffs:SetWordWrap(false)
	self.roleWord, self.roleNote, self.gear, self.bags, self.groupBuffs = role, note, gear, bags, groupBuffs
	if UI.slate() then self:BuildSlateJobs(readyCol, role) end

	-- Journey.
	local journey = column(journeyCol, "Journey")
	-- Without the leather the page sits in a well 110 tall, so its rows
	-- stand a little closer and all of them stay inside it.
	local tight = not self:Art()
	local level = text(journeyCol, "serif", Stoa.typeSize.page, "text")
	-- Slate's cards have the room, and there the lead line of every card
	-- (role, level, a page's title) stands at one height.
	level:SetPoint("TOPLEFT", journey, "BOTTOMLEFT", 0, (tight and not UI.slate()) and -4 or -6)
	-- Earned in the text colour, rest in blue behind it, and an accent mark
	-- where an hour at your pace would take you.
	-- Your share of the level on the same row, at the column's right edge.
	local share = text(journeyCol, "sans", Stoa.typeSize.body, "muted", "RIGHT")
	share:SetPoint("BOTTOMRIGHT", level, "BOTTOMLEFT", COLUMN_WIDTH, 2)
	local xp = Figures.xp(journeyCol, COLUMN_WIDTH, 5)
	xp:SetPoint("TOPLEFT", level, "BOTTOMLEFT", 0, tight and -9 or -11)
	-- The bar's key (earned, rested to, in an hour) on hover, not as a row.
	local xpHover = CreateFrame("Frame", nil, journeyCol)
	xpHover:SetPoint("TOPLEFT", xp, "TOPLEFT", 0, 6)
	xpHover:SetPoint("BOTTOMRIGHT", xp, "BOTTOMRIGHT", 0, -6)
	xpHover:EnableMouse(true)
	xpHover:SetScript("OnEnter", function(own)
		local keys = self.xpKeyWords
		if not keys then return end
		GameTooltip:SetOwner(own, "ANCHOR_TOP")
		GameTooltip:AddLine("Experience")
		for _, key in ipairs(keys) do
			local r, g, b = Stoa:Color(key[1])
			GameTooltip:AddLine(key[2], r, g, b)
		end
		GameTooltip:Show()
	end)
	xpHover:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- The one key kept on the page: what the gold mark is, under the bar's
	-- right end.
	local hourKey = Figures.key(journeyCol, UI.slate() and "text" or "accent")
	hourKey:SetPoint("TOPRIGHT", xp, "BOTTOMRIGHT", 0, -4)
	hourKey:SetText(nil)
	self.levelText, self.levelShare, self.xpBar, self.hourKey = level, share, xp, hourKey
	-- The dungeon kit (Kit.lua): your pace as a line chart over the last
	-- half hour, experience an hour and time to level beside it, and the
	-- nearest watched quest's progress when alone.
	local pace = CreateFrame("Frame", nil, journeyCol)
	pace:SetSize(COLUMN_WIDTH, 26)
	pace:SetPoint("TOPLEFT", xp, "BOTTOMLEFT", 0, tight and -15 or -17)
	local spark = Figures.spark(pace, 54, 18)
	spark:SetPoint("BOTTOMLEFT", 0, 2)
	local perHour = text(pace, "serif", Stoa.typeSize.name, "text")
	perHour:SetPoint("TOPLEFT", pace, "TOPLEFT", 62, 0)
	local perHourCap = text(pace, "sans", Stoa.typeSize.caption, "muted")
	perHourCap:SetPoint("TOPLEFT", perHour, "BOTTOMLEFT", 0, -2)
	-- Time to level halfway along what's left, so the two captions under
	-- the numbers ("xp an hour", "to 12") never run into each other.
	local toLevel = text(pace, "serif", Stoa.typeSize.name, "text")
	toLevel:SetPoint("TOPLEFT", pace, "TOPLEFT", 62 + math.floor((COLUMN_WIDTH - 62) / 2), 0)
	local toLevelCap = text(pace, "sans", Stoa.typeSize.caption, "muted")
	toLevelCap:SetPoint("TOPLEFT", toLevel, "BOTTOMLEFT", 0, -2)
	pace.spark, pace.perHour, pace.perHourCap, pace.toLevel, pace.toLevelCap = spark, perHour, perHourCap, toLevel, toLevelCap
	-- The chart needs two readings before it has a line to draw; until
	-- then the numbers start at the row's left instead of beside a blank.
	function pace:Chart(drawn)
		if self.charted == drawn then return end
		self.charted = drawn
		local left = drawn and 62 or 0
		spark:SetShown(drawn)
		perHour:SetPoint("TOPLEFT", self, "TOPLEFT", left, 0)
		toLevel:SetPoint("TOPLEFT", self, "TOPLEFT", left + math.floor((COLUMN_WIDTH - left) / 2), 0)
	end
	self.paceTight = tight
	-- Slate's taller card has the room for the trainer's line as well.
	self.paceRoom = UI.slate() and not self.db.slim
	pace:Hide()
	-- While the pace is still being worked out, a line of words instead.
	local rate = text(journeyCol, "sans", Stoa.typeSize.body, "muted")
	rate:SetPoint("TOPLEFT", xp, "BOTTOMLEFT", 0, -17)
	rate:SetWidth(COLUMN_WIDTH)
	rate:SetWordWrap(false)
	self.pace = pace
	local quest = text(journeyCol, "italic", Stoa.typeSize.body, "muted")
	quest:SetPoint("TOPLEFT", pace, "BOTTOMLEFT", 0, -9)
	quest:SetWidth(COLUMN_WIDTH)
	quest:SetWordWrap(false)
	-- New spells waiting at your trainer, or the next training level
	-- (Trainer.lua), under the quest line (Console:SettleNext places both).
	local trainer = text(journeyCol, "sans", Stoa.typeSize.body, "accent")
	trainer:SetPoint("TOPLEFT", quest, "TOPLEFT")
	trainer:SetWidth(COLUMN_WIDTH)
	trainer:SetWordWrap(false)
	self.rateNote, self.questNote, self.trainerNote = rate, quest, trainer
	-- Matte: the Journey lines sit in wells, like At a glance's rows.
	if not self.db.slim then
		UI.rowWell(quest, 2)
		UI.rowWell(trainer, 2)
	end

	-- Company.
	local company = column(companyCol, "Company")
	self.members = {}
	for i = 1, 4 do
		local row = CreateFrame("Frame", nil, companyCol)
		row:SetSize(COLUMN_WIDTH, 18)
		row:SetPoint("TOPLEFT", company, "BOTTOMLEFT", 0, -6 - (i - 1) * rowGap)
		local name = text(row, "serif", Stoa.typeSize.label, "text")
		name:SetPoint("LEFT")
		name:SetWidth(90)
		name:SetWordWrap(false)
		local hp = bar(row, COLUMN_WIDTH - 98, 3, "health")
		hp:SetPoint("LEFT", name, "RIGHT", 8, 0)
		row.name, row.hp, row.unit = name, hp, "party" .. i
		self.members[i] = row
	end
	self.alone = text(companyCol, "italic", Stoa.typeSize.label, "muted")
	self.alone:SetPoint("TOPLEFT", company, "BOTTOMLEFT", 0, -6)
	self.alone:SetText("Travelling alone")
	local online = text(companyCol, "sans", Stoa.typeSize.body, "muted")
	online:SetPoint("TOPLEFT", self.alone, "BOTTOMLEFT", 0, UI.slate() and -8 or -4)
	self.onlineCount = online
	-- A few of them by name, so the column says who as well as how many.
	local names = text(companyCol, "serif", Stoa.typeSize.label, "text")
	names:SetPoint("TOPLEFT", online, "BOTTOMLEFT", 0, UI.slate() and -8 or -4)
	names:SetWidth(COLUMN_WIDTH)
	names:SetWordWrap(false)
	self.onlineNames = names

	-- The whole column opens the roster.
	local open = CreateFrame("Button", nil, companyCol)
	open:SetPoint("TOPLEFT", company, "TOPLEFT", 0, 22)
	open:SetSize(COLUMN_WIDTH, 104)
	Console.OverTracker(open, 0)
	open:SetScript("OnClick", function()
		if Stoa.modules.Roster then Stoa.modules.Roster:Toggle() end
	end)
	open:SetScript("OnEnter", function(button)
		GameTooltip:SetOwner(button, "ANCHOR_TOP")
		GameTooltip:AddLine("Company")
		GameTooltip:AddLine("Click for friends and guild online.", 1, 1, 1)
		GameTooltip:Show()
	end)
	open:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- The crest: the shield and the class mark. With the art they stand at
-- the outer ends of the resource row, the shield before HEALTH and the
-- mark after MANA (both sides of the medallion are taken by the docked
-- target and pet), CREST_OUT past the bars' ends and CREST_LIFT above
-- the bars, level with the caption over them. Without the art they sit at
-- the top of the ring, their feet in the band between the portrait and
-- the ring.
local CREST_OUT, CREST_LIFT = 10, 7
local CREST_FOOT = 3

-- Hovering the shield or the mark says what it is and what's left.
local function shieldWords(tip)
	tip:AddLine("Your shield")
	local left = Stoa:PlainNumber(UnitGetTotalAbsorbs and UnitGetTotalAbsorbs("player"))
	if left and left > 0 then
		tip:AddLine(("Absorbs %d more damage"):format(left), Stoa:Color("accent"))
	end
	local r, g, b = Stoa:Color("muted")
	tip:AddLine("Drains as it soaks up damage. In a fight it empties without a number, since the game hides the amount.", r, g, b, true)
	return true
end

function Console:CrestTooltips()
	local function hover(gauge, describe)
		if not gauge then return end
		gauge:EnableMouse(true)
		gauge:SetScript("OnEnter", function(own)
			if InCombatLockdown() then return end
			GameTooltip:SetOwner(own, "ANCHOR_TOP")
			local ok, shown = pcall(describe, GameTooltip)
			if ok and shown then GameTooltip:Show() else GameTooltip:Hide() end
		end)
		gauge:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	hover(self.sealShield, shieldWords)
	if Stoa.Mark and Stoa.Mark.describe then hover(self.sealMark, Stoa.Mark.describe) end
end

function Console:PlaceCrest()
	local shield, mark = self.sealShield, self.sealMark
	if not (shield or mark) then return end
	local size = self.crestSize
	-- The shapes leave room for their shadow down and right, so each is
	-- nudged by half of it to sit centred.
	local drop = math.max(2, math.floor(size * 0.1 + 0.5))
	local nudge = math.floor(drop / 2 + 0.5)
	-- With the art they line up from the right, so the class mark comes
	-- first: shield on the left, mark on the right, as on the Halo.
	local order = { mark, shield }
	local shown = {}
	for _, gauge in ipairs(order) do
		if gauge then
			gauge:ClearAllPoints()
			if gauge:IsShown() then shown[#shown + 1] = gauge end
		end
	end
	-- Hidden ones still need a place for when they show.
	for _, gauge in ipairs(order) do
		if gauge and not gauge:IsShown() then shown[#shown + 1] = gauge end
	end
	if self.youCard then
		-- At the right end of the mana bar's row, the bar drawn in to
		-- make room; your class keeps the row above to its end.
		local n = 0
		for _, gauge in ipairs(shown) do
			gauge:SetPoint("RIGHT", self.youCard, "RIGHT", -YOU_PAD - n * (size + 4) + nudge, nudge - YOU_BAR_APART)
			if gauge:IsShown() then n = n + 1 end
		end
		self:PlaceYouBars(n)
		return
	end
	if self:Art() and self.health and self.mana then
		-- Classic's signs stand at the bars' ends; the crest goes past them.
		local lift = self.healthSign and 0 or CREST_LIFT
		if shield then shield:SetPoint("RIGHT", self.healthSign or self.health, "LEFT", -CREST_OUT + nudge, lift + nudge) end
		if mark then mark:SetPoint("LEFT", self.manaSign or self.mana, "RIGHT", CREST_OUT + nudge, lift + nudge) end
		return
	end
	if self:Matte() then
		if shield then shield:SetPoint("CENTER", self.crestPortrait, "CENTER", -CREST_SOCKET_X + nudge, CREST_SOCKET_Y - nudge) end
		if mark then mark:SetPoint("CENTER", self.crestPortrait, "CENTER", CREST_SOCKET_X + nudge, CREST_SOCKET_Y - nudge) end
		return
	end
	local lift = math.floor(CREST_FOOT + (size - drop) / 2 - drop / 2 + 0.5)
	local apart = (shield and mark and shield:IsShown() and mark:IsShown()) and math.floor(size * 0.6 + 0.5) or 0
	if shield then shield:SetPoint("CENTER", self.crestPortrait, "TOP", nudge - apart, lift) end
	if mark then mark:SetPoint("CENTER", self.crestPortrait, "TOP", nudge + apart, lift) end
end

-- The medallion ring --------------------------------------------------------
-- Round the portrait: a bezel of fine ticks that fill with experience (lit
-- in the accent, the rested stretch in mana blue, the rest faint), and a
-- small plate at its foot with your level. At the level cap the bezel sits
-- evenly lit. A soft glow behind the ring marks moments and then settles:
-- a level gained, a ready check, stepping into rest, low health out of
-- combat. Nothing moves otherwise.

local TICKS = 48
local TICK_LENGTH = 5
local TICK_GAP = 7
local GLOW_SPREAD = 22

-- Slate's card: its fine edge lights with experience, clockwise from the
-- portrait's shoulder, as the dial does round a medallion. Short
-- lengths laid end to end along the edge and round its corners.
local EDGE_PART = 7
local EDGE_CORNER_PARTS = 4
local EDGE_THICK = 1.5
local EDGE_INSET = 0.75
local EDGE_CORNER = 6

function Console:BuildEdge(card)
	local w, h = card:GetWidth() / 2 - EDGE_INSET, card:GetHeight() / 2 - EDGE_INSET
	local r = math.min(EDGE_CORNER, h)
	local arc = math.pi / 2 * r
	local flatW, flatH = w - r, 2 * (h - r)
	-- The portrait stands over the top edge's middle: the run starts at
	-- its right shoulder and ends at its left, so none of it hides.
	local half = YOU_SEAL / 2
	local skip = (h < half and math.sqrt(half * half - h * h) or 0) + 3
	-- Each run: its length, then where and which way a point along it lies.
	local runs = {
		{ flatW - skip, function(d) return skip + d, h, 0 end },
		{ arc, function(d) local a = math.pi / 2 - d / r return w - r + math.cos(a) * r, h - r + math.sin(a) * r, a - math.pi / 2 end },
		{ flatH, function(d) return w, h - r - d, -math.pi / 2 end },
		{ arc, function(d) local a = -d / r return w - r + math.cos(a) * r, -(h - r) + math.sin(a) * r, a - math.pi / 2 end },
		{ 2 * flatW, function(d) return w - r - d, -h, math.pi end },
		{ arc, function(d) local a = -math.pi / 2 - d / r return -(w - r) + math.cos(a) * r, -(h - r) + math.sin(a) * r, a - math.pi / 2 end },
		{ flatH, function(d) return -w, -(h - r) + d, math.pi / 2 end },
		{ arc, function(d) local a = math.pi - d / r return -(w - r) + math.cos(a) * r, h - r + math.sin(a) * r, a - math.pi / 2 end },
		{ flatW - skip, function(d) return -(w - r) + d, h, 0 end },
	}
	local whole = 0
	for _, run in ipairs(runs) do whole = whole + run[1] end
	-- Straight runs in even lengths; each corner in short ones, so no
	-- length pokes out past the curve.
	local parts, before = {}, 0
	for index, run in ipairs(runs) do
		local corner = index % 2 == 0
		local count = corner and EDGE_CORNER_PARTS or math.max(1, math.floor(run[1] / EDGE_PART + 0.5))
		local length = run[1] / count
		for i = 1, count do
			local at = (i - 0.5) * length
			local x, y, angle = run[2](at)
			local part = card:CreateTexture(nil, "OVERLAY", nil, 2)
			part:SetTexture(UI.WHITE)
			part:SetSize(length, EDGE_THICK)
			part:SetPoint("CENTER", card, "CENTER", x, y)
			if part.SetRotation then part:SetRotation(angle) end
			UI.unsnap(part)
			part.stoaAt = (before + at) / whole
			parts[#parts + 1] = part
		end
		before = before + run[1]
	end
	self.ringEdge = true
	return parts
end

function Console:BuildRing(seal, portrait, size)
	local radius = size / 2 + TICK_GAP
	local ticks = {}
	for i = 1, TICKS do
		-- Clockwise from the top, like a dial.
		local angle = math.pi / 2 - (i - 0.5) / TICKS * 2 * math.pi
		local tick = seal:CreateTexture(nil, "ARTWORK", nil, 3)
		tick:SetTexture(UI.WHITE)
		tick:SetSize(1.5, TICK_LENGTH)
		tick:SetPoint("CENTER", portrait, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
		if tick.SetRotation then tick:SetRotation(angle - math.pi / 2) end
		ticks[i] = tick
	end
	self.ringTicks = ticks
	-- Slate: no dial. On its card the card's own edge lights instead
	-- (BuildEdge); the plain seal elsewhere goes without.
	if UI.slate() then
		for _, tick in ipairs(ticks) do tick:Hide() end
		if self.youCard then self.ringTicks = self:BuildEdge(self.youCard) end
	end

	-- The level in the display serif, a size up from the badge's caption, on
	-- an opaque plate so the bezel ticks under it don't read as digits.
	local plate = UI.badge(seal, nil, "accent")
	Stoa:SetFont(plate.text, "serif", Stoa.typeSize.label)
	plate:SetHeight(18)
	plate.fill:SetVertexColor(0, 0, 0, 0.95)
	plate:Set("1", "accent")
	if UI.slate() then
		-- Slate: only the number is in the accent, no wash or edge round it.
		if plate.wash then plate.wash:Hide() end
		if plate.edge then plate.edge:Clear() end
		plate.wash, plate.edge = nil, nil
	end
	plate:SetFrameLevel(seal:GetFrameLevel() + 5)
	if self.youCard then
		-- A small chip at the portrait's lower left.
		Stoa:SetFont(plate.text, "sans", Stoa.typeSize.caption)
		plate:SetHeight(14)
		plate:SetPoint("CENTER", portrait, "BOTTOM", 0, 1)
	else
		plate:SetPoint("CENTER", portrait, "BOTTOM", 0, -TICK_GAP + 1)
	end
	self.levelPlate = plate
	-- Iron and slate: the level on a round iron badge with a gold rim.
	local badgeFile = UI.classic() and not UI.forge() and Console:Art() and UI.classicWall() == "basalt" and "ClassicBasaltBadge"
	if badgeFile then
		plate.fill:SetVertexColor(0, 0, 0, 0)
		if plate.wash then plate.wash:Hide() end
		if plate.edge then plate.edge:Clear() end
		local disc = plate:CreateTexture(nil, "BACKGROUND", nil, 2)
		disc:SetTexture(UI.MEDIA .. "Textures\\" .. badgeFile)
		disc:SetSize(28, 28)
		disc:SetPoint("CENTER", plate, "CENTER")
		plate:ClearAllPoints()
		plate:SetPoint("CENTER", portrait, "BOTTOM", 0, -2)
	end

	-- A soft halo (Tools/art/ring_glow.py), empty over the face.
	local glow = seal:CreateTexture(nil, "BORDER", nil, 4)
	glow:SetTexture(UI.MEDIA .. "Textures\\RingGlow")
	glow:SetSize(size + GLOW_SPREAD * 2, size + GLOW_SPREAD * 2)
	glow:SetPoint("CENTER", portrait, "CENTER")
	glow:SetBlendMode("ADD")
	glow:SetAlpha(0)
	self.ringGlow = glow
	local pulse = glow:CreateAnimationGroup()
	local rise = pulse:CreateAnimation("Alpha")
	rise:SetFromAlpha(0)
	rise:SetToAlpha(0.45)
	rise:SetDuration(0.7)
	rise:SetSmoothing("OUT")
	rise:SetOrder(1)
	local fall = pulse:CreateAnimation("Alpha")
	fall:SetFromAlpha(0.45)
	fall:SetToAlpha(0)
	fall:SetDuration(1.1)
	fall:SetSmoothing("IN")
	fall:SetOrder(2)
	pulse:SetScript("OnFinished", function()
		glow:SetAlpha(0)
		self.pulsesLeft = (self.pulsesLeft or 1) - 1
		if self.pulsesLeft > 0 or self.pulseHold then pulse:Play() else self.moment = nil end
	end)
	self.ringPulse = pulse
end

-- Lights the glow in a state colour. `times` pulses, or `hold` keeps
-- pulsing until Settle; a stronger moment replaces a weaker one.
local MOMENT_RANK = { rest = 1, low = 2, ready = 3, level = 4 }
local MOMENT_TOKEN = { rest = "mana", low = "danger", ready = "accent", level = "accent" }

function Console:Moment(kind, times, hold)
	if not self.ringPulse then return end
	if self.moment and (MOMENT_RANK[self.moment] or 0) > (MOMENT_RANK[kind] or 0) then return end
	self.moment = kind
	self.pulsesLeft = times or 1
	self.pulseHold = hold and true or false
	local r, g, b = Stoa:Color(MOMENT_TOKEN[kind] or "accent")
	self.ringGlow:SetVertexColor(r, g, b)
	if not self.ringPulse:IsPlaying() then self.ringPulse:Play() end
end

function Console:Settle(kind)
	if self.moment == kind then
		self.pulseHold = false
		self.pulsesLeft = 0
	end
end

function Console:UpdateRing()
	local ticks = self.ringTicks
	if not ticks then return end
	local level = Stoa:PlainNumber(UnitLevel("player")) or 0
	local maxLevel = GetMaxPlayerLevel and GetMaxPlayerLevel()
	self.levelPlate:Set(tostring(level), "accent")
	local done, rested = 1, 1
	if not (maxLevel and level >= maxLevel) and not (IsXPUserDisabled and IsXPUserDisabled()) then
		local xp, xpMax = Stoa:PlainNumber(UnitXP("player")), Stoa:PlainNumber(UnitXPMax("player"))
		if xp and xpMax and xpMax > 0 then
			local extra = Stoa:PlainNumber(GetXPExhaustion and GetXPExhaustion()) or 0
			done = xp / xpMax
			rested = math.min(xp + extra, xpMax) / xpMax
		end
	end
	local ar, ag, ab = Stoa:Color("accent")
	local mr, mg, mb = Stoa:Color("mana")
	local tr, tg, tb = Stoa:Color("text")
	-- The card's edge: what's left to earn is a faint line, the
	-- rested stretch is dashed, and at the cap the whole edge glows low.
	local edge = self.ringEdge
	for i, tick in ipairs(ticks) do
		local at = tick.stoaAt or (i - 0.5) / #ticks
		if at <= done then
			tick:SetVertexColor(ar, ag, ab, done >= 1 and (edge and 0.3 or 0.55) or 0.9)
		elseif at <= rested then
			tick:SetVertexColor(mr, mg, mb, (edge and i % 2 == 0) and 0 or 0.75)
		else
			tick:SetVertexColor(tr, tg, tb, edge and 0.14 or 0.16)
		end
	end
end

-- Low health out of combat (the console folds in combat, and health is
-- hidden then anyway): a slow danger pulse until you heal past the line.
local LOW_HEALTH = 0.35

function Console:CheckLowHealth()
	if InCombatLockdown() then return end
	local hp, hpMax = Stoa:PlainNumber(UnitHealth("player")), Stoa:PlainNumber(UnitHealthMax("player"))
	if not hp or not hpMax or hpMax <= 0 or UnitIsDeadOrGhost("player") then
		self:Settle("low")
		return
	end
	if hp / hpMax < LOW_HEALTH then
		if self.moment ~= "low" then self:Moment("low", 1, true) end
	else
		self:Settle("low")
	end
end

-- Updates -------------------------------------------------------------------

function Console:UpdateSeal()
	SetPortraitTexture(self.portrait, "player")
	local resting = IsResting and IsResting() and true or false
	if self.restMark then self.restMark:SetShown(resting and not self.slimRest) end
	if self.slimRest then self.slimRest:SetShown(resting) end
	if resting and self.wasResting == false then self:Moment("rest", 1) end
	self.wasResting = resting
	self:UpdateRing()
	local role = Stoa:GetRole()
	local label = role and Stoa.ROLE_LABELS[role] or ""
	-- A missing self-buff (Inner Fire, an aura, Righteous Fury) shows beside
	-- the role, in the warning colour, so it's caught before the pull.
	local missing = Stoa.missingBuffs
	if missing and #missing > 0 then
		local words = table.concat(missing, "\1"):lower():gsub("^%l", string.upper):gsub("\1", UI.SEP)
		label = ("%s  %s%s|r"):format(label, Stoa:Hex("danger"), words)
	end
	self.roleText:SetText(label)
	if self.youName then
		self.youName:SetText(UnitName("player") or "")
		self.youSub:SetText(UnitClass("player") or "")
		self:PlaceYouBars()
	end
	if self.roleWord then
		self.roleWord:SetText(role and Stoa.ROLE_LABELS[role] or "")
		self:UpdateJobs()
	end
	if self.groupBuffs then self.groupBuffs:SetText(Stoa.groupBuffLine or "") end
end

-- Power that is not mana: rage bone, energy the accent (the Halo's own choice).
local POWER_TOKENS = { [1] = "text", [3] = "accent" }

function Console:UpdateResources()
	setUnitBar(self.health, "player", "health")
	self.healthText:SetText(UnitHealth("player"))
	setUnitBar(self.mana, "player", "power")
	self.manaText:SetText(UnitPower("player"))
	-- Rage and energy wear their own colours, as on the Halo; only mana is
	-- blue. Once a bar has worn another colour it leaves the theme's pass
	-- (which would paint it mana again) and is coloured here.
	local kind = UnitPowerType and Stoa:PlainNumber((UnitPowerType("player")))
	local token = kind and POWER_TOKENS[kind] or "mana"
	if token ~= (self.powerToken or "mana") then
		if not self.powerOwn then
			self.powerOwn = true
			UI.unpaint(self.mana)
			UI.unpaint(self.manaText)
		end
		self.powerToken = token
		self.mana:SetStatusBarColor(Stoa:Color(token))
		self.manaText:SetTextColor(Stoa:Color(token))
	end
	if self.forgeYou then self:ForgeNumbers() end
end

function Console:UpdateFellowship()
	local any = false
	for _, row in ipairs(self.members) do
		if UnitExists(row.unit) then
			any = true
			row.name:SetText(UnitName(row.unit))
			row.name:SetTextColor(classColor(row.unit))
			setUnitBar(row.hp, row.unit, "health")
			row:Show()
		else
			row:Hide()
		end
	end
	self.alone:SetShown(not any)
	self.onlineCount:SetShown(not any)
	if self.onlineNames then self.onlineNames:SetShown(not any) end
	self:UpdateSlim()
end

function Console:UpdateOnline()
	local friends = C_FriendList.GetNumOnlineFriends() or 0
	local _, bnetOnline = 0, 0
	if BNGetNumFriends then _, bnetOnline = BNGetNumFriends() end
	local guild = 0
	if IsInGuild() then
		local _, online = GetNumGuildMembers()
		-- The guild count includes you.
		guild = math.max((online or 1) - 1, 0)
	end
	local total = friends + (bnetOnline or 0) + guild
	self.onlineCount:SetText(total == 1 and "1 friend online" or (total .. " friends online"))
	if self.onlineNames then
		local names = {}
		if C_FriendList and C_FriendList.GetNumFriends then
			for i = 1, C_FriendList.GetNumFriends() or 0 do
				local info = C_FriendList.GetFriendInfoByIndex(i)
				if info and info.connected and #names < 3 then names[#names + 1] = Ambiguate(info.name, "short") end
			end
		end
		self.onlineNames:SetText(table.concat(names, ", "))
	end
	self:UpdateSlim()
end

-- Small jobs ----------------------------------------------------------------
-- One quiet line in the Ready column for the little things worth doing
-- before you head out: a missing self-buff, gear about to break, talent
-- points, a new spell not on a bar, restock items you're short of, a slot
-- you've emptied. Read from what STOA already knows, on the game's events.

local safeCall = Stoa.safe.call
local JOB_SLOTS = {
	[1] = "HEADSLOT", [2] = "NECKSLOT", [3] = "SHOULDERSLOT", [5] = "CHESTSLOT", [6] = "WAISTSLOT",
	[7] = "LEGSSLOT", [8] = "FEETSLOT", [9] = "WRISTSLOT", [10] = "HANDSSLOT", [11] = "FINGER0SLOT",
	[12] = "FINGER1SLOT", [13] = "TRINKET0SLOT", [14] = "TRINKET1SLOT", [15] = "BACKSLOT",
	[16] = "MAINHANDSLOT", [17] = "SECONDARYHANDSLOT", [18] = "RANGEDSLOT",
}
local SLOT_WORDS = { HEADSLOT = "Head", NECKSLOT = "Neck", SHOULDERSLOT = "Shoulder", CHESTSLOT = "Chest",
	WAISTSLOT = "Waist", LEGSSLOT = "Legs", FEETSLOT = "Feet", WRISTSLOT = "Wrist", HANDSSLOT = "Hands",
	FINGER0SLOT = "Ring", FINGER1SLOT = "Ring", TRINKET0SLOT = "Trinket", TRINKET1SLOT = "Trinket",
	BACKSLOT = "Back", MAINHANDSLOT = "Main hand", SECONDARYHANDSLOT = "Off hand", RANGEDSLOT = "Ranged" }

local function slotWord(slot)
	local key = JOB_SLOTS[slot]
	local word = _G[key]
	return (type(word) == "string" and word ~= "") and word or SLOT_WORDS[key]
end

-- Spells you learn from now on, by name, until one is on a bar. The first
-- look only remembers what you know, so nothing old is listed.
function Console:NoteSpells()
	local spells = Stoa.Spells
	if not (spells and spells.each and Stoa.char) then return end
	local char = Stoa.char
	local first = char.knownSpells == nil
	local seen = char.knownSpells or {}
	char.knownSpells = seen
	for name in spells.each() do
		if not seen[name] then
			seen[name] = true
			if not first then
				char.newSpells = char.newSpells or {}
				char.newSpells[name] = true
			end
		end
	end
	self:ClearPlaced()
end

-- A new spell on any bar (any rank) is off the list.
function Console:ClearPlaced()
	local new = Stoa.char and Stoa.char.newSpells
	if not (new and next(new) and GetActionInfo) then return end
	local name = Stoa.Spells.name
	for slot = 1, 120 do
		local kind, id = safeCall(GetActionInfo, slot)
		if kind == "spell" and id then
			local word = name(id)
			if type(word) == "string" and not Stoa:IsSecret(word) and new[word] then new[word] = nil end
		end
	end
	if not next(new) then Stoa.char.newSpells = nil end
end

local function twoHanded()
	local link = GetInventoryItemLink and safeCall(GetInventoryItemLink, "player", 16)
	if not link or not (C_Item and C_Item.GetItemInfoInstant) then return false end
	local _, _, _, equipLoc = safeCall(C_Item.GetItemInfoInstant, link)
	return equipLoc == "INVTYPE_2HWEAPON"
end

-- The list: { words, hint, warn }.
function Console:Jobs()
	local list = {}
	local function add(words, hint, warn) list[#list + 1] = { words, hint, warn } end
	for _, word in ipairs(Stoa.missingBuffs or {}) do
		add((tostring(word):lower():gsub("^%l", string.upper)), "missing", true)
	end
	-- Gear about to break (the Gear row shows the share; this names it).
	if GetInventoryItemDurability then
		local worst, where
		for slot in pairs(JOB_SLOTS) do
			local current, max = safeCall(GetInventoryItemDurability, slot)
			current, max = Stoa:PlainNumber(current), Stoa:PlainNumber(max)
			if current and max and max > 0 and (not worst or current / max < worst) then worst, where = current / max, slot end
		end
		if worst and worst <= 0 then
			add(slotWord(where) .. " is broken", "repair", true)
		elseif worst and worst < 0.25 then
			add(("%s at %d%%"):format(slotWord(where), math.floor(worst * 100 + 0.5)), "repair", true)
		end
	end
	local talents = C_ClassTalents and C_ClassTalents.HasUnspentTalentPoints
	if talents and safeCall(talents) then
		add("Talent points to spend", "talents")
	elseif not talents and UnitCharacterPoints and (Stoa:PlainNumber(safeCall(UnitCharacterPoints, "player")) or 0) > 0 then
		add("Talent points to spend", "talents")
	end
	local new = Stoa.char and Stoa.char.newSpells
	if new and next(new) then
		local names = {}
		for name in pairs(new) do names[#names + 1] = name end
		table.sort(names)
		if #names > 2 then
			add(#names .. " new spells not on a bar", "spellbook")
		else
			for _, name in ipairs(names) do add(name .. " not on a bar", "spellbook") end
		end
	end
	local restock = Stoa.Restock
	local wants = restock and Stoa.modules.Restock and Stoa.modules.Restock.db.enabled and Stoa.char and Stoa.char.restock
	if wants and C_Item and C_Item.GetItemCount then
		for id, want in pairs(wants) do
			local have = Stoa:PlainNumber(safeCall(C_Item.GetItemCount, id, false)) or 0
			if type(want) == "number" and have < want then
				add(("%d %s short"):format(want - have, restock.name(id) or "items"), "next vendor")
			end
		end
	end
	-- A slot you've worn something in that's empty now (not the off hand
	-- behind a two-hander).
	if GetInventoryItemID and Stoa.char then
		local worn = Stoa.char.wornSlots or {}
		Stoa.char.wornSlots = worn
		local both = twoHanded()
		for slot in pairs(JOB_SLOTS) do
			if safeCall(GetInventoryItemID, "player", slot) then
				worn[slot] = true
			elseif worn[slot] and not (slot == 17 and both) then
				add(slotWord(slot) .. " slot is empty", "character")
			end
		end
	end
	-- Enough gold and level for the next riding step (QoL/Rider.lua).
	local riding = Stoa.Rider and Stoa.Rider.Job and Stoa.Rider:Job()
	if riding then add(riding, "riding trainer") end
	return list
end

-- Slate: the small jobs are listed on the Ready card itself, as rows
-- under the role, with their count in a chip beside the heading (the
-- mock-up's Ready card). Two rows fit; the chip and the hover say the
-- rest. While there are jobs the gear row steps aside (worn gear is a
-- job of its own) and the bags close up under the rows.
local SLATE_JOB_ROWS, SLATE_JOB_H = 2, 20

function Console:BuildSlateJobs(col, role)
	local count = UI.badge(col, nil, "accent")
	count:SetPoint("TOPRIGHT", col, "TOPRIGHT", 0, 2)
	count:Hide()
	col.stoaBadge = count
	local rows = {}
	for i = 1, SLATE_JOB_ROWS do
		local row = CreateFrame("Button", nil, col)
		row:SetSize(COLUMN_WIDTH, SLATE_JOB_H)
		row:SetPoint("TOPLEFT", role, "BOTTOMLEFT", 0, -6 - (i - 1) * SLATE_JOB_H)
		UI.rowWell(row, -1)
		local mark = UI.glyph(row, "DiamondSmall", 8, "accent")
		mark:SetPoint("LEFT", 0, 0)
		local words = text(row, "sans", Stoa.typeSize.body, "text")
		words:SetPoint("LEFT", mark, "RIGHT", 6, 0)
		words:SetPoint("RIGHT")
		words:SetWordWrap(false)
		row.mark, row.words = mark, words
		row:SetScript("OnEnter", function(own) self:ShowJobs(own) end)
		row:SetScript("OnLeave", function() GameTooltip:Hide() end)
		row:Hide()
		rows[i] = row
	end
	self.slateJobs = { count = count, rows = rows, col = col }
end

-- Ready's job count: left of the page dots when the card shows them,
-- else at the card's top right.
function Console.PlaceJobBadge(col)
	local badge = col and col.stoaBadge
	if not badge then return end
	badge:ClearAllPoints()
	local first = col.stoaFirstDot
	if first and first:IsShown() then
		badge:SetPoint("RIGHT", first, "LEFT", -6, 0)
	else
		badge:SetPoint("TOPRIGHT", col, "TOPRIGHT", 0, col.stoaTabbed and -14 or 2)
	end
end

-- Fills the Slate job rows; true when they show (the one-line note waits).
function Console:ShowSlateJobs(list)
	local jobs = self.slateJobs
	if not jobs then return false end
	local any = list and #list > 0 and not InCombatLockdown()
	jobs.count:Set(any and tostring(#list) or nil, "accent")
	Console.PlaceJobBadge(jobs.col)
	local last
	for i, row in ipairs(jobs.rows) do
		local job = any and list[i]
		if job then
			row.words:SetText(job[1])
			row.words:SetTextColor(Stoa:Color(job[3] and "danger" or "text"))
			row.mark:SetVertexColor(Stoa:Color(job[3] and "danger" or "accent"))
			-- A new job fades in, like the one-line note does.
			UI.softShow(row, true)
			last = row
		else
			row:Hide()
		end
	end
	-- Gear steps aside while the rows show; the bags hang from whichever
	-- is last.
	self.gear:SetShown(not any)
	self.bags:ClearAllPoints()
	self.bags:SetPoint("TOPLEFT", any and last or self.gear, "BOTTOMLEFT", 0, any and -4 or -8)
	return any and true or false
end

-- Shows the Ready line with a quick fade (one animation, made once).
function Console:ShowNote(note)
	if note:IsShown() then return end
	note:Show()
	if UI.fadeIn then
		note.fade = note.fade or UI.fadeIn(note)
		note.fade:Play()
	end
end

function Console:UpdateJobs()
	local note = self.roleNote
	if not (note and note.words) then return end
	if InCombatLockdown() then
		note:Hide()
		self:ShowSlateJobs(nil)
		return
	end
	local list = self:Jobs()
	self.jobList = list
	note.tip = nil
	if self:ShowSlateJobs(list) then
		note:Hide()
		return
	end
	if #list == 0 then
		-- Nothing to do: a tip's few words instead, muted, the rest on hover.
		local tips = Stoa.modules.Tips
		local tip = tips and tips.Current and tips:Current()
		if not tip then note:Hide() return end
		note.tip = tip
		note.words:SetText(tip[2])
		note.words:SetTextColor(Stoa:Color("muted"))
		note.mark:SetColorTexture(Stoa:Color("muted"))
		self:ShowNote(note)
		return
	end
	local warn = false
	for _, job in ipairs(list) do warn = warn or job[3] end
	local tone = warn and "danger" or "accent"
	note.words:SetText(#list == 1 and list[1][1] or ("%d small jobs"):format(#list))
	note.words:SetTextColor(Stoa:Color(tone))
	note.mark:SetColorTexture(Stoa:Color(tone))
	self:ShowNote(note)
end

function Console:ShowJobs(owner)
	local list = self.jobList
	if not list or #list == 0 then return end
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	GameTooltip:AddLine("Small jobs")
	local mr, mg, mb = Stoa:Color("muted")
	for _, job in ipairs(list) do
		local r, g, b = Stoa:Color(job[3] and "danger" or "text")
		GameTooltip:AddDoubleLine(job[1], job[2], r, g, b, mr, mg, mb)
	end
	if Stoa.char and Stoa.char.newSpells then GameTooltip:AddLine("Right-click to clear the new spells.", mr, mg, mb) end
	GameTooltip:Show()
end

-- Gear wear (the most worn piece) and free bag slots.
local GEAR_SLOTS = { 1, 3, 5, 6, 7, 8, 9, 10, 16, 17, 18 }

function Console:UpdateKit()
	if not self.gear then return end
	local lowest
	if GetInventoryItemDurability then
		for _, slot in ipairs(GEAR_SLOTS) do
			local current, max = GetInventoryItemDurability(slot)
			current, max = Stoa:PlainNumber(current), Stoa:PlainNumber(max)
			if current and max and max > 0 then
				local fraction = current / max
				if not lowest or fraction < lowest then lowest = fraction end
			end
		end
	end
	local share = lowest or 1
	self.gear.cells:Set(share)
	self.gear.value:SetText(math.floor(share * 100 + 0.5) .. "%")
	self.gear.value:SetTextColor(Stoa:Color(share < 0.25 and "danger" or "text"))
	-- Bags: how full each one is, and the free slots in all of them.
	local getFree = C_Container and C_Container.GetContainerNumFreeSlots or GetContainerNumFreeSlots
	local getSize = C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
	local list, free, total = {}, 0, 0
	if getFree and getSize then
		for bag = 0, 4 do
			local size = Stoa:PlainNumber(getSize(bag)) or 0
			if size > 0 then
				local open = Stoa:PlainNumber(getFree(bag)) or 0
				free, total = free + open, total + size
				list[#list + 1] = { (size - open) / size, open == 0 }
			end
		end
	end
	self.bags.columns:Set(list)
	self.bags.free:SetText(free .. " free")
	self.bags.free:SetTextColor(Stoa:Color(free <= 2 and "danger" or "text"))
	self.bags.of:SetText("of " .. total)
	self:UpdateSlim()
end

function Console:UpdateJourney()
	if not self.levelText then return end
	local level = Stoa:PlainNumber(UnitLevel("player")) or 0
	local maxLevel = GetMaxPlayerLevel and GetMaxPlayerLevel()
	self.levelText:SetText("Level " .. level)
	local atMax = maxLevel and level >= maxLevel
	self.xpBar:SetShown(not atMax)
	self.levelShare:SetShown(not atMax)
	if atMax then
		self.hourKey:SetText(nil)
		self.xpKeyWords = nil
		self:UpdateKitLines()
		return
	end
	local xp, xpMax = Stoa:PlainNumber(UnitXP("player")), Stoa:PlainNumber(UnitXPMax("player"))
	if not xp or not xpMax or xpMax <= 0 then return end
	local rested = Stoa:PlainNumber(GetXPExhaustion and GetXPExhaustion()) or 0
	-- Where an hour at your pace would take you, from the kit.
	local kit = Stoa.modules.Kit
	local rate = kit and kit.enabled and kit.Rate and kit:Rate()
	local hour = rate and (xp + rate) / xpMax or nil
	self.xpBar:Set(xp / xpMax, math.min(xp + rested, xpMax) / xpMax, hour)
	local earned = math.floor(xp / xpMax * 100)
	self.levelShare:SetText(earned .. "%")
	local slate = UI.slate()
	local keys = { { slate and "accent" or "text", "Earned " .. earned .. "%" } }
	if rested > 0 then
		keys[#keys + 1] = { "mana", "Rested to " .. math.floor(math.min(xp + rested, xpMax) / xpMax * 100) .. "%" }
	end
	if hour then
		keys[#keys + 1] = slate and { "text", "The light mark: where an hour at your pace gets you" }
			or { "accent", "The gold mark: where an hour at your pace gets you" }
	end
	self.xpKeyWords = keys
	self.hourKey:SetText(hour and "In an hour" or nil)
	self:UpdateKitLines()
end

-- The kit's lines under the experience bar, if the kit is on.
function Console:UpdateKitLines()
	local kit = Stoa.modules.Kit
	if kit and kit.UpdateConsole and kit.enabled then kit:UpdateConsole() end
	local trainer = Stoa.modules.Trainer
	if trainer and trainer.UpdateConsole and trainer.enabled then trainer:UpdateConsole() end
	self:SettleNext()
end

-- Slate: the two lines under the pace read like every other row on the
-- cards, a quiet label on the left and its figure on the right ("Akiris
-- Reed" and "0/10", "To train" and "2 spells"). The note itself becomes
-- the figure, set to the right; the label is a second string beside it.
local function splitLine(console, note, key, label, value)
	local labels = console.nextLabels or {}
	console.nextLabels = labels
	local fs = labels[key]
	if not fs then
		fs = text(note:GetParent(), "sans", Stoa.typeSize.body, "muted")
		fs:SetWordWrap(false)
		fs:SetPoint("LEFT", note, "LEFT")
		Stoa:SetFont(note, "sans", Stoa.typeSize.body)
		labels[key] = fs
	end
	if label then
		note:SetText(value)
		note:SetJustifyH("RIGHT")
		fs:SetText(label)
		local taken = Stoa:PlainNumber(note:GetStringWidth()) or 0
		fs:SetWidth(math.max(20, COLUMN_WIDTH - taken - 10))
	else
		note:SetJustifyH("LEFT")
		fs:SetText("")
	end
	return fs
end

local function questParts(line)
	local count, what = line:match("^(%d+/%d+)%s+(.+)$")
	if count then return what, count end
	what, count = line:match("^(.-):?%s+(%d+/%d+)$")
	if count and what ~= "" then return what, count end
	what = line:match("^Hand in: (.+)$")
	if what then return what, "Hand in" end
end

-- Under the pace, the nearest quest then the trainer line, each full width.
-- The rows flow up: with the pace (or its words) hidden, the quest takes
-- their place, and the trainer takes the quest's when there's no quest.
function Console:SettleNext()
	if not (self.trainerNote and self.questNote) then return end
	local full = self.trainerFull or (self.trainerNote:GetText() or "")
	local training = full ~= ""
	local quest = (self.questNote:GetText() or "") ~= ""
	local questNote, note = self.questNote, self.trainerNote
	questNote:ClearAllPoints()
	local paced = self.pace and self.pace:IsShown()
	if paced then
		questNote:SetPoint("TOPLEFT", self.pace, "BOTTOMLEFT", 0, self.paceTight and -5 or -9)
	elseif self.rateNote and self.rateNote:IsShown() then
		questNote:SetPoint("TOPLEFT", self.rateNote, "BOTTOMLEFT", 0, -6)
	elseif self.xpBar then
		questNote:SetPoint("TOPLEFT", self.xpBar, "BOTTOMLEFT", 0, -17)
	else
		questNote:SetPoint("TOPLEFT", self.pace, "BOTTOMLEFT", 0, -9)
	end
	note:SetText(full)
	note:ClearAllPoints()
	if quest then
		-- Slate's card has the room for the cards' 20 pitch, except under
		-- the pace row, where both lines must still fit.
		note:SetPoint("TOPLEFT", questNote, "BOTTOMLEFT", 0, (UI.slate() and not self.db.slim and not paced) and -8 or -4)
	else
		note:SetPoint("TOPLEFT", questNote, "TOPLEFT")
	end
	questNote:SetShown(quest)
	-- In the well there is one line's room under the pace: the quest has
	-- it, and the trainer's line waits (Ready's small jobs name it too).
	note:SetShown(training and not (self.paceTight and not self.paceRoom and paced and quest))
	if UI.slate() and not self.db.slim then
		local label, value
		if quest then
			local line = self.questLine
			if not line or self.questSplit ~= questNote:GetText() then line = questNote:GetText() end
			self.questLine = line
			label, value = questParts(line)
		end
		splitLine(self, questNote, "quest", label, value):SetShown(quest and label ~= nil)
		self.questSplit = questNote:GetText()
		label, value = nil, nil
		if training and self.trainerKind == "now" then
			label, value = "To train", (full:gsub(" to train", "", 1))
		elseif training and self.trainerKind == "next" then
			local rest = full:match("^Next training: (.+)$")
			if rest then label, value = "Next training", rest end
		end
		splitLine(self, note, "trainer", label, value):SetShown(note:IsShown() and label ~= nil)
	end
	self:UpdateSlim()
end

function Console:AddNote(_, message)
	table.insert(self.noteLog, 1, { text = message, at = GetTime() })
	while #self.noteLog > MAX_NOTES do
		table.remove(self.noteLog)
	end
	self:RenderNotes()
end

function Console:RenderNotes()
	local now = GetTime()
	for i, fs in ipairs(self.notes) do
		local note = self.noteLog[i]
		if note and now - note.at < NOTE_SECONDS then
			fs:SetText(note.text)
			fs:SetAlpha(i == 1 and 1 or 0.7)
		else
			fs:SetText("")
			fs:SetAlpha(0.5)
		end
	end
end

-- Folding -------------------------------------------------------------------
-- How high the folded seal stands over the screen's foot, with a little air.
local SEAL_CLEARANCE = 64
-- The console is not a secure frame, so it can resize in combat.

-- Folded, the chat the console houses loses the leather behind it and
-- floats over the world. A flat dark plate stands in for the leather, so
-- its words stay readable over sand, snow and bright sky.
local CHAT_SHADE = 0.2
-- Slate: a card of its own instead, like the console's, round the chat's
-- button column too. Near solid on a ride, where it also holds the typing
-- strip; lighter in a fight, so less of the world is covered.
local SLATE_CHAT_RIDE, SLATE_CHAT_FIGHT = 0.92, 0.5
local SLATE_CHAT_PAD, SLATE_CHAT_RAIL, SLATE_CHAT_INPUT = 8, 28, 24

function Console:ChatShade()
	local housed = ChatFrame1 and self.HousesChat and self:HousesChat()
	local shade = self.chatShade
	if not housed then
		if shade then shade:SetAlpha(0) end
		if self.chatRideCard then self.chatRideCard:SetAlpha(0) end
		return nil
	end
	if not shade and self:Slate() and not self.db.slim then
		shade = CreateFrame("Frame", nil, UIParent)
		shade:SetFrameStrata("BACKGROUND")
		slatePlate(shade)
		shade:SetAlpha(0)
		shade.stoaCard = true
		self.chatShade = shade
	end
	if shade and shade.stoaCard then
		local look = Stoa.modules.ChatLook
		local on = look and look.enabled and look.db
		local left = SLATE_CHAT_PAD + ((on and on.rail) and SLATE_CHAT_RAIL or 0)
		local foot = 6 + ((self.riding and on and on.input) and SLATE_CHAT_INPUT or 0)
		shade:ClearAllPoints()
		shade:SetPoint("TOPLEFT", ChatFrame1, "TOPLEFT", -left, 10)
		shade:SetPoint("BOTTOMRIGHT", ChatFrame1, "BOTTOMRIGHT", SLATE_CHAT_PAD, -foot)
		return shade, self.riding and SLATE_CHAT_RIDE or SLATE_CHAT_FIGHT
	end
	-- Leather and Matte on a ride: the chat keeps a card too, in the
	-- style's own panel, from the console's top line (where the tabs
	-- stand) down past the typing strip. In a fight they keep the shade.
	local ride = self.chatRideCard
	if self.riding and not self.db.slim then
		if not ride then
			ride = CreateFrame("Frame", nil, UIParent)
			ride:SetFrameStrata("BACKGROUND")
			UI.roundPanel(ride, 1)
			ride:SetAlpha(0)
			ride.stoaCard = true
			self.chatRideCard = ride
		end
		local look = Stoa.modules.ChatLook
		local on = look and look.enabled and look.db
		local left = SLATE_CHAT_PAD + ((on and on.rail) and SLATE_CHAT_RAIL or 0)
		local foot = 6 + ((on and on.input) and SLATE_CHAT_INPUT or 0)
		ride:ClearAllPoints()
		ride:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (self:PageInset()) - left, self:OpenHeight())
		ride:SetPoint("BOTTOMRIGHT", ChatFrame1, "BOTTOMRIGHT", SLATE_CHAT_PAD, -foot)
		if shade then shade:SetAlpha(0) end
		return ride, SLATE_CHAT_RIDE
	elseif ride then
		ride:SetAlpha(0)
	end
	if not shade then
		local holder = CreateFrame("Frame", nil, UIParent)
		holder:SetFrameStrata("BACKGROUND")
		holder:SetPoint("TOPLEFT", ChatFrame1, "TOPLEFT", -8, 6)
		holder:SetPoint("BOTTOMRIGHT", ChatFrame1, "BOTTOMRIGHT", 8, -6)
		shade = holder:CreateTexture(nil, "BACKGROUND")
		shade:SetAllPoints()
		shade:SetColorTexture(0, 0, 0, 1)
		shade:SetAlpha(0)
		self.chatShade = shade
	end
	return shade
end

function Console:SetOpen(open, instant)
	-- Riding (Riding.lua): folded look, but a band tall enough for the
	-- travel line, and the seal halfway between open and folded.
	local riding = open and self.riding
	if riding then open = false end
	local target = riding and (self.RIDE_HEIGHT or SLIM_HEIGHT) or (open and self:OpenHeight() or SPINE_HEIGHT)
	local frame = self.frame
	local from = frame:GetHeight()
	local start = GetTime()

	local pagesAlpha = open and 1 or 0
	-- The slim seal is small already, so it shrinks less into the spine.
	-- Slate's card for you fades whole, its portrait with it.
	local sealScale = (open or self.youCard) and 1 or ((self.db.slim or riding) and 0.6 or 0.4)
	if self.slimCard and not open then self.slimCard:Hide() end
	-- Combat rows that reach down to the folded seal (a raid grid over
	-- three rows) take its place: it fades out for the fight.
	local combatBar = Stoa.modules.CombatBar
	local foot = not open and combatBar and combatBar.enabled and combatBar.FootHeight and combatBar:FootHeight()
	local crowded = foot and foot < SEAL_CLEARANCE or false
	if open then crowded = self.sealCrowded else self.sealCrowded = crowded end

	local chatShade, shadeMost = self:ChatShade()
	shadeMost = shadeMost or CHAT_SHADE

	local function step(progress)
		frame:SetHeight(from + (target - from) * progress)
		if chatShade then chatShade:SetAlpha((open and 1 - progress or progress) * shadeMost) end
		self.leftPage:SetAlpha(open and progress or 1 - progress)
		self.rightPage:SetAlpha(open and progress or 1 - progress)
		for _, page in ipairs(self.extraPages or {}) do
			page:SetAlpha(open and progress or 1 - progress)
		end
		for _, part in ipairs(self.resourceParts) do
			UI.fadeTo(part, open and progress or 1 - progress)
		end
		for _, part in ipairs(self.archParts) do
			local fade = open and progress or 1 - progress
			-- The gold lines fade inside their own colour: a texture's
			-- alpha set over a gradient left the lines plain white after a
			-- fight or a flight, which read as silver.
			if part.stoaDaylit then
				part.stoaGoldFade = fade
				self:PaintDaylitPart(part.stoaDaylit)
			elseif part.stoaGrainCap then
				-- A plain alpha would write over the grain's strength.
				part.stoaCapFade = fade
				part:SetVertexColor(1, 1, 1, UI.grainAlpha() * fade)
			else
				UI.fadeTo(part, fade)
			end
			-- Hidden once folded: the gold lines' gradient keeps its own
			-- alpha through a repaint, so a fade alone left the ring showing.
			part:SetShown(open or progress < 1)
		end
		UI.fadeTo(self.bridge, open and 1 - progress or progress)
		-- The ride card is the whole chat, so its tabs stay on it.
		local tabsStay = riding and chatShade and chatShade.stoaCard
		for _, part in ipairs(self.tabArt or {}) do
			UI.fadeTo(part, tabsStay and 1 or (open and progress or 1 - progress))
		end
		for _, part in ipairs(self.flatParts) do
			UI.fadeTo(part, open and 1 - progress or progress)
		end
		local scale = self.seal:GetScale()
		self.seal:SetScale(scale + (sealScale - scale) * progress)
		-- On the slim line the seal goes altogether in a fight; shrunk, it
		-- only peeked over the folded line.
		if self.db.slim or crowded or self.youCard then self.seal:SetAlpha(open and progress or 1 - progress) end
		-- The shrunk seal is too small to read a shield on; the Halo has it.
		if self.sealShield then self.sealShield:SetAlpha(open and progress or 1 - progress) end
		if self.sealMark then self.sealMark:SetAlpha(open and progress or 1 - progress) end
	end

	if instant then
		step(1)
		frame:SetScript("OnUpdate", nil)
		return
	end

	frame:SetScript("OnUpdate", Stoa:GuardUpdate(function()
		local seconds = Stoa.TRANSITION and (open and Stoa.TRANSITION.out or Stoa.TRANSITION.into) or FOLD_SECONDS
		local progress = math.min((GetTime() - start) / seconds, 1)
		-- Ease out so the fold settles rather than stops.
		progress = 1 - (1 - progress) ^ 3
		step(progress)
		if progress >= 1 then
			frame:SetScript("OnUpdate", nil)
			self.leftPage:SetAlpha(pagesAlpha)
			self.rightPage:SetAlpha(pagesAlpha)
			for _, page in ipairs(self.extraPages or {}) do page:SetAlpha(pagesAlpha) end
		end
	end))
end

-- Another module's page on the console (the tally): it fades with the
-- console's own pages as it folds and opens.
function Console:AddPage(page)
	self.extraPages = self.extraPages or {}
	table.insert(self.extraPages, page)
	page:SetAlpha(self.leftPage and self.leftPage:GetAlpha() or 1)
end

-- Folded in combat, unless the player keeps it open (Settings: In combat).
-- The console only folds when the Halo is there to take its place.
local function shouldBeOpen()
	return Stoa:GetState() == Stoa.STATE_WORLD or Stoa.db.combatConsole ~= "fold"
		or not Stoa:IsModuleEnabled("Halo")
end

function Console:Refold()
	-- Nothing to fold with the console off (Settings, or the Minimal preset).
	if not self.frame then return end
	self:SetOpen(shouldBeOpen(), Stoa.db.foldInstant)
end

-- Fitting the screen --------------------------------------------------------
-- The pages keep clear of the centre: health and mana either side of the
-- medallion, and any action bar Edit Mode has put down over the console.
-- What's left decides how many columns each page shows, so a narrow window
-- or a large UI scale drops a column instead of piling text on text.

-- Bars that may sit over the console out of combat.
local CENTRE_BARS = { "MainActionBar", "MainMenuBar", "MultiBarBottomLeft", "MultiBarBottomRight",
	"StanceBar", "PetActionBar", "PossessActionBar" }
local CLEAR_MARGIN = 18

-- left, bottom, right, top of a frame, in the console's units.
local function rect(frame, scale)
	if not (frame and frame.GetRect and frame.GetEffectiveScale) then return end
	local ok, left, bottom, width, height = pcall(frame.GetRect, frame)
	if not ok or type(left) ~= "number" or type(width) ~= "number" or issecretvalue and issecretvalue(left) then return end
	local k = frame:GetEffectiveScale() / scale
	return left * k, bottom * k, (left + width) * k, (bottom + height) * k
end

-- Classic: a ledge under each row of the bars' buttons, across the board.
function Console:PlaceLedges(left, right)
	local ledges = self.ledges
	if not ledges then return end
	local rows = {}
	local frame = self.frame
	local scale = frame:GetEffectiveScale()
	local _, fb, _, ft = rect(frame, scale)
	if left and fb then
		for _, name in ipairs(CENTRE_BARS) do
			local bar = _G[name]
			if bar and bar.IsShown and bar:IsShown() and bar.actionButtons then
				for _, button in ipairs(bar.actionButtons) do
					local _, b = rect(button, scale)
					if b and button:IsShown() and b < ft then
						b = math.floor(b - fb + 0.5)
						local found = false
						for _, row in ipairs(rows) do
							if math.abs(row - b) <= 4 then found = true break end
						end
						if not found then rows[#rows + 1] = b end
					end
				end
			end
		end
	end
	for i, parts in ipairs(ledges) do
		local row = rows[i]
		local face = parts[1]
		if row then
			face:ClearAllPoints()
			face:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", left + CLASSIC.LEDGE_INSET, row - CLASSIC.LEDGE_DROP)
			face:SetPoint("TOPRIGHT", frame, "BOTTOMLEFT", right - CLASSIC.LEDGE_INSET, row - CLASSIC.LEDGE_DROP)
		end
		for _, part in ipairs(parts) do part:SetShown(row ~= nil) end
	end
end


-- Slate's form chips (Shadowform, a druid's forms): always on the
-- medallion, just left of the card, level with it and running outwards;
-- the target rests on its right (Halo.lua). Pinned to the seal's button,
-- which stays put, so nothing else on the screen moves them.
function Console:PlaceFormChips()
	local forms, seal = Stoa.Forms, _G.StoaSealButton
	if not (seal and forms and forms.SetChipSpot) or InCombatLockdown() then return end
	local size = forms.CHIP_SIZE or 30
	local pitch = size + 6
	if not self.youCard then
		-- Slate's slim line: the small seal has no room beside it, so the
		-- chips sit on the line just past the mana bar's caption.
		if not (self.db.slim and self:Slate()) then return end
		local cap = self.resourceParts and self.resourceParts[6]
		local scale = seal:GetEffectiveScale()
		local sl, sb, sr, st = rect(seal, scale)
		local cl, cb, cr, ct = rect(cap, scale)
		if not (sl and cl) then return end
		local x, y = cr - (sl + sr) / 2 + 16 + size / 2, (cb + ct) / 2 - (sb + st) / 2
		local was = self.formSpot
		if was and math.abs(was[1] - x) < 0.5 and math.abs(was[2] - y) < 0.5 then return end
		self.formSpot = { x, y, pitch }
		forms:SetChipSpot(seal, "CENTER", x, y, pitch)
		return
	end
	local x, y, step = -(YOU_W / 2 + 8 + size / 2), 0, -pitch
	local was = self.formSpot
	if was and math.abs(was[1] - x) < 0.5 and math.abs(was[2] - y) < 0.5 and was[3] == step then return end
	self.formSpot = { x, y, step }
	forms:SetChipSpot(seal, "CENTER", x, y, step)
end

-- How far either side of the console's centre the pages must stay out of.
function Console:CentreClear()
	local frame = self.frame
	if not frame then return 340, 340 end
	local scale = frame:GetEffectiveScale()
	local cl, _, cr, ctop = rect(frame, scale)
	if not cl then return 340, 340 end
	local centre = (cl + cr) / 2
	local left, right = 0, 0
	local function take(other, mustOverlap)
		local l, b, r = rect(other, scale)
		if not l then return end
		if mustOverlap and b >= ctop then return end
		left = math.max(left, centre - l)
		right = math.max(right, r - centre)
	end
	if self.youCard then
		take(self.youCard)
	else
		take(self.health)
		take(self.mana)
	end
	for _, name in ipairs(CENTRE_BARS) do
		local bar = _G[name]
		if bar and bar.IsShown and bar:IsShown() then
			-- Classic's bay hugs the buttons: a bar's frame can run past them.
			local buttons = self.bays and bar.actionButtons
			if buttons then
				for _, button in ipairs(buttons) do
					if button:IsShown() then take(button, true) end
				end
			else
				take(bar, true)
			end
		end
	end
	return left + CLEAR_MARGIN, right + CLEAR_MARGIN
end

-- Dividers: a faint gold hairline in each gap between the console's zones
-- (chat, At a glance, the bars round the seal, the pages), fading out at
-- both ends, with a small diamond at its middle. Placed by FitPages.
function Console:BuildDividers(frame)
	local holder = CreateFrame("Frame", nil, frame)
	holder:SetAllPoints()
	self.dividers = {}
	for i = 1, 3 do
		local div = CreateFrame("Frame", nil, holder)
		div:SetWidth(5)
		local upper, lower = div:CreateTexture(nil, "ARTWORK"), div:CreateTexture(nil, "ARTWORK")
		upper:SetWidth(1)
		upper:SetPoint("TOP")
		upper:SetPoint("BOTTOM", div, "CENTER")
		lower:SetWidth(1)
		lower:SetPoint("TOP", div, "CENTER")
		lower:SetPoint("BOTTOM")
		-- Depth: a dark crease just left of the gold, so the line reads as
		-- tooled into the leather (light from the top right), and a dark
		-- seat a pixel wider under the diamond.
		local creaseUp, creaseDown = div:CreateTexture(nil, "BORDER"), div:CreateTexture(nil, "BORDER")
		creaseUp:SetWidth(1)
		creaseUp:SetPoint("TOPRIGHT", upper, "TOPLEFT")
		creaseUp:SetPoint("BOTTOMRIGHT", upper, "BOTTOMLEFT")
		creaseDown:SetWidth(1)
		creaseDown:SetPoint("TOPRIGHT", lower, "TOPLEFT")
		creaseDown:SetPoint("BOTTOMRIGHT", lower, "BOTTOMLEFT")
		local seat = div:CreateTexture(nil, "ARTWORK")
		seat:SetSize(7, 7)
		seat:SetPoint("CENTER", -0.5, -0.5)
		seat:SetRotation(math.rad(45))
		local mark = div:CreateTexture(nil, "OVERLAY")
		mark:SetSize(5, 5)
		mark:SetPoint("CENTER")
		mark:SetRotation(math.rad(45))
		div.upper, div.lower, div.mark = upper, lower, mark
		div.creaseUp, div.creaseDown, div.seat = creaseUp, creaseDown, seat
		div:Hide()
		self.dividers[i] = div
	end
	self:PaintDividers()
	self:AddPage(holder)
end

function Console:PaintDividers()
	if not self.dividers then return end
	local r, g, b = Stoa:Color("accent")
	-- Matte: a moulded seam, a dark line with a faint lit edge and no diamond.
	local matte = self:Matte()
	local lineAlpha, creaseAlpha = 0.4, 0.5
	if matte then r, g, b, lineAlpha, creaseAlpha = 1, 1, 1, 0.04, 0.6 end
	for _, div in ipairs(self.dividers) do
		div.upper:SetColorTexture(1, 1, 1, 1)
		div.lower:SetColorTexture(1, 1, 1, 1)
		-- Clear at the ends, strongest at the diamond.
		if CreateColor and div.upper.SetGradient then
			local clear, solid = CreateColor(r, g, b, 0), CreateColor(r, g, b, lineAlpha)
			pcall(div.upper.SetGradient, div.upper, "VERTICAL", solid, clear)
			pcall(div.lower.SetGradient, div.lower, "VERTICAL", clear, solid)
		else
			div.upper:SetColorTexture(r, g, b, lineAlpha * 0.75)
			div.lower:SetColorTexture(r, g, b, lineAlpha * 0.75)
		end
		div.creaseUp:SetWidth(matte and 2 or 1)
		div.creaseDown:SetWidth(matte and 2 or 1)
		div.mark:SetColorTexture(r, g, b, matte and 0 or 0.7)
		div.seat:SetColorTexture(0, 0, 0, matte and 0 or 0.55)
		for _, crease in ipairs({ div.creaseUp, div.creaseDown }) do
			crease:SetColorTexture(1, 1, 1, 1)
			if CreateColor and crease.SetGradient then
				local clear, dark = CreateColor(0, 0, 0, 0), CreateColor(0, 0, 0, creaseAlpha)
				local top, bottom = crease == div.creaseUp and dark or clear, crease == div.creaseUp and clear or dark
				pcall(crease.SetGradient, crease, "VERTICAL", top, bottom)
			else
				crease:SetColorTexture(0, 0, 0, creaseAlpha * 0.7)
			end
		end
	end
end

-- Puts each hairline in the middle of its gap, or hides it when the gap
-- is too narrow or one side is missing. x is from the console's left.
local DIVIDER_ROOM = 24

function Console:PlaceDividers(width, leftClear, rightClear)
	local dividers = self.dividers
	if not dividers then return end
	local inset, top = self:PageInset()
	local centre = width / 2
	local spots = {}
	local tally = Stoa.modules.Tally
	local glance = tally and tally.enabled and tally.page
	local glanceShown = glance and glance:IsShown()
	local chatRight = (self:HousesChat() or self:DocksChat()) and (inset + 440) or nil
	local barsLeft, barsRight = centre - leftClear + CLEAR_MARGIN, centre + rightClear - CLEAR_MARGIN
	if glanceShown then
		local gl = inset + 484
		local gr = gl + (Stoa:PlainNumber(glance:GetWidth()) or 0)
		if chatRight then spots[1] = { chatRight, gl } end
		spots[2] = { gr, barsLeft }
	elseif chatRight then
		spots[2] = { chatRight, barsLeft }
	end
	local pageWidth = Stoa:PlainNumber(self.rightPage:GetWidth()) or 0
	if not self.db.freeRight then spots[3] = { barsRight, width - inset - pageWidth } end
	if self.wells then
		self:PlaceWells({
			chatRight and { inset, chatRight },
			-- The same 16 round its content as the page cards (SLATE_PAGE_PAD).
			glanceShown and { inset + 484, inset + 484 + (Stoa:PlainNumber(glance:GetWidth()) or 0), pad = 16, gap = 56 },
			{ barsLeft, barsRight },
			not self.db.freeRight and pageWidth > 1 and { width - inset - pageWidth, width - inset },
		}, top)
	end
	-- Classic's piers stand where the dividers would.
	local on = self.db.dividers ~= false and not self:Slate() and not self.bays
	for i, div in ipairs(dividers) do
		local spot = spots[i]
		if on and spot and spot[2] - spot[1] >= DIVIDER_ROOM then
			div:ClearAllPoints()
			div:SetPoint("TOP", self.frame, "TOPLEFT", math.floor((spot[1] + spot[2]) / 2 + 0.5), top + 2)
			div:SetPoint("BOTTOM", self.frame, "BOTTOMLEFT", math.floor((spot[1] + spot[2]) / 2 + 0.5), 16)
			div:Show()
		else
			div:Hide()
		end
	end
end

-- The right side's shelf ---------------------------------------------------
-- One row of cards, left to right as on screen. A card holds one of STOA's
-- pages (ready, journey, company, and the level 60 pages), a window that
-- docks there (the game's damage meter windows, Details' windows). A
-- page is one card wide, a
-- window one and a half. A screen too narrow for the whole row leaves cards
-- out from the left, nearest the bars, and the settings say which; the row
-- itself keeps them. Cards are changed, moved and removed on the cards; a
-- ghost card left of the row adds one where there's room.
local SHELF = { default = { "ready", "journey", "company" } }
local PAGE_KINDS = { ready = true, journey = true, company = true }
local DOCK_WIDTH = 240
-- { kind, label, what it shows, group }: the list the console's captions
-- and the settings' tiles both offer.
Console.SLOT_KINDS = {
	{ "ready", "Ready", "Small jobs before you go", "STOA" },
	{ "journey", "Journey", "Level, rest and your pace", "STOA" },
	{ "company", "Company", "Your party, or who's online", "STOA" },
	{ "meter1", "Meter 1", "The game's damage meter", "Meters" },
	{ "meter2", "Meter 2", "Its second window", "Meters" },
	{ "meter3", "Meter 3", "Its third window", "Meters" },
	{ "details1", "Details 1", "Details' first window", "Meters" },
	{ "details2", "Details 2", "Details' second window", "Meters" },
}

-- More pages (Pages.lua): { label, build }. A page costs nothing until it
-- is put on the shelf, when its column is built once.
local EXTRA_PAGES = {}

-- build(col, kit) draws the page on its column; kit carries the column's
-- width, and `heading(label)`, which draws the caption and its rule and
-- returns the rule to hang the rest from. `note` says what it shows.
function Console:RegisterPage(kind, label, build, note)
	if PAGE_KINDS[kind] then return end
	PAGE_KINDS[kind] = true
	EXTRA_PAGES[kind] = { label = label, build = build }
	local at = 1
	for i, entry in ipairs(self.SLOT_KINDS) do
		if entry[4] == "STOA" or entry[4] == "Level 60" then at = i + 1 end
	end
	table.insert(self.SLOT_KINDS, at, { kind, label, note or "", "Level 60" })
end

function Console:EnsurePage(kind)
	local extra, cols, page = EXTRA_PAGES[kind], self.pageColumns, self.rightPage
	if not (extra and cols and page) or cols[kind] then return end
	local col = CreateFrame("Frame", nil, page)
	col:SetSize(COLUMN_WIDTH, 110)
	cols[kind] = col
	xpcall(extra.build, Stoa.catch, col, {
		width = COLUMN_WIDTH,
		heading = function(label) return column(col, label) end,
	})
end

function SHELF.width(kind)
	return (PAGE_KINDS[kind] or kind == "empty") and COLUMN_WIDTH or DOCK_WIDTH
end
Console.ShelfWidth = SHELF.width

-- How wide a row of cards stands with gap g between them.
function SHELF.span(list, g)
	local total = math.max(0, #list - 1) * g
	for _, kind in ipairs(list) do total = total + SHELF.width(kind) end
	return total
end

-- Which right-page columns fit, right to left. Company goes first; then
-- Journey at the level cap, Ready while you level.
local PAGE_GAPS = { COLUMN_GAP, 24 }
-- Slate: each page is a card; the air between them matches the chat and
-- At a glance cards on the left.
local SLATE_PAGE_GAPS = { COLUMN_GAP + 16, COLUMN_GAP + 4, 30 }
-- The page cards pad their words a little more than the rest, for
-- breathing room, where the gap between columns allows it.
local SLATE_PAGE_PAD = 16
-- With four cards or more the gaps may close further, down to a thin seam
-- between the cards (Slate's cards pad less as the gap shrinks).
FOURTH.slateGaps = { COLUMN_GAP + 16, COLUMN_GAP + 4, 30, 26, 22 }
FOURTH.gaps = { COLUMN_GAP, 24, 16 }

-- The gaps a row of `count` cards may stand apart at, widest first.
function Console:ShelfGaps(count)
	if count >= 4 then return self:Slate() and FOURTH.slateGaps or FOURTH.gaps end
	return self:Slate() and not self.slimCard and SLATE_PAGE_GAPS or PAGE_GAPS
end

-- The shelf as saved, left to right. The first time it's made from the
-- old four slots, where slot 4 stood left of the other three.
function Console:Shelf()
	local db = self.db
	if type(db.shelf) ~= "table" then
		local list = {}
		if type(db.slot4) == "string" and db.slot4 ~= "empty" then list[1] = db.slot4 end
		for n = 1, 3 do
			local kind = db["slot" .. n]
			if type(kind) == "string" then list[#list + 1] = kind end
		end
		db.shelf = list
	end
	local known = {}
	for _, entry in ipairs(self.SLOT_KINDS) do known[entry[1]] = true end
	local list, seen = {}, {}
	for _, kind in ipairs(db.shelf) do
		if type(kind) == "string" and known[kind] and (kind == "empty" or not seen[kind]) then
			seen[kind] = true
			list[#list + 1] = kind
		end
	end
	return list
end

-- True while the shelf is as STOA ships it: then a narrow screen drops
-- Company first, and Journey or Ready by your level.
function Console:SlotsDefault()
	local s = self:Shelf()
	return #s == 3 and s[1] == "ready" and s[2] == "journey" and s[3] == "company"
end

-- True when the row fits the room on this screen, at its closest gap.
function Console:ShelfFits(list)
	if not self.shelfRoom then return true end
	local gaps = self:ShelfGaps(#list)
	return SHELF.span(list, gaps[#gaps]) <= self.shelfRoom
end

function Console:ShelfSave(list)
	self.db.shelf = list
	if self.shelfTools then self.shelfTools:Hide() end
	Stoa:AfterCombat(function() if self.FitPages then self:FitPages() end end)
	Stoa:Fire("STOA_OPTION_CHANGED", "slots")
end

-- What putting `kind` on card i does (i nil: a new card at the left end).
-- Something already on the shelf trades places with it. Returns the new
-- row and the cards it leaves no room for, from the left; a row that
-- didn't fit before loses nothing (the screen leaves those out instead).
function Console:ShelfPlan(i, kind)
	local list = self:Shelf()
	local fitted = self:ShelfFits(list)
	local j
	if kind ~= "empty" then
		for n, held in ipairs(list) do if held == kind then j = n end end
	end
	if j and j == i then return list, {} end
	if j and i then
		list[j], list[i] = list[i], kind
	elseif j then
		table.remove(list, j)
		table.insert(list, 1, kind)
	elseif i then
		list[i] = kind
	else
		table.insert(list, 1, kind)
	end
	local out = {}
	while fitted and #list > 1 and not self:ShelfFits(list) do
		out[#out + 1] = table.remove(list, list[1] == kind and 2 or 1)
	end
	return list, out
end

function Console:ShelfPut(i, kind)
	self:ShelfSave((self:ShelfPlan(i, kind)))
end

function Console:ShelfMove(i, step)
	local list = self:Shelf()
	local j = i + step
	if not (list[i] and list[j]) then return end
	list[i], list[j] = list[j], list[i]
	self:ShelfSave(list)
end

function Console:ShelfRemove(i)
	local list = self:Shelf()
	if not list[i] then return end
	table.remove(list, i)
	self:ShelfSave(list)
end

-- The shelf is the player's to change on the full console, out of a
-- fight, while the right side isn't left free.
function Console:CanPick()
	return not (self.slimCard or self.db.freeRight or InCombatLockdown())
end

-- Which card a caption belongs to, by its place on the shelf.
function Console:ShelfIndex(handle)
	if handle.slot then return handle.slot end
	for kind, col in pairs(self.pageColumns or {}) do
		if col == handle.column then
			for n, held in ipairs(self:Shelf()) do
				if held == kind then return n end
			end
		end
	end
end

-- A caption (or the ghost) was clicked: the list of what a card can hold,
-- above it, each line saying what else picking it does.
local picker
function Console:PickSlot(handle)
	local window = Stoa.SettingsWindow
	if not (self:CanPick() and window and window.OpenMenu) then return end
	local n = not handle.add and self:ShelfIndex(handle) or nil
	if not (n or handle.add) then return end
	local list, labels = self:Shelf(), {}
	for _, entry in ipairs(self.SLOT_KINDS) do labels[entry[1]] = entry[2] end
	local options = {}
	for _, entry in ipairs(self.SLOT_KINDS) do
		local kind, label, note = entry[1], entry[2], nil
		if kind ~= list[n] then
			for m, held in ipairs(list) do
				if held == kind and kind ~= "empty" then note = n and "trades places" or "moves here" end
			end
			local _, out = self:ShelfPlan(n, kind)
			if #out > 0 then
				local names = {}
				for _, k in ipairs(out) do names[#names + 1] = labels[k] or k end
				note = "swaps out " .. table.concat(names, " and ")
			end
		end
		if note then label = ("%s  |cff7f858c%s|r"):format(label, note) end
		options[#options + 1] = { kind, label }
	end
	picker = picker or {}
	picker.options = options
	picker.get = function() return n and self:Shelf()[n] or nil end
	picker.set = function(kind) self:ShelfPut(n, kind) end
	window.OpenMenu(handle, picker, true)
end

-- A slot's caption at its column's top: left, or centred in Classic.
function Console:PlaceSlotHeading(heading, page, x, w)
	if UI.classic() then
		heading:SetPoint("TOP", page, "TOPLEFT", x + w / 2, 0)
	else
		heading:SetPoint("TOPLEFT", page, "TOPLEFT", x, 0)
	end
end

-- An empty card, or one kept for a window that isn't there, keeps a quiet
-- caption, seen only under the mouse.
function Console:EmptyHandle(n)
	self.emptyHandles = self.emptyHandles or {}
	local handle = self.emptyHandles[n]
	if not handle then
		local heading = caption(self.rightPage, "Empty")
		handle = slotHandle(self.rightPage, heading)
		handle.heading, handle.empty, handle.slot = heading, true, n
		handle:Rest()
		heading:SetAlpha(0)
		self.emptyHandles[n] = handle
	end
	return handle
end

-- The ghost card left of the row: "+ Add" and what the room holds. Seen
-- out of a fight only, under the mouse, while a card's caption is under
-- it, or while the settings show the shelf; never left standing.
function Console:ShelfGhost()
	local ghost = self.shelfGhost
	if ghost then return ghost end
	ghost = CreateFrame("Button", nil, self.rightPage)
	Console.OverTracker(ghost, 6)
	ghost.back = UI.pillFill(ghost, 0)
	ghost.back:SetVertexColor(0, 0, 0, 0.25)
	ghost.edge = UI.pillEdge(ghost, 0)
	ghost.label = caption(ghost, "+ Add")
	ghost.label:SetPoint("CENTER", 0, 7)
	ghost.note = text(ghost, "sans", Stoa.typeSize.caption, "muted")
	ghost.note:SetPoint("TOP", ghost.label, "BOTTOM", 0, -5)
	ghost.note:SetJustifyH("CENTER")
	ghost.note:SetSpacing(2)
	ghost.add = true
	ghost:SetScript("OnEnter", function(own) own.over = true Console:ShelfReveal() end)
	ghost:SetScript("OnLeave", function(own) own.over = nil Console:ShelfReveal() end)
	ghost:SetScript("OnClick", function(own) Console:PickSlot(own) end)
	ghost:SetAlpha(0)
	self.shelfGhost = ghost
	return ghost
end

function Console:ShelfReveal()
	local ghost = self.shelfGhost
	if not ghost then return end
	local on = self:CanPick() and (ghost.over or self.shelfHot or self.shelfSettings) and true or false
	ghost:SetAlpha(on and 1 or 0)
	ghost.edge:Set(Stoa:Color(ghost.over and "accent" or "hairline"))
	ghost.label:SetTextColor(Stoa:Color(ghost.over and "text" or "muted"))
end

-- The tools over a card under the mouse: move it left or right, or take it
-- off the shelf. A click on its caption changes what it holds.
local TOOL = 18
function Console:ShelfTools()
	local bar = self.shelfTools
	if bar then return bar end
	bar = CreateFrame("Frame", nil, self.rightPage)
	bar:SetSize(TOOL * 3 + 6, TOOL)
	Console.OverTracker(bar, 8)
	bar.buttons = {}
	local specs = { { "Chevron", true, -1, "Move left" }, { "Chevron", false, 1, "Move right" }, { "Cross", false, 0, "Take off the shelf" } }
	for i, spec in ipairs(specs) do
		local b = CreateFrame("Button", nil, bar)
		b:SetSize(TOOL, TOOL)
		b:SetPoint("LEFT", (i - 1) * (TOOL + 3), 0)
		b.back = UI.pillFill(b, 0)
		b.back:SetVertexColor(0, 0, 0, 0.75)
		b.edge = UI.pillEdge(b, 0)
		b.edge:Set(Stoa:Color("hairline"))
		b.glyph = UI.glyph(b, spec[1], 10, "text")
		b.glyph:SetPoint("CENTER")
		if spec[2] then b.glyph:SetTexCoord(1, 0, 0, 1) end
		b.step, b.tip = spec[3], spec[4]
		b:SetScript("OnEnter", function(own)
			own.edge:Set(Stoa:Color("accent"))
			GameTooltip:SetOwner(own, "ANCHOR_TOP")
			GameTooltip:AddLine(own.tip)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function(own)
			own.edge:Set(Stoa:Color("hairline"))
			GameTooltip:Hide()
			Console:ShelfLeave()
		end)
		b:SetScript("OnClick", function(own)
			GameTooltip:Hide()
			local n = bar.index
			if not (n and Console:CanPick()) then return end
			if own.step == 0 then Console:ShelfRemove(n) else Console:ShelfMove(n, own.step) end
		end)
		bar.buttons[i] = b
	end
	bar:Hide()
	self.shelfTools = bar
	return bar
end

-- A card's caption came under the mouse: its tools over its top right.
function Console:ShelfHover(handle)
	self.shelfHot = handle
	local n = self:CanPick() and self:ShelfIndex(handle)
	local list = self:Shelf()
	if n and list[n] and handle.heading then
		local bar = self:ShelfTools()
		bar.index = n
		local ends = { n > 1, n < #list, true }
		for i, b in ipairs(bar.buttons) do
			b:SetEnabled(ends[i])
			b:SetAlpha(ends[i] and 1 or 0.3)
		end
		bar:ClearAllPoints()
		bar:SetPoint("BOTTOMRIGHT", handle.heading, "TOPLEFT", SHELF.width(list[n]), 7)
		bar:Show()
	end
	self:ShelfReveal()
end

-- The mouse left a caption or a tool: the tools go a moment later, unless
-- it went on to the other.
function Console:ShelfLeave()
	C_Timer.After(0.6, function()
		local bar, hot = self.shelfTools, self.shelfHot
		if (bar and bar:IsShown() and bar:IsMouseOver()) or (hot and hot:IsMouseOver()) then return end
		if bar then bar:Hide() end
		self.shelfHot = nil
		self:ShelfReveal()
	end)
end

-- A dock card's caption names what it waits for ("METER 2") and shows
-- while that window is missing; with the window there it is seen only
-- under the mouse, like an empty card's.
local function dockWindow(kind)
	local n = kind:match("%d+$")
	local frame = _G[(kind:find("^meter") and "DamageMeterSessionWindow" or "DetailsBaseFrame") .. (n or "")]
	return type(frame) == "table" and frame.IsVisible and frame:IsVisible()
end
function Console:SettleDockHandles()
	for _, handle in pairs(self.emptyHandles or {}) do
		local kind = handle.dock
		local label = "Empty"
		if kind then
			for _, entry in ipairs(self.SLOT_KINDS) do
				if entry[1] == kind then label = entry[2] end
			end
		end
		handle.heading:SetText(UI.spaced(label))
		handle.empty = not kind or dockWindow(kind) or false
		if not handle:IsMouseOver() then handle.heading:SetAlpha(handle.empty and 0 or 1) end
	end
end

-- Hands each docking window its place, or nil when it has none. Places
-- are from the screen's bottom right corner, since the console folds.
function Console:PlaceDocks(spots)
	local docked = next(spots) ~= nil
	if docked ~= (self.docked or false) then
		self.docked = docked
		if self.ReplaceMenu then self:ReplaceMenu() end
	end
	local meters, looks = Stoa.modules.Meters, Stoa.Looks
	for n = 1, 3 do
		if meters and meters.Dock then xpcall(meters.Dock, Stoa.catch, meters, n, spots["meter" .. n]) end
	end
	for n = 1, 2 do
		if looks and looks.DockDetails then xpcall(looks.DockDetails, Stoa.catch, looks, n, spots["details" .. n]) end
	end
end

function Console:FitPages()
	local frame, page, cols = self.frame, self.rightPage, self.pageColumns
	if not (frame and page and cols) then return end
	local width = frame:GetWidth()
	if type(width) ~= "number" or (issecretvalue and issecretvalue(width)) then return end
	local inset = self:PageInset()
	local _, rightClear = self:CentreClear()
	local room = width / 2 - rightClear - inset
	-- On the slim console's card the columns have the room they need.
	if self.slimCard then room = COLUMN_WIDTH * 3 + COLUMN_GAP * 2 end
	-- The player keeps the right side for something of their own (a meter
	-- from another addon, say): no columns, on the full console only.
	local free = self.db.freeRight and not self.slimCard
	self.shelfRoom = not (free or self.slimCard) and room or nil
	if self.shelfTools then self.shelfTools:Hide() end

	local capped = (GetMaxPlayerLevel and (Stoa:PlainNumber(UnitLevel("player")) or 0) >= GetMaxPlayerLevel())
	local shelf = self:Shelf()
	local shipped = self.slimCard or self:SlotsDefault()
	local orders
	if shipped then
		-- The slim card always holds the three pages.
		shelf = SHELF.default
		orders = {
			{ "ready", "journey", "company" },
			{ "ready", "journey" },
			{ capped and "ready" or "journey" },
		}
	else
		-- The player's row: as arranged, leaving cards out from the left
		-- when the screen is narrow.
		orders = {}
		for _, kind in ipairs(shelf) do self:EnsurePage(kind) end
		for first = 1, #shelf do
			local order = {}
			for i = first, #shelf do order[#order + 1] = shelf[i] end
			orders[#orders + 1] = order
		end
	end
	if free then orders = {} end
	local chosen, gap = {}, COLUMN_GAP
	for _, order in ipairs(orders) do
		for _, g in ipairs(self:ShelfGaps(#order)) do
			if SHELF.span(order, g) <= room then
				chosen, gap = order, g
				break
			end
		end
		if #chosen > 0 then break end
	end
	local total = SHELF.span(chosen, gap)
	-- Each shown card's place on the shelf; the rest are left out.
	local places, taken = {}, {}
	for i, key in ipairs(chosen) do
		local at = shipped and nil or (#shelf - #chosen + i)
		if shipped then
			for n, held in ipairs(shelf) do if held == key then at = n end end
		end
		places[i], taken[at or 0] = at, true
	end
	local leftOut = {}
	if not free then
		for n, kind in ipairs(shelf) do
			if not taken[n] and not shipped then leftOut[#leftOut + 1] = kind end
		end
	end
	self.shelfLeftOut = leftOut
	local shown, docks, x = {}, {}, 0
	local usedEmpty = {}
	-- Slate: where each column lies from the console's left, for its card.
	local spans = {}
	self.columnSpans = spans
	local _, pageTop = self:PageInset()
	for i, key in ipairs(chosen) do
		local w = SHELF.width(key)
		if key ~= "empty" then
			local left = width - inset - total + x
			spans[#spans + 1] = { left, left + w, gap = gap, pad = SLATE_PAGE_PAD }
		end
		if cols[key] then
			shown[key] = true
			-- Slate: a page that comes back into view, or moves along the
			-- shelf, fades in there rather than snapping. Not the first
			-- time it is placed, at login.
			local col = cols[key]
			if self:Slate() and col.stoaX and (col.stoaX ~= x or not col:IsShown()) then
				col.stoaIn = col.stoaIn or UI.fadeIn(col)
				col.stoaIn:Play()
			end
			col.stoaX = x
			cols[key]:ClearAllPoints()
			cols[key]:SetPoint("TOPLEFT", page, "TOPLEFT", x, 0)
		elseif places[i] then
			local handle = self:EmptyHandle(places[i])
			handle.heading:ClearAllPoints()
			self:PlaceSlotHeading(handle.heading, page, x, w)
			usedEmpty[places[i]] = true
			if key ~= "empty" then
				docks[key] = { right = inset + total - x - w, top = self:OpenHeight() + pageTop, width = w, height = page:GetHeight() }
				-- A card kept for a window that isn't there (no second
				-- meter window made, Details not loaded) would be a blank
				-- with nothing to click: it keeps a caption to change it by.
				usedEmpty[places[i]] = key
			end
		end
		x = x + w + gap
	end
	-- The ghost card, left of the row, while the room holds another card:
	-- the same test a real card meets (the row closes up its gaps to take
	-- it), drawn where that card would stand, with its pad, and kept clear
	-- of the cards as they stand now.
	local ghostW, left, right
	local slate = self:Slate() and not self.slimCard
	local cardPad = slate and FOURTH.joinedPad or 0
	local pageLeft = width - inset - total
	local function fitGap(list)
		for _, g in ipairs(self:ShelfGaps(#list)) do
			if SHELF.span(list, g) <= room then return g end
		end
	end
	if not (free or self.slimCard) and #leftOut == 0 then
		for _, probe in ipairs({ "meter1", "empty" }) do
			local trial = { probe }
			for _, kind in ipairs(chosen) do trial[#trial + 1] = kind end
			local g = not ghostW and fitGap(trial)
			if g then
				ghostW = SHELF.width(probe)
				local from = width - inset - SHELF.span(trial, g)
				left = math.max(from - cardPad, width / 2 + rightClear + (slate and SLATE_AIR_LEAST or 0))
				right = from + ghostW + cardPad
				if #chosen > 0 then right = math.min(right, pageLeft - cardPad - (slate and SLATE_AIR_LEAST or COLUMN_GAP / 2)) end
			end
		end
	end
	if ghostW then
		local ghost = self:ShelfGhost()
		local _, top = self:PageInset()
		ghost:ClearAllPoints()
		ghost:SetPoint("TOPLEFT", frame, "TOPLEFT", left, slate and SLATE_TOP or top)
		ghost:SetPoint("BOTTOMRIGHT", frame, "TOPLEFT", right, slate and 0 or (top - math.max(60, page:GetHeight() - 10)))
		if slate then ghost:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", right, SLATE_BOTTOM) end
		ghost.note:SetText(ghostW >= DOCK_WIDTH and "Room for a card\nor a meter" or "Room for one\nSTOA card")
		ghost:Show()
		self:ShelfReveal()
	elseif self.shelfGhost then
		self.shelfGhost:Hide()
	end
	self.shelfSpare = ghostW
	for key, col in pairs(cols) do col:SetShown(shown[key] == true) end
	self:PlaceDocks(docks)
	for n, handle in pairs(self.emptyHandles or {}) do
		local used = usedEmpty[n]
		handle:SetShown(used ~= nil)
		handle.heading:SetShown(used ~= nil)
		handle.dock = used ~= true and used or nil
	end
	self:SettleDockHandles()
	-- The game and Details set their windows up a little after login.
	if next(docks) and not self.dockRecheck and C_Timer and C_Timer.After then
		self.dockRecheck = true
		C_Timer.After(6, function() xpcall(self.SettleDockHandles, Stoa.catch, self) end)
	end
	page:SetWidth(math.max(1, total))
	if self.slimCard then self.slimCard:SetSize(page:GetWidth() + CARD_PAD * 2, page:GetHeight() + CARD_PAD * 2) end
	if Stoa.modules.Tally and Stoa.modules.Tally.Fit then Stoa.modules.Tally:Fit() end
	if self.ReplaceChat then self:ReplaceChat() end
	if not self.slimCard then
		local leftClear = self:CentreClear()
		self:PlaceDividers(width, leftClear, rightClear)
	end
	if self.youCard or self.db.slim then self:PlaceFormChips() end
end

-- Runs a moment after anything that moves the centre or the screen.
function Console:QueueFit()
	if self.fitQueued then return end
	self.fitQueued = true
	C_Timer.After(0.3, function()
		self.fitQueued = false
		if InCombatLockdown() then return end
		self:FitPages()
	end)
end

-- Lifecycle -----------------------------------------------------------------

-- Time of day --------------------------------------------------------------
-- The console's gold (top edge, medallion, seal ring, section lines) takes
-- the colour of the game's clock: rose at dawn, the theme's own colour by
-- day, amber at dusk, moonlit blue at night. The sky's colour is blended
-- into the theme's, as a tint: a third at most, so the gold stays gold
-- (at 0.85 the night turned it silver). Checked
-- once a minute; a step this small is never seen happening.
-- Per key hour: lightness, saturation, then the sky's colour and how much
-- of it is blended in.
local DAYLIGHT = {
	{ 0, 0.02, 0.00, 0.50, 0.72, 1.00, 0.35 },
	{ 5, 0.02, 0.00, 0.50, 0.72, 1.00, 0.35 },
	{ 6.5,   0.05, -0.10, 0.92, 0.70, 0.62, 0.30 },
	{ 9,     0.00,  0.00, 1.00, 1.00, 1.00, 0.00 },
	{ 17,    0.00,  0.00, 1.00, 1.00, 1.00, 0.00 },
	{ 19.5, -0.03,  0.10, 0.90, 0.52, 0.22, 0.35 },
	{ 21.5, 0.02, 0.00, 0.50, 0.72, 1.00, 0.35 },
	{ 24, 0.02, 0.00, 0.50, 0.72, 1.00, 0.35 },
}

-- The light at an hour: { l, s, r, g, b, mix }.
function Console.lightAt(hour)
	local a, b = DAYLIGHT[1], DAYLIGHT[2]
	for i = 1, #DAYLIGHT - 1 do
		a, b = DAYLIGHT[i], DAYLIGHT[i + 1]
		if hour <= b[1] then break end
	end
	local t = math.max(0, math.min(1, (hour - a[1]) / (b[1] - a[1])))
	local v = {}
	for k = 2, 7 do v[k - 1] = a[k] + (b[k] - a[k]) * t end
	return { l = v[1], s = v[2], r = v[3], g = v[4], b = v[5], mix = v[6] }
end

-- Repaints only the console's own gold. (The theme's full repaint would
-- also reset colours other modules set since, such as the target's bar.)
function Console:PaintDaylitPart(part)
	-- Light from above: the sky's colour on the top, the theme's own gold
	-- underneath, so only the upper half of each piece catches it.
	local region = part.region
	local r, g, b, a = Stoa:Color("daylit")
	local ar, ag, ab, aa = Stoa:Color("accent")
	local lit = Stoa.daylight and CreateColor and true
	-- The fold's fade lives in the colour, never in the region's alpha.
	local fade = region.stoaGoldFade or 1
	if not part.vertex then region:SetColorTexture(1, 1, 1, 1) end
	if lit and region.SetGradient then
		local top = CreateColor(r, g, b, a * fade)
		if part.weight then
			local w = part.weight
			top = CreateColor(ar + (r - ar) * w, ag + (g - ag) * w, ab + (b - ab) * w, a * fade)
		end
		pcall(region.SetGradient, region, "VERTICAL", CreateColor(ar, ag, ab, aa * fade), top)
	elseif part.vertex then
		region:SetVertexColor(ar, ag, ab, aa * fade)
	else
		region:SetColorTexture(ar, ag, ab, aa * fade)
	end
end

function Console:PaintDaylit()
	for _, part in ipairs(self.daylitParts or {}) do self:PaintDaylitPart(part) end
	self:PaintDividers()
	self:PaintGlass()
end

function Console:UpdateDaylight()
	local light = nil
	-- The sky lights Leather's and Classic's trim; Matte black and Slate have none.
	local material = Stoa.db and (Stoa.db.material or "leather")
	local leather = material == "leather" or material == "classic" or material == "forge"
	if leather and self.db.daylight ~= false and GetGameTime then
		local hour, minute = GetGameTime()
		if self.previewHour then hour, minute = self.previewHour, 0 end
		if type(hour) == "number" then light = Console.lightAt(hour + (minute or 0) / 60) end
	end
	local was = Stoa.daylight
	if was and light and math.abs(was.l - light.l) < 0.004 and math.abs(was.mix - light.mix) < 0.01 then return end
	if not was and not light then return end
	Stoa.daylight = light
	self:PaintDaylit()
end

function Console:OnEnable()
	self:Build()
	Stoa.notesInConsole = true
	self:House()

	self:UpdateSeal()
	self:UpdateResources()
	self:UpdateFellowship()
	self:UpdateOnline()
	self:UpdateKit()
	self:UpdateJourney()
	self:RenderNotes()
	self:SetOpen(shouldBeOpen(), true)

	Stoa:On("STOA_NOTE", function(kind, message) self:AddNote(kind, message) end)
	Stoa:On("STOA_ROLE_CHANGED", function() self:UpdateSeal() end)
	Stoa:On("PLAYER_UPDATE_RESTING", function() self:UpdateSeal() end)
	Stoa:On("STOA_REMINDERS_CHANGED", function() self:UpdateSeal() end)
	Stoa:On("STOA_STATE_CHANGED", function() self:Refold() end)

	Stoa:OnUnit("UNIT_PORTRAIT_UPDATE", { "player" }, function() self:UpdateSeal() end)
	if self.sealShield then
		local function update(changed)
			local was = self.sealShield:IsShown()
			self.sealShield:Update("player", changed)
			if was ~= self.sealShield:IsShown() then self:PlaceCrest() end
		end
		Stoa:OnUnit("UNIT_ABSORB_AMOUNT_CHANGED", { "player" }, function() update(true) end)
		for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
			Stoa:On(event, function() update() end)
		end
		update()
	end
	-- On a cold start the card's words can be drawn before the face has
	-- loaded and come out blank, though set and measuring fine. They are
	-- drawn again a moment after each loading screen.
	-- Every word on the console's own frames, the game's frames left alone.
	local function redrawWords(frame, depth)
		if not frame or (frame.IsForbidden and frame:IsForbidden()) or (frame.IsProtected and frame:IsProtected()) then return end
		for _, region in ipairs({ frame:GetRegions() }) do
			if region.GetObjectType and region:GetObjectType() == "FontString" then UI.redraw(region) end
		end
		if depth <= 0 then return end
		for _, child in ipairs({ frame:GetChildren() }) do redrawWords(child, depth - 1) end
	end
	local function redrawYou()
		redrawWords(self.frame, 8)
		if _G.StoaConsoleCard then redrawWords(_G.StoaConsoleCard, 8) end
		for _, fs in ipairs({ self.youName, self.youSub, self.healthText, self.manaText, self.levelPlate and self.levelPlate.text }) do
			UI.redraw(fs)
		end
		-- A hidden value cannot be read back, so the numbers are asked
		-- for again instead.
		self.healthText:SetText("")
		self.manaText:SetText("")
		self:UpdateResources()
	end
	Stoa:On("PLAYER_ENTERING_WORLD", function()
		self:UpdateSeal()
		self:UpdateResources()
		self:UpdateFellowship()
		if self.youCard then
			C_Timer.After(1, function() Stoa.safe.guarded(redrawYou) end)
			C_Timer.After(4, function() Stoa.safe.guarded(redrawYou) end)
		end
		if IsInGuild() and C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() end
	end)

	Stoa:OnUnit("UNIT_HEALTH", { "player", "party1", "party2", "party3", "party4" }, function(unit)
		if unit == "player" then
			setUnitBar(self.health, "player", "health")
			self.healthText:SetText(UnitHealth("player"))
			if self.forgeYou then self:ForgeNumbers() end
			self:CheckLowHealth()
		elseif unit and unit:find("^party") then
			self:UpdateFellowship()
		end
	end)
	Stoa:OnUnit("UNIT_MAXHEALTH", { "player" }, function(unit)
		if unit == "player" then self:UpdateResources() end
	end)
	Stoa:OnUnit("UNIT_POWER_UPDATE", { "player" }, function(unit)
		if unit == "player" then
			setUnitBar(self.mana, "player", "power")
			self.manaText:SetText(UnitPower("player"))
			if self.forgeYou then self:ForgeNumbers() end
		end
	end)
	Stoa:OnUnit("UNIT_MAXPOWER", { "player" }, function(unit)
		if unit == "player" then self:UpdateResources() end
	end)
	-- A druid changing form swaps the power itself.
	Stoa:OnUnit("UNIT_DISPLAYPOWER", { "player" }, function(unit)
		if unit == "player" then self:UpdateResources() end
	end)
	Stoa:On("GROUP_ROSTER_UPDATE", function() self:UpdateFellowship() end)

	for _, event in ipairs({ "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "PLAYER_LEVEL_UP" }) do
		Stoa:On(event, function()
			self:UpdateJourney()
			self:UpdateRing()
		end)
	end
	Stoa:On("PLAYER_LEVEL_UP", function()
		self:Moment("level", 3)
		-- UnitLevel catches up a moment after the event.
		C_Timer.After(0.5, function() self:UpdateRing() end)
	end)
	Stoa:On("READY_CHECK", function() self:Moment("ready", 1, true) end)
	Stoa:On("READY_CHECK_FINISHED", function() self:Settle("ready") end)
	Stoa:On("READY_CHECK_CONFIRM", function(unit)
		if unit and UnitIsUnit(unit, "player") then self:Settle("ready") end
	end)
	Stoa:On("PLAYER_REGEN_ENABLED", function() self:CheckLowHealth() end)
	Stoa:On("PLAYER_REGEN_DISABLED", function() self:Settle("low") end)
	Stoa:On("STOA_THEME_CHANGED", function()
		self:UpdateRing()
		self:PaintDaylit()
		if self.powerOwn then
			self.mana:SetStatusBarColor(Stoa:Color(self.powerToken or "mana"))
			self.manaText:SetTextColor(Stoa:Color(self.powerToken or "mana"))
		end
	end)
	self:UpdateDaylight()
	self:PaintDaylit()
	Stoa:NewTicker(60, function() self:UpdateDaylight() end)
	for _, event in ipairs({ "UPDATE_INVENTORY_DURABILITY", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED" }) do
		Stoa:On(event, function() self:UpdateKit() self:UpdateJobs() end)
	end
	-- Small jobs: talents, new spells, bars, combat.
	Stoa:On("STOA_SPELLS_CHANGED", function() self:NoteSpells() self:UpdateJobs() end)
	for _, event in ipairs({ "TRAIT_CONFIG_UPDATED", "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED", "PLAYER_REGEN_ENABLED" }) do
		Stoa:On(event, function() self:UpdateJobs() end)
	end
	Stoa:On("PLAYER_REGEN_DISABLED", function() if self.roleNote then self.roleNote:Hide() end end)
	-- The shelf's tools and ghost card never stand through a fight.
	Stoa:On("PLAYER_REGEN_DISABLED", function()
		if self.shelfTools then self.shelfTools:Hide() end
		self.shelfHot = nil
		if self.shelfGhost then self.shelfGhost:SetAlpha(0) end
	end)
	Stoa:On("ACTIONBAR_SLOT_CHANGED", function()
		if self.barsQueued or not (Stoa.char and Stoa.char.newSpells) then return end
		self.barsQueued = true
		C_Timer.After(0.5, function()
			self.barsQueued = nil
			self:ClearPlaced()
			self:UpdateJobs()
		end)
	end)
	Stoa:On("FRIENDLIST_UPDATE", function() self:UpdateOnline() end)
	Stoa:On("BN_FRIEND_INFO_CHANGED", function() self:UpdateOnline() end)
	Stoa:On("GUILD_ROSTER_UPDATE", function() self:UpdateOnline() end)

	-- Notes fade after NOTE_SECONDS.
	Stoa:NewTicker(5, function() self:RenderNotes() end)

	-- Keep the pages clear of the centre on any screen.
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED",
		"EDIT_MODE_LAYOUTS_UPDATED", "PLAYER_REGEN_ENABLED", "PLAYER_LEVEL_UP" }) do
		Stoa:On(event, function() self:QueueFit() end)
	end
	self.frame:HookScript("OnSizeChanged", function() self:QueueFit() end)
	if EditModeManagerFrame then EditModeManagerFrame:HookScript("OnHide", function() self:QueueFit() end) end
	for _, name in ipairs(CENTRE_BARS) do
		local bar = _G[name]
		if bar and bar.HookScript then
			bar:HookScript("OnShow", function() self:QueueFit() end)
			bar:HookScript("OnHide", function() self:QueueFit() end)
		end
	end
	self:FitPages()
end

-- /stoa daylight 23 shows the console as it looks at that hour, without
-- waiting for it; /stoa daylight goes back to the game's clock.
Stoa.commands.daylight = function(rest)
	local console = Stoa.modules.Grimoire
	if not (console and console.UpdateDaylight) then return end
	local hour = tonumber(rest and rest:match("^%s*(%d+%.?%d*)"))
	console.previewHour = hour and hour >= 0 and hour < 24 and hour or nil
	console:UpdateDaylight()
	if console.previewHour then
		Stoa:Print(("Console light shown as at %02d:00. /stoa daylight goes back to the game's clock."):format(math.floor(console.previewHour)))
	else
		local h, m = GetGameTime()
		Stoa:Print(("Console light follows the game's clock (%02d:%02d now)."):format(h or 0, m or 0))
	end
end
