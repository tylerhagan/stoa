-- Stoa: the minimap in Stoa's hand. The compass art goes and the zone name
-- is set in the serif. By default the map is a square with rounded corners,
-- like Stoa's windows and cards, framed by a hairline and an accent line; it
-- shows a little more of the world than a circle of the same width, and
-- leaves the medallion as the one circle on the console. The round map, in
-- rings, is a setting, and with the Painted ornament either shape wears its
-- leather and brass frame instead of the lines (Tools/art/minimap_frames.py). The wheel zooms. Every Blizzard part is looked up carefully, so a renamed
-- frame costs one detail, not the map.
local _, ns = ...
local Stoa = ns.Stoa
local UI = Stoa.UI

local MinimapStyle = Stoa:NewModule("Minimap", { shape = "square" })

local MASK = UI.MEDIA .. "Textures\\MinimapMask"
-- The painted frames, centred on their openings: how much wider than the
-- map each one is.
local PAINTED = {
	square = { file = "MinimapFrameSquare", scale = 1.384 },
	round = { file = "MinimapFrameRing", scale = 1.332 },
}

-- Slate: how far the minimap's card runs past the map on each side.
local SLATE_SIDE, SLATE_ABOVE, SLATE_BELOW = 8, 26, 22
-- Carbon: how far the map's well shows round it, and how dark it is.
local CARBON_WELL, CARBON_WELL_ALPHA = 3, 0.55
-- The well's corner: the map mask's (MinimapMask, about 14 on a 200 map)
-- plus CARBON_WELL, so the two curves run side by side.
local CARBON_WELL_CORNER = 17
-- Matte: how far the housing's rim and its black lip stand out from the map.
local HOUSING_RIM, HOUSING_LIP = 13, 4

local function hide(region)
	if region and region.Hide then
		region:Hide()
		if region.SetAlpha then region:SetAlpha(0) end
	end
end

-- Square when Stoa's setting says so, or when another addon beside Stoa was
-- asked for a square map (Core/Companions.lua): then Stoa draws its own square
-- rather than a ring round someone else's.
function MinimapStyle:Shape()
	if self.db.shape == "square" or Stoa:SharedBy("squareMinimap") then return "square" end
	return self.db.shape
end

-- Runs when Stoa's saved settings load, before any addon's login code: other
-- addons ask GetMinimapShape() whether the map is square already, and leave
-- it to Stoa when it is.
function MinimapStyle:OnInitialize()
	if not Stoa:IsModuleEnabled("Minimap") or self:Shape() ~= "square" then return end
	if not _G.GetMinimapShape or _G.GetMinimapShape() ~= "SQUARE" then
		_G.GetMinimapShape = function() return "SQUARE" end
	end
end

function MinimapStyle:Style()
	local map = Minimap
	if not map then return end

	hide(MinimapCompassTexture)
	hide(MinimapBorder)
	hide(MinimapBorderTop)
	if MinimapCluster then hide(MinimapCluster.BorderTop) end

	-- The frame sits behind the map, so the map itself covers its centre.
	local frame = CreateFrame("Frame", nil, map:GetParent() or UIParent)
	frame:SetFrameLevel(math.max(map:GetFrameLevel() - 1, 0))
	frame:SetAllPoints(map)
	self.ring = frame

	local painted = UI.ornate()
	if self:Shape() == "square" then
		self:Square(map, frame, painted)
	elseif painted then
		self:Painted(map, "round")
	elseif UI.slate() then
		-- Slate: a plain dark ring and one fine line, no accent.
		local size = map:GetWidth()
		local outer = UI.circle(frame, "BACKGROUND", 0, size + 12, "hairline")
		outer:SetPoint("CENTER")
		local plate = UI.circle(frame, "BACKGROUND", 1, size + 10, "panel")
		plate:SetPoint("CENTER")
		if UI.slateMatte() then
			-- Carbon: the map sunk in a dark round well.
			local well = UI.circle(frame, "BACKGROUND", 2, size + CARBON_WELL * 2)
			well:SetColorTexture(0, 0, 0, 1)
			well:SetAlpha(CARBON_WELL_ALPHA)
			well:SetPoint("CENTER")
		end
	elseif UI.matte() then
		-- The round map: the same housing as two discs.
		local size = map:GetWidth()
		self.housing = HOUSING_RIM
		local rim = UI.circle(frame, "BACKGROUND", 0, size + HOUSING_RIM * 2, "panel", 1)
		rim:SetPoint("CENTER")
		local lip = UI.circle(frame, "BACKGROUND", 1, size + HOUSING_LIP * 2)
		lip:SetColorTexture(0, 0, 0, 0.92)
		lip:SetPoint("CENTER")
	else
		local size = map:GetWidth()
		local outer = UI.circle(frame, "BACKGROUND", 0, size + 8, "hairline")
		outer:SetPoint("CENTER")
		local gap = UI.circle(frame, "BACKGROUND", 1, size + 6, "panel")
		gap:SetPoint("CENTER")
		local ring = UI.circle(frame, "BACKGROUND", 2, size + 3, "accent")
		ring:SetPoint("CENTER")
	end

	local zone = MinimapZoneText or (MinimapCluster and MinimapCluster.ZoneTextButton and MinimapCluster.ZoneTextButton.ZoneText)
	if zone then Stoa:SetFont(zone, "serif", Stoa.typeSize.label) end

	map:EnableMouseWheel(true)
	map:SetScript("OnMouseWheel", function(_, delta)
		local zoom = map:GetZoom()
		if delta > 0 and zoom < map:GetZoomLevels() - 1 then
			map:SetZoom(zoom + 1)
		elseif delta < 0 and zoom > 0 then
			map:SetZoom(zoom - 1)
		end
	end)
	UI.applyTheme()
end

-- The rounded square: the map masked to Stoa's corner, a dark gap round it,
-- then an accent line and a hairline outside that, as the rings were.
function MinimapStyle:Square(map, frame, painted)
	if not map.SetMaskTexture then return end
	map:SetMaskTexture(MASK)
	-- The blip ring and the round glow belong to the circle.
	hide(MinimapBackdrop)
	if map.SetArchBlobRingScalar then map:SetArchBlobRingScalar(0) end
	if map.SetQuestBlobRingScalar then map:SetQuestBlobRingScalar(0) end
	if not _G.GetMinimapShape then
		_G.GetMinimapShape = function() return "SQUARE" end
	end
	if painted then
		self:Painted(map, "square")
		return
	end
	if UI.matte() then
		self:MatteHousing(frame)
		return
	end
	if UI.slate() then
		-- Slate: the map on a rounded card, with room above for the zone
		-- and below for where you stand, and one fine edge; no accent.
		local card = CreateFrame("Frame", nil, frame)
		card:SetFrameLevel(math.max(frame:GetFrameLevel() - 1, 0))
		-- The zone row above the map runs the map's full width (Top.lua).
		self.slateCard = true
		card:SetPoint("TOPLEFT", frame, "TOPLEFT", -SLATE_SIDE, SLATE_ABOVE)
		card:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", SLATE_SIDE, -SLATE_BELOW)
		local carbon = UI.slateMatte()
		local fill = UI.sliced(card, "BACKGROUND", "CardFill.tga")
		if fill then UI.tint(fill, "panel", carbon and 0.97 or nil) end
		local edge = UI.sliced(card, "BORDER", "CardEdge.tga")
		if edge then
			if carbon then UI.tint(edge, "text", 0.06) else UI.tint(edge, "hairline") end
		end
		if carbon and fill then
			-- Carbon: the card's ledge and hatch, and the map sunk in a
			-- rounded well with a faint shine along its top.
			UI.ledge(card, fill)
			-- (Its corner follows the map's own, CARBON_WELL further out.)
			local well = UI.sliced(frame, "BACKGROUND", "SlateMapWell.tga", CARBON_WELL, CARBON_WELL_CORNER, true)
			if well then
				well:SetDrawLayer("BACKGROUND", 2)
				well:SetVertexColor(0, 0, 0, CARBON_WELL_ALPHA)
				local shine = frame:CreateTexture(nil, "BACKGROUND", nil, 3)
				shine:SetTexture(UI.WHITE)
				UI.pixel(shine, "height")
				shine:SetPoint("TOPLEFT", well, "TOPLEFT", CARBON_WELL_CORNER, -1)
				shine:SetPoint("TOPRIGHT", well, "TOPRIGHT", -CARBON_WELL_CORNER, -1)
				UI.tint(shine, "text", UI.WELL.shine)
			end
		end
		return
	end
	local gap = UI.sliced(frame, "BACKGROUND", "WindowFill.tga", 4)
	if gap then UI.tint(gap, "panel") end
	local accent = UI.sliced(frame, "BORDER", "WindowEdge.tga", 2)
	if accent then UI.tint(accent, "accent", 0.8) end
	local hair = UI.sliced(frame, "BORDER", "WindowEdge.tga", 5)
	if hair then UI.tint(hair, "hairline") end
end

-- Matte: no lines. The map sits sunk in a moulded housing, as the portrait
-- sits in the medallion's bezel: a solid matte rim lit along its top and
-- shaded along its bottom (the block's own bevel), and a black lip down to
-- the map.
function MinimapStyle:MatteHousing(frame)
	-- (The pieces keep the round corner: it follows the map's own mask.)
	self.housing = HOUSING_RIM
	local rim = UI.sliced(frame, "BACKGROUND", "WindowFill.tga", HOUSING_RIM, nil, true)
	if rim then UI.tint(rim, "panel", 1) end
	local mould = UI.sliced(frame, "BORDER", "MatteBlock.tga", HOUSING_RIM, nil, true)
	if mould then mould:SetDrawLayer("BORDER", 1) end
	local lip = UI.sliced(frame, "ARTWORK", "WindowFill.tga", HOUSING_LIP, nil, true)
	if lip then lip:SetVertexColor(0, 0, 0, 0.92) end
end

-- The painted frame lies over the map's edge, so it sits on a frame just
-- above the map; it takes no clicks. Its leather band covers the map's
-- corners, and its brass takes the theme accent.
function MinimapStyle:Painted(map, shape)
	local art = PAINTED[shape]
	local over = CreateFrame("Frame", nil, map)
	over:SetFrameLevel(map:GetFrameLevel() + 1)
	over:SetPoint("CENTER")
	over:SetSize(map:GetWidth() * art.scale, map:GetHeight() * art.scale)
	map:HookScript("OnSizeChanged", function(_, width, height)
		over:SetSize(width * art.scale, height * art.scale)
	end)
	local base = over:CreateTexture(nil, "ARTWORK", nil, 0)
	base:SetTexture(UI.MEDIA .. "Textures\\" .. art.file)
	base:SetAllPoints()
	local lines = over:CreateTexture(nil, "ARTWORK", nil, 1)
	lines:SetTexture(UI.MEDIA .. "Textures\\" .. art.file .. "Lines")
	lines:SetAllPoints()
	UI.tint(lines, "accent")
	self.painted = over
	-- Keep the map's own buttons and pins (mail, tracking, addon icons)
	-- above the band.
	local level = over:GetFrameLevel()
	for _, child in ipairs({ map:GetChildren() }) do
		if child ~= over and child.GetFrameLevel and child:GetFrameLevel() <= level then
			pcall(child.SetFrameLevel, child, level + 1)
		end
	end
end

function MinimapStyle:OnEnable()
	xpcall(self.Style, Stoa.catch, self)
end
