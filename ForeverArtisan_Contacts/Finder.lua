-- Copyright (c) 2026 ForeverArtisan. All rights reserved.
-- ForeverArtisan: Trade Contacts - finder. Turns your saved contacts into answers:
-- "Sold by" lines on item tooltips, search, and waypoints. NPCs you've met, plus (with Questie
-- installed) the vendors it knows for profession materials, tagged Questie.
local ADDON, ns = ...
local FA = ForeverArtisan
local GOLD, GREY = FA.GOLD, FA.GRAY
local PREFIX = FA.Prefix("Trade Contacts")
local MAX_TIP_LINES = 3

local npcs, byId, byName = {}, {}, {}
local metKeys = {} -- NPC ids and names you've met: their Questie copies stay out
local dirty = true

local function DB() return ForeverArtisanContactsDB end
local function Settings() return (DB() and DB().settings) or {} end

---------------------------------------------------------------- saved contacts -> lookup tables

-- "Requires Tailoring (125)" -> "Tailoring (125)"
local function skillReq(requires)
  for _, r in ipairs(requires or {}) do
    local rest = r:match("^Requires (.+)$")
    if rest and not rest:find("^Level") and rest:find("%(%d+%)") then return rest end
  end
end

-- How many game updates since this contact was last seen: 0 = current, 1 = before the last
-- update (shown, marked), 2+ = not seen through two updates (hidden from tooltips and search).
local function UpdatesSince(e)
  local builds = DB() and DB().builds
  if not builds or #builds == 0 or not e.build then return 0 end
  for i = #builds, 1, -1 do
    if builds[i] == e.build then return #builds - i end
  end
  return #builds -- older than anything we remember
end
ns.HIDE_AFTER = 2

local STATUS_WORD = { available = true, unavailable = true, used = true }

local function Rebuild()
  wipe(npcs); wipe(byId); wipe(byName)
  local entries = DB() and DB().entries or {}
  -- A crafting NPC you talked to whose trainer or shop window never opened (a trainer who
  -- won't train you yet only shows chat) is still a contact: "visited, no list yet".
  -- preview (/fa contacts seeds preview, until /reload): see the beta trainers the way a new player
  -- does, by setting aside your own records of the same NPCs
  local asSeed = {}
  if ns.seedPreview then
    for _, sd in ipairs(ns.SEED_TRAINERS or {}) do asSeed[sd.id] = true; asSeed[sd.n] = true end
  end
  local function setAside(e) return ns.seedPreview and (asSeed[e.npcId or false] or asSeed[e.name or false]) end
  local full = {}
  local current = {} -- your records not yet hidden as out of date: only these keep QuestieDB's copy out
  for _, e in pairs(entries) do
    if not setAside(e) and (e.kind == "vendor" or e.kind == "trainer" or e.kind == "service") and UpdatesSince(e) < ns.HIDE_AFTER then
      if e.npcId then current[e.npcId] = true end
      if e.name then current[e.name] = true end
    end
    if setAside(e) then -- previewing: as if never met
    elseif e.kind == "vendor" or e.kind == "trainer" then
      if e.npcId then full[e.npcId] = true end
      if e.name then full[e.name] = true end
    end
  end
  -- the built-in trainer list by id and name: a trainer you only talked to (no list yet) gets its
  -- skills from there (0.9.51: talking to Magar hid his Journeyman Tailoring, so FA sent a player
  -- standing in Orgrimmar to Undercity)
  local seedOf = {}
  if not Settings().seedsOff then
    for _, sd in ipairs(ns.SEED_TRAINERS or {}) do
      if ns.SeedFits and ns.SeedFits(sd) then seedOf[sd.id] = sd; seedOf[sd.n] = seedOf[sd.n] or sd end
    end
  end
  for key, e in pairs(entries) do
    if setAside(e) then e = {} end
    local chatOnly = e.kind == "service" and e.name and e.title and ns.IsRelevant and ns.IsRelevant(e.title)
      and not full[e.npcId or false] and not full[e.name]
    if chatOnly then full[e.npcId or e.name] = true; full[e.name] = true end -- you talked to them: no seed copy
    if ((e.kind == "vendor" or e.kind == "trainer") and e.name) or chatOnly then
      local npc = { id = e.npcId, n = e.name, t = e.title, k = e.kind, z = e.zone, s = e.subzone, m = e.mapID, x = e.x, y = e.y,
                    seen = e.seenAt or e.lastSeen, visited = e.lastSeen, age = UpdatesSince(e), key = key, items = {} }
      if e.kind == "vendor" then
        for _, it in ipairs(e.items or {}) do
          if it.name then
            -- paid in something else too (30 Merchant's Favor for the smoothie recipes): kept as words
            local cur
            for _, c in ipairs(type(it.cost) == "table" and it.cost or {}) do
              if c.item and c.amount then cur = (cur and (cur .. " + ") or "") .. c.amount .. " " .. c.item end
            end
            npc.items[#npc.items + 1] = { n = it.name, id = it.itemId, p = it.priceCopper, lv = it.levelReq,
              sk = skillReq(it.requires), lim = it.limited, stack = it.stack, cur = cur }
          end
        end
      elseif chatOnly and not (e.skills and #e.skills > 0) then
        local sd = seedOf[e.npcId or false] or seedOf[e.name or false]
        for _, sk in ipairs(sd and sd.skills or {}) do
          npc.items[#npc.items + 1] = { n = sk.n, p = sk.p, sk = sk.sk, lv = sk.lv, train = true }
        end
        if sd then npc.seed = true end -- the skills are the built-in list's, not what you saw
      else
        for _, sk in ipairs(e.skills or {}) do
          if sk.name then
            -- older saves hold the status in rank ("Camp Tent (unavailable)"); keep real ranks only
            local rank = sk.rank and not STATUS_WORD[sk.rank:lower()] and sk.rank or nil
            npc.items[#npc.items + 1] = { n = sk.name .. (rank and (" (" .. rank .. ")") or ""), p = sk.priceCopper,
              sk = sk.skillReq, lv = sk.levelReq, train = true }
          end
        end
      end
      npcs[#npcs + 1] = npc
      -- contacts not seen through two game updates stay in the list but stop answering questions
      if npc.age < ns.HIDE_AFTER then
      for _, it in ipairs(npc.items) do
        local hit = { npc = npc, item = it }
        if it.id then byId[it.id] = byId[it.id] or {}; table.insert(byId[it.id], hit) end
        local key = it.n:lower()
        byName[key] = byName[key] or {}; table.insert(byName[key], hit)
      end
      end
    end
  end
  -- Seeded trainers (SeedTrainers.lua): profession trainers met on the Forever beta. Only the ones this
  -- player hasn't met (their own record wins), that fit their faction and that they haven't hidden.
  local st = Settings()
  local seeded = {}
  if not st.seedsOff then
    local hidden = st.hiddenSeeds or {}
    for _, sd in ipairs(ns.SEED_TRAINERS or {}) do
      if not full[sd.id] and not full[sd.n] and not hidden[sd.id] and ns.SeedFits(sd) then
        local npc = { id = sd.id, n = sd.n, t = sd.t, k = "trainer", z = sd.z, s = sd.s, m = sd.m, x = sd.x, y = sd.y,
                      seen = sd.seen, age = 0, key = "seed:" .. sd.id, seed = true, items = {} }
        for _, sk in ipairs(sd.skills or {}) do
          npc.items[#npc.items + 1] = { n = sk.n, p = sk.p, sk = sk.sk, lv = sk.lv, train = true }
        end
        npcs[#npcs + 1] = npc
        seeded[sd.id] = true; seeded[sd.n] = true
        for _, it in ipairs(npc.items) do
          local hit = { npc = npc, item = it }
          local key = it.n:lower()
          byName[key] = byName[key] or {}; table.insert(byName[key], hit)
        end
      end
    end
  end
  -- QuestieDB trainers (QuestieTrainers.lua), when the player has Questie: who and where only.
  -- Your own contacts and the beta trainers win.
  local fromQuestie = ns.QuestieTrainers and ns.QuestieTrainers()
  if fromQuestie then
    local mapName = {}
    for _, q in ipairs(fromQuestie) do
      if not full[q.id] and not full[q.n] and not current[q.id] and not current[q.n] and not seeded[q.id] and not seeded[q.n]
         and ns.SeedFits(q) and ns.MyClassFits(q) then
        if mapName[q.m] == nil then
          local ok, info = pcall(C_Map.GetMapInfo, q.m)
          mapName[q.m] = ok and info and info.name or false
        end
        -- an innkeeper, flight master or bank is a "place" (search only), not a trainer
        local place = type(q.prof) == "string" and q.prof:match("^service:(.+)$")
        npcs[#npcs + 1] = { id = q.id, n = q.n, t = q.t, k = place and "place" or "trainer", place = place or nil,
                            z = mapName[q.m] or nil, m = q.m, x = q.x, y = q.y,
                            age = 0, key = "questie:" .. q.id, questie = true, items = {} }
      end
    end
  end
  wipe(metKeys)
  for k in pairs(full) do metKeys[k] = true end
  for k in pairs(current) do metKeys[k] = true end
  table.sort(npcs, function(a, b) return (a.n or "") < (b.n or "") end)
  dirty = false
end

-- a Questie class trainer fits only your own class (a mage isn't shown warrior trainers)
function ns.MyClassFits(q)
  local cls = type(q.prof) == "string" and q.prof:match("^class:(.+)$")
  if not cls then return true end
  local mine = UnitClass and select(2, UnitClass("player"))
  local name = UnitClass and UnitClass("player")
  if not mine and not name then return true end
  return (type(name) == "string" and name:lower() == cls) or (type(mine) == "string" and mine:lower() == cls)
end

-- a seed fits the player's faction (neutral towns fit both)
function ns.SeedFits(sd)
  if sd.f == "Both" then return true end
  local f = UnitFactionGroup and UnitFactionGroup("player")
  if f ~= "Horde" and f ~= "Alliance" then return true end
  return sd.f == f
end
ns.SEED_LABEL = "from the built-in trainer list"

local function Ensure() if dirty then Rebuild() end end

function ns.OnContactsChanged()
  dirty = true
  if ns.OnChange then ns.OnChange() end
  if FA.RefreshPanel then FA.RefreshPanel() end -- the /fa panel's Trade Contacts counts
end

function ns.Contacts() Ensure(); return npcs end

---------------------------------------------------------------- helpers

local function price(it)
  -- a currency price (Merchant's Favor): that, with any gold on top
  if it.cur then
    if it.p and it.p > 0 then
      local g = GetCoinTextureString and GetCoinTextureString(it.p) or (it.p .. "c")
      return g .. " + " .. it.cur
    end
    return it.cur
  end
  if it.p and it.p > 0 then
    if GetCoinTextureString then return GetCoinTextureString(it.p) end
    local g, s, c = math.floor(it.p / 10000), math.floor(it.p / 100) % 100, it.p % 100
    return (((g > 0 and g .. "g " or "") .. (s > 0 and s .. "s " or "") .. (c > 0 and c .. "c" or "")):gsub(" $", ""))
  end
end
-- a vendor sells some things only in stacks: the price is for the stack, so say so ("60s for 5"),
-- or it reads as 60s each (0.9.64, Kerry Dec 26: Enriched Manna Biscuit, 5 for 60s)
local function money(it)
  local m = price(it)
  if m then return (it.stack and it.stack > 1) and (m .. " for " .. it.stack) or m end
  if it.p == 0 then return "free" end
  return "?"
end
ns.Money = money

local function where(npc) return npc.s or npc.z or "?" end
ns.Where = where

local function playerPos()
  if not (C_Map and C_Map.GetBestMapForUnit) then return end
  local m = C_Map.GetBestMapForUnit("player")
  if not m then return end
  local pos = C_Map.GetPlayerMapPosition(m, "player")
  if not pos then return m end
  local x, y = pos:GetXY()
  return m, x * 100, y * 100
end

-- Map position (0-100) -> continent and world position in yards, so NPCs in different
-- zones can be compared. Nil when the client can't convert (then only same-map distance works).
local function worldPos(m, x, y)
  if not (m and x and y and C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
  local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, m, CreateVector2D(x / 100, y / 100))
  if not ok or not cont or not pos then return end
  local wx, wy = pos.x, pos.y
  if pos.GetXY then wx, wy = pos:GetXY() end
  if wx and wy then return cont, wx, wy end
end

local CAPITALS = {
  Horde = { Orgrimmar = true, Undercity = true, ["Thunder Bluff"] = true },
  Alliance = { ["Stormwind City"] = true, Ironforge = true, Darnassus = true },
}

-- Nearest first: across zones on your continent when the game can convert map positions,
-- otherwise on your current map. Then other continents, by town. NPCs within about the same
-- distance (same 50-yard band) put the ones you've met ahead of seen-only ones.
local function sortHits(hits)
  local m, px, py = playerPos()
  local pc, pwx, pwy = worldPos(m, px, py)
  for _, h in ipairs(hits) do
    local npc = h.npc
    h.dist = 1e9
    if pc and npc.x then
      if npc.wc == nil and npc.m then npc.wc, npc.wx, npc.wy = worldPos(npc.m, npc.x, npc.y); npc.wc = npc.wc or false end
      if npc.wc and npc.wc == pc then
        local dx, dy = npc.wx - pwx, npc.wy - pwy
        h.dist = math.sqrt(dx * dx + dy * dy)
      end
    elseif m and px and npc.m == m and npc.x then
      local dx, dy = npc.x - px, npc.y - py
      h.dist = math.sqrt(dx * dx + dy * dy) * 10 -- map percent, roughly yards-scaled for the band below
    end
    h.band = math.floor(h.dist / 50)
  end
  -- other continents (no distance): your faction's capitals first, where zeppelins and boats land,
  -- then by zone, so "Magic Quarter" and "Undercity" sort together
  local fac = UnitFactionGroup and UnitFactionGroup("player")
  local caps = CAPITALS[fac] or {}
  for _, h in ipairs(hits) do
    local z = h.npc.z or h.npc.s or ""
    h.zone, h.cap = z, caps[z] and 0 or 1
  end
  table.sort(hits, function(a, b)
    if a.band ~= b.band then return a.band < b.band end
    if a.dist >= 1e9 then
      if a.cap ~= b.cap then return a.cap < b.cap end
      if a.zone ~= b.zone then return a.zone < b.zone end
    end
    if (a.seen or false) ~= (b.seen or false) then return not a.seen end
    if (a.npc.age or 0) ~= (b.npc.age or 0) then return (a.npc.age or 0) < (b.npc.age or 0) end
    if a.dist ~= b.dist then return a.dist < b.dist end
    if where(a.npc) ~= where(b.npc) then return where(a.npc) < where(b.npc) end
    local an, bn = a.item and a.item.n or "", b.item and b.item.n or ""
    if an ~= bn then return an < bn end
    return a.npc.n < b.npc.n
  end)
  return hits
end

function ns.SetWaypoint(npc)
  if not (npc.m and npc.x and npc.y) then
    print(PREFIX .. "no coordinates saved for " .. npc.n .. ".")
    return
  end
  local title = npc.n .. " (" .. where(npc) .. ")"
  if TomTom and TomTom.AddWaypoint then
    -- replace the last one we set, then point the arrow at it: TomTom keeps a waypoint you hid the
    -- arrow for, and hands back the old one instead of showing the arrow again
    if ns.lastTomTom and TomTom.RemoveWaypoint then pcall(TomTom.RemoveWaypoint, TomTom, ns.lastTomTom) end
    local ok, uid = pcall(TomTom.AddWaypoint, TomTom, npc.m, npc.x / 100, npc.y / 100,
      { title = title, persistent = false, crazy = true, from = "ForeverArtisan" })
    if ok and uid then
      ns.lastTomTom = uid
      if TomTom.SetCrazyArrow then
        local arrival = TomTom.profile and TomTom.profile.arrow and TomTom.profile.arrow.arrival
        pcall(TomTom.SetCrazyArrow, TomTom, uid, arrival or 15, title)
      end
    end
    -- TomTom only draws the arrow on the same continent: say so instead of showing nothing
    local pm, px, py = playerPos()
    local myCont = worldPos(pm, px, py)
    local theirCont = worldPos(npc.m, npc.x, npc.y)
    if myCont and theirCont and myCont ~= theirCont then
      print(PREFIX .. ("waypoint set: %s. It's in %s, on another continent, so the arrow shows once you get there."):format(title, npc.z or "another zone"))
    else
      print(PREFIX .. "waypoint set: " .. title)
    end
    return
  end
  if C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
    local ok = pcall(C_Map.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(npc.m, npc.x / 100, npc.y / 100))
    if ok then
      if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true) end
      -- the game only draws the pin on that zone's map: say which zone, and show it there if the map is open
      local here = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
      local zone = npc.z or "?"
      if here ~= npc.m then
        print(PREFIX .. ("map pin set: %s. It's in %s, so open the %s map to see it."):format(title, zone, zone))
        if WorldMapFrame and WorldMapFrame.IsShown and WorldMapFrame:IsShown() and WorldMapFrame.SetMapID
          and not (InCombatLockdown and InCombatLockdown()) then
          pcall(WorldMapFrame.SetMapID, WorldMapFrame, npc.m)
        end
      else
        print(PREFIX .. "map pin set: " .. title .. ". Open your map to see it.")
      end
      return
    end
  end
  print(PREFIX .. string.format("%s is at %.1f, %.1f in %s.", title, npc.x, npc.y, npc.z or "?"))
end

-- "Oct 2" (no leading zero), or nil
local function SeenDay(npc)
  if not npc.seen then return nil end
  return date("%b", npc.seen) .. " " .. tonumber(date("%d", npc.seen))
end

-- the short tag for a contact from before a game update, kept short so list rows don't cut it off:
-- "  ·  met Oct 2" on list rows, " (met Oct 2)" on item tooltips. The row's tooltip explains it.
function ns.AgeTag(npc, paren)
  if not npc or (npc.age or 0) == 0 then return "" end
  local d = SeenDay(npc)
  local t = d and ("met " .. d) or "met a while ago"
  return paren and (" (" .. t .. ")") or ("  ·  " .. t)
end

-- one short freshness note, or nil when the contact is current. A game update can move or change an
-- NPC, so a record from before one is shown but marked; seeing or talking to them again clears it.
function ns.AgeNote(npc)
  local d = SeenDay(npc)
  local when = d and ("You last saw them " .. d) or "You haven't seen them in a while"
  if npc.age >= ns.HIDE_AFTER then
    return when .. ", " .. npc.age .. " game updates ago. Still listed here and in Nearest trainer, "
      .. "but what they sell or teach is left out of item tooltips and item search until you see them again."
  elseif npc.age == 1 then
    return when .. ", before the latest game update. They may have moved or changed; see them again to confirm."
  end
end

-- tooltip text for one contact (+ item)
function ns.DetailText(npc, it)
  local lines = {}
  local place = (npc.s and npc.z and npc.s ~= npc.z) and (npc.s .. ", " .. npc.z) or (npc.s or npc.z or "?")
  lines[#lines + 1] = string.format("%s  (%.1f, %.1f)", place, npc.x or 0, npc.y or 0)
  if it then
    lines[#lines + 1] = it.q and it.n or (it.n .. "  " .. money(it))
    if it.sk then lines[#lines + 1] = "Requires " .. it.sk end
    if it.lv then lines[#lines + 1] = "Requires level " .. it.lv end
    if it.lim then lines[#lines + 1] = "|cffff8040Limited stock|r (" .. it.lim .. " when you last looked)" end
  end
  -- a class trainer's spells: the next ones for your level first, with level and cost
  if not it and npc.k == "trainer" and ns.ClassTrainer and ns.ClassTrainer(npc.t) and #npc.items > 0 then
    local me = (UnitLevel and UnitLevel("player")) or 1
    local list = {}
    for _, sp in ipairs(npc.items) do list[#list + 1] = sp end
    table.sort(list, function(a, b)
      local la, lb = a.lv or 1, b.lv or 1
      local na, nb = la >= me, lb >= me -- coming up before already behind you
      if na ~= nb then return na end
      if la ~= lb then return (na and la < lb) or (not na and la > lb) end
      return a.n < b.n
    end)
    lines[#lines + 1] = GOLD .. ("Teaches %d spell%s, the next ones for your level first:"):format(#list, #list == 1 and "" or "s") .. "|r"
    for i = 1, math.min(10, #list) do
      local sp = list[i]
      lines[#lines + 1] = ("  level %d  %s  %s"):format(sp.lv or 1, sp.n, money(sp))
    end
    if #list > 10 then lines[#lines + 1] = GREY .. "  ...and " .. (#list - 10) .. " more. Search a spell name to find it.|r" end
  end
  -- a profession trainer: how many recipes, and the first few by the skill they need
  if not it and npc.k == "trainer" and not (ns.ClassTrainer and ns.ClassTrainer(npc.t)) then
    if #npc.items == 0 and npc.questie then
      -- nothing to say here: the source line below explains it
    elseif #npc.items == 0 then
      lines[#lines + 1] = GREY .. "No recipes saved yet. Open their training window again to read it.|r"
    else
      local list = {}
      for _, sp in ipairs(npc.items) do list[#list + 1] = sp end
      local function need(x) return tonumber(x.sk and x.sk:match("(%d+)%s*$")) or 0 end
      table.sort(list, function(a, b) if need(a) ~= need(b) then return need(a) < need(b) end return a.n < b.n end)
      lines[#lines + 1] = GOLD .. ("Teaches %d recipe%s (skill needed, recipe, cost):"):format(#list, #list == 1 and "" or "s") .. "|r"
      for i = 1, math.min(8, #list) do
        local sp = list[i]
        lines[#lines + 1] = ("  %s%3d|r  %s  %s"):format(GREY, need(sp), sp.n, money(sp))
      end
      if #list > 8 then lines[#lines + 1] = GREY .. "  ...and " .. (#list - 8) .. " more. Search a recipe name to find it.|r" end
    end
  end
  local note = ns.AgeNote(npc)
  if npc.questie and npc.k == "place" then
    lines[#lines + 1] = GREY .. "From Questie's database.|r"
  elseif npc.questie then
    lines[#lines + 1] = GREY .. "From Questie's database. Open their training window once to save what they teach.|r"
  elseif npc.seed then
    lines[#lines + 1] = GREY .. "From the built-in trainer list" .. (npc.seen and (", seen " .. date("%b %Y", npc.seen)) or "")
      .. ". Talk to them once to make it yours.|r"
  elseif note then
    lines[#lines + 1] = "|cffff9020" .. note .. "|r"
  else
    if npc.seen then lines[#lines + 1] = GREY .. "Last seen " .. date("%b %d", npc.seen) .. "|r" end
    if npc.visited and npc.visited ~= npc.seen then lines[#lines + 1] = GREY .. (npc.k == "trainer" and "List checked " or "Stock checked ") .. date("%b %d", npc.visited) .. "|r" end
  end
  lines[#lines + 1] = "|cff80c0ffClick for a waypoint|r"
  return table.concat(lines, "\n")
end

---------------------------------------------------------------- lookups

local function hitsForLink(link, name)
  Ensure()
  -- match by item ID and by name, without duplicates
  local id = link and tonumber(link:match("item:(%d+)"))
  name = name or (link and link:match("%[(.-)%]"))
  local out, seen = {}, {}
  for _, list in ipairs({ id and byId[id] or {}, name and byName[name:lower()] or {} }) do
    for _, h in ipairs(list) do
      if not seen[h] then seen[h] = true; out[#out + 1] = h end
    end
  end
  return out
end

---------------------------------------------------------------- Questie vendors (on demand)
-- Questie knows who sells each item. For profession materials (trade goods, reagents, recipes and
-- Core's vendor-only list), the vendors you haven't met join "who sells this" and "nearest vendor":
-- tagged Questie, no price. A vendor you've met replaces its Questie copy.
local qCache = {}
local MAT_CLASS = { [5] = true, [7] = true, [9] = true }
local function itemIdOf(name)
  local inst = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  local ok, id = pcall(inst or function() end, name)
  return ok and tonumber(id) or nil
end
local function isMaterial(id, name)
  local inst = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  local ok, _, _, _, _, _, class = pcall(inst or function() end, id)
  if ok and MAT_CLASS[class] then return true end
  return (FA.VendorHint and FA.VendorHint(name or id)) and true or false
end
local function questieHits(id, name)
  if not id or not FA.QuestieSellers or Settings().questieOff then return {} end
  if qCache[id] == nil then
    local list = {}
    if isMaterial(id, name) then
      local ok, sellers = pcall(FA.QuestieSellers, id)
      for _, q in ipairs(ok and type(sellers) == "table" and sellers or {}) do
        local it = { n = name or ("item:" .. id), id = id }
        local npc = { id = q.id, n = q.n, t = q.t, k = "vendor", z = q.z, m = q.m, x = q.x, y = q.y, age = 0,
                      key = "questie:" .. q.id, questie = true, items = { it } }
        list[#list + 1] = { npc = npc, item = it, seen = true }
      end
    end
    qCache[id] = list
  end
  Ensure()
  local out = {}
  for _, h in ipairs(qCache[id]) do
    if not metKeys[h.npc.id or false] and not metKeys[h.npc.n] then out[#out + 1] = h end
  end
  return out
end
function ns.QuestieVendorsReset() wipe(qCache) end

-- everyone who sells an item, nearest first: vendors you've met, then Questie's for materials.
-- Within about the same distance, ones you've met come first. Training rows are left out.
local function sellers(id, name)
  id = tonumber(id) or (name and itemIdOf(name)) or nil
  local list = {}
  for _, h in ipairs(hitsForLink(id and ("item:" .. id) or nil, name)) do
    if not h.item.train and (not id or not h.item.id or h.item.id == id) then list[#list + 1] = h end
  end
  for _, h in ipairs(questieHits(id, name)) do list[#list + 1] = h end
  return sortHits(list)
end
ns.Sellers = sellers

-- vendors of profession materials from Questie for your faction that you haven't met (the /fa count)
local function questieVendorCount()
  if Settings().questieOff or not FA.QuestieVendorIds then return 0 end
  local vf = FA.QuestieVendorIds()
  if type(vf) ~= "table" then return 0 end
  Ensure()
  local mine = UnitFactionGroup and UnitFactionGroup("player")
  local n = 0
  for id, f in pairs(vf) do
    if f and (f == "Both" or (mine ~= "Horde" and mine ~= "Alliance") or f == mine) and not metKeys[id] then n = n + 1 end
  end
  return n
end

-- "alchemy" should find an <Alchemist>, "leatherworking" a <Leatherworker>, "herbalism" an <Herbalist>
local function stem(q)
  local s = q:gsub("ing$", ""):gsub("ism$", "is"):gsub("y$", "")
  if #s >= 5 and s ~= q then return s end
end

-- "Apprentice Leatherworking" or "Leatherworking (Apprentice)": a rank, not a recipe
local RANK_WORD = { apprentice = true, journeyman = true, expert = true, artisan = true, master = true }
local function rankWord(name)
  local w = name:match("^(%a+) ") or name:match("%((%a+)%)$")
  if w and RANK_WORD[w:lower()] then return w end
end

-- names, titles and towns lowercased once, not on every keystroke of a search
local lowerOf = {}
local function Lower(text)
  local v = lowerOf[text]
  if not v then v = text:lower(); lowerOf[text] = v end
  return v
end

-- NPCs you've passed (scout mode) but never talked to; has(text) filters, nil = all
local function seenHits(known, has)
  local out = {}
  for id, s in pairs(DB() and DB().scouted or {}) do
    -- relevance by today's rules (the flag saved when scouting can be out of date)
    local relevant = s.relevant
    if ns.IsRelevant then relevant = ns.IsRelevant(s.title) end
    -- the "not visited" list (no search text) only names your own class's trainer
    if relevant and not has and ns.WantedHere and not ns.WantedHere(s.title) then relevant = false end
    if s.name and s.title and relevant and not known[id] and not known[s.name]
      and (not has or has(s.name) or has(s.title)) then
      out[#out + 1] = { seen = true, npc = { n = s.name, t = s.title, z = s.zone, s = s.subzone, m = s.mapID,
        x = s.x, y = s.y, age = 0, seen = s.lastSeen, seenOnly = true, items = {} } }
    end
  end
  return out
end

local function knownSet()
  local known = {}
  for _, npc in ipairs(npcs) do
    if npc.id then known[npc.id] = true end
    known[npc.n] = true
  end
  return known
end

-- town services by what people type: "flight" finds a Wind Rider Master too, "inn" an Innkeeper
-- (Kerry, Nov 22, in Booty Bay: "flight" missed the wind rider master standing there)
local PLACE_WORDS = {
  flight = { "flight", "fly", "flying", "flightmaster", "taxi", "wind rider", "gryphon", "hippogryph", "bat handler" },
  innkeeper = { "innkeeper", "inn", "hearth", "hearthstone" },
  bank = { "bank", "banker" },
  auction = { "auction", "auctioneer", "auction house", "ah" },
  stable = { "stable", "stable master", "stables" },
}
local function PlaceWanted(kind, q)
  for _, w in ipairs(PLACE_WORDS[kind] or {}) do
    if w == q or (#q >= 3 and w:sub(1, #q) == q) or (#w >= 3 and q:find(w, 1, true)) then return true end
  end
  return false
end

-- search item names, vendor names/titles/towns, and required professions ("tailoring").
-- A trainer's recipes that only match by profession collapse into one row ("trains 33").
-- NPCs you've passed but never talked to (scout mode) show too, marked as seen only.
local function search(q)
  Ensure()
  q = (q or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local hits = {}
  if q == "" then return hits end
  local st = stem(q)
  local function has(text)
    if not text then return false end
    text = Lower(text)
    return text:find(q, 1, true) ~= nil or (st ~= nil and text:find(st, 1, true) ~= nil)
  end
  local known = knownSet()
  for _, npc in ipairs(npcs) do
    if npc.age >= ns.HIDE_AFTER then -- hidden: not seen through two updates
    else
    local npcHit
    if has(npc.n) or has(npc.t) or has(npc.s) or has(npc.z) or (npc.place and PlaceWanted(npc.place, q)) then
      npcHit = { npc = npc, seen = (npc.seed or npc.questie) or nil }
      table.insert(hits, npcHit)
    end
    local trains, ranks = 0, {}
    for _, it in ipairs(npc.items) do
      if has(it.n) then
        if it.train and rankWord(it.n) then ranks[#ranks + 1] = it.n
        else table.insert(hits, { npc = npc, item = it, seen = (npc.seed or npc.questie) or nil }) end
      elseif it.sk and has(it.sk) then
        if it.train then trains = trains + 1 else table.insert(hits, { npc = npc, item = it, seen = (npc.seed or npc.questie) or nil }) end
      end
    end
    if trains > 0 or #ranks > 0 then
      if not npcHit then npcHit = { npc = npc, seen = (npc.seed or npc.questie) or nil }; table.insert(hits, npcHit) end
      npcHit.trains = trains > 0 and trains or nil
      npcHit.ranks = #ranks > 0 and ranks or nil
    end
    end
  end
  for _, h in ipairs(seenHits(known, has)) do hits[#hits + 1] = h end
  -- materials: the two nearest vendors from Questie you haven't met, sorted in with your own
  if FA.QuestieMaterialSearch and not Settings().questieOff then
    local ok, mats = pcall(FA.QuestieMaterialSearch, q)
    for _, m in ipairs(ok and mats or {}) do
      local qh = sortHits(questieHits(m.id, m.n))
      for i = 1, math.min(2, #qh) do
        hits[#hits + 1] = { npc = qh[i].npc, item = { n = m.n, id = m.id, q = true, how = "sold", mat = true },
          seen = true, questie = true }
      end
    end
  end
  sortHits(hits)
  -- recipes nobody you've met sells: what Questie's database knows, after your own contacts
  if FA.QuestieRecipeSearch then
    local ok, recipes = pcall(FA.QuestieRecipeSearch, q)
    if ok and recipes then
      local have = {}
      for _, h in ipairs(hits) do if h.item and h.item.n then have[h.item.n] = true end end
      for _, r in ipairs(recipes) do
        if not have[r.n] then
          local function add(src, how)
            local npc = src and { id = src.id, n = src.n, t = src.t, k = how == "drop" and "mob" or "vendor",
              z = src.z, m = src.m, x = src.x, y = src.y, age = 0, key = "questie:" .. src.id, questie = true, items = {} }
            hits[#hits + 1] = { npc = npc, item = { n = r.n, id = r.id, q = true, how = how,
              quest = r.quest, other = r.other, giver = r.questGiver and r.questGiver.n, drops = r.dropCount },
              seen = true, questie = true }
          end
          if #r.sellers > 0 then
            for i = 1, math.min(2, #r.sellers) do add(r.sellers[i], "sold") end
          elseif #r.droppers > 0 then add(r.droppers[1], "drop")
          elseif r.quest and not r.questOther then add(r.questGiver, "quest")
          elseif r.dropCount > 0 then add(nil, "drop")
          elseif r.other then add(nil, "other")
          end
        end
      end
    end
  end
  return hits
end

-- every crafting NPC you've passed but not talked to, nearest first ("Only not visited")
local function unvisited()
  Ensure()
  local out = seenHits(knownSet(), nil)
  for _, npc in ipairs(npcs) do
    if npc.seed and (not ns.WantedHere or ns.WantedHere(npc.t)) then out[#out + 1] = { npc = npc, seen = true } end
  end
  return sortHits(out)
end
ns.Unvisited = unvisited
ns.SortHits = sortHits
ns.RankWord = rankWord

---------------------------------------------------------------- tooltips

-- the /fa Tooltips tab's "Sold by" switch turns this window's checkbox back on too (0.9.51)
if FA.TipOwner then FA.TipOwner("sold", function(on) if DB() then DB().settings.tooltips = on end end) end

local function addToTooltip(tt)
  if not tt or tt.faContactsDone or Settings().tooltips == false or not FA.TipOn("sold") then return end
  local name, link = tt:GetItem()
  local hits = hitsForLink(link, name)
  local list = {}
  for i, h in ipairs(hits or {}) do if not h.item.train then list[#list + 1] = h end end
  -- vendors you haven't met, from Questie (profession materials only)
  local id = link and tonumber(link:match("item:(%d+)"))
  for _, h in ipairs(questieHits(id, name)) do list[#list + 1] = h end
  if #list == 0 then
    -- nobody you've met sells it: for known vendor-only reagents, say what kind of vendor does
    local FA = ForeverArtisan
    local hint = FA and FA.VendorHint and FA.VendorHint(name or link)
    if not hint then return end
    tt.faContactsDone = true
    ForeverArtisan.TipLine(tt, GOLD .. "Sold by|r")
    tt:AddLine(GREY .. "  " .. hint .. " - none in your Trade Contacts yet|r")
    tt:Show()
    return
  end
  tt.faContactsDone = true
  sortHits(list)
  ForeverArtisan.TipLine(tt, GOLD .. "Sold by|r")
  for i = 1, math.min(#list, MAX_TIP_LINES) do
    local h = list[i]
    local old = h.npc.age > 0
    local left = "  " .. (old and GREY or "") .. h.npc.n .. (old and "|r" or "") .. GREY .. " - " .. where(h.npc) .. "|r"
    if h.item.lim then left = left .. " |cffff8040(limited)|r" end
    if old then left = left .. GREY .. ns.AgeTag(h.npc, true) .. "|r" end
    local c = old and 0.6 or 1
    if h.npc.questie then
      tt:AddDoubleLine(left, GREY .. "Questie|r", c, c, c, c, c, c)
    else
      tt:AddDoubleLine(left, money(h.item), c, c, c, c, c, c)
    end
  end
  if #list > MAX_TIP_LINES then
    tt:AddLine(GREY .. "  +" .. (#list - MAX_TIP_LINES) .. " more: /fa " .. (name or "") .. "|r")
  end
  tt:Show()
end

local function clearFlag(tt) tt.faContactsDone = nil end

local function HookTooltips()
  if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt)
      if tt == GameTooltip or tt == ItemRefTooltip then pcall(addToTooltip, tt) end
    end)
  else
    for _, tt in ipairs({ GameTooltip, ItemRefTooltip }) do
      tt:HookScript("OnTooltipSetItem", function(self) pcall(addToTooltip, self) end)
    end
  end
  GameTooltip:HookScript("OnTooltipCleared", clearFlag)
  ItemRefTooltip:HookScript("OnTooltipCleared", clearFlag)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() HookTooltips() end)

---------------------------------------------------------------- search entry points

ns.Search = search
ns.HitsForLink = hitsForLink

-- other modules (Cooking, First Aid, the /fa hub) use this; it only exists while Trade Contacts is on
FA.Vendors = {
  search = search,
  hitsForLink = hitsForLink,
  -- the same hits, nearest first (Core: the trainer a plan sends you to)
  sortHits = function(hits) return sortHits(hits) end,
  -- everyone who sells an item, nearest first (vendors you've met, then Questie's for materials)
  sellers = function(id, name) return sellers(id, name) end,
  -- vendors of profession materials from Questie you haven't met (0 without Questie)
  questieVendors = function() return questieVendorCount() end,
  open = function(q) if ns.OpenSearch then ns.OpenSearch(q) end end,
  -- search rows for the /fa panel: { icon, id, left, right, tip/tipFn, tipTitle, npc } like the Search tab
  rows = function(q) return ns.SearchRows and ns.SearchRows(q) or {} end,
  openTab = function(name) if ns.OpenTab then ns.OpenTab(name) end end, -- "search" | "contacts" | "stock"
  openNearest = function() if ns.OpenNearest then ns.OpenNearest() end end,
  -- vendors met, trainers met, trainers from the beta, trainers from Questie
  counts = function() if ns.ContactCounts then return ns.ContactCounts() end return 0, 0, 0, 0 end,
  waypoint = function(npc) if npc then ns.SetWaypoint(npc) end end,
  scoutOn = function() return ns.ScoutOn and ns.ScoutOn() end,
  -- closest trainer you've met or passed for a profession ("Enchanting"), or nil. Callers want someone
  -- who teaches the profession's ranks, so specialists (Armorsmith, Tribal Leatherworker) are skipped
  -- (0.9.62); the Search tab's nearest-trainer list still shows them.
  nearestTrainer = function(trade)
    for _, h in ipairs(ns.NearestTrainerHits and ns.NearestTrainerHits(trade) or {}) do
      if h.npc and not (FA.SpecialistTrainer and FA.SpecialistTrainer(h.npc)) then return h.npc end
    end
    return nil
  end,
  -- every trainer you've met or passed for a profession, nearest first (Core: skip ones that can't teach a rank)
  trainers = function(trade) return ns.NearestTrainerHits and ns.NearestTrainerHits(trade) or {} end,
}

SLASH_FASEARCH1 = "/fasearch"
SlashCmdList.FASEARCH = function(msg)
  if ns.OpenSearch then ns.OpenSearch(strtrim(msg or "")) end
end

-- hidden values: skip events that carry them, and drop their errors quietly (Core UI.lua)
ForeverArtisan.GuardEvents(ev)
