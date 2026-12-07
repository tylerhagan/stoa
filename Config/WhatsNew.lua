-- Stoa: what's new. After an update that brings something worth knowing,
-- the first login shows a short note once per account, so players who
-- already run STOA hear about it. A new install never sees it (the welcome
-- page covers the same ground), and small fixes don't bring it back: the
-- note is tied to NOTE.edition, not to the version number.
-- /stoa news shows it again.
local _, ns = ...
local Stoa = ns.Stoa
local UI = Stoa.UI

local WhatsNew = {}
Stoa.WhatsNew = WhatsNew

-- Read this before every release: the lines must still be true of the
-- version going out. Each release with something worth telling players
-- gets a short note of its own at the top of NOTES, with its version as
-- `edition`, so it shows once to everyone; a fixes-only release adds none.
-- The newest note opens; Earlier and Later page through the few kept here
-- (drop the oldest when adding one past five: CHANGELOG.md has the rest).
-- A line only some classes get names them in `classes` (class files, such
-- as "PRIEST"): each shows as a small tag in its class colour beside the
-- line's name.
local FOOT = "/stoa news shows this again."
local NOTES = {
	{
		edition = "2.3.0",
		title = "New in STOA 2.3",
		lead = "A shelf of cards you arrange, and one key for your mounts",
		lines = {
			{ "The card shelf", "The console's right side is now one row of cards in screen order. A STOA page (Ready, Journey, Company and the rest) is one card wide, a meter window about one and a half, so an ultrawide holds four cards, or two meters and a card. A screen too narrow for the whole row leaves cards out from the left, and Settings says which." },
			{ "Arranging the shelf", "Out of a fight, hover a card's caption: the arrows move it, the cross takes it off, and a click on the caption changes what it holds (something already on the shelf trades places). Where there's room, hover the space left of your cards for + Add. Settings > Console > The console's right side shows the same row with the same buttons." },
			{ "One key for your mounts", "Tap it for a random favourite you can ride here (a swimmer in water), never the same twice running; tap again to get off. Shift + tap calls your everyday mount. Favourites are the mounts you star in the Mount Journal; with none starred, any mount you own. Set the key in Keybindings, under AddOns > STOA > Mount, or type /stoa mount." },
			{ "The mount wheel", "Hold the mount key and your favourites open in a ring round the cursor. Let go over one to ride it, in the middle for a random one, or well off the ring to cancel. Hold Shift as you let go to make it your everyday mount, marked with a dot. /stoa mount wheel shows it." },
			{ "On the road", "While a mount is called, the medallion's ring fills in gold with its name. On the travel line, the quest you follow shows how long it is at your speed, and the zone how far the nearest flight master is. Settings > Comforts > Riding turns each off." },
			{ "Saving for riding", "From level 30, the Gold line in At a glance fills toward Apprentice Riding (100 gold at 40), then from 50 toward Journeyman (1,000 at 60). Hover it for a guess at how long at your pace; a small job says when you can go and train." },
			{ "Shadow Word: Death's reach", "A faint dark stretch on the target bar and on enemy nameplates shows how far Death's smallest hit reaches; once the health ends inside it, Death finishes the target with no backlash. The Death button on the combat bar rings while it will kill.", classes = { "PRIEST" } },
			{ "Cures at hand", "In a fight, wells right of the Halo show what you can cure on yourself, and for a priest a Magic buff on your enemy. Click a well to cast the cure on it.", classes = { "PRIEST", "PALADIN" } },
			{ "Shield and Weakened Soul", "Beside the Halo's shield gauge: the seconds left on your Power Word: Shield, and WS with the time until you can shield yourself again.", classes = { "PRIEST" } },
			{ "Smaller things", "Stat tiles can show one school's spell damage, and the upgrade line counts it. With many loot rolls at once, only the nearest card lists everyone and the rest sum up. Using items after the bank, the group finder and menus work as they should again." },
		},
	},
	{
		edition = "2.2.0",
		title = "New in STOA 2.2",
		tour = true,
		lead = "Slate, a third style, and a fresh coat for Leather and Matte",
		lines = {
			{ "Slate", "A third style: flat and modern, with rounded panels, one sans for every word and the console split into separate cards. Settings > Look > Style. Ice and Ember are made for it." },
			{ "Four shapes for the Halo", "Settings > Halo > Health and power in a fight now offers Ground line, Numbers first and Side rail next to Arcs, in every style. Each one warms to amber and red as your health drops. /stoa combat shows them." },
			{ "Leather and Matte, refreshed", "Tooled controls, one accent and Inter throughout." },
			{ "Your pet, at rest and in a fight", "Leather and Matte dock it left of the medallion. Slate, Slim and Minimal give it a card of its own, with its action row above it. In a fight it becomes a ring on the Halo." },
			{ "Shadowform's own look", "Ash rings and black smoke in Shadowform, and a form chip that shifts you in and out with a click. /stoa bind can put a key on it.", classes = { "PRIEST" } },
			{ "A clearer character sheet", "Stat tiles for your role, each with a faint mark for its kind, and a hit cap gauge under them that counts your talents, Shadow Focus and the like included." },
			{ "More windows dressed", "Looking For Group, the profession windows, menus and the character window's other pages now wear STOA's dress." },
		},
	},
	{
		edition = "2.1.2",
		title = "New in STOA 2.1.2",
		lines = {
			{ "Next press, your way", "Settings > Combat > Outline the next press now chooses whose order the combat bar's outline follows: STOA's, the game's own suggestion, or Off for no outline at all." },
			{ "Up-to-date rotations", "STOA's order now follows the current Forever guides for every damage and tank spec, with Forever's new spells: Banes and Wrack, Heating Up, Arcane Wrath, Shank, Venom, Lava Burst, Spearing Strike and more." },
			{ "Cooldowns in a fight", "The game hides cooldowns from addons in combat, so the outline now times Mind Blast, Judgement and the rest from your own casts instead of leaving them to the game's pick." },
		},
	},
	{
		edition = "2.1.1",
		title = "New in STOA 2.1",
		lines = {
			{ "Class colours on names", "A new choice under Settings > Look. Always colours names by class on party and raid cards, the target, nameplates and tooltips in any theme; Never keeps them plain. As the theme sets leaves things as they were." },
			{ "Chat stays put on a ride", "On a mount or a flight the chat is now your normal chat, standing above the travel line. It no longer goes clear or turns into a short fading feed." },
			{ "The Halo sits higher", "The ring's default spot is a little higher, so your character stands in the middle of it. A Halo you moved yourself stays where you put it." },
			{ "Pages for level 60", "Three new pages for the console's right side. Click a page's caption on the console to change it, or pick from the tiles under Settings > Console. Reputation leads with the standing that moved last. Cooldowns lists profession and item cooldowns of an hour or more across your characters, with your on-use trinkets below. This week shows what you're saved to and when it opens." },
			{ "When your bags are full", "If the game says your inventory is full, a small card names your least valuable stacks. Click one to destroy it and make room; anything that isn't grey asks twice. /stoa fullbags previews it." },
			{ "Windows without the rings", "In Leather, the stone and its rings are gone from behind windows. The body now sits a step below the header, like the console's wells. Settings > Look > Depth in windows." },
			{ "Arc styles you can see", "Settings > Halo > Arc style now draws each style small on its own tile, so you can see one before choosing it." },
			{ "Loot rolls", "A new roll card opens in its place instead of jumping up from the bottom of the screen, and the list of who chose what is larger." },
		},
	},
	{
		edition = "2.0.0",
		title = "STOA 2",
		-- A big release: a line under the title, and a way to the page that
		-- shows both looks side by side.
		lead = "Two looks, a console you arrange, a shorter setup",
		tour = true,
		-- A word from the author, in a box of its own above the foot.
		thanks = {
			"Thank you to everyone who has stuck with STOA. It means a lot to me. If there is something you would like to see next, leave a comment on the CurseForge page and I will read it.",
			"curseforge.com/wow/addons/stoa",
		},
		lines = {
			{ "Matte, a second look", "STOA now comes in two looks. Leather is the one you know. Matte black is a plain dark design after moulded matte hardware: sharp corners, flat plates and a fine grain. Settings > Look > Style switches between them, or type /stoa welcome update to see both side by side." },
			{ "Made for Matte", "A matte console with recesses for chat, the bars and the pages, a Compact or Full target, flat party cards and a Matte nameplate style. Leather keeps everything it had." },
			{ "A console in slots", "The console's right side is now three slots. Put Ready, Journey or Company in any order, drop in the game's damage meter windows or a Details window, or leave one empty. A Details window in a slot is cut down to its title and rows. Settings > Console." },
			{ "Menu and bags as words", "The game menu and the bag row now rest behind two small words on the console's edge, MENU and BAGS. Put the mouse on a word and its row opens in its place. A click on BAGS opens your bags." },
			{ "Leather polish", "A Compact target for Leather, rank as coloured words on the target, and nameplates that never cut a name short, with casts as a thin line." },
			{ "Halo arc styles", "Tube is the new look of the two arcs, with Gauge, Line, Blade or Visor under Settings > Halo." },
			{ "A shorter setup", "The welcome page asks two things about how much STOA you want: the console (Full, Slim or None) and everything around it (Standard or Quiet). A new Target and frames step sets the target, party, nameplates and text size. /stoa welcome opens it." },
			{ "Quiet does more", "Quiet now makes the target and party thin strips that fade out of combat, as well as putting away tooltip details, the quest line and At a glance." },
		},
	},
}
local NOTE = NOTES[1]

local PAD = Stoa.space.xl
-- Up to PER_COLUMN lines sit in one column; past that the lines split over
-- two columns side by side.
local PER_COLUMN = 5
local THANKS_PAD = 14
local COLUMN, GAP = 456, 36
local HEADER, FOOTER = 64, 58

-- A class's name as a small tag in its class colour.
function WhatsNew.classTag(parent, class)
	local word = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class] or class
	local tag = UI.badge(parent, word, "text")
	local function colour()
		local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
		if not c then return end
		tag.text:SetTextColor(c.r, c.g, c.b)
		tag.fill:SetVertexColor(c.r, c.g, c.b, 0.16)
	end
	colour()
	Stoa:On("STOA_THEME_CHANGED", colour)
	return tag
end

-- The window, with a pool of line rows that Paint fills for one note.
function WhatsNew:Build()
	local page = CreateFrame("Frame", "StoaNewsPage", UIParent)
	UI.riseOnShow(page)
	page:SetSize(PAD * 2 + COLUMN, 240)
	page:SetPoint("CENTER", 0, 120)
	page:SetFrameStrata("DIALOG")
	page:EnableMouse(true)
	page:SetMovable(true)
	page:RegisterForDrag("LeftButton")
	page:SetScript("OnDragStart", page.StartMoving)
	page:SetScript("OnDragStop", page.StopMovingOrSizing)
	page:Hide()
	UI.windowPanel(page, 0.97, { header = HEADER, footer = FOOTER })
	table.insert(UISpecialFrames, "StoaNewsPage")

	local title = UI.text(page, "serif", Stoa.typeSize.title, "text", "LEFT")
	title:SetPoint("TOPLEFT", PAD, -PAD + 4)
	page.title = title
	-- A big release says what it is about in one line under the title.
	local lead = UI.text(page, "sans", Stoa.typeSize.caption, "accent", "LEFT")
	lead:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -5)
	page.lead = lead
	page.rows, page.tags, page.columns = {}, {}, {}

	-- The foot runs the page's width above the buttons.
	local foot = UI.text(page, "italic", Stoa.typeSize.body, "muted", "LEFT")
	foot:SetPoint("BOTTOMLEFT", PAD, FOOTER + 12)
	foot:SetPoint("RIGHT", page, "RIGHT", -PAD, 0)
	foot:SetWordWrap(true)
	page.foot = foot

	-- A note can carry a thank-you: a recessed box with an accent bar down
	-- its left, a small heading, the words, and where to write.
	local thanks = CreateFrame("Frame", nil, page)
	thanks:SetPoint("BOTTOMLEFT", foot, "TOPLEFT", 0, 14)
	thanks:SetPoint("RIGHT", page, "RIGHT", -PAD, 0)
	UI.well(thanks)
	local bar = thanks:CreateTexture(nil, "ARTWORK")
	bar:SetPoint("TOPLEFT", 0, 0)
	bar:SetPoint("BOTTOMLEFT", 0, 0)
	bar:SetWidth(2)
	UI.paint(bar, "accent")
	local head = UI.text(thanks, "sans", Stoa.typeSize.caption, "accent", "LEFT")
	head:SetPoint("TOPLEFT", THANKS_PAD, -10)
	UI.settleText(head, "THANK YOU")
	local words = UI.text(thanks, "sans", Stoa.typeSize.body, "text", "LEFT")
	words:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -6)
	words:SetWordWrap(true)
	local where = UI.text(thanks, "sans", Stoa.typeSize.body, "accent", "LEFT")
	where:SetPoint("TOPLEFT", words, "BOTTOMLEFT", 0, -6)
	thanks.head, thanks.words, thanks.where = head, words, where
	thanks:Hide()
	page.thanks = thanks

	local settings = UI.button(page, "Open settings", 130, function()
		page:Hide()
		Stoa:OpenSettings()
	end)
	settings:SetPoint("BOTTOMLEFT", PAD, PAD - 10)
	local tour = UI.button(page, "See the three looks", 160, function()
		page:Hide()
		Stoa.commands.welcome("update")
	end)
	tour:SetPoint("LEFT", settings, "RIGHT", 10, 0)
	page.tour = tour
	local done = UI.button(page, "Got it", 110, function() page:Hide() end)
	done:SetPoint("BOTTOMRIGHT", -PAD, PAD - 10)
	done:SetMain()
	-- Earlier and Later page through the notes kept in NOTES.
	local later = UI.button(page, "Later", 76, function() WhatsNew:Paint(page.index - 1) end)
	later:SetPoint("RIGHT", done, "LEFT", -10, 0)
	local earlier = UI.button(page, "Earlier", 76, function() WhatsNew:Paint(page.index + 1) end)
	earlier:SetPoint("RIGHT", later, "LEFT", -6, 0)
	page.earlier, page.later = earlier, later

	self.page = page
end

-- Each line: its name, then what it is, wrapped under the name.
local function row(page, i)
	local r = page.rows[i]
	if r then return r end
	r = {}
	r.name = UI.text(page, "sans", Stoa.typeSize.label, "text", "LEFT")
	r.words = UI.text(page, "sans", Stoa.typeSize.body, "muted", "LEFT")
	r.words:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -3)
	r.words:SetWidth(COLUMN)
	r.words:SetWordWrap(true)
	page.rows[i] = r
	return r
end

-- The page is as tall as its tallest column. Heights the game won't give
-- in the open (it can hide them) are judged at a line and a half each.
local function heightOf(part)
	local height = Stoa:PlainNumber(part:GetStringHeight())
	return height and height > 0 and height or 22
end

function WhatsNew:Fit()
	local page = self.page
	local box = 0
	local thanks = page.thanks
	if thanks:IsShown() then
		local inner = 10 + heightOf(thanks.head) + 6 + heightOf(thanks.words) + 6 + heightOf(thanks.where) + 12
		thanks:SetHeight(math.ceil(inner))
		box = inner + 14
	end
	-- With two columns the thank-you stands at the foot of the last one,
	-- so it counts toward that column's height; with one it has a band of
	-- its own under the lines.
	local inColumn = #page.columns > 1
	local tallest = 0
	for n, parts in ipairs(page.columns) do
		local tall = 0
		for i, part in ipairs(parts) do tall = tall + heightOf(part) + (i % 2 == 0 and 12 or 3) end
		if inColumn and n == #page.columns then tall = tall + box + 6 end
		tallest = math.max(tallest, tall)
	end
	if inColumn then box = 0 end
	local tall = HEADER + 18 + tallest + 4 + box + heightOf(page.foot) + 12 + FOOTER
	page:SetHeight(math.ceil(tall) + 10)
end

-- Fills the window with one note (1 is the newest).
function WhatsNew:Paint(index)
	local page = self.page
	index = math.max(1, math.min(#NOTES, index or 1))
	local note = NOTES[index]
	page.index = index
	local count = #note.lines
	local columns = count > PER_COLUMN and 2 or 1
	local perColumn = math.ceil(count / columns)
	page:SetWidth(PAD * 2 + columns * COLUMN + (columns - 1) * GAP)
	page.title:SetText(note.title)
	page.title:SetPoint("TOPLEFT", PAD, -PAD + (note.lead and 10 or 4))
	UI.settleText(page.lead, note.lead and note.lead:upper() or "")
	page.lead:SetShown(note.lead ~= nil)
	page.tour:SetShown(note.tour == true)
	local thanks = page.thanks
	thanks:SetShown(note.thanks ~= nil)
	if note.thanks then
		local left = columns > 1 and (columns - 1) * (COLUMN + GAP) or 0
		thanks:ClearAllPoints()
		thanks:SetPoint("BOTTOMLEFT", page.foot, "TOPLEFT", left, 14)
		thanks:SetPoint("RIGHT", page, "RIGHT", -PAD, 0)
		thanks.words:SetWidth(page:GetWidth() - PAD * 2 - left - THANKS_PAD * 2)
		UI.settleText(thanks.words, note.thanks[1])
		UI.settleText(thanks.where, note.thanks[2] or "")
	end
	page.foot:SetText(note.foot or FOOT)
	for _, tag in ipairs(page.tags) do tag:Hide() end
	wipe(page.columns)
	local last
	for i, line in ipairs(note.lines) do
		local column = math.floor((i - 1) / perColumn) + 1
		local parts = page.columns[column]
		if not parts then
			parts = {}
			page.columns[column] = parts
			last = nil
		end
		local r = row(page, i)
		r.name:ClearAllPoints()
		if last then
			r.name:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -12)
		else
			r.name:SetPoint("TOPLEFT", PAD + (column - 1) * (COLUMN + GAP), -(HEADER + 18))
		end
		r.name:SetText(line[1])
		r.words:SetText(line[2])
		r.name:Show()
		r.words:Show()
		local tagAfter = r.name
		for _, class in ipairs(line.classes or {}) do
			local key = index .. ":" .. i .. ":" .. class
			local tag = page.tags[key]
			if not tag then
				tag = WhatsNew.classTag(page, class)
				page.tags[key] = tag
				page.tags[#page.tags + 1] = tag
			end
			tag:ClearAllPoints()
			tag:SetPoint("LEFT", tagAfter, "RIGHT", tagAfter == r.name and 8 or 4, 0)
			tag:Show()
			tagAfter = tag
		end
		parts[#parts + 1], parts[#parts + 2] = r.name, r.words
		last = r.words
	end
	for i = count + 1, #page.rows do
		page.rows[i].name:Hide()
		page.rows[i].words:Hide()
	end
	page.earlier:SetShown(index < #NOTES)
	page.later:SetShown(index > 1)
	self:Fit()
end

function WhatsNew:Show()
	if InCombatLockdown() then
		Stoa:AfterCombat(function() WhatsNew:Show() end)
		return
	end
	if not self.page then self:Build() end
	self:Paint(1)
	self.page:Show()
	if Stoa.db then Stoa.db.newsSeen = NOTE.edition end
end

Stoa.commands.news = function() WhatsNew:Show() end

Stoa:On("STOA_READY", function()
	if not Stoa.db then return end
	-- A new install has nothing that's new to it.
	if Stoa.freshInstall then
		Stoa.db.newsSeen = NOTE.edition
		return
	end
	if Stoa.db.newsSeen == NOTE.edition then return end
	-- A character still to be welcomed gets the welcome page; the note
	-- waits for one that has been.
	if not (Stoa.char and Stoa.char.welcomed) then return end
	C_Timer.After(6, function()
		if Stoa.db.newsSeen == NOTE.edition then return end
		local welcome = Stoa.Welcome
		if welcome and welcome.Pending and welcome:Pending() then return end
		WhatsNew:Show()
	end)
end)
