# Changelog

Each release has a `## <version>` heading matching the `## Version:` line in `Stoa.toc`. The release workflow uses that section as the release notes, so a tag without one fails.

Pushing a tag such as `v1.0.1` runs `.github/workflows/release.yml`, which builds `Stoa-<version>.zip`, publishes a GitHub Release and uploads the same zip to CurseForge (project 1772375, newest WoW Forever game version) when the `CF_API_KEY` secret is set, and to Wago Addons when the `WAGO_API_TOKEN` secret is set.

## 2.3.7

- **Fixes**
  - The Halo's power arc and its number stayed mana blue for rage and energy: a later theme pass painted them blue again. They now keep red and yellow.
  - The console's power bar is captioned RAGE or ENERGY when that's what it shows (it always said MANA).

## 2.3.6

- Raid frames fit a 40-man raid for damage dealers and tanks. Their raid grid now steps with the raid, as a healer's does: the wide cards up to ten, compact cells up to twenty, and past twenty small cells in two blocks, groups 1-4 on top and 5-8 under them, one column per group. Forty players were an 8 by 5 wall of wide cards across the screen. `/stoa test raid40` previews it.
- Raid marks on compact and small raid cells sit on the cell's left edge, clear of the health number.

## 2.3.5

- Rage is red and energy yellow on the Halo, the console, the target's power line, party and watch cards and pet energy (they wore the theme's text and accent colours). Each colour vision mode has its own pair.
- **Fixes**
  - The combat bar under the Halo left out spells placed only on a stance's or form's own bar (a warrior's stances, a druid's forms, a rogue's stealth): it picked its buttons from the plain main bar. A stance switched mid-fight now brings its own spells too.

## 2.3.4

- **Pets** (Hunters, Warlocks)
  - In a fight your pet gets a plaque left of the Halo that mirrors the target's card: portrait, name, stance, what it's attacking, mood and health. It replaces the small ring.
  - The pet row works when clicked (it heard only the button's release, and the game acts on the press), right-click switches autocast, and each slot shows its key. The pet coin's feed click had the same fault.
  - While STOA's pet row is on, the game's own pet bar steps aside (Edit Mode's Pet Bar box only shows it while editing). New setting: Pet row in a fight.
- **Fixes**
  - Trainers: Train was blocked after the first purchase, and at a pet trainer from the start, by STOA's window dressing running inside the trainer's own update.
  - The character window's Pet page: its level line sits under the name and its experience bar clears the footer.
  - Raid frames show the game's dispel marks in a fight, as the party cards do. In a fight the game keeps debuffs from addons, so a raid cell could only name a debuff you can remove out of combat, and in a raid you saw none. Every raid layout gets the marks, for every spec that can dispel.

## 2.3.3

- **Fixes**
  - Shadow Word: Death's reach is a see-through dark stretch again on every bar, a touch lighter than before. 2.3.2 drew it solid black on enemies without DoT marks and hid it under them.

## 2.3.2

- **Fixes**
  - Shadow priests with Does It Die: where the DoT marks and Shadow Word: Death's reach met on a nameplate or the target bar, the two see-through stretches stacked into a dark block in the middle of the bar. Where the DoT marks show, Death's reach is now just its closing line.

## 2.3.1

- **Carbon, a second finish for Slate**: Settings > Look > Style > Finish. Soft keeps the soft shadow and the light along the top. Carbon draws every card like the target plaque, a near-solid slab: a fine hatch fading down its face, a groove inside the edge, rounded wells for its rows and a crisp ledge underneath. It needs a reload.
- **Collections**: the Toy Box count sits in the footer, and the Toy Box, Heirlooms and Appearances search runs the full width under the header, with Filter on its own row.
- **Fixes**
  - Raid and party cards could read 100 over an empty health bar, most often after a wipe, and a /reload didn't help. A bar that was empty or had just changed size now fills at once instead of gliding up from nothing, and the cards set every bar straight to its value once a second.

## 2.3.0

- **The card shelf**: the console's right side is now one row of cards in screen order, with no numbered slots. A STOA page (Ready, Journey, Company and the others) is one card wide and a meter window about one and a half, so an ultrawide screen holds four cards, or two meters and one card. Your old slots carry over as they were.
  - Out of a fight, hover a card's caption for its tools: the arrows move it left or right, and the cross takes it off. Click the caption to change what the card holds; picking something already on the shelf trades the two places, and picking something too wide offers to swap out the card it would push off.
  - Where there's room for another card, hovering the space left of your cards shows + Add with what fits. It only shows while you hover the shelf or have Settings > Console open.
  - A screen too narrow for the whole row leaves cards out from the left, and Settings names them.
  - Settings > Console > The console's right side shows the same row, with Move left, Move right and Take off, and + Add when there's room.
  - In Slate, the seams between joined cards are a dark line and a light line side by side.
- **Rider, one key for your mounts**: set it in the game's Keybindings under AddOns > STOA > Mount, or type `/stoa mount`.
  - Tap it for a random favourite you can ride here (a swimmer in water), never the same one twice running; tap again to get off. Shift + tap calls your everyday mount.
  - Hold it and your favourites open in a ring round the cursor. Let go over one to ride it, in the middle for a random one, or well off the ring to cancel. Shift as you let go makes that mount your everyday one, marked with a dot. `/stoa mount wheel` shows it.
  - Favourites are the mounts you star in the Mount Journal (right-click one there); with none starred, every mount you own takes part. Nothing can mount in a fight, so the key rests then.
  - While a mount is called, the medallion's ring fills in gold with its name and glows as it arrives. On the travel line, the quest you follow shows how long it is at your speed, and the zone how far the nearest flight master is.
  - Saving for riding: from level 30 until you've trained it, the Gold line in At a glance fills toward Apprentice Riding (100 gold at 40), then from 50 toward Journeyman (1,000 at 60). Hover it for a guess at how long at this session's pace; a small job says when you can go and train.
  - Settings > Comforts > Riding turns each part off.
- **Shadow Word: Death's reach** (priests): a faint dark stretch on the target bar and on the nameplates of enemies fighting you shows how far Death's smallest hit reaches. Once the health ends inside it, Death finishes the target and you take no backlash. The Death button on the combat bar rings while it will kill.
- **Priest and paladin kit**: in a fight, wells right of the Halo show what you can cure on yourself (a priest's Magic and Disease; a paladin's Magic, Poison and Disease) and, for a priest, a Magic buff on your enemy. Click a well to cast the cure. Priests also get the seconds left on their Power Word: Shield and on Weakened Soul beside the Halo's shield gauge.
- **School damage**: character sheet tiles can show one school's spell damage (Shadow damage, Fire damage and so on), and the upgrade line on tooltips counts gear with school damage for the classes that cast it.
- **Loot rolls**: with several rolls at once, only the nearest card lists everyone and the rest sum up in a line, so the cards no longer run off the top of the screen. Long lists fold past eight names.
- **More windows dressed**: the flight master's map; the ready check is centred.
- **Fixes**
  - The group finder's Search could be blocked ("Interface action failed") after a right-click menu had opened.
  - Using items could be blocked after visiting the bank. The backpack key opens every bag, the reagent bag included.
  - Menus no longer draw two backgrounds.
  - Tooltips no longer twitch, and Slate's padding and At a glance gutter are even.

## 2.2.1

- **Fixes**
  - Shadowform's form chip (Slate) could sit on top of the travel line's Open console button while mounted. It now always stays just left of your card, by the medallion, and steps away while the travel line is up, in every style.

## 2.2.0

- **Slate, a third style**: Settings > Look > Style now offers Slate next to Leather and Matte black. It's flat and modern, with rounded panels, one sans font for every word, and the full console split into separate cards. Two themes are made for it: Ember, with a warm orange accent, which Slate takes when you pick it, and Ice, with a pale frost one. Any other theme's accent works as its light too. It needs a reload. Slate, with Ember and the Ground line, is now how STOA starts on a new install; if you already use STOA, your look stays as it is, and a card shows all three looks once after you update, with yours marked, and the 2.2 note has a See the three looks button.
  - Your card on the console has the portrait in the middle, with health and mana on its wings. The resting target sits beside it as a twin, with its target as a line inside.
  - Party cards get a thin mana line and a role chip, and the target outline is quieter. Low health shows red, and the accent marks your target.
  - The chat rides in a card of its own on a mount or a flight, with its tabs kept.
  - At a glance, Ready and Journey line up on one pitch. Page dots sit at a card's top right, and the experience bar lights the card's edge, with the rested stretch dashed.
  - Windows, tooltips, menus, tick boxes, switches and tabs are all drawn flat, with soft shadows and one accent.
- **Health and power in a fight, four shapes**: Settings > Halo > Health and power in a fight picks how your own bars look in a fight. Arcs is the Halo you know. Ground line draws two straight bars on one line under you, swelling toward the medallion. Numbers first makes the numbers large, each over a tapered hairline. Side rail stands both bars upright on your left. All four work and look the same in every style. As health drops, each shape warms to amber and then red, and a big hit flashes the bar. Type `/stoa combat` to see them without a fight. Picking Slate switches the Halo to Ground line, unless you already chose a shape other than Arcs.
- **Leather and Matte brought up to Slate's standard**: tooled controls, one accent, and one font per job. Search fields are pressed in, tick boxes and the map's filters are dressed, and the game's own fonts are Inter in every style.
  - Your pet now has a docked block left of the medallion at rest in Leather and Matte, mirroring the target's. In a fight it becomes a companion ring on the Halo, in every style.
  - On the Leather console the shield sits before HEALTH and the class mark after MANA.
  - With a Slim console or none, your pet gets a card of its own at rest, centred over your action bars with the pet row on top of it, in every style. A click targets the pet (with Slim, it feeds it when it's hungry), and nothing sits on the small seal by your numbers any more. In a fight the ring by the Halo takes over.
- **Shadowform's own look** (priests): the medallion and the Halo's signature turn to pale ash, and black smoke breathes round them (on the Slim line, pale ash close round the small seal). Stepping in sends a wave of smoke along the console and briefly along the bars. A small form chip shifts you in and out with a click, and `/stoa bind` can now put a key on it. Settings > Classes > Forms turns either off.
- **Character sheet**: the stat tiles follow your role, with short words on narrow tiles, the full name in the tooltip, and a faint mark for each tile's kind (spell, melee, ranged or defence). Regen shows MP5. A hit cap gauge sits under the tiles, in line with the item level. It counts hit from your talents too: talents for every spell or attack (Precision) join the fill, and a school's own talent (Shadow Focus) continues it as a striped stretch in that school's colour, with the gauge then named for the school (SHADOW HIT). Its tooltip lists each talent and what it adds. Healers, who can't miss, get a regen gauge in its place: how much of your mana regen carries on while you cast.
- **More windows dressed**: Looking For Group (all three pages), the profession windows and their overview, the guild news filters, right-click and dropdown menus, and the character window's currency, statistics and honour pages now wear STOA's dress. Statistics reads as a tree.
- **Dispel marks**: party cards show the game's own dispel marks in a fight, larger and inside the card. The target shows one too, but only when it's someone you can help. Marks fade in and out rather than popping. `/stoa dispel` records what happened in a fight and prints it after.
- **Dungeon card**: click a boss to tick it off, and Next moves past one you skipped.
- **Travel line**: a Dismount button and an Open console button now sit in the middle of the travel line, above the faded action bars.
- **Chat with Prat or Chatter**: the chat now stays on the console when either is loaded, and STOA asks once whose look it should wear. Neither answer turns the other addon off. With STOA's look, the chat keeps STOA's font, line spacing, button rail, typing strip and quiet times, at the size the game keeps for each window, while Prat or Chatter keeps its own tools (its timestamps, copy, links and history). /stoa addons asks again.
- **Healers get more room under the Halo**: your cast bar and the missing-buff words now sit above the Halo's foot, so your party row or raid rows stand right under the line, clear of the console's cards at rest, with more space between them and the combat bar. A cast bar you moved yourself stays where you put it. `/stoa test raid` also redraws itself when you change spec.
- **Characters**: rows no longer name the realm, and a character noted under an old realm name is folded into its current self at login.
- **Fixes**
  - Numbers the game hides in a fight (aura counts and times, cooldown times, nameplate health) are no longer put through maths the game blocks, so they no longer cause errors.
  - After a loading screen, the console's cards draw their words again, so a cold start doesn't leave them blank.
  - Windows first opened in a fight are dressed at once when nothing inside is protected, and finish once the fight ends.
  - Bags answer bursts of events in one pass, so opening and looting is lighter.
  - Full bags offer plain white crafting materials (cloth, ore, herbs, leather) last, after food and drink, and ask twice. Better ones stay unless you marked them as junk.
  - Hunters: NO ASPECT no longer shows while an aspect is up.
  - Patch notes keep their bullet lists tight, so each dot sits beside its line.
  - The game's meter in a console slot fits five rows with no scroll bar, and its caption no longer shows over the meter's title.
  - `/stoa taint` keeps the taint log on, and reports note the game's unnamed "action failed" line.
  - Opening the guild window for a guild with no perks no longer causes an error about the page words at the top.
  - Nameplates in instances and the game's damage meter in a fight no longer cause a SetTextColor error: parts the game locks away are left alone until they are free again.
  - An enemy target no longer causes a "Dispel name mismatch" error from the game when one of your damage over time effects ends and another takes its place. The removable-debuff marks are only set up for a target you can help.

## 2.1.2

- **Outline the next press, your way**: Settings > Combat > Combat bar > Outline the next press is now a choice. STOA's order (the default) keeps STOA's priority, The game's suggestion outlines Forever's own pick instead, and Off never outlines a button.
- **Up-to-date next press for every spec**: STOA's order now follows Warcraft Tavern's current Forever guides for every damage and tank spec, with Forever's new spells. Warlocks get a list per tree (Banes, your last Curse, Wrack, Conflagrate, Incinerate, Demonic Brand), fire mages Pyroblast at 3 Heating Up and Scorch to 5 stacks, arcane Arcane Wrath, rogues their spec's builder and finishers (Mutilate, Venom, Hemorrhage, Shank, Death Mark), hunters Aimed Shot, Sniper Shot and hawks, shamans Lava Burst and instant Lightning Bolt on Maelstrom, warriors separate Arms, Fury and Protection lists, paladins Judgement first, Consecration and the Unsealed Wrath swap, and ferals the guide's Bite and Shifting Power thresholds. Heroic Strike is no longer outlined, since it doesn't use the global cooldown.
- **Next press in a fight**: the game hides cooldowns from addons in combat, so Mind Blast, Shadow Word: Death, Judgement and other cooldowns never read as ready and the outline fell back to the game's suggestion. STOA now times them from your own casts, with the length the game last showed out of combat.
- **Cooldowns page finds running profession cooldowns**: a transmute or Mooncloth cooldown that was started before STOA could see it (on an older version, or before a profile reset) now shows after the next login, not only after the next cast. Transmutes share one cooldown in the game, so they share one row named Transmute.
- **Cooldowns page headline**: the big line (1 ready, None ready) could stay unseen. Its small pulse is now drawn another way. It also runs the column's full width when there is no note beside it, so Nothing cooling is no longer cut off.
- **Welcome page, for healers**: with a healing spec picked, the roles step now says that your party cards cast on a click with their own bindings, what the click grid is, and where to change and move them.
- **Flight map**: the flight map was left in the game's own frame. STOA now dresses it when you open a flight master.
- **One-line tooltips**: a tooltip with only a title showed a sliver of the body under its header. A one-line tooltip is now all header.

## 2.1.1

- **Class colours on names**: a new choice on Settings > Look. As the theme sets (the default) keeps things as they were: Bone and the class themes colour names by class, while Tide, Graphite, Matte and the colour vision modes keep them in the text colour. Always and Never override the theme, on party and raid cards, the target, nameplates, tooltips, the threat list, meters and the roster.
- **Cooldowns page**: a cooldown with no name no longer takes a row, the hearthstone is no longer listed a second time as ready on your other characters, and the headline keeps its full strength. The page also stops adding to STOA's list of themed parts every few seconds.
- **Unit tooltips in a dungeon fight**: when the game hides which unit a tooltip is for, STOA now reads what the mouse is over instead of leaving the game's lines undressed.
- **`/stoa report` remembers blocked actions**: the last few times the game said an interface action failed because of an addon are kept past a reload, with the addon and the function it named, so the report still shows them afterwards.
- **Dungeon companion**: a boss the game names a little differently from the list (Handler Ashka for War Handler Ashka) is now ticked on its own row, not added as a second one. Bosses that end no encounter (Bossman Toof) are now also found dead as the fight ends from your party's targets and the nameplates in view, from the game's own boss-kill signal, and from the dungeon's lock where the game keeps one.
- **Chat while riding**: the chat no longer goes clear and turns into a short fading feed on the travel line. It stays your normal chat, standing above the line.
- **Two cast bars**: the game's own cast bar could come back beside STOA's after a fresh profile or an Edit Mode layout change. STOA now puts it away again whenever the game brings it back.
- **Halo sits higher**: the ring's default spot is 20 units higher, so your character stands in the middle of it instead of riding high. A Halo you have moved yourself stays where you put it.

## 2.1.0

- **No gold dividers on the action bar**: on STOA's own Edit Mode layout the game drew gold dividers between the main bar's buttons. They are hidden with the rest of the bar art.
- **Style, not Material**: the choice between Leather and Matte black is now called Style and sits first on the Look page, above Theme, with a description of everything it switches. It was tucked under More before. The Equipped tab on compare tooltips wears STOA's dark card.
- **Compare tooltips beside a chat link**: the Equipped tooltips that open beside an item you clicked in chat now wear STOA's dark card like every other tooltip, and that tooltip's close button is STOA's cross.
- **Moved windows stay put**: opening a second window (the spellbook beside the character sheet, say) no longer shows a window you have moved on the game's spot for an instant before it jumps back to yours.
- **Finding Full, Slim and None**: the two starting questions are now called Layout (Full, Slim or None, and everything around it) on Build your STOA and Setup, and say that None with Quiet is the Minimal layout. Console size is the first setting on the Console page. Choosing None there turns on the faint health and mana arcs, and Full or Slim turns them off again. In Matte black the Leather console switch is hidden, since it has nothing to switch.
- **Console pages breathe**: the lead line of each page (your role, your level, a page's headline) is a step smaller, and the space it gave up now sits between it and the line below.
- **Windows in Leather lose the stone rings**: the body of each window now sits a step below its header and footer, with a soft shadow at its edges, like the console's wells. The stone image is gone, which makes the addon about 4 MB lighter on disk. Matte black gets the same recess, a little tighter, under its grain. The setting is now Look > Depth in windows.
- **Full bags**: when the game says your inventory is full, a small card names the two or three least valuable stacks you carry, by what a vendor pays, and a click destroys one to make room. Grey junk comes first, then what you marked as junk, then plain white food and drink (health or mana back and nothing more); never food with a buff, elixirs, scrolls, quest items, spell reagents, gear, trade goods, tools or what you keep in Restock. Anything that isn't grey asks for a second click. Beside the loot window it also names a quest item that is waiting, or says when what's left isn't worth the room. STOA never destroys anything by itself. Settings > Comforts; `/stoa fullbags` previews the card.
- **A tip for quest items**: a new tip says how to hide a quest's item from beside your character (untrack the quest).
- **Keyring**: the money, the free-slot count and the Junk word no longer show on the keyring, and Shift and drag now moves it by itself; it keeps its own spot whichever bag window it opens in.
- **Changing the Company page**: the whole Company column is a button, and it lay over half of the caption you click to change the page. The caption now sits above it.
- **Away screen tips in full**: a long tip under the timer was cut off after two lines; it now has the room to finish.
- **Choosing the console's pages**: click a page's caption on the console (a small chevron shows under the mouse) for the list of what its slot can hold, out of a fight; an empty slot shows "Add a page" under the mouse. In Settings > Console the three dropdowns are now one picture: three wells for the slots and a tile for every page, with a line on what it shows.
- **Pages for level 60**: three new pages for the console's right side slots. Reputation leads with the standing that moved last, with two more under it. Cooldowns lists profession and item cooldowns of an hour or more across your characters, ready ones first, and its headline breathes when one comes up; the on-use trinkets you're wearing take any rows left over. This week lists what you're saved to and when it opens, with your alts on the last line. A page costs nothing until it is in a slot.
- **Loot rolls**: a new roll card opens in its place instead of starting at the bottom of the screen and jumping up, and the list of who chose what and the result card are larger and easier to read.
- **Arc styles show themselves**: Settings > Halo > Arc style is now a row of small pictures, each drawing its own arcs above its name, so you can see a style before choosing it.

## 2.0.0

- **Matte, a second look**: Settings > Look > Material switches STOA from Leather to Matte black, a plain dark design after moulded matte hardware. Off by default; leather stays as it is. It needs a reload.
  - The console is a matte shell with flat recesses for chat, At a glance, the bars and the pages, and a choice of grain (satin, soft, smooth or fine; soft, a hint of texture, is how it comes).
  - Windows, tooltips, tabs and dropdowns take a sharp 4 pixel corner and fine lines of light and shade instead of round corners and soft gloss.
  - Party cards and the target, tank watch, pet and target-of-target blocks are flat plates with the same corner; health bars are square-cut with their numbers beside them.
  - The target comes Compact or Full (Matte target size). Compact is a small block with a slim health line and a small skull beside it when the target is deadly; Full is the larger block with rank words (RARE, ELITE, BOSS) in colour above it.
  - A Matte nameplate style: a thin health line with a fine dark rim, the name never cut short, and casts as a thin line with the spell's icon and name under it. Matte picks it once; the other styles stay available.
  - The Game Menu's buttons are flat keys with a 2 pixel corner (in leather too).
- **A new setup**: the welcome page's Look step shows Leather and Matte side by side as small drawn pictures, with the theme, grain or ornament and colour vision under them.
  - Players already set up see a version 2 page once per account with both looks; Keep my setup changes nothing. `/stoa welcome update` shows it again.
  - How much is two answers: the console (Full, Slim or None) and everything around it (Standard or Quiet). Settings > Setup asks the same two; Classic feel and Same as Designer are under Other starting sets and `/stoa preset`.
  - Quiet now also makes the target and party thin strips that fade out of combat, and folds the click grid for healers (hidden for everyone else).
  - A new Target and frames step: target (Compact, Full or Words only), party cards or strips, stay or fade out of combat, nameplate style and text size.
- On a mount or a flight the chat comes back when you open the chat box and stays for 12 seconds after, and the feed shows messages from every chat window, not only the first.
- Columns in the guild window and scroll bar rails are divided by the console's seam instead of a white line.
- Matte keeps its white accent under the colour vision settings.
- Fixed: a selected button could show its border only after the mouse had been over it.
- **The console's right side in slots**: Settings > Console has three slots, left to right. Each holds Ready, Journey or Company, one of the game's damage meter windows (Meter 1 to 3), a Details window (Details 1 or 2) or nothing. Choosing something another slot holds swaps the two. The full console only.
- **Details in a slot**: a Details window in a slot loses its backdrop, header art, icon and status bar. Its title sits on the line of the pages' headings with the same hairline under it, its buttons show only under the mouse, and its rows are STOA's type over quiet one-colour bars with the class in the name. Taking it out of the slot puts its skin back.
- **The game's meter in a slot**: one of the game's own damage meter windows in a slot is cut down the same way. Its title is in STOA's quiet type on the line of the pages' headings with the hairline under it, its buttons show only under the mouse, the rows lose their icons and start at the slot's edge, and every bar is one faint colour with the class in the name. Out of a slot it floats as before.
- **Matte window headers lose their sheen**: on Matte a window's header is the same flat moulded surface as the rest, with only a trace of light along its top. Leather keeps its sheen.
- **Settings**: a wider row of choices (Matte grain, Arc style) sits at the right edge like every other control, beside its name when there is room. Ornament is tucked under Material and shows only on Leather, where it does something.
- **Visor arcs flatter**: the Halo's Visor arc style bows about half as much and is a fifth shorter, like marks on a wide curved pane.
- **Gauge arcs redrawn**: the Halo's Gauge arc style is now the square one, a straight slim bar standing inside a faint square bracket.
- **Guild member panel**: the panel that opens beside the guild window when you pick a member has the same room on its right as on its left, and stands clear of the window instead of overlapping its edge.
- **Menu and bags as words**: the game menu and the bag row rest unseen behind two words on the console's edge, MENU and BAGS, and open in the word's place while the mouse is over it, so the hand only moves across to its button. A click on BAGS opens the bags. In a fight the words dim. With a window docked in a slot the rows hold their place instead of dropping onto it.
- **Leather polish**:
  - The target can be Compact on Leather too (Settings > Target size, and the welcome page's Target and frames step). Leather starts Full, Matte starts Compact, and each look remembers its own.
  - The Leather target says RARE, ELITE or BOSS in colour and no longer says HOSTILE, as the red bar already does.
  - The STOA nameplate style never cuts a name short and shows a cast as a thin line with the spell's icon and name under it, as the Matte style does.
- **Halo arc styles**: Tube, Gauge, Line, Blade or Visor for the two arcs (Settings > Halo). Tube, a bright line on a wide faint band, is the new look: new installs start on it and everyone on Line is moved to it once with this update. Line is still in the list.
- Elite, rare and boss tooltips carry one outline in the rank's colour instead of two, and hostile names are a lighter red that reads on the header.
- The map's breadcrumbs start at the left edge.
- Fixed: the map showed a second, lighter border around its header.
- Fixed: a click near Player vs Player on the character window could fold the window to its narrow size.
- Fixed: quest turn-in text could stay in the parchment's dark brown after a quest had been open in the map's quest log.
- Quest items at hand: taking a quest off the tracker also takes its item off the row beside your character, and tracking it again brings it back. If you track no quests at all, every quest's item shows as before.
- Fixed: on the Matte console the Journey page's last line could run past the bottom of its well. Its rows stand a little closer, one line shows under the pace (the quest before the trainer), and the pace numbers start at the left until the chart has a line to draw.
- Nameplates: your target's plate is now marked by a soft glow as STOA comes, where it was a bone edge. New installs only: anyone who already runs STOA keeps what they have. Settings > Nameplates > Mark your target's plate has Edge and Arrows as before.

## 1.6.1

- **Loot rolls up off the bars**: the Need, Greed and Pass cards stack from their own spot, right of the middle of the screen, instead of over your action bars. Move them in unlock mode (Loot rolls). Under each card a list shows everyone in the group, one name a line in class colours, with what they chose (Need, Greed, Pass or still choosing). Once your own card goes, a small card keeps the same list with each roll, then the winner, for 6 seconds. `/stoa rolls` shows two samples; Settings > Loot turns it off.
- **Heals halved**: for healers, when Mortal Strike (from a player or a monster) or Mortal Wound is on someone, red stripes fill the empty end of their health bar on the tank watch and the party cards, and the watch says HEALS HALF (a tag says it on the cards). Blizzard leaves these debuffs readable in a fight, so it works in combat. `/stoa test` shows it on the sample tank.
- Buff and debuff timers at the top of the screen are a shade brighter and sit on a small dark plate under each icon, so they stay readable over sand, snow and bright sky.
- The Halo's cast bar and its label sit on a soft dark haze, so the gold line shows over bright ground too. Over dark ground the haze can't be seen.
- Chat on the console: when the console folds for a fight or a ride, a dark plate stands in for the leather behind the chat, so it stays readable over bright ground. On a ride or a flight the plate hides with the chat and comes back while you type.
- Fixed: after some fights the chat could stay at the game's own size, which left the buttons beside it standing above the chat until a reload.
- Fixed: the Dressing Room's item list lost its dark ground the second time the window opened.
- Fixed: the Halo's timer coins used fixed base lengths when the game hid a DoT's time in a fight, so talents that make them last longer (Improved Shadow Word: Pain, for one) were ignored and the coin ran out early. Coins now take the length from the spell itself, talents included, and from the aura whenever the game shows it.
- Fixed: gear with stats your role doesn't use (strength on a priest) was called an upgrade when its item level was higher. It now reads "Nothing for Ranged DPS, below your neck".
- Dressing Room: the custom set field, Save and the item list switch are dressed and sit in one tidy row over the model.
- `/stoa report` has a Chat line with the chat's size and place.
- **Friends window dressed**: Forever's friends window (the newer one with its tabs down the right side) takes STOA's dress like the other windows: dark panel and header, its side tabs as dark tiles with an accent bar on the open one, the Battle.net bar's metal strip and the gold rules gone, and Add New Friend as a dark key. The ignore list beside it is dressed too. The friend cards stay as Blizzard draws them.
- **Dropdown menus dressed**: every dropdown and right-click menu (the minimap's tracking list, the friends status, the chat and unit menus) opens on the same dark card as STOA's tooltips instead of Blizzard's gold-edged box. Submenus too, and the right-click menus on unit frames (the target's, the party's). Inside, the line under the mouse gets a faint light instead of the gold glow, ticks and radio marks are in the accent, and the submenu arrows are quiet.
- The newer red buttons (three-part ones such as Add New Friend) are dressed as dark keys like the rest.
- Window keys (Invite Member, Add New Friend, Apply and the like) have a little depth: a soft dark shadow under each key. Pressed, the key sinks onto it.
- Talents and spellbook: the search field is a dark rounded field whose edge lights while you type, and the talents' search options arrow is a dark key with a quiet chevron instead of the yellow button.
- Guild & Communities: its minimise button is a quiet minus like the map's, not a red button.
- **Guild window, bigger and tidier**: Guild & Communities opens at 1100 by 640 instead of 814 by 426, so the chat and member list get far more room. The header carries your guild's (or community's) name with who is online under it, and Chat, Roster, Perks and Info are words along its right side instead of icon tabs hanging off the window. The message of the day has its own row above the chat and roster. Minimised, the window keeps the game's small size.
- Fixed: on the guild Roster page the view dropdown sat hidden up in the header and took the clicks off the page words (only their top edge worked), and Show Offline Members sat over the message of the day. The roster now starts below the message row, with Show Offline Members and the dressed view dropdown on one line above the column heads.
- **Guild Info page dressed**: the message of the day, guild information and news sit on dark wells instead of parchment in three even columns (the guild information has the middle one to itself, and the message of the day runs the full height of the first), with STOA's small headings and thin scroll bars. The message of the day row under the header no longer repeats on the Info page.
- **Loot window dressed**: STOA's dark card with the title in the serif over a fine line, each item on a dark tile with a short bar in its quality colour, a faint light under the mouse, and the thin scroll bar.
- **Guild window polish**: the guild name and who is online sit on one line in the header, split by a fine rule. The scroll bars in the club list, chat and member list are thin quiet pills that light under the mouse (no gold arrows). The open club gets a lifted tile with a short accent bar instead of a bright outline, and the Join or Create tile's green plus goes quiet. The member card that opens from the roster is now a STOA card with quiet labels, dark note boxes and STOA buttons.
- Fixed: the guild page words could only be clicked on their top half (the game's title strip sat over them), and the underline could stay on a page you had left. The window's content also sits a little lower under the header, and the stray yellow "35/113 Online" count is gone (the header shows it).
- **Guild window inside**: the blue stone club list is a dark column with each club on a dark rounded tile, the chat sits in a dark well with a dark typing field, the Guild channel dropdown is a dark field, and the member list is a dark column without the bevelled bars. The chat now starts right under the channel dropdown (the voice headset at the end of that row), the member list starts level with the dropdown, and the club list starts right under the header, so the empty bands are gone. The page words in the header now light only for the page that is open.
- **Switch layout from Ready**: click your role under Ready on the console (Healer, Ranged DPS...) and a small card lists STOA's four layouts: Tank, Healer, Melee DPS and Ranged DPS. Click one and this spec uses it from then on, the same as Settings > Roles. Once you have dual spec, your other talent spec sits below them with its tree split: click it to switch spec (the game's short cast, not in combat). Open talents goes to the talent window.
- Releases now go to Wago Addons as well as CurseForge.

## 1.6.0

- **Player notes**: write a line about someone you played with, so you remember the good groups and the bad ones. Right-click a player (target, party card, a name in chat) and choose "STOA note", or type `/stoa note Name` (`/stoa note` alone takes your target). Pick Good, Bad or Just a note, type one line, press Enter.
- The note comes back where it matters: on the player's tooltip, as a small diamond on the corner of their party card, under their whisper on the whisper card, at the start of what they say in the world's channels, say, yell and whispers (not guild, party or raid chat), and as one chat line only you see when they join your group. A filled diamond is good, a hollow one bad, a small one a plain note, so the kind never rests on colour.
- **People**: a new tab in the Characters window (`/stoa people`) lists everyone you've noted, newest first, with Good, Bad and Notes filters and a search over names and notes. Click a row to edit, right-click to remove.
- Notes are shared by every character on the account. Settings > Comforts has the switch, and one each for the chat mark and the group line.
- **Tooltips, who it is on one line**: a player's tooltip reads "33 Gnome Mage" with the class in its colour, in place of three grey lines; "(Player)" and your own faction are gone, and the other faction joins the line in red. Mobs, NPCs and pets read the same way ("20 Humanoid", then how hard they are), a guild or an NPC's title sits quiet in angle brackets under the name, and STOA's own lines (your note, target, casting, threat) start under a thin rule.
- Tooltips: a player's item level sits at the right of that line behind a small sword mark and no longer takes a row, so the tooltip doesn't grow when the number arrives.
- Character sheet: your item level heads the stats column, large, under its own gold heading, where players expect to find it. It no longer sits in the header beside your level.
- Target plaque: docked on the console, a long top line (level, rank and creature type) no longer runs under HOSTILE. The level is shown as a number alone, as on tooltips.
- The flight map wears STOA's header, close button and edge. The map and its flight points are the game's.
- **Quick start**: settings open on a new "Build your STOA" page: pick a starting set, then switch each piece of STOA on or off (console, Halo, party cards, nameplates, bags and the rest). Each says in a line what you get, what comes back when it's off, and which page holds its finer settings.
- **Simpler settings**: every settings page opens on its few everyday settings, with the rest one click away under More. Search still finds everything. An opened More stays open.
- **Only what applies to you**: pet settings show for hunters and warlocks, mana settings for classes with mana, form mana for druids, and DoT marks only with DoesItDie loaded.
- **What I've changed**: a new settings page lists every switch and choice that isn't as STOA comes. Right-click a setting, there or on any page, to put it back.
- Fewer switches: 23 settings that followed another, or that nobody needs to turn off, left the pages. Search still finds them and none of your choices changed. The console's mana marks follow the Halo's switches, "Restyle Blizzard windows" covers every window, three chat switches became "STOA's chat look", duel and drunk lines became "Hide chat noise", and duels are one choice: Never, Strangers or Everyone.
- **A free right side**: Settings > Console > "Leave the console's right side free" hides the Ready, Journey and Company pages together, so the leather right of the action bars is yours for another window, such as a damage meter from another addon. Off unless you turn it on.
- **Earlier notes**: the what's-new window keeps the last five notes. Earlier and Later in its foot page through them, and each release has a short note of its own again.
- Fixed: choosing STOA's damage meter over EllesmereUI's left no meter at all. EllesmereUI switches the game's own meter off and only puts it back while it runs; STOA now turns it back on at the next login after you pick STOA's.
- Fixed: bags could come back as separate bags after STOA's bags were switched off for another bag addon and later on again. STOA now sets its one-bag choice again when its bags return.
- `/stoa restore` and `/stoa editmode back` return to the Edit Mode layout you had before STOA's.
- Lighter at rest: the class mark's timer only runs while a timed mark is counting down.
- Moving frames: the bar's hint has its own lines instead of running into the title.
- Moving frames: the Halo's box now says "shows in a fight", since the Halo is hidden out of combat and could look as if moving it made it vanish.
- **Nameplates**: every plate now has the same bar, with rounded ends inside its dark track. A plate seen for the first time used to get a flat square bar that filled the track edge to edge, until the game next laid it out.
- Fixed: levelling up in a fight could leave the game's menu and bag rows standing at the bottom of the screen until the fight ended. They now go straight back to the console when the game allows it.

## 1.5.2

- **Fit EllesmereUI to the console**: one click in Settings > Other addons (or `/stoa fit`) places EllesmereUI's chat on the console's left page and its damage meter top left, where STOA keeps its own. It writes only those two positions into EllesmereUI's settings and reloads; `/stoa fit undo` puts them back. The chat keeps its own size; drag its corner narrower if it covers At a glance. The page that asks which addon does which offers it as a row when EllesmereUI's chat is kept, so it happens in the same reload.
- EllesmereUI: STOA now recognises EllesmereUI's modules (action bars, bags, chat, nameplates, minimap, raid frames, unit frames, damage meters, quest tracker and Blizzard skin) and asks which of the two you want for each part, on the same page as for Daylight UI. Until you choose, STOA's part steps aside. Keeping EllesmereUI's unit frames keeps STOA's target plaque away. EllesmereUI's own first-time pages (its addon picker and its look) come first; STOA asks once they're done.
- EllesmereUI's Cooldown Manager gets a row on the same page: keep its icon rows, or switch it off and leave cooldowns to the Halo.
- EllesmereUI's AuraBuff Reminders is asked about too: keep its missing-buff icons and STOA's own row left of the Halo steps aside, or use STOA's and it is switched off.
- Fixed: with another addon's chat kept, the console still re-sized and re-placed the chat window whenever its pages were laid out, which could undo the size you gave it.
- Other addons: a "Keep theirs" answer now belongs to the addons it was given for. If a different addon turns up for the same job later (EllesmereUI's bags after Bagnon's, say), STOA asks again and no longer keeps the newcomer unasked.
- Console: the notes page loses its "Notes" heading and its "Nothing to note" line. It stays blank until there is something to say.
- What's new: the note carries the 1.5 lines beside 1.5.1's again, with two for EllesmereUI on top.

## 1.5.1

- Daylight UI: STOA now recognises Daylight UI's modules (bags, nameplates, chat, tooltips, action bars, unit frames, window skins, buffs, quest tracker and info panel) and asks which of the two you want for each part, as it does for Bagnon or Plater. Until you choose, STOA's part steps aside. /stoa addons asks again.
- One page for several addons: when more than one part is shared with other addons (Daylight UI can bring ten), STOA asks about all of them on one page, a row for each with Keep theirs and Use STOA's, instead of one question after another.
- Other addons in Settings: Settings > Setup > Other addons lists each part another addon is doing too, with Keep theirs or Use STOA's, so a choice made or missed at login can be changed later.
- Chat with another chat addon: when you keep another addon's chat (Daylight UI, Prat, Chattynator, Glass, Chatter), STOA no longer holds the chat in the console or draws its own tabs over it, and its chat comforts step aside too. The console's notes page takes that room. If the chat would lie across the console, STOA stands it just above the console's edge.
- Daylight UI's chat in the console: when you keep Daylight UI's chat and STOA's "chat in the console" setting is on, Daylight's chat panel is docked on the console's left page, sized to fit, with its tab row standing on the console's top edge. Daylight's own saved position and size are left untouched and return if you turn the setting off. On the slim console it stands above the line.
- Daylight UI's character window: with both addons dressing the character window the names were drawn twice. STOA now asks which of the two you want; choosing STOA's switches Daylight UI's character window off in Daylight's own settings, not the whole addon.
- Daylight UI's Edit Mode layout: when it is the active layout while STOA's console and action bars are in use, STOA says so at login and names the command that switches to its own layout (/stoa editmode). It never switches by itself.
- Daylight UI's small helpers: where Daylight UI's quality-of-life module has a helper switched on that STOA has too (faster looting, the loot feed, accepting and handing in quests, one-option gossip, the far camera, quest item sparkles, hiding red error text, the away screen), STOA's copy waits, as it does beside Leatrix Plus. /stoa addons lists who has which job.
- Target plaque with other unit frames: when you keep Daylight UI's or Shadowed Unit Frames' unit frames, STOA's target plaque stays away, so the target isn't shown twice.
- Daylight UI's pieces and the console: STOA tells Daylight UI how tall the console is, so Daylight's chat, meters and bars start above it instead of under it. Pieces you placed by hand in Daylight UI stay where you put them.
- Classic feel: the preset now also hands the spellbook, talents and experience bar back to Blizzard, as it already did for windows, bags, the character sheet, tooltips and nameplates. Its note in Settings said the opposite of what it does and is corrected.

## 1.5.0

- Raid target marks: a skull, cross, star or any other mark shows at the right end of the name on the target plaque, and on the top right corner of party and raid cards for marked group members.
- Group cards: a dead member's card says RES while someone is raising them, and a card says SUMMON while a summon waits on that player's answer.
- Loot rolls: the need, greed and pass cards sit on a STOA card with the item's name in STOA's lettering and a thin accent timer.
- Other languages: on a client that isn't English, STOA now finds paladin seals and Judgements, shields, Eclipse, Hot Streak, Demonic Sacrifice, undead and demon targets, zone level ranges on the map and herb nodes on tooltips by the game's own IDs instead of English names. Ore veins, the dungeon companion's lists and STOA's own words are English still.
- Console: the leather grain is drawn one texture pixel to one screen pixel, so it stays crisp at any UI scale.
- Lighter in groups: STOA listens only to the units it draws (you, your target, your party) instead of every unit in a raid, the loot feed and the Tally page rest while nothing is showing, and timer bars write their text once a second.
- /stoa test shows sample raid marks and the RES and SUMMON words.
- Combat rows: with three rows of bars under a ten-player grid, the folded console's seal fades out of the way instead of sitting under them.
- Travel line: your followed quest shows on a flight too.
- Fixes: no more "arithmetic on a secret number" error from the mana bar in a Slim fight; the AddOn List's bottom buttons lose their red centres.
- Housekeeping: an unused texture and leftover code removed, and every pull request is now linted and load-tested for all nine classes (and once as a German client) before it can merge.

## 1.4.5

- Whisper card: a whisper brings up a small card just above the chat tabs with who it's from (in their class colour) and the start of what they said. Click to answer, right-click to put it away; it fades on its own and waits while the mouse is on it. More from the same person adds a count, and a second person makes it "Multiple people are whispering you". Settings > Comforts turns it off; /stoa whisper shows a sample.
- Dungeon companion: knows Forever's nine new dungeons (Hall of Thanes, Ruins of Lordaeron, Excavation Site: Wetlands, City of Dalaran, The Drowned City, Krol'Dok Stronghold, Alcaz Island Prison, Blackmaw Hold and Shaper's Terrace) and their bosses. A boss the game doesn't count as an encounter (such as Highland Horror) is ticked off when you target or point at its corpse, and a kill the list doesn't name still shows.
- Quest timers: a timed quest shows in a small STOA card beside the quest list's heading, counting down, in place of the game's box that covered the list.
- Quest list: quests that would run down over the console, the menu or the bags fade out instead of overlapping them.
- Fixes: no more "Auras cannot be accessed when secret while tainted by Stoa" error in dungeon fights (STOA no longer resizes the quest list); a target's name in a dungeon fight stays inside the tooltip.

## 1.4.1

- Shield gauge: a new shield in a fight now shows full straight away. Before, the gauge could keep a reading taken as the last shield broke and show the new one empty.
- Console light from the time of day is much subtler: the sky now tints the gold by a third at most, so it stays gold at night.

## 1.4.0

- Riding: on a mount or a flight, out of a fight, the console folds to a slim travel line with your speed, the zone and how far your followed quest is. Chat steps back to a short fading feed and the action bars fade. Comforts: get off your mount to cast, and get off at the flight master. Settings > Console turns it off; /stoa ride previews it.
- Tips: when there are no small jobs, the console's Ready line shows a short tip about something STOA does that's easy to miss. Hover for the whole tip, click to open its setting, right-click once you've got it. The away screen shows them in turn; /stoa tips brings back the ones you've marked.
- Tank watch: the watch frame now wears the same plaque as the target, with its portrait medallion, rounded health bar with percent and amount, shield, power line and level.
- Target plaque: a player's caption names their race and class.
- Trainer window: the skill bar has its own full-width row under the header, and the list and skill step move down with it. The window is dressed whenever a trainer opens.
- Spellbook list: an All ranks word shows every rank of each spell, and the detail line (rank, cost, cast) always keeps its muted colour.
- Dungeon companion: finds dungeons by Forever's own names (such as the Stormwind Stockade) and lists the quests the log files under the dungeon's name.
- Experience bar: rested shows in plain blue, and only quests ready to hand in count as finished.
- Character window: keeps its size and header tabs when first opened in a fight.
- Fixes: the console's gold no longer turns silver after a fight or a flight; theme colours paint as soon as a part is made.

## 1.3.0

- Characters window (/stoa alts, or Settings > Your characters): every character you've played with STOA in one list with level, place, gold, rest, lockouts and item level. Search finds an item in any character's bags or bank, and clicking a character shows their model and gear, each item in its quality colour.
- Bags: typing in the bag search also says which of your other characters hold a match ("Also on ..."), and Show opens the search in the Characters window.
- Dungeon companion: inside a five-player dungeon, out of a fight, a card where the quest list sits shows the bosses (ticked off as they fall, by wing where a dungeon has them) and your quests for it. It can be a slim line over the console instead. /stoa companion and part of a name previews it.
- Session recap: while the game counts down to logging out, a card shows time played, levels, experience an hour, gold, quests, deaths and your best find. /stoa recap shows it any time, and the away screen can show a short version.
- Talent planner: a panel beside the talents to plan a build point by point for levels you haven't reached, with named plans per class, share strings and Make game loadout. A Talent planner word on the talent window opens and closes it. STOA never spends a point for you.
- Small jobs: the console's Ready column gathers a missing self-buff, gear about to break, talent points to spend, new spells not on a bar, restock items short and an emptied slot into one line, listed on hover. Right-click clears the new spells.
- Console light from the time of day: the gold catches the sky from above as the game's clock turns (rose at dawn, your colour at midday, amber at dusk, moonlit blue at night) with a faint glass reflection on your portrait. Settings > Console turns it off; /stoa daylight 23 previews an hour.
- Motion: STOA's own windows, settings, menus and cards rise and fade in swiftly. Blizzard's windows are left as they are.
- Trainer window: a slim skill bar, quiet rows with a soft highlight, and Settings as a word in the footer beside Train.
- Experience bar: rested shows as fine blue stripes over the finished-quests stretch instead of vanishing behind it.
- Books and letters: the words read in STOA's text colour, with the page turns in a row along the foot.
- Combat bar: stays up with the rest of the combat look and leaves half a second before the calm ends.
- Gold an hour and loot value on the console survive a /reload.
- RestedXP guide: pale check boxes with an accent tick.
- Your surname shows beside your name on the session recap, the away screen and the Characters window's side panel.
- Fixes: hover washes no longer flash solid white; the READY heading no longer goes blank after a loading screen; the settings page you're on is no longer a white row in the list.

## 1.2.0

- Console medallion: the shield and your class mark sit in the Halo's order, shield on the left, mark (Inner Fire's flame and the others) on the right.
- Spellbook list, redone: two-line rows (name, then rank, cost and cast time), Next at and Train now as pills, a count beside each school, passives last, and STOA's own school words and search across the top in List view (Blizzard's fade out under them and come back for Pages). The priest's Shadow Magic reads Shadow. Pages view headings lose the parchment smudge and red divider.
- Console: faint gold dividers with a small diamond between chat, At a glance, the action bars and the pages, with a switch in Settings > Console.
- Talents: more room between each tree's name, its bar and the next-row line, and the Primary, search and Unspent row sits a little lower.
- Tabs inside windows (macros and others) no longer get the button dress; the profession tabs are dark tiles with their icons whole and a gold edge on the open one; Appearances' Items tab is a word, and it, the search and Filter sit lower; the AddOn List's top row sits clear of the header.
- Target of target, docked: its straight gold line and its curve meet without a bump.
- Macros: the icon grid's stone slots are dark STOA wells. What's new: the finished-quests line says deeper gold (it changed from pale), and the windows line covers their insides.
- Map: the zone's level range sits right after the title instead of past the window's edge, and the close and maximise buttons are quiet STOA glyphs, centred in the header and set in from the right.
- Collections: the count pill (Total Mounts, Total Pets, Total Toys) sits in the bottom right of the window on every page, and the mount scene and toy page lose their painted backdrops and gilded corners.
- Inside the newly dressed windows: Blizzard's insets, card backdrops and the pet card's painted scene are gone (dark STOA wells instead), the dressing room's item list is a STOA panel, the inbox parchment is gone, AddOn List buttons are dressed, Macros has a proper title and word tabs, and the collections side tabs keep their icons.
- What's new: past five lines the note splits into two columns side by side, and it names the newly dressed windows.
- No error on login from the newly dressed windows: STOA passes by the game's own locked frames inside them.
- More windows in STOA's dress: bank, guild bank (edge only), trade, professions and the professions book, dressing room, books and letters, macros, collections, the adventure guide, the stable, tabard, petitions and guild charters, gem sockets, the clock, chat channels, the addon list and click bindings.
- Windows with a raised header (character, spellbook and talents, and others): Shift-dragging the top half of the header moves the window again. The strip sits above the window's own edge, so clicks there went through to the world; the window's clickable area now covers it, and the raised talents page no longer catches them either.
- Character window: your name and the level line sit closer together, the pair centred in the header (the close cross stays level with the name).
- Talents: the window shortens while the talents show, so they rise into the empty band under the title (Blizzard's spec art used to sit there), and it takes its height back for the spellbook. The spec's Activate button moves into the row with the search. Window headers are a shade lighter.
- Window headers lose their faint brown tint: the dark plate across the top is the same neutral as the rest of STOA.
- Talents: Primary and Secondary, the search and your unspent points share one row just above the cards, lined up with their edges, and the window's stone rings really stay off the talents page now.
- Talents, closer to the mock-up: the cards are all one width and fill the window, the tree's name sits top left with its points top right, the bar toward the next row runs the card's width with its line beneath, every row has a hairline along its top, and the window's stone rings stay off the talents page.
- Talents: each card now wraps its own tree (they sat off to the left, the first one past the window's edge), the tree's name and points sit in the card's middle, and a card no longer trails lines down the screen.
- Character sheet from the console and At a glance: clicking Gear or a stat opens the sheet again (the secure cover took only the mouse release, and the game acts on the press).
- Clicking Gear under Ready on the console opens the character sheet through the game's own Character button, so it no longer raises the "secret number" error on the player frame.
- Window headers: the lighter top half of the header runs to the window's left and right edges, not 8 pixels short of them, and follows the rounded top corners.
- Character window: opening it no longer raises an error about the player frame's health text ("secret number"). The stats keep Blizzard's own order for now; putting your role's stats first tainted Blizzard's code.
- Map: the top of its header is solid like the rest; the raised strip let the world show through.
- The quest list stays folded through a fight: a kill or loot counted toward a quest no longer opens it again.
- Bags: the Grid / Sections word in the combined bag's header works; the bag's title strip (and Blizzard's invisible bag-menu button on it) sat above the header words and caught their clicks. Sort, Junk and Grid / Sections each name what they do on hover.
- The experience bar's finished-quests stretch is a solid deeper gold, so it no longer mixes with the blue rested stretch into a washed-out grey.
- Character sheet, STOA's layout (on by default, Settings > Dress): the sheet grows wider and lays your gear out in two columns down the sides, each item's name in its quality colour with its item level and WORN or BROKEN beside the slot (empty slots say which they are); the weapons sit in a row under the model with their names, and the model keeps Blizzard's size in the middle so it isn't zoomed in; the stats lose Blizzard's stone and lines for STOA's type, quiet labels, light numbers and gold headings on a quiet column; the window's tabs are words along the header, gold under the one you're on, and the window keeps one size on every tab (reputation, skills and the rest fill the same wider page); and a footer shows your durability and how many pieces need repair. The slots are still Blizzard's own buttons, so dragging, swapping, tooltips and gear sets work as before; they are moved out of combat only. Off keeps Blizzard's layout, dressed as before.
- Talents, STOA's look (on by default, Settings > Dress > STOA's talents): the painted spec art, rings and borders go; each tree shows its name and points spent as words (the busiest tree in the accent), each tree sits on its own dark card with a band for every row of talents (labelled 0, 5, 10 and so on; rows you have reached are a touch lighter) and a thin bar under the name filling toward the next row ("1 more to open row 5"), Primary and Secondary become words, points left sit in the display face, and "Changes wait for Apply" shows by Apply while placed points are still a preview. (Opening the spellbook no longer stops on an error from the talent tabs.)
- Spellbook: the To train and List / Pages words sit in the window's header band, clear of the school tabs. Talents: Primary and Secondary are plain words again, not boxed buttons. Character window: the word for the page you're on is lit on every tab (Skills was never lit), and hovering a word no longer pops up its name. On Reputation, Skills, PvP, Currency and Statistics the title sits level with the tab words. With the equipment manager open, the item names step aside for the small arrow beside each slot. The panel behind the model is one even shade: Blizzard's dark race overlay no longer comes back behind it.
- Your shield and class marks are repainted in heavier, bevelled Warcraft metal: the shield, Inner Fire's flame, Battle Shout's horn, Slice and Dice's dagger, the paladin seal's cross and the shaman shield's orb.
- Bag sections (one combined bag, on by default): the bag sorts its slots into sections, each with its label and count: new since you last looked, consumables, trade goods, quest, equipment, other, junk (grey or marked) and empty slots. A Grid word in the header switches back to the game's one grid in bag order, and Sections switches again; Settings > Bags has the same choice. Blizzard's item buttons stay, only their places change, and the reagent section and footer stay below.
- Spellbook list view (STOA's spellbook on): the book opens as one scrolling list of every spell you know, grouped by school, each at its best rank with what it costs, its cast time and when its next rank comes ("Train now" in the accent when your trainer has it). Blizzard's search box narrows the list. Click a spell to cast it, drag it to a bar, Shift-click to link it. A word on the book's top row switches to Blizzard's pages and back, and the choice is kept. In the compact one-page book the cost and cast columns step aside so names keep room. The list fills out of combat; opened in a fight, it catches up when the fight ends.
- Spellbook, STOA's look (on by default, Settings > Dress): the book loses its parchment pages, top bar and bookmark for the window's dark panel, spell names take STOA's type (light names, quiet ranks and Passive, "Available at level" in the accent), and a To train word left of the search, with the count waiting at your trainer, opens STOA's training page docked beside the book (it closes with the book; drag it to set it free). The spell buttons are Blizzard's own, so dragging to bars, casting and tooltips work as before.
- Windows STOA dresses are solid now: at 96% a name or light behind one showed through faintly.
- Character sheet, more of STOA's layout: the stats column's pages (stats, equipment sets, titles and your pet) are words along the footer's right in place of Blizzard's icon tabs, and the column starts right under the header; the stats put your role's block first (Defence for a tank, Weapons for melee and hunters, the block with spell power for healers and casters); the ranged slot (wand, bow, thrown) shows its name and item level like the others; and on the other tabs the side panel's title (a skill, a faction, your PvP rank) starts under the header instead of running into the tab words.
- Target plaque: the health bar is red again on a hostile target at full health (a theme pass was turning it back to the health colour), and the percent sign sits right after the number.
- Target plaque restyled: the portrait is a round medallion in a gold ring breaking the plaque's right edge, with the level on a badge at its foot; a slim rounded health bar carries the percent and the health; a fine line under it shows the target's mana, rage or energy; and the target's cast shows as a small bar with the spell and time left (warm while it can be interrupted). Out of combat on the full console the plaque docks on the gold rim, as tall as your medallion and without its portrait (the level leads the caption instead): its left end fits round the medallion with a gold line following its ring, and just past the health bar the gold edge runs on round a rounded corner, then flows straight out of the curve into a long sweep down at 45 degrees into the rim like the medallion's flourish. The target of target stands behind that sweep as a lower slab of its own, with a softer gold edge, the same sweep at its end and the plaque's shadow falling on it. Creatures the game lists as "Not specified" no longer show that as their kind. Docked, it never fades with Fade frames out of combat, since it's part of the console, and its rows sit high so the health bar keeps clear of the rim. Without the console's art it rests just above the console instead. In a fight it moves beside the Halo as the full plaque. The art is new, so it needs a full restart of the game.
- Tooltips: under the sell price of a stack, an "Each" line with what one of them sells for.
- Experience bar: quests you've finished but not handed in show as a paler gold stretch past the fill, to where turning them in takes you; hovering the bar adds the count and the experience to Blizzard's tooltip in the corner (or shows its own when you aren't rested). Waits while OneForAll's own quest XP marker is on.
- Your buffs at hand (on by default): out of combat, small icons left of the Halo for your own long buffs when one is missing or has under a tenth of its time left (30 seconds to 2 minutes): Inner Fire, Fortitude, Divine Spirit and Shadowform for priests, an aura, a blessing and Righteous Fury for paladins, Mark of the Wild and Omen of Clarity for druids, Arcane Intellect and an armor for mages, Demon Armor for warlocks, Lightning or Water Shield for shamans, Trueshot Aura for hunters. They're drawn in your theme's colour. A missing one breathes softly, an ending one shows its time left. Click to cast; a buff you choose between (aura, blessing, armor, shield) casts the one you had on last. Hidden in a fight.
- What's new note brought up to 1.2.
- With OneForAll, STOA asks once whether to switch off OneForAll's low-rank check and info bar, which double up on STOA's Uprank and console.
- Sparkle: objects up close now get the plate the sparkle hangs on (the game only gives an object one with its interact plate setting on, which STOA now turns on for objects and keeps off for NPCs). Without it the sparkle had nowhere to sit.
- Interact icon up close also turns on the game's own sparkle on quest items lying in the world (its loot glow), as OneForAll's Quest loot sparkles does. Switching it off may need a restart of the game to take full effect.
- OneForAll, reviewed against 6.2.5: its Sparkle on herbs & ore, Quest loot sparkles, Hide error messages and Collect minimap buttons now count as shared jobs, so STOA's own copy waits while that switch is on. Before, STOA's combat errors switch turned the red text back on after every fight even with OneForAll hiding it, and both could try to gather the minimap icons.
- Sparkle steps aside for other addons that sparkle (Sparkles, Goldspark, NodeSight, or OneForAll with its sparkle on), so two glows never stack on one object.
- Focus: its block sits a little lower, so its panel no longer overlaps the target of target's.
- Sparkle on what's up close (on by default, with Interact icon up close): the herb, ore, chest or quest object the game's icon marks gets a soft gold glow with a few twinkling stars, so it's easy to spot. NPCs don't sparkle. The art is new, so it needs a full restart of the game.
- Interact icon up close no longer shows over low-priority things such as chairs and furniture, only things worth using (herbs, ore, quest objects, chests).
- Accept quests leaves low-level (grey) quests alone: they're never picked from an NPC's list or accepted for you.
- Chat tabs: a whisper arriving in a chat window you aren't looking at (such as a Whispers tab) puts a gold dot on its tab that pulses a few times and stays until you open it.
- Shift to stop the comforts now also counts a press in the last moment (the NPC's window or the loot opens a beat after you click, often after Shift is let go), and a talk begun with Shift stays yours until the NPC's windows close, so picking a quest from the list doesn't auto-accept it.
- Talents and spellbook window: its dark header now rises fully above the window, so the talent art no longer covers its lower half.

## 1.1.4

- A short what's new note shows once after updating, for your shield and your class mark. /stoa news shows it again.
- Your shield: a painted silver shield with a soft drop shadow, whose fill drains smoothly as it soaks up damage, the emptied part dark slate. It sits in the open corner left of the medallion's ring while the full console is open, and under the Halo's health number in every layout. A switch under Combat turns it off.
- Your class mark: the buff your class keeps up, a painted silver emblem like the shield, emptying as it runs out. Warriors get Battle Shout (a horn), rogues Slice and Dice (a dagger), paladins their seal, shamans Lightning or Water Shield (an orb, by charges) and priests Inner Fire (a flame, by charges). It sits under the Halo's power number, and beside the shield left of the medallion. In a fight timers run from your own cast and charges hold at the last count seen. A switch under Combat turns it off.
- The experience bar in STOA's dress: a thin flat bar in a rounded dark track, experience in the accent like the medallion's bezel, the rested stretch in blue with a fine blue line where it ends, and Blizzard's segment dividers as fine dark notches. Reputation, honor and the other bars that share its place get the same track, reputation coloured by standing. Edit Mode still places it, and a switch under Windows turns it off.
- The experience bar fades out in a fight and back after, like the console (a switch under Windows), and its notches show only over the filled part.
- Missing Inner Fire, or a missing seal in a fight, shows as the class mark empty and dimmed, in place of the warning words above the bars and in the console's Ready column. Without the mark (switched off, or the Slim console out of a fight) the words stay.
- Fixed: your shield could show as all dark slate while it was up. In a fight the amount is secret and was handed to the fill with a glide, and a secret can't glide, so the fill stayed empty; it is now set straight. A measure of what the shield held also expires after a minute, so one taken when the amount was nothing can't leave later shields dark.
- The shield and class marks redrawn simpler (a clean shape with one highlight) so they read at their small size, and the line where they drain shows more clearly.
- Hovering the shield or the class mark beside the medallion says what it is: how much damage the shield still absorbs, or the buff with its time or charges left (or that it's missing) and what it does.
- Highlight quest objects is now Interact icon up close: Forever's client has no outline round objects (Blizzard cut the option), so only the game's icon over the object you can use, within reach, is turned on. The outline settings earlier versions set are handed back.
- Bags: items your quests still need (an item goal in your quest log not yet met, such as Scaber Stalk 2/5) get an accent edge, and junk selling never sells them.
- The Halo's timer coins (DoTs and buffs you keep up, such as Shadow Word: Pain and Devouring Plague) fade to a faint outline when they're off instead of turning orange, like an unticked line on a checklist; they keep their place, and pale gold still marks the last seconds.
- What's new: lines about one class or a few now carry class tags in class colour beside the headline, and the note is a little wider to fit them.
- Character window: the close cross sits level with your name in the header instead of halfway down it.
- At a glance: long labels shortened so they fit beside their figure: Gold rate, and Enchant, Smithing, Engineer, Leather, Jewels and Scribe for the long profession names.

## 1.1.3

- Focus: STOA hid Blizzard's focus frame without showing the focus anywhere unless you healed it. Your focus now has a small block under the target of target, friend or foe, in and out of combat, and can be moved. A switch under Combat brings back Blizzard's instead.
- A short what's new note shows once after updating, for target of target and focus, the shield, druid form mana and Speed. /stoa news shows it again.
- The console's gold medallion lines no longer reappear over the folded console after a window opens for the first time.
- Send Mail: the Mine button no longer covers Postage. It is now a small arrow inside the To box that lists your characters and recent names. The mail window's header is a little shorter, so the To and Postage rows no longer touch it.
- Druids: mana while in cat or bear form now shows in combat too (it only showed out of combat).
- Target of target: who your target is targeting shows to the right of the target plaque, a name and a thin health line, and says YOU when it is you. Click it to target them. It takes the target's look: a small panel beside the plaque, bare words beside the words-only target. A switch under Combat turns it off.
- Drawn glyphs replace font symbols: close crosses, fold plus and minus, the mail window's page chevrons, the Shift arrow on the combat bar and the dot between words are now STOA's own art, and several lines read with plain punctuation instead.
- At a glance: a Speed line you can add (under Stats), your movement speed as a percentage of plain running.
- Training page: Mind Soothe, Shackle Undead and spells Forever opened to every race (Devouring Plague, Fear Ward) are no longer left out. Visit your class trainer once so STOA sees what it offers.
- The shield tag on party cards and the tank watch card is now a small shield that empties as the shield absorbs damage, with its timer beside it, in place of the word SHLD.
- New, off by default: Highlight quest objects (Settings, Everyday) turns on the game's own outline around things you can use in the world and the icon over the nearest one. Switching it off puts the game's settings back.

## 1.1.2

- STOA Slim's Edit Mode layout no longer shows the ranged swing bar. The saved layout refreshes at your next login.
- Removed "Hide the bars until mouseover": the bars along the bottom always show out of combat. The what's new note now mentions Your own mix.
- Tooltips: the title and the line under it sat 2 px further in than the lines below; all now share the game's left margin (seen on the bags' money list).
- Quest lines on tooltips no longer step in from the other lines or carry a gold rule; they keep their slightly lighter box and line up with the rest of the card.
- Fixed a stray indent on one line of the bags' money list and other tooltips, left over from a quest box on the tooltip before. In the money list, the character you are on now has its sum in bright text and the others are quieter.
- The kill skull on nameplates is smaller, in plain bone, and sits at the left end of the bar instead of above its right end.
- With Does It Die installed, the welcome's Other addons step now asks who marks the nameplates (STOA's marks or Does It Die's), so the question after login is not needed.
- The DoT stretch on the target bar and on nameplates is now fine dark diagonal stripes, a faint dark wash and a soft inner shadow at its left edge over the bar's own colour, with a fine dark line where the health will land, so it reads as damage on its way on a bar of any colour.
- What's new: after an update that brings something worth knowing, your first login shows a short note once per account (this time: Slim, Minimal and the quest list folding in combat). New installs don't see it, small fixes don't bring it back, and `/stoa news` shows it again.
- The healer's party row hangs a little lower under the Halo, clear of the cast bar and the reminder words, and the sample party (`/stoa test`) moves the combat bar below it as a real one does. Without the combat bar, the pet row sits under the party row instead of on it.
- Two more hidden widths from the game in a fight (the click grid's names, words set before their face loaded) can no longer raise an error.
- Settings, Setup: a new group, Your own mix, puts the parts of the layout in one place to mix as you like: Console (Full, Slim line or None), Party when not healing (Cards or Strips), Target (Plaque or Words only), Target and party out of combat (Full strength or Faint) and Health and mana out of combat (On the console or Faint arcs). They replace six switches that were spread over three pages. How much STOA still sets them all at once, and the welcome page's How much STOA step has a Mix your own button that opens the group.
- Healing a raid: the grid sits right under the Halo like the party row, with the combat bar's rows below it, so it stays clear of the action bars out of combat.
- Action bars: the "Extra rows on mouseover" setting is gone. It hid your second and third bars out of combat until the mouse was over them, which left players unable to find the bars the combat rows mirror; the old Quiet preset turned it on. Every row now shows out of combat for everyone. "Hide the bars until mouseover" stays for those who want the bars away, and is off unless you turn it on.
- Does It Die: STOA's nameplate marks used to wait, without saying so, until you found and turned off Does It Die's own "Show on nameplates". STOA now asks once whether to use its marks and turns that switch for you, and Settings, Combat has one choice, DoT marks on nameplates (STOA, Does It Die or Neither), that sets both sides.
- Housekeeping: six functions nothing called any more are gone.

## 1.1.1

- Full keeps the party cards and the solid target plaque. The party strips and the target without a panel that 1.1.0 gave everyone now come with Slim and Minimal only; each still has its own setting (Party as strips when not healing, Target without a panel). Each character is set once from the console it uses.
- Party: a hidden width from the game in a fight no longer switches the party frames off (their health then stopped updating). Tags judge their width from the letters instead. The same goes for a hidden bar width under the tags, which raised an error on targeting in a fight.
- The tank watch shows your Shield, Renew and Weakened Soul as the same tags the party cards carry, in place of a line of words, and a friendly target carries them too.
- The healer's party row sits right under the Halo and stays there: it no longer moves when a fight starts or ends, so it can't be caught on top of the combat bar or the action bars. The combat bar's rows (and your pet's row) stand below it while you heal a party.
- The emergency item steps under the party or raid frames when they share its spot beside the Halo.
- Money across your characters (the bag's money hover, `/stoa alts`): a character's gold is no longer written down as 0 while it loads in or logs out. Characters already showing 0 correct themselves the next time you log in on them.

## 1.1.0

- Slim console (How much STOA: Slim, or Settings: Slim console): the console as one plain line a quarter of the height. Level and experience on the left, health and mana either side of a small portrait, and a word each for Ready, Journey and Company on the right; mouse over those and their pages open on a card. Chat and the action bars stand above the line, on STOA's own Edit Mode layout for it ("Stoa Slim"), and At a glance is left out. It still folds in a fight.
- Minimal (How much STOA: Minimal): no console at all. Out of combat your health and mana rest as two faint arcs around your character and the Halo rises in a fight; the target plaque and party cards rest faint until a fight starts or the mouse is over them. STOA's look and comforts stay. Each part is its own setting too: Faint health and mana out of combat, Fade frames out of combat.
- Action bars: Hide the bars until mouseover (off by default) rests every bar along the bottom, the main bar too, out of combat.
- With the console off, changing the In combat setting no longer raises an error.
- Finish and reload on the Welcome page, and "Use STOA's" when two addons do one job, now reload with the click itself. The game sometimes refused the reload STOA asked for and left you to type /reload.
- Minimal: Blizzard's gryphons and bar art stay hidden, the game menu and bags rest as the quiet tray in the bottom right corner, and the chat stands in the bottom left. With the console off nothing was looking after them.
- Slim: the "Stoa Slim" Edit Mode layout hides the Cooldown Manager's rows and moves the swing timers up clear of the bars. A saved one updates at the next login while it is the active layout.
- Changing Combat rows during practice combat no longer hides the combat bar until practice ends.
- Slim: the portrait seal fades out with the line in a fight instead of peeking over it.
- Slim: the hover card sits above the quest list, which was reading through it.
- Party, when you tank or deal damage: thin strips beside the Halo in place of the cards. A name, health and a hairline bar each, with a word when you can act; they rest faint while everyone is fine, turn amber below half health and brighten under the mouse or as your target. Healers keep the cards. A spot saved for the old cards is let go once. (Settings: Party as strips when not healing.)
- Target: words and a bar over the world with a small portrait, level with the Halo, in place of the solid plaque. (Settings: Target without a panel.)
- STOA's Edit Mode layouts hang the quest tracker a little lower, so "All Objectives" no longer runs into the coordinates under the minimap. Saved layouts update at the next login while active.
- Minimal has its own Edit Mode layout, "Stoa Minimal", with the Cooldown Manager's rows hidden.
- The quest list folds to its header in combat (it used to dim) and comes back after; hover the header to open it. Practice combat folds it too. Settings: Fold quest list in combat.
- Welcome page: Slim's description fits its card again (it ran a third line into the next card).
- Quiet: no longer hides the extra bar rows until mouseover, and has its own Edit Mode layout, "Stoa Quiet", with the Cooldown Manager's rows hidden.
- STOA describes itself as a focused UI, not a calm one.

## 1.0.1

- Combat rows: clicking a button with the mouse casts it again (it did nothing with the game's "cast on key down" setting on).
- Party cards, raid cells and the tank watch: hovering shows where that player is (their zone) under the usual tooltip.
- Company: inviting a Battle.net friend goes through Battle.net, so it finds them (it asked for their server's inner realm name and got "Cannot find player").
- Combat rows are back in their first order: your main bar, then the bottom-left bar (Action Bar 2), then the bottom-right bar (Action Bar 3).
- Bags: the reagent bag opens with the combined bag as its bottom section, under a quiet label with its free slots, in the same ten columns, above the footer (Settings: Reagents in the bag). It opens and closes with the combined bag.
- Bags: currencies you tick "Show on Backpack" in the Currency tab sit in the footer beside the free count, in place of the game's own row.
- Bags: the search box runs the bag's full width.
- Bags: hover your money for every character's gold, richest first, and the total.
- Money shows the game's gold, silver and copper coin icons after each amount, as the money hover does (bags, trainer, loot tally, console).
- RestedXP: the STOA look comes back after a relog. RestedXP loads before STOA, so it drew its own theme until something changed it.
- In a fight Forever hides everyone's auras from addons, so your Shield, Renew and Weakened Soul on the party cards, the tank watch and the Discipline SHIELDS / RENEW count now come from your own casts (who you cast on and how long it lasts). A shield that breaks early still shows until its time is up.
- Party cards: tags stay inside the card. One that would run past the edge drops its timer first, then steps out.
- Party cards: buff tags drop their vowels to fit more on a card (SHLD, RNW, RJV, MNDNG, FRDM...).
- RestedXP: the waypoint arrow in the STOA look is matte black with a pale edge and soft glow, so it still shows in caves and at night.

## 1.0.0

The first release for WoW Forever's launch: every class has a signature, and every part of the screen is in STOA's dress. Settings from 0.9 carry over. Below is everything that changed since 0.9.0.

- RestedXP in STOA's look: a STOA theme for its guide window in your theme's colours and type, offered like Bagnon's and Details' (/stoa looks).
- Tooltips: quest lines sit in their own box with an accent rule, the quest name in the accent and your count picked out; finished objectives go quiet.
- Upgrades for healers: "Increases damage and healing" now counts in full, so a healer's wand or staff with it no longer scores as nothing.
- Upgrades: a slot only counts as empty when nothing is in it, so a worn wand or weapon the game reads oddly is no longer "empty".
- Discipline: SHIELDS and RENEW sit beside the lowest coin, clear of the mana number.
- At a glance: clicking a profession opens that profession, and clicking a stat opens the character sheet without an error.
- Quest rewards: when your weapon has no stats, UPGRADE now goes to the choice worth most, not the first one listed.
- Combat rows: two rows now show Action Bars 1 and 3; three rows add Action Bar 2.
- Cast bar: pressing another spell mid-cast no longer hides the bar; a fail or stop only ends it once nothing is casting.
- Does It Die on nameplates: STOA's nameplates show your DoTs' damage left as a bone stretch and a small skull when they'll kill, once Does It Die's own "Show on nameplates" is Off. The Welcome suggests Does It Die to DoT classes that don't have it.
- Raid markers: the marker strip for group leaders is gone, as its buttons did not mark in game.
- Target card: the name is set again a moment after each new target, so it no longer comes out blank; stack counts on its aura icons sit inside the corner with an outline, and clear when an aura has none.
- Guild & Communities: a slimmer header band, and the channel dropdown, chat, member list and online count start a little lower, so they sit clear of the header.
- Console: section headings such as READY are set again each time the console shows, so one that came out blank at login fills in.
- Moving windows: the world map joins the Shift-drag windows while it is windowed; maximised it keeps filling the screen.
- Target card: the aura icons above or below it show their tooltip on hover.
- Blocked actions: when the game refuses an addon a protected call ("Interface action failed because of an AddOn"), `/stoa report` now lists the addon and function it named. Every reload STOA asks for says so in chat if the game blocked it, so you can type /reload to finish.
- Hostile red: enemies get their own red (a `hostile` colour in every theme) on nameplates, the target card and tooltip names, apart from the amber the warnings use, so a hostile reads at a glance. Colour vision modes keep their own safe pick for it.
- Mailbox: the inbox is a row taller with Take gold on, so Take gold and Open All share one row and the Prev and Next page buttons have their own below (Take gold used to sit on Prev).
- Welcome: Finish reloads even when one of its settling steps fails (another addon's switch, a layout the game won't take); the failure is kept for /stoa report instead of leaving a chat line and no reload.
- Console corner: the bag slots and game menu are a quiet tray now. Their stone frames, backings and sockets are gone; the menu glyphs and the bags themselves rest in bone and warm to the accent under the mouse, sitting on the console's brass edge. Bag windows name themselves in label size and long names end in an ellipsis before the close cross.
- Settings: the toggles' knob and the theme swatches in dropdowns draw again (they were created without a texture, so a switch read as a plain gold bar). Threat meter rows are rounded bars; At a glance's hover is rounded; STOA's own pages share one margin; buttons sink while pressed and go muted while disabled.
- Settings: every switch has a description now (party and raid frame hiding, chat air, merchant selling and repairs, invites, duels, raids when full), Shift held while opening a merchant keeps your greys and gold, and the DoT settings group is named DoT kill marks.
- Text size: a setting in Look (Standard, Larger, Largest) scales every STOA size together, and the smallest text never drops below 13 pixels on the screen whatever the UI scale, so captions, tooltips and nameplate cast names stay readable on a tall monitor at a low UI scale. Every outlined word over the world now carries the same soft shadow.
- Class signatures checked against Forever's launch notes: Shadow Word: Death is back in the Shadow next press (it arrives at level 32), Twist of Light is gone from the Paladin signature (Forever removed the talent), the Warlock coin is named Bane of Agony. Settings and the welcome page say what's true now: settings are per character, setup is a few short steps. The repo carries a LICENSE (all rights reserved; fonts under the OFL).
- The threat meter sits to the left of the combat bar in a fight, instead of at the screen's edge under the damage meters.
- Every Blizzard window (map, character, spellbook and the rest) wears one header: a dark embossed metal plate, full width, rising a little above the window, with the title larger in the display face.
- Settings are per character: each keeps its own, and a new character starts from the last one's (Saved setups still copies another's). The combat bar's keys sit small in each button's corner (⇧ for Shift) and every row is the same size on the same columns. In combat the quest list dims to the quest you're working on, and the game's damage numbers are drawn smaller so they cover less of the Halo.
- Narrow screens and large UI scales: the console's pages keep clear of health, mana and the action bars, dropping a column instead of overlapping; the chat wraps sooner; and STOA's Edit Mode layout has a compact version (bars stacked under the medallion) that STOA switches to and from by screen width (`/stoa editmode wide` keeps the wide one).
- More procs: Hammer of Wrath and Infusion of Light (Paladin), Searing Light (Priest), Eclipse (Druid), Maelstrom Weapon (Shaman), Conflagrate (Warlock) and Cutthroat (Rogue). Procs only the game can see (Redoubt, Vengeance, Reckoning, Martyrdom, Nature's Grace, Rapid Killing, Quick Shots, Remorseless Attacks, Thousand Cuts) show as small game-drawn coins above the Halo. Proc art is found by file ID, with STOA's own arc if a picture is ever missing; `/stoa procs list`.
- Tooltips grow by the room the header adds, so the last line no longer runs over the bottom edge.
- Launch night: the stone behind windows is much fainter (it read far too strong in the game), the world map's border no longer lays a panel and stone over the map, gossip options read light on the dark window, and At a glance names where you are quietly beside its heading.
- Every class has a signature now. Warriors: Rend, Sunder Armor and Battle Shout coins (Sunder, Thunder Clap and Demoralizing Shout for tanks), SUNDER n/5 and your stance under them, TAUNT for tanks. Rogues: Slice and Dice, Rupture and your big cooldown, COMBO n under them (the game drew combo points on frames Stoa hides). Hunters: Hunter's Mark, Serpent Sting and Rapid Fire, NO ASPECT when none is up. Warlocks: Corruption, Curse of Agony and Immolate coins, SHARDS n and TAP. Shamans: Flame Shock, your shield with its charges and Earth Shock (Nature's Swiftness and Mana Tide for healers), TOTEMS n/4, and the game's totem bar now moves under the Halo instead of vanishing with the player frame. Each has a next-press outline of its own before falling back to the game's suggestion.
- The Training page's icons get their round mask again.
- Shadow: the next-press outline follows a `/castsequence` macro on your bars. The macro lights when its next step is the press, and so does that spell's own button (Combat > Shadow priest).
- Pets: a pet plaque in a fight, its health as an inner arc on the Halo, a pet row under the combat bar, a pet coin on the medallion (click to feed), pet reminders, and pet cells under party cards for healers. Settings > Combat > Your pet.
- Restock: each character keeps a list of things to carry (candles, ammo, poisons, food, water) and how many; vendors top it up in whole bundles. Settings > Comforts, `/stoa restock`.
- Mail: Take gold beside Open All, a line saying what Open All took, and a Mine button listing your characters and people you mailed lately.
- Characters: every character notes its level, money, rest, lockouts, bags and bank. Item tooltips count copies on your other characters; `/stoa alts` lists them.
- Gear for each spec: the equipment set you wore in a spec goes back on when you change to it.
- Hover keybinding: `/stoa bind` or `/stoa kb`.
- Away screen: the camera turns round your character with your name, rest, time away and whispers while you're away. `/stoa away` to see it.
- Fixed the trainer page's rounded icon mask path.
- The stone behind windows is stronger, its rings clear from just under the header down.
- Stoa's own settings window (`/stoa`, or the button under Options > AddOns > Stoa): ten pages in the order you look for things, a search box that also knows other words (camera, aggro, clique...), and a notes column saying what the setting under the mouse does, what it usually is, whether it waits for a reload, if it changes one of the game's settings and the `/stoa` words for it. Choices are drawn in the theme, with theme colours in the theme list and keys to move through it. A footer counts changes waiting for a reload with a Reload button, and "Defaults for this page" puts a page back.
- Everything that was only a `/stoa` command now has a control: invite words, items to always sell, spells you skip at the trainer, minimap icons kept out of the tray, At a glance lines for each place with pins, sample party and raid frames, the proc and logging samples, putting windows and frames back, loot totals, rank upgrades, the launch check and safe mode.
- On a pull countdown (Combat page): when a leader starts the game's pull countdown in a raid, the console folds and the Halo rises straight away; a cancelled countdown, or no fight soon after, opens it again. In raids by default, or any group, or never.
- "Fold without the slide" is now "How the console folds: Slide or Instantly", and proc art explains what the game does and what Stoa changes.
- Logging reminder: entering a dungeon or raid with combat logging off, a plaque says NOT LOGGING with a Start logging button (for Warcraft Logs); logging Stoa started stops when you leave. Settings > Comforts, `/stoa log`.
- Share layout (`/stoa layout`, or on the backup page): a short line with where your frames sit in every role and the look, safe to post for others; importing one keeps the rest of your setup.
- Health and power bars glide to a new value instead of jumping (Settings > Look, on by default).
- Buff words on party cards and group buff reminders match spells in the game's own language, not just English.
- Read the game's Cooldown Manager (Settings > Cooldowns, off for now): Halo coins and the next-press outline ask the game's Cooldown Manager whether a spell is ready or a buff is up, which it knows in combat. `/stoa cdm` shows what it tracks and what Stoa can read.
- Game settings Stoa changes (far camera, map fade, target plate size, combined bags, proc art) are noted with what they held before; switching the part off puts them back, unless you've changed them since. `/stoa restore` puts them all back.
- Hairlines and borders stay exactly one screen pixel at any UI scale or resolution.
- `/stoa report` also lists your screen size and UI scale, game language, the game settings Stoa holds and your other addons.
- Stoa stays off (and leaves its settings alone) when loaded on a game version other than WoW Forever.
- Icon tray: other addons' minimap buttons gather into one small button below the map; click it for a tray of their icons (`/stoa tray`).
- Pawn: with Pawn installed, Stoa's upgrade marks give Pawn's answer, and Stoa leaves Pawn's own marks to it.
- Training page (`/stoa trainer`): spells waiting now and at the next two training levels, with prices learned from your trainer; right-click to skip a spell. The Journey line shows the cost.
- With DoesItDie installed, the target plaque shows how much your DoTs will still deal on its health bar, and a skull over the portrait when they'll kill it.
- Combat switch: choose how long the console waits after a fight (1, 3, 5 or 8 seconds), wait for your group between pulls, keep the console open in combat, or fold without the slide. The console and the Halo are one choice (fold with the Halo, open with the Halo, open with no Halo), so the console never folds with no Halo to replace it.
- The welcome page is now a step-by-step wizard: start (by hand, a saved setup from any alt, or as Stoa ships), specs, look (every class theme), in combat, how much, other addons (when found) and a summary; one reload on Finish.
- Saved setups: each character's setup is kept account-wide at logout; load it on an alt from the backup page, the welcome page or `/stoa setups`.
- Stoa's look for Questie's tracker, Bagnon's bags and Details' meters, offered once (`/stoa looks`); Stoa's fonts in LibSharedMedia.
- Details, Skada and Recount join the "two addons, one job" check; Leatrix Plus's switches win where it and Stoa do the same job.
- Spell art behind the letter in the Halo's coins (a setting).
- OneForAll: Stoa works beside it. Small jobs both do (fast loot, junk, repairs, loot feed, quest help, camera, window moving, chat copy, upgrade marks, invites, duels) go to OneForAll while its switch is on; Stoa keeps the minimap and chat rail and waits for OneForAll's welcome page. At a glance gets Library Books and Dungeon guide lines.
- Other addons: when a known bag, nameplate, chat, tooltip, bar, minimap, group frame, click-casting, window mover or map addon is loaded, Stoa asks which one should do the job, and its own part waits until you choose; `/stoa addons` asks again. A whole UI like ElvUI or SpartanUI doesn't work beside Stoa: Stoa says so and offers to turn either off.
- Tally is now called At a glance; `/stoa glance` (the old `/stoa tally` still works).
- New console art: a bigger medallion ring held by a slender brass bracket either side; the portrait is a size larger (new textures: restart the game once).
- The Stoa wordmark on the welcome page and the logo as the addon's icon.
- Small figures: gear wear as ten cells and bags as a column each on Ready; the XP bar shows rest and where an hour at your pace takes you, with a pace line chart; At a glance lines carry slim bars, bag columns and a gold-an-hour chart.
- At a glance follows where you are (world, dungeon, raid sets, with pinned lines in all), explains each line on hover and opens the matching window on click.
- Procs: the game's own proc art either side of the Halo and its proc glow on the combat bar, for the game's proc events and for procs Stoa reads itself (a spell turning usable, costing nothing or casting much faster); `/stoa procs test`.
- Game-drawn auras: a helper for Forever's aura container, which shows buffs and debuffs with real timers in combat; `/stoa auras` tests it on launch day.
- Nameplate styles: Stoa, Bold, Inline, Brass and Slim; the target marked by edge, arrows or glow; other plates can fade and the target can grow.
- Chat: a time column on each line, more space between lines, the chat buttons in one quiet column, and a quiet typing strip.
- Buffs as a list (name and time left), click grid shows each spell's cost and dims what you can't afford.
- Comforts: hide other people's duel results and drunken lines, decline duels, release in battlegrounds, accept resurrections.
- Minimap: a square with rounded corners by default, framed like Stoa's windows; the round map is a setting (new texture: restart the game once).
- Shared core for every feature: spellbook ranks and costs, item worth and junk, the group as a list, mana and the five-second rule, show rules (combat, group, raid, solo, target, mouseover), settings per spec, and unit events for just the units that matter. Raid cells redraw at most ten times a second.
- Combat rows, the click grid, the bar tray and the tally now keep their own setting in each spec.
- Mana play: a quiet spark for the five-second rule and regen ticks, cast cost shaded on your mana, and druid mana while shapeshifted, on the Halo and the console.
- Auto-uprank: new spell ranks replace older ones on your bars (`/stoa uprank`).
- Quest rewards: the best choice is marked UPGRADE or VALUE.
- Junk list: mark items from the bag, sold with the greys; `/stoa junk`.
- Loot feed above the chat, with gold an hour and loot value for the tally; `/stoa loot`.
- Threat meter under the damage meters, and PULLING AGGRO on the target plaque for non-tanks.
- Raid marker strip for tanks and leaders, Shift-click for world markers.
- Group buff reminders on the console's Ready page and during ready checks.
- Chat: clickable web addresses with a copy box, copy chat, and chat kept across reloads.
- Map: fades while you move; zone level ranges on the map and minimap.
- Tooltips: herb and ore nodes show the skill they need against yours.
- Unlock mode: frames snap to edges, centres and other frames (Shift drops freely); a frame snapped to another moves with it.
- Welcome page presets: Full, Quiet and Classic feel; `/stoa preset`.
- `StoaAPI` for other addons: tally lines, Stoa's messages, colours and fonts.
- Colour vision setting: Standard, Red-green, Blue-yellow or No colour, laid over any theme; also on the welcome page and `/stoa vision`. Each set is checked by `Tools/art/cvd_audit.py` (simulated colour blindness, CIEDE2000 difference, WCAG contrast).
- Tide's text is a step dimmer so its white warnings stand out; Druid's warning is pale yellow rather than near-white.
- Tally beside the chat: up to eight chosen numbers (stats, gear, gold, professions, world, LibDataBroker feeds), role defaults, right-click picker and /stoa tally.
- Windows: header band (tinted by the window's job), shadow line, dark footer tray, wells, tabs dressed under the window, 10px corners; the stone softer and fading towards the top.
- Tooltip cards: a header band with room around the name, rank outlines (elite gold, rare silver, boss heavier gold) with the rank or item quality colour fading across the header, difficulty as a word (TRIVIAL to DEADLY, ELITE, RARE, BOSS), target, casting, threat, players' item level, an upgrade line against worn gear, owned counts, shorter cards in combat, cursor or console position.
- Stone behind windows: faint rings and grain in the theme's colour behind quest, merchant, bag and other windows and Stoa's own pages (new texture: restart the game once). A setting turns it off.
- Druid signatures (Balance, Cat, Bear, Restoration) and Mage signatures (Arcane, Fire, Frost), built on a shared signature kit (`Modules/Halo/Sign.lua`). Other classes get a main cooldown in the Halo's slot and the game's suggested next press. The power arc follows your power type. The launch check now only checks your own class's spells.
- Click grid folds to its title by default and opens while you hover a party or raid card or hold Shift; click its title to keep it open. A Click grid setting and `/stoa grid` choose always open, folded or hidden.
- Shift and drag moves quest, gossip, merchant, bag, character, spellbook, mail and similar windows; each remembers its spot.
- Discipline signature: coins on the Halo for Penance, Inner Focus and Power Infusion, SHIELDS and RENEW counts, and an outline on Greater Heal while Inner Focus is up.
- Twist of Light for Paladins: after a main-hand swing lands, the other seal of the pair is outlined and named so the next swing carries both.
- Vampiric Embrace coin for Shadow Priests now counts down from 30 seconds.
- 40-man healer layout: two blocks of smaller cells side by side, groups 1-4 and 5-8. `/stoa test raid40` previews it.
- Class themes, one per class, and a Your class theme that follows the character.
- Company roster: online friends, Battle.net friends in this game and guild on one page (`/stoa friends`), click to whisper, Shift- or right-click to invite.
- Auto-invite also answers whispers over Battle.net, and optionally the keyword in guild chat.
- Move any frame: per-role positions, overlays, an unlock bar with a grid, arrow-key nudging and a settings button.
- Bags and the character sheet in Stoa's dress: rounded item slots, quality edges, item levels, durability words and inspect levels.
- Error guard: timers, frame scripts and hooks into Blizzard code are guarded, and `/stoa report` prints your version, game build and any caught errors ready to copy.
- Launch check (`/stoa check`): spell IDs, game functions and Blizzard frames are checked once per game build.
- One-page docs site in `docs/`.
- Release packaging: `Tools/package.sh`, a tag-triggered GitHub release workflow and a `.pkgmeta`.
- Console art re-cut from the new leather painting: the brass ring runs whole under the seal. Painted ornament setting (minimap frame, plaque coins, Halo signature slot) with the lean leather-and-brass minimap frames and the slim-inner coin ring (new textures: restart the game once).
- Raid markers go through the game's /tm command on secure buttons, as Forever blocks addons from marking directly.
- Quest items: a small row beside the Halo with a button for each item your quests ask you to use.
- Emergency item: your healthstone, best healing potion or bandage beside the Halo, lit with LOW when your health is under 40%.
- Timers: flights show where you're going and the time left (known flight times, or timed and remembered the first time); breath, fatigue and feign death in the same slim bar. `/stoa timers` shows a sample.
- Gear scores by Stoa's own stat weights for your class and role, shifting with level: tooltips show UPGRADE +n%, bags mark upgrades UP, quest rewards pick by score.
- Trainer: Journey counts the new spells and ranks waiting at your trainer, with a note on level up and `/stoa trainer` to list them.
- When the game hides auras, buff reminders and aura lists stand down instead of calling a buff missing.
- Settings kept per spec (combat rows, click grid, bar tray, At a glance) now stay with the character: a second character no longer starts with the first one's values.
- Small helpers every module used its own copy of (safe calls, aura lookups, hiding textures) live once in `Core/Util.lua`.
- The README says what Stoa is not.
- The welcome page shows Full as the chosen start and, as you hover Quiet or Classic feel, says exactly what each changes against it.
- One combat clock: the Halo's coins, combat bar and procs share a single 0.2 s tick that runs only in combat, and the Halo and console listen to player and target events only, so a raid's unit events no longer wake them.
- The offline load test fails on any game function Stoa calls that Forever's UI source doesn't have (`Tools/sim/api.txt`, built by `Tools/sim/apilist.py` from Blizzard's source).
- `Tools/sim/run.py`: an offline load test that loads every file under a mock of the game, fires the login and combat events (with secret values) and runs every `/stoa` command.

## 0.9.0

First numbered build, for the WoW Forever beta (interface 16001).

- Core: event bus, modules, account and per-character saved settings, a schema version, and a settings backup you can copy as text (`/stoa backup`).
- Two states: the Console out of combat (leather panel, chat on its left page, Ready, Journey and Company pages) and the Halo in combat (health and mana arcs, signature spell, target and cast bar), with a 3 second calm-down.
- Layouts per role (Tank, Healer, Melee DPS, Ranged DPS) following your dual-spec slots.
- Bone, Tide and Graphite themes.
- Tank watch and target plaques, party cards, raid frames for healing, and fifteen click-casting bindings per role.
- Combat bar with up to two extra rows, and rounded action bars.
- Shadow and Paladin (Retribution and Protection) signatures, and self-buff reminders.
- Skins for Blizzard windows, minimap, top of screen, nameplates, damage meters and the swing timer; `/stoa safe` turns them all off.
- Quality of life: friend and guild invite acceptance, auto-invite by whisper, stranger invites declined, and comforts such as faster loot and gossip skipping.
- Welcome page for roles, theme and previews (`/stoa welcome`).
