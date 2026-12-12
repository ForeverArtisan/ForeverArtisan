-- Copyright (c) 2026 ForeverArtisan. All rights reserved.
-- ForeverArtisan: Core: where to get a recipe you don't have yet.
-- Answers from what this account has actually seen in Forever, never a shipped database:
--   trainers and vendors you've met (Trade Contacts), recipe drops you looted, quest rewards you were offered.
-- Every crafting module's Recipe book uses FA.RecipeWhere.
-- Crafting materials you loot from mobs (bat wings, boar meat, spider legs) are remembered the same
-- way, so shopping lists can say "Dropped by Vampire Bat, Tirisfal Glades" (FA.MaterialWhere).
local FA = ForeverArtisan

-- recipe items, by profession: "Recipe: Spiced Wolf Meat", "Pattern: Linen Bag", ...
local PREFIXES = { "Recipe: ", "Pattern: ", "Plans: ", "Schematic: ", "Formula: ", "Manual: " }

local function MatStore()
  ForeverArtisanSettings = ForeverArtisanSettings or {}
  ForeverArtisanSettings.matFinds = ForeverArtisanSettings.matFinds or {}
  return ForeverArtisanSettings.matFinds
end

-- mobs you've targeted, moused over or seen on a nameplate, so a corpse you loot still has a name
-- (the combat log is off-limits to addons on Forever's client, so it's not used)
local deadNames, deadOrder = {}, {}
-- Forever hands addons "secret" strings for some units (in combat, some nameplates). They look like
-- strings but can't be compared or used as table keys, so anything secret is skipped.
local function Plain(v) return type(v) == "string" and not (issecretvalue and issecretvalue(v)) end
local RememberDead
local function RememberUnit(unit)
  if not (UnitGUID and UnitName and UnitExists and UnitExists(unit)) then return end
  if UnitIsPlayer and UnitIsPlayer(unit) then return end
  local ok, guid, name = pcall(function() return UnitGUID(unit), UnitName(unit) end)
  if ok then RememberDead(guid, name) end
end
RememberDead = function(guid, name)
  if not (Plain(guid) and Plain(name)) or deadNames[guid] then return end
  deadNames[guid] = name
  deadOrder[#deadOrder + 1] = guid
  if #deadOrder > 200 then deadNames[table.remove(deadOrder, 1)] = nil end
end

local function Store()
  ForeverArtisanSettings = ForeverArtisanSettings or {}
  ForeverArtisanSettings.recipeFinds = ForeverArtisanSettings.recipeFinds or {}
  return ForeverArtisanSettings.recipeFinds
end

local function IsRecipeItem(name)
  if not name then return false end
  for _, p in ipairs(PREFIXES) do if name:sub(1, #p) == p then return true end end
  return false
end

local function Where()
  local z = (GetRealZoneText and GetRealZoneText()) or "?"
  local s = GetSubZoneText and GetSubZoneText()
  return z, (s and s ~= "" and s ~= z) and s or nil
end

local function Note(itemName, kind, from)
  local finds = Store()
  local f = finds[itemName] or {}
  finds[itemName] = f
  f[kind] = f[kind] or {}
  local z, s = Where()
  local key = from .. "|" .. z
  local e = f[kind][key] or { from = from, zone = z, sub = s, n = 0 }
  e.n = e.n + 1
  e.last = time()
  f[kind][key] = e
end

-- who dropped it: the mob you're targeting or one that died near you, else "a mob" / "a container".
-- Second return: true when it came off a creature (not a chest, herb, ore vein or bag).
local function LootFrom(slot)
  local ok, guid
  if GetLootSourceInfo then ok, guid = pcall(GetLootSourceInfo, slot) end
  if ok and Plain(guid) then
    if guid:find("^Item") then return "a container", false end
    if guid:find("^GameObject") then return "a chest", false end
    local tg = UnitGUID and UnitGUID("target")
    if Plain(tg) and tg == guid then
      local n = UnitName("target")
      return Plain(n) and n or "a mob", true
    end
    if deadNames[guid] then return deadNames[guid], true end
  end
  if UnitExists and UnitExists("target") and UnitIsDead and UnitIsDead("target") then
    local n = UnitName("target")
    return Plain(n) and n or "a mob", true
  end
  return "a mob", true
end

-- a crafting material (Trade Goods or Reagent): its item id, else nil
local function MaterialId(link)
  local id = link and tonumber(link:match("item:(%d+)"))
  local Instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if not (id and Instant) then return end
  local ok, _, _, _, _, _, classID = pcall(Instant, id)
  if ok and (classID == 7 or classID == 5) then return id end
end

local function NoteMat(id, from, qty)
  if from == "a mob" then return end -- no name, nothing worth showing
  local finds = MatStore()
  local f = finds[id] or {}
  finds[id] = f
  local z, s = Where()
  local key = from .. "|" .. z
  local e = f[key] or { from = from, zone = z, sub = s, n = 0, q = 0 }
  e.n, e.q, e.last = e.n + 1, e.q + (tonumber(qty) or 1), time()
  f[key] = e
end

-- items the loot window already counted (item id -> time), so the chat line for the same item
-- isn't counted twice. Per item: with auto loot the window can open already empty, and then the
-- chat line is the only record of the drop.
local windowSeen = {}
local function OnLoot()
  for i = 1, ((GetNumLootItems and GetNumLootItems()) or 0) do
    local link = GetLootSlotLink and GetLootSlotLink(i)
    local name = link and link:match("%[(.-)%]")
    local lid = link and tonumber(link:match("item:(%d+)"))
    if IsRecipeItem(name) then
      Note(name, "drops", (LootFrom(i)))
      if lid then windowSeen[lid] = GetTime() end
    else
      local id = MaterialId(link)
      if id then
        local from, creature = LootFrom(i)
        if creature then
          local qty = GetLootSlotInfo and select(3, GetLootSlotInfo(i))
          NoteMat(id, from, qty)
          windowSeen[id] = GetTime()
        end
      end
    end
  end
end

-- With auto loot, Forever can skip the loot window entirely (no LOOT_OPENED), so drops are also
-- counted from your own "You receive loot" line. The mob is your dead target. Herbs, ore, skins,
-- fish, chests and disenchanting aren't mob drops: loot right after those casts is skipped.
local lastGather = -100
local GATHER = { "Skinning", "Herb Gathering", "Mining", "Fishing", "Opening", "Disenchant", "Pick Lock", "Prospecting" }
local function IsGatherSpell(spellID)
  local GetName = (C_Spell and C_Spell.GetSpellName) or (GetSpellInfo and function(i) return (GetSpellInfo(i)) end)
  local ok, n = pcall(function() return GetName and GetName(spellID) end)
  if not (ok and Plain(n)) then return false end
  for _, g in ipairs(GATHER) do if n:find(g, 1, true) then return true end end
  return false
end
local function OnChatLoot(msg, guid)
  local now = GetTime()
  if now - lastGather < 5 then return end
  local got = FA.ParseSelfLoot and FA.ParseSelfLoot(msg, guid)
  if not got then return end
  if windowSeen[got.id] and now - windowSeen[got.id] < 3 then return end -- the window counted it
  local n
  if UnitExists and UnitExists("target") and UnitIsDead and UnitIsDead("target")
     and not (UnitIsPlayer and UnitIsPlayer("target")) then
    n = UnitName("target")
    if not Plain(n) then n = nil end
  end
  -- a recipe is worth keeping even when we don't know which mob it was (looted without a target)
  if IsRecipeItem(got.name) then
    Note(got.name, "drops", n or "a mob")
  elseif not n then
    return
  else
    local id = MaterialId(got.link or ("item:" .. got.id))
    if id then NoteMat(id, n, got.qty) end
  end
end
FA.NoteChatLoot = OnChatLoot

local function OnQuest()
  local title = (GetTitleText and GetTitleText()) or "a quest"
  local giver = UnitName and UnitName("npc")
  local label = title .. (giver and (" (" .. giver .. ")") or "")
  for _, kind in ipairs({ "reward", "choice" }) do
    local n = (kind == "reward" and GetNumQuestRewards and GetNumQuestRewards())
      or (kind == "choice" and GetNumQuestChoices and GetNumQuestChoices()) or 0
    for i = 1, n do
      local link = GetQuestItemLink and GetQuestItemLink(kind, i)
      local name = link and link:match("%[(.-)%]")
      if IsRecipeItem(name) then Note(name, "quests", label) end
    end
  end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "LOOT_OPENED", "QUEST_DETAIL", "QUEST_COMPLETE", "PLAYER_TARGET_CHANGED",
  "UPDATE_MOUSEOVER_UNIT", "NAME_PLATE_UNIT_ADDED", "CHAT_MSG_LOOT" }) do pcall(ev.RegisterEvent, ev, e) end
pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SUCCEEDED", "player")
ev:SetScript("OnEvent", function(_, e, a1, ...)
  if e == "CHAT_MSG_LOOT" then pcall(OnChatLoot, a1, (select(11, ...)))
  elseif e == "UNIT_SPELLCAST_SUCCEEDED" then
    local spellID = select(2, ...)
    if IsGatherSpell(spellID) then lastGather = GetTime() end
  elseif e == "PLAYER_TARGET_CHANGED" then RememberUnit("target")
  elseif e == "UPDATE_MOUSEOVER_UNIT" then RememberUnit("mouseover")
  elseif e == "NAME_PLATE_UNIT_ADDED" then if a1 then RememberUnit(a1) end
  elseif e == "LOOT_OPENED" then pcall(OnLoot) else pcall(OnQuest) end
end)

local function Place(e) return e.sub and (e.sub .. ", " .. e.zone) or e.zone end

-- Where to get a recipe. prefixes = the profession's recipe item prefixes ({ "Recipe: " } for Cooking).
-- Returns: lines (for the tooltip), tag (one word for the row: "trainer", "vendor", "drop", "quest"),
-- npc (a trainer or vendor to click for a waypoint), skill (the skill a trainer asks for).
function FA.RecipeWhere(recipeName, prefixes)
  local lines, tag, npc, skill = {}, nil, nil, nil
  local V = FA.Vendors
  if V and V.hitsForLink and recipeName then
    for _, h in ipairs(V.hitsForLink(nil, recipeName) or {}) do
      if h.item and h.item.train and h.npc then
        lines[#lines + 1] = ("Train: %s, %s%s"):format(h.npc.n, h.npc.s or h.npc.z or "?",
          h.item.sk and (" (needs " .. h.item.sk .. ")") or "")
        tag, npc, skill = tag or "trainer", npc or h.npc, skill or h.item.sk
        if #lines >= 2 then break end
      end
    end
    for _, p in ipairs(prefixes or PREFIXES) do
      for _, h in ipairs(V.hitsForLink(nil, p .. recipeName) or {}) do
        if h.npc and not (h.item and h.item.train) then
          local price = h.item and h.item.p and h.item.p > 0 and GetCoinTextureString and GetCoinTextureString(h.item.p) or ""
          -- bought with Merchant's Favor (the smoothie recipes): say so, not "free"
          if h.item and h.item.cur then price = (price ~= "" and (price .. " + ") or "") .. h.item.cur end
          lines[#lines + 1] = ("Sold by: %s, %s%s%s"):format(h.npc.n, h.npc.s or h.npc.z or "?",
            price ~= "" and ("  " .. price) or "",
            (h.item and h.item.lim) and "  (limited stock)" or "")
          tag, npc = tag or "vendor", npc or h.npc
        end
      end
    end
  end
  local finds = Store()
  for _, p in ipairs(prefixes or PREFIXES) do
    local f = finds[p .. recipeName]
    if f then
      for _, e in pairs(f.drops or {}) do
        lines[#lines + 1] = ("Dropped by %s, %s (you looted it%s)"):format(e.from, Place(e), e.n > 1 and (" " .. e.n .. " times") or "")
        tag = tag or "drop"
      end
      for _, e in pairs(f.quests or {}) do
        lines[#lines + 1] = ("Quest reward: %s, %s"):format(e.from, Place(e))
        tag = tag or "quest"
      end
    end
  end
  -- nobody you've met teaches or sells it: what Questie's database knows (when installed)
  if tag ~= "trainer" and tag ~= "vendor" and FA.QuestieRecipeSources then
    local ok, qlines, qnpc = pcall(FA.QuestieRecipeSources, recipeName, prefixes)
    if ok and qlines then
      for _, l in ipairs(qlines) do lines[#lines + 1] = l end
      tag, npc = tag or "Questie", npc or qnpc
    end
  end
  if #lines == 0 then
    lines[1] = "Not found yet. Keep exploring: it could be a trainer, vendor, drop or quest you haven't come across."
  end
  return lines, tag, npc, skill
end

-- Right-click a recipe you don't know in a Recipe book: where to get it, in chat, and a waypoint to
-- the trainer or vendor when there is one (0.9.56; Kerry: "Nothing happens on not learned ... Maybe it
-- would be nice to show where to get it (if known)").
function FA.SayRecipeWhere(recipeName, prefixes)
  if not recipeName then return end
  local say = FA.Printer and FA.Printer() or print
  local lines, _, npc = FA.RecipeWhere(recipeName, prefixes)
  say(("Where to get %s:"):format(recipeName))
  for _, l in ipairs(lines or {}) do say("  " .. l) end
  if npc and FA.Vendors and FA.Vendors.waypoint then
    FA.Vendors.waypoint(npc)
    say(("  Waypoint set: %s, %s."):format(npc.n, npc.s or npc.z or "?"))
  end
  return lines, npc
end

FA.IsRecipeItem = IsRecipeItem

-- Where a material dropped for you: "Dropped by Vampire Bat, Tirisfal Glades (looted 6 times)", or nil.
function FA.MaterialWhere(id)
  local f = id and MatStore()[id]
  if not f then return end
  local best, others = nil, 0
  for _, e in pairs(f) do
    if not best or e.n > best.n then
      if best then others = others + 1 end
      best = e
    else
      others = others + 1
    end
  end
  if not best then return end
  return ("Dropped by %s, %s (you looted it %s)%s"):format(best.from, Place(best),
    best.n == 1 and "once" or (best.n .. " times"), others > 0 and ("  +" .. others .. " more") or "")
end

-- Item tooltips: "Dropped by Greater Duskbat, Tirisfal Glades (you looted it 2 times)" on any material
-- you've looted from a mob, whether or not you know a recipe that uses it yet.
-- Also the Auction House price you last saw for it (when Auctionator isn't there to show its own).
-- And "Where to sell": your Auction House and the goblin one after their cuts, once you've seen both.
-- a recipe item ("Pattern: Barbaric Shoulders"): its color ranges and where you stand, for a profession
-- you have. { line, line } or nil
function FA.RecipeItemBandLines(itemName)
  if not (itemName and IsRecipeItem(itemName) and FA.RecipeForName) then return nil end
  local r, prof = FA.RecipeForName(itemName:gsub("^[^:]+:%s*", ""))
  local band = r and FA.BandLine(r)
  if not band then return nil end
  local lines = { band }
  local t = prof and FA.LearnedTrades and FA.LearnedTrades()[prof:lower()]
  local st = t and FA.BandStatus(r, t.rank)
  if st then lines[2] = st end
  return lines
end

local function DropTip(tt, id)
  if not id or tt.faDropTip then return end
  -- each kind of line has its own switch on the /fa Tooltips tab (0.9.51)
  local line = FA.TipOn("drop") and FA.MaterialWhere(id) or nil
  local price = FA.TooltipPrice and FA.TooltipPrice(id)
  local house = FA.TipOn("sell") and FA.HouseLines and FA.HouseLines(id, 1, "each") or {}
  local bands = FA.TipOn("recipe") and GetItemInfo and FA.RecipeItemBandLines((GetItemInfo(id))) or nil
  if not line and not price and #house == 0 and not bands then return end
  tt.faDropTip = true
  for i, l in ipairs(bands or {}) do tt:AddLine((i == 1 and (FA.GOLD .. "ForeverArtisan:|r ") or "") .. l, 1, 1, 1, true) end
  if line then tt:AddLine(FA.GOLD .. "ForeverArtisan:|r " .. line, 1, 1, 1, true) end
  if price then tt:AddLine(FA.GOLD .. "ForeverArtisan:|r " .. price, 1, 1, 1, true) end
  for i, l in ipairs(house) do tt:AddLine((i == 1 and (FA.GOLD .. "ForeverArtisan:|r ") or "") .. l, 1, 1, 1, true) end
  tt:Show()
end
local function HookDropTips()
  local function clear(self) self.faDropTip = nil end
  if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
      if tt == GameTooltip or tt == ItemRefTooltip then pcall(DropTip, tt, data and data.id) end
    end)
  else
    for _, tt in ipairs({ GameTooltip, ItemRefTooltip }) do
      tt:HookScript("OnTooltipSetItem", function(self)
        local _, link = self:GetItem()
        pcall(DropTip, self, link and tonumber(link:match("item:(%d+)")))
      end)
    end
  end
  GameTooltip:HookScript("OnTooltipCleared", clear)
  ItemRefTooltip:HookScript("OnTooltipCleared", clear)
end
local tipEv = CreateFrame("Frame")
tipEv:RegisterEvent("PLAYER_LOGIN")
tipEv:SetScript("OnEvent", function() pcall(HookDropTips) end)

-- hidden values: skip events that carry them, and drop their errors quietly (Core UI.lua)
ForeverArtisan.GuardEvents(ev)
ForeverArtisan.GuardEvents(tipEv)

---------------------------------------------------------------- recipes you can still train
-- Crafting plans use these: a recipe you haven't learned that a trainer in your Trade Contacts
-- teaches, with the skill it needs and what it costs. Only trainers you've opened count (no
-- guessing from Classic data), so a plan never sends you after a recipe nobody here teaches.
-- { at = skill needed, cost = copper or nil, who = "Arnok (Undercity)", npc = the contact } or nil
-- Trainers titled Expert or higher turn beginners away on the live game ("I'm not amused by your
-- audacity in coming to me for training... talk to Doctor Martin Felben. He is a Forsaken who can
-- teach the basics"), though the beta's lists show them teaching everything (Kerry, Dec 11, Alchemy
-- 15: sent to Doctor Marsh <Expert Alchemist>, 5 yards from Felben). For the basics, trainers with a
-- lower title (or none) come first, in the order they were in; the others stay as a last resort.
local HIGH_TITLE = { Expert = true, Artisan = true, Master = true, Grand = true }
function ForeverArtisan.BasicsFirst(hits)
  local low, high = {}, {}
  for _, h in ipairs(hits or {}) do
    local t = h.npc and type(h.npc.t) == "string" and h.npc.t:match("^(%a+)")
    if t and HIGH_TITLE[t] then high[#high + 1] = h else low[#low + 1] = h end
  end
  for _, h in ipairs(high) do low[#low + 1] = h end
  return low
end
-- recipes a trainer teaches at this skill or lower count as "the basics" (the Apprentice range)
ForeverArtisan.BASICS_MAX = 75

function ForeverArtisan.TrainableRecipe(prof, name)
  local V = ForeverArtisan.Vendors
  if not (V and V.hitsForLink and name) then return nil end
  local ok, hits = pcall(V.hitsForLink, nil, name)
  if not ok or type(hits) ~= "table" then return nil end
  -- the trainers who teach it, nearest first (Trade Contacts' order: your continent by distance,
  -- then the rest; within about the same distance, ones you've met first)
  local list = {}
  for _, h in ipairs(hits) do
    local it = h.item
    if it and it.train and h.npc then
      local sk = it.sk and tostring(it.sk)
      if not sk or not prof or sk:find(prof, 1, true) then list[#list + 1] = h end
    end
  end
  if #list == 0 then return nil end
  if V.sortHits then pcall(V.sortHits, list) end
  -- a recipe from the basics: a trainer who teaches beginners first (0.9.61)
  do
    local it = list[1].item
    local at = it.sk and tonumber(tostring(it.sk):match("(%d+)%s*$")) or 1
    if at <= ForeverArtisan.BASICS_MAX then list = ForeverArtisan.BasicsFirst(list) end
  end
  local best
  for _, h in ipairs(list) do
    local it = h.item
    local sk = it.sk and tostring(it.sk)
    local at = sk and tonumber(sk:match("(%d+)%s*$")) or 1
    -- the nearest one, whatever it charges (a few copper cheaper across the map isn't worth the trip)
    if not best then
      local who = h.npc.n and (h.npc.n .. " (" .. (h.npc.s or h.npc.z or "?")
        .. (h.npc.seed and ", built-in trainer list" or "") .. ")")
      best = { at = at, cost = it.p, who = who, npc = h.npc }
    end
  end
  return best
end

-- The recipes a plan may use: everything learned, plus unlearned ones a trainer you've met teaches.
-- Trainable ones come back as stand-ins that count as learned, with .train = { at, cost, who }.
-- Second value: how many unlearned recipes had no trainer on file.
function ForeverArtisan.PlanRecipes(prof, recipes, skip)
  local list, unknown = {}, 0
  for _, r in pairs(recipes or {}) do
    if not (skip and skip(r)) and not ForeverArtisan.NotOnForever(r) then
      if r.learned then
        list[#list + 1] = r
      elseif r.reagents and #r.reagents > 0 then
        local t = ForeverArtisan.TrainableRecipe(prof, r.name)
        local st = r.seedTrain -- planning ahead: what a trainer taught it at on the Forever beta
        if not t and st and not st.starter then
          t = { at = st.at, cost = st.cost, who = "a " .. prof .. " trainer (built-in trainer list)" }
        end
        if t then
          list[#list + 1] = setmetatable({ learned = true, train = t, base = r }, { __index = r })
        elseif st and st.starter then
          -- comes with the profession: known from the start
          list[#list + 1] = setmetatable({ learned = true, base = r }, { __index = r })
        else
          unknown = unknown + 1
        end
      end
    end
  end
  return list, unknown
end

-- The profession window on Forever also lists Season of Discovery recipes (their own group). Their items
-- don't exist here, so they never go in plans, Best crafts, Make now or the recipe book.
function ForeverArtisan.NotOnForever(r)
  local g = type(r) == "table" and r.group
  return type(g) == "string" and g:lower():find("season of discovery", 1, true) ~= nil
end
-- Two recipes in the window can share a name: Greater Mystic Wand is both the Forever recipe (14810) and
-- a Season of Discovery copy (439134). A scan keyed by name kept whichever came last, the copy, which was
-- then dropped as not on Forever: a learned recipe vanished (0.9.61; Kerry couldn't queue the wand).
-- The Forever one wins, and between two Forever ones the learned one. Returns true when r was kept.
function ForeverArtisan.KeepScanned(out, r)
  if type(out) ~= "table" or type(r) ~= "table" or not r.name then return false end
  if ForeverArtisan.NotOnForever(r) then return false end
  local prev = out[r.name]
  if prev and prev.learned and not r.learned then return false end
  out[r.name] = r
  return true
end
-- drops them from a recipe table (a scan, or one saved by an older version); returns how many went
function ForeverArtisan.DropNotOnForever(recipes)
  local n = 0
  if type(recipes) ~= "table" then return 0 end
  for name, r in pairs(recipes) do
    if ForeverArtisan.NotOnForever(r) then recipes[name] = nil; n = n + 1 end
  end
  return n
end

-- Planning ahead for a profession this character doesn't have: the recipes of the character (an alt)
-- that read the most of that profession's window, or else the recipes seen on the Forever beta
-- (seedFn: the module's ns.SeedRecipes). Every recipe comes back unlearned, with the beta trainer level
-- when known (seedTrain), so PlanRecipes picks them up. Returns recipes, "alt" or "beta", the alt's key.
function ForeverArtisan.AheadRecipes(chars, seedFn)
  local seed = (seedFn and seedFn()) or {}
  local best, bestN, bestKey
  for key, c in pairs(chars or {}) do
    local n = 0
    for _, r in pairs(type(c) == "table" and c.recipes or {}) do
      if r.reagents and #r.reagents > 0 then n = n + 1 end
    end
    if n >= 20 and (not bestN or n > bestN) then best, bestN, bestKey = c.recipes, n, key end
  end
  local src = best or seed
  if not next(src) then return nil end
  local out = {}
  for name, r in pairs(src) do
    local sd = seed[name]
    if not ForeverArtisan.NotOnForever(r) then out[name] = setmetatable({ learned = false, seedTrain = r.seedTrain or (sd and sd.seedTrain) }, { __index = r }) end
  end
  return out, best and "alt" or "beta", bestKey
end

-- one line under a short plan, when meeting a trainer would help
function ForeverArtisan.TrainHint(prof, unknown)
  if not unknown or unknown == 0 then return nil end
  if not ForeverArtisan.Vendors then
    return "Turn on Trade Contacts and open a " .. prof .. " trainer once so plans can include recipes you can train."
  end
  return "Open a " .. prof .. " trainer's list once so plans can include recipes you can train there."
end

-- A plan that isn't stuck can still be poor: recipes that would skill you up in its range, but that
-- no trainer list on file teaches, never make it in, so it leans on what you know (0.9.60; player
-- report: Tailoring 150 to 225 planned Mageweave Bags and armor instead of the Expert trainer's
-- recipes, and Blacksmithing near 300 the same). Says how many and whose list to open.
-- known(max): the profession's named trainer for a rank's cap (150 Expert, 225 Artisan), or nil.
local GAP_RANK = { { 75, "Journeyman", 75 }, { 150, "Expert", 150 }, { 225, "Artisan", 225 } }
-- prefixes: the profession's recipe item prefixes; a recipe a vendor, drop or quest gives is left out
-- (opening a trainer's list won't add it, so it doesn't count toward the hint).
function ForeverArtisan.PlanGapHint(prof, recs, cands, from, to, skip, known, prefixes)
  from, to = tonumber(from) or 1, tonumber(to)
  if not (to and to > from) then return nil end
  local inPlan = {}
  for _, r in ipairs(cands or {}) do if r.name then inPlan[r.name] = true end end
  local n, lo = 0, nil
  for _, r in pairs(recs or {}) do
    if type(r) == "table" and not r.learned and r.name and not inPlan[r.name] and type(r.reagents) == "table"
      and #r.reagents > 0 and not ForeverArtisan.NotOnForever(r) and not (skip and skip(r)) then
      local b = r.id and ForeverArtisan.RECIPE_BANDS and ForeverArtisan.RECIPE_BANDS[r.id]
      local gray = (b and b[2]) or r.grayAt
      local yellow = (b and b[1]) or (gray and gray - 40)
      -- orange starts some way below yellow: it skills you up from about there until gray
      local start = yellow and math.max(1, yellow - 25)
      local other = false
      if gray and start and gray > from and start < to and FA.RecipeWhere then
        local ok, _, tag = pcall(FA.RecipeWhere, r.name, prefixes)
        other = ok and (tag == "vendor" or tag == "drop" or tag == "quest")
      end
      if gray and start and gray > from and start < to and not other then
        n = n + 1
        local at = math.max(from, start)
        if not lo or at < lo then lo = at end
      end
    end
  end
  if n == 0 then return nil end
  local rank, cap = "Apprentice", nil
  for _, g in ipairs(GAP_RANK) do if lo >= g[1] then rank, cap = g[2], g[3] end end
  local who
  local _, _, npc = ForeverArtisan.RankTrainer and ForeverArtisan.RankTrainer(prof, rank)
  if not npc and known and cap then npc = known(cap) end
  if npc and npc.n then who = npc.n .. "'s trainer list (" .. (npc.s or npc.z or "?") .. ")" end
  -- a trainer you've opened before: their list may have been read at a lower skill (Expert and Artisan
  -- trainers only show what you're close to), so open it again
  local met = npc and npc.key and not npc.seed
  return ("%d %s that could skill you up between %d and %d %s on any trainer list ForeverArtisan has, so this plan only uses what you know. Open %s%s (no need to learn anything) and plan again."):format(
    n, n == 1 and "recipe" or "recipes", lo, to, n == 1 and "isn't" or "aren't",
    who or ("the list of a trainer who teaches " .. rank .. " " .. prof), met and " again" or " once")
end

---------------------------------------------------------------- recipe colors you've seen
-- Forever only reports the skill where a recipe turns gray. RecipeBandsData.lua has the game's own
-- yellow points; for a recipe it doesn't cover, yellow and green are guessed (40 and 20 below gray). Each time a crafting window shows a recipe's color we remember it at
-- that skill, and the guess moves to fit: orange seen at 28 means yellow starts at 29 or later.
function ForeverArtisan.NoteRecipeColor(old, new)
  if not new then return end
  local seen = {}
  local same = old and old.seen and not (old.grayAt and new.grayAt and old.grayAt ~= new.grayAt)
  if same then for k, v in pairs(old.seen) do seen[k] = v end end
  local c, at = new.color, new.scanSkill
  if c and at then
    if c == "orange" then seen.o = math.max(seen.o or at, at)
    elseif c == "yellow" then seen.ylo = math.min(seen.ylo or at, at); seen.yhi = math.max(seen.yhi or at, at)
    elseif c == "green" then seen.glo = math.min(seen.glo or at, at)
    end
  end
  new.seen = next(seen) and seen or nil
end

-- the plan crafts materials you know how to make. A recipe whose own materials are things you'd
-- make too (Heavy Leather from Medium from Light) is a chain: the plan only runs it on what you hold
function ForeverArtisan.Chained(r, makes)
  for _, g in ipairs(r.reagents or {}) do
    if g.id and makes[g.id] and makes[g.id] ~= r then return true end
  end
  return false
end
-- how many times r can be made when availFn(id) says how many of each material you can have
function ForeverArtisan.InputsCover(r, availFn)
  local k
  for _, g in ipairs(r.reagents or {}) do
    if g.id then
      local c = math.floor((availFn(g.id) or 0) / (g.n or 1))
      k = k and math.min(k, c) or c
    end
  end
  return k or 0
end

-- where yellow and green start for a recipe that turns gray at `gray`
-- colors seen by other players, from a module's built-in recipe list (same gray level only). Kept
-- beside the recipe, not in it, so your saved data only holds what you saw yourself
local seedSeen = setmetatable({}, { __mode = "k" })
function ForeverArtisan.SeedSeen(recs, seedFn)
  if type(seedFn) ~= "function" then return end
  local ok, seed = pcall(seedFn)
  if not ok or type(seed) ~= "table" then return end
  for name, r in pairs(recs or {}) do
    local e = seed[name]
    if e and e.seen and e.grayAt and r.grayAt == e.grayAt then seedSeen[r] = e.seen end
  end
end
local function MergedSeen(r)
  local a, b = r and r.seen, r and seedSeen[r]
  if not b then return a end
  if not a then return b end
  local function lo(x, y) if x and y then return math.min(x, y) end return x or y end
  local function hi(x, y) if x and y then return math.max(x, y) end return x or y end
  return { o = hi(a.o, b.o), ylo = lo(a.ylo, b.ylo), yhi = hi(a.yhi, b.yhi), glo = lo(a.glo, b.glo) }
end

-- the game's own numbers for the recipe (RecipeBandsData.lua): exact, as long as its gray point
-- matches what your window shows (a patch that moved the recipe falls back to the guess below)
function ForeverArtisan.BandFor(r)
  local b = r and r.id and ForeverArtisan.RECIPE_BANDS and ForeverArtisan.RECIPE_BANDS[r.id]
  if not b then return nil end
  if r.grayAt and r.grayAt ~= b[2] then return nil end
  return b
end

local BAND_COL = { orange = "|cffff8040", yellow = "|cffffff00", green = "|cff40c040", gray = "|cff808080" }
ForeverArtisan.BAND_COL = BAND_COL
-- the color a recipe is at a skill, from the game's numbers (nil when the data doesn't have it)
function ForeverArtisan.BandColor(r, skill)
  local b = ForeverArtisan.BandFor(r)
  if not b or type(skill) ~= "number" then return nil end
  local y, gray = b[1], b[2]
  local g = math.floor((y + gray) / 2)
  if skill >= gray then return "gray" elseif skill >= g then return "green" elseif skill >= y then return "yellow" end
  return "orange"
end
-- "Orange to 169 · Yellow 170-179 · Green 180-189 · Gray at 190", or nil
function ForeverArtisan.BandLine(r)
  local b = ForeverArtisan.BandFor(r)
  if not b then return nil end
  local y, gray = b[1], b[2]
  local g = math.floor((y + gray) / 2)
  local function range(a, z) return a == z and tostring(a) or (a .. "-" .. z) end
  local parts = {}
  if y > 1 then parts[#parts + 1] = BAND_COL.orange .. "Orange to " .. (y - 1) .. "|r" end
  if g > y then parts[#parts + 1] = BAND_COL.yellow .. "Yellow " .. range(y, g - 1) .. "|r" end
  if gray > g then parts[#parts + 1] = BAND_COL.green .. "Green " .. range(g, gray - 1) .. "|r" end
  parts[#parts + 1] = BAND_COL.gray .. "Gray at " .. gray .. "|r"
  return table.concat(parts, "|cff9d9d9d  ·  |r")
end
-- where you stand on it: "At 153: orange for 17 more points", or nil
function ForeverArtisan.BandStatus(r, skill)
  local c = ForeverArtisan.BandColor(r, skill)
  if not c then return nil end
  local b = ForeverArtisan.BandFor(r)
  local y, gray = b[1], b[2]
  local g = math.floor((y + gray) / 2)
  local text
  if c == "orange" then
    local n = y - skill
    text = ("orange for %d more point%s: every craft is a skill-up"):format(n, n == 1 and "" or "s")
  elseif c == "yellow" then text = "yellow: usually a skill-up, green at " .. g
  elseif c == "green" then text = "green: sometimes a skill-up, gray at " .. gray
  else text = "gray: no more skill-ups" end
  return ("At %d: %s%s|r"):format(skill, BAND_COL[c], text)
end

function ForeverArtisan.RecipeBands(r, gray)
  local b = ForeverArtisan.BandFor(r)
  if b and b[2] == gray then return b[1], math.floor((b[1] + gray) / 2) end
  local y, g = gray - 40, gray - 20
  local s = MergedSeen(r)
  if s then
    if s.o then y = math.max(y, s.o + 1); g = math.max(g, s.o + 1) end
    if s.ylo then y = math.min(y, s.ylo) end
    if s.yhi then g = math.max(g, s.yhi + 1) end
    if s.glo then g = math.min(g, s.glo) end
  end
  if g > gray then g = gray end
  if y > g then y = g end
  return y, g
end

-- skill-up chance for a yellow or green recipe: falls evenly from yellow's start to gray
function ForeverArtisan.FadeChance(r, gray, skill)
  local y = ForeverArtisan.RecipeBands(r, gray)
  return math.max(0.05, math.min(1, (gray - skill) / math.max(1, gray - y)))
end

-- What one craft costs you to buy, counting materials you already own (bags and bank) as free
-- (0.9.50). have(id) is what's left of yours at this point in the plan. Without it the plan
-- switched recipes as prices moved, and the materials you'd just bought stopped being used.
-- nil when a material you'd have to buy has no price yet.
function ForeverArtisan.OwnedMoney(r, have, makes, memo)
  if not r.reagents or #r.reagents == 0 then return nil end
  local total = 0
  for _, g in ipairs(r.reagents) do
    local n = g.n or 1
    local short = g.id and math.max(0, n - math.max(0, have(g.id) or 0)) or n
    if short > 0 then
      local via = g.id and makes and makes[g.id]
      local each
      if via and via ~= r then
        local m = ForeverArtisan.CraftMoney(via, makes, memo, 1)
        each = m and m / (via.makes or 1)
      elseif ForeverArtisan.ItemPrice then
        each = ForeverArtisan.ItemPrice(g.id, g.name)
      end
      if not each then return nil end
      total = total + each * short
    end
  end
  return total
end

---------------------------------------------------------------- cheapest way up
-- What one craft's materials cost, in copper. Materials you'd make yourself count at what their
-- own materials cost (`makes`: item id -> recipe). nil when anything has no price yet.
function ForeverArtisan.CraftMoney(r, makes, memo, depth)
  memo = memo or {}
  if memo[r] ~= nil then return memo[r] or nil end
  if not r.reagents or #r.reagents == 0 then memo[r] = false; return nil end
  local total = 0
  for _, g in ipairs(r.reagents) do
    local via = g.id and makes and makes[g.id]
    local each
    if via and via ~= r and (depth or 0) < 3 then
      local m = ForeverArtisan.CraftMoney(via, makes, memo, (depth or 0) + 1)
      each = m and m / (via.makes or 1)
    elseif ForeverArtisan.ItemPrice then
      each = ForeverArtisan.ItemPrice(g.id, g.name)
    end
    if not each then memo[r] = false; return nil end
    total = total + each * (g.n or 1)
  end
  memo[r] = total
  return total
end

-- Pick the recipe for the next skill point from opts { r, ch, score, bag, mats }.
-- The best skill-up chance wins (score adds a bonus for things you can make from your bags).
-- Recipes within 0.1 of the best are close enough to compare money: when all of them have
-- prices, the cheapest per skill point wins. Otherwise fewer materials breaks an exact tie.
-- prefer (0.9.51): the recipe the last plan used at this skill. It stays unless another is clearly
-- better: a skill-up chance more than 0.1 higher, or at least 20% cheaper per skill point at market
-- prices (market(r); what you own doesn't count here). Buying the materials for a plan, or a small
-- price move, no longer reshuffles it (Kerry, Nov 22: "It said buy 30, I did, then it moved to 44.
-- This looks really bad").
local STEADY = 1.2
-- 0.9.61: the 0.9.51 rule compared the kept pick with the new one at market prices, but the pick may
-- have been made for another reason (herbs you already had, a tube the plan had just made), so the
-- check dropped it as soon as your bags changed what "best" was (Kerry, Dec 11, Engineering and then
-- Alchemy: "It did it again... Changed the Recipe"). Now each pick is remembered with how it stood
-- when it was made, and it stays until that changes:
--   wasRel: the cheapest recipe on offer at that skill, per skill point at market, divided by the
--           pick's own (1 = the pick was the cheapest; 0.5 = something cost half as much even then)
--   wasGap: how far its skill-up chance was below the best chance on offer
-- It moves only when something is now 20% cheaper against it than it was then, or its chance has
-- fallen 0.1 further behind. Neither depends on what is in your bags. A pick saved before 0.9.61
-- has no record: it stays, and how it stands now is recorded.
-- isNew(o): a recipe that wasn't among the plan's recipes last time (just learned, or a trainer's
-- list you've opened since) takes its place freely, so "open a trainer's list and plan again" works.
-- Returns the pick, then its rel (0 = no prices) and gap to save with it.
function ForeverArtisan.PickRecipe(opts, money, prefer, market, wasRel, wasGap, isNew)
  local best = ForeverArtisan.PickRecipeRaw(opts, money)
  if not best then return nil end
  local price = market or money
  local maxCh = 0
  for _, o in ipairs(opts) do if o.ch > maxCh then maxCh = o.ch end end
  -- how o stands now: rel (nil without prices), gap, its cost per point, the cheapest cost per point
  local function Stand(o)
    local mo = price and price(o.r)
    if not (mo and mo > 0) then return nil, maxCh - o.ch end
    local low
    for _, x in ipairs(opts) do
      local m = price(x.r)
      if m then local v = m / x.ch; if not low or v < low then low = v end end
    end
    local per = mo / o.ch
    return (low or per) / per, maxCh - o.ch, per, low or per
  end
  local p
  if prefer then for _, o in ipairs(opts) do if o.r.name == prefer then p = o; break end end end
  if not p then
    local rel, gap = Stand(best)
    return best, rel or 0, gap
  end
  if wasRel and wasRel <= 0 then wasRel = nil end
  local rel, gap, per, low = Stand(p)
  local keep = true
  if p ~= best then
    if isNew and isNew(best) then keep = false end
    if wasGap and gap > wasGap + 0.1 then keep = false end
    if keep and wasRel and rel and per * wasRel > low * STEADY + 0.5 then keep = false end
  end
  if keep then return p, wasRel or rel or 0, wasGap or gap end
  rel, gap = Stand(best)
  return best, rel or 0, gap
end

function ForeverArtisan.PickRecipeRaw(opts, money)
  local top
  for _, o in ipairs(opts) do if not top or o.score > top.score + 0.001 then top = o end end
  if not top then return nil end
  local close, priced = {}, money ~= nil
  for _, o in ipairs(opts) do
    if o.score >= top.score - 0.1 and (o.bag and true or false) == (top.bag and true or false) then
      close[#close + 1] = o
      if priced then
        o.money = money(o.r)
        if not o.money then priced = false end
      end
    end
  end
  local best
  for _, o in ipairs(close) do
    if not best then best = o
    elseif priced then
      local a, b = o.money / o.ch, best.money / best.ch
      if a < b - 0.5 or (math.abs(a - b) <= 0.5 and o.score > best.score + 0.001) then best = o end
    elseif o.score > best.score + 0.001
      or (math.abs(o.score - best.score) <= 0.001 and (o.mats or 0) < (best.mats or 0)) then
      best = o
    end
  end
  return best
end

---------------------------------------------------------------- two recipes taking turns
-- A plan can go back and forth between two recipes, one craft at a time: a Rough Blasting Powder,
-- then the Rough Dynamite that uses it, then a powder again (each is the cheapest next point once
-- you hold the other's material). That showed as one row per craft (Kerry, Dec 11: "Duplicates").
-- Such a run becomes one row: the recipe that uses the other, with the other counted as made
-- along the way, like any material a plan makes ("Rough Dynamite x9 + 10 Rough Blasting Powder").
-- Rows for the same recipe that end up next to each other are joined. Crafts, materials and the
-- skill range are unchanged; only the rows are.
function ForeverArtisan.FoldSteps(steps)
  if type(steps) ~= "table" or #steps < 2 then return steps end
  local function uses(b, a) -- recipe b uses what recipe a makes
    if not (a and b and a.itemId) then return false end
    for _, g in ipairs(b.reagents or {}) do if g.id == a.itemId then return true end end
    return false
  end
  local function addSub(sub, r, n)
    for k in pairs(sub) do if k ~= r and k.name == r.name then r = k; break end end
    sub[r] = (sub[r] or 0) + n
  end
  local out, i = {}, 1
  local function push(st)
    local last = out[#out]
    if last and last.r == st.r then
      last.crafts = last.crafts + st.crafts
      last.to = st.to
      if st.est then last.est = true end
      last.sub = last.sub or {}
      for sr, n in pairs(st.sub or {}) do addSub(last.sub, sr, n) end
    else
      out[#out + 1] = st
    end
  end
  while i <= #steps do
    local a, b, c = steps[i], steps[i + 1], steps[i + 2]
    local main, part
    if b and c and c.r == a.r and b.r ~= a.r and a.crafts == 1 then
      if uses(b.r, a.r) then main, part = b.r, a.r elseif uses(a.r, b.r) then main, part = a.r, b.r end
    end
    if main then
      local j = i + 2
      while steps[j + 1] and steps[j + 1].r == steps[j - 1].r do j = j + 1 end
      local f = { r = main, crafts = 0, from = a.from, to = steps[j].to, sub = {}, train = main.train }
      for k = i, j do
        local st = steps[k]
        if st.r == main then f.crafts = f.crafts + st.crafts else addSub(f.sub, part, st.crafts) end
        for sr, n in pairs(st.sub or {}) do addSub(f.sub, sr, n) end
        if st.est then f.est = true end
      end
      push(f)
      i = j + 1
    else
      push(a)
      i = i + 1
    end
  end
  return out
end

---------------------------------------------------------------- training on the shopping list
-- Shopping list rows for recipes to train: what you can learn right now in one line (one trip to
-- the trainer), then the rest one line each with the skill you learn it at, soonest first.
function ForeverArtisan.TrainShopRows(shopping, skill)
  local FA = ForeverArtisan
  local now, later = {}, {}
  for _, e in ipairs(shopping or {}) do
    if e.train then
      if skill and (e.train.at or 0) <= skill then now[#now + 1] = e else later[#later + 1] = e end
    end
  end
  table.sort(later, function(a, b)
    if a.train.at ~= b.train.at then return a.train.at < b.train.at end
    return (a.name or "") < (b.name or "")
  end)
  local rows = {}
  local CLICK = "\n|cff80c0ffClick for a waypoint to %s|r"
  -- right-click puts a Train line on the on-screen goals list too (0.9.52)
  local T = FA.Track
  local MARK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t "
  local function on(e) return T and T.TrainTracked and T.TrainTracked(e.name) end
  local function trackTip(t) return "\n|cff80c0ff" .. (t and "Right-click to stop tracking it on screen" or "Right-click to track it on screen") .. "|r" end
  if #now > 0 then
    local names, lines, cost, npc = {}, {}, 0, nil
    for _, e in ipairs(now) do
      local n = (e.name or ""):gsub("^Train ", "")
      names[#names + 1] = n
      cost = cost + (e.price or 0)
      npc = npc or e.train.npc
      lines[#lines + 1] = n .. (e.price and ("  " .. FA.Money(e.price)) or "")
        .. (e.train.who and (FA.GRAY .. "  ·  " .. e.train.who .. "|r") or "")
    end
    local allOn = true
    for _, e in ipairs(now) do if not on(e) then allOn = false end end
    rows[#rows + 1] = { icon = 136235, tipTitle = "Train now", entry = { group = now },
      left = (allOn and MARK or "") .. FA.YELLOW .. "Train now: " .. table.concat(names, ", ") .. "|r",
      right = FA.YELLOW .. #now .. " to learn|r" .. (cost > 0 and (FA.GRAY .. "  ·  " .. FA.Money(cost) .. "|r") or ""),
      waypoint = npc,
      tip = "Your skill is high enough to learn these now, in one trip:\n" .. table.concat(lines, "\n")
        .. (npc and npc.n and CLICK:format(npc.n) or "") .. trackTip(allOn) }
  end
  for _, e in ipairs(later) do
    local t = on(e)
    rows[#rows + 1] = { icon = 136235, tipTitle = e.name, entry = e,
      left = (t and MARK or "") .. FA.YELLOW .. e.name .. "|r",
      right = FA.YELLOW .. ("at %d"):format(e.train.at) .. "|r" .. (e.price and (FA.GRAY .. "  ·  " .. FA.Money(e.price) .. "|r") or ""),
      waypoint = e.train.npc,
      tip = e.source .. (e.train.npc and e.train.npc.n and CLICK:format(e.train.npc.n) or "") .. trackTip(t) }
  end
  return rows
end

---------------------------------------------------------------- learned at a trainer
-- A recipe you train counts as learned right away, not once you next open the profession window (Kerry,
-- Nov 22: trained Bolt of Woolen Cloth, the list still said "Train now"). Each crafting module adds
-- fn(name, spellId) -> true when that was one of its recipes and it marked it learned.
local learnHooks = {}
function ForeverArtisan.OnLearn(fn) learnHooks[#learnHooks + 1] = fn end
function ForeverArtisan.RecipeLearned(name, spellId)
  local any = false
  for _, fn in ipairs(learnHooks) do
    local ok, hit = pcall(fn, name, spellId)
    if ok and hit then any = true end
  end
  if any then
    if ForeverArtisan.Track and ForeverArtisan.Track.Replan then pcall(ForeverArtisan.Track.Replan) end
    if ForeverArtisan.PlanPop and ForeverArtisan.PlanPop.Replan then pcall(ForeverArtisan.PlanPop.Replan) end
  end
  return any
end
-- "You have learned how to create a new item: Bolt of Woolen Cloth."
local function LearnPattern()
  local f = type(ERR_LEARN_RECIPE_S) == "string" and ERR_LEARN_RECIPE_S or "You have learned how to create a new item: %s."
  return "^" .. f:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", "(.+)") .. "$"
end
ForeverArtisan._LearnPattern = LearnPattern
do
  local ev = CreateFrame("Frame")
  pcall(ev.RegisterEvent, ev, "CHAT_MSG_SYSTEM")
  pcall(ev.RegisterEvent, ev, "NEW_RECIPE_LEARNED")
  ev:SetScript("OnEvent", function(_, e, a)
    if e == "NEW_RECIPE_LEARNED" then
      if type(a) == "number" then ForeverArtisan.RecipeLearned(nil, a) end
    elseif type(a) == "string" then
      -- the game hides some chat text from addons (a secret string, in dungeons and on deaths): skip it
      -- (0.9.58; Kerry's error: "attempt to index local 'a' (a secret string value)", RecipeFinds.lua:792)
      if ForeverArtisan.IsSecret and ForeverArtisan.IsSecret(a) then return end
      local name = a:match(LearnPattern())
      if name then ForeverArtisan.RecipeLearned(name, nil) end
    end
  end)
  -- hidden values: skip events that carry them, and drop their errors quietly (Core UI.lua)
  if ForeverArtisan.GuardEvents then ForeverArtisan.GuardEvents(ev) end
end

---------------------------------------------------------------- gathering tools
-- Do you have a tool for Skinning or Mining? The id list (from the game files) first, then anything in your
-- bags or worn whose tooltip says it "Serves as a ..." (the Yeti Skinner, bug report Nov 24: hotfixed items
-- aren't in the game files, so an id list alone kept missing new ones).
--   FA.HasTool(ids, phrase, cache) -> true / false, or nil when the game can't count items
--   cache: [itemID] = true/false, kept per module once an item's tooltip has loaded
function ForeverArtisan.HasTool(ids, phrase, cache)
  local count = (C_Item and C_Item.GetItemCount) or GetItemCount
  if not count then return nil end
  for _, id in ipairs(ids or {}) do
    cache[id] = true
    local ok, n = pcall(count, id)
    if ok and (n or 0) > 0 then return true end
  end
  local function says(id, read)
    if cache[id] ~= nil then return cache[id] end
    if not C_TooltipInfo then return false end
    local ok, data = pcall(read)
    local lines = ok and type(data) == "table" and data.lines
    if type(lines) ~= "table" or #lines < 2 then return false end -- not loaded yet: ask again next time
    local yes = false
    for _, l in ipairs(lines) do
      if type(l.leftText) == "string" and l.leftText:find(phrase, 1, true) then yes = true end
    end
    cache[id] = yes
    return yes
  end
  -- worn: a tool in a hand, a thrown one in the ranged slot
  if GetInventoryItemID then
    for _, slot in ipairs({ 16, 17, 18 }) do
      local ok, id = pcall(GetInventoryItemID, "player", slot)
      if ok and id and says(id, function() return C_TooltipInfo.GetInventoryItem("player", slot) end) then return true end
    end
  end
  local C = C_Container
  if C and C.GetContainerNumSlots and C.GetContainerItemID then
    for bag = 0, 4 do
      local okN, n = pcall(C.GetContainerNumSlots, bag)
      for slot = 1, (okN and n or 0) do
        local okI, id = pcall(C.GetContainerItemID, bag, slot)
        if okI and id and says(id, function() return C_TooltipInfo.GetBagItem(bag, slot) end) then return true end
      end
    end
  end
  return false
end
