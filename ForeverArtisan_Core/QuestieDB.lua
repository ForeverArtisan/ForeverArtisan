-- Reading QuestieDB (the database Questie installs), when the player has it.
-- QuestieDB publishes a read API for other addons (LibQuestieDB, with a version contract). We only
-- read through it: nothing is copied into the addon or shipped. Everything here quietly does nothing
-- without Questie, with a QuestieDB we can't read, or when it's turned off (/fa contacts questie off).
--   FA.QDB.Lib()                    the library, or nil
--   FA.QDB.UiMap(areaId)            QuestieDB's zones -> the game's map IDs
--   FA.QDB.Npc(id)                  { n, t, f = "Horde"/"Alliance"/"Both", m, x, y, z } or nil
--   FA.QuestieRecipeSources(name, prefixes)  recipe book lines: who sells or drops it, quest rewards
--   FA.QuestieMaterial(id)          one shopping-list line for a material, or nil
--   FA.QuestieRecipeSearch(q)       recipe items by name, with sellers, drops and quests (Trade Contacts search)
--   FA.QuestieSellers(id)           vendors for your faction who sell an item, with a place on the map
--   FA.QuestieMaterialSearch(q)     materials sold by a vendor, by name (Trade Contacts search)
--   FA.QuestieVendorIds()           every vendor of materials: [npcId] = "Horde"/"Alliance"/"Both" (the /fa count)
local ADDON = ...
if type(ADDON) ~= "string" or ADDON == "" then ADDON = "ForeverArtisan_Core" end
local FA = ForeverArtisan
local QDB = {}
FA.QDB = QDB

local CONTRACT = 3
local BATCH = 500
local PREFIXES = { "Pattern: ", "Recipe: ", "Plans: ", "Schematic: ", "Formula: ", "Manual: ", "Blueprint: " }

-- Two ways to reach QuestieDB, both supported (0.9.63). QuestieDB 1.1.16 (Dec 2026) added
-- GetLibQuestieDB(contract, addonName), which knows us by name; the LibQuestieDB global is the older
-- way and "is going away" (QuestieDB's own config): when it does, players would be told to update
-- every addon still reading it. So: the new way first, the global only for a QuestieDB without it.
local viaGet, viaGetFn -- what GetLibQuestieDB gave us, and which GetLibQuestieDB (it's asked once)
local npcCache = {}
-- Questie changes QuestieDB's rows while you play (0.9.63): the Darkmoon Faire's NPCs move between
-- Mulgore and Elwynn, translations, and more. QuestieDB 1.1.16 says when; NPCs we looked up before
-- that are read again the next time they're needed. Only clears: QuestieDB asks for no reads here.
local function OnQuestieChanged(changed)
  if type(changed) == "table" and changed.Npc then
    for k in pairs(npcCache) do npcCache[k] = nil end
  end
end
function QDB.Lib()
  local get = rawget(_G, "GetLibQuestieDB")
  if type(get) == "function" then
    if viaGetFn ~= get then
      local ok, L = pcall(get, CONTRACT, ADDON)
      viaGet = ok and type(L) == "table" and L or nil
      viaGetFn = get -- asked once, also when refused: QuestieDB tells the player itself, once is enough
      -- an older QuestieDB without it: lookups stay as they are for the session, as before
      if viaGet and type(viaGet.RegisterCorrectionsChangedCallback) == "function" then
        pcall(viaGet.RegisterCorrectionsChangedCallback, ADDON, OnQuestieChanged)
      end
    end
    return viaGet
  end
  local L = rawget(_G, "LibQuestieDB")
  if type(L) ~= "table" or type(L.RequireContract) ~= "function" then return nil end
  local ok, good = pcall(L.RequireContract, CONTRACT)
  if not ok or not good then return nil end
  return L
end

-- QuestieDB is installed, the new way or the old, whether or not we can read it (missing vs incompatible)
function QDB.Present()
  return type(rawget(_G, "GetLibQuestieDB")) == "function" or type(rawget(_G, "LibQuestieDB")) == "table"
end

-- the same switch as Trade Contacts' trainers: one "Questie on/off" for the whole suite
function QDB.Off()
  local db = rawget(_G, "ForeverArtisanContactsDB")
  return db and db.settings and db.settings.questieOff
end

function QDB.Version()
  local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  local ok, v = pcall(get or function() end, "QuestieDB", "Version")
  return ok and v or "?"
end

local areaMap
function QDB.UiMap(areaId)
  if not areaMap then
    areaMap = {}
    local L = QDB.Lib()
    local ok, zdb = pcall(function() return L and L.Support and L.Support.Get and L.Support.Get("ZoneDB") end)
    local priv = ok and type(zdb) == "table" and zdb.private
    for _, key in ipairs({ "areaIdToUiMapId", "areaIdToUiMapIdOverride" }) do
      local src = type(priv) == "table" and priv[key]
      local t = src
      if type(src) == "string" and loadstring then
        local f = loadstring(src)
        local okRun, r = pcall(f or function() end)
        t = okRun and r or nil
      end
      if type(t) == "table" then for a, m in pairs(t) do areaMap[a] = m end end
    end
  end
  return areaMap[areaId]
end

-- false when QuestieDB loads but its zone table can't be read (trainers would have no place)
function QDB.ZoneMapOK()
  QDB.UiMap(0)
  return next(areaMap or {}) ~= nil
end

-- Dungeons (0.9.63): [area] = { name, entrance area, x, y }, from QuestieDB's ZoneDB, which keeps each
-- dungeon's name, its other area ids and its entrances in Forever coordinates. Mobs inside a dungeon
-- have no outdoor spawn (-1, -1), so this gives them a place: the dungeon, and a waypoint to its door.
local dungeonMap
local function Dungeons()
  if dungeonMap then return dungeonMap end
  dungeonMap = {}
  local L = QDB.Lib()
  local ok, zdb = pcall(function() return L and L.Support and L.Support.Get and L.Support.Get("ZoneDB") end)
  local t = ok and type(zdb) == "table" and type(zdb.private) == "table" and zdb.private.dungeons
  for area, d in pairs(type(t) == "table" and t or {}) do
    local door = type(d) == "table" and type(d[4]) == "table" and d[4][1]
    if type(d[1]) == "string" and type(door) == "table" and tonumber(door[1]) and tonumber(door[2]) and tonumber(door[3]) then
      local e = { d[1], door[1], door[2], door[3] }
      dungeonMap[area] = e
      for _, alt in ipairs(type(d[2]) == "table" and d[2] or {}) do dungeonMap[alt] = dungeonMap[alt] or e end
    end
  end
  return dungeonMap
end

local mapNames = {}
local function MapName(m)
  if mapNames[m] == nil then
    local ok, info = pcall(C_Map.GetMapInfo, m)
    mapNames[m] = ok and info and info.name or false
  end
  return mapNames[m] or nil
end

local function Faction(fr)
  return (fr == "AH" and "Both") or (fr == "A" and "Alliance") or (fr == "H" and "Horde") or nil
end

-- one NPC: name, title, faction, first spawn on a map the game knows
function QDB.Npc(id)
  if npcCache[id] ~= nil then return npcCache[id] or nil end
  local L = QDB.Lib()
  if not (L and L.Npc) then return nil end
  local _, n = pcall(L.Npc.name, id)
  local _, t = pcall(L.Npc.subName, id)
  local _, fr = pcall(L.Npc.friendlyToFaction, id)
  local _, spawns = pcall(L.Npc.spawns, id)
  local out = false
  if type(n) == "string" then
    out = { id = id, n = n, t = type(t) == "string" and t or nil, f = Faction(fr) }
    -- mob levels, when this QuestieDB has them (used to pick the droppers nearest your level)
    if type(L.Npc.minLevel) == "function" then
      local _, lo = pcall(L.Npc.minLevel, id)
      local _, hi = type(L.Npc.maxLevel) == "function" and pcall(L.Npc.maxLevel, id)
      out.lo, out.hi = tonumber(lo), tonumber(hi) or tonumber(lo)
    end
    for area, pts in pairs(type(spawns) == "table" and spawns or {}) do
      local m = QDB.UiMap(area)
      local p = type(pts) == "table" and pts[1]
      if m and m > 0 and type(p) == "table" and tonumber(p[1]) and p[1] >= 0 then
        out.m, out.x, out.y, out.z = m, p[1], p[2], MapName(m)
        break
      end
    end
    -- only inside a dungeon: its name, and the way to its entrance
    if not out.m then
      local areas = {}
      for area in pairs(type(spawns) == "table" and spawns or {}) do areas[#areas + 1] = area end
      local _, zone = pcall(L.Npc.zoneID, id)
      areas[#areas + 1] = tonumber(zone)
      for _, area in ipairs(areas) do
        local d = Dungeons()[area]
        local m = d and QDB.UiMap(d[2])
        if m and m > 0 then
          out.m, out.x, out.y, out.z, out.dungeon = m, d[3], d[4], d[1], true
          break
        end
      end
    end
  end
  npcCache[id] = out
  return out or nil
end

-- friendly NPCs for your faction (neutral both); hostile-to-both mobs count for drops
local function MyFaction()
  local f = UnitFactionGroup and UnitFactionGroup("player")
  return (f == "Horde" or f == "Alliance") and f or nil
end
local function Friendly(npc)
  local mine = MyFaction()
  return npc.f == "Both" or not mine or npc.f == mine
end

-- vendors first in your zone, then the rest
local function SortHere(list)
  local here = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  table.sort(list, function(a, b)
    local ah, bh = a.m == here, b.m == here
    if ah ~= bh then return ah end
    return a.n < b.n
  end)
  return list
end

local function Where(npc) return npc.z or "?" end

---------------------------------------------------------------- recipe items: name -> id, once per QuestieDB version

local recipeIndex -- [name] = itemId
local matIndex    -- [name] = itemId: trade goods and reagents some vendor sells
local vendorFaction -- [npcId] = faction or false: everyone who sells one of those
local building = false

local function Settings()
  ForeverArtisanSettings = ForeverArtisanSettings or {}
  return ForeverArtisanSettings
end

local function HasPrefix(name)
  for _, p in ipairs(PREFIXES) do if name:sub(1, #p) == p then return true end end
  return name:find("^Expert ") or name:find("^Artisan ") -- rank books (Expert Fishing, Expert Cookbook)
end

-- "ready", "building" or "none": the /fa search says when Questie's part is still loading (0.9.63)
function QDB.IndexState()
  return (recipeIndex and "ready") or (building and "building") or "none"
end

-- a search after this finishes shows Questie's part: redraw it once the current one is drawn
local function SearchCatchUp()
  if not FA.RefreshSearch then return end
  if C_Timer and C_Timer.After then C_Timer.After(0, function() pcall(FA.RefreshSearch) end)
  else pcall(FA.RefreshSearch) end
end

function QDB.BuildRecipeIndex()
  if building or recipeIndex or QDB.Off() then return end
  local L = QDB.Lib()
  if not (L and L.Item) then return end
  local cache = Settings().questieRecipes
  if cache and cache.version == QDB.Version() and cache.contract == L.contractVersion and type(cache.index) == "table"
     and type(cache.mats) == "table" and type(cache.vendors) == "table" then
    recipeIndex, matIndex, vendorFaction = cache.index, cache.mats, cache.vendors
    if FA.RefreshPanel then pcall(FA.RefreshPanel) end -- the /fa vendor count
    return
  end
  local okIds, ids = pcall(L.Item.GetAllIds)
  if not okIds or type(ids) ~= "table" then return end
  building = true
  local index, mats, vfac, i = {}, {}, {}, 1
  local function step()
    local stop = math.min(#ids, i + BATCH - 1)
    for k = i, stop do
      local id = ids[k]
      local okC, class = pcall(L.Item.class, id)
      if okC and (class == 9 or class == nil) then
        local okN, name = pcall(L.Item.name, id)
        if okN and type(name) == "string" and (class == 9 or HasPrefix(name)) then index[name] = id end
      end
      -- materials (reagents, trade goods) that a vendor sells: for search and the vendor count
      if okC and (class == 5 or class == 7) then
        local okV, vs = pcall(L.Item.vendors, id)
        if okV and type(vs) == "table" and #vs > 0 then
          local okN, name = pcall(L.Item.name, id)
          if okN and type(name) == "string" then
            mats[name] = id
            for _, nid in ipairs(vs) do
              if vfac[nid] == nil then
                local _, fr = pcall(L.Npc.friendlyToFaction, nid)
                vfac[nid] = Faction(fr) or false
              end
            end
          end
        end
      end
    end
    i = stop + 1
    if i <= #ids and C_Timer then C_Timer.After(0, step)
    elseif i <= #ids then step()
    else
      recipeIndex, matIndex, vendorFaction, building = index, mats, vfac, false
      Settings().questieRecipes = { version = QDB.Version(), contract = L.contractVersion, index = index,
        mats = mats, vendors = vfac }
      if FA.RefreshPanel then pcall(FA.RefreshPanel) end -- the /fa vendor count
      SearchCatchUp()
      if type(L.InvalidateCache) == "function" then pcall(L.InvalidateCache, "Item"); pcall(L.InvalidateCache, "Npc") end
    end
  end
  step()
end

function QDB.Reset()
  recipeIndex, matIndex, vendorFaction, building, areaMap = nil, nil, nil, false, nil
  viaGet, viaGetFn, dungeonMap = nil, nil, nil
  for k in pairs(npcCache) do npcCache[k] = nil end
  for k in pairs(mapNames) do mapNames[k] = nil end
  if ForeverArtisanSettings then ForeverArtisanSettings.questieRecipes = nil end
end

---------------------------------------------------------------- what we tell the player

local function ListNames(npcs, max)
  local parts = {}
  for i = 1, math.min(max, #npcs) do parts[#parts + 1] = npcs[i].n .. ", " .. Where(npcs[i]) end
  local more = (npcs.more or 0) + math.max(0, #npcs - max)
  return table.concat(parts, "; ") .. (more > 0 and ("  +" .. more .. " more") or "")
end

-- An item many mobs drop (wolf meat, cloth): the few worth hunting for you. Mobs in your zone first,
-- then the ones closest to your level (a mob far above you is last). Looks at most LONG_LOOK of them.
local LONG_LOOK, LONG_SHOW = 200, 3
local function NearestDroppers(drops)
  local here = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  local lvl = UnitLevel and UnitLevel("player") or 1
  local list = {}
  for i = 1, math.min(LONG_LOOK, #drops) do
    local npc = QDB.Npc(drops[i])
    if npc and npc.m then list[#list + 1] = npc end
  end
  local function gap(n)
    if not n.lo then return 30 end
    if lvl < n.lo then return (n.lo - lvl) * 2 end  -- above you: worse than the same gap below
    if lvl > (n.hi or n.lo) then return lvl - (n.hi or n.lo) end
    return 0
  end
  table.sort(list, function(a, b)
    local ah, bh = a.m == here, b.m == here
    if ah ~= bh then return ah end
    local ga, gb = gap(a), gap(b)
    if ga ~= gb then return ga < gb end
    return a.n < b.n
  end)
  local out = {}
  for i = 1, math.min(LONG_SHOW, #list) do out[i] = list[i] end
  out.more = #drops - #out
  return out
end

-- sellers (your faction) and droppers of one item, already looked up
local function Sources(L, itemId)
  local sellers, droppers, foe = {}, {}, nil
  local _, vendors = pcall(L.Item.vendors, itemId)
  for _, nid in ipairs(type(vendors) == "table" and vendors or {}) do
    local npc = QDB.Npc(nid)
    if npc and Friendly(npc) then sellers[#sellers + 1] = npc
    elseif npc then foe = foe or npc.f end
  end
  local _, drops = pcall(L.Item.npcDrops, itemId)
  local dropCount = type(drops) == "table" and #drops or 0
  if dropCount > 0 and dropCount <= 15 then
    for _, nid in ipairs(drops) do
      local npc = QDB.Npc(nid)
      if npc then droppers[#droppers + 1] = npc end
    end
    SortHere(droppers)
  elseif dropCount > 15 then
    -- 0.9.49: was hidden; now the few nearest you, "+N more"
    droppers = NearestDroppers(drops)
  end
  return SortHere(sellers), droppers, dropCount, foe
end

-- a quest that rewards an item: its name, who starts it (an NPC you can walk to) and which side can take it
local function band(a, b)
  if bit and bit.band then return bit.band(a, b) end
  local r, k = 0, 1
  while a > 0 and b > 0 do
    if a % 2 == 1 and b % 2 == 1 then r = r + k end
    a, b, k = math.floor(a / 2), math.floor(b / 2), k * 2
  end
  return r
end
local function QuestInfo(L, itemId)
  local _, quests = pcall(L.Item.questRewards, itemId)
  local qid = type(quests) == "table" and quests[1]
  if not (qid and L.Quest) then return nil end
  local _, name = pcall(L.Quest.name, qid)
  if type(name) ~= "string" then return nil end
  local info = { name = name }
  local _, races = pcall(L.Quest.requiredRaces, qid)
  local masks = L.Enum and L.Enum.factionRaceMasks
  if type(races) == "number" and races > 0 and type(masks) == "table" and masks.Horde and masks.Alliance then
    local h, a = band(races, masks.Horde) > 0, band(races, masks.Alliance) > 0
    info.side = (h and not a) and "Horde" or (a and not h) and "Alliance" or nil
  end
  local _, starts = pcall(L.Quest.startedBy, qid)
  local npcs = type(starts) == "table" and starts[1]
  for _, nid in ipairs(type(npcs) == "table" and npcs or {}) do
    local npc = QDB.Npc(nid)
    if npc then
      info.side = info.side or (npc.f ~= "Both" and npc.f) or nil
      if Friendly(npc) and npc.m then info.giver = npc; break end
    end
  end
  local mine = MyFaction()
  if info.side and mine and info.side ~= mine then info.giver = nil; info.other = info.side end
  return info
end

-- Recipe book lines for a recipe nobody in your Trade Contacts teaches or sells:
-- { "Sold by: Darnall, Moonglade (from Questie)", ... }, or nil
function FA.QuestieRecipeSources(recipeName, prefixes)
  if QDB.Off() or not recipeIndex or not recipeName then return nil end
  local L = QDB.Lib()
  if not (L and L.Item) then return nil end
  local itemId
  for _, p in ipairs(prefixes or PREFIXES) do
    itemId = recipeIndex[p .. recipeName]
    if itemId then break end
  end
  itemId = itemId or recipeIndex[recipeName]
  if not itemId then return nil end
  local lines = {}
  local sellers, droppers, dropCount = Sources(L, itemId)
  if #sellers > 0 then lines[#lines + 1] = "Sold by: " .. ListNames(sellers, 2) .. " (from Questie)" end
  if #droppers > 0 then lines[#lines + 1] = "Drops from: " .. ListNames(droppers, 2) .. " (from Questie)"
  elseif dropCount > 15 then lines[#lines + 1] = ("Drops from %d kinds of mobs (from Questie)"):format(dropCount) end
  local _, quests = pcall(L.Item.questRewards, itemId)
  if type(quests) == "table" and quests[1] and L.Quest then
    local _, qn = pcall(L.Quest.name, quests[1])
    if type(qn) == "string" then lines[#lines + 1] = "Quest reward: " .. qn .. " (from Questie)" end
  end
  if #lines == 0 then return nil end
  return lines, sellers[1] or droppers[1]
end

-- Trade Contacts search: recipe items whose name has the text, with who sells them for your faction,
-- who drops them, or the quest that gives them. Names only ("boar" finds "Recipe: ... Boar ...").
-- { { n = item name, id, sellers = {npc}, droppers = {npc}, dropCount, quest = name or nil }, ... } or nil
local MAX_RECIPES = 8
function FA.QuestieRecipeSearch(q)
  if QDB.Off() or not recipeIndex or type(q) ~= "string" then return nil end
  q = q:lower():gsub("^%s+", ""):gsub("%s+$", "")
  if #q < 3 then return nil end
  local L = QDB.Lib()
  if not (L and L.Item) then return nil end
  local names = {}
  for name in pairs(recipeIndex) do
    if name:lower():find(q, 1, true) then names[#names + 1] = name end
  end
  if #names == 0 then return nil end
  table.sort(names)
  local out = {}
  for i = 1, math.min(MAX_RECIPES, #names) do
    local id = recipeIndex[names[i]]
    local sellers, droppers, dropCount, foe = Sources(L, id)
    local r = { n = names[i], id = id, sellers = sellers, droppers = droppers, dropCount = dropCount }
    local qi = QuestInfo(L, id)
    if qi then r.quest, r.questGiver, r.questOther = qi.name, qi.giver, qi.other end
    -- only the other side can get it: sold by their vendors or from their quest, and it doesn't drop
    if #sellers == 0 and dropCount == 0 and (foe or qi) and (not qi or qi.other) then r.other = qi and qi.other or foe end
    out[#out + 1] = r
  end
  return out, #names
end

-- Vendors for your faction (neutral towns count) who sell one item, each with a place on the map.
-- Unsorted; Trade Contacts sorts them by distance. {} without Questie or when it's turned off.
function FA.QuestieSellers(itemId)
  if QDB.Off() or not itemId then return {} end
  local L = QDB.Lib()
  if not (L and L.Item) then return {} end
  local out = {}
  local _, vendors = pcall(L.Item.vendors, itemId)
  for _, nid in ipairs(type(vendors) == "table" and vendors or {}) do
    local npc = QDB.Npc(nid)
    if npc and npc.m and Friendly(npc) then out[#out + 1] = npc end
  end
  return out
end

-- Trade Contacts search: materials some vendor sells whose name has the text.
-- { { n = item name, id }, ... } (at most 6, by name) or nil
local MAX_MATS = 6
function FA.QuestieMaterialSearch(q)
  if QDB.Off() or not matIndex or type(q) ~= "string" then return nil end
  q = q:lower():gsub("^%s+", ""):gsub("%s+$", "")
  if #q < 3 then return nil end
  local names = {}
  for name in pairs(matIndex) do
    if name:lower():find(q, 1, true) then names[#names + 1] = name end
  end
  if #names == 0 then return nil end
  table.sort(names)
  local out = {}
  for i = 1, math.min(MAX_MATS, #names) do out[#out + 1] = { n = names[i], id = matIndex[names[i]] } end
  return out
end

-- an item's name from QuestieDB, for an item the game hasn't loaded yet (0.9.50), or nil
function FA.QuestieItemName(id)
  if QDB.Off() or not id then return nil end
  local L = QDB.Lib()
  if not (L and L.Item and L.Item.name) then return nil end
  local ok, n = pcall(L.Item.name, id)
  return ok and type(n) == "string" and n ~= "" and n or nil
end

-- every vendor who sells a material: [npcId] = "Horde" / "Alliance" / "Both" / false (unknown), or nil
function FA.QuestieVendorIds()
  if QDB.Off() then return nil end
  return vendorFaction
end

-- One shopping-list line for a material, or nil: a vendor for your faction first, then who drops it.
-- An item many mobs drop shows the few nearest you (0.9.49); cloth keeps the built-in "humanoids" answer.
function FA.QuestieMaterial(itemId)
  if QDB.Off() or not itemId then return nil end
  local L = QDB.Lib()
  if not (L and L.Item) then return nil end
  local sellers, droppers = Sources(L, itemId)
  if #sellers > 0 then return "Vendor: " .. ListNames(sellers, 1) .. " (from Questie)" end
  local _, iname = pcall(L.Item.name, itemId)
  if #droppers > 0 and not (droppers.more and FA.IsCloth and FA.IsCloth(itemId, iname)) then
    return "Drops from: " .. ListNames(droppers, 2) .. " (from Questie)"
  end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
  -- after Trade Contacts reads its trainers (6 s), so the two reads never overlap
  if C_Timer then C_Timer.After(12, function() pcall(QDB.BuildRecipeIndex) end)
  else pcall(QDB.BuildRecipeIndex) end
end)
if FA.GuardEvents then FA.GuardEvents(ev) end
