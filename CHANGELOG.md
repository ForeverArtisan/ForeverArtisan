# ForeverArtisan changelog

## 0.9.64 (2026-12-30)
- Fixed: gear saved in one of your equipment sets no longer says "Worth more disenchanted" or "Worth more sold". It says "Keep: in your Heal set" (or "in your Heal and Shadow sets") instead. The Disenchant and "Sold as it is" lines still show.
- Fixed: a vendor price for a stack read as the price of one. Enriched Manna Biscuits, sold 5 for 60s, showed "60s". Trade Contacts now says "60s for 5" in tooltips, /fa search and the contacts list. Shopping lists already used the price of one.

## 0.9.63 (2026-12-23)
- Changed: FA connects to Questie's database the new way QuestieDB 1.1.16 added, and still the old way for older versions. When Questie retires the old way, trainers, vendors, recipe sources and herb and ore spots from Questie keep working, with no "update this addon" message.
- Improved: recipes and materials that drop inside a dungeon now say which dungeon (for example "Drops from: Pusillin, Dire Maul"), and the waypoint takes you to its entrance. Vendors inside a dungeon, like Lokhtos Darkbargainer in Blackrock Depths, get the same. Needs Questie.
- Fixed: when Questie moves NPCs while you play (the Darkmoon Faire between Mulgore and Elwynn), places and waypoints from Questie follow right away instead of after a /reload. Needs QuestieDB 1.1.16 or newer.
- Fixed: a module turned off for one character in the game's AddOns list showed as on with "Reload to apply" on the Modules tab, and a reload changed nothing. It now shows as off.
- Fixed: in the /fa search, recipes that only drop or come from a quest were listed under "Vendors". They now have their own heading, "Drops and quest rewards".
- Fixed: long /fa search rows no longer cut the name and the source mid-word. The short tags at the end ("Questie", "today") make room first, and hovering the row still shows everything.
- Changed: rows under "Drops and quest rewards" say where without repeating the heading: "Grizzle, Blackrock Depths" instead of "Drops from Grizzle, Blackrock Depths", and "Quest: ..." for quest rewards.
- Fixed: a /fa search in the first seconds after login or /reload showed nothing from Questie. It now reads Questie's list right away. The first time after a Questie update it says "Questie's vendors and drops are still loading..." and fills in when ready.

## 0.9.62 (2026-12-14)
- Changed: when a leveling plan could use recipes from a trainer whose list you haven't opened, the note now says what to do and what you get: "Open Basil Frye's list (Undercity) once to add 18 more recipes to this plan." With no trainer known yet, it names the profession: "Open a Blacksmithing trainer's list once (no need to learn anything) to add 18 more recipes to this plan."
- Fixed: a specialist trainer could be named as your trainer for the next rank. At Blacksmithing 75/75, FA sent you to Okothos Ironrager <Armorsmith> for Journeyman, and he doesn't teach it. Specialists (Armorsmith, Weaponsmith, the Master Axe, Hammer and Swordsmiths, Dragonscale, Elemental and Tribal Leatherworkers, Gnome and Goblin Engineering, Shadoweave, Mooncloth and Spellfire Tailors) are skipped for ranks now, in every profession, unless their trainer list shows that rank. That covers the main tab, the Progress tab's Train line and the goals window.
- Fixed: a trainer list you opened didn't count toward finding your next rank's trainer in Blacksmithing, Alchemy, Engineering and Cooking. Forever lists those ranks as "Journeyman Blacksmith", "Journeyman Alchemist", "Apprentice Engineer" and "Journeyman Cook", and FA only looked for "Journeyman Blacksmithing" and the like, so it guessed from trainer titles instead. Every spelling counts now, for the next rank and for learning a profession.
- Fixed: with no trainer known for Journeyman, the main tab said "any Blacksmithing trainer". On Forever a trainer titled Journeyman only teaches Apprentice, so it now says "a trainer titled Expert Blacksmith or higher". Same in Alchemy, Enchanting, Engineering, Leatherworking and Tailoring.

## 0.9.61 (2026-12-12)
- Fixed: the skill you type in "Plan to skill" was forgotten on a /reload or relog, so the plan jumped to your rank's cap. After training Journeyman, a plan to 100 became a plan to 150 and the shopping list grew with it. The number you typed is kept for that character now, until you reach it or type another.
- Fixed: on a Progress tab, a long note above the plan (capped at 75 plus the trainer-list note) ran over the first plan row. The plan and the shopping list move down to make room now, in all eight crafting professions.
- Added: when you are capped, a popped-out plan on the goals window starts with the trainer for the next rank and where they are ("Train Journeyman: Doctor Marsh  The Apothecarium"). Click it for a waypoint.
- Fixed: the goals window counted materials in your bank as if they were in your bags, so a plan could show crafts you couldn't make with no shopping list beside it. A material you still have to fetch now stays on the list as "Earthroot 2 / 8 (8 in bank)" until it's in your bags, the way the Progress tab shows it.
- Fixed: with a plan popped out, once you had bought everything on its shopping list the list stopped following the plan. When the plan then needed something new (Earthroot for Elixir of Minor Fortitude), the goals window showed the crafts but no shopping list. The list keeps following the plan now for as long as the plan is popped out.
- Fixed: on the goals window, a plan's note ("5 recipes that could skill you up between 16 and 75 aren't on any trainer list...") was cut off at the edge. It wraps now, and the window grows to hold it and the hint at the bottom.
- Fixed: buying what a plan's shopping list said could change the plan, so the list asked for more (buy 8 Weak Flux, and it wanted 10). It happened when the plan made a material in one step and used it in the next, like Copper Tubes for Crude Scopes: once you owned the materials, the plan dropped the scopes for more tubes. The plan keeps the scopes now while you buy for it. A real price change of 20% or more still moves it.
- Fixed: a recipe from the first ranks (trained at 75 or lower) could point you to a nearby trainer titled Expert, who turns beginners away (Doctor Marsh in Undercity, with Doctor Martin Felben a few steps off). Trainers who teach the basics come first now, for recipes and for learning a profession.
- Fixed: a plan that goes back and forth between two recipes (a Rough Blasting Powder, then the Rough Dynamite that uses it, and again) showed one row for every craft, so an Engineering plan from 1 to 75 was a long list of what looked like duplicates. It is one row now, like "Rough Dynamite about x18 + 18 Rough Blasting Powder", the same as other materials a plan makes along the way. The crafts, the skill range and the shopping list are the same as before. All six crafting professions with materials you make.
- Fixed: some recipes you know were missing from FA everywhere (Greater Mystic Wand, Double-Stitched Woolen Shoulders and others), so they couldn't be queued, planned or shown in the Recipe book. The game lists a second recipe with the same name that doesn't exist on Forever, and FA kept that one instead. Open the profession window once and they appear.
- Added: Fishing warns you when fish keep getting away at a spot (3 of your last 10 casts there), with your total skill, so you know to put on a stronger lure. Once per spot per session, and it follows the Alerts checkbox on the Fishing tab.
- Added: right-click a camp item on the Camping window (like the Camp Chair) to queue it, the same as crafts in a profession window: say how many, and its materials go on your goals list, counting down as you make them.
- Fixed: items the game won't disenchant, like the wands enchanters make (Greater Magic Wand) and PvP rank gear, showed a disenchant value in their tooltip. FA now knows the game's own list of them, so the tooltip leaves it off from the start. If the game ever says "cannot be disenchanted" for an item newer than that list, FA remembers it too. Thanks to the player who reported it.
- Added: gold an hour for each fishing spot, on the Catch log's All spots view, best first. It comes from your own catches at today's prices; hover a spot for the details. A spot needs 10 catches and 10 minutes before it shows a rate. Trunks are counted but not valued.
- Added: Reset session for Fishing, on the Progress tab and the skill pop-out. Skill-ups, catches, worth and pace start over; the catch log is kept.
- Fixed: the "Pools seen here" line on the Fishing catch log could run past the edge of the window. It wraps now.
- Fixed: prices and price history were sometimes saved under a blank realm name, so FA only saw part of what it had learned. They're merged into one memory per Auction House now, for every profession.
- Fixed: an item last seen at a goblin Auction House weeks ago could ignore Auctionator's fresh price and use an old one from your own house instead (a Rumsey Rum Black Label caught while fishing showed worth 50c instead of about 2s 90c). Today's scan wins now.
- Changed: Fishing's session "worth" counts trunks, crates and locked chests by what's inside. A trunk shows as "+1 trunk to open" until you open it, then its gold and items are added. Catches are valued at the Auction House price after the 5% cut, or the vendor price when that pays more, and at the vendor price with "Sell to a vendor" ticked.
- Changed: Fishing shows your total skill with bonuses everywhere it shows your skill: "225 / 300 + 43 buffs = 268" (lure, Well Fed, pole and gear together).
- Fixed: a material two craft queues need (like Simple Wood for Basic Campfires and Enchanted Lutes) counted your whole stack for each queue, so both showed done. It's shared out now, between queues and shopping lists alike, and the line says how many to buy in all.
- Fixed: trainers inside a dungeon weren't saved to Trade Contacts, because the game hides their name there. Annora, the Artisan Enchanting trainer in Uldaman, is saved now, so plans can use her recipes. Open her training window once.

## 0.9.60 (2026-12-07)
- Changed: every crafting profession names its Expert and Artisan trainers on the main tab, with a Waypoint, instead of "a trainer titled...". Enchanting: Hgarth (Sun Rock Retreat) or Kitta Firewind (Elwynn Forest) for Expert, Annora (inside Uldaman) for Artisan, with the Waypoint on the back entrance in the eastern Badlands, the quickest way to her. Alchemy, Blacksmithing, Engineering and Leatherworking name theirs too.
- Changed: at a Journeyman cap, the main tab names the nearest trainer you've met who can teach it, with a Waypoint, instead of "any trainer". For Expert and up it only names a trainer whose title shows they teach that rank.
- Fixed: clicking a tool you make yourself on the shopping list, like the Runed Silver Rod, said no vendor sells it. It says how to make it now, and when you haven't learned it yet the list adds a line to train it, with the trainer and cost.
- Fixed: leveling plans above Journeyman only used recipes you already knew, so Tailoring 150 to 225 planned Mageweave Bags and armor instead of the Expert trainer's recipes (Blacksmithing near 300 the same). The built-in trainer list now includes the Expert trainers we've opened (Tailoring up to 190, Enchanting up to 225), and when recipes in a plan's range aren't on any trainer list yet, the plan says whose list to open. Thanks to the player who reported it.
- Fixed: Fishing kept setting the soft-target interact range back on every cast, fighting other addons that manage it. It now only raises those settings when they're too low for reel-in, and leaves one alone once another addon changes it. Thanks to the player who reported it.
- Fixed: First Aid and Cooking at 150 had no waypoint to the Expert book until you had met its seller. They go to the seller now: Balai Lok'Wein (Brackenwall Village) or Deneb Walker (Stromgarde Keep) for First Aid, Wulan (Shadowprey Village) or Shandrina (Ashenvale) for the Expert Cookbook.
- Fixed: the Alliance Alchemy Artisan trainer was listed as Ainethil, who teaches Expert. It's Kylanna Windwhisper, Feathermoon Stronghold, Feralas.

## 0.9.59 (2026-12-01)
- Fixed: a Lua error ("attempt to index local 'a' (a secret string value)") when the game hid a chat line, like when someone died in your group. ForeverArtisan skips those lines now.

## 0.9.58 (2026-12-01)
- Fixed: a craft queue material could show as "item:12037" instead of its name (Mystery Meat) when the game hadn't loaded it yet. It shows the name now, and fills it in as soon as the game knows it.
- Fixed: the recipe tooltip line listing which of your characters know a recipe, or can learn it, didn't show on a vendor's window. It shows there now too. Thanks to the player who asked.

## 0.9.56 (2026-11-28)
- Added: right-click a recipe you don't know in the Recipe book to see where to get it in chat, with a waypoint to the trainer or vendor when there is one.
- Changed: at a rank's cap, the empty Best crafts list names who to see for the next rank ("Train Expert: Josef Gregorian, Undercity."), with the level you need if you're short of it, like the main and Progress tabs.
- Fixed: capped at Expert or Artisan, the window said "a Tailoring trainer in a capital city" with no name and no Waypoint. It now names the nearest trainer who teaches that rank, and the Waypoint button and the next-rank row go there. A trainer's title is one rank past what they teach: an Expert Tailor teaches up to Journeyman, so Expert comes from an Artisan Tailor. Tailoring names its trainers outright: Josef Gregorian (Undercity) or Georgio Bolero (Stormwind) for Expert, Daryl Stack (Tarren Mill) or Timothy Worthington (Theramore) for Artisan. The same check covers Herbalism, Mining, Skinning, Cooking and First Aid: a "Junior" trainer (Apprentice only) is never sent as your next-rank trainer.
- Added: every profession says when you're too low to train the next rank: "You're level 32, so that's 3 more levels first." It shows on the Progress tab (the capped note and the next-rank row's tooltip), on the main tab, and in chat. Fishing already did this.
- Added: "Sell at the Auction House" and "Sell to a vendor" under Best crafts, one or the other. Pick vendor and Profit, Return and Level + profit count what you make at the vendor's price instead of the Auction House's, and Cheapest to level takes the vendor's price off the cost. Every profession and the Market tab follow it. Thanks to the player who asked. With it ticked, the line under the mode buttons and the empty Level + profit list talk about the vendor's price instead of the Auction House, and rows drop the "better at goblin AH" tag. The Market tab has the same two boxes, shared with every profession.
- Fixed: long lines in the goals window (like "AH or make: 100 Silk Cloth") were cut off. The window widens to fit them.
- Added: a craft queue. Right-click a recipe in Best crafts or the Recipe book, say how many, and the goals window shows a "<profession> queue": the crafts and every material they need, against what's in your bags and bank, with the expected profit. Each craft counts down as you make it and leaves the queue when it's done. Right-click a craft to take it out, or the heading to clear the queue. /fa queue lists it. The expected profit follows "Sell at the Auction House" or "Sell to a vendor". Materials you can make yourself, like bolts, show "AH or make", and the cloth in your bags counts toward them.

## 0.9.55 (2026-11-25)
- Added: right-click a heading in the goals window to close out that group. A profession's plan or shopping list takes the whole profession out (Pop in), and a gathering heading clears its goals. Left-click still folds it.
- Fixed: Trade Contacts could print an error in dungeons ("attempt to index local 't' (a secret string value)") when the game hid an NPC's details. It skips what it can't read now.
- Fixed: recipes bought with Merchant's Favor (like the smoothies) showed as free in the recipe book and Trade Contacts. They show their Favor price now.
- Fixed: Skinning said "No Skinning Knife" when you had a Yeti Skinner (or another item that serves as a Skinning Knife), in your bags or worn. Mining's pick check works the same way now. Thanks to the player who reported it.
- Added: recipe tooltips (patterns, plans, formulas, schematics, recipes, manuals) list your other characters with that profession: who knows it, who can learn it now, and who needs more skill. Thanks to the player who asked.
- Changed: one Pop out button on every crafting Progress tab puts both the plan and the whole shopping list in the goals window (Pop in takes both out). The plan's separate window and the shopping list's Track all button are gone. Click a heading in the goals window to fold that group. Click a plan row for a waypoint to the trainer when you still have to learn it, or to open its profession when you know it. Training shows once, in the plan, not again on the shopping list.
- Fixed: the goals window put leather, herbs and ore under Skinning, Herbalism or Mining even on a character without that profession. They stay with the shopping list now.
- Changed: materials you can make or buy, like bolts, are one line on the shopping list: "Bolt of Woolen Cloth 0 / 49 · AH or make: 147 Wool Cloth". Bolts or cloth in your bags both count toward it. That includes recipes you haven't trained yet (the training is on the list too, and stays there with the plan popped out). Materials the plan makes for skill-ups along the way stay "craft".
- Fixed: a recipe you train counts as learned right away. Plans and shopping lists no longer say "Train now" until you open the profession window.
- Changed: a tool you know how to make (Runed Copper Rod) says so on the shopping list, and its materials (Copper Rod, Mote of Magic) are on the list too.
- Added: hovering Strange Dust with Enchanting says how many Motes of Magic your plan needs. Dust to Motes can't be undone, so convert only those.
- Fixed: the disenchant tooltip compared soulbound items against an Auction House price they can never get. Soulbound items compare against the vendor.
- Changed: the "combine 3 into a Greater" essence hint only shows when it's worth at least 5 silver, and says how: right-click 3 to combine, or 1 to split.
- Changed: /fa goals reset also unfolds the goals list, so a list folded away in a corner comes back in full.
- Fixed: when a plan's own step makes some of a material later steps need (11 Bolts of Silk Cloth for skill, 100 for the robes and packs after it), the shopping list asked you to buy all 100 bolts. Now it makes the rest the same way and asks for the cloth instead.
- Changed: training lines on the goals list are in the order you'll learn them, not A to Z.
- Changed: the minimap button uses the FA emblem, the same as the addon list and the on-screen windows. Right-click it to open the search box ready to type in (it opened Trade Contacts before; /fa contacts still does).

## 0.9.54 (2026-11-22)
- Changed: a search with no results says what the box covers (professions, vendors, trainers, innkeepers, flight masters, banks) and that quest givers aren't in it.
- Fixed: the Fishing window's "Alerts: pools and rare catches" and "Alert sound" boxes couldn't be turned back on once off. Thanks to the player who reported it.

## 0.9.53 (2026-11-22)
- Fixed: 0.9.52 showed its version as 0.9.51 in game, so its What's new didn't show. Same features, right number.
- Fixed: searching "flight" missed flight masters titled Wind Rider Master (or Gryphon Master and the like), so the one in town didn't show. "inn", "bank", "auction" and "stable" find theirs the same way.

## 0.9.52 (2026-11-22)
- Added: one search box at the top of the /fa panel. Type a word and see your crafts (with profit), Auction House prices you've seen, recipes in your profession windows, recipes you can learn from a trainer, and vendors from Trade Contacts, all in one list. Click a craft for its price chart, a recipe to open its profession, an item at the Auction House to search it, a vendor or trainer for a waypoint. With Questie installed it also finds the nearest innkeeper, flight master, bank, auctioneer or stable master. In Trade Contacts, a recipe a trainer teaches reads "learn at Cooking 125". /fa find <words> opens it with your search filled in. The Contacts tab's own search box is gone, since the box at the top covers it.
- Added: Pop out on a crafting Progress tab shows its Plan to skill in a small see-through window on screen, like the goals list: same steps, colors and hover text, and it keeps up as you skill with the profession window closed. Click its heading to open that profession, right-click it to put the plan back. /fa plan lock | unlock | reset.
- Added: Pop out on the Fishing window's Cast marker tab: the marker controls in a small see-through window you can drag anywhere.
- Changed: the fishing derby section, chat alerts and clock are gone from the Fishing window. The game announces the derby itself. /fa fish derby still says when the next one is.
- Added: Pop out on the Fishing, Herbalism, Mining and Skinning Progress tabs: your skill, its bar, this session and your pace in a small see-through window. For Fishing, the lure timer and pole swap move into it too.
- Fixed: when the game hadn't given your realm name yet, a character could end up with two sets of saved data, and each session used whichever it found. Plans and the goals list then changed between sessions (a recipe you'd learned could be missing from the plan, and the goals list kept old amounts). The two are merged into one, keeping the newer data.
- Fixed: the nearest trainer for your next rank could be one in another city (Rhiannon Davis in Undercity while you stood on The Drag next to Magar). Trainers from your lists and the built-in list now count together, and the nearest wins.
- Added: every profession shows who to see for the next rank when you're capped, with a Waypoint button. Cooking and First Aid point to the book seller at 150 and the quest giver at 225; Herbalism, Mining and Skinning point to the nearest trainer.
- Added: the Modules tab groups professions your other characters know under "Learned on your other characters", with who has it and their skill (hover for all of them). The rest are under "Not learned on any character".
- Fixed: the Modules tab's bottom lines ran together after the search box moved the tabs down.

## 0.9.51 (2026-11-22)
- Fixed: opening a profession someone linked in chat no longer saves it as yours or puts it in your Market list. If your own recipes look off, open your own profession window once and they correct themselves. Thanks to the player who reported it.
- Added: a Tooltips tab in /fa with an on/off switch for each kind of line ForeverArtisan adds to tooltips: Auction House price, where to sell, Dropped by, Sold by, recipe colors, used in, herbs/ore/leather and disenchant value. Thanks to the player who asked.
- Fixed: the Fishing weapon swap left your off-hand item in your bags when you'd set a main hand on the Fishing tab. The swap slots also show what you wore in full color now, not gray.
- Fixed: the "Remind me to check for updates" switch can be turned off again.
- Fixed: buying the materials on a shopping list could reshuffle the plan, so a list you'd finished grew again (30 vials, then 44). Plans now stay put unless another recipe gets clearly cheaper (20% or more at Auction House prices).
- Fixed: a trainer you'd only talked to (without opening their training list) was left out of "nearest trainer", so FA could send you to another city. Their training list from the built-in trainer list counts now.
- Added: click a line on the Goals list for a waypoint to the nearest vendor who sells it (at the Auction House it searches for it instead). Right-click still removes it.
- Added: right-click a Train line on a shopping list to put it on the Goals list too (Track all includes training). Click it there for a waypoint to the trainer.
- Changed: an item on two Goals lists (like Hot Spices for Cooking and First Aid) counts what you hold once, and each line says how many to buy in all.
- Fixed: right after login, a character could get a second, empty record (no fishing pole or swap weapons saved) if the game hadn't given the realm name yet.

## 0.9.50 (2026-11-20)
- Fixed: shopping lists counted materials in your bank as already in hand ("5 / 5" with none in your bags). The count is what's in your bags now; "in bank" says what to pick up, in blue when the bank covers it.
- Fixed: skill-up plans no longer switch recipes when prices move and leave the materials you bought unused. Materials you own count as free when the plan picks a recipe, so it keeps using them.
- Fixed: hundreds of materials in the built-in recipe lists showed as "item:1234" until the game loaded them. They have their names now, and an item the game is still loading says "Loading item..." instead.
- Added: capped at your rank? The profession window has a Waypoint button to the nearest trainer for the next rank, and the Progress tab's shopping list starts with that trainer (click for a waypoint).
- Added: Fishing's Progress tab has a Waypoint button to whoever teaches your next rank (a Fishing trainer, Old Man Heming in Booty Bay, or Nat Pagle).

## 0.9.49 (2026-11-18)
- Added: drag any profession, gathering, Trade Contacts or Fishing window, or the /fa panel, taller from its bottom-right corner and every list shows more rows. The size is remembered. Thanks to the player who asked.
- Changed: with Questie, items many mobs drop (like wolf meat) now name the few nearest you instead of nothing.
- Changed: the fishing pool alert plays a soft ping instead of the ready check sound. New "Alert sound" checkbox on the Fishing tab turns the sound off and keeps the on-screen alert. Thanks to the player who asked.
- Changed: "Boost splash sound" is now a Splash sound button: Off, Soft, Medium or Loud. While fishing you hear sounds from your character, so your own bobber sounds closer than other players'. Thanks to the player who asked.
- Added: start fishing without a fishing buff and FA names the best one in your bags (fish food or the Shiny Silver Coin). Thanks to the player who suggested it.

## 0.9.48 (2026-11-16)
- Changed: ForeverArtisan windows are no longer always on top. Click the Auction House, a profession window or an FA window to bring it to the front. Thanks to the player who suggested it.

## 0.9.47 (2026-11-14)
- Added: a Support section on the Info tab with a link to copy (foreverartisan.app/support), and /fa support. No popups. ForeverArtisan is free and always will be, and support never unlocks features.

## 0.9.46 (2026-11-14)
- Changed: the Market tab and disenchant values are out of beta: no more BETA tags.
- Fixed: the Skinning tooltip line now only shows on corpses the game marks "Skinnable", so it's never wrong: no more lines on beasts that can't be skinned (like Plains Creepers), and it shows on Forever's skinnable humanoids (like Moonrage worgen). Thanks to the player who reported it.
- Changed: the Legacy points tooltip no longer says its rules are from the beta. They're confirmed for launch.

## 0.9.45 (2026-11-13)
- Fixed: the Keen Skinning Knife and Gnomish Army Knife count as a Skinning Knife, so no more "No Skinning Knife" reminder while you carry one. Thanks to the player who reported it.
- Fixed: Rock Chipper, Vindael's Spectral Pickaxe and Gnomish Army Knife count as a Mining Pick. The list now comes from the game's own tool data.
- Fixed: scrolling lists (Recipe book, Progress plan and shopping list, Best crafts, logs) no longer rebuilds the whole list on every turn of the mouse wheel, so no more stutter while scrolling, most noticeable while flying. Thanks to the player who reported it.
- Changed: less work in the background. With a profession window open on the Recipe book, looting no longer rebuilds it. The on-screen goals list re-plans once your bags have been quiet for a few seconds, not after every item you loot.

## 0.9.44 (2026-11-12)
- CurseForge missed 0.9.40 to 0.9.43, so this update brings all of them. If you use the CurseForge app, here's what's new:
- Added: recipe tooltips show where each recipe turns yellow, green and gray, and where you are on it ("At 153: orange for 17 more points"). In every profession window, and on recipe items in your bags, at vendors and on the Auction House.
- Changed: plans know exactly where every recipe turns yellow and green, from the game's own data, so orange steps are exact counts. Steps that run into yellow or green say "about" ("about x8").
- Changed: smarter plans for materials made from other made materials (Heavy Leather from Medium from Light): crafted from what you hold, the rest goes on the shopping list.
- Added: Recipes on the AH (Market tab) shows each recipe in the color it would be at your skill.
- Fixed: the fishing weapon swap puts back weapons with a random suffix (like "Sturdy Quarterstaff of the Wolf").
- Fixed: material costs no longer count a trainer's price for learning a recipe of the same name (dyes, bolts, cured hides, grinding stones and others), so profit and return are right.
- Fixed: plans send you to the nearest trainer for a recipe. GatherMate2 spots work on game clients in every language.

## 0.9.43 (2026-11-12)
- Fixed: the fishing weapon swap now puts back weapons with a random suffix (like "Sturdy Quarterstaff of the Wolf"). Before, the swap back did nothing for them. Thanks to the player who tracked it down.
- Fixed: plans send you to the nearest trainer for a recipe, not the cheapest one across the map. The "Train now" waypoint goes there too.

## 0.9.42 (2026-11-11)
- Fixed: materials that share a name with a recipe a trainer teaches (Cerulean Dye, bolts of cloth, cured hides, grinding stones, Sulfuric Acid and others) no longer count at the price of learning the recipe. Material costs, profit, return and Cheapest to level use what they cost to buy. Thanks to the player who reported it.

## 0.9.41 (2026-11-10)
- Added: recipe tooltips show where each recipe turns yellow, green and gray, and where you are on it ("At 153: orange for 17 more points"). In every profession window, and on recipe items in your bags, at vendors and on the Auction House.
- Added: Recipes on the AH (Market tab) shows each recipe in the color it would be at your skill.
- Fixed: GatherMate2 herb and ore spots work on game clients in other languages (German, French and so on). Thanks to the player who reported it.

## 0.9.40 (2026-11-09)
- Changed: plans now know exactly where every recipe turns yellow and green, from the game's own data, so orange steps are exact counts. Steps that run into yellow or green say "about" ("about x8"): yellow and green skill-ups are estimates.
- Changed: smarter plans for materials made from other made materials (Heavy Leather from Medium from Light). The plan crafts them from what you hold and puts the rest on the shopping list to buy, instead of crafting all the way up from scraps. Thanks to the player who suggested it.

## 0.9.39 (2026-11-08)
- Fixed: the on-screen goals list now updates what you still need when you loot, buy or craft a material that goes into another one (like Light Leather and Ruined Leather Scraps). Before, the need only refreshed when you reopened the profession window. Thanks to the player who reported it.

## 0.9.38 (2026-11-08)
- Fixed: shopping lists counted items in your reagent bag as "in bank" too, so they showed more than you had. Open your bank once after updating and the bank numbers are right again. Thanks to the player who reported it.

## 0.9.37 (2026-11-08)
- Added: with Questie installed, Herbalism and Mining show where herbs and ores spawn even if you haven't gathered them yet, with a waypoint to the nearest spot. GatherMate2 still comes first when you have it.
- Added: with Questie installed, Nearest trainer finds your class trainers too, even ones you haven't met.
- Changed: trainers and vendors on another continent are listed with your faction's capital cities first, then by zone.
- Changed: /fafish derby says whether the time comes from the in-game calendar or is an estimate.

## 0.9.36 (2026-11-08)
- Added: with Questie installed, vendors you haven't met yet now answer "where do I buy this" for profession materials. Shopping lists, waypoints, item tooltips and Trade Contacts search point to the nearest one, so Mild Spices in Undercity points to an Undercity vendor, not one across the ocean. Vendors you've met still come first nearby, with their prices.
- Fixed: clicking a material on a shopping list now sets a waypoint to the nearest vendor, not the cheapest one you'd met anywhere.
- Fixed: on the Market tab, long recipe names no longer run into the price numbers.
- Changed: the Market tab says what its list is: crafts you already know, ranked by profit (red loses money).
- Changed: built-in profession trainers are labeled "built-in" instead of "seen on the Forever beta". The list now includes trainers from the live game.

## 0.9.35 (2026-11-07)
- Added: fishing pool alerts. A ready-check sound and a blue banner with the pool's name when one comes into view, and the Catch log remembers where you saw them.
- Added: rare catch alerts for chests, quest items and uncommon fish, in the item's own color.
- Added: fishing session stats on the Progress tab: catches, skill-ups and what your catch is worth, per hour.
- Added: day and night fish. The Catch log marks fish that only bite at night or by day, and says when to come back.
- Added: "Where to sell" on every item's tooltip once you've seen it at both your Auction House and a goblin one: both prices after their cuts, and which pays more.
- Added: a reminder to check for updates once your version is more than a week old. One line at login, at most once a week. Turn it off in Settings or with /fa updates off.
- Changed: every profession's built-in recipe list now comes from the live game. Cooking's skill-up levels changed on 17 recipes, Enchanting has 3 new recipes, Leatherworking and Alchemy picked up Forever's renamed recipes, and Blacksmithing has the Sulfuron Hammer.
- Added: two more Undercity trainers to Trade Contacts' built-in list (Engineering and Alchemy).
- Changed: in the game's AddOns list, every ForeverArtisan module now sits under Core, which is marked (Required).

## 0.9.34 (2026-11-05)
- Fixed: with a profession window open, the addon kept asking the server about recipe items that don't exist on Forever (the Season of Discovery ones), every couple of seconds. Thanks to the player who tracked it down.
- Fixed: Season of Discovery recipes the profession window lists (they don't exist on Forever) no longer show up in plans, Best crafts, Make now, the Market tab or the recipe book.
- Fixed: Forever's smaller herb nodes (Wilted Peacebloom, Stunted Silverleaf) now get the same skill color on their tooltip as the full-size ones.
- Added: a Settings checkbox to hide disenchant values on item tooltips (same as /fa disenchant off). Thanks to the player who asked.
- Added: the Durotar fishing trainer to Trade Contacts' built-in trainers. A trainer standing outside any town was left out before.
- Added: materials for three more camp items (Toxin Study, Greenhouse, Seed Hybridizer), read from the live game.

## 0.9.33 (2026-11-03)
- Fixed: two of the same weapon (like two Skinning Knives) now both come back after the fishing pole. 0.9.32 still left the main hand empty. Thanks to the player who kept testing it.

## 0.9.32 (2026-10-22)
- Changed: the fishing weapon swap puts back what you wore right before the pole, so changing weapons doesn't mean dragging them into the slots again. Slots you fill by hand still win until you wear something else. Thanks to the player who suggested it.
- Fixed: fishing weapon swap with two of the same weapon (like two Skinning Knives) now puts both back. Before, only the off hand came back. Thanks to the player who tested it.

## 0.9.31 (2026-10-22)
- New: **on-screen goals list**, like quest objectives. Right-click any item on a crafting shopping list (Progress tab) to keep it on screen, or click **Track all**. It counts your bags and bank, so buying, looting, fishing or gathering all move the number, and finished lines turn green and drop off. Gathering and fishing goals show there too, on characters that have that profession. Right-click a line to remove it. Drag it to move it; `/fa goals` shows or hides it, and `/fa goals lock | unlock | reset | clear`. Thanks to the player who asked.
- Fixed: **fishing weapon swap** now gives dual-wielders both weapons back, and anything in the off hand (a second weapon, a shield, an orb or book) comes back after the pole. Before, the pole blocked the off hand and only the main hand returned. Swapping back also works when your weapons weren't read at login. Thanks to the players who reported it.
- Fishing: the Main hand and Off hand slots fill in with what you're wearing when you open the window, without dragging.
- Fishing: adding a goal from **Suggest from Cooking** takes you back to your goals list, and fish that are already goals say so.

## 0.9.30 (2026-10-19)
- Changed: **Cheapest to level** ranks by what the materials cost per skill-up, with nothing taken off for selling what you make. Resale is a guess, worst at launch when everyone sells the same crafts. Hover a row for the skill-up chance in words, what selling or disenchanting would bring back, and a note that chances are averages. Level + profit still counts selling and disenchanting. Thanks to the player who asked.

## 0.9.29 (2026-10-18)
- New: **plan ahead for a profession you don't have yet.** Open its window on any character (`/fa eng`, `/fa lw` ...) and click **Start planning**, or go to the Progress tab: it plans from skill 1 to the skill you type, and the shopping list is the raw materials to save while you level something else. Materials the plan makes along the way (bolts, leather, tubes) count as crafted. It uses the recipes seen on the Forever beta, or an alt's once one has opened that window, with trainer levels from the beta. Past the trainer recipes we know, it says to open a higher-rank trainer's list (no need to learn the profession). Thanks to the player who suggested it.
- New: **Disenchant** sort in Best crafts (Blacksmithing, Leatherworking, Tailoring, Engineering, Enchanting): crafts ranked by what they disenchant into, minus the materials. Recipe tooltips show the disenchant value too.
- New: **Cheapest to level counts disenchanting.** When what you make is worth more disenchanted than sold, the cost per point uses that, and the row says "disenchant it". Level + profit counts it too. Thanks to the player who asked.
- The disenchant tooltip always shows what the item sells for as it is (the Auction House after its cut, or the vendor), and says "About even" when the two are close.
- Best crafts buttons are shorter (Profit, Return, Cheapest to level, Level + profit) to make room for Disenchant.
- Plans: something an earlier step of the plan makes (Copper Tubes, Light Leather) shows as made by the plan, not something to buy.
- Fixed: the Make now list on each profession's first tab now scrolls with the mouse wheel (it said "scroll down" but didn't), and shows more recipes when you drag the window taller. Gathering modules' "Logged here" list scrolls too. Thanks to the player who caught it.
- The "more below" line under every list is also a button: click it to go down a page, or back to the top at the end (handy when a mouse wheel acts up).

## 0.9.28 (2026-10-18)
- New (beta): **Disenchanting.** Hover a green, blue or purple weapon or armor piece to see what it disenchants into, the chance of each, and what that's worth at the Auction House, with "Worth more disenchanted" or "Worth more sold". Where a greater essence and three lesser ones sell for different amounts, it says which way to combine or split. It works for every item, Forever's new ones too, because it follows the game's disenchant rules by item level and quality. Shows for every character, since greens often go to an enchanter alt or friend. `/fa disenchant off` hides it.
- Your disenchants are saved and checked against the usual table, to catch where Forever's differs. The Enchanting Craft log tab lists each one with what it gave, plus the totals; one that didn't match shows in red. `/fa disenchant log` lists them in chat. Thanks to the player who suggested it.
- Market tab: hovering a craft also shows what it would bring disenchanted, against its materials.
- New: **Best return** in every profession's Best crafts and on the Market tab: crafts ranked by return on the materials (+150% means 1g of materials brings back 2g 50s). Every row shows both the profit per craft and the return, so pocket-change crafts stand out. Recipe tooltips show the return too. Thanks to the player who suggested it.
- New: **Hide crafts making under** a minimum you choose: type 50s, 1g or 1g 20s. It applies to Best crafts in every profession and to the Market tab. Empty shows everything.
- Vendor materials like thread, dye, vials and flux have a price before you've met a vendor that sells them (the usual vendor price, marked "about"), so Cheapest to level, plans and shopping lists include recipes that use them. A vendor you meet shows their own price. Thanks to the player who asked.
- Enchants show their own icon in the Craft log, plans and Recipe book instead of a question mark.
- The Modules tab's "Works best with" hover says everything each optional addon adds.

## 0.9.27 (2026-10-17)
- "Make now" counts more than your bags. Open your bank once and recipes you could make with your bank's mats show "6 with bank mats". When vendor mats like Coarse Thread are all you're missing, a row shows "buy Coarse Thread: make 10", or "bank + vendor mats: make 8" when it also needs a bank trip. With Syndicator, a recipe you have none of but your alts have enough for shows "Peacebloom on alts". Thanks to the player who suggested it.
- Hover a "Make now" row for what to buy (how many and the cost), what to take out of your bank, and which alts hold more of the mat you're short on, with how many more crafts that adds (with Syndicator).
- The Progress plan and shopping lists count your bank too, so mats in the bank aren't crafted or bought again. Shopping rows show "· 23 in bank" while your bags alone are short.
- New: **Recipe watch**. While you browse the Auction House (or Auctionator scans it), recipes that you or your alts (same realm and faction) don't know yet are noted with their price. One chat line after the scan names the ones someone can learn now (with "for" and the alt's name). Each recipe is named once, and again only if it gets a quarter cheaper or someone's skill reaches it. `/fa recipewatch quiet` keeps the list without chat lines, `/fa recipewatch off` turns it off.
- Recipe watch list: type `/fa market` and click the gold line at the top. Cheapest first, recipes the skill is too low for at the bottom with the skill they need in red, and the price at a trainer or vendor you've met (green when that's cheaper). The button at the top shows one character at a time. Click a row with the Auction House open to search for it. An alt counts once it has logged in and opened that profession's window with ForeverArtisan.
- Alts show by first and last name with Syndicator, so two characters with the same first name are told apart.
- Fixed: "on alts" counts could include the character you're playing.
- Fixed: cloth could show "Skin:" as where to get it, when you looted a corpse right after skinning.
- Fixed: right after login, the Modules tab could show Questie as not installed while it was still loading. It now says "loading".

## 0.9.26 (2026-10-17)
- Fixed: a full Auction House scan that uses the game's full-scan list (some auction addons' "full scan") could hitch the game for 30 to 90 seconds. ForeverArtisan's `/fa ahtest` listener started a new read of the list every time the game updated it, thousands of times per scan. Now one read runs at a time. Thanks to the player who traced it.

## 0.9.25 (2026-10-17)
- The ForeverArtisan Discord gets a small window once (20 seconds after login, never in combat) with the link to copy, and once more on launch day. It replaces the one-time chat line. `/fa discord` still shows the link any time.
- New on the /fa Modules tab: **Legacy points**, an estimate of the points your account has earned (1 per class at level 25, 45 and 60, and 1 per crafting profession at skill 150, 225 and 300, from the beta rules) and the next milestone for this character. Hover for every class and profession. It counts characters that have logged in with ForeverArtisan.
- New on the /fa Modules tab: **Crafting cooldowns** (transmutes, Mooncloth and others) across your characters, read when you use one or open the profession window. A chat line says when one is ready again.
- Crafting tabs show skill-ups per hour instead of crafts per hour, after 5 minutes of crafting. A quick batch used to show over 1,000 crafts an hour, which didn't say much.
- `/fa nameplates off` turns friendly nameplates back off, NPCs included. `/fa nameplates` turns on a hidden game setting for NPC nameplates that Shift+V doesn't touch, so there was no easy way back before. Turning them on now also says it shows nameplates over other players.
- Fishing lures: "Best" is now the best lure your Fishing skill can use, and auto-lure picks that one. Clicking the lure button skips lures you can't use yet; hover it to see what each one needs. With only lures you can't use yet, it casts without one and tells you which skill you need.
- Fishing weapon swap: a new Ranged box shows your wand, bow or gun. It stays on while you fish, since the pole only uses your hands. Dropping a wand on the Main hand or Off hand box now says so instead of "That can't go in the main hand slot."
- Trade Contacts search finds recipes too. With Questie installed, typing part of a recipe name ("boar") shows who sells it for your faction, what drops it, or who gives the quest for it, after the NPCs you've met. Click a row for a waypoint. Recipes only the other faction can get are marked "Alliance only" or "Horde only". With nothing found, the search points you to the Recipe book search, which also lists recipes you train.
- Tauren Cultivation: herb tooltips show the player level each herb needs right away (its Herbalism skill divided by 5, from the Oct 15 beta patch). Before, ForeverArtisan only learned it from your own casts.
- Tauren Cultivation: with the new 15-minute cooldown, "Cultivation is ready again" only shows in chat while you're out gathering (you picked a herb in the last 10 minutes). Otherwise you hear it the next time you start picking a herb.

## 0.9.24 (2026-10-14)
- The minimap button is a clean gold "FA", easy to spot at minimap size. The addon list icon uses the FA emblem, the same mark as the site, Discord and the store pages.
- `/fa feedback` (or `/fa ideas`) shows the Discord link. Ideas go in #suggestions. The link also shows once in chat after you log in. `/fa bug` still points to the bug form.
- Another addon using `/fa`? ForeverArtisan also opens with `/artisan` or the new `/foreverartisan`. When another addon takes `/fa`, it says so once in chat after you log in. `/fa help` lists both.

## 0.9.23 (2026-10-13)
- Recipe book (every crafting profession, Cooking and First Aid included): a search box at the top. Type part of a recipe's name or one of its materials ("smallfish", "raptor", "silk") and the list shows only what matches, learned and not learned. The counts follow the search. Escape clears it, and it starts empty each time you open the window.
- `/fa` panel, Contacts tab: a search box right on the tab. Type an item, vendor, town or profession and the results show in place of the buttons, the same results as Trade Contacts' Search, without opening a second window. Click a result for a waypoint, hover it for details, scroll for more. Escape clears it and the buttons come back.
- Fix: Herbalism, Mining and Skinning count every node with auto loot. When the loot window opened already empty, the herb, ore or skin was missed (not in the gather log, goals or "since last skill-up"). Fishing already handled this.
- Fix: a recipe that drops while you auto loot is now remembered (Recipe book: "Dropped by Savannah Raptor, The Barrens"). With auto loot the loot window can open already empty, and the drop was skipped. A recipe looted without a target is now kept too, as "a mob". Materials from mobs (bat wings, meat) had the same gap and are fixed with it.

## 0.9.22 (2026-10-12)
- Market price chart: the line above the chart says what it shows ("Chart: Sagefish Delight  sells for 7s each"), so a material's "down 17%" no longer reads like the craft's.
- Click a material under the chart to chart it instead; click it again to go back to the craft.
- A faint line marks the week before's average ("week before: 3s 10c"), which is what "up/down this week" compares against.
- When the last day moved the other way from the week, the words say so: "down 16% this week, up 29% since yesterday". Before, the week could say down while the chart's last segment went up.
- Fishing: the "Lure to use" button is wider, so a long lure name ("Best: Aquadynamic Fish Attractor (+100)") stays inside it instead of spilling over the label.

## 0.9.21 (2026-10-12)
- The `/fa` panel has tabs: **Modules** (turn modules on or off, with the "Works best with" line as before), **Market** (beta), **Contacts** (Trade Contacts: what it knows and where each part came from: vendors and trainers you've met, trainers from the Forever beta, trainers from Questie; then Search, Contacts, Limited stock and Nearest trainer, each opening Trade Contacts right where you want it), **Settings** and **Info** (version, the Discord and site, and the three newest releases).
- Market tab (beta), or `/fa market`: every recipe you know, in every crafting profession, in one list ranked by profit per craft after the Auction House cut, with the same confidence dots and goblin Auction House tags as each Best crafts tab. Hover a row for materials, sale price and profit. An arrow on a row means its price is up or down this week. Click a row for its price trend: a 14-day chart of what it sells for (each day's lowest price at your Auction House; Line or Bars, your pick is remembered; hover a day for its price and how many were listed), up or down against the week before, each material's price and direction, and buttons to open the recipe or search the Auction House. "Hide shaky prices" drops the guesses. Marked BETA until two weeks after launch: beta and launch-week prices swing a lot.
- Settings tab: every switch that used to need a slash command is now a box: the minimap button, Auction House prices on tooltips, trainers from Questie and from the Forever beta, what your alts hold (Syndicator), herb and ore spots (GatherMate2) and job titles under NPC names, with the nameplates button. A switch for an addon you don't have is grayed out and says what it needs. The slash commands still work.
- The ForeverArtisan Discord is live: discord.gg/egbRhRtr2J. It's on the Info tab, with a call for ideas until launch day, and `/fa discord` opens it. The game can't open links: click the box, press Ctrl+C, paste it in your browser.
- One minimap button: the Trade Contacts map-pin button is gone. Right-click the FA button for Trade Contacts, or use the Contacts tab.
- Trade Contacts: a vendor or trainer you last saw before a game update now says when you met them, "met Oct 2", instead of "(before update)". Its tooltip says what that means: still listed and in Nearest trainer, and after two or more updates left out of item tooltips and item search until you see them again.
- The welcome notice is gone. A fresh install opens the `/fa` panel once instead; `/fa welcome` and `/fa about` open the Info tab. After this update, the What's new note in chat mentions the tabs and the Discord.

## 0.9.20 (2026-10-11)
- Fishing: catches count again when auto loot takes the fish before the loot window shows (it does on some characters). The Catch log, goals and catch rates read the "You receive loot" line right after a cast instead. Loot from anything else isn't counted as a catch.
- Nearest trainer lists trainers you met before recent game updates again, marked "(before update)". During the beta, with several game updates a week, they were hidden after two updates and whole towns dropped out of the list. Your own record also shows in place of the copy from the beta list or Questie, so each trainer appears once.
- Trainers with no job title under their name (like Cook Torka in Durotar) now show in Nearest trainer and the Contacts tab's Trade filter. Talk to them once and ForeverArtisan reads the trade from what they teach.
- The `/fa` panel's "Works best with" list now includes TomTom, for waypoint arrows (ForeverArtisan has always used it when installed).
- The menu buttons in Trade Contacts (Zone, Trade, Nearest trainer) show an arrow instead of the letter "v".

## 0.9.19 (2026-10-10)
- This update adds new files: fully restart WoW after updating, /reload isn't enough.
- Trade Contacts now comes with the profession trainers we met on the Forever beta (35 so far, all 12 professions), so "Train now", "Learn from", Nearest trainer and search work before you've met anyone. They're marked "beta" (in plans: "seen on the Forever beta") until you talk to them; then your own record takes over. You only see trainers for your faction and the neutral towns. Right-click one twice on the Contacts tab to hide it; `/fa contacts seeds off` hides them all, `seeds reset` brings them back.
- Nearest trainer no longer lists cloth quartermasters as Tailoring trainers.
- Works with Questie: when Questie is installed, Trade Contacts also finds every profession trainer in its database (for your faction), in search and Nearest trainer, marked "Questie". Your own contacts and the beta trainers come first, and the Contacts tab stays your own address book. ForeverArtisan reads Questie's database once per Questie version, then remembers the list. `/fa contacts questie off` turns it off. Without Questie nothing changes.
- With Questie, recipe books also say where a recipe you don't have comes from (who sells it for your faction, which mob drops it, or which quest rewards it), and shopping lists name a vendor or the mobs that drop a material, all marked "from Questie". About three in four recipes in Forever have a known source. What you've seen yourself always comes first.
- Works with Syndicator (Baganator installs it): shopping lists show what your other characters hold of a material you still need, like "8 on alts", including leather or thread you would otherwise craft. Hover for who has it in bags, bank or mailbox, and whether it covers the rest. Same realm and faction only. `/fa alts off` turns it off.
- Works with GatherMate2 and its data pack: Herbalism's "Pick next" and Herb guide, and Mining's "Mine next" and Node guide, show the zones where an herb or ore you haven't logged yet grows, your own zone first. Hover a row for the zones and how many spots each has; click it for a waypoint to the nearest one. Your own gather log always comes first. `/fa gather off` turns it off.
- The `/fa` panel has a "Works best with" line: Auctionator for current prices, Questie for trainers and recipe sources, Syndicator for what your alts hold, GatherMate2 for herb and ore spots. Hover it for what each adds; click it to turn Questie's trainers on or off. Without Questie, Nearest trainer says what it would add.
- If an update to one of those addons changes what ForeverArtisan reads, that one feature turns itself off and a single chat line says so (once per version), with where to report it. `/fa version` lists each one as "read OK" or not, and the `/fa` panel marks it "can't read".
- Fixed for future builds: the 0.9.18 fix for material names that load late is now part of every crafting profession's template, so it stays in when the professions are rebuilt.

## 0.9.18 (2026-10-10)
- Shopping lists and plans no longer show "item:2450" in place of a material's name. When the game hasn't sent an item's name yet, ForeverArtisan asks for it and the list redraws with the real name a moment later.
- Fishing: the capped message now reads "capped: train".

## 0.9.17 (2026-10-08)
- Controller fishing without the Gamepad UI: with Options > Gamepad (Alpha) > Enable Gamepad UI off, a controller has nothing to aim with, so when your bobber lands out of reach the fishing button now casts again, and the note says "Bobber out of reach: press A to cast again". With the Gamepad UI on, the button stays as it is so the white dot works, and the note says "put the white dot on it, or recast". Keyboard and mouse fishing doesn't change.
- Tested with Xbox-style (GameSir) and PlayStation 5 controllers.

## 0.9.16 (2026-10-07)
- Controller fishing: the Fishing key, Reel-in key and Swap key boxes now take controller buttons. Click the box, then press a button on your controller (a button you use as Shift, Ctrl or Alt works as a modifier, like Shift + A). Controller support has to be turned on in the game's options. Players asked for this one most.
- Reel-in without aiming more often: after a cast, ForeverArtisan now keeps looking for your bobber for a few seconds (it used to check once), so a bobber that lands late still gets picked up and the reel-in key works without pointing at it. The soft-targeting setting it turns on while you fish is also put back on at your first cast if it didn't take at login. When the game doesn't pick the bobber, point at it (mouse or controller cursor) as before.
- Controller: when the game doesn't target your bobber (usually a cast that landed past the controller's reach, a known game limit), a yellow note above the middle of the screen says "Bobber out of reach: put the white dot (or cursor) on it, or recast". With the Gamepad UI on, the white dot in the middle of the screen works as your cursor: turn the camera until it sits on the bobber and press your fishing button. Works with or without the game's Gamepad UI (Alpha); with it on, the game's own "X Fishing Bobber" prompt also shows when the bobber is in reach. It goes away if the game picks the bobber up after all.
- Key bindings to open windows: "ForeverArtisan: open the panel (/fa)", "open Fishing" and "open Trade Contacts" are now in the game's Key Bindings (Options, Keybindings, AddOns). Put them on a key or a controller button. Every ForeverArtisan binding now starts with "ForeverArtisan:", since that list doesn't show which addon a binding belongs to. New files: restart the game after updating, /reload isn't enough.
- Characters with the same first name: Forever gives every character a first and last name, and ForeverArtisan told characters apart by first name only, so two characters named Styzza on one realm shared their skills, recipes and logs. Each character now gets its own record. Your existing data moves over by itself; if two characters had been sharing a record, the second one starts fresh: open each profession window once to rescan.
- Best crafts on a character without the profession says so, instead of showing another character's recipes.
- The `/fa` module panel lists Cooking under "Your trades" on a character that has Cooking but not Fishing. The game leaves empty profession slots blank, and the panel stopped reading at the first blank one. It also moves a trade you learn or unlearn into the right group right away, even while the panel is open.
- Prices after an Auctionator scan at a goblin Auction House: Auctionator keeps one price list for the whole realm, so a full scan at Booty Bay replaced your faction's prices (Savory Deviate Delight jumped from 4s 50c to 25s). For anything the goblin house saw more recently than your own, ForeverArtisan now uses the price your own Auction House last showed. Scan again at home and Auctionator's prices count again.
- Best crafts redraws itself once the game finishes sending item details (stack size, vendor price). Before, the first view could be a little off (postage counted as 30c a craft instead of about 2c for a stack of 20) until you clicked something.
- Best crafts leaves out Basic Campfire. It makes a kit that sells, but it needs Flint and Tinder and has a cooldown, so it's no way to earn money or level.
- Best crafts: a new tab in every crafting window ranks the recipes you know three ways: Most profit (after the Auction House cut), Cheapest to level (cost per skill point, and the ones that earn money while you level), and Profit + skill-ups. A dot shows how much to trust each price: green steady, yellow check it, gray shaky (old, few listed, or swinging this week). Click a row to open the recipe; at the Auction House it puts the name in the search box. Works best with Auctionator, whose full scan fills in prices for everything; without it, prices come from Auction House pages you browse.
- Where to sell: when the goblin Auction House (Booty Bay, Gadgetzan, Everlook) pays clearly more for something you craft, its Best crafts row says so in gold ("better at goblin AH: +16s") in place of the sale price, and the help line at the bottom explains it. Hover a recipe (Best crafts, or "What it's worth" anywhere) for "Where to sell": both houses side by side, after their cuts (5% at yours, 15% at a goblin house), with how old each price is and how many were listed. A house only wins when it pays at least 25% and 50c more a craft, with a price from the last 3 days that isn't shaky. Standing at a goblin Auction House, it also tells you when your own pays more. The house you are not standing at counts the postage to mail it to a banker there (30c a mail slot; a full stack fits in one, so a stack of 20 costs about 2c each). Goblin prices come from your own visits there (or an Auctionator scan you run there).
- Price memory: the goblin Auction Houses (Booty Bay, Gadgetzan, Everlook) are kept separate from your faction's, so a Booty Bay price no longer changes what your shopping lists and tooltips show. ForeverArtisan also keeps 14 days of prices and listed counts for the items your recipes use and make.
- Auction House prices: ForeverArtisan now also hears the later pages of a search, so when Auctionator (or anything else) scans the whole Auction House, ForeverArtisan's own price memory fills in too. It still never searches by itself.
- `/fa ahtest` (hidden check): reports what Auction House results ForeverArtisan can hear during a scan, for planning a "Best crafts" list. It only listens; it never searches.
- Welcome notice: the tagline now reads "It learns from where you've been to help you get where you're going." Plans look ahead now (trainable recipes, shopping lists, better gear), so the old "not where you're going" no longer fit. The crowdsourced-sites line now reads "Want to look further ahead on your journey?"

## 0.9.15 (2026-10-06)
- What a craft is worth: hover a recipe in any crafting window (Make now, the plan, the recipe book) and the tooltip shows what one craft's materials cost, what it sells for at the Auction House (Auctionator or your own visits, with how old the price is) and what vendors pay, then the profit per craft, or how much it costs you while leveling. Profit counts the Auction House's 5% cut, and when a vendor pays more than the Auction House after that cut, it uses the vendor.
- Profession gear: ForeverArtisan reads the tooltips of what you wear and carry, so it knows Forever's items without a list. The Fishing tab shows your pole's bonus and line ("Pole: equipped (+5, Eternium Line)") and reminds you about a better pole ("usable at 300") or a fishing line still in your bags. Herbalism, Mining and Skinning show a gear line under the tracking line: what you wear for the profession, or something better in your bags, like gloves with +Mining (from the item or a glove enchant) or pants that smelt faster. Hover it for the full list. Cosmetic items are ignored, and ForeverArtisan never equips anything for you.
- Herbalism, Mining and Skinning Progress tabs: the pace line fits on one line again ("2.3 nodes per point · ~220 nodes to 225") instead of running into the "Pick next" heading, and "Unlocks next" no longer sits on top of "more below".
- Trade Contacts search: prices always show in full at the right of each row. A long place name (like "Trade Quarter (before update)") now gets cut short instead of the price.

## 0.9.14 (2026-10-06)
- The `/fa` module panel lists the professions this character knows first, with your skill ("Tailoring 52/75"), with Camping (everyone has it) under "Your trades", then "Not learned on this character", then Trade Contacts under "Tools". Turning Trade Contacts off (checkbox or `/fa disable contacts`) now asks first and says what stops working. The panel also has "Help shape ForeverArtisan: foreverartisan.app" with the address ready to copy. A note explains that Trade Contacts saves every vendor and trainer you meet for all professions, even ones turned off, and warns when it's off.
- Auction House prices on item tooltips: hover a material anywhere (bags, bank, a recipe, chat links) and ForeverArtisan adds the cheapest buyout you've seen for it, with how old it is ("Auction House: 26c each (seen today)"). It stays quiet when Auctionator is installed, since Auctionator shows its own. `/fa prices off` turns it off.
- Click a Train line on a crafting shopping list for a waypoint to that trainer (TomTom if you have it, the map pin if not). The "Train now" line points to the trainer for what you can learn right now.
- Click a material on a crafting shopping list away from the Auction House for a waypoint to the cheapest vendor you've met who sells it. At the Auction House, clicking still puts the name in the search box. If no vendor you've met sells it, chat says so.
- Waypoints always show the TomTom arrow again, even after you cleared or hid it. For an NPC on another continent, chat says so (TomTom only draws the arrow once you're on that continent).
- A shopping list item's tooltip no longer shows its Auction House price twice.
- Herbs on a shopping list that aren't in your Herbalism log yet say "Herb: gather it (Herbalism 1), or the Auction House" instead of "Drops from mobs" (First Aid and Cooking).
- "Dropped by" on material tooltips works with auto loot: drops now also count from the "You receive loot" chat line, with your dead target as the mob. Skins, herbs, ore, fish, chests and disenchanting don't count as drops.

## 0.9.13 (2026-10-06)
- Plans include recipes you can still train: when a trainer you've opened (Trade Contacts) teaches a recipe you haven't learned, the plan uses it from the skill it needs, says "train at 40" on that step, and puts "Train Heavy Linen Bandage" with the trainer and cost at the top of the shopping list (the cost counts in the total). Plans no longer stop just because your only recipe went gray. If no trainer is on file yet, the plan tells you to open one once.
- Plans pick the cheaper way up when two recipes are close: if their skill-up chances are within 10% of each other, the one that costs less per skill point wins (using the same prices as the shopping list). With no prices yet, the best chance still wins, and anything you can make from your bags still comes first.
- Recipe colors you've seen now stick. Forever only tells addons where a recipe turns gray, so yellow and green were guessed at 40 and 20 below. Every time you open your crafting window, ForeverArtisan remembers each recipe's color at your skill and moves the guess to fit, so a bandage you saw orange at 28 isn't planned as yellow at 22. Skill-up chances for yellow and green now fall evenly from where yellow starts to gray.
- Training on the shopping list is in the order you'll learn it. Everything your skill already allows sits on one "Train now" line with the total cost (one trip to the trainer; hover it for who teaches each). The rest follow one line each with the skill you learn it at ("at 80").
- Drag the bottom-right corner of any crafting window to make it taller. The Progress tab then shows more of the plan and the shopping list, and the size is remembered. Long plans and shopping lists also scroll with the mouse wheel now ("more below, scroll down" used to say so without it working).

## 0.9.12 (2026-10-06)
- Prices in your crafting plans: every shopping list (Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking, Tailoring, Cooking and First Aid) shows what each missing material costs and a total for everything you still need to buy, with how old the prices are. No other addon needed: ForeverArtisan remembers the cheapest buyout on Auction House pages you look at yourself. With Auctionator installed it uses Auctionator's scans too (whichever price is newer wins), and a vendor from your Trade Contacts wins when it's cheaper. At the Auction House, click a shopping list item to put its name in the search box. ForeverArtisan never searches or buys for you.

## 0.9.11 (2026-10-06)
- Fixed Mining, Herbalism and Skinning not counting ("0 nodes since your last skill-up"). With auto loot, Forever can skip the loot window entirely, so ForeverArtisan never saw what a node gave you. It now also counts the node from the "You receive loot" line in chat, right after your Mining, Herb Gathering or Skinning cast, so every node and skin counts again. `/fa mine debug` shows what the game reports while you mine, for bug reports.

## 0.9.10 (2026-10-05)
- Job titles in town, no switch: friendly NPCs show their job under their name (like <Leatherworking Trainer>) for everyone, now part of Core so they work even with Trade Contacts off. The "Show NPC names in town" checkbox is gone. Titles and Trade Contacts' noting of crafting NPCs both need the game's friendly NPC nameplates on. If they're off, the `/fa` panel and the Search tab say so with a "Turn on nameplates" button, and chat reminds you once per session in town. `/fa nameplates` turns them on. ForeverArtisan no longer changes your nameplate settings by itself.
- Plays nice with nameplate addons: if Plater, Threat Plates, Tidy Plates, Neat Plates, KuiNameplates, Platynator, nPlates or ElvUI nameplates are running, ForeverArtisan leaves NPC titles to them so you never see a title twice. Trade Contacts still notes the crafting NPCs you pass. `/fa titles on | off | auto` lets you choose for yourself.
- Sturdier in combat and crowded towns: Forever hides some values from addons (unit names on some nameplates, buffs, casts and cooldowns in combat). Every part of ForeverArtisan now skips those quietly instead of showing a Lua error, and keeps working once the values are readable again. `/fa version` shows how many it skipped this session.
- Reporting errors: the What's new note, the welcome notice and `/fa feedback` (or `/fa bug`) now end with "Seeing an error? Tell us at foreverartisan.app/bug". Type that address in your browser; it opens the bug form.

## 0.9.9 (2026-10-04)
- Fixed a Lua error ("cannot be indexed with secret keys") from nameplates in busy towns like the Undercity. Forever hides some unit names from addons; ForeverArtisan now skips those instead of erroring.
- New icons: the minimap button is the gold FA logo and Trade Contacts is a gold map pin, so they no longer look like other addons' buttons. The AddOns list uses them too.
- What's new: after an update, your first login prints the headline features of each release since the one you had (up to three) in chat. New installs get the welcome notice instead. `/fa new` shows it again.

## 0.9.8 (2026-10-03)
- Smoother play: profession windows are read once per change instead of by all eight crafting modules on every craft; open windows only redraw what changes with time; item tooltips skip anything that isn't a material of yours before doing any work; the fishing lure bar, nameplate titles and Trade Contacts search do much less work per second. Nothing you see changes.
- Tooltips: the first line ForeverArtisan adds to a herb, ore, mob or item tooltip has a small gold "FA" on the right, so you can tell our lines from the game's.
- Fishing: the "capped" message and the Progress tab name the character level for the next rank (Expert book: level 20, Nat Pagle's Artisan quest: level 35), and if you're below it, how many levels you still need.
- Fishing: "No fishing key set" waits until you equip a fishing pole instead of showing on every login.
- Trade Contacts: a map pin in another zone now says which zone ("It's in Desolace, so open the Desolace map to see it") and switches an open world map there.
- Camping: each camp item has a Craft button that opens its profession window on the recipe. It grays out when you're missing materials; hover it to see what's missing.
- Camping (new module, `/fa camp`): the camp item each of your professions can place now and the skill for the next tier, the one-hour cooldown after you place one (with "Camp items are ready again" in chat), and the Cooking campfire kits with the skill to learn and to use each. At a campfire with your cooldown ready and a camp item in your bags, chat reminds you to place it. It never places anything for you and doesn't map other players' fires. Turn it off in the `/fa` panel like any module.
- Herbalism: Cultivation reminders for Tauren. Hover a herb out in the world and the tooltip says "Cultivation ready: cast it first to grow a duplicate" while the spell is off cooldown. Start picking a herb while it's ready and chat reminds you once. When the hour is up, chat says "Cultivation is ready again." The Herbalism window shows "Cultivation: ready" or the minutes left. Works without Herbalism, and stays hidden on characters who don't know the spell.
- Cultivation has a level requirement for each herb. ForeverArtisan doesn't guess it: when a cast fails because your level is too low, it remembers that herb, and its tooltip says "Cultivation: needs level 25 for this herb". `/fa herb cultivation` lists what it has learned; `/fa herb cultivation off` turns the reminders off (or untick the box in the Herbalism window).

## 0.9.7 (2026-10-02)
- Blacksmithing, Tailoring, Engineering and Enchanting (new modules): the same window as Alchemy and Leatherworking, with what to make now, a plan to your target skill with a shopping list, a craft log, a recipe book and where to train next. Every one of the 12 professions now has a module. `/fa bs`, `/fa tailor`, `/fa eng`, `/fa ench`
- Tailoring counts bolts of cloth as crafts. Blacksmithing and Engineering point ore to your Mining log and say where bars come from. Enchanting points dust and essences to disenchanting.
- Enchanting works with the older Classic Enchanting window. When the game doesn't give a recipe's gray level, the plan estimates it from today's color and the Recipe book shows it as "gray at ~N".
- Welcome notice (once per account): what ForeverArtisan is for. It remembers where you've been, not where you're going, with a "Pick my professions" button and where to send bugs and ideas. `/fa welcome` brings it back. It replaces the old beta notice.
- Where to get recipes you don't have (Recipe book, every crafting module including Cooking and First Aid): it lists every recipe, the ones you know first, then "Not learned yet", each sorted by gray level. Show: All / Learned / Not learned buttons at the bottom; it opens on All. Under "Not learned yet", recipes with a source you know (trainer, vendor, drop, quest) come first. Profession trainer tooltips in Trade Contacts list what they teach and the skill each needs. Each one you haven't learned says where it comes from: a trainer you've met (with the skill needed), a vendor you've met (price, limited stock), a recipe you looted (which mob, where) or a quest that offered it. Click one for a waypoint. Only what you've seen in Forever, no guesses; anything else shows "not found yet".
- Tools and stations (all crafting modules): a recipe that needs a tool you don't have says so in Make now ("needs Blacksmith Hammer") instead of "can make". Tools go at the top of the plan's shopping list, and hovering a recipe shows its tool and where it's made ("Made at: Anvil"). Works with the newer profession window too, which lists tools as requirements (Runed Copper Rod). A material you'd make with a recipe whose tool you don't have yet is bought instead (Mote of Magic until you have the rod). Forever's newer window is read every time it opens; `/fa <profession> debug` shows what was read.
- Trade Contacts saves class trainers (Mage Trainer, Druid Trainer and so on) when you pass or talk to them. Pick Trade > Class trainers on the Contacts tab, or search `/fa mage`, for every one you've met; click for a waypoint. Open a class trainer's training window once and it saves every spell they teach; hover the trainer on the Contacts tab to see them, the next ones for your level first, with level and cost. "Only not visited" lists your own class's trainers only, and the crafting lists stay crafting-only.
- Trade Contacts, Search tab: a "Nearest trainer" button. Each menu line names the closest trainer for your class or a profession. Pick one to list every trainer of that kind you've met or passed, nearest first with the distance, and click the one you want for a waypoint. The menu only lists trainers you've found.
- A profession you haven't learned now says "Learn from:" with the closest trainer you've met or passed when no Apprentice trainer is on file (marked "seen" if you haven't talked to them), instead of "ask a city guard". Fixed "a Enchanting trainer".
- Every crafting module (Cooking and First Aid too) has an "Open window" button at the top right that opens the game's profession window, and clicking a recipe you know in Make now or the Recipe book opens it on that recipe where the game allows.
- Materials you loot from mobs are remembered: shopping lists and material tooltips in every crafting module say "Dropped by Mangy Duskbat, Tirisfal Glades (you looted it 6 times)" instead of "Drops from mobs". Only your own loot; chests, herbs and ore veins aren't counted as mob drops. Hovering such a material anywhere (bags, chat links) shows the same "Dropped by" line, even before you know a recipe that uses it.
- A second minimap button, a book, opens Trade Contacts in one click (only while Trade Contacts is on). Drag it anywhere; `/fa minimap contacts` hides or shows it.
- `/fa` finds a module by its name, short alias, the person ("blacksmith", "enchanter", "tailor") or a clear start of the name ("black", "leather"). A module that's off says how to turn it on, and how to search vendors instead (`/fa search blacksmith`).
- Every scrolling list (Recipe book, logs, Trade Contacts, shopping lists) says "N more below, scroll down" under the last row when there's more.
- The `/fa` panel uses shorter rows so all 13 modules fit; hover a row for its description.

## 0.9.6 (2026-09-30)
- Fishing: setting the reel-in key to your fishing key now shows it on the reel-in row ("Space (same key)") instead of "none", so one-button fishing is clear. Clear on that row turns it off.

## 0.9.5 (2026-09-29)
- Trade Contacts: a crafting NPC you talked to is saved even when no trainer or shop window opens (a trainer who won't train you yet only shows chat). They show as "visited, no list yet" instead of "seen, not visited".
- Trade Contacts search: one row per trainer, with the ranks they teach on it ("trains 16 · Apprentice").
- Trade Contacts: two checkboxes on the Search tab replace the scout and todo commands. "Show NPC names in town" finds crafting NPCs as you pass; "Only not visited" lists the ones you haven't talked to, nearest first. The slash commands still work.
- The `/fa` panel has a "Show NPC names in town" checkbox at the bottom, next to Vendor search, so scout mode is easy to find.
- Wording: "seen, not visited yet" is now "seen, talk to save".
- Hover either "Show NPC names in town" checkbox for what it does and how many NPCs you have seen. Ticking it says so in chat, and clicking a checkbox's label works too.
- Search with "Only not visited" ticked now says when it hid a match ("Karolek matches, but you've already visited") instead of "Nobody left to visit".
- Trade Contacts, Contacts tab: grouped under town headers (click one to fold it), with a Zone picker (All zones, Where I am, or one zone) and a Trade picker (All crafting, one profession, Trade & general goods, or Everyone). Innkeepers, class and riding trainers saved by older versions are hidden unless you pick Everyone. The "before update" tag is gone from each row; a grey name means the same thing.
- Fix: Fishing kept one skill, pole and weapon set for the whole account, so an alt without Fishing showed your main's skill (and "capped, train!") and your main's pole. Each character now has its own; an alt without Fishing shows "not learned yet". Poles and weapons you already set move to the characters that own them.
- Fix: after you unlearn a profession, its module kept showing your old skill (for example "Herbalism 3 / 75" after dropping Herbalism). All modules now show it as not learned, Progress tabs included.
- Crafting plans (Alchemy, Leatherworking): materials you have to make first, like Light Leather from scraps or cured hides, now count toward your skill-ups, so the plan needs fewer of the main craft. Each step shows what it makes along the way ("+ 119 Light Leather"). When two recipes are equally good for skill-ups, the plan picks the one that uses fewer materials (a Handstitched Cloak over the Vest).

## 0.9.4 (2026-09-29)
- Alchemy (new module): what to make now for skill-ups, a plan to your target skill with a shopping list, a craft log, a recipe book, where to train next, and Alchemy lines on herb and vial tooltips. Herbs you're short on point to where your Herbalism log found them. Transmutes stay out of the plan because of their cooldowns. `/fa alch`
- Leatherworking (new module): the same window and plan. Cured hides count as crafts, not purchases: the plan makes only the ones you don't already have and lists the raw hides and Salt instead. Leather and hides point to where your Skinning log found them. `/fa lw`
- Alchemy and Leatherworking name a trainer from your Trade Contacts for your next rank once you've met one.
- Fishing: the Derby tab is now the Cast marker tab. The marker tools sit at the top; the derby countdown, rules and catches are still there underneath.
- Trade Contacts: riding instructors and weapon masters are no longer saved as contacts (class trainers already weren't). Ones saved before stay until you forget them.
- Fix: First Aid said "You haven't learned First Aid" on characters without Cooking. The same check in Cooking, Fishing, Herbalism, Mining and Skinning could miss a profession the same way.
- Trade Contacts search: a trainer shows as one row ("trains 33") instead of one row per recipe; "alchemy" now finds Alchemists and "leatherworking" finds Leatherworkers; NPCs you've passed but not talked to show up too, marked "seen, not visited yet". Results are nearest first, across zones on your continent. Use `/fa search alchemy` when the word is also a module name.
- Trade Contacts: trainer entries no longer end in "(available)" or "(unavailable)".
- Every list: long names and long details share the row instead of printing over each other.
- Cooking, First Aid, Alchemy, Leatherworking: until your recipes are read, every tab shows an "Open <profession> window" button. One click opens the window and the recipes are read.
- Cooking, First Aid, Alchemy, Leatherworking: on a character that hasn't learned the profession, the window names the nearest trainer from your Trade Contacts who teaches Apprentice, with a Waypoint button.
- No more BETA tag on tested releases. Only builds named "-beta" show it now, and the login popup went with it. `/fa feedback` still shows where to send bugs and ideas.

## 0.9.3 (2026-09-28)
- Listed for WoW Forever only. Addon managers no longer offer ForeverArtisan to Classic Era players, where it doesn't work. No changes in game.

## 0.9.2 (2026-09-28)
- Download fix: the zip no longer includes a stray folder without a TOC file, which made Wago reject the 0.9.1-beta.1 upload. No changes in game.

## 0.9.1-beta.1 (2026-09-28)
- Cooking / First Aid: the plan explains itself. A red line shows when you are capped and planning past your rank; the yellow "recipes stop at N" line moved up under the target box; the target turns red when the plan cannot reach it. Same warning in `/fa cook plan` and `/fa aid plan`.
- Trade Contacts: weapon and armor vendors are now read instead of skipped, and saved only if they actually sell crafting goods (with just those items).
- Core: new vendor-only reagent list. Tooltips and shopping lists say what kind of vendor sells a reagent before you have met one ("Cooking Supplies vendors - none in your Trade Contacts yet").

## 0.9.0 (2026-09-27)
- One suite, one version: every part of ForeverArtisan now shares this number. /fa version shows it; the module panel flags any part that doesn't match.
- Suite style: every window, tab row, heading, skill bar and goal list comes from Core's shared style kit. Gold everywhere.
- Names: everything is ForeverArtisan now. Commands /fa fish, /fa cook, /fa herb, /fa mine, /fa skin, /fa aid, /fa contacts (plus /fafish, /facook, /faherb, /famining, /faskin, /faaid, /facontacts, /fasearch). Old /mfish, /mlog, /mats removed. Saved data moves over automatically.
- Herbalism, Mining, Skinning: goals get progress bars and editable amounts; Progress tabs get the skill bar.
- Fishing: the fishing key re-applies itself after you equip the pole (and every couple of seconds if anything drops it), so you no longer have to clear and re-set it. /fa fish status shows whether the key is active.
- Beta notice only counts as seen after you click "Got it", so it can't be missed.
- Beta tag is automatic: every 0.x build (and any -beta build) shows BETA; release builds don't. The minimap tooltip shows the version too.
- Trade Contacts (new, replaces the old vendor list): your own crafting address book. Talk to a crafting vendor or profession trainer and they're saved with what they sell or teach, prices, limited stock and location. Search it (/fa <item>), see "Sold by" on item tooltips, click for a waypoint. It starts empty, only knows NPCs you've met, and is shared by all characters on your account. Turn it off in the /fa panel like any module. Contacts stay honest: passing by one refreshes it, after a game update the ones you haven't seen since are marked "before update", after two updates without a sighting they drop out of tooltips and search, and you can forget one with a double right-click.
- Core no longer ships a built-in vendor list. Fishing's "Suggest from Cooking" now reads the Cooking module.
- Cooking: shows where to train the next rank (and what to do when capped).
- First Aid: new module. Make now, plan + shopping list, craft log, recipe book, where to train next, material tooltips.
