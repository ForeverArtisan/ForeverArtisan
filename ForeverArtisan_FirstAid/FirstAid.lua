-- Copyright (c) 2026 ForeverArtisan. All rights reserved.
-- ForeverArtisan: First Aid
-- Reads your recipes from the First Aid window, shows what you can make right now for skill-ups,
-- plans the crafts to reach a target skill with a shopping list (bags, vendors, your gathering
-- logs), logs what you make, tells you where the next rank is trained, and adds First Aid lines
-- to material tooltips (cloth, herbs, venom sacs...).
local ADDON, ns = ...
ADDON = ADDON or "ForeverArtisan_FirstAid"
ns = ns or {}

local GREEN, YELLOW, RED, GRAY = "|cff40ff40", "|cffffff00", "|cffff4040", "|cff9d9d9d"
local AID_SKILL_LINE = 129

local db
local say = ForeverArtisan.Printer("First Aid")
ns.say = say
ns.DB = function() return db end

local function Today() return date("%Y-%m-%d") end

---------------------------------------------------------------- items
local function ItemName(id, fallback)
  if not id then return fallback or "?" end
  local f = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  local n = f and f(id)
  -- not loaded yet: ask the game for it; the list redraws when it arrives
  if not n and ForeverArtisan.WaitForItem then ForeverArtisan.WaitForItem(id) end
  return n or fallback or ("item:" .. id)
end
ns.ItemName = ItemName

local CountAPI = (C_Item and C_Item.GetItemCount) or GetItemCount
local function Count(id)
  if not id or not CountAPI then return 0 end
  local ok, n = pcall(CountAPI, id)
  return (ok and n) or 0
end
ns.Count = Count

-- bags plus your bank (as of your last visit, Core Stock.lua): what the plan and shopping list count as yours
local function Own(id)
  local B = ForeverArtisan and ForeverArtisan.BankCount
  return Count(id) + ((B and type(id) == "number") and (B(id)) or 0)
end
ns.Own = Own

---------------------------------------------------------------- per character
local function CharRec()
  db.chars = db.chars or {}
  local key = ForeverArtisan.CharKey(db.chars)
  local c = db.chars[key]
  if not c then c = { recipes = {} }; db.chars[key] = c end
  c.recipes = c.recipes or {}
  return c
end
ns.CharRec = CharRec
-- the craft queue (Core Queue.lua) reads your recipes for "AH or make" on its materials
if ForeverArtisan.Queue and ForeverArtisan.Queue.Register then
  ForeverArtisan.Queue.Register("First Aid", function() return db and CharRec().recipes end)
end
-- trained just now (Core RecipeFinds.lua): learned, before you next open the profession window
if ForeverArtisan.OnLearn then
  ForeverArtisan.OnLearn(function(name, spellId)
    local c = db.chars and db.chars[ForeverArtisan.CharKey(db.chars)]
    for _, r in pairs(c and c.recipes or {}) do
      if type(r) == "table" and not r.learned and ((name and r.name == name) or (spellId and r.id == spellId)) then
        r.learned = true
        if ns.OnChange then pcall(ns.OnChange) end
        return true
      end
    end
  end)
end

---------------------------------------------------------------- skill
local function IsAidName(n) return n and (n == "First Aid" or n == (PROFESSIONS_FIRST_AID or "First Aid")) end

local function SkillLive()
  if GetProfessions and GetProfessionInfo then
    local ok, a, b, c, d, e, f = pcall(GetProfessions)
    if ok then
      for _, idx in pairs({ e, a, b, c, d, f }) do -- pairs: a profession you lack is nil, and ipairs would stop there
        if idx then
          local name, _, rank, maxr, _, _, line, mod = GetProfessionInfo(idx)
          if rank and (line == AID_SKILL_LINE or IsAidName(name)) then return rank, mod, maxr end
        end
      end
    end
  end
  -- (not while the window shows someone else's profession: that would be their skill, 0.9.51)
  if C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoBySkillLineID
    and not (ForeverArtisan.OthersTradeSkill and ForeverArtisan.OthersTradeSkill()) then
    local ok, info = pcall(C_TradeSkillUI.GetProfessionInfoBySkillLineID, AID_SKILL_LINE)
    if ok and type(info) == "table" and (info.skillLevel or 0) > 0 then
      return info.skillLevel, info.skillModifier, info.maxSkillLevel
    end
  end
  if GetNumSkillLines and GetSkillLineInfo then
    for i = 1, GetNumSkillLines() do
      local name, header, _, rank, _, mod, maxr = GetSkillLineInfo(i)
      if not header and IsAidName(name) and rank then return rank, mod, maxr end
    end
  end
end

local function Skill()
  local r, m, mx = SkillLive()
  if not db then return r, m, mx end
  local c = CharRec()
  if r then c.skill = r; if mx and mx > 0 then c.skillMax = mx end; return r, m, mx or c.skillMax end
  -- the game's list loaded without this profession: not learned (or unlearned), so drop the old value
  if ForeverArtisan.ProfessionListLoaded and ForeverArtisan.ProfessionListLoaded() then
    c.skill = nil
    -- recipes marked learned here came from another character (or an old save): not this one's
    for _, r in pairs(c.recipes or {}) do r.learned = false end
    return nil
  end
  return c.skill, nil, c.skillMax
end
ns.Skill = Skill

function ns.Knows() return Skill() ~= nil end

---------------------------------------------------------------- recipe colors
-- Forever reports the skill where a recipe turns gray. First Aid ranges vary by recipe, so the
-- live color from your last window scan is used first; otherwise green is guessed 20 below gray
-- and yellow 40 below.
function ns.ColorFor(r, skill)
  if not r then return "unknown" end
  if not r.learned then return "unlearned" end
  if not skill then return "unknown" end
  -- the color the game showed when you last opened the window at this exact skill wins
  if r.scanSkill == skill and r.color then return r.color end
  if r.grayAt then
    if skill >= r.grayAt then return "gray" end
    -- guessed 40 and 20 below gray, moved to fit the colors you've seen at other skills
    local y, g = ForeverArtisan.RecipeBands(r, r.grayAt)
    if skill >= g then return "green" end
    if skill >= y then return "yellow" end
    return "orange"
  end
  if r.scanSkill == skill and r.color then return r.color end
  return "unknown"
end

-- chance that one craft gives a skill-up
function ns.Chance(r, skill)
  local c = ns.ColorFor(r, skill)
  if c == "orange" then return 1 end
  if (c == "yellow" or c == "green") and r.grayAt then return ForeverArtisan.FadeChance(r, r.grayAt, skill) end
  if c == "yellow" then return 0.75 end
  if c == "green" then return 0.25 end
  return 0
end

ns.COLOR_CODE = {
  orange = "|cffff8040", yellow = "|cffffff00", green = "|cff40c040", gray = "|cff808080",
  unlearned = "|cff9d9d9d", unknown = "|cffffffff",
}
ns.COLOR_WORD = {
  orange = "orange: always a skill-up", yellow = "yellow: usually a skill-up",
  green = "green: sometimes a skill-up", gray = "gray: no skill-ups", unlearned = "not learned", unknown = "",
}

---------------------------------------------------------------- reading the First Aid window
local AID_GROUP = { "bandage", "first aid", "anti-venom", "antivenom", "poultice", "tourniquet", "potion", "salve", "toxin" }
local function IsAidGroup(g)
  if not g then return false end
  g = g:lower()
  for _, w in ipairs(AID_GROUP) do if g:find(w, 1, true) then return true end end
  return false
end

local function Try(fn, ...)
  if type(fn) ~= "function" then return end
  local ok, a, b, c, d = pcall(fn, ...)
  if ok then return a, b, c, d end
end

local DIFF = { [0] = "orange", [1] = "yellow", [2] = "green", [3] = "gray" }

-- Is the open profession window First Aid? Ask the game first, then look at the recipes.
-- the game's own answer: true / false, or nil when it can't say (cheap; no recipe reads)
local function QuickOurs(ids)
  local T = C_TradeSkillUI
  if T.GetTradeSkillLineForRecipe and ids[1] then
    local a, b, c = Try(T.GetTradeSkillLineForRecipe, ids[1])
    if a or b or c then return a == AID_SKILL_LINE or c == AID_SKILL_LINE or IsAidName(b) or false end
  end
  if T.GetBaseProfessionInfo then
    local info = Try(T.GetBaseProfessionInfo)
    if type(info) == "table" and (info.professionID or info.professionName) then
      return info.professionID == AID_SKILL_LINE or IsAidName(info.professionName) or false
    end
  end
end

local function WindowIsFirstAid(ids, infos)
  local quick = QuickOurs(ids)
  if quick ~= nil then return quick end
  local aidy = 0
  for _, ri in ipairs(infos) do if IsAidGroup(ri.group) then aidy = aidy + 1 end end
  return aidy >= 3
end

local function ScanModern()
  local T = C_TradeSkillUI
  if not (T and T.GetAllRecipeIDs) then return end
  local ids = Try(T.GetAllRecipeIDs)
  if type(ids) ~= "table" or #ids == 0 then return end
  -- another profession's window: stop before reading every recipe
  if QuickOurs(ids) == false then return end
  ns.lastIdCount = #ids
  local infos = {}
  for _, id in ipairs(ids) do
    local ri = Try(T.GetRecipeInfo, id)
    if type(ri) == "table" and ri.name and not ri.isDummyRecipe then
      local group
      if ri.categoryID and T.GetCategoryInfo then
        local cat = Try(T.GetCategoryInfo, ri.categoryID)
        group = type(cat) == "table" and cat.name or nil
      end
      infos[#infos + 1] = { id = id, ri = ri, group = group }
    end
  end
  if not WindowIsFirstAid(ids, infos) then return end
  local rank = Skill()
  local known = CharRec().recipes
  local out = {}
  for _, e in ipairs(infos) do
    local ri = e.ri
    local r = { id = e.id, name = ri.name, learned = ri.learned and true or false, group = e.group,
                grayAt = (ri.maxTrivialLevel and ri.maxTrivialLevel > 0) and ri.maxTrivialLevel or nil,
                ups = (ri.numSkillUps and ri.numSkillUps > 1) and ri.numSkillUps or nil,
                color = ri.learned and DIFF[ri.relativeDifficulty] or nil, scanSkill = rank, reagents = {} }
    -- reagents and the made item don't change between scans: keep them instead of asking again
    local old = known[ri.name]
    local sch
    if old and old.id == e.id and old.reagents and #old.reagents > 0 then
      r.reagents, r.itemId = old.reagents, old.itemId
    else
      sch = T.GetRecipeSchematic and Try(T.GetRecipeSchematic, e.id, false)
    end
    if type(sch) == "table" then
      r.itemId = sch.outputItemID
      for _, slot in ipairs(sch.reagentSlotSchematics or {}) do
        local first = slot.reagents and slot.reagents[1]
        if first and first.itemID then
          r.reagents[#r.reagents + 1] = { id = first.itemID, n = slot.quantityRequired or 1, name = ItemName(first.itemID) }
        end
      end
    end
    if ForeverArtisan.KeepScanned then ForeverArtisan.KeepScanned(out, r) else out[r.name] = r end
  end
  return out
end

local OLD_KIND = { optimal = "orange", medium = "yellow", easy = "green", trivial = "gray" }
local function ScanOld()
  if not (GetTradeSkillLine and GetNumTradeSkills) then return end
  local name = GetTradeSkillLine()
  if not IsAidName(name) then return end
  local rank = Skill()
  local out, header = {}, nil
  for i = 1, GetNumTradeSkills() do
    local rname, kind = GetTradeSkillInfo(i)
    if kind == "header" then header = rname
    elseif rname then
      local r = { name = rname, learned = true, group = header, color = OLD_KIND[kind], scanSkill = rank, reagents = {} }
      local link = GetTradeSkillItemLink and GetTradeSkillItemLink(i)
      r.itemId = link and tonumber(link:match("item:(%d+)"))
      for j = 1, (GetTradeSkillNumReagents(i) or 0) do
        local n, _, cnt = GetTradeSkillReagentInfo(i, j)
        local rl = GetTradeSkillReagentItemLink and GetTradeSkillReagentItemLink(i, j)
        r.reagents[#r.reagents + 1] = { id = rl and tonumber(rl:match("item:(%d+)")), n = cnt or 1, name = n }
      end
      if ForeverArtisan.KeepScanned then ForeverArtisan.KeepScanned(out, r) else out[r.name] = r end
    end
  end
  return out
end

local recipeBySpell = {}
local function IndexRecipes()
  wipe(recipeBySpell)
  for name, r in pairs(CharRec().recipes) do if r.id then recipeBySpell[r.id] = r end end
end

local function Scan()
  if not db then return end
  -- someone else's recipes (linked in chat, a guild member's): not yours (0.9.51)
  if ForeverArtisan.OthersTradeSkill and ForeverArtisan.OthersTradeSkill() then return end
  local got = ScanModern() or ScanOld()
  if not got then return end
  local c, n, learned = CharRec(), 0, 0
  -- Season of Discovery recipes the window lists don't exist on Forever: not kept (Core RecipeFinds.lua)
  if ForeverArtisan.DropNotOnForever then ForeverArtisan.DropNotOnForever(got); ForeverArtisan.DropNotOnForever(c.recipes) end
  for name, r in pairs(got) do
    n = n + 1
    if r.learned then learned = learned + 1 end
    ForeverArtisan.NoteRecipeColor(c.recipes[name], r)
    c.recipes[name] = r
  end
  local first = not c.scanned
  c.scanned = time()
  IndexRecipes()
  if first then say(("Read your First Aid window: %d recipes, %d learned."):format(n, learned)) end
  if ns.OnChange then ns.OnChange() end
  return true
end

function ns.HasRecipes() return db and next(CharRec().recipes) ~= nil end

---------------------------------------------------------------- where to get things
-- Uses Core's vendor list and your Herbalism / Skinning / Mining / Fishing logs when they're loaded.
local function BestLogged(dbTable, id)
  if type(dbTable) ~= "table" or type(dbTable.zones) ~= "table" then return end
  local best, bestN
  for _, z in pairs(dbTable.zones) do
    local it = z.items and z.items[id]
    local n = it and (it.hauls or it.n)
    if n and (not bestN or n > bestN) then best, bestN = z, n end
  end
  if not best then return end
  if not best.sub or best.sub == best.zone then return best.zone end
  return best.sub .. " (" .. best.zone .. ")"
end

local function VendorFor(name, id)
  local V = ForeverArtisan and ForeverArtisan.Vendors
  if not (V and V.hitsForLink and (name or id)) then return end
  -- nearest first, Questie's vendors included for materials (Trade Contacts' sellers)
  local hits = V.sellers and V.sellers(id, name) or (name and V.hitsForLink(nil, name))
  local h
  -- a trainer teaching a recipe of the same name isn't a seller (its price is the training cost)
  for _, x in ipairs(hits or {}) do if not (x.item and x.item.train) then h = x; break end end
  if not h then return end
  return h.npc.n .. " (" .. (h.npc.s or h.npc.z or "?") .. ")" .. (h.npc.questie and ", from Questie" or ""), h.item and h.item.p
end

-- short text: where to get this material
function ns.SourceFor(id, name)
  local v = VendorFor(name, id)
  if v then return "Vendor: " .. v end
  local hint = ForeverArtisan and ForeverArtisan.VendorHint and ForeverArtisan.VendorHint(name or id)
  if hint then return "Vendor: " .. hint .. " (none in your Trade Contacts yet)" end
  local w = BestLogged(ForeverArtisanHerbalismDB, id)
  if w then return "Herb: " .. w end
  -- (not for cloth: a corpse looted right after a skin can land in the Skinning log)
  w = not (ForeverArtisan.IsCloth and ForeverArtisan.IsCloth(id, name)) and BestLogged(ForeverArtisanSkinningDB, id) or nil
  if w then return "Skin: " .. w end
  w = BestLogged(ForeverArtisanMiningDB, id)
  if w then return "Mine: " .. w end
  w = BestLogged(ForeverArtisanFishingDB, id)
  if w then return "Fish: " .. w end
  local drop = ForeverArtisan.MaterialWhere and ForeverArtisan.MaterialWhere(id)
  if drop then return drop end
  local qs = ForeverArtisan.QuestieMaterial and ForeverArtisan.QuestieMaterial(id)
  if qs then return qs end
  local herbAt = ForeverArtisan.HerbSkill and ForeverArtisan.HerbSkill(id)
  if herbAt then return ("Herb: gather it (Herbalism %d), or the Auction House. It's not in your Herbalism log yet."):format(herbAt) end
  if name and name:find("Cloth$") then return "Cloth: drops from humanoid mobs" end
  if name and name:find("Venom Sac$") then return "Drops from spiders" end
  return "Drops from mobs"
end

ns.RecipePrefixes = { "Manual: ", "Recipe: " }

-- where to buy an unlearned recipe, if Core's vendor list knows (First Aid books are "Manual: ...")
function ns.RecipeSource(name)
  local v, price = VendorFor("Manual: " .. name)
  if not v then v, price = VendorFor("Recipe: " .. name) end
  if not v then return end
  local money = price and GetCoinTextureString and GetCoinTextureString(price) or ""
  return v .. (money ~= "" and ("  " .. money) or "")
end

---------------------------------------------------------------- make now / plan
function ns.Makeable(r)
  if not r.reagents or #r.reagents == 0 then return 0 end
  local n
  for _, g in ipairs(r.reagents) do
    local can = math.floor(Count(g.id) / math.max(1, g.n or 1))
    n = (not n or can < n) and can or n
  end
  return n or 0
end

-- learned recipes that still give skill-ups, best first
function ns.MakeNow()
  local skill = (function() local r, m = Skill(); return r and (r + (m or 0)) end)()
  local out = {}
  for _, r in pairs(CharRec().recipes) do
    local c = ns.ColorFor(r, skill)
    if c == "orange" or c == "yellow" or c == "green" then
      out[#out + 1] = { r = r, color = c, chance = ns.Chance(r, skill), make = ns.Makeable(r) }
    end
  end
  -- your bags first, then with your bank mats, then once you buy vendor mats (Core Stock.lua)
  for _, e in ipairs(out) do
    e.m = (ForeverArtisan.MakeCounts and not (e.missing and #e.missing > 0)) and ForeverArtisan.MakeCounts(e.r, Count) or { bags = e.make, bank = e.make }
    e.tier = e.make > 0 and 3 or e.m.bank > 0 and 2 or e.m.buy and 1 or 0
  end
  table.sort(out, function(a, b)
    if a.tier ~= b.tier then return a.tier > b.tier end
    if a.chance ~= b.chance then return a.chance > b.chance end
    return (a.r.grayAt or 0) > (b.r.grayAt or 0)
  end)
  return out, skill
end

-- The skill typed in "Plan to skill" is kept for this character, so a /reload or training the next
-- rank doesn't stretch the plan to the new cap (0.9.61; Kerry, Dec 11: planned to 100, trained
-- Journeyman, reloaded, and the plan ran to 150: "it went from 4 to 40 ... before my eyes").
-- Forgotten once you reach it.
function ns.SetPlanTarget(n)
  local c = CharRec()
  if c then c.planTarget = tonumber(n) end
end
function ns.PlanTarget()
  local c, s = CharRec(), Skill()
  local t = c and tonumber(c.planTarget)
  if t and s and t > s then return t end
  if c and t and s then c.planTarget = nil end
end

-- A plan keeps its picks while you buy for it (0.9.61). Pressing Enter in the "Plan to skill" box
-- forgets them, so the next plan starts from what you have and today's prices.
function ns.FreshPlan()
  local c = CharRec()
  if c then c.planPicks = nil; c.planKnown = nil end
end

-- Plan crafts from your skill to a target. Picks the best learned recipe at each point.
-- Returns steps { r, crafts, from, to }, shopping { id, name, need, have, source }, stuckAt
function ns.Plan(target)
  local skill = Skill()
  local recs, ahead = CharRec().recipes, nil
  -- colors other players saw (built-in recipe list) fill in where yellow starts
  if ForeverArtisan.SeedSeen then ForeverArtisan.SeedSeen(recs, ns.SeedRecipes) end
  if not skill then
    -- planning ahead: this character doesn't have it, so from skill 1 with an alt's recipes or the
    -- recipes seen on the Forever beta (SeedRecipes.lua)
    local src, from, who
    if ForeverArtisan.AheadRecipes then src, from, who = ForeverArtisan.AheadRecipes(db and db.chars, ns.SeedRecipes) end
    if not src then return {}, {}, nil, nil, nil, nil, { none = true } end
    recs, skill, ahead = src, 1, { from = from, who = who }
  end
  local _, _, maxr = Skill()
  target = math.min(tonumber(target) or (ahead and 75 or (skill + 25)), 300)
  local learned = {}
  for _, r in pairs(recs) do if r.learned then learned[#learned + 1] = r end end
  -- plus recipes a trainer you've met still teaches (they join the plan at the skill they need)
  local untrained = 0
  if ForeverArtisan.PlanRecipes then learned, untrained = ForeverArtisan.PlanRecipes("First Aid", recs) end
  -- what you can make from your bags doesn't change while planning: count once
  local canMake = {}
  for _, r in ipairs(learned) do canMake[r] = ns.Makeable(r) > 0 end
  -- what each recipe's materials cost, looked up once per plan
  local memo = {}
  -- materials you still own at this point in the plan count as free, so the plan keeps using them
  local left = {}
  local function Left(id) if left[id] == nil then left[id] = Own(id) end; return left[id] end
  local function Money(r)
    if ForeverArtisan.OwnedMoney then return ForeverArtisan.OwnedMoney(r, Left, nil, memo) end
    return ForeverArtisan.CraftMoney(r, nil, memo)
  end
  -- market price only (what you own doesn't count): whether a cheaper recipe is worth leaving the last plan's
  local function Market(r) return ForeverArtisan.CraftMoney(r, nil, memo) end
  local steps, byName, s, stuck = {}, {}, skill, nil
  -- the last plan's picks, so buying its materials doesn't reshuffle it (0.9.51)
  local prevPicks, newPicks = (not ahead and CharRec().planPicks) or {}, {}
  -- the recipes the last plan could use: one that's new since then may take a kept pick's place (0.9.61)
  local known = (not ahead and CharRec().planKnown) or nil
  local function IsNew(o) return known ~= nil and not known[o.r.name] end
  local guard = 0
  while s < target and guard < 400 do
    guard = guard + 1
    -- prefer the best skill-up chance, but favor recipes you can already make from your bags;
    -- when two are close, the cheaper one per skill point
    local opts = {}
    for _, r in ipairs(learned) do
      local ch = (not r.train or s >= r.train.at) and ns.Chance(r, s) or 0
      if ch > 0 then opts[#opts + 1] = { r = r, ch = ch, bag = canMake[r], score = ch + (canMake[r] and 0.15 or 0) } end
    end
    local pick, rel, gap = ForeverArtisan.PickRecipe(opts, Money, prevPicks[s], Market, prevPicks["r" .. s], prevPicks["c" .. s], IsNew)
    if pick then newPicks[s] = pick.r.name; newPicks["r" .. s] = rel; newPicks["c" .. s] = gap end
    if not pick then stuck = s; break end
    local best, bestChance = pick.r, pick.ch
    local st = byName[best.name]
    if not st or steps[#steps] ~= st then
      st = { r = best, crafts = 0, from = s, to = s, train = best.train }
      steps[#steps + 1] = st
      byName[best.name] = st
    end
    st.crafts = st.crafts + 1 / bestChance
    for _, g in ipairs(best.reagents or {}) do
      if g.id then left[g.id] = Left(g.id) - (g.n or 1) / bestChance end
    end
    if bestChance < 1 then st.est = true end
    s = s + (best.ups or 1)
    st.to = s
  end
  if not ahead then
    local c = CharRec(); c.planPicks = c.planPicks or {}
    for k, v in pairs(newPicks) do c.planPicks[k] = v end
    c.planKnown = {}
    for _, r in ipairs(learned) do c.planKnown[r.name] = true end
  end
  local need = {}
  for _, st in ipairs(steps) do
    st.crafts = math.ceil(st.crafts)
    for _, g in ipairs(st.r.reagents or {}) do
      if g.id then
        local e = need[g.id] or { id = g.id, name = g.name, need = 0 }
        e.need = e.need + st.crafts * (g.n or 1)
        need[g.id] = e
      end
    end
  end
  local shopping = {}
  -- recipes to learn on the way: one line each, with the trainer and what it costs
  local trained = {}
  for _, st in ipairs(steps) do
    local t = st.train
    if t and not trained[st.r.name] then
      trained[st.r.name] = true
      shopping[#shopping + 1] = { name = "Train " .. st.r.name, need = 1, have = 0, train = t, price = t.cost,
        source = ("Learn it at %d from %s%s."):format(t.at, t.who or "a trainer",
          t.cost and (" for " .. ForeverArtisan.Money(t.cost)) or "") }
    end
  end
  for _, e in pairs(need) do
    e.name = ItemName(e.id, e.name)
    e.have = Own(e.id)
    e.source = ns.SourceFor(e.id, e.name)
    shopping[#shopping + 1] = e
  end
  -- what each thing costs: your Auction House visits or Auctionator, or a vendor when cheaper
  if ForeverArtisan.PriceShopping then ForeverArtisan.PriceShopping(shopping) end
  table.sort(shopping, function(a, b)
    if (a.train ~= nil) ~= (b.train ~= nil) then return a.train ~= nil end
    if a.train and b.train and a.train.at ~= b.train.at then return a.train.at < b.train.at end
    local sa, sb = a.need - a.have, b.need - b.have
    if (sa > 0) ~= (sb > 0) then return sa > 0 end
    return (a.name or "") < (b.name or "")
  end)
  local hint
  if stuck then
    local any = false
    for _, r in ipairs(learned) do if r.train then any = true end end
    if not any and ForeverArtisan.TrainHint then hint = ForeverArtisan.TrainHint("First Aid", untrained) end
  end
  return steps, shopping, stuck, target, maxr, hint, ahead
end

---------------------------------------------------------------- where to learn it
-- Not learned yet: the nearest trainer in your Trade Contacts whose list includes the
-- Apprentice rank (an Expert-only trainer is skipped). Nil when you haven't met one.
function ns.LearnFrom()
  local V = ForeverArtisan and ForeverArtisan.Vendors
  if not (V and V.search) then return end
  local prof = "first aid"
  for _, h in ipairs(V.search(prof) or {}) do
    for _, r in ipairs(h.ranks or {}) do
      local n = r:lower()
      if n:find("apprentice", 1, true) and n:find(prof, 1, true) then return h.npc end
    end
  end
  -- no Apprentice trainer on file: the closest trainer for it you've met or passed
  if V.nearestTrainer then return V.nearestTrainer("First Aid") end
end

---------------------------------------------------------------- session + craft log
local session = { crafts = 0, ups = 0, start = nil, last = nil }
ns.session = session

function ns.SessionInfo()
  local s = { crafts = session.crafts, ups = session.ups, last = session.last }
  if session.start then
    s.mins = (GetTime() - session.start) / 60
    -- skill-ups per hour, once there's enough time to mean something (a quick batch looked like 1,000+ crafts/hour)
    if s.mins >= 5 and session.ups > 0 then s.upsPerHour = math.floor(session.ups * 60 / s.mins + 0.5) end
  end
  return s
end

---------------------------------------------------------------- where to train next
-- Classic answers until Forever data is logged. Forever reworked First Aid, so each line says so.
local ADVICE = {
  Horde = {
    [75]  = "Journeyman: any First Aid trainer (needs 50). Arnok (Undercity), Rawrk (Orgrimmar), Pand Stonebinder (Thunder Bluff).",
    [150] = "Expert: book 'Expert First Aid - Under Wraps' (needs 125, 1g). Balai Lok'Wein, Brackenwall Village, Dustwallow Marsh.",
    [225] = "Artisan: quest 'Triage' (needs 225, level 35). Doctor Gregory Victor, Hammerfall, Arathi Highlands.",
    [300] = "Top rank. Nothing left to train.",
  },
  Alliance = {
    [75]  = "Journeyman: any First Aid trainer (needs 50). Shaina Fuller (Stormwind), Nissa Firestone (Ironforge), Byancie (Darnassus).",
    [150] = "Expert: book 'Expert First Aid - Under Wraps' (needs 125, 1g). Deneb Walker, inside Stromgarde Keep, Arathi Highlands (hostile mobs in the keep).",
    [225] = "Artisan: quest 'Triage' (needs 225, level 35). Doctor Gustaf VanHowzen, Theramore Isle, Dustwallow Marsh.",
    [300] = "Top rank. Nothing left to train.",
  },
}
local function Faction()
  local f = UnitFactionGroup and UnitFactionGroup("player")
  return (f == "Alliance" or f == "Horde") and f or "Horde"
end

-- the next rank's trainer, book seller or quest giver, for the Waypoint button (0.9.52)
-- book sellers: the waypoint when you haven't met one (0.9.60; Kerry at 150/150: "first aid not showing trainer")
local NEXT_RANK = { prof = "First Aid", book = { id = 16084, name = "Expert First Aid - Under Wraps",
    seller = { Horde = { n = "Balai Lok'Wein", z = "Dustwallow Marsh", s = "Brackenwall Village", m = 1445, x = 36.4, y = 30.4 },
               Alliance = { n = "Deneb Walker", z = "Arathi Highlands", s = "Stromgarde Keep", m = 1417, x = 27.1, y = 58.8 } } },
  quest = { Horde = { id = 12920, n = "Doctor Gregory Victor", z = "Arathi Highlands", s = "Hammerfall", m = 1417, x = 73.4, y = 36.8 },
            Alliance = { id = 12939, n = "Doctor Gustaf VanHowzen", z = "Dustwallow Marsh", s = "Theramore Isle", m = 1445, x = 67.8, y = 48.8 } } }
ns.NEXT_RANK = NEXT_RANK
function ns.SkillInfo()
  local rank, mod, max = Skill()
  local info = { rank = rank, mod = mod, max = max }
  if not rank then return info end
  local c = CharRec()
  info.capped = max and rank >= max and max < 300
  info.faction = Faction()
  info.advice = max and ADVICE[info.faction][max]
  -- too low for the Artisan quest yet? say so, and when you can (0.9.56; Expert has no level here)
  local need = max == 225 and 35 or nil
  local lf = ForeverArtisan.LevelFirst and ForeverArtisan.LevelFirst(need)
  if lf then info.needLevel, info.levelNote = need, lf; if info.advice then info.advice = info.advice .. lf end end
  if info.capped and ForeverArtisan.NextRankNPC then info.trainer, info.nextLabel, info.nextRank = ForeverArtisan.NextRankNPC(NEXT_RANK, max) end
  info.sinceUp = c.sinceUp or 0
  local log = c.skillLog or {}
  local n, sum = 0, 0
  for i = #log, math.max(1, #log - 9), -1 do
    if (log[i].c or 0) > 0 then n, sum = n + 1, sum + log[i].c end
  end
  if session.ups > 0 then info.cpp = session.crafts / session.ups elseif n > 0 then info.cpp = sum / n end
  return info
end

local function OnMade(r)
  local c = CharRec()
  c.log = c.log or {}
  local e = c.log[r.name] or { n = 0 }
  local rank = Skill()
  e.n = e.n + 1
  e.lastSeen = Today()
  if rank then e.lo = math.min(e.lo or rank, rank); e.hi = math.max(e.hi or rank, rank) end
  c.log[r.name] = e
  c.sinceUp = (c.sinceUp or 0) + 1
  session.crafts = session.crafts + 1
  session.start = session.start or GetTime()
  session.last = r.name
  if ns.OnChange then ns.OnChange() end
end

function ns.ResetLog()
  local c = CharRec()
  c.log = {}
  say("Craft log cleared.")
  if ns.OnChange then ns.OnChange() end
end

---------------------------------------------------------------- tooltips
-- material: which of your recipes use it (and their color); recipe item: learned or not, gray at
local usedBy = {}
local function IndexUses()
  wipe(usedBy)
  for _, r in pairs(CharRec().recipes) do
    for _, g in ipairs(r.reagents or {}) do
      if g.id then usedBy[g.id] = usedBy[g.id] or {}; table.insert(usedBy[g.id], r) end
    end
  end
  -- learned first, sorted once here instead of on every tooltip
  for _, list in pairs(usedBy) do
    table.sort(list, function(a, b)
      if (a.learned and 1 or 0) ~= (b.learned and 1 or 0) then return a.learned and true or false end
      return (a.name or "") < (b.name or "")
    end)
  end
end

local function ItemTip(tt, mlink)
  if not db or db.settings.tooltips == false or not ForeverArtisan.TipOn("prof") or not tt or tt.faAidDone then return end
  local name, link = tt:GetItem()
  -- a vendor's item: the merchant hook below hands over its link (0.9.57; a player: the alts line
  -- "doesn't seem to show up when the recipe is for sale on a vendor")
  if mlink then link = link or mlink; name = name or mlink:match("%[(.-)%]") end
  local id = link and tonumber(link:match("item:(%d+)"))
  if not id then return end
  -- most items are nothing to us: check the cheap lookups before reading the skill
  local recipes = CharRec().recipes
  -- "Manual: Heavy Silk Bandage" (or "Recipe: ...")
  local rname = name and (name:match("^Manual: (.+)$") or name:match("^Recipe: (.+)$"))
  local uses = usedBy[id]
  -- a recipe item: you, then your other characters with this profession, who knows it and who can
  -- learn it now (0.9.55, CurseForge request: "show what alts know or could learn a recipe")
  if rname and ForeverArtisan.RecipeWho then
    local rows, need = ForeverArtisan.RecipeWho("First Aid", rname, db.chars, tt)
    if rows then
      tt.faAidDone = true
      tt:AddLine(" ")
      local r = recipes[rname]
      if r and ns.Knows() then
        ForeverArtisan.TipLine(tt, ("|cffd4a94e%s|r  %s%s|r%s"):format("First Aid", r.learned and GREEN or YELLOW, r.learned and "You know this recipe" or "Not learned yet",
          r.grayAt and (GRAY .. "  ·  gray at " .. r.grayAt .. "|r") or ""))
      else
        ForeverArtisan.TipLine(tt, "|cffd4a94e" .. "First Aid" .. "|r" .. (need and (GRAY .. "  ·  needs " .. need .. "|r") or ""))
      end
      for _, l in ipairs(rows) do tt:AddLine(l) end
      tt:Show()
      return
    end
  end
  if not (rname and recipes[rname]) and not (uses and #uses > 0) then return end
  if not ns.Knows() then return end
  local skill = Skill()
  if rname and recipes[rname] then
    tt.faAidDone = true
    local r = recipes[rname]
    tt:AddLine(" ")
    ForeverArtisan.TipLine(tt, ("|cffd4a94eFirst Aid|r  %s%s|r%s"):format(r.learned and GREEN or YELLOW, r.learned and "You know this recipe" or "Not learned yet",
      r.grayAt and (GRAY .. "  ·  gray at " .. r.grayAt .. "|r") or ""))
    tt:Show()
    return
  end
  tt.faAidDone = true
  tt:AddLine(" ")
  ForeverArtisan.TipLine(tt, "|cffd4a94eFirst Aid:|r used in")
  local shown = 0
  for _, r in ipairs(uses) do
    if shown >= 3 then break end
    local c = ns.ColorFor(r, skill)
    tt:AddLine("  " .. ns.COLOR_CODE[c] .. r.name .. "|r" .. (r.learned and "" or (GRAY .. "  (not learned)|r")))
    shown = shown + 1
  end
  if #uses > 3 then tt:AddLine(GRAY .. "  +" .. (#uses - 3) .. " more|r") end
  tt:Show()
end

-- the /fa Tooltips tab's switch turns this window's checkbox back on too (0.9.51)
if ForeverArtisan.TipOwner then ForeverArtisan.TipOwner("prof", function(on) if db then db.settings.tooltips = on end end) end

local function HookTooltips()
  local function clear(self) self.faAidDone = nil end
  if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt)
      if tt == GameTooltip or tt == ItemRefTooltip then pcall(ItemTip, tt) end
    end)
  else
    for _, tt in ipairs({ GameTooltip, ItemRefTooltip }) do
      tt:HookScript("OnTooltipSetItem", function(self) pcall(ItemTip, self) end)
    end
  end
  GameTooltip:HookScript("OnTooltipCleared", clear)
  -- a vendor's window: run once more with the item's link, in case the tooltip didn't hand one over
  if hooksecurefunc and GameTooltip.SetMerchantItem then
    hooksecurefunc(GameTooltip, "SetMerchantItem", function(self, i)
      local l = GetMerchantItemLink and GetMerchantItemLink(i)
      if l then pcall(ItemTip, self, l) end
    end)
  end
  ItemRefTooltip:HookScript("OnTooltipCleared", clear)
end

---------------------------------------------------------------- events
local ev = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "TRADE_SKILL_SHOW",
  "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED", "UNIT_SPELLCAST_SUCCEEDED",
  "CHAT_MSG_SKILL", "SKILL_LINES_CHANGED", "BAG_UPDATE_DELAYED" }) do
  pcall(ev.RegisterEvent, ev, e)
end

local scanToken = 0
local function ScanSoon()
  scanToken = scanToken + 1
  local tok = scanToken
  if C_Timer then
    -- read twice: some windows fill their list a moment after they open
    -- read twice only when needed: the list can fill a moment after the window opens
    local got = false
    C_Timer.After(0.5, function() if tok == scanToken then local ok, r = pcall(Scan); got = ok and r == true; IndexUses() end end)
    C_Timer.After(2.0, function()
      if tok ~= scanToken then return end
      local T = C_TradeSkillUI
      local ids = T and T.GetAllRecipeIDs and Try(T.GetAllRecipeIDs)
      if not got or (type(ids) == "table" and #ids ~= (ns.lastIdCount or 0)) then pcall(Scan); IndexUses() end
    end)
  else
    pcall(Scan); IndexUses()
  end
end

-- Forever's newer profession window doesn't always send the trade skill events: also read when it shows.
local hookedFrames = {}
local function HookFrames()
  for _, name in ipairs({ "ProfessionsFrame", "TradeSkillFrame", "CraftFrame" }) do
    local f = _G[name]
    if f and f.HookScript and not hookedFrames[name] then
      hookedFrames[name] = true
      f:HookScript("OnShow", ScanSoon)
      if f.IsShown and f:IsShown() then ScanSoon() end
    end
  end
end

ev:SetScript("OnEvent", function(_, e, a1, a2, a3)
  if e == "ADDON_LOADED" and a1 == ADDON then
    ForeverArtisanFirstAidDB = ForeverArtisanFirstAidDB or {}
    db = ForeverArtisanFirstAidDB
    db.version = ForeverArtisan.Version()
    db.settings = db.settings or {}
    -- drop Season of Discovery recipes an older version saved (they don't exist on Forever)
    if ForeverArtisan.DropNotOnForever then
      for _, c in pairs(db.chars or {}) do if type(c) == "table" then ForeverArtisan.DropNotOnForever(c.recipes) end end
    end
    if db.settings.tooltips == nil then db.settings.tooltips = true end
    if db.settings.verbose == nil then db.settings.verbose = false end
    HookFrames()
    return
  end
  if e == "ADDON_LOADED" then HookFrames() return end
  if not db then return end
  if e == "PLAYER_LOGIN" then
    HookTooltips(); HookFrames()
  elseif e == "PLAYER_ENTERING_WORLD" then
    Skill(); IndexRecipes(); IndexUses()
  elseif e == "TRADE_SKILL_SHOW" or e == "TRADE_SKILL_LIST_UPDATE" or e == "TRADE_SKILL_DATA_SOURCE_CHANGED" then
    ScanSoon()
  elseif e == "UNIT_SPELLCAST_SUCCEEDED" and a1 == "player" then
    local r = a3 and recipeBySpell[a3]
    if r then OnMade(r) end
  elseif e == "CHAT_MSG_SKILL" then
    if type(a1) == "string" and a1:find("First Aid", 1, true) then
      local n = tonumber(a1:match("(%d+)%.?%s*$")) or tonumber(a1:match("(%d+)"))
      if n then
        local c = CharRec()
        c.skill = n
        session.ups = session.ups + 1
        c.skillLog = c.skillLog or {}
        c.skillLog[#c.skillLog + 1] = { s = n, c = c.sinceUp or 0, d = Today(), t = time() }
        if #c.skillLog > 500 then table.remove(c.skillLog, 1) end
        c.sinceUp = 0
        if ns.OnChange then ns.OnChange() end
      end
    end
  elseif e == "SKILL_LINES_CHANGED" then
    Skill()
  elseif e == "BAG_UPDATE_DELAYED" then
    if ns.OnChange then ns.OnChange("bags") end
  end
end)

---------------------------------------------------------------- slash
SLASH_FAAID1 = "/faaid"
SlashCmdList.FAAID = function(msg)
  if not db then return end
  local cmd, rest = (msg or ""):match("^(%S*)%s*(.-)$")
  cmd = (cmd or ""):lower()
  if cmd == "" then
    if ns.ToggleWindow then ns.ToggleWindow() end
  elseif not ns.Knows() then
    say("You haven't learned First Aid on this character.")
  elseif not ns.HasRecipes() then
    say("Open your First Aid window once so I can read your recipes.")
  elseif cmd == "next" or cmd == "now" then
    local list, skill = ns.MakeNow()
    if #list == 0 then say(("Skill %d. None of your recipes give skill-ups. Learn new ones or train."):format(skill or 0)) return end
    say(("Skill %d. Best crafts right now:"):format(skill))
    for i = 1, math.min(6, #list) do
      local e = list[i]
      say(("  %s%s|r  %s"):format(ns.COLOR_CODE[e.color], e.r.name,
        e.make > 0 and (GREEN .. "can make " .. e.make .. "|r") or (GRAY .. "missing materials|r")))
    end
  elseif cmd == "plan" or cmd == "shop" then
    local steps, shopping, stuck, target = ns.Plan(tonumber(rest))
    say(("Plan to %d:"):format(target or 0))
    local info = ns.SkillInfo()
    if info.capped and (target or 0) > info.max then
      say(RED .. ("Capped at %d. Train the next rank first; the plan past %d won't count until you do.%s|r"):format(info.max, info.max, info.levelNote or ""))
    end
    for _, st in ipairs(steps) do say(("  %s  x%d  %s(%d-%d)|r"):format(st.r.name, st.crafts, GRAY, st.from, st.to)) end
    if stuck then say(YELLOW .. ("Your recipes run out at %d. Learn new recipes to go further.|r"):format(stuck)) end
    for _, e in ipairs(shopping) do
      local short = e.need - e.have
      say(("  %s%s|r  %d/%d  %s%s|r"):format(short > 0 and YELLOW or GREEN, e.name, math.min(e.have, e.need), e.need, GRAY, e.source))
    end
  elseif cmd == "tooltips" then
    db.settings.tooltips = not (db.settings.tooltips and ForeverArtisan.TipOn("prof"))
    if db.settings.tooltips then ForeverArtisan.SetTip("prof", true, true) end
    say("First Aid tooltip lines " .. (db.settings.tooltips and "on." or "off."))
  elseif cmd == "reset" and rest:lower() == "confirm" then
    ns.ResetLog()
  else
    local i = ns.SkillInfo()
    local n, learned = 0, 0
    for _, r in pairs(CharRec().recipes) do n = n + 1; if r.learned then learned = learned + 1 end end
    say(("Skill: %s  ·  %d recipes read, %d learned"):format(i.rank and (i.rank .. (i.max and ("/" .. i.max) or "")) or "?", n, learned))
    say("Commands: /fa aid (window), next, plan [skill], tooltips, reset confirm")
  end
end

-- hidden values: skip events that carry them, and drop their errors quietly (Core UI.lua)
ForeverArtisan.GuardEvents(ev)
