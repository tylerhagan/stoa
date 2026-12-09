-- Stoa: shared building blocks for every Stoa frame. Anything painted here
-- follows the theme, and unit values go straight into widgets so secret
-- values in combat are never compared or calculated with.
local _, ns = ...
local Stoa = ns.Stoa

local UI = {}
Stoa.UI = UI

UI.CIRCLE_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
UI.WHITE = "Interface\\Buttons\\WHITE8x8"
UI.MEDIA = "Interface\\AddOns\\Stoa\\Media\\"

local themed = {}
-- How far down the list the last pass painted.
local painted = 0

-- Hairlines in whole screen pixels. A line one unit tall can land between
-- two pixels at most UI scales and blur, or vanish; these keep their size in
-- real pixels, and are measured again when the scale or screen changes.
local pixelled = setmetatable({}, { __mode = "k" })

local function pixelSize(region, size)
	if PixelUtil and PixelUtil.GetNearestPixelSize and region.GetEffectiveScale then
		local ok, value = pcall(PixelUtil.GetNearestPixelSize, size, region:GetEffectiveScale(), size)
		if ok and value then return value end
	end
	return size
end

local function snap(region)
	local spec = pixelled[region]
	if not spec then return end
	local size = pixelSize(region, spec.count)
	if spec.axis == "width" then region:SetWidth(size) else region:SetHeight(size) end
end

-- Sizes region to count screen pixels along axis ("height" or "width").
function UI.pixel(region, axis, count)
	pixelled[region] = { axis = axis or "height", count = count or 1 }
	snap(region)
	return region
end

local function snapAll()
	for region in pairs(pixelled) do snap(region) end
end
Stoa:On("UI_SCALE_CHANGED", snapAll)
Stoa:On("DISPLAY_SIZE_CHANGED", snapAll)
-- Scales set while frames are built settle by the time the world shows.
Stoa:On("PLAYER_ENTERING_WORLD", function() C_Timer.After(0, snapAll) end)

-- Paints a texture, status bar or font string with a theme token now and on
-- every theme change.
local paintOne

function UI.paint(region, token, alpha)
	local entry = { region = region, token = token, alpha = alpha }
	table.insert(themed, entry)
	-- Now, not just on the next theme pass: parts built late (list rows on
	-- first open) would otherwise keep the game's white until one came.
	paintOne(entry)
	return region
end

-- Drops a region from the theme passes, for one its owner colours itself.
function UI.unpaint(region)
	for i = #themed, 1, -1 do
		if themed[i].region == region then
			table.remove(themed, i)
			if i <= painted then painted = painted - 1 end
		end
	end
end

local function paintRegion(entry, r, g, b, a)
	if entry.gradient then
		UI.setGradient(entry.region, entry.gradient, r, g, b, a)
	elseif entry.vertex then
		entry.region:SetVertexColor(r, g, b, a)
	elseif entry.region.SetColorTexture then
		entry.region:SetColorTexture(r, g, b, a)
	elseif entry.region.SetStatusBarColor then
		entry.region:SetStatusBarColor(r, g, b, a)
	else
		entry.region:SetTextColor(r, g, b, a)
	end
	-- A texture's colour carries its alpha, so recolouring undoes a fade.
	-- Parts faded with UI.fadeTo keep theirs.
	if entry.region.stoaFade then entry.region:SetAlpha(entry.region.stoaFade) end
end

function paintOne(entry)
	-- The game can lock a part away (a nameplate in an instance, a damage
	-- meter row in a fight); touching it then is a taint error, and the
	-- lock doesn't always show on the part itself. Such a part keeps its
	-- colour until it is ours to paint again; the rest of the pass goes on.
	local region = entry.region
	if region.IsForbidden and region:IsForbidden() then return end
	local r, g, b, a = Stoa:Color(entry.token)
	pcall(paintRegion, entry, r, g, b, entry.alpha or a)
end

function UI.applyTheme()
	for _, entry in ipairs(themed) do paintOne(entry) end
	painted = #themed
end

-- Paints only what has been made since the last pass. The builders below
-- use this: a full pass after every new panel or item slot repainted the
-- whole list, which grows all session.
function UI.paintNew()
	for i = painted + 1, #themed do paintOne(themed[i]) end
	painted = #themed
end

-- Sets a region's alpha so that a later theme pass keeps it.
function UI.fadeTo(region, alpha)
	region.stoaFade = alpha
	region:SetAlpha(alpha)
end

Stoa:On("STOA_THEME_CHANGED", UI.applyTheme)

-- A colour that fades across a texture: `gradient` is { orientation, start,
-- finish }, the alpha at each end as a share of `a`. HORIZONTAL runs left
-- to right, VERTICAL bottom to top. Flat at the average where the client
-- can't blend.
function UI.setGradient(tex, gradient, r, g, b, a)
	local orientation, from, to = gradient[1], gradient[2], gradient[3]
	if tex.SetGradient and CreateColor then
		tex:SetVertexColor(1, 1, 1, 1)
		local ok = pcall(tex.SetGradient, tex, orientation, CreateColor(r, g, b, a * from), CreateColor(r, g, b, a * to))
		if ok then return end
	end
	tex:SetVertexColor(r, g, b, a * (from + to) / 2)
end

-- Registers a themed fade (see UI.setGradient).
function UI.gradient(tex, token, alpha, orientation, from, to)
	table.insert(themed, { region = tex, token = token, alpha = alpha, gradient = { orientation, from, to } })
	return tex
end

-- Tints a texture that has its own image (not a flat colour) with a token.
function UI.tint(tex, token, alpha)
	local entry = { region = tex, token = token, alpha = alpha, vertex = true }
	table.insert(themed, entry)
	-- At once as well: a part built late (a list row on first open) would
	-- otherwise stay white until the next theme pass.
	if Stoa.db then paintOne(entry) end
	return tex
end

-- The Painted ornament (Stoa.db.ornament): leather and brass frames on the
-- few one-of-a-kind pieces instead of fine lines.
function UI.ornate()
	-- Matte and Slate have no leather or brass: Matte wears its own
	-- moulded pieces, Slate only flat panels and fine lines.
	-- Classic keeps Leather's brass frames for its gold.
	local material = Stoa.db and Stoa.db.material or "leather"
	return Stoa.db and Stoa.db.ornament == "painted" and (material == "leather" or material == "classic" or material == "forge")
end

-- Draws a texture exactly where it lies rather than on the nearest pixel,
-- for pieces that must meet others edge to edge.
function UI.unsnap(tex)
	if tex.SetSnapToPixelGrid then tex:SetSnapToPixelGrid(false) end
	if tex.SetTexelSnappingBias then tex:SetTexelSnappingBias(0) end
end

-- Matte: a block is shaped by its shading, so the edge round a panel, card
-- or window is only a whisper (the console's rim wears the same), where
-- the other materials draw the theme's hairline.
local MATTE_EDGE = 0.07
-- Slate: a fine light edge, never a white line (its header tops too).
local SLATE_EDGE = 0.06
function UI.edgeAlpha()
	local material = Stoa.db ~= nil and Stoa.db.material
	return material == "matte" and MATTE_EDGE or material == "slate" and SLATE_EDGE or nil
end

-- A small leather and brass ring (Tools/art/coin_frame.py) round a circle
-- the given size, on the parent's overlay. Returns the leather and the
-- brass; tint the brass yourself.
local COIN_FRAME_SCALE = 1.455
function UI.coinFrame(parent, size)
	local frameSize = size * COIN_FRAME_SCALE
	local base = parent:CreateTexture(nil, "OVERLAY", nil, 0)
	base:SetTexture(UI.MEDIA .. "Textures\\CoinFrame")
	base:SetSize(frameSize, frameSize)
	base:SetPoint("CENTER")
	local lines = parent:CreateTexture(nil, "OVERLAY", nil, 1)
	lines:SetTexture(UI.MEDIA .. "Textures\\CoinFrameLines")
	lines:SetAllPoints(base)
	return base, lines
end

-- A spell's own art inside a Halo coin, behind its letter: round, quiet, and
-- in colour only while the coin is lit (running or ready); grey and fainter
-- while it is off or coming back. A setting (Stoa.db.coinArt) turns it off.
function UI.coinArt(coin, spell)
	if not coin.art then
		local art = UI.circle(coin, "BORDER", 2, coin:GetWidth() - 4)
		art:SetPoint("CENTER")
		art:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		coin.art = art
	end
	local on = Stoa.db == nil or Stoa.db.coinArt ~= false
	if not on then spell = nil end
	if coin.artSpell == spell then return end
	coin.artSpell = spell
	local icon
	if spell and C_Spell and C_Spell.GetSpellTexture then
		local ok, value = pcall(C_Spell.GetSpellTexture, spell)
		if ok and value and not Stoa:IsSecret(value) then icon = value end
	end
	coin.art:SetTexture(icon)
	coin.art:SetShown(icon ~= nil)
end

function UI.coinLit(coin, lit)
	local art = coin.art
	if not art then return end
	art:SetDesaturated(not lit)
	art:SetAlpha(lit and 0.5 or 0.22)
end

function UI.circle(parent, layer, sublevel, size, token, alpha)
	local tex = parent:CreateTexture(nil, layer, nil, sublevel)
	tex:SetSize(size, size)
	local mask = parent:CreateMaskTexture()
	mask:SetTexture(UI.CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(tex)
	tex:AddMaskTexture(mask)
	if token then UI.paint(tex, token, alpha) end
	return tex
end

function UI.line(parent, token, alpha)
	local tex = parent:CreateTexture(nil, "BORDER")
	UI.pixel(tex, "height")
	UI.paint(tex, token or "hairline", alpha)
	return tex
end

-- An upright seam like the console's own: a line strongest in the middle
-- and clear at both ends, a dark crease to its left for depth. Leather
-- draws it in the accent (a quiet one in Slate is a faint white line); Matte as a moulded groove with a faint lit edge.
-- `quiet` is for scroll rails, which sit beside their own thumb.
local seams = setmetatable({}, { __mode = "k" })

local function paintSeam(seam)
	local matte = Stoa.db ~= nil and Stoa.db.material == "matte"
	local r, g, b = Stoa:Color("accent")
	local lineAlpha, creaseAlpha = seam.quiet and 0.22 or 0.4, seam.quiet and 0.3 or 0.5
	if matte then r, g, b, lineAlpha, creaseAlpha = 1, 1, 1, seam.quiet and 0.04 or 0.06, seam.quiet and 0.45 or 0.6 end
	if seam.quiet and UI.slate() then r, g, b, lineAlpha = 1, 1, 1, 0.08 end
	seam.creaseUp:SetWidth(matte and 2 or 1)
	seam.creaseDown:SetWidth(matte and 2 or 1)
	local gradient = CreateColor and seam.upper.SetGradient
	for _, part in ipairs({ seam.upper, seam.lower, seam.creaseUp, seam.creaseDown }) do
		local dark = part == seam.creaseUp or part == seam.creaseDown
		local pr, pg, pb, pa = r, g, b, lineAlpha
		if dark then pr, pg, pb, pa = 0, 0, 0, creaseAlpha end
		local up = part == seam.upper or part == seam.creaseUp
		part:SetColorTexture(1, 1, 1, 1)
		if gradient then
			local clear, solid = CreateColor(pr, pg, pb, 0), CreateColor(pr, pg, pb, pa)
			-- (A vertical gradient runs from the bottom colour to the top one.)
			pcall(part.SetGradient, part, "VERTICAL", up and solid or clear, up and clear or solid)
		else
			part:SetColorTexture(pr, pg, pb, pa * 0.7)
		end
	end
end

function UI.seam(parent, quiet)
	local seam = CreateFrame("Frame", nil, parent)
	seam:SetWidth(3)
	seam.quiet = quiet
	local function half(layer, up)
		local tex = seam:CreateTexture(nil, layer)
		tex:SetWidth(1)
		if up then
			tex:SetPoint("TOP")
			tex:SetPoint("BOTTOM", seam, "CENTER")
		else
			tex:SetPoint("TOP", seam, "CENTER")
			tex:SetPoint("BOTTOM")
		end
		return tex
	end
	seam.upper, seam.lower = half("ARTWORK", true), half("ARTWORK", false)
	seam.creaseUp, seam.creaseDown = seam:CreateTexture(nil, "BORDER"), seam:CreateTexture(nil, "BORDER")
	seam.creaseUp:SetPoint("TOPRIGHT", seam.upper, "TOPLEFT")
	seam.creaseUp:SetPoint("BOTTOMRIGHT", seam.upper, "BOTTOMLEFT")
	seam.creaseDown:SetPoint("TOPRIGHT", seam.lower, "TOPLEFT")
	seam.creaseDown:SetPoint("BOTTOMRIGHT", seam.lower, "BOTTOMLEFT")
	seams[seam] = true
	paintSeam(seam)
	return seam
end

Stoa:On("STOA_THEME_CHANGED", function()
	for seam in pairs(seams) do paintSeam(seam) end
end)

function UI.text(parent, kind, size, token, justify)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	Stoa:SetFont(fs, kind, size)
	fs:SetJustifyH(justify or "LEFT")
	UI.paint(fs, token or "text")
	-- Carbon: the large lines are pressed into the slab.
	if (size or 0) >= Stoa.typeSize.name then UI.pressed(fs) end
	return fs
end

-- Carbon's letterpress: a 1px black shadow under the words.
function UI.pressed(fs)
	if not (UI.slateMatte() and fs and fs.SetShadowColor) then return fs end
	fs:SetShadowColor(0, 0, 0, 1)
	fs:SetShadowOffset(0, -1)
	return fs
end

-- Small caps label, the section heading used everywhere.
-- Words that float over the game world rather than sit on a panel: a fine
-- outline plus a dark shadow, so they hold up over snow and bright sky.
function UI.legible(fs)
	if not (fs and fs.GetFont) then return fs end
	local path, size = fs:GetFont()
	if path and size then pcall(fs.SetFont, fs, path, size, "OUTLINE") end
	fs:SetShadowColor(0, 0, 0, 0.9)
	fs:SetShadowOffset(1, -1)
	return fs
end

-- Sets words that won't change again. If the face wasn't loaded when they
-- were first drawn they come out empty, and the game skips a later SetText
-- with the same words, so they're cleared and set again until they measure.
-- Captions that came out blank at login: the first string drawn in a face
-- can render empty if the font file wasn't ready, while measuring fine, so
-- setting the text again isn't always enough. Re-applying the same font
-- makes the game load it afresh. Every settled caption is redone a moment
-- after each loading screen.
local settled = setmetatable({}, { __mode = "k" })

local function refont(fs)
	local face, size, flags = fs:GetFont()
	if face then fs:SetFont(face, size, flags or "") end
end

local function resettle()
	for fs, words in pairs(settled) do
		if fs:GetText() == words then
			refont(fs)
			fs:SetText("")
			fs:SetText(words)
		end
	end
end

if CreateFrame then
	local watcher = CreateFrame("Frame")
	watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
	watcher:SetScript("OnEvent", function()
		C_Timer.After(1, resettle)
		C_Timer.After(4, resettle)
	end)
end

-- The same remedy for words that do change (a name, a number): draw what
-- the string holds once more in a freshly loaded face. Its owner calls
-- this a moment after a loading screen. A hidden value is left alone.
function UI.redraw(fs)
	if not (fs and fs.GetFont) then return end
	refont(fs)
	local words = fs:GetText()
	if words == nil or Stoa:IsSecret(words) then return end
	fs:SetText("")
	fs:SetText(words)
end

function UI.settleText(fs, words, tries)
	settled[fs] = words
	fs:SetText("")
	fs:SetText(words)
	-- A face can also come out blank while measuring fine (the page was
	-- hidden when it was drawn), so the words are set again each time the
	-- parent shows.
	fs.stoaSettled = words
	local parent = fs.GetParent and fs:GetParent()
	if parent and parent.HookScript and not fs.stoaSettleHooked then
		fs.stoaSettleHooked = true
		parent:HookScript("OnShow", function()
			local again = fs.stoaSettled
			if again and fs:GetText() == again then
				refont(fs)
				fs:SetText("")
				fs:SetText(again)
			end
		end)
	end
	local wide = fs:GetStringWidth()
	if words == "" or Stoa:IsSecret(wide) or (wide or 0) > 0 then return end
	tries = (tries or 0) + 1
	if tries > 10 then return end
	C_Timer.After(0.5, function()
		if fs:GetText() == words or fs:GetText() == "" then UI.settleText(fs, words, tries) end
	end)
end

-- Drawn glyphs (Tools/art/glyphs.py), so no control leans on a symbol
-- from the font. UI.glyph is a tinted texture for buttons: Cross, Plus,
-- Minus, Chevron, Shift.
local GLYPH = UI.MEDIA .. "Textures\\Glyph"
function UI.glyph(parent, name, size, token)
	local tex = parent:CreateTexture(nil, "OVERLAY")
	tex:SetTexture(GLYPH .. name)
	tex:SetSize(size, size)
	tex:SetVertexColor(Stoa:Color(token or "muted"))
	return tex
end

-- The same glyphs inside a line of text, as tall as the line.
UI.DOT = "|T" .. GLYPH .. "Dot:0:0.5|t"
UI.SHIFT = "|T" .. GLYPH .. "Shift:0|t"
-- Words set apart by the dot: "LEVEL 12 (dot) BEAST". Join after any
-- change of case, which would break the dot's own markup.
UI.SEP, UI.WIDE_SEP = " " .. UI.DOT .. " ", "  " .. UI.DOT .. "  "
function UI.join(parts, wide)
	return table.concat(parts, wide and UI.WIDE_SEP or UI.SEP)
end

function UI.caption(parent, label)
	local fs = UI.text(parent, "sans", Stoa.typeSize.caption, "muted")
	UI.settleText(fs, UI.spaced(label))
	UI.pressed(fs)
	return fs
end

-- A card's heading: the caption, muted.
function UI.eyebrow(parent, label)
	return UI.caption(parent, label)
end

-- Slate: a bar's fill is never one flat colour. It runs from a deeper
-- shade at its start to a lighter one at its end, as on the mock-up
-- (health #3fa86a to #5cc487). Whatever colours the bar afterwards keeps
-- the shading, since it rides on SetStatusBarColor itself.
local SHADE_FROM, SHADE_TO = 0.8, 1.14
function UI.barShade(sb)
	local set = sb.SetStatusBarColor
	if not (set and CreateColor) then return end
	sb.SetStatusBarColor = function(self, r, g, b, a)
		set(self, r, g, b, a)
		local tex = self:GetStatusBarTexture()
		if not (tex and tex.SetGradient) or type(r) ~= "number" or Stoa:IsSecret(r) then return end
		local upright = self.GetOrientation and self:GetOrientation() == "VERTICAL"
		a = a or 1
		pcall(tex.SetGradient, tex, upright and "VERTICAL" or "HORIZONTAL",
			CreateColor(r * SHADE_FROM, g * SHADE_FROM, b * SHADE_FROM, a),
			CreateColor(math.min(1, r * SHADE_TO), math.min(1, g * SHADE_TO), math.min(1, b * SHADE_TO), a))
	end
end

-- Slate: light falls on the top of a card. A faint wash along its top
-- edge that fades out down it (the mock-up's panels run from a lighter
-- top to the panel colour, with a breath of the accent on windows).
-- It spans the card's upper half, whatever the card's size, so it can
-- never reach past a small one.
local LIGHT_INSET = 1
-- { inset from each side, the depth the row ends at }: a 6px corner.
local LIGHT_STEPS = { { 3, 2 }, { 2, 3 }, { 1.5, 4 } }
local FOOT_SHADE = 0.22
local LIGHT_SHARE = 0.55
function UI.topLight(frame, token, alpha, anchor)
	if not (frame and frame.CreateTexture) then return nil end
	local tex = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
	if not tex then return nil end
	-- The matte finish is unlit: an empty stand-in, so callers that show,
	-- hide or seat the light still can.
	if UI.slateMatte() then
		tex:Hide()
		tex.stoaUnder = function() end
		return tex
	end
	tex:SetTexture(UI.WHITE)
	anchor = anchor or frame
	-- The light meets the card's sides. A square can't follow the round
	-- corners, so its first rows step in with the curve (LIGHT_STEPS) and
	-- the fade below them runs edge to edge.
	local depth = LIGHT_STEPS[#LIGHT_STEPS][2]
	tex:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", -LIGHT_INSET, -depth)
	tex:SetPoint("BOTTOMLEFT", anchor, "LEFT", LIGHT_INSET, 0)
	-- Kept well short of a gloss: a lit top, never a shine.
	token, alpha = token or "text", (alpha or 0.07) * LIGHT_SHARE
	UI.gradient(tex, token, alpha, "VERTICAL", 0, 1)
	local r, g, b = Stoa:Color(token)
	UI.setGradient(tex, { "VERTICAL", 0, 1 }, r, g, b, alpha)
	-- And shade gathers at its foot, so the card reads as a lit surface
	-- rather than a flat black shape. It shows and hides with the light.
	local foot = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
	foot:SetTexture(UI.WHITE)
	foot:SetPoint("TOPLEFT", anchor, "LEFT", LIGHT_INSET, 0)
	foot:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", -LIGHT_INSET, depth)
	UI.setGradient(foot, { "VERTICAL", 1, 0 }, 0, 0, 0, FOOT_SHADE)
	tex.stoaFoot = foot
	local parts = { foot }
	local from = 1
	for _, step in ipairs(LIGHT_STEPS) do
		local inset, to = step[1], step[2]
		local cap = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
		cap:SetTexture(UI.WHITE)
		cap:SetPoint("TOPLEFT", anchor, "TOPLEFT", inset, -from)
		cap:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT", -inset, -to)
		UI.paint(cap, token, alpha)
		cap.stoaCap = true
		local toe = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
		toe:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", inset, from)
		toe:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", -inset, to)
		toe:SetColorTexture(0, 0, 0, FOOT_SHADE)
		parts[#parts + 1], parts[#parts + 2] = cap, toe
		from = to
	end
	for _, method in ipairs({ "SetShown", "Show", "Hide" }) do
		hooksecurefunc(tex, method, function(self)
			for _, part in ipairs(parts) do part:SetShown(self:IsShown() and not part.stoaDropped) end
		end)
	end
	-- A window with a header band: the light falls on the content under
	-- the band, so the band stays one even tone from top to bottom (a
	-- raised band otherwise showed dark above the frame's top and lit
	-- below it).
	tex.stoaUnder = function(band)
		tex:ClearAllPoints()
		tex:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT", -LIGHT_INSET, 0)
		tex:SetPoint("LEFT", anchor, "LEFT", LIGHT_INSET, 0)
		tex:SetPoint("BOTTOM", anchor, "LEFT", 0, 0)
		for _, part in ipairs(parts) do
			if part.stoaCap then
				part.stoaDropped = true
				part:Hide()
			end
		end
	end
	return tex
end

function UI.bar(parent, width, height, token)
	local sb = CreateFrame("StatusBar", nil, parent)
	sb:SetSize(width, height)
	sb:SetStatusBarTexture(UI.WHITE)
	if UI.slate() then UI.barShade(sb) end
	UI.paint(sb, token)
	local track = sb:CreateTexture(nil, "BACKGROUND")
	track:SetAllPoints()
	if UI.matte() or UI.slateMatte() then
		-- Matte: the bar runs in a dark groove, a shade under the shell,
		-- not a lighter strip that reads as an outline when it is empty.
		track:SetColorTexture(0, 0, 0, 0.5)
	else
		UI.paint(track, "text", 0.08)
	end
	sb.track = track
	sb:SetMinMaxValues(0, 1)
	sb:SetValue(1)
	return sb
end

-- Carbon: a bar with rounded ends, in a rounded dark track. The bar's own
-- fill is hidden and a rounded piece follows its value and colour (a
-- status bar's texture can't be sliced). The value jumps, not glides, so
-- this is for quiet bars, not ones that ease.
local BAR_SLICE = 2
function UI.roundBar(sb)
	if not (UI.slateMatte() and sb and sb.GetStatusBarTexture) then return end
	local fill = UI.sliced(sb, "ARTWORK", "SlateBar.tga", 0, BAR_SLICE, true)
	local groove = UI.sliced(sb, "BACKGROUND", "SlateBar.tga", 0, BAR_SLICE, true)
	if not (fill and groove) then return end
	if sb.track then sb.track:Hide() end
	groove:SetVertexColor(0, 0, 0, 0.5)
	fill:ClearAllPoints()
	fill:SetPoint("TOPLEFT")
	fill:SetPoint("BOTTOMLEFT")
	sb:GetStatusBarTexture():SetAlpha(0)
	local function fit()
		local lo, hi = sb:GetMinMaxValues()
		local v = sb:GetValue()
		if Stoa:IsSecret(v) or Stoa:IsSecret(hi) then return end
		local share = (hi or 0) > (lo or 0) and (v - lo) / (hi - lo) or 0
		share = math.max(0, math.min(1, share))
		local width = (sb:GetWidth() or 0) * share
		fill:SetShown(width > 0.5)
		fill:SetWidth(math.max(width, sb:GetHeight() or 1))
	end
	hooksecurefunc(sb, "SetValue", fit)
	hooksecurefunc(sb, "SetMinMaxValues", fit)
	sb:HookScript("OnSizeChanged", fit)
	local set = sb.SetStatusBarColor
	sb.SetStatusBarColor = function(self, r, g, b, a)
		set(self, r, g, b, a)
		if type(r) == "number" and not Stoa:IsSecret(r) then fill:SetVertexColor(r, g, b, a or 1) end
	end
	local r, g, b, a = sb:GetStatusBarColor()
	if r then fill:SetVertexColor(r, g, b, a or 1) end
	sb.stoaRoundFill = fill
	fit()
end

-- Health and power glide to a new value rather than jump (the game eases
-- the bar itself, so it works on hidden values too). A bar snaps instead
-- when it has just changed whose health it shows, when its maximum moved
-- or isn't known yet, when it last stood empty (a death, a wipe), or when
-- the caller asks (the regular redraws): an ease that started from an
-- empty or unknown bar could leave the fill behind its value, so a raid
-- after a wipe read 100 over empty bars until the next real change.
local EASE = Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut

local function ease(sb, unit, max, value, snap)
	local plainMax, plainValue = Stoa:PlainNumber(max), Stoa:PlainNumber(value)
	local lastMax, lastValue = sb.stoaMax, sb.stoaValue
	sb.stoaMax, sb.stoaValue = plainMax, plainValue
	local guid = UnitGUID(unit)
	if guid == nil or Stoa:IsSecret(guid) then
		sb.stoaFor = nil
		return nil
	end
	local same = sb.stoaFor == guid
	sb.stoaFor = guid
	if snap or not same or not (EASE and Stoa.db and Stoa.db.smoothBars) then return nil end
	-- Hidden numbers can't be compared, so those glide as before.
	if plainMax == nil or plainValue == nil then return EASE end
	if plainMax <= 0 or plainMax ~= lastMax or not lastValue or lastValue <= 0 then return nil end
	return EASE
end

local function setValue(sb, value, interpolation)
	if interpolation and pcall(sb.SetValue, sb, value, interpolation) then return end
	sb:SetValue(value)
	-- Ends any glide still running from before.
	if sb.SetToTargetValue then pcall(sb.SetToTargetValue, sb) end
end

-- `snap` sets the bar straight to its value, never gliding.
function UI.setUnitBar(sb, unit, kind, snap)
	local max, value
	if kind == "health" then
		max, value = UnitHealthMax(unit), UnitHealth(unit)
	else
		max, value = UnitPowerMax(unit), UnitPower(unit)
	end
	local interpolation = ease(sb, unit, max, value, snap)
	sb:SetMinMaxValues(0, max)
	setValue(sb, value, interpolation)
end

function UI.classColor(unit)
	local _, classFile = UnitClass(unit)
	if not Stoa:ClassTint() or not classFile or Stoa:IsSecret(classFile) then
		return Stoa:Color("text")
	end
	local color = RAID_CLASS_COLORS[classFile]
	if not color then return Stoa:Color("text") end
	return color.r, color.g, color.b
end

-- Eases a frame's alpha. Alpha is safe to change on any frame in combat.
function UI.fade(frame, to, seconds)
	local from, start = frame:GetAlpha(), GetTime()
	frame.stoaFade = frame.stoaFade or CreateFrame("Frame")
	frame.stoaFade:SetScript("OnUpdate", Stoa:GuardUpdate(function(self)
		local progress = math.min((GetTime() - start) / seconds, 1)
		frame:SetAlpha(from + (to - from) * progress)
		if progress >= 1 then self:SetScript("OnUpdate", nil) end
	end))
end

-- Motion ---------------------------------------------------------------------
-- STOA's small eased moves, all made with the game's own animation groups
-- (the client runs them; no addon code per frame). Kept to STOA's own
-- frames: Blizzard windows and secure buttons are never animated.
-- Kept swift: nothing waits on them, and a window takes clicks at once.
UI.MOTION = { rise = 8, quick = 0.1, open = 0.16, grow = 0.14, stagger = 0.015 }

-- Rises (or slides) in from dx, dy short of its place while fading in.
-- `delay` holds it hidden first, for things that arrive one after another.
function UI.intro(region, dx, dy, seconds, delay)
	local group = region:CreateAnimationGroup()
	local from = group:CreateAnimation("Translation")
	from:SetOffset(-(dx or 0), -(dy or 0))
	from:SetDuration(0)
	from:SetOrder(1)
	if delay and delay > 0 then
		local hold = group:CreateAnimation("Alpha")
		hold:SetFromAlpha(0)
		hold:SetToAlpha(0)
		hold:SetDuration(delay)
		hold:SetOrder(1)
	end
	local move = group:CreateAnimation("Translation")
	move:SetOffset(dx or 0, dy or 0)
	move:SetDuration(seconds or UI.MOTION.open)
	move:SetOrder(2)
	move:SetSmoothing("OUT")
	local fade = group:CreateAnimation("Alpha")
	fade:SetFromAlpha(0)
	fade:SetToAlpha(1)
	fade:SetDuration(seconds or UI.MOTION.open)
	fade:SetOrder(2)
	fade:SetSmoothing("OUT")
	return group
end

-- A window of STOA's own rises in each time it opens.
function UI.riseOnShow(frame)
	if not frame or frame.stoaRise then return end
	frame.stoaRise = UI.intro(frame, 0, UI.MOTION.rise, UI.MOTION.open)
	frame:HookScript("OnShow", function(self) self.stoaRise:Play() end)
end

function UI.fadeIn(region, seconds)
	local group = region:CreateAnimationGroup()
	local fade = group:CreateAnimation("Alpha")
	fade:SetFromAlpha(0)
	fade:SetToAlpha(1)
	fade:SetDuration(seconds or UI.MOTION.quick)
	fade:SetSmoothing("OUT")
	-- A texture's alpha is its colour's alpha: a faint hover wash (white at
	-- 5%) would fade up to solid white. So the fade ends at the alpha the
	-- region rests at, read the first time it plays (after any tint).
	group:SetScript("OnPlay", function()
		if region.stoaRestAlpha == nil then
			local alpha = region.GetAlpha and region:GetAlpha()
			region.stoaRestAlpha = (type(alpha) == "number" and not Stoa:IsSecret(alpha)) and alpha or 1
		end
		fade:SetToAlpha(region.stoaRestAlpha)
	end)
	return group
end

-- Shows a region with a quick fade (and hides it at once).
function UI.softShow(region, on)
	if on then
		if region:IsShown() then return end
		region:Show()
		region.stoaSoft = region.stoaSoft or UI.fadeIn(region)
		region.stoaSoft:Play()
	else
		region:Hide()
	end
end

-- A mark that grows from its middle when it appears (a chosen tab's line).
function UI.growIn(region, axis)
	local group = region:CreateAnimationGroup()
	local scale = group:CreateAnimation("Scale")
	if axis == "y" then scale:SetScaleFrom(1, 0.1) else scale:SetScaleFrom(0.1, 1) end
	scale:SetScaleTo(1, 1)
	scale:SetOrigin("CENTER", 0, 0)
	scale:SetDuration(UI.MOTION.grow)
	scale:SetSmoothing("OUT")
	return group
end

-- A hidden parent for Blizzard frames Stoa replaces.
UI.hidden = CreateFrame("Frame")
UI.hidden:Hide()

-- A border drawn with four textures, for cues like a dispellable debuff.
-- outset pushes it outside the frame, for a soft halo around a border.
-- Hidden until set.
function UI.border(frame, size, outset)
	size, outset = size or 2, outset or 0
	local edges = {}
	for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		local tex = frame:CreateTexture(nil, "OVERLAY")
		tex:SetColorTexture(1, 1, 1)
		if side == "TOP" or side == "BOTTOM" then
			local y = side == "TOP" and outset or -outset
			tex:SetPoint(side .. "LEFT", -outset, y)
			tex:SetPoint(side .. "RIGHT", outset, y)
			UI.pixel(tex, "height", size)
		else
			local x = side == "LEFT" and -outset or outset
			tex:SetPoint("TOP" .. side, x, outset)
			tex:SetPoint("BOTTOM" .. side, x, -outset)
			UI.pixel(tex, "width", size)
		end
		tex:Hide()
		edges[#edges + 1] = tex
	end
	return {
		edges = edges,
		Set = function(_, r, g, b, a)
			for _, tex in ipairs(edges) do
				tex:SetVertexColor(r, g, b, a or 1)
				tex:Show()
			end
		end,
		Clear = function()
			for _, tex in ipairs(edges) do tex:Hide() end
		end,
	}
end

-- Unit cards ------------------------------------------------------------------
-- Party cards and raid cells share one card, after the Halo healer mockup:
-- name and health percent on top, a thick health bar with shields laid on
-- its empty end, and a row of word pips for your own buffs and dispels.
-- Party:UpdateCard fills them in.

UI.CARD_STYLES = {
	-- slateBar: Slate's health bar, a touch slimmer to make room for the
	-- thin mana line it hangs under it (card.mp, there only under Slate).
	party = { pad = 9, name = 16, bar = 12, slateBar = 10, pip = 16, pipFont = 11, gap = 6 },
	compact = { pad = 7, name = 14, bar = 8, slateBar = 7, pip = 14, pipFont = 10, gap = 5 },
	raid = { pad = 7, name = 15, bar = 9, pip = 14, pipFont = 10, gap = 5 },
	-- The compact raid cell: health fills the cell behind the name, and one
	-- word or the percent sits on the right.
	cell = { pad = 5, name = 11, cell = true },
	-- The same, a size down, for forty players.
	tiny = { pad = 4, name = 10, cell = true },
	-- A strip: no panel at all. A name, the health number and a hairline of
	-- health over the world, with one word after the name when it matters.
	-- Tanks and damage dealers see their party this way beside the Halo.
	strip = { pad = 0, name = 15, bar = 3, pip = 14, pipFont = 10, gap = 0, strip = true },
}
-- A strip rests this faint while its player is fine.
local STRIP_REST = 0.5

local MAX_PIPS = 3

local function makePip(card)
	local pip = CreateFrame("Frame", nil, card)
	local bg = pip:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(1, 1, 1)
	pip.bg = bg
	local text = pip:CreateFontString(nil, "OVERLAY")
	text:SetPoint("CENTER", 0, 0)
	pip.text = text
	pip:Hide()
	return pip
end

-- The shield tag: a small shield that empties as the shield on that
-- player absorbs damage. The game tells an addon what is left but never
-- what the shield started with, and in a fight even that number is hidden
-- (it can be handed to a bar, not read). So the amount seen a moment after
-- the tag first shows is kept as "full", and the bar does the dividing.
local SHIELD_ART = UI.MEDIA .. "Textures\\Shield"
local SHIELD_ROOM = 13
local shieldFull = {} -- unit -> what its shield held when it went up

local function pipShield(pip)
	if pip.shield then return pip.shield end
	local holder = CreateFrame("Frame", nil, pip)
	holder:SetPoint("TOPLEFT", 4, -2)
	holder:SetPoint("BOTTOMLEFT", 4, 2)
	holder:SetWidth(SHIELD_ROOM - 3)
	local back = holder:CreateTexture(nil, "ARTWORK")
	back:SetAllPoints()
	back:SetTexture(SHIELD_ART)
	local fill = CreateFrame("StatusBar", nil, holder)
	fill:SetAllPoints()
	fill:SetOrientation("VERTICAL")
	fill:SetStatusBarTexture(SHIELD_ART)
	holder.back, holder.fill = back, fill
	pip.shield = holder
	return holder
end

-- Whether the game answered, and its answer. The amount may be hidden, so
-- it is only ever handed on, never tested or compared.
local function absorbOf(unit)
	if not (unit and UnitGetTotalAbsorbs and UnitExists(unit)) then return false end
	local ok, amount = pcall(UnitGetTotalAbsorbs, unit)
	return ok, amount
end

local function showShield(pip, unit, sample)
	local holder = pipShield(pip)
	local r, g, b = Stoa:Color("panel")
	holder.back:SetVertexColor(r, g, b, 0.3)
	holder.fill:SetStatusBarColor(r, g, b, 1)
	local known, left
	if not sample then known, left = absorbOf(unit) end
	local full = known and shieldFull[unit]
	-- A measure only lasts as long as a shield can (see UI.shieldGauge).
	if type(full) == "table" and GetTime() - (full.at or 0) > 60 then
		shieldFull[unit], full = nil, nil
	end
	if known and full == nil then
		-- Shown full until the amount has settled; that is then the measure.
		shieldFull[unit] = false
		C_Timer.After(0.25, function()
			if shieldFull[unit] ~= false then return end
			local ok, amount = absorbOf(unit)
			if ok then shieldFull[unit] = { amount, at = GetTime() } end
		end)
	end
	if type(full) == "table" then
		holder.fill:SetMinMaxValues(0, full[1])
		holder.fill:SetValue(left)
	else
		-- A sample card, a client without the number, or not yet measured.
		holder.fill:SetMinMaxValues(0, 1)
		holder.fill:SetValue(sample and 0.65 or 1)
	end
	holder:Show()
	pip.text:ClearAllPoints()
	pip.text:SetPoint("CENTER", (SHIELD_ROOM - 1) / 2, 0)
end

local function hideShield(pip)
	if not pip.shield or not pip.shield:IsShown() then return end
	pip.shield:Hide()
	pip.text:ClearAllPoints()
	pip.text:SetPoint("CENTER", 0, 0)
end

-- A mark's drawing (the shield, the class marks): the painting darkened,
-- the painting itself over it as a fill that empties from the top down,
-- and a shadow cast down and to the right (a tight dark copy over a wider
-- faint one) so it sits on the ring rather than printed on it. Returns the
-- fill, a vertical bar; fill.SetArt swaps the drawing.
function UI.markArt(holder, size, art)
	local drop = math.max(2, math.floor(size * 0.1 + 0.5))
	local back = holder:CreateTexture(nil, "ARTWORK")
	back:SetPoint("TOPLEFT", 0, 0)
	back:SetPoint("BOTTOMRIGHT", -drop, drop)
	local soft = holder:CreateTexture(nil, "BORDER", nil, 0)
	soft:SetVertexColor(0, 0, 0, 0.3)
	soft:SetPoint("TOPLEFT", back, "TOPLEFT", drop - 1, -drop + 1)
	soft:SetPoint("BOTTOMRIGHT", back, "BOTTOMRIGHT", drop + 1, -drop - 1)
	local shadow = holder:CreateTexture(nil, "BORDER", nil, 1)
	shadow:SetVertexColor(0, 0, 0, 0.65)
	shadow:SetPoint("TOPLEFT", back, "TOPLEFT", drop / 2, -drop / 2)
	shadow:SetPoint("BOTTOMRIGHT", back, "BOTTOMRIGHT", drop / 2, -drop / 2)
	local fill = CreateFrame("StatusBar", nil, holder)
	fill:SetAllPoints(back)
	fill:SetOrientation("VERTICAL")
	fill:SetMinMaxValues(0, 1)
	fill:SetValue(1)
	function fill.SetArt(_, path)
		if fill.art == path then return end
		fill.art = path
		back:SetTexture(path)
		soft:SetTexture(path)
		shadow:SetTexture(path)
		fill:SetStatusBarTexture(path)
		fill:SetStatusBarColor(1, 1, 1, 1)
	end
	-- Painted silver (Tools/art/cut_marks.py), shown as painted; the
	-- drained part is the same painting darkened, so it stands off the
	-- gold ring either way.
	back:SetVertexColor(0.26, 0.26, 0.29, 0.95)
	fill:SetArt(art)
	return fill
end


-- A plain mark (the class marks, Modules/Halo/Mark.lua): SetShare(0..1)
-- empties it; `ease` glides there rather than snapping (a charge spent),
-- while a timer is simply set often.
function UI.markGauge(parent, size, art)
	local gauge = CreateFrame("Frame", nil, parent)
	gauge:SetSize(size, size)
	-- The drawing sits on a face of its own, so dimming it never fights
	-- the fades a parent runs on the gauge (the console folding).
	local face = CreateFrame("Frame", nil, gauge)
	face:SetAllPoints()
	local fill = UI.markArt(face, size, art)
	gauge.fill = fill
	function gauge:SetShare(share, ease)
		if ease and EASE then fill:SetValue(share, EASE) else fill:SetValue(share) end
	end
	function gauge:SetArt(path) fill:SetArt(path) end
	-- A buff you should have up and don't: the emblem empty and dimmed.
	function gauge:SetMissing(missing) face:SetAlpha(missing and 0.55 or 1) end
	gauge:Hide()
	return gauge
end

-- Your own shield as a gauge (the medallion, the Halo): the silver
-- shield, whose fill drains as it soaks up damage, the emptied part dark
-- slate. It shows while there is a shield.
--
-- Out of a fight the amount is a plain number: the fill is the amount
-- over the most it has held since it went up, gliding down as it drains.
--
-- In a fight the amount is secret: it can't be compared or worked out,
-- only handed to a bar. So the gauge rides a hidden 0 to 1 bar that is
-- given the amount: any shield fills it and slides the gauge into its
-- clipping window, none slides it out (the lethal skull's trick). For the
-- fill, what the shield held is measured a moment after the amount
-- changes and is handed to the fill as its top. Secret values can only be
-- set, never eased (an eased secret stays where it started, which left
-- the shield dark), and a measure only lasts as long as a shield can, so
-- one taken at a bad moment (the amount at nothing) can't stick.
local GAUGE_SLIDE = 4000
local MEASURE_LIFE = 60
local gaugeFull = {} -- unit -> { amount, at = when it was measured }, or false while measuring
local gaugeLast = {} -- unit -> the plain amount seen last

function UI.shieldGauge(parent, size)
	local gauge = CreateFrame("Frame", nil, parent)
	gauge:SetSize(size, size)
	gauge:SetClipsChildren(true)
	local slide = CreateFrame("StatusBar", nil, gauge)
	slide:SetStatusBarTexture(UI.WHITE)
	slide:SetStatusBarColor(0, 0, 0, 0)
	slide:SetSize(GAUGE_SLIDE, size)
	slide:SetPoint("RIGHT", gauge, "RIGHT")
	slide:SetMinMaxValues(0, 1)
	slide:SetValue(1)
	local holder = CreateFrame("Frame", nil, slide)
	holder:SetSize(size, size)
	holder:SetPoint("RIGHT", slide:GetStatusBarTexture(), "RIGHT")

	local fill = UI.markArt(holder, size, UI.MEDIA .. "Textures\\MarkShield")
	gauge.fill = fill

	-- A missed absorb event would leave the gauge stale, so while it shows
	-- it looks again twice a second.
	local wait = 0
	gauge:SetScript("OnUpdate", function(own, elapsed)
		wait = wait - elapsed
		if wait > 0 then return end
		wait = 0.5
		own:Update(own.unit)
	end)

	local function full()
		fill:SetMinMaxValues(0, 1)
		fill:SetValue(1)
	end

	-- `changed`: called for an absorb change, the moment a shield in a
	-- fight can be measured.
	function gauge:Update(unit, changed)
		unit = unit or "player"
		self.unit = unit
		local known, left = absorbOf(unit)
		if not known then
			self:Hide()
			return
		end
		local plain = Stoa:PlainNumber(left)
		if plain then
			if plain <= 0 then
				gaugeFull[unit], gaugeLast[unit] = nil, nil
				self:Hide()
				return
			end
			-- Any rise is a shield going up (or another on top) and is the
			-- new top; only a fall is damage soaked up. A top that isn't a
			-- plain number (measured in a fight) is measured again.
			local measure = type(gaugeFull[unit]) == "table" and Stoa:PlainNumber(gaugeFull[unit][1])
			local last = gaugeLast[unit]
			local rose = not measure or plain > measure or not last or plain > last
			if rose then
				measure = plain
				gaugeFull[unit] = { plain, at = GetTime() }
			end
			gaugeLast[unit] = plain
			fill:SetMinMaxValues(0, measure)
			if EASE and not rose then fill:SetValue(plain, EASE) else fill:SetValue(plain) end
			slide:SetValue(1)
			self:Show()
			return
		end
		-- In a fight: only ever handed on, never eased.
		gaugeLast[unit] = nil
		local top = gaugeFull[unit]
		if type(top) == "table" and changed and GetTime() - (top.at or 0) > MEASURE_LIFE then top = nil end
		if top == nil and changed then
			gaugeFull[unit] = false
			C_Timer.After(0.25, function()
				if gaugeFull[unit] ~= false then return end
				local ok, amount = absorbOf(unit)
				gaugeFull[unit] = ok and { amount, at = GetTime() } or nil
			end)
		end
		if type(top) == "table" then
			fill:SetMinMaxValues(0, top[1])
			fill:SetValue(left)
		else
			full()
		end
		slide:SetValue(left)
		self:Show()
	end

	-- A shield just went up on the unit (Modules/Halo/Halo.lua watches your
	-- auras): what it holds now is the top. Without this a fight kept a top
	-- measured earlier, at worst the moment the last shield broke, and the
	-- new shield showed empty however full it was.
	function gauge:Remeasure(unit)
		unit = unit or self.unit or "player"
		local known, left = absorbOf(unit)
		if not known or Stoa:PlainNumber(left) then return self:Update(unit) end
		gaugeFull[unit] = false
		C_Timer.After(0.25, function()
			if gaugeFull[unit] ~= false then return end
			local ok, amount = absorbOf(unit)
			gaugeFull[unit] = ok and { amount, at = GetTime() } or nil
			self:Update(unit)
		end)
	end

	gauge:Hide()
	return gauge
end

-- A row of the cards' word tags under any health bar (the tank watch, the
-- target), so your buffs read the same there as on a party card. Fill it
-- with UI.setPips.
function UI.pipRow(parent, hp, gap)
	local row = { pips = {}, hp = hp, style = {} }
	for i = 1, MAX_PIPS do
		local pip = makePip(parent)
		if i == 1 then
			pip:SetPoint("TOPLEFT", hp, "BOTTOMLEFT", 0, -(gap or 5))
		else
			pip:SetPoint("LEFT", row.pips[i - 1], "RIGHT", 4, 0)
		end
		pip:SetHeight(14)
		Stoa:SetFont(pip.text, "sans", 10)
		row.pips[i] = pip
	end
	return row
end

-- Rounded card pieces: one small image each, nine-sliced so the corners
-- keep their shape at any size. Clients without slicing get square ones.
local CARD_SLICE = 12
-- The Matte small key's pieces (Tools/art/matte_key.py) slice at 5.
local KEY_SLICE = 5
UI.KEY_SLICE = KEY_SLICE
-- The Matte card plate (4 pixel corner) is nine-sliced at 8.
local MATTE_SLICE = 8
UI.MATTE_SLICE = MATTE_SLICE

-- Matte: windows, tooltips, cards and tabs take the same pieces cut with a
-- 4 pixel corner (Tools/art/window_corners.py, the Sharp set), the small
-- pills a 2 pixel one (Tools/art/plate_corners.py), and the
-- block's soft bevel gives way to fine lines (Tools/art/matte_parts.py).
-- The swap is by name, here, so every caller follows. `keep` asks for the
-- named file as it is (a shape that has to match other art).
local SHARP = {}
for _, name in ipairs({ "WindowFill", "WindowEdge", "WindowTop", "WindowBottom", "CardTop", "CardFill", "CardEdge", "CardState", "TabFill", "TabEdge", "PlateFill", "PlateEdge" }) do
	SHARP[name .. ".tga"] = "Sharp" .. name .. ".tga"
end
SHARP["MatteBlock.tga"] = "SharpBlock.tga"

-- Slate's matte finish rounds its cards a little more.
local ROUND = {
	["CardFill.tga"] = "SlateRoundFill.tga", ["CardEdge.tga"] = "SlateRoundEdge.tga",
	["PlateFill.tga"] = "SlatePlateFill.tga", ["PlateEdge.tga"] = "SlatePlateEdge.tga",
}

local function sliced(parent, layer, file, outset, margin, keep)
	if not parent.CreateTexture then return nil end
	if not keep and SHARP[file] and UI.matte() then file = SHARP[file] end
	if not keep and ROUND[file] and UI.slateMatte() then file = ROUND[file] end
	local tex = parent:CreateTexture(nil, layer)
	-- (A guarded proxy, such as a game menu, hands back nothing.)
	if not tex then return nil end
	if not tex.SetTextureSliceMargins then
		tex:Hide()
		return nil
	end
	tex:SetTexture(UI.MEDIA .. "Textures\\" .. file)
	margin = margin or CARD_SLICE
	tex:SetTextureSliceMargins(margin, margin, margin, margin)
	if tex.SetTextureSliceMode and Enum and Enum.UITextureSliceMode then
		tex:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
	end
	outset = outset or 0
	tex:SetPoint("TOPLEFT", -outset, outset)
	tex:SetPoint("BOTTOMRIGHT", outset, -outset)
	return tex
end

UI.sliced = sliced

-- The same nine-slice on a texture someone else made (a game menu hands
-- out its own textures and takes them back when it closes).
function UI.slice(tex, file)
	if not (tex and tex.SetTextureSliceMargins) then return false end
	if SHARP[file] and UI.matte() then file = SHARP[file] end
	tex:SetTexture(UI.MEDIA .. "Textures\\" .. file)
	tex:SetTextureSliceMargins(CARD_SLICE, CARD_SLICE, CARD_SLICE, CARD_SLICE)
	if tex.SetTextureSliceMode and Enum and Enum.UITextureSliceMode then
		tex:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
	end
	return true
end

-- A rounded border with the same Set and Clear as UI.border, falling back
-- to it where slicing isn't available.
function UI.roundBorder(frame, file, size, outset)
	local tex = sliced(frame, "OVERLAY", file, outset)
	if not tex then return UI.border(frame, size, outset) end
	tex:Hide()
	return {
		edges = { tex },
		Set = function(_, r, g, b, a)
			tex:SetVertexColor(r, g, b, a or 1)
			tex:Show()
		end,
		Clear = function() tex:Hide() end,
	}
end

-- Small rounded pieces for thin bars (nameplates): a filled pill behind
-- the bar and a 1px rounded outline that can be set and cleared like
-- UI.border. Square where slicing isn't available.
-- `keep`: the round pill even in Matte (the nameplate styles a player
-- picks by name).
local PLATE_SLICE = 5

function UI.pillFill(frame, outset, keep)
	local tex = sliced(frame, "BACKGROUND", "PlateFill.tga", outset, PLATE_SLICE, keep)
	if not tex then
		tex = frame:CreateTexture(nil, "BACKGROUND")
		tex:SetColorTexture(1, 1, 1)
		tex:SetPoint("TOPLEFT", -outset, outset)
		tex:SetPoint("BOTTOMRIGHT", outset, -outset)
	end
	tex:SetDrawLayer("BACKGROUND", -8)
	return tex
end

function UI.pillEdge(frame, outset, keep)
	local tex = sliced(frame, "OVERLAY", "PlateEdge.tga", outset, PLATE_SLICE, keep)
	if not tex then return UI.border(frame, 1, outset) end
	tex:Hide()
	return {
		edges = { tex },
		Set = function(_, r, g, b, a)
			tex:SetVertexColor(r, g, b, a or 1)
			tex:Show()
		end,
		Clear = function() tex:Hide() end,
	}
end

-- Blizzard's collapse buttons as a quiet minus or plus that warms to the
-- accent under the mouse. Returns a function taking the collapsed state.
function UI.foldGlyph(button)
	local function plain()
		for _, getter in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture" }) do
			local tex = button[getter] and button[getter](button)
			if tex then tex:SetAlpha(0) end
		end
	end
	local glyph = UI.glyph(button, "Minus", 12, "muted")
	glyph:SetPoint("CENTER", 0, 0)
	button:HookScript("OnEnter", function() glyph:SetVertexColor(Stoa:Color("accent")) end)
	button:HookScript("OnLeave", function() glyph:SetVertexColor(Stoa:Color("muted")) end)
	return function(collapsed)
		plain()
		glyph:SetTexture(GLYPH .. (collapsed and "Plus" or "Minus"))
	end
end

-- Matte: the bevel that makes a card, plaque or window a moulded block
-- (Tools/art/matte_parts.py): lit along the top, dark along the bottom.
-- It carries its own black and white, so it is never tinted.
function UI.mould(frame, outset)
	if not UI.matte() or not frame or frame.stoaMould then return end
	local tex = sliced(frame, "BORDER", "MatteBlock.tga", outset)
	if not tex then return end
	tex:SetDrawLayer("BORDER", 1)
	frame.stoaMould = tex
	return tex
end

-- A rounded panel with a hairline edge behind a whole frame, for windows
-- Stoa restyles. `kind` "window" takes the window corners (10px) instead
-- of the card ones. Square where slicing isn't available.
function UI.roundPanel(frame, alpha, kind)
	local fill, edgeFile = "CardFill.tga", "CardEdge.tga"
	-- Windows are solid: at 0.96 a name or light behind one showed through.
	if kind == "window" then fill, edgeFile, alpha = "WindowFill.tga", "WindowEdge.tga", alpha or 1 end
	local bg = sliced(frame, "BACKGROUND", fill)
	if bg then
		bg:SetDrawLayer("BACKGROUND", -8)
		UI.tint(bg, "panel", alpha or 0.96)
	else
		bg = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
		bg:SetAllPoints()
		UI.paint(bg, "panel", alpha or 0.96)
	end
	local edge = UI.roundBorder(frame, edgeFile, 1)
	for _, tex in ipairs(edge.edges) do
		UI.tint(tex, "hairline", UI.edgeAlpha())
		tex:Show()
	end
	frame.stoaPanelEdge = edge
	frame.stoaPanelBg = bg
	-- Carbon: the cards' ledge and hatch on a window. Its lip hangs on a
	-- frame a level under the window, as the fill takes the bottom sublevel.
	if kind == "window" and UI.slateMatte() and (alpha or 1) > 0 then
		local lip = UI.ledge(frame, bg, nil, "WindowFill.tga")
		local level = lip and frame:GetFrameLevel() or 0
		if lip and level > 0 then
			local under = CreateFrame("Frame", nil, frame)
			under:SetFrameLevel(level - 1)
			under:SetAllPoints()
			lip:SetParent(under)
		elseif lip then
			lip:Hide()
		end
	end
	-- Slate: a breath of light at the top of a window.
	if kind == "window" and UI.slate() and (alpha or 1) > 0 then
		frame.stoaTopLight = UI.topLight(frame, "text", 0.07)
		if frame.stoaHeader then frame.stoaTopLight.stoaUnder(frame.stoaHeader) end
	end
	UI.mould(frame)
	UI.paintNew()
	return bg
end

-- A hairline that fades out at both ends, for dividing sections. Returns a
-- frame to place like any line (set its two side points).
function UI.fadeRule(parent, token, alpha)
	local rule = CreateFrame("Frame", nil, parent)
	UI.pixel(rule, "height")
	for i, side in ipairs({ "LEFT", "RIGHT" }) do
		local tex = rule:CreateTexture(nil, "BORDER")
		tex:SetTexture(UI.WHITE)
		tex:SetPoint("TOP" .. side)
		tex:SetPoint("BOTTOM" .. side)
		tex:SetPoint(i == 1 and "RIGHT" or "LEFT", rule, "CENTER")
		UI.gradient(tex, token or "text", alpha or 0.28, "HORIZONTAL", i == 1 and 0 or 1, i == 1 and 1 or 0)
	end
	UI.paintNew()
	return rule
end

-- A soft shadow under a raised band: a dark line and a short fade below it.
function UI.shadowLine(parent, anchor)
	local line = parent:CreateTexture(nil, "BORDER", nil, 2)
	line:SetTexture(UI.WHITE)
	line:SetVertexColor(0, 0, 0, 0.7)
	UI.pixel(line, "height")
	line:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT")
	line:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT")
	local fall = parent:CreateTexture(nil, "BORDER", nil, 1)
	fall:SetTexture(UI.WHITE)
	fall:SetHeight(4)
	fall:SetPoint("TOPLEFT", line, "BOTTOMLEFT")
	fall:SetPoint("TOPRIGHT", line, "BOTTOMRIGHT")
	UI.setGradient(fall, { "VERTICAL", 0, 1 }, 0, 0, 0, 0.35)
	return line, fall
end

-- Window depth ---------------------------------------------------------------
-- What lies behind the body of every window (quests, merchants, bags,
-- Stoa's own pages) but never the console, buttons or tooltips: a recessed
-- well in both looks, with the grain lying in it in Matte. (Leather wore a stone with faint
-- rings here until 2.1.)

-- The Matte material (Stoa.db.material): the console and windows as
-- moulded black hardware, a fine grain (Tools/art/matte_grain.py) in place
-- of leather and stone. The grain is drawn one texel to the screen pixel.
UI.GRAIN = UI.MEDIA .. "Textures\\MatteGrain"
local GRAIN_SIZE = 128
-- Satin is the flat finish of a matte speaker: no grain at all (even a
-- faint one read as speckle); Soft is half of Smooth, a hint of texture.
-- A saved "rough" (dropped) reads as satin.
local GRAIN_ALPHA = { satin = 0, soft = 0.035, smooth = 0.07, fine = 0.105 }

function UI.matte()
	return Stoa.db ~= nil and Stoa.db.material == "matte"
end

-- The Slate material: modern and flat. Leather's rounded panels without
-- the leather, brass or shine, Inter for every word (Tokens.lua), and the
-- console split into separate rounded cards (Console:BuildSlate). It adds
-- no art of its own.
function UI.slate()
	return Stoa.db ~= nil and Stoa.db.material == "slate"
end

-- Slate's matte finish (Stoa.db.slateFinish, reload): every card drawn
-- like the target plaque (UI.plaque): one flat near-solid panel and its
-- fine edge, with no soft shadow and no lit top.
function UI.slateMatte()
	return Stoa.db ~= nil and Stoa.db.material == "slate" and Stoa.db.slateFinish == "matte"
end

-- Matte's touches. The ledge: a catch of light along a card's top edge and
-- a dark lip under its foot, so it reads as a cut slab. `fill` is what the
-- catch follows; the lip is the card's own shape dropped LEDGE.drop below
-- it (its stoaDrop, for callers that place the parts themselves). With it
-- comes a faint 1px diagonal hatch fading down the face, following `fill`.
UI.LEDGE = { catch = 0.09, lip = 0.65, drop = 2, inset = 6, hatch = 0.06, hatchInset = 4 }
function UI.ledge(owner, fill, layer, lipFile)
	if not (UI.slateMatte() and owner and owner.CreateTexture and fill) then return nil end
	local L = UI.LEDGE
	-- (`lipFile`: the surface's own shape, where it isn't a card's.)
	local lip = UI.sliced(owner, layer or "BACKGROUND", lipFile or "CardFill.tga")
	if lip then
		lip:SetDrawLayer(layer or "BACKGROUND", -5)
		lip:SetVertexColor(0, 0, 0, L.lip)
		lip.stoaDrop = L.drop
		lip:ClearAllPoints()
		lip:SetPoint("TOPLEFT", 0, -L.drop)
		lip:SetPoint("BOTTOMRIGHT", 0, -L.drop)
	end
	local catch = owner:CreateTexture(nil, layer or "BACKGROUND", nil, 1)
	catch:SetTexture(UI.WHITE)
	UI.pixel(catch, "height")
	catch:SetPoint("TOPLEFT", fill, "TOPLEFT", L.inset, -1)
	catch:SetPoint("TOPRIGHT", fill, "TOPRIGHT", -L.inset, -1)
	UI.tint(catch, "text", L.catch)
	local hatch = owner:CreateTexture(nil, layer or "BACKGROUND", nil, 0)
	hatch:SetTexture(UI.MEDIA .. "Textures\\MatteHatch", "REPEAT", "REPEAT")
	if hatch.SetHorizTile then hatch:SetHorizTile(true) end
	if hatch.SetVertTile then hatch:SetVertTile(true) end
	hatch:SetPoint("TOPLEFT", fill, "TOPLEFT", L.hatchInset, -L.hatchInset)
	hatch:SetPoint("BOTTOMRIGHT", fill, "RIGHT", -L.hatchInset, 0)
	-- Strongest at the top, gone by the card's middle.
	UI.gradient(hatch, "text", L.hatch, "VERTICAL", 0, 1)
	local r, g, b = Stoa:Color("text")
	UI.setGradient(hatch, { "VERTICAL", 0, 1 }, r, g, b, L.hatch)
	return lip, catch, hatch
end

-- The wells: a row of figures sits in a darker rounded well pressed into
-- the card, with a faint shine along its top. `region` is the row; a font
-- string's well is drawn on its parent and shows and hides with it.
UI.WELL = { fill = 0.3, shine = 0.05, pad = 6, slice = 5 }
-- How far a well reaches above and below its row (rows that move into a
-- tighter spot take a thinner well).
function UI.wellPad(well, padY)
	if not (well and well.stoaRegion) then return end
	local region, pad = well.stoaRegion, well.stoaPadX or UI.WELL.pad
	well:ClearAllPoints()
	well:SetPoint("TOPLEFT", region, "TOPLEFT", -pad, padY)
	well:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", pad, -padY)
end
function UI.rowWell(region, padY, padX)
	if not (UI.slateMatte() and region) then return nil end
	local owner = region.CreateTexture and region or region:GetParent()
	if not (owner and owner.CreateTexture) then return nil end
	local W = UI.WELL
	padY = padY or 0
	local well = UI.sliced(owner, "BACKGROUND", "SlateWell.tga", nil, W.slice, true)
	if not well then return nil end
	well:SetDrawLayer("BACKGROUND", 2)
	well:SetVertexColor(0, 0, 0, W.fill)
	well.stoaRegion, well.stoaPadX = region, padX
	UI.wellPad(well, padY)
	local shine = owner:CreateTexture(nil, "BACKGROUND", nil, 3)
	shine:SetTexture(UI.WHITE)
	UI.pixel(shine, "height")
	shine:SetPoint("TOPLEFT", well, "TOPLEFT", W.slice, -1)
	shine:SetPoint("TOPRIGHT", well, "TOPRIGHT", -W.slice, -1)
	UI.tint(shine, "text", W.shine)
	if owner ~= region then
		local function follow()
			local on = region:IsShown()
			well:SetShown(on)
			shine:SetShown(on)
		end
		for _, method in ipairs({ "Show", "Hide", "SetShown" }) do hooksecurefunc(region, method, follow) end
		follow()
	end
	return well, shine
end


-- A chip's ledge (chat tabs, the menu words): a 1px catch along its top
-- and a dark lip under its foot, the cards' ledge at a chip's size.
function UI.chipLedge(chip)
	if not (UI.slateMatte() and chip and chip.CreateTexture) then return nil end
	local L = UI.LEDGE
	-- The lip is drawn on the chip's parent, under the chip, and shows
	-- and hides with it.
	local under = chip:GetParent()
	local lip = under and under.CreateTexture and sliced(under, "BACKGROUND", "PlateFill.tga", nil, PLATE_SLICE)
	if lip then
		lip:SetDrawLayer("BACKGROUND", 7)
		lip:SetVertexColor(0, 0, 0, L.lip)
		lip:ClearAllPoints()
		lip:SetPoint("TOPLEFT", chip, "TOPLEFT", 0, -L.drop)
		lip:SetPoint("BOTTOMRIGHT", chip, "BOTTOMRIGHT", 0, -L.drop)
		local function follow() lip:SetShown(chip:IsShown()) end
		for _, method in ipairs({ "Show", "Hide", "SetShown" }) do hooksecurefunc(chip, method, follow) end
		follow()
	end
	local catch = chip:CreateTexture(nil, "BACKGROUND", nil, -6)
	catch:SetTexture(UI.WHITE)
	UI.pixel(catch, "height")
	catch:SetPoint("TOPLEFT", chip, "TOPLEFT", PLATE_SLICE, -1)
	catch:SetPoint("TOPRIGHT", chip, "TOPRIGHT", -PLATE_SLICE, -1)
	UI.tint(catch, "text", L.catch)
	return lip, catch
end

-- Carbon on a surface (UI.surface with opts.round): the cards' ledge and
-- hatch, the lip moved under the surface's fill (both start at the
-- bottom sublevel, so the fill steps up one).
-- `square`: the surface keeps the windows' corner (not opts.round).
function UI.carbonSurface(frame, fill, square)
	if not (fill and UI.slateMatte()) then return nil end
	local lip, catch, hatch = UI.ledge(frame, fill, nil, square and "WindowFill.tga" or nil)
	if lip then
		lip:SetDrawLayer("BACKGROUND", -8)
		local _, level = fill:GetDrawLayer()
		if (level or -8) <= -8 then fill:SetDrawLayer("BACKGROUND", -7) end
	end
	return lip, catch, hatch
end

-- The Classic material: the heritage look of Warcraft's own consoles. It
-- is Leather everywhere but the console, which becomes a carved wall with
-- the portrait under a raised arch (Console:BuildArt), and the headings,
-- which take the game's own font (Tokens.lua; no file of ours).
function UI.classic()
	return Stoa.db ~= nil and (Stoa.db.material == "classic" or Stoa.db.material == "forge")
end

-- Forge: Classic's machinery with plaques for you and your target either
-- side of a cast bar over the bars, in one of two looks (Stoa.db.forgeLook):
-- gilded (dark stone, a gold-edged rim rising in wings at the centre) or
-- riveted (slate under an iron rail).
function UI.forge()
	return Stoa.db ~= nil and Stoa.db.material == "forge"
end

-- The colour of Classic's painted trim (dull brass on stone, forged iron
-- on timber), for the few drawn lines that join it, such as the chat tabs.
function UI.classicTrim()
	if UI.classicWall() == "timber" then return 0.42, 0.40, 0.38, 1 end
	if UI.classicWall() == "basalt" then return 0.59, 0.69, 0.78, 1 end
	if UI.classicWall() == "gilded" then return 0.8, 0.62, 0.3, 1 end
	return 0.66, 0.58, 0.42, 1
end

-- The console's trim colour, for drawn lines that join it (the docked
-- target plaque): the theme's accent, or Classic's painted trim.
function UI.trimColor()
	if UI.classic() then return UI.classicTrim() end
	return Stoa:Color("accent")
end

-- Classic's wall, "stone", "timber" or "basalt", with "faction" settled
-- for this character: timber and iron for the Horde, stone and gold
-- otherwise.
function UI.classicWall()
	if UI.forge() then return Stoa.db.forgeLook == "riveted" and "basalt" or "gilded" end
	local wall = Stoa.db and Stoa.db.classicWall or "faction"
	if wall == "faction" then
		wall = UnitFactionGroup and UnitFactionGroup("player") == "Horde" and "timber" or "stone"
	end
	return wall
end

-- The wall's sunken panel, where it is painted, else the plain recess;
-- and the wall's own tile.
function UI.classicPanel()
	local wall = UI.classicWall()
	if wall == "gilded" then return "ForgePanel" end
	return (wall == "stone" or wall == "basalt") and ("Classic" .. wall:gsub("^%l", string.upper) .. "Panel") or "ClassicBay"
end

function UI.classicTile()
	if UI.classicWall() == "gilded" then return "ClassicBasalt" end
	return "Classic" .. (UI.classicWall():gsub("^%l", string.upper))
end

-- Classic in basalt and steel: slabs, chamfered panels and a slanted nav
-- bar along the console's top.
function UI.basalt()
	return UI.classic() and UI.classicWall() == "basalt"
end

-- Spaced capitals for Basalt's headings and nav words: a thin space
-- between the letters (FontStrings have no tracking of their own), a
-- wider gap between words. Plain capitals elsewhere.
function UI.spaced(text)
	text = tostring(text or ""):upper()
	if not UI.basalt() then return text end
	local out = {}
	for word in text:gmatch("%S+") do
		local letters = {}
		for ch in word:gmatch("[%z\1-\127\194-\244][\128-\191]*") do letters[#letters + 1] = ch end
		out[#out + 1] = table.concat(letters, "\226\128\137")
	end
	return table.concat(out, "\226\128\137 \226\128\137")
end

-- Leather and Matte: controls and window parts drawn as if tooled into
-- the material. Fields, tracks and tiles sit pressed in (dark ground, a
-- shade along their top, a faint catch of light under their foot); the
-- chosen piece stands up as a raised plate. The accent is kept for what
-- you act on: a small diamond, a switch's knob, a window's main button.
function UI.tooled()
	return not UI.slate()
end

UI.TOOLED = { well = 0.38, shade = 0.5, catch = 0.07, raise = 0.07, raiseTop = 0.12 }

-- A pressed-in ground behind a frame. `file` is the shape (PlateFill for
-- pills, CardFill for cards). Returns the fill; .catch and .shade hang
-- from it so a caller can hide the lot with frame.stoaPress:SetShown.
function UI.pressIn(frame, file, outset)
	if not frame or not frame.CreateTexture then return end
	if frame.stoaPress then return frame.stoaPress end
	local T = UI.TOOLED
	file = file or "CardFill.tga"
	local fill = sliced(frame, "BACKGROUND", file, outset or 0, file == "PlateFill.tga" and 5 or nil)
	if not fill then
		fill = frame:CreateTexture(nil, "BACKGROUND")
		fill:SetTexture(UI.WHITE)
		fill:SetAllPoints()
	end
	fill:SetDrawLayer("BACKGROUND", -7)
	fill:SetVertexColor(0, 0, 0, T.well)
	-- The shade under the top edge, kept clear of the rounded corners.
	local tall = tonumber(frame:GetHeight()) or 20
	local inset = file == "PlateFill.tga" and math.min(10, math.max(3, tall / 2)) or 5
	local shade = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
	shade:SetTexture(UI.WHITE)
	shade:SetHeight(3)
	shade:SetPoint("TOPLEFT", inset, outset or 0)
	shade:SetPoint("TOPRIGHT", -inset, outset or 0)
	UI.setGradient(shade, { "VERTICAL", 0, 1 }, 0, 0, 0, T.shade)
	-- The catch of light along the foot, outside the shape.
	local catch = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
	catch:SetTexture(UI.WHITE)
	UI.pixel(catch, "height")
	catch:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", inset, -(outset or 0))
	catch:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", -inset, -(outset or 0))
	UI.paint(catch, "text", T.catch)
	fill.shade, fill.catch = shade, catch
	function fill:SetPressed(on)
		self:SetShown(on)
		shade:SetShown(on)
		catch:SetShown(on)
	end
	frame.stoaPress = fill
	return fill
end

-- A raised plate on a frame (the chosen segment, a hovered line): a warm
-- ground a step lighter, a lit top edge and a dark line under its foot.
function UI.raisePlate(frame, file)
	local T = UI.TOOLED
	file = file or "PlateFill.tga"
	local fill = sliced(frame, "BACKGROUND", file, 0, file == "PlateFill.tga" and 5 or nil)
	if not fill then
		fill = frame:CreateTexture(nil, "BACKGROUND")
		fill:SetTexture(UI.WHITE)
		fill:SetAllPoints()
	end
	fill:SetDrawLayer("BACKGROUND", -4)
	local tall = tonumber(frame:GetHeight()) or 20
	local inset = file == "PlateFill.tga" and math.min(10, math.max(3, tall / 2)) or 5
	local top = frame:CreateTexture(nil, "BACKGROUND", nil, -3)
	top:SetTexture(UI.WHITE)
	UI.pixel(top, "height")
	top:SetPoint("TOPLEFT", inset, 0)
	top:SetPoint("TOPRIGHT", -inset, 0)
	local foot = frame:CreateTexture(nil, "BACKGROUND", nil, -4)
	foot:SetTexture(UI.WHITE)
	UI.pixel(foot, "height")
	foot:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", inset, 0)
	foot:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", -inset, 0)
	foot:SetVertexColor(0, 0, 0, 0.6)
	local plate = { fill = fill, top = top, foot = foot }
	function plate:Paint()
		local r, g, b = Stoa:Color("text")
		UI.setGradient(fill, { "VERTICAL", 0.55, 1 }, r, g, b, T.raise)
		top:SetVertexColor(r, g, b, T.raiseTop)
	end
	function plate:SetShown(on)
		fill:SetShown(on)
		top:SetShown(on)
		foot:SetShown(on)
		if on then self:Paint() end
	end
	function plate:Show() self:SetShown(true) end
	function plate:Hide() self:SetShown(false) end
	plate:Paint()
	return plate
end

-- A horizontal rule tooled into the material: a dark crease with a faint
-- catch of light under it. Placed like UI.line (set its two side points).
function UI.crease(parent)
	local rule = CreateFrame("Frame", nil, parent)
	rule:SetHeight(2)
	local dark = rule:CreateTexture(nil, "BORDER")
	dark:SetTexture(UI.WHITE)
	UI.pixel(dark, "height")
	dark:SetPoint("TOPLEFT")
	dark:SetPoint("TOPRIGHT")
	dark:SetVertexColor(0, 0, 0, UI.TOOLED.shade + 0.05)
	local catch = rule:CreateTexture(nil, "BORDER")
	catch:SetTexture(UI.WHITE)
	UI.pixel(catch, "height")
	catch:SetPoint("TOPLEFT", dark, "BOTTOMLEFT")
	catch:SetPoint("TOPRIGHT", dark, "BOTTOMRIGHT")
	UI.paint(catch, "text", UI.TOOLED.catch)
	return rule
end

-- The chosen mark of Leather and Matte: a small accent diamond.
function UI.chosenMark(parent, size)
	local mark = UI.glyph(parent, "DiamondSmall", size or 8, "accent")
	UI.tint(mark, "accent")
	mark:Hide()
	return mark
end

function UI.grainAlpha()
	return GRAIN_ALPHA[Stoa.db and Stoa.db.grain] or GRAIN_ALPHA.soft
end

function UI.fitGrain(tex)
	local width, height = tex:GetWidth(), tex:GetHeight()
	if Stoa:IsSecret(width) or Stoa:IsSecret(height) or not width or width <= 0 then return end
	local perUnit = 1
	local screenHeight = GetPhysicalScreenSize and select(2, GetPhysicalScreenSize())
	local scale = tex:GetEffectiveScale()
	if screenHeight and screenHeight > 0 and scale and scale > 0 then
		perUnit = scale * screenHeight / 768
	end
	tex:SetTexCoord(0, width * perUnit / GRAIN_SIZE, 0, height * perUnit / GRAIN_SIZE)
end

local STONE_INSET = 2
-- Leather's windows have a recessed body: a step darker than the header
-- and footer, with a soft shadow falling in from each edge (deepest under
-- the header), as the console's wells are. Flat colour only, no art.
local WELL_FILL = 0.30
local WELL_SHADE = { top = { 16, 0.62 }, bottom = { 10, 0.42 }, left = { 10, 0.45 }, right = { 10, 0.45 } }
local stones = {}

local function fitStone(tex)
	if tex.stoaGrain then return UI.fitGrain(tex) end
end

local function shade(frame, tex, side)
	local size, alpha = WELL_SHADE[side][1], WELL_SHADE[side][2]
	if tex.stoaGrain then size = math.floor(size * 0.6 + 0.5) end
	local part = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
	part:SetColorTexture(1, 1, 1, 1)
	local clear, solid = CreateColor and CreateColor(0, 0, 0, 0), CreateColor and CreateColor(0, 0, 0, alpha)
	local vertical = side == "top" or side == "bottom"
	if vertical then
		part:SetPoint(side == "top" and "TOPLEFT" or "BOTTOMLEFT", tex)
		part:SetPoint(side == "top" and "TOPRIGHT" or "BOTTOMRIGHT", tex)
		part:SetHeight(size)
	else
		part:SetPoint(side == "left" and "TOPLEFT" or "TOPRIGHT", tex)
		part:SetPoint(side == "left" and "BOTTOMLEFT" or "BOTTOMRIGHT", tex)
		part:SetWidth(size)
	end
	-- (A vertical gradient runs from the bottom colour to the top one, a
	-- horizontal one from left to right.)
	local dark = side == "top" or side == "right"
	if not (clear and part.SetGradient and pcall(part.SetGradient, part, vertical and "VERTICAL" or "HORIZONTAL", dark and clear or solid, dark and solid or clear)) then
		part:SetColorTexture(0, 0, 0, alpha * 0.4)
	end
	return part
end

-- `top` and `bottom` are what the stone sits between (the header and the
-- footer), or nothing for the whole window.
function UI.stone(frame, top, bottom)
	if not frame or not frame.CreateTexture or frame.stoaStone then return end
	local tex = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
	-- Matte windows wear the grain where the others wear the stone.
	tex.stoaGrain = UI.matte()
	if tex.stoaGrain then tex:SetTexture(UI.GRAIN, "REPEAT", "REPEAT") end
	if top then
		tex:SetPoint("TOPLEFT", top, "BOTTOMLEFT")
		tex:SetPoint("TOPRIGHT", top, "BOTTOMRIGHT")
	else
		tex:SetPoint("TOPLEFT", STONE_INSET, -STONE_INSET)
		tex:SetPoint("TOPRIGHT", -STONE_INSET, -STONE_INSET)
	end
	if bottom then
		tex:SetPoint("BOTTOM", bottom, "TOP")
	else
		tex:SetPoint("BOTTOM", 0, STONE_INSET)
	end
	-- A window with no header or footer has nothing to sit below, so it
	-- keeps the panel's own shade and only the edges fall away.
	local fill = (top or bottom) and WELL_FILL or 0
	tex.shades = { shade(frame, tex, "top"), shade(frame, tex, "bottom"), shade(frame, tex, "left"), shade(frame, tex, "right") }
	if tex.stoaGrain then
		-- Matte: the same well, moulded tighter, with the grain lying in it.
		tex:SetVertexColor(1, 1, 1, UI.grainAlpha())
		local floor = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
		floor:SetColorTexture(0, 0, 0, fill)
		floor:SetAllPoints(tex)
		table.insert(tex.shades, floor)
	else
		tex:SetColorTexture(0, 0, 0, fill)
	end
	frame.stoaStone = tex
	stones[#stones + 1] = tex
	if frame.HookScript then
		pcall(frame.HookScript, frame, "OnSizeChanged", function() pcall(fitStone, tex) end)
		-- A window dressed before it has a size is never fitted (the
		-- texture then stretches once across the whole of it), and a
		-- header that grows changes the stone's height without a resize.
		pcall(frame.HookScript, frame, "OnShow", function()
			pcall(fitStone, tex)
			-- And once more when the game has laid the window out.
			if C_Timer and C_Timer.After then C_Timer.After(0, function() pcall(fitStone, tex) end) end
		end)
	end
	pcall(fitStone, tex)
	local shown = Stoa.db == nil or Stoa.db.windowStone ~= false
	tex:SetShown(shown)
	for _, part in ipairs(tex.shades or {}) do part:SetShown(shown) end
	return tex
end

-- The rulebook ----------------------------------------------------------------
-- Every Stoa surface is one of five (see the cohesion stock-take):
--   panel  windows and pages: fill, one hairline edge, the stone
--   card   unit plaques, tooltips, party cells: fill and edge, no stone
--   well   the dark ground behind bars, lists and inputs
--   band   the lighter header strip, a dark shadow line under it
--   tray   the darker, recessed footer strip
-- They share one corner (Tools/art/window_corners.py RADIUS) and one
-- hairline edge. Spacing comes from Stoa.space, type from Stoa.typeSize,
-- and state words and their colours from Stoa.states (UI.badge). A surface
-- drawn any other way needs a reason written beside it. /stoa gallery
-- shows them all side by side.

UI.SURFACES = {
	panel = { fill = "panel", alpha = 1, edge = true, stone = true },
	card = { fill = "panel", alpha = 0.97, edge = true },
	-- Behind bars: dark enough that any fill colour reads against it.
	well = { black = 0.72, layer = -5 },
	-- Behind a group inside a window (quest rewards, bag slots).
	inset = { black = 0.22, layer = -5 },
}

-- Header tints by what a window is for: warm for trade, cool for people,
-- the plain light band for the rest.
UI.WINDOW_FAMILIES = {
	trade = { token = "accent", alpha = 0.10 },
	social = { token = "mana", alpha = 0.10 },
	plain = { token = "text", alpha = 0.06 },
}
local FOOTER_SHADE = 0.32

-- The header band along a frame's top. `size` is its height in pixels, or a
-- region the band ends at (it stops at that region's top). `family` is a
-- UI.WINDOW_FAMILIES key.
-- `plain`: the band is drawn dark like Blizzard's content under it (the
-- Blizzard windows' treatment), with no shadow line.
UI.PLAIN_HEADER_DARK = 0.48
function UI.band(frame, size, family, plain)
	local header = sliced(frame, "BACKGROUND", "WindowTop.tga")
	if not header then return nil end
	header:ClearAllPoints()
	header:SetPoint("TOPLEFT")
	header:SetPoint("TOPRIGHT")
	if type(size) == "number" then
		header:SetHeight(size)
	else
		header:SetPoint("BOTTOM", size, "TOP")
	end
	header:SetDrawLayer("BACKGROUND", -6)
	frame.stoaHeader = header
	if plain then
		-- Blizzard's windows: a dark metal plate across the top, embossed
		-- (neutral, no warm tone, as everywhere else): a sheen on its upper
		-- half, a bright hairline along its top and a dark line with a
		-- soft fall under it.
		header:SetVertexColor(0, 0, 0, UI.PLAIN_HEADER_DARK)
		frame.stoaPlainHeader = true
		UI.emboss(frame, header)
	else
		if family == "trade" and UI.slate() then family = "plain" end
		local tint = UI.WINDOW_FAMILIES[family or "plain"] or UI.WINDOW_FAMILIES.plain
		UI.tint(header, tint.token, tint.alpha)
		UI.shadowLine(frame, header)
	end
	if frame.stoaTopLight and frame.stoaTopLight.stoaUnder then frame.stoaTopLight.stoaUnder(header) end
	UI.paintNew()
	return header
end

-- The embossed metal look on a header band (see UI.band).
local EMBOSS_INSET = 8
function UI.emboss(frame, header)
	-- The sheen runs the header's full width in the header's own rounded
	-- shape, so its top corners follow the window's.
	local sheen = sliced(frame, "BACKGROUND", "WindowTop.tga")
	if sheen then
		sheen:ClearAllPoints()
		sheen:SetPoint("TOPLEFT", header, "TOPLEFT", 0, 0)
		sheen:SetPoint("TOPRIGHT", header, "TOPRIGHT", 0, 0)
		sheen:SetPoint("BOTTOM", header, "CENTER")
	else
		sheen = frame:CreateTexture(nil, "BACKGROUND")
		sheen:SetTexture(UI.WHITE)
		sheen:SetPoint("TOPLEFT", header, "TOPLEFT", EMBOSS_INSET, -1)
		sheen:SetPoint("TOPRIGHT", header, "TOPRIGHT", -EMBOSS_INSET, -1)
		sheen:SetPoint("BOTTOM", header, "CENTER")
	end
	sheen:SetDrawLayer("BACKGROUND", -4)
	-- Matte has no shine: the header is the same moulded block as the
	-- rest, with only a trace of light at its top.
	-- Slate is flat: a breath of light, no more.
	UI.gradient(sheen, "text", UI.matte() and 0.02 or UI.slate() and 0.035 or 0.07, "VERTICAL", 0, 1)
	local top = frame:CreateTexture(nil, "BORDER", nil, 3)
	top:SetTexture(UI.WHITE)
	UI.pixel(top, "height")
	top:SetPoint("TOPLEFT", header, "TOPLEFT", EMBOSS_INSET, -1)
	top:SetPoint("TOPRIGHT", header, "TOPRIGHT", -EMBOSS_INSET, -1)
	-- Matte: the header's top light is the block's own bevel, so the line
	-- stays only as a trace.
	UI.tint(top, "text", UI.edgeAlpha() or 0.22)
	local lip = frame:CreateTexture(nil, "BORDER", nil, 3)
	lip:SetTexture(UI.WHITE)
	UI.pixel(lip, "height")
	lip:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 1)
	lip:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 1)
	UI.tint(lip, "text", 0.07)
	UI.shadowLine(frame, header)
	frame.stoaEmbossed = true
end

-- The footer tray along a frame's bottom, recessed under a dark line.
-- `size` as for UI.band (a region: the tray starts at its bottom).
function UI.tray(frame, size)
	local footer = sliced(frame, "BACKGROUND", "WindowBottom.tga")
	if not footer then return nil end
	footer:ClearAllPoints()
	footer:SetPoint("BOTTOMLEFT")
	footer:SetPoint("BOTTOMRIGHT")
	if type(size) == "number" then
		footer:SetHeight(size)
	else
		footer:SetPoint("TOP", size, "BOTTOM")
	end
	footer:SetDrawLayer("BACKGROUND", -6)
	footer:SetVertexColor(0, 0, 0, FOOTER_SHADE)
	local line = frame:CreateTexture(nil, "BORDER", nil, 2)
	line:SetTexture(UI.WHITE)
	line:SetVertexColor(0, 0, 0, 0.6)
	UI.pixel(line, "height")
	line:SetPoint("BOTTOMLEFT", footer, "TOPLEFT")
	line:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT")
	frame.stoaFooter = footer
	return footer
end

-- Dresses a frame as one of UI.SURFACES. `opts.outset` pushes the surface
-- past the frame's edges (a well round a bar), `opts.alpha` overrides the
-- fill. Returns the fill texture; the edge (if any) is frame.stoaPanelEdge.
-- Draws once per frame: calling it again returns the first fill.
function UI.surface(frame, kind, opts)
	if not frame or not frame.CreateTexture then return nil end
	if frame.stoaSurface then return frame.stoaSurface end
	opts = opts or {}
	local spec = UI.SURFACES[kind] or UI.SURFACES.card
	local outset = opts.outset or 0
	-- (`opts.round`: the cards' art, which Carbon rounds further.)
	local fillFile, edgeFile = "WindowFill.tga", "WindowEdge.tga"
	if opts.round then fillFile, edgeFile = "CardFill.tga", "CardEdge.tga" end
	local fill = sliced(frame, "BACKGROUND", fillFile, outset)
	if not fill then
		fill = frame:CreateTexture(nil, "BACKGROUND")
		fill:SetTexture(UI.WHITE)
		fill:SetPoint("TOPLEFT", -outset, outset)
		fill:SetPoint("BOTTOMRIGHT", outset, -outset)
	end
	fill:SetDrawLayer("BACKGROUND", spec.layer or -8)
	if spec.black then
		fill:SetVertexColor(0, 0, 0, opts.alpha or spec.black)
	else
		UI.tint(fill, spec.fill, opts.alpha or spec.alpha)
	end
	if spec.edge then
		local edge = UI.roundBorder(frame, edgeFile, 1, outset)
		for _, tex in ipairs(edge.edges) do
			UI.tint(tex, "hairline", UI.edgeAlpha())
			tex:Show()
		end
		frame.stoaPanelEdge = edge
		UI.mould(frame, outset)
	end
	if spec.stone and not opts.noStone then UI.stone(frame, frame.stoaHeader, frame.stoaFooter) end
	if spec.edge and UI.slate() then
		frame.stoaTopLight = UI.topLight(frame, "text", 0.07)
		if frame.stoaTopLight and frame.stoaHeader then frame.stoaTopLight.stoaUnder(frame.stoaHeader) end
	end
	frame.stoaSurface = fill
	frame.stoaSurfaceKind = kind
	UI.paintNew()
	return fill
end

-- A window's panel: the rounded panel, a lighter header band with a soft
-- shadow under it, a dark footer tray, and the stone in the body between.
-- `opts`: header and footer (pixels, or a region the band meets: the
-- header ends at its top, the footer starts at its bottom), family (a
-- UI.WINDOW_FAMILIES key), plainHeader (the band's room without the band).
-- Either band can be left out.
function UI.windowPanel(frame, alpha, opts)
	opts = opts or {}
	-- `bare`: a frame drawn over live content (the world map's border sits
	-- above the map) gets the edge and header band only, no fill or stone.
	local bg = UI.roundPanel(frame, opts.bare and 0 or alpha, "window")
	local header, footer
	if opts.header then header = UI.band(frame, opts.header, opts.family, opts.plainHeader) end
	if opts.footer and not opts.bare then footer = UI.tray(frame, opts.footer) end
	if not opts.bare then UI.stone(frame, header, footer) end
	UI.paintNew()
	return bg
end

-- Darker rounded ground behind a group of things inside a window (quest
-- rewards, bag slots): the "inset" surface.
function UI.well(frame, outset)
	if not frame or not frame.CreateTexture or frame.stoaWell then return end
	local tex = sliced(frame, "BACKGROUND", "WindowFill.tga", outset or 6)
	if not tex then return end
	tex:SetDrawLayer("BACKGROUND", -5)
	tex:SetVertexColor(0, 0, 0, UI.SURFACES.inset.black)
	frame.stoaWell = tex
	return tex
end

-- Badges -------------------------------------------------------------------
-- One small word on a dark pill, for every short state Stoa writes on top of
-- something else: RESTING, DEAD, a quest reward's VALUE, an upgrade mark.
-- The word picks its colour from Stoa.states unless a token is given.
UI.BADGE = { height = 15, pad = 6, alpha = 0.72 }

function UI.badge(parent, word, token)
	local badge = CreateFrame("Frame", nil, parent)
	badge:SetHeight(UI.BADGE.height)
	local fill = sliced(badge, "BACKGROUND", "PlateFill.tga", 0, 5)
	if not fill then
		fill = badge:CreateTexture(nil, "BACKGROUND")
		fill:SetTexture(UI.WHITE)
		fill:SetAllPoints()
	end
	fill:SetVertexColor(0, 0, 0, UI.BADGE.alpha)
	badge.fill = fill
	-- Slate: a chip, the word's own colour washed faintly over the pill.
	local wash = UI.slate() and sliced(badge, "BACKGROUND", "PlateFill.tga", 0, 5)
	if wash then
		wash:SetDrawLayer("BACKGROUND", 1)
		badge.wash = wash
		-- And a fine edge in the same colour, as the mock-up's chips have.
		badge.edge = UI.pillEdge(badge, 0)
	end
	local text = badge:CreateFontString(nil, "OVERLAY")
	Stoa:SetFont(text, "sans", Stoa.typeSize.caption)
	text:SetPoint("CENTER", 0, 0)
	badge.text = text
	function badge:Set(newWord, newToken)
		self.word, self.token = newWord, newToken
		if not newWord or newWord == "" then
			self:Hide()
			return
		end
		text:SetText(newWord:upper())
		local r, g, b = Stoa:Color(newToken or Stoa:StateToken(newWord))
		text:SetTextColor(r, g, b)
		if self.wash then self.wash:SetVertexColor(r, g, b, 0.16) end
		if self.edge then self.edge:Set(r, g, b, 0.38) end
		local width = text:GetStringWidth()
		if Stoa:IsSecret(width) or not width or width <= 0 then width = #newWord * 7 end
		self:SetWidth(math.floor(width + UI.BADGE.pad * 2 + 0.5))
		self:Show()
	end
	Stoa:On("STOA_THEME_CHANGED", function()
		if badge.word then badge:Set(badge.word, badge.token) end
	end)
	badge:Set(word, token)
	return badge
end

-- Matte's compact cards: the target slab and the tank watch and pet
-- blocks that match it, unless the full plaques were chosen (Halo's
-- targetFull). Read at build time; the choice reloads.
function UI.slabCards()
	local halo = Stoa.modules and Stoa.modules.Halo
	-- Slate: the tank watch and pet block go compact with the target
	-- (Settings: Target, Compact), so the three match.
	if UI.slate() then return (halo and halo.db and halo.db.targetCompact) and true or false end
	if not UI.matte() then return false end
	return not (halo and halo.db and halo.db.targetFull)
end

-- The Grain setting, on every matte window.
function UI.paintGrain()
	for _, tex in ipairs(stones) do
		if tex.stoaGrain then tex:SetVertexColor(1, 1, 1, tex.stoaOff and 0 or UI.grainAlpha()) end
	end
end

-- Hides or brings back one window's stone (the talents go without). A
-- texture's alpha is its colour's alpha, so the grain goes back to its
-- own strength, not to 1.
function UI.stoneOn(frame, on)
	local tex = frame and frame.stoaStone
	if not tex then return end
	tex:SetAlpha(on and (tex.stoaGrain and UI.grainAlpha() or 1) or 0)
	for _, part in ipairs(tex.shades or {}) do part:SetAlpha(on and 1 or 0) end
	tex.stoaOff = not on
end

function UI.showStone(on)
	Stoa.db.windowStone = on and true or false
	for _, tex in ipairs(stones) do
		tex:SetShown(on and true or false)
		for _, part in ipairs(tex.shades or {}) do part:SetShown(on and true or false) end
	end
end

-- A Stoa button: a dark rounded panel with a word in the sans, warming to
-- the accent under the mouse. SetSelected marks the chosen one of a row.
--
-- A button whose click ends in a reload is made with reloads = true and
-- switched with SetReloads. The game refuses a reload asked for by addon
-- code often enough (the Welcome page's Finish, "Use STOA's") that those
-- buttons run /reload themselves, as a secure click: onClick settles things
-- first and leaves the page up, and the same click then reloads.
function UI.button(parent, label, width, onClick, reloads)
	local button = CreateFrame("Button", nil, parent, reloads and "SecureActionButtonTemplate" or nil)
	button:SetSize(width or 110, 26)
	UI.roundPanel(button, 0.95)
	-- Slate: a plate over the face. Raised grey under the mouse or when
	-- chosen, the full accent on a window's main button.
	local slate = UI.slate()
	local wash = slate and sliced(button, "BACKGROUND", "CardFill.tga")
	if wash then
		wash:SetDrawLayer("BACKGROUND", 2)
		wash:Hide()
	end
	local glow = UI.roundBorder(button, "CardEdge.tga", 1)
	local text = button:CreateFontString(nil, "OVERLAY")
	Stoa:SetFont(text, "sans", Stoa.typeSize.body)
	text:SetPoint("CENTER")
	text:SetText(label)
	button.text = text
	-- Slate's chosen mark: one small round dot in the accent, the only
	-- accent a chosen button carries there.
	local mark
	local function showMark(on)
		if not on or button.dot then
			if mark then mark:Hide() end
			return
		end
		local wide, tall = button:GetWidth() or 0, button:GetHeight() or 0
		local left = text:GetJustifyH() == "LEFT"
		if not left and (wide - (tonumber(text:GetStringWidth()) or wide)) / 2 < 18 then
			if mark then mark:Hide() end
			return
		end
		if not mark then
			mark = UI.circle(button, "ARTWORK", 2, 6)
			mark:SetColorTexture(1, 1, 1, 1)
		end
		mark:ClearAllPoints()
		if tall > 30 then mark:SetPoint("TOPRIGHT", -14, -14) else mark:SetPoint("RIGHT", -10, 0) end
		mark:SetVertexColor(Stoa:Color("accent"))
		mark:Show()
	end
	-- Slate's looks: an outlined plain button, raised grey when hovered or
	-- chosen (words stay in the text colour), and the main button filled
	-- with the accent under dark words ("risk": the warning colour).
	local function slateColour()
		local enabled = button:IsEnabled()
		local over = enabled and button:IsMouseOver()
		local tr, tg, tb = Stoa:Color("text")
		if button.washIn and not over then button.washIn:Stop() end
		if button.main and enabled then
			local r, g, b = Stoa:Color(button.main == "risk" and "hostile" or "accent")
			local k = over and 0.12 or 0
			wash:SetVertexColor(r + (1 - r) * k, g + (1 - g) * k, b + (1 - b) * k, 1)
			wash:Show()
			glow:Clear()
			if button.main == "risk" then
				text:SetTextColor(1, 1, 1)
			else
				local pr, pg, pb = Stoa:Color("panel")
				text:SetTextColor(pr, pg, pb)
			end
			showMark(false)
			return
		end
		text:SetTextColor(Stoa:Color(enabled and "text" or "muted"))
		local lit = enabled and (button.selected or over)
		if wash then
			wash:SetVertexColor(tr, tg, tb, button.selected and 0.1 or 0.06)
			wash:SetShown(lit and true or false)
			-- The plate warms in under the mouse; not on a reload button,
			-- which is a secure one.
			if over and not button.wasOver and not button.selected and not reloads and button:IsVisible() then
				wash.stoaRestAlpha = 0.06
				button.washIn = button.washIn or UI.fadeIn(wash, UI.MOTION.quick)
				button.washIn:Play()
			end
		end
		button.wasOver = over
		glow:Set(tr, tg, tb, not enabled and 0.06 or lit and 0.2 or 0.12)
		showMark(enabled and button.selected)
	end
	-- Leather and Matte (tooled): a quiet outlined button in the text
	-- colour. Under the mouse it stands up as a raised plate and its edge
	-- warms to the accent; chosen, it stays raised with the accent diamond;
	-- the main button is filled with the accent, lit from above, under dark
	-- words. Pressed sinks the word a pixel; disabled is muted with no edge.
	local plate = not slate and UI.raisePlate(button, "CardFill.tga")
	local brass = not slate and sliced(button, "BACKGROUND", "CardFill.tga")
	if plate then plate:Hide() end
	if brass then
		brass:SetDrawLayer("BACKGROUND", 2)
		brass:Hide()
	end
	local diamond
	local function showDiamond(on)
		if not on or button.dot then
			if diamond then diamond:Hide() end
			return
		end
		local wide, tall = button:GetWidth() or 0, button:GetHeight() or 0
		if text:GetJustifyH() ~= "LEFT" and (wide - (tonumber(text:GetStringWidth()) or wide)) / 2 < 18 then
			if diamond then diamond:Hide() end
			return
		end
		diamond = diamond or UI.chosenMark(button, 8)
		diamond:ClearAllPoints()
		if tall > 30 then diamond:SetPoint("TOPRIGHT", -12, -12) else diamond:SetPoint("RIGHT", -9, 0) end
		diamond:SetVertexColor(Stoa:Color("accent"))
		diamond:Show()
	end
	local function colour()
		if slate then return slateColour() end
		local enabled = button:IsEnabled()
		local over = enabled and button:IsMouseOver()
		if brass then brass:SetShown(enabled and button.main and true or false) end
		if not enabled then
			text:SetTextColor(Stoa:Color("muted"))
			glow:Clear()
			if plate then plate:Hide() end
			showDiamond(false)
			button.lit = nil
			return
		end
		if button.main then
			local r, g, b = Stoa:Color(button.main == "risk" and "hostile" or "accent")
			if brass then
				local k = over and 0.1 or 0
				UI.setGradient(brass, { "VERTICAL", over and 0.86 or 0.74, 1 }, r + (1 - r) * k, g + (1 - g) * k, b + (1 - b) * k, 1)
			end
			if plate then plate:Hide() end
			glow:Set(0, 0, 0, 0.55)
			if button.main == "risk" then
				text:SetTextColor(1, 1, 1)
			else
				text:SetTextColor(0.08, 0.06, 0.03)
			end
			showDiamond(false)
			button.lit = nil
			return
		end
		text:SetTextColor(Stoa:Color("text"))
		local lit = button.selected or over
		if plate then plate:SetShown(lit and true or false) end
		showDiamond(button.selected)
		if over then
			local r, g, b = Stoa:Color("accent")
			glow:Set(r, g, b, 0.5)
			-- The edge warms in rather than snapping on.
			-- Only a hover on a button in view: a fade started on a hidden
			-- one never ran, and left the edge clear until the next hover.
			if not button.lit and glow.edges and button:IsVisible() then
				button.glowIn = button.glowIn or {}
				for i, tex in ipairs(glow.edges) do
					tex.stoaRestAlpha = 1
					button.glowIn[i] = button.glowIn[i] or UI.fadeIn(tex, UI.MOTION.quick)
					button.glowIn[i]:Play()
				end
			end
		else
			for i, group in ipairs(button.glowIn or {}) do
				group:Stop()
				glow.edges[i]:SetAlpha(1)
			end
			local r, g, b = Stoa:Color("text")
			glow:Set(r, g, b, button.selected and 0.22 or 0.12)
		end
		button.lit = over
	end
	-- The one button a window is there for (Next, Save, Reload), filled
	-- with the accent in every style. "risk" is for a step that can't be
	-- taken back.
	function button:SetMain(kind)
		self.main = kind == nil and "main" or kind or nil
		colour()
	end
	function button:SetSelected(selected)
		self.selected = selected and true or false
		colour()
	end
	button:SetScript("OnEnter", colour)
	button:SetScript("OnLeave", colour)
	-- Coming into view, any fade cut short by the hide is put to rest.
	button:HookScript("OnShow", function()
		for _, group in ipairs(button.glowIn or {}) do group:Stop() end
		if button.washIn then button.washIn:Stop() end
		colour()
	end)
	button:SetScript("OnMouseDown", function(self)
		if self:IsEnabled() then text:SetPoint("CENTER", 1, -1) end
	end)
	button:SetScript("OnMouseUp", function() text:SetPoint("CENTER", 0, 0) end)
	button:SetScript("OnEnable", colour)
	button:SetScript("OnDisable", colour)
	if reloads then
		-- Both halves of the click are heard, since which one the game acts
		-- on depends on the player's key-down setting. onClick runs once, on
		-- the first half when the click will reload, else on the release.
		button:RegisterForClicks("AnyUp", "AnyDown")
		button:SetAttribute("macrotext", "/reload")
		local settled
		button:SetScript("PreClick", function(self, mouse, down)
			if self.reloads then
				if settled then return end
				settled = true
			elseif down then
				return
			end
			if onClick then onClick(self, mouse) end
		end)
		button:SetScript("PostClick", function(self, _, down)
			if down or not settled then return end
			settled = nil
			-- Still here a moment after the release: the click didn't
			-- reload, so ask the old way, which says what to type if refused.
			C_Timer.After(0.5, function()
				parent:Hide()
				Stoa:Reload()
			end)
		end)
		function button:SetReloads(on)
			if InCombatLockdown() then return end
			self.reloads = on and true or false
			self:SetAttribute("type", on and "macro" or nil)
		end
	elseif onClick then
		button:SetScript("OnClick", onClick)
	end
	Stoa:On("STOA_THEME_CHANGED", colour)
	colour()
	return button
end

-- Window pieces ------------------------------------------------------------
-- Small shared parts of STOA's own windows: word tabs, section bands,
-- toolbar plates and empty states.

-- A tab drawn as a word over a fine accent line when chosen, with an
-- optional count beside it.
function UI.wordTab(parent, label, onClick)
	local tab = CreateFrame("Button", nil, parent)
	tab:SetHeight(24)
	local text = UI.text(tab, "sans", Stoa.typeSize.label, "muted", "LEFT")
	text:SetPoint("LEFT")
	text:SetText(label)
	local count = UI.text(tab, "sans", Stoa.typeSize.caption, "muted", "LEFT")
	count:SetPoint("LEFT", text, "RIGHT", 6, 0)
	count:SetAlpha(0.7)
	local mark = UI.line(tab, "accent")
	mark:SetPoint("BOTTOMLEFT", 0, 0)
	mark:SetPoint("BOTTOMRIGHT", 0, 0)
	tab.text, tab.mark = text, mark
	local grow = UI.growIn(mark)
	-- Leather and Matte: a small diamond hangs from the line's middle.
	local gem = UI.tooled() and UI.chosenMark(tab, 6)
	if gem then gem:SetPoint("CENTER", mark, "CENTER", 0, -1) end
	local function fit()
		local wide = (tonumber(text:GetStringWidth()) or 60) + 2
		local words = count:GetText()
		if words and words ~= "" then wide = wide + 6 + (tonumber(count:GetStringWidth()) or 8) end
		tab:SetWidth(math.max(40, wide))
	end
	function tab:SetSelected(on)
		if on and not self.on then grow:Play() end
		self.on = on
		mark:SetShown(on and true or false)
		if gem then gem:SetShown(on and true or false) end
		text:SetTextColor(Stoa:Color(on and "text" or "muted"))
	end
	function tab:SetCount(n)
		count:SetText(n and tostring(n) or "")
		fit()
	end
	tab:SetScript("OnClick", onClick)
	tab:SetScript("OnEnter", function() text:SetTextColor(Stoa:Color("text")) end)
	tab:SetScript("OnLeave", function() tab:SetSelected(tab.on) end)
	fit()
	tab:SetSelected(false)
	return tab
end

-- A list's section heading as a band: its name in small capitals, a fine
-- rule, and how many it holds at the right.
UI.BAND_HEIGHT = 22
function UI.sectionBand(parent)
	local band = CreateFrame("Frame", nil, parent)
	band:SetHeight(UI.BAND_HEIGHT)
	if UI.slate() then
		local fill = band:CreateTexture(nil, "BACKGROUND")
		fill:SetAllPoints()
		UI.paint(fill, "text", 0.03)
	end
	local label = UI.text(band, "sans", Stoa.typeSize.caption, "muted", "LEFT")
	label:SetPoint("LEFT", 8, 0)
	local count = UI.text(band, "sans", Stoa.typeSize.caption, "muted", "RIGHT")
	count:SetPoint("RIGHT", -8, 0)
	count:SetAlpha(0.7)
	-- Leather and Matte: the rule is a crease tooled into the material.
	local rule = UI.tooled() and UI.crease(band) or UI.line(band, "hairline")
	rule:SetPoint("LEFT", label, "RIGHT", 10, 0)
	rule:SetPoint("RIGHT", count, "LEFT", -10, 0)
	band.label, band.count = label, count
	function band:Set(name, n)
		label:SetText(name and name:upper() or "")
		count:SetText(n and tostring(n) or "")
	end
	return band
end

-- Slate: one quiet plate behind a window's filters, search and action.
function UI.toolbarPlate(frame, outset)
	if frame.stoaToolbar then return end
	-- Leather and Matte: the tools sit in one ground pressed into the
	-- material.
	if UI.tooled() then
		frame.stoaToolbar = UI.pressIn(frame, "CardFill.tga", outset)
		return frame.stoaToolbar
	end
	local fill = sliced(frame, "BACKGROUND", "CardFill.tga", outset or 0)
	if not fill then return end
	fill:SetDrawLayer("BACKGROUND", -6)
	fill:SetVertexColor(0, 0, 0, 0.22)
	local edge = UI.roundBorder(frame, "CardEdge.tga", 1, outset or 0)
	local r, g, b = Stoa:Color("text")
	edge:Set(r, g, b, 0.07)
	frame.stoaToolbar = fill
	return fill
end

-- A dotted line: one row (or column) of the hatch art's stripes, repeated
-- along the line's length.
local DOT_PITCH = 16
local function dotted(parent, upright)
	local tex = parent:CreateTexture(nil, "BORDER")
	tex:SetTexture(UI.MEDIA .. "Textures\\Hatch", "REPEAT", "REPEAT")
	UI.pixel(tex, upright and "width" or "height")
	function tex:Fit(length)
		local runs = math.max(1, (tonumber(length) or 0) / DOT_PITCH)
		if upright then
			self:SetTexCoord(1 / 16, 2 / 16, 0, runs)
		else
			self:SetTexCoord(0, runs, 0, 1 / 16)
		end
	end
	return tex
end

-- An empty list: one line and one hint. Slate draws them inside a dotted
-- outline under a small box glyph; the other styles keep the quiet italic
-- line.
function UI.emptyState(parent)
	local box = CreateFrame("Frame", nil, parent)
	local slate = UI.slate()
	box:SetHeight(104)
	local line = UI.text(box, "sans", Stoa.typeSize.label, "text", "CENTER")
	local hint = UI.text(box, "sans", Stoa.typeSize.caption, "muted", "CENTER")
	hint:SetPoint("TOP", line, "BOTTOM", 0, -5)
	if not slate then
		-- Leather and Matte: a well pressed into the material under a
		-- hollow accent diamond.
		UI.pressIn(box, "CardFill.tga")
		local gem = UI.glyph(box, "DiamondOpen", 12, "accent")
		UI.tint(gem, "accent", 0.8)
		gem:SetPoint("TOP", 0, -22)
		line:SetPoint("TOP", gem, "BOTTOM", 0, -12)
	elseif slate then
		local glyph = UI.glyph(box, "Box", 18, "muted")
		glyph:SetPoint("TOP", 0, -20)
		glyph:SetAlpha(0.7)
		line:SetPoint("TOP", glyph, "BOTTOM", 0, -10)
		local sides = { dotted(box), dotted(box), dotted(box, true), dotted(box, true) }
		sides[1]:SetPoint("TOPLEFT")
		sides[1]:SetPoint("TOPRIGHT")
		sides[2]:SetPoint("BOTTOMLEFT")
		sides[2]:SetPoint("BOTTOMRIGHT")
		sides[3]:SetPoint("TOPLEFT")
		sides[3]:SetPoint("BOTTOMLEFT")
		sides[4]:SetPoint("TOPRIGHT")
		sides[4]:SetPoint("BOTTOMRIGHT")
		for _, side in ipairs(sides) do UI.paint(side, "text", 0.22) end
		local function fit()
			local wide, tall = box:GetSize()
			if Stoa:IsSecret(wide) or Stoa:IsSecret(tall) then return end
			sides[1]:Fit(wide)
			sides[2]:Fit(wide)
			sides[3]:Fit(tall)
			sides[4]:Fit(tall)
		end
		box:SetScript("OnSizeChanged", fit)
		box:HookScript("OnShow", fit)
	end
	function box:Set(words, more)
		line:SetText(words or "")
		hint:SetText(more or "")
		self:SetShown(words ~= nil and words ~= "")
	end
	box:Hide()
	return box
end

-- A secure button that uses an item: the rounded slot of the bags, a count
-- and a cooldown sweep. Attributes may only change out of combat, so callers
-- set the item with button:SetItem(link) from Stoa:AfterCombat.
function UI.itemButton(parent, name, size)
	local button = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
	button:SetSize(size, size)
	-- Both: the game acts on the press or the release depending on the
	-- "cast on key down" setting, and ignores the other, so the item is
	-- used once either way. Up alone did nothing with that setting on.
	button:RegisterForClicks("AnyUp", "AnyDown")
	button:SetAttribute("type", "item")
	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetAllPoints()
	button.icon = icon
	if Stoa.ItemSkin and Stoa.ItemSkin.skinSlot then Stoa.ItemSkin.skinSlot(button) end
	local count = button:CreateFontString(nil, "OVERLAY", nil, 7)
	Stoa:SetFont(count, "sans", Stoa.typeSize.caption, "OUTLINE")
	count:SetPoint("BOTTOMRIGHT", -3, 3)
	button.count = count
	local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
	cooldown:SetAllPoints()
	button.cooldown = cooldown

	function button:SetItem(link)
		if InCombatLockdown() then return end
		self.link = link
		local id = link and Stoa.Items.id(link)
		self:SetAttribute("item", id and ("item:" .. id) or nil)
		local texture = id and (C_Item and C_Item.GetItemIconByID or GetItemIcon)
		icon:SetTexture(texture and texture(id) or nil)
		self:Refresh()
	end
	-- Count and cooldown; safe in combat, as neither touches attributes.
	function button:Refresh()
		local id = self.link and Stoa.Items.id(self.link)
		local getCount = C_Item and C_Item.GetItemCount or GetItemCount
		local n = id and getCount and Stoa:PlainNumber(getCount(id, false, true))
		count:SetText(n and n > 1 and n or "")
		local getCooldown = C_Container and C_Container.GetItemCooldown or GetItemCooldown
		if id and getCooldown then
			local start, duration = getCooldown(id)
			if start and duration then pcall(cooldown.SetCooldown, cooldown, start, duration) end
		end
	end
	button:SetScript("OnEnter", function(self)
		if self.link and GameTooltip and GameTooltip.SetHyperlink then
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			pcall(GameTooltip.SetHyperlink, GameTooltip, self.link)
			GameTooltip:Show()
		end
	end)
	button:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	return button
end

-- A raid target mark (skull, cross, star and the rest): the game's own
-- icon for whichever mark the unit wears, hidden when it wears none.
-- mark:Update(unit) returns whether it shows.
local RAID_MARKS = "Interface\\TargetingFrame\\UI-RaidTargetingIcons"
function UI.raidMark(parent, size)
	local mark = parent:CreateTexture(nil, "OVERLAY", nil, 7)
	mark:SetTexture(RAID_MARKS)
	mark:SetSize(size, size)
	mark:Hide()
	function mark:Update(unit)
		local index = unit and UnitExists(unit) and GetRaidTargetIndex and GetRaidTargetIndex(unit)
		-- Forever hides the mark's number from addons, so it can't be read
		-- or compared; it is handed to the icon as it comes. Its type still
		-- shows: a number is a mark, anything else is none.
		if type(index) == "number" and self.SetSpriteSheetCell
			and pcall(self.SetSpriteSheetCell, self, index, 4, 4) then
			self:Show()
			return true
		end
		self:Hide()
		return false
	end
	return mark
end

-- Matte: takes the hard corners off a square health bar. The corners are
-- covered in the card's own colour (MatteBarCorners.tga, a 2 pixel
-- corner), which costs one texture and no mask.
function UI.softCorners(bar)
	local corners = sliced(bar, "OVERLAY", "MatteBarCorners.tga", 0, 3)
	if not corners then return end
	corners:SetDrawLayer("OVERLAY", 7)
	UI.tint(corners, "panel", 1)
	bar.corners = corners
	return corners
end

function UI.unitCard(card, styleName)
	-- The rulebook's card surface: panel fill and one hairline edge, as on
	-- tooltips and plaques. A stronger border shows states (a dispel, low
	-- health or your target); dispels also get a soft halo outside.
	-- Matte: the card plate instead (Tools/art/matte_key.py): a
	-- 4 pixel corner, light caught on the top edge, shade along the foot
	-- and a dark line under it, with a crisp state outline to match.
	local plate = UI.matte() and sliced(card, "BACKGROUND", "MatteCardFill.tga", 0, MATTE_SLICE)
	if plate then
		plate:SetDrawLayer("BACKGROUND", -8)
		UI.tint(plate, "panel", 0.97)
		local lines = sliced(card, "BACKGROUND", "MatteCard.tga", 0, MATTE_SLICE)
		lines:SetDrawLayer("BACKGROUND", -7)
		card.stoaSurface, card.stoaSurfaceKind, card.stoaKeyLines = plate, "card", lines
		local ring = sliced(card, "OVERLAY", "MatteCardState.tga", 0, MATTE_SLICE)
		ring:Hide()
		card.state = {
			edges = { ring },
			Set = function(_, r, g, b, a)
				ring:SetVertexColor(r, g, b, a or 1)
				ring:Show()
			end,
			Clear = function() ring:Hide() end,
		}
		UI.paintNew()
	else
		-- (Carbon keeps the corner its state outline is cut for.)
		local fill = UI.surface(card, "card", { alpha = 0.96 })
		UI.carbonSurface(card, fill, true)
		card.state = UI.roundBorder(card, "CardState.tga", 2)
	end
	card.glow = UI.roundBorder(card, "CardGlow.tga", 3, 3)
	-- Kept for older callers: a dispel border is the state border.
	card.dispel = card.state

	-- Not painted: the name takes its class colour on every update.
	local name = card:CreateFontString(nil, "OVERLAY")
	name:SetJustifyH("LEFT")
	name:SetWordWrap(false)
	card.name = name

	local percent = UI.text(card, "serif", Stoa.typeSize.label, "text", "RIGHT")
	card.percent = percent

	local hp = UI.bar(card, 10, 10, "health")
	card.hp = hp
	-- Slate rounds the bar's ends too (the card's colour over its corners).
	if plate or UI.slate() then UI.softCorners(hp) end
	UI.halvedStripes(hp)

	-- Shields sit on the empty end of the health bar, starting where health
	-- stops. The bar clips them so a big shield never spills past the card.
	local absorb = UI.bar(hp, 10, 10, "shield")
	absorb.track:Hide()
	absorb:SetPoint("TOPLEFT", hp:GetStatusBarTexture(), "TOPRIGHT")
	absorb:SetPoint("BOTTOMLEFT", hp:GetStatusBarTexture(), "BOTTOMRIGHT")
	absorb:SetValue(0)
	if hp.SetClipsChildren then hp:SetClipsChildren(true) end
	card.absorb = absorb

	-- Slate: a thin mana line under health and a small role chip after the
	-- name (Tank, Healer). Whoever owns the card fills and shows them.
	if UI.slate() then
		local mp = UI.bar(card, 10, 3, "mana")
		mp:Hide()
		card.mp = mp
		local role = UI.badge(card, nil, "muted")
		role:Hide()
		card.role = role
	end

	card.pips = {}
	for i = 1, MAX_PIPS do card.pips[i] = makePip(card) end

	-- A raid target mark rides the top right corner, over the bar.
	local corner = CreateFrame("Frame", nil, card)
	corner:SetSize(1, 1)
	corner:SetPoint("CENTER", card, "TOPRIGHT", -3, -3)
	corner:SetFrameLevel(card:GetFrameLevel() + 6)
	card.mark = UI.raidMark(corner, 14)
	card.mark:SetPoint("CENTER")

	UI.styleCard(card, styleName)
	UI.paintNew()
end

-- A plaque: the target, tank watch and pet cards. A solid card in the
-- panel colour, like the windows and tooltips: one fine edge, a soft
-- shadow under it, the portrait inside on the side that faces the Halo,
-- and a thin strip along the top in the unit's reaction colour (hostile
-- targets). Elite edges turn gold and rare silver. A solid card read
-- better than the earlier see-through leather plaque with a double edge.
local SILVER = Stoa.silver
local PORTRAIT = 46
local PORTRAIT_INSET = 10
local BARE_PORTRAIT = 34
UI.PLAQUE_BARE_INSET = PORTRAIT_INSET + PORTRAIT - BARE_PORTRAIT
-- Room the portrait takes from the side it sits on: callers keep their
-- words clear of it.
UI.PLAQUE_COIN_SPACE = PORTRAIT_INSET + PORTRAIT + 10
local FILL_ALPHA = 0.97

-- The target's medallion (opts.medallion): a round portrait in a gold ring,
-- larger than the card's square coin, breaking the card's edge, with the
-- level on a small badge at its foot.
local MEDALLION = 62
-- How far the medallion's centre sits inside the card's edge, and how much
-- of the card's width it takes (callers keep their words clear of it).
local MEDALLION_IN = 8
UI.PLAQUE_MEDALLION_SPACE = MEDALLION / 2 + MEDALLION_IN + 14
-- How far the ring reaches past the card's edge.
UI.PLAQUE_MEDALLION_OUT = MEDALLION / 2 - MEDALLION_IN + 5
local BADGE = 22

local function medallion(frame, coinSide, plaque)
	local coin = CreateFrame("Frame", nil, frame)
	coin:SetSize(MEDALLION, MEDALLION)
	coin:SetFrameLevel(frame:GetFrameLevel() + 3)
	local function place(scale)
		coin:SetScale(scale)
		coin:ClearAllPoints()
		local x = (coinSide == "LEFT" and MEDALLION_IN or -MEDALLION_IN) / scale
		coin:SetPoint("CENTER", frame, coinSide, x, 4 / scale)
	end
	place(1)
	-- Outward: a faint gold hairline, a panel gap, the gold ring, then the
	-- dark well the portrait sits in.
	local outer = UI.circle(coin, "BACKGROUND", 0, MEDALLION + 10)
	outer:SetPoint("CENTER")
	UI.paint(outer, "accent", 0.35)
	local mat = UI.circle(coin, "BACKGROUND", 1, MEDALLION + 8)
	mat:SetPoint("CENTER")
	UI.paint(mat, "panel")
	local ring = UI.circle(coin, "BORDER", 0, MEDALLION)
	ring:SetPoint("CENTER")
	ring:SetColorTexture(1, 1, 1)
	local well = UI.circle(coin, "BORDER", 1, MEDALLION - 6)
	well:SetPoint("CENTER")
	well:SetColorTexture(0, 0, 0, 1)
	local portrait = UI.circle(coin, "ARTWORK", 0, MEDALLION - 6)
	portrait:SetPoint("CENTER")

	local badge = CreateFrame("Frame", nil, coin)
	badge:SetSize(BADGE, BADGE)
	badge:SetPoint("CENTER", coin, "BOTTOM", 0, 3)
	badge:SetFrameLevel(coin:GetFrameLevel() + 2)
	local badgeRing = UI.circle(badge, "BORDER", 0, BADGE)
	badgeRing:SetPoint("CENTER")
	badgeRing:SetColorTexture(1, 1, 1)
	local badgeFill = UI.circle(badge, "BORDER", 1, BADGE - 4)
	badgeFill:SetPoint("CENTER")
	UI.paint(badgeFill, "panel")
	local level = UI.text(badge, "sans", Stoa.typeSize.micro, "accent", "CENTER")
	level:SetPoint("CENTER", 0, 0)
	badge:Hide()
	plaque.badge, plaque.badgeRing, plaque.level = badge, badgeRing, level
	plaque.placeCoin = place
	-- The rings the docked join draws itself.
	plaque.medallionParts = { outer, mat, ring }

	-- The level, or nil to hide the badge.
	function plaque:SetLevel(text)
		level:SetText(text or "")
		badge:SetShown(text ~= nil)
	end
	return coin, ring, portrait
end

-- Docked (the target out of combat): the plaque stands on the console's
-- rim, as tall as its medallion, with no portrait: the left end is cut
-- round the medallion with a gold line following its ring, and at the
-- right end the gold top edge runs on round a corner as tall as half the
-- plaque and flows straight out of the curve into a long sweep down to the
-- rim like the medallion's flourish (Tools/art/plaque_join.py).
-- Between them, a plain fill with the gold line along its top. Built the
-- first time it docks. Sizes in UI units, matching the art.
local JOIN_R, JOIN_H = 34, 68
-- The join art: 131x70 (the sweep reaching 56 past the corner), its left
-- edge 4 before the corner starts, the corner's centre 38 in and 34 up.
local JOIN_W, JOIN_ART_H, JOIN_LEAD, JOIN_CX = 131, 70, 4, 38
-- Its shadow: the same shape 4 to the right, softened, 8 wider.
local SHADOW_W = JOIN_W + 8
-- The socket art: 56x70, its left edge 24 right of the medallion's centre.
local SOCKET_W, SOCKET_ART_H = 56, 70
UI.PLAQUE_JOIN_H = JOIN_H
-- Matte: the docked plaque is as tall as the tab beside the console's
-- dial, which it comes out of (Tools/art/matte_dock.py DOCK_TOP, DOCK_ART_H).
local MATTE_DOCK_H, MATTE_DOCK_ART_H = 57, 59
function UI.plaqueDockHeight()
	return UI.matte() and MATTE_DOCK_H or JOIN_H
end
UI.PLAQUE_SOCKET_X = 24
-- From where the curve starts to the plaque's right end.
UI.PLAQUE_JOIN_SPAN = JOIN_CX - JOIN_LEAD + JOIN_R
-- From where the curve starts to where its corner begins to round.
UI.PLAQUE_JOIN_FLAT = JOIN_CX - JOIN_LEAD
-- Matte: the same pieces as square hardware (Tools/art/matte_dock.py): a
-- block standing on the rim, a faint lit bevel inside its top edge in place
-- of the gold line, and no shadow.
local DOCK_BEVEL_A = 0.05
-- Matte: how long the docked block takes to come out of the dial, and how
-- much of its body is out when it starts.
UI.DOCK_OUT = 0.26
local DOCK_OUT_FROM = 0.1
local function dockArt(name)
	return UI.MEDIA .. "Textures\\" .. name .. (UI.matte() and "Matte" or "")
end
-- `mirror` builds it the other way round: the socket at the right end, by
-- a medallion on the frame's right, and the sweep at the left end.
local function buildDock(frame, plaque, mirror)
	local dock = {}
	local body = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	body:SetColorTexture(1, 1, 1)
	local top = frame:CreateTexture(nil, "BORDER", nil, 1)
	top:SetColorTexture(1, 1, 1)
	top:SetHeight(UI.matte() and 3 or 2)
	local join = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	join:SetTexture(dockArt("PlaqueJoin"))
	local artH = UI.matte() and MATTE_DOCK_ART_H or JOIN_ART_H
	join:SetSize(JOIN_W, artH)
	local lines = frame:CreateTexture(nil, "BORDER", nil, 1)
	lines:SetTexture(dockArt("PlaqueJoin") .. "Lines")
	lines:SetAllPoints(join)
	local socket = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	socket:SetTexture(dockArt("PlaqueSocket"))
	socket:SetSize(SOCKET_W, UI.matte() and MATTE_DOCK_ART_H or SOCKET_ART_H)
	socket:SetPoint(mirror and "BOTTOMRIGHT" or "BOTTOMLEFT")
	local socketLines = frame:CreateTexture(nil, "BORDER", nil, 1)
	socketLines:SetTexture(dockArt("PlaqueSocket") .. "Lines")
	socketLines:SetAllPoints(socket)
	if mirror then
		for _, art in ipairs({ join, lines, socket, socketLines }) do art:SetTexCoord(1, 0, 0, 1) end
	end
	plaque.mirror = mirror
	dock.body, dock.top, dock.join, dock.lines = body, top, join, lines
	dock.socket, dock.socketLines = socket, socketLines
	plaque.dock = dock
	if UI.matte() then
		-- One block from the tab to its far end: every piece is drawn
		-- where it lies, unsnapped, so the art's top edge and the plain
		-- body's never land a pixel apart.
		for _, part in pairs(dock) do UI.unsnap(part) end
		-- The block comes out of the dial: its body grows from its dial
		-- end while its far end rides out with it (plaque:PlayDock). The
		-- end by the dial stays put, so nothing crosses the dial.
		local function group(region)
			local g = region:CreateAnimationGroup()
			plaque.dockMotion = plaque.dockMotion or {}
			table.insert(plaque.dockMotion, g)
			return g
		end
		for _, region in ipairs({ body, top }) do
			local grow = group(region):CreateAnimation("Scale")
			grow:SetScaleFrom(DOCK_OUT_FROM, 1)
			grow:SetScaleTo(1, 1)
			grow:SetOrigin(mirror and "RIGHT" or "LEFT", 0, 0)
			grow:SetDuration(UI.DOCK_OUT)
			grow:SetSmoothing("OUT")
		end
		plaque.dockRides = {}
		for _, region in ipairs({ join, lines }) do
			local g = group(region)
			local from = g:CreateAnimation("Translation")
			from:SetDuration(0)
			from:SetOrder(1)
			local ride = g:CreateAnimation("Translation")
			ride:SetDuration(UI.DOCK_OUT)
			ride:SetOrder(2)
			ride:SetSmoothing("OUT")
			table.insert(plaque.dockRides, { from, ride })
		end
		return dock
	end
	-- Shown only while something sits behind the sweep (SetShadow).
	local shadow = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
	shadow:SetTexture(UI.MEDIA .. "Textures\\PlaqueJoinShadow")
	shadow:SetSize(SHADOW_W, JOIN_ART_H)
	shadow:SetPoint(mirror and "BOTTOMRIGHT" or "BOTTOMLEFT", join, mirror and "BOTTOMRIGHT" or "BOTTOMLEFT")
	if mirror then shadow:SetTexCoord(1, 0, 0, 1) end
	shadow:SetVertexColor(0, 0, 0, 1)
	shadow:Hide()
	plaque.shadow = shadow
	return dock
end

-- Lays a dock out: `curve` is where the join's curve starts, measured
-- from the socket's end (the left, or the right when mirrored).
local function layoutDock(frame, dock, curve, mirror)
	local s = mirror and -1 or 1
	local near, far = mirror and "RIGHT" or "LEFT", mirror and "LEFT" or "RIGHT"
	dock.body:ClearAllPoints()
	dock.body:SetPoint("BOTTOM" .. near, s * SOCKET_W, 0)
	dock.body:SetPoint("TOP" .. far, frame, "TOP" .. near, s * curve, 0)
	-- Centred on the top edge, as the art draws its line.
	local lift = UI.matte() and 0 or 1
	dock.top:ClearAllPoints()
	dock.top:SetPoint("TOP" .. near, s * SOCKET_W, lift)
	-- Up to where the join's own line starts.
	dock.top:SetPoint("TOP" .. far, frame, "TOP" .. near, s * (curve - (UI.matte() and JOIN_LEAD or 0)), lift)
	dock.join:ClearAllPoints()
	dock.join:SetPoint("BOTTOM" .. near, frame, "BOTTOM" .. near, s * (curve - JOIN_LEAD), 0)
end

-- Matte: plays a docked block coming out of the dial. Its far end starts
-- where the shorter body ends.
local function playDock(plaque)
	if not plaque.dockMotion then return end
	local back = (plaque.curve - SOCKET_W) * (1 - DOCK_OUT_FROM) * (plaque.mirror and -1 or 1)
	for _, pair in ipairs(plaque.dockRides) do
		pair[1]:SetOffset(-back, 0)
		pair[2]:SetOffset(back, 0)
	end
	for _, g in ipairs(plaque.dockMotion) do
		g:Stop()
		g:Play()
	end
	return true
end

-- A docked block on its own, for a medallion's other side (the pet, left
-- of yours): the docked plaque's body, join and socket, mirrored when
-- `mirror`, with no card behind it. plate:Layout(curve) places it (the
-- frame should be UI.plaqueDockHeight() tall and curve + PLAQUE_JOIN_SPAN
-- wide), plate:PlayDock() runs Matte's motion.
function UI.dockPlate(frame, mirror)
	local plate = {}
	local dock = buildDock(frame, plate, mirror)
	local function paint()
		local r, g, b = Stoa:Color("panel")
		for _, part in ipairs({ dock.body, dock.join, dock.socket }) do part:SetVertexColor(r, g, b, 1) end
		local dr, dg, db = UI.trimColor()
		local da = 1
		if UI.matte() then dr, dg, db, da = 1, 1, 1, DOCK_BEVEL_A end
		for _, part in ipairs({ dock.top, dock.lines, dock.socketLines }) do part:SetVertexColor(dr, dg, db, da) end
	end
	paint()
	Stoa:On("STOA_THEME_CHANGED", paint)
	function plate:Layout(curve)
		plate.curve = curve
		layoutDock(frame, dock, curve, mirror)
	end
	function plate:PlayDock()
		return plate.curve and playDock(plate)
	end
	return plate
end

-- A lower slab standing on the rim behind a docked plaque (the target of
-- target): a plain fill with a softer gold line along its top and the same
-- rounded sweep at its right end, smaller (PlaqueStep). Its left end tucks
-- under the plaque in front, so it needs no end of its own. Returns the
-- slab; slab:Layout(curve) sets where its curve starts, from the frame's
-- left (the frame should be STEP_H tall and curve + STEP_SPAN wide), and
-- slab:SetShown(on) shows or hides it.
local STEP_R = 22
local STEP_W, STEP_ART_H, STEP_LEAD, STEP_CX = 87, 46, 4, 26
UI.PLAQUE_STEP_H = 2 * STEP_R
UI.PLAQUE_STEP_SPAN = STEP_CX - STEP_LEAD + STEP_R
UI.PLAQUE_STEP_FLAT = STEP_CX - STEP_LEAD
local STEP_LINE_A = 0.6
function UI.plaqueStep(frame)
	local slab = {}
	local body = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	body:SetColorTexture(1, 1, 1)
	local top = frame:CreateTexture(nil, "BORDER", nil, 1)
	local matte = UI.matte()
	top:SetColorTexture(1, 1, 1)
	top:SetHeight(matte and 3 or 2)
	local step = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	step:SetTexture(dockArt("PlaqueStep"))
	step:SetSize(STEP_W, STEP_ART_H)
	local lines = frame:CreateTexture(nil, "BORDER", nil, 1)
	lines:SetTexture(dockArt("PlaqueStep") .. "Lines")
	lines:SetAllPoints(step)
	local parts = { body, top, step, lines }
	-- The plain line is drawn on whole pixels and the art's line is not, so
	-- where they met one looked thicker or a pixel off. Neither snaps now,
	-- so both lines are drawn the same way.
	for _, part in ipairs(parts) do
		if part.SetSnapToPixelGrid then part:SetSnapToPixelGrid(false) end
		if part.SetTexelSnappingBias then part:SetTexelSnappingBias(0) end
	end
	for _, part in ipairs({ body, step }) do
		part:SetVertexColor(Stoa:Color("panel"))
		UI.tint(part, "panel", 1)
	end
	for _, part in ipairs({ top, lines }) do
		if matte then
			part:SetVertexColor(1, 1, 1, DOCK_BEVEL_A)
		else
			local r, g, b = UI.trimColor()
			part:SetVertexColor(r, g, b, STEP_LINE_A)
			UI.tint(part, "accent", STEP_LINE_A)
		end
	end
	-- The plain line: centred on the top edge, or (matte) just inside it.
	local lift = matte and 0 or 1
	function slab:Layout(curve)
		body:ClearAllPoints()
		body:SetPoint("BOTTOMLEFT")
		body:SetPoint("TOPRIGHT", frame, "TOPLEFT", curve, 0)
		top:ClearAllPoints()
		top:SetPoint("TOPLEFT", 0, lift)
		-- Up to where the art's own line starts: the line is see-through,
		-- so an overlap would show as a brighter spot.
		top:SetPoint("TOPRIGHT", frame, "TOPLEFT", curve - STEP_LEAD, lift)
		-- The art hangs from the plain line, not from the frame's bottom:
		-- measured from two edges, the two lines rounded to different
		-- pixels and showed a small bump where they met.
		step:ClearAllPoints()
		step:SetPoint("TOPLEFT", top, "TOPRIGHT", 0, 2 - lift)
	end
	function slab:SetShown(on)
		for _, part in ipairs(parts) do part:SetShown(on) end
	end
	slab:SetShown(false)
	return slab
end

function UI.plaque(frame, coinSide, opts)
	local plaque = {}
	-- Matte: the card plate (4 pixel corner, fine light and shade
	-- lines) instead of the rounded card with its edge and bevel.
	local keyed = UI.matte()
	local fill = sliced(frame, "BACKGROUND", keyed and "MatteCardFill.tga" or "CardFill.tga", 0, keyed and MATTE_SLICE or nil)
	if not fill then
		fill = frame:CreateTexture(nil, "BACKGROUND")
		fill:SetAllPoints()
		fill:SetColorTexture(1, 1, 1)
	end
	UI.tint(fill, "panel", FILL_ALPHA)
	-- Docked, the body and its join are solid, so where they meet doesn't
	-- show as a seam.
	local function paintFill()
		local r, g, b = Stoa:Color("panel")
		fill:SetVertexColor(r, g, b, FILL_ALPHA)
		if plaque.dock then
			plaque.dock.body:SetVertexColor(r, g, b, 1)
			plaque.dock.join:SetVertexColor(r, g, b, 1)
			plaque.dock.socket:SetVertexColor(r, g, b, 1)
		end
	end
	paintFill()

	-- One fine edge.
	local edge
	if keyed and fill and fill.SetTextureSliceMargins then
		-- Kept as the frame's mould, so docking and the bare style hide it.
		frame.stoaMould = sliced(frame, "BORDER", "MatteCard.tga", 0, MATTE_SLICE)
		plaque.lines = {}
	else
		edge = sliced(frame, "BORDER", "CardEdge.tga")
		plaque.lines = { edge }
		UI.mould(frame)
		-- Slate's matte finish: the plaque wears the cards' ledge.
		local lip, catch, hatch = UI.ledge(frame, fill)
		if catch then plaque.ledge = { catch, hatch, lip } end
	end
	local function showLedge(on)
		for _, part in ipairs(plaque.ledge or {}) do part:SetShown(on) end
	end

	-- The reaction strip along the top, inside the rounded corners.
	local strip = frame:CreateTexture(nil, "ARTWORK")
	strip:SetColorTexture(1, 1, 1)
	strip:SetHeight(2)
	strip:SetPoint("TOPLEFT", 8, -1)
	strip:SetPoint("TOPRIGHT", -8, -1)
	strip:Hide()
	plaque.strip = strip

	-- The portrait, inside the card, in a rounded square like the buttons.
	local coin, ring, portrait
	if opts and opts.medallion then
		coin, ring, portrait = medallion(frame, coinSide, plaque)
		plaque.medallion = true
	else
		coin = CreateFrame("Frame", nil, frame)
		coin:SetSize(PORTRAIT, PORTRAIT)
		if coinSide == "LEFT" then
			coin:SetPoint("LEFT", frame, "LEFT", PORTRAIT_INSET, 0)
		else
			coin:SetPoint("RIGHT", frame, "RIGHT", -PORTRAIT_INSET, 0)
		end
		coin:SetFrameLevel(frame:GetFrameLevel() + 3)
		local function rounded(layer, size)
			local tex = coin:CreateTexture(nil, layer)
			tex:SetSize(size, size)
			tex:SetPoint("CENTER")
			local mask = coin:CreateMaskTexture()
			mask:SetTexture(UI.MEDIA .. "Textures\\ButtonMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			mask:SetAllPoints(tex)
			tex:AddMaskTexture(mask)
			return tex
		end
		ring = rounded("BORDER", PORTRAIT)
		ring:SetColorTexture(1, 1, 1)
		local well = rounded("BORDER", PORTRAIT - 2)
		well:SetColorTexture(0, 0, 0, 1)
		portrait = rounded("ARTWORK", PORTRAIT - 2)
		-- The game draws portraits as a disc; crop to the square inside it so
		-- the face fills the rounded square instead of sitting in a circle.
		portrait:SetTexCoord(0.15, 0.85, 0.15, 0.85)
	end
	plaque.coin, plaque.ring, plaque.portrait = coin, ring, portrait

	-- A quiet edge for everyone; elite gold, rare silver.
	function plaque:SetRank(rank)
		plaque.rank = rank
		local r, g, b = Stoa:Color("text")
		local a = UI.edgeAlpha() or 0.16
		if rank == "elite" then r, g, b = Stoa:Color("accent"); a = 0.9 end
		if rank == "rare" then r, g, b = unpack(SILVER); a = 0.9 end
		if edge then edge:SetVertexColor(r, g, b, a) end
		if plaque.medallion then
			-- The medallion is gold for everyone; silver for a rare.
			local mr, mg, mb = Stoa:Color("accent")
			if rank == "rare" then mr, mg, mb = unpack(SILVER) end
			ring:SetVertexColor(mr, mg, mb, rank and 1 or 0.85)
			plaque.badgeRing:SetVertexColor(mr, mg, mb, 1)
			plaque.level:SetTextColor(mr, mg, mb)
		else
			ring:SetVertexColor(r, g, b, rank and 0.9 or 0.3)
		end
		if plaque.dock then
			-- The console's gold; silver for a rare.
			local dr, dg, db = UI.trimColor()
			local da = 1
			if rank == "rare" then dr, dg, db = unpack(SILVER) end
			if UI.matte() then dr, dg, db, da = 1, 1, 1, DOCK_BEVEL_A end
			plaque.dock.top:SetVertexColor(dr, dg, db, da)
			plaque.dock.lines:SetVertexColor(dr, dg, db, da)
			plaque.dock.socketLines:SetVertexColor(dr, dg, db, da)
		end
	end

	-- Docked on the console rim, or free (see buildDock).
	-- `curve` is where the join's curve starts, from the plaque's left; the
	-- plaque's height should be PLAQUE_JOIN_H and its width curve +
	-- PLAQUE_JOIN_SPAN. Medallion plaques only.
	function plaque:SetDocked(on, curve)
		on = on and plaque.medallion and not plaque.bare and true or false
		if on == (plaque.docked or false) and (not on or curve == plaque.curve) then return end
		plaque.docked, plaque.curve = on, curve
		local dock = plaque.dock or (on and buildDock(frame, plaque))
		fill:SetShown(not on)
		if edge then edge:SetShown(not on) end
		if frame.stoaMould then frame.stoaMould:SetShown(not on) end
		showLedge(not on)
		for _, part in ipairs(plaque.medallionParts) do part:SetShown(not on and not plaque.plain) end
		if dock then
			for _, part in pairs(dock) do part:SetShown(on) end
		end
		if on then
			layoutDock(frame, dock, curve, false)
		else
			plaque.placeCoin(plaque.bare and 0.75 or 1)
		end
		-- Docked, there is no portrait: callers put the level in words.
		coin:SetShown(not on and not plaque.plain)
		if plaque.shadow then plaque.shadow:SetShown(on and plaque.shadowWanted or false) end
		paintFill()
		plaque:SetRank(plaque.rank)
		plaque:SetReaction(plaque.reaction)
	end

	-- Matte: plays the docked block coming out of the dial. Its far end
	-- starts where the shorter body ends.
	function plaque:PlayDock()
		if not plaque.docked then return end
		return playDock(plaque)
	end

	-- The docked sweep's shadow, for when something stands behind it.
	function plaque:SetShadow(on)
		plaque.shadowWanted = on and true or false
		if plaque.shadow then plaque.shadow:SetShown(plaque.shadowWanted and plaque.docked or false) end
	end

	-- The strip: a colour token, or nil to hide it.
	function plaque:SetReaction(token)
		plaque.reaction = token
		-- (Matte leaves the strip out: the bar's colour already says it.)
		if token and not plaque.bare and not plaque.docked and not plaque.plain and not UI.matte() then
			local r, g, b = Stoa:Color(token)
			strip:SetVertexColor(r, g, b, 0.9)
			strip:Show()
		else
			strip:Hide()
		end
	end
	-- Plain (the Matte slab): the moulded block alone, with no portrait and
	-- no reaction strip. Callers put the level in words.
	function plaque:SetPlain(on)
		on = on and true or false
		if on == (plaque.plain or false) then return end
		plaque.plain = on
		local show = not on and not plaque.docked
		if plaque.medallionParts then
			for _, part in ipairs(plaque.medallionParts) do part:SetShown(show) end
		end
		coin:SetShown(show)
		plaque:SetReaction(plaque.reaction)
	end
	-- Bare: no panel, edge or reaction strip, and a smaller portrait, so
	-- the words stand over the world like the party strips. Callers make
	-- their words legible (UI.legible).
	function plaque:SetBare(on)
		plaque.bare = on and true or false
		fill:SetShown(not on)
		if edge then edge:SetShown(not on) end
		if on then plaque:SetDocked(false) end
		if frame.stoaMould then frame.stoaMould:SetShown(not on) end
		showLedge(not on)
		if plaque.medallion then
			plaque.placeCoin(on and 0.75 or 1)
			plaque:SetReaction(plaque.reaction)
			return
		end
		local scale = on and BARE_PORTRAIT / PORTRAIT or 1
		coin:SetScale(scale)
		coin:ClearAllPoints()
		local inset = (PORTRAIT_INSET + (on and PORTRAIT - BARE_PORTRAIT or 0)) / scale
		if coinSide == "LEFT" then
			coin:SetPoint("LEFT", frame, "LEFT", inset, 0)
		else
			coin:SetPoint("RIGHT", frame, "RIGHT", -inset, 0)
		end
		plaque:SetReaction(plaque.reaction)
	end
	plaque:SetRank(nil)
	-- The colours follow the theme, so repaint on a change.
	Stoa:On("STOA_THEME_CHANGED", function()
		paintFill()
		plaque:SetRank(plaque.rank)
		plaque:SetReaction(plaque.reaction)
	end)
	return plaque
end

-- A plaque's health bar (the target and the tank watch): rounded, slim,
-- in a dark well, carrying the percent and the health inside it. Returns
-- the bar; bar.percent, bar.amount and bar.words (the frame over it) too.
function UI.plaqueBar(frame, width, height)
	local hp = UI.bar(frame, width, height, "health")
	-- Coloured by its owner (hostile, low), so a theme pass mustn't turn it
	-- back to the health colour.
	UI.unpaint(hp)
	-- Matte: a square bar like the party cards', with no pill and no rim;
	-- its owner sets the numbers beside it (UI.numbersBeside).
	local square = UI.matte()
	local mask
	if not square then
		local outset = (width * 64 / 512 - height) / 2
		mask = hp:CreateMaskTexture()
		mask:SetTexture(UI.MEDIA .. "Textures\\TargetBar", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mask:SetPoint("TOPLEFT", 0, outset)
		mask:SetPoint("BOTTOMRIGHT", 0, -outset)
		hp:GetStatusBarTexture():AddMaskTexture(mask)
		-- The mask's art is 8 to 1: set again when the bar changes size.
		function hp:fitMask()
			local w, h = self:GetSize()
			local out = (w * 64 / 512 - h) / 2
			mask:ClearAllPoints()
			mask:SetPoint("TOPLEFT", 0, out)
			mask:SetPoint("BOTTOMRIGHT", 0, -out)
		end
	end
	-- A dark well rather than the usual faint track, so the words read.
	hp.track:Hide()
	local well = hp:CreateTexture(nil, "BACKGROUND")
	well:SetAllPoints()
	well:SetColorTexture(0, 0, 0, 0.6)
	if mask then well:AddMaskTexture(mask) end
	-- Its words sit above anything drawn over the bar (Lethal.lua).
	local words = CreateFrame("Frame", nil, hp)
	words:SetAllPoints()
	words:SetFrameLevel(hp:GetFrameLevel() + 6)
	local rim
	if mask then
		rim = words:CreateTexture(nil, "BORDER")
		rim:SetTexture(UI.MEDIA .. "Textures\\TargetBarEdge")
		rim:SetAllPoints(mask)
		UI.tint(rim, "text", UI.edgeAlpha() or 0.18)
	end
	local percent = UI.text(words, "sans", Stoa.typeSize.body, "text", "LEFT")
	percent:SetPoint("LEFT", 10, 0)
	UI.legible(percent)
	local amount = UI.text(words, "sans", Stoa.typeSize.micro, "text", "LEFT")
	amount:SetPoint("LEFT", percent, "RIGHT", 8, 0)
	amount:SetAlpha(0.8)
	UI.legible(amount)
	hp.mask, hp.words, hp.percent, hp.amount, hp.rim = mask, words, percent, amount, rim
	hp.square = square
	if square then UI.softCorners(hp) end
	return hp
end

-- Sets a plaque bar's numbers in the room to its right (`room` wide),
-- right-aligned, instead of inside it.
function UI.numbersBeside(hp, room)
	hp.percent:ClearAllPoints()
	hp.percent:SetPoint("RIGHT", hp, "RIGHT", room, 0)
	hp.amount:ClearAllPoints()
	hp.amount:SetPoint("RIGHT", hp.percent, "LEFT", -6, 0)
end

-- Heals halved (Mortal Strike and the like): red stripes over the empty end
-- of a health bar, the stretch your heals have to fill. Hidden until
-- UI.setHalved turns them on. A plaque bar's stripes take its rounded mask.
function UI.halvedStripes(hp)
	local fill = hp:CreateTexture(nil, "BACKGROUND", nil, 2)
	fill:SetPoint("TOPLEFT", hp:GetStatusBarTexture(), "TOPRIGHT")
	fill:SetPoint("BOTTOMRIGHT")
	UI.paint(fill, "hostile", 0.5)
	local stripes = hp:CreateTexture(nil, "BACKGROUND", nil, 3)
	stripes:SetAllPoints(fill)
	stripes:SetTexture(UI.MEDIA .. "Textures\\Hatch", "REPEAT", "REPEAT")
	if stripes.SetHorizTile then stripes:SetHorizTile(true) end
	if stripes.SetVertTile then stripes:SetVertTile(true) end
	if hp.mask then
		fill:AddMaskTexture(hp.mask)
		stripes:AddMaskTexture(hp.mask)
	end
	fill:Hide()
	stripes:Hide()
	hp.halvedFill, hp.halvedStripes = fill, stripes
end

function UI.setHalved(hp, on)
	if not hp.halvedFill or hp.halvedOn == on then return end
	hp.halvedOn = on
	hp.halvedFill:SetShown(on)
	hp.halvedStripes:SetShown(on)
end

-- The health beside a plaque bar's percent, as the game gives it.
function UI.setHealthAmount(fs, unit)
	local health = UnitHealth(unit)
	if Stoa:IsSecret(health) then
		pcall(fs.SetText, fs, health)
	elseif health and BreakUpLargeNumbers then
		fs:SetText(BreakUpLargeNumbers(health))
	else
		fs:SetText(health or "")
	end
end

-- Health as a whole percent. Combat health can be secret: newer clients
-- hand out a percent that is safe to show; failing that, the plain health.
function UI.setHealthPercent(fs, unit, fraction, sign)
	if not fraction then
		local health, max = UnitHealth(unit), UnitHealthMax(unit)
		if not Stoa:IsSecret(health) and not Stoa:IsSecret(max) and max and max > 0 then
			fraction = health / max
		end
	end
	local format = sign and "%d%%" or "%d"
	if fraction then
		fs:SetFormattedText(format, math.floor(fraction * 100 + 0.5))
		return
	end
	if UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
		local ok = pcall(function()
			fs:SetFormattedText(format, UnitHealthPercent(unit, true, CurveConstants.ScaleTo100))
		end)
		if ok then return end
	end
	fs:SetText(UnitHealth(unit))
end

-- Fine engraved ticks at a quarter, half and three quarters of a bar.
function UI.engrave(bar, width)
	for _, at in ipairs({ 0.25, 0.5, 0.75 }) do
		local tick = bar:CreateTexture(nil, "OVERLAY", nil, 7)
		tick:SetColorTexture(0.07, 0.08, 0.09, 0.85)
		UI.pixel(tick, "width")
		tick:SetPoint("TOP", bar, "TOPLEFT", width * at, 0)
		tick:SetPoint("BOTTOM", bar, "BOTTOMLEFT", width * at, 0)
	end
end

-- Lays out a card's insides for a style. Out of combat for party cards,
-- since the sizes follow the role.
function UI.styleCard(card, styleName)
	local style = UI.CARD_STYLES[styleName] or UI.CARD_STYLES.party
	card.style = style
	local pad = style.pad
	-- A strip has no panel or edge; every other style gets them back.
	if card.stoaSurface then card.stoaSurface:SetShown(not style.strip) end
	if card.stoaTopLight then card.stoaTopLight:SetShown(not style.strip) end
	if card.stoaKeyLines then card.stoaKeyLines:SetShown(not style.strip) end
	if card.stoaPanelEdge then
		for _, tex in ipairs(card.stoaPanelEdge.edges or {}) do tex:SetShown(not style.strip) end
	end
	if not style.strip then
		for _, part in ipairs({ card.name, card.percent, card.hp }) do part:SetAlpha(1) end
	end
	if card.mp and not style.slateBar then
		card.mp:Hide()
		card.role:Hide()
	end
	if style.strip then
		Stoa:SetFont(card.name, "sans", style.name, "OUTLINE")
		card.name:ClearAllPoints()
		card.name:SetPoint("TOPLEFT", 0, 0)
		Stoa:SetFont(card.percent, "sans", style.name - 1, "OUTLINE")
		card.percent:ClearAllPoints()
		card.percent:SetPoint("TOPRIGHT", 0, -1)
		card.hp:ClearAllPoints()
		card.hp:SetPoint("BOTTOMLEFT", 0, 2)
		card.hp:SetPoint("BOTTOMRIGHT", 0, 2)
		card.hp:SetHeight(style.bar)
		card.hp.track:Show()
		card.absorb:SetWidth(math.max(1, card:GetWidth() or 100))
		for i, pip in ipairs(card.pips) do
			pip:ClearAllPoints()
			pip:SetPoint("LEFT", card.name, "RIGHT", 6, 0)
			pip:SetHeight(style.pip)
			Stoa:SetFont(pip.text, "sans", style.pipFont)
			if i > 1 then pip:Hide() end
		end
		return
	end
	if style.cell then
		Stoa:SetFont(card.name, "sans", style.name, "")
		card.name:ClearAllPoints()
		card.name:SetPoint("LEFT", pad, 0)
		card.name:SetPoint("RIGHT", card.percent, "LEFT", -3, 0)
		Stoa:SetFont(card.percent, "sans", style.name - 1, "")
		card.percent:ClearAllPoints()
		card.percent:SetPoint("RIGHT", -pad, 0)
		-- Dimmed, so the name stays readable over a full bar.
		card.hp:ClearAllPoints()
		card.hp:SetPoint("TOPLEFT", 2, -2)
		card.hp:SetPoint("BOTTOMRIGHT", -2, 2)
		card.hp:SetAlpha(0.4)
		card.hp.track:Hide()
		card.absorb:SetWidth(math.max(1, (card:GetWidth() or 90) - 4))
		for _, pip in ipairs(card.pips) do pip:Hide() end
		return
	end
	card.hp:SetAlpha(1)
	card.hp.track:Show()

	Stoa:SetFont(card.name, "serif", style.name)
	card.name:ClearAllPoints()
	card.name:SetPoint("TOPLEFT", pad, -pad + 1)
	card.name:SetPoint("RIGHT", card.percent, "LEFT", -6, 0)
	Stoa:SetFont(card.percent, "serif", style.name)
	card.percent:ClearAllPoints()
	card.percent:SetPoint("TOPRIGHT", -pad, -pad + 1)

	card.hp:ClearAllPoints()
	card.hp:SetPoint("TOPLEFT", pad, -(pad + style.name + 3))
	card.hp:SetPoint("TOPRIGHT", -pad, -(pad + style.name + 3))
	local mana = card.mp and style.slateBar
	card.hp:SetHeight(mana and style.slateBar or style.bar)
	card.absorb:SetWidth(math.max(1, (card:GetWidth() or 100) - pad * 2))
	if mana then
		card.mp:ClearAllPoints()
		card.mp:SetPoint("TOPLEFT", card.hp, "BOTTOMLEFT", 0, -2)
		card.mp:SetPoint("TOPRIGHT", card.hp, "BOTTOMRIGHT", 0, -2)
		card.role:ClearAllPoints()
		card.role:SetPoint("RIGHT", card.percent, "LEFT", -6, 0)
	end

	for i, pip in ipairs(card.pips) do
		pip:ClearAllPoints()
		if i == 1 then
			pip:SetPoint("TOPLEFT", mana and card.mp or card.hp, "BOTTOMLEFT", 0, -style.gap + (mana and 1 or 0))
		else
			pip:SetPoint("LEFT", card.pips[i - 1], "RIGHT", 4, 0)
		end
		pip:SetHeight(style.pip)
		Stoa:SetFont(pip.text, "sans", style.pipFont)
	end
end

-- A strip shows its state in its own ink rather than a border: faint while
-- its player is fine (calm), full strength otherwise. Returns true for a
-- strip, so callers skip the card borders.
function UI.stripRest(card, calm)
	if not (card.style and card.style.strip) then return false end
	card.state:Clear()
	card.glow:Clear()
	local alpha = calm and STRIP_REST or 1
	for _, part in ipairs({ card.name, card.percent, card.hp }) do part:SetAlpha(alpha) end
	return true
end

-- A compact cell has no pip row: the most urgent word takes the percent's
-- place, in its colour. Returns true when it did.
local CELL_WORDS = {
	MAGIC = "MAG", DISEASE = "DIS", CURSE = "CUR", POISON = "POI", DISPEL = "DSP",
	LOW = "LOW", DEAD = "DEAD", OFFLINE = "OFF", SUMMON = "SUM",
	READY = "RDY", ["NOT READY"] = "NOT", WAITING = "...",
}
function UI.cellWord(card, word, token)
	if not (card.style and card.style.cell) then return false end
	for _, pip in ipairs(card.pips) do pip:Hide() end
	if not word then return false end
	card.percent:SetText(CELL_WORDS[word] or word)
	card.percent:SetTextColor(Stoa:Color(token or "muted"))
	return true
end

-- A tag's width for its words. In a fight the game can hand back a hidden
-- number for a string's width, which can't be rounded or compared; the
-- width is then judged from the letter count instead.
local function pipWidth(pip, words)
	local wide = Stoa:PlainNumber(pip.text:GetStringWidth())
	if not wide then
		local letters = (type(words) == "string" and not Stoa:IsSecret(words)) and #words or 5
		wide = letters * 7
	end
	return math.ceil(wide) + 10
end

-- Fills the pip row. Each pip is { text, fill } where fill is a theme token
-- for a solid chip (dark text on it), or nil for a quiet chip.
function UI.setPips(card, list)
	if card.style and card.style.cell then return end
	-- The tags share the health bar's width. One that would run past it
	-- loses its timer first ("WS 10" to "WS"), then steps out altogether.
	-- The bar's width can come back hidden in a fight too; the last width
	-- read in the open stands in for it.
	local room = card.hp and card.hp.GetWidth and Stoa:PlainNumber(card.hp:GetWidth())
	if room and room > 0 then card.pipRoom = room else room = card.pipRoom end
	local used, full = 0, false
	local unit, shielded = card.unit, false
	for i, pip in ipairs(card.pips) do
		local entry = list and list[i]
		if full or (i > 1 and card.style and card.style.strip) then entry = nil end
		-- The shield tag wears a shield in place of its word (see above).
		local shield = entry and entry[2] == "shield"
		local words = entry and entry[1]
		if shield and type(words) == "string" and not Stoa:IsSecret(words) then
			words = (words:gsub("^SHLD%s*", ""))
		end
		local extra = shield and SHIELD_ROOM or 0
		local shown
		if entry and room then
			local gap = i > 1 and 4 or 0
			pip.text:SetText(words)
			shown = words
			if used + gap + pipWidth(pip, shown) + extra > room then
				local plain = type(shown) == "string" and not Stoa:IsSecret(shown)
				local short = plain and shown:match("^(.-)%s+%d+$")
				if short then
					pip.text:SetText(short)
					shown = short
				end
				if not short or used + gap + pipWidth(pip, shown) + extra > room then
					entry, full = nil, true
				end
			end
			if entry then used = used + gap + pipWidth(pip, shown) + extra end
		elseif entry then
			pip.text:SetText(words)
			shown = words
		end
		if entry then
			if entry[2] then
				local r, g, b = Stoa:Color(entry[2])
				pip.bg:SetVertexColor(r, g, b, 1)
				pip.text:SetTextColor(Stoa:Color("panel"))
			else
				local r, g, b = Stoa:Color("text")
				pip.bg:SetVertexColor(r, g, b, 0.14)
				pip.text:SetTextColor(Stoa:Color(entry[3] or "text"))
			end
			if shield then
				shielded = true
				showShield(pip, unit, card.preview or card.sample)
			else
				hideShield(pip)
			end
			-- With no timer beside it, the shield sits alone in its tag.
			local bare = shield and shown == ""
			pip:SetWidth(bare and (SHIELD_ROOM + 5) or (pipWidth(pip, shown) + extra))
			if bare then
				pip.text:ClearAllPoints()
				pip.text:SetPoint("CENTER", 0, 0)
			end
			pip:Show()
		else
			hideShield(pip)
			pip:Hide()
		end
	end
	-- No shield tag any more: the next shield is measured afresh.
	if unit and not shielded then shieldFull[unit] = nil end
end
