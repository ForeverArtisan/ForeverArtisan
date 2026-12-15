-- Copyright (c) 2026 ForeverArtisan. All rights reserved.
-- ForeverArtisan: Core: what materials cost, for the crafting plans' shopping lists.
-- Works with no other addon. Prices come from, in order:
--   1. Auctionator's last scan, when Auctionator is installed (read through its public API)
--   2. ForeverArtisan's own price memory: the cheapest buyout per item on Auction House pages
--      you looked at yourself (we only read what's on your screen; we never search or buy)
--   3. A vendor in your Trade Contacts, when that's cheaper than the Auction House
-- FA.SearchAH(name) only types a name into the Auction House search box. You press Search.
local FA = ForeverArtisan

local KEEP_DAYS = 30   -- older prices are forgotten
local FRESH = 30 * 60  -- a page seen within half an hour of the last one keeps the lower price
local MAX_ITEMS = 3000

local function Secret(v) return FA.IsSecret(v) end
local function GRAY_LINE(t) return (FA.GRAY or "|cff9d9d9d") .. t .. "|r" end

-- The goblin Auction Houses (Booty Bay, Gadgetzan, Everlook) have their own listings and take 15%.
local NEUTRAL = { ["Booty Bay"] = true, ["Gadgetzan"] = true, ["Everlook"] = true }
function FA.AtNeutralAH()
  local z = GetMinimapZoneText and GetMinimapZoneText()
  if type(z) ~= "string" or Secret(z) then return false end
  return NEUTRAL[z] or false
end
FA.NEUTRAL_CUT = 0.15

-- One price memory per realm and Auction House: your faction's, or the goblin houses' ("Neutral").
-- The realm name can come back empty (Forever, some moments after login), which used to file prices
-- under "-Horde" next to "<realm>-Horde": two half memories, each read only some of the time (0.9.61).
-- An empty name now means the last one seen; once it's known, the "-..." memories are merged into it.
local function RealmName()
  ForeverArtisanSettings = ForeverArtisanSettings or {}
  local s = ForeverArtisanSettings
  local r = GetRealmName and GetRealmName()
  if type(r) == "string" and not Secret(r) and r ~= "" then
    local first = s.lastRealm ~= r
    s.lastRealm = r
    if first and FA.MergePriceOrphans then pcall(FA.MergePriceOrphans) end
    return r
  end
  -- never seen it yet: the old "-Horde" memory, merged once the name shows up
  return s.lastRealm or ""
end
FA.RealmName = RealmName
-- prices: the newer entry wins; history: days the full memory lacks are added
local function MergeOrphans(tbl, kind)
  local realm = ForeverArtisanSettings and ForeverArtisanSettings.lastRealm
  if type(tbl) ~= "table" or not realm then return end
  for key, old in pairs(tbl) do
    if type(key) == "string" and key:sub(1, 1) == "-" and type(old) == "table" then
      local full = realm .. key
      tbl[full] = tbl[full] or {}
      local new = tbl[full]
      for id, e in pairs(old) do
        if type(e) == "table" then
          if kind == "prices" then
            local cur = new[id]
            if not cur or (e.t or 0) > (cur.t or 0) then new[id] = e end
          else
            new[id] = new[id] or {}
            for d, v in pairs(e) do if new[id][d] == nil then new[id][d] = v end end
          end
        end
      end
      tbl[key] = nil
    end
  end
end
FA.MergePriceOrphans = function()
  local s = ForeverArtisanSettings
  if not (s and s.lastRealm) then return end
  MergeOrphans(s.prices, "prices")
  MergeOrphans(s.market, "market")
end

local function HouseKey(neutral)
  local realm = RealmName()
  local faction = (UnitFactionGroup and UnitFactionGroup("player")) or ""
  if Secret(faction) then faction = "" end
  return realm .. "-" .. (neutral and "Neutral" or faction)
end
local function Store(neutral)
  ForeverArtisanSettings = ForeverArtisanSettings or {}
  local s = ForeverArtisanSettings
  s.prices = s.prices or {}
  local key = HouseKey(neutral)
  s.prices[key] = s.prices[key] or {}
  return s.prices[key]
end

---------------------------------------------------------------- remembering prices
-- one cheapest buyout per item per unit, in copper
function FA.NotePrice(id, unit)
  if not (id and unit) or Secret(id) or Secret(unit) then return end
  id, unit = tonumber(id), tonumber(unit)
  if not id or not unit or unit <= 0 then return end
  local p, now = Store(FA.AtNeutralAH()), time()
  local e = p[id]
  if e and now - (e.t or 0) < FRESH then
    if unit < e.p then e.p = unit end
    e.t = now
  else
    p[id] = { p = math.floor(unit + 0.5), t = now }
  end
end

---------------------------------------------------------------- price history (for Best crafts)
-- Per item and day: the lowest unit price and how many were listed, for the items your recipes
-- use or make. 14 days, so saved data stays small. Fed by the same pages as the price memory.
local HISTORY_DAYS = 14
local watched = {}
function FA.WatchItems(ids)
  for _, id in ipairs(ids or {}) do id = tonumber(id); if id then watched[id] = true end end
end
local function Day() return math.floor(time() / 86400) end
FA.Day = Day
local function History(neutral)
  ForeverArtisanSettings = ForeverArtisanSettings or {}
  local s = ForeverArtisanSettings
  s.market = s.market or {}
  local key = HouseKey(neutral)
  s.market[key] = s.market[key] or {}
  return s.market[key]
end
function FA.NoteMarket(id, unit, qty)
  id, unit, qty = tonumber(id), tonumber(unit), tonumber(qty)
  if not id or not watched[id] or not unit or unit <= 0 then return end
  local h = History(FA.AtNeutralAH())
  h[id] = h[id] or {}
  local d = Day()
  local e = h[id][d]
  if not e then h[id][d] = { p = math.floor(unit + 0.5), q = qty }
  else
    if unit < e.p then e.p = math.floor(unit + 0.5) end
    if qty and (not e.q or qty > e.q) then e.q = qty end
  end
end
local function PruneHistory()
  local s = ForeverArtisanSettings
  if not (s and s.market) then return end
  local cut = Day() - HISTORY_DAYS
  for _, house in pairs(s.market) do
    for id, days in pairs(house) do
      for d in pairs(days) do if d < cut then days[d] = nil end end
      if next(days) == nil then house[id] = nil end
    end
  end
end

-- An item's last 14 days at your Auction House, for the Market tab's chart:
-- { days = { { day, p, q }, ... } oldest first, now = latest price, base = the week before's average,
--   change = (now - base) / base, dir = "up" | "down" | "flat" | nil (nil: not enough days yet) }
-- Each day is that day's lowest price seen (your visits, searches and full scans).
FA.TREND_FLAT = 0.05 -- under 5% either way counts as flat
function FA.PriceTrend(id, neutral)
  id = tonumber(id)
  local h = id and History(neutral)[id]
  local out = { days = {} }
  for d, e in pairs(h or {}) do out.days[#out.days + 1] = { day = d, p = e.p, q = e.q } end
  table.sort(out.days, function(a, b) return a.day < b.day end)
  local n = #out.days
  if n == 0 then return out end
  local last = out.days[n]
  out.now, out.listed, out.last = last.p, last.q, last.day
  -- the baseline: the earlier days within a week of the latest one
  local sum, cnt = 0, 0
  for i = 1, n - 1 do
    local e = out.days[i]
    if last.day - e.day <= 7 then sum, cnt = sum + e.p, cnt + 1 end
  end
  -- the move since the day before (the last segment of the chart), so the words can say when it
  -- turned: "down 16% this week, up 29% since yesterday"
  local prev = out.days[n - 1]
  if prev and prev.p > 0 then
    out.prevDay, out.step = prev.day, (last.p - prev.p) / prev.p
  end
  if cnt > 0 and sum > 0 then
    out.base = sum / cnt
    out.change = (last.p - out.base) / out.base
    out.dir = (out.change > FA.TREND_FLAT and "up") or (out.change < -FA.TREND_FLAT and "down") or "flat"
  end
  return out
end

-- How much to trust an item's price: { level = "good" | "ok" | "shaky", age, listed, low, high }.
-- good: seen today or yesterday, 10+ listed, and the week's low and high within 3x of each other.
function FA.PriceConfidence(id, neutral)
  id = tonumber(id)
  local info = {}
  local h = id and History(neutral)[id]
  local today, last, q, lo, hi = Day()
  for d, e in pairs(h or {}) do
    if today - d <= 7 then
      lo = (not lo or e.p < lo) and e.p or lo
      hi = (not hi or e.p > hi) and e.p or hi
      if not last or d > last then last, q = d, e.q end
    end
  end
  if last then
    info.age, info.listed, info.low, info.high = today - last, q, lo, hi
    local swing = (lo and lo > 0) and (hi / lo) or 1
    if info.age <= 1 and (q or 0) >= 10 and swing <= 3 then info.level = "good"
    elseif info.age <= 3 and (q or 0) >= 3 then info.level = "ok"
    else info.level = "shaky" end
  else
    local ah, age
    if neutral then
      local e = id and Store(true)[id]
      if e then ah, age = e.p, math.floor((time() - (e.t or 0)) / 86400) end
    else
      ah, _, age = FA.AHPrice(id)
    end
    info.age = age
    info.level = (ah and age and age <= 1) and "ok" or "shaky"
  end
  return info
end

local function Prune()
  local p, now, n = Store(), time(), 0
  for id, e in pairs(p) do
    if now - (e.t or 0) > KEEP_DAYS * 86400 then p[id] = nil else n = n + 1 end
  end
  if n > MAX_ITEMS then
    local list = {}
    for id, e in pairs(p) do list[#list + 1] = { id = id, t = e.t or 0 } end
    table.sort(list, function(a, b) return a.t < b.t end)
    for i = 1, n - MAX_ITEMS do p[list[i].id] = nil end
  end
end

---------------------------------------------------------------- listen test (/fa ahtest)
-- Hidden check: which Auction House results ForeverArtisan can hear while you, or another addon
-- (Auctionator's full scan), search. It only reads results the game already handed out; it never
-- starts a search. Kept in memory for this session only.
local T
local function TestReset()
  T = { ev = {}, ids = {}, nIds = 0, withQty = 0, biggest = 0, replicate = 0, replicateRead = 0, slowMs = 0 }
  FA.AHTest = T
end
TestReset()
local function Heard(id, qty)
  if not id or Secret(id) or T.ids[id] then return end
  T.ids[id] = true
  T.nIds = T.nIds + 1
  if qty and not Secret(qty) and qty > 0 then T.withQty = T.withQty + 1 end
end
local Clock = debugprofilestop or function() return 0 end

-- Classic-style Auction House: the page of results on screen
local function ReadLegacyPage()
  if not (GetNumAuctionItems and GetAuctionItemInfo) then return end
  local n = GetNumAuctionItems("list")
  if not n or Secret(n) then return end
  if n > T.biggest then T.biggest = n end
  local cheapest, listed, names = {}, {}, {}
  for i = 1, n do
    local r = { GetAuctionItemInfo("list", i) }
    local count, buyout, id = r[3], r[10], r[17]
    if id and count and buyout and not (Secret(id) or Secret(count) or Secret(buyout))
      and buyout > 0 and count > 0 then
      local unit = buyout / count
      if not cheapest[id] or unit < cheapest[id] then cheapest[id] = unit end
      listed[id] = (listed[id] or 0) + count
      if type(r[1]) == "string" and not Secret(r[1]) then names[id] = r[1] end
      Heard(id, count)
    end
  end
  for id, unit in pairs(cheapest) do
    FA.NotePrice(id, unit); FA.NoteMarket(id, unit, listed[id])
    if FA.NoteRecipeListing then pcall(FA.NoteRecipeListing, id, names[id], unit) end
  end
end

-- Newer Auction House (C_AuctionHouse): browse list, commodity and item results
local function ReadBrowse()
  local AH = C_AuctionHouse
  if not (AH and AH.GetBrowseResults) then return end
  local ok, list = pcall(AH.GetBrowseResults)
  if not ok or type(list) ~= "table" then return end
  if #list > T.biggest then T.biggest = #list end
  for _, r in ipairs(list) do
    local id = r.itemKey and r.itemKey.itemID
    if r.minPrice and r.minPrice > 0 and not Secret(r.minPrice) then
      FA.NotePrice(id, r.minPrice)
      FA.NoteMarket(id, r.minPrice, not Secret(r.totalQuantity) and r.totalQuantity or nil)
      if FA.NoteRecipeListing then
        local nm = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
        pcall(FA.NoteRecipeListing, id, type(nm) == "string" and not Secret(nm) and nm or nil, r.minPrice)
      end
    end
    Heard(id, r.totalQuantity)
  end
end
local function ReadCommodity(id)
  local AH = C_AuctionHouse
  if not (id and AH and AH.GetCommoditySearchResultInfo) then return end
  local ok, r = pcall(AH.GetCommoditySearchResultInfo, id, 1)
  if ok and type(r) == "table" and r.unitPrice then FA.NotePrice(id, r.unitPrice); FA.NoteMarket(id, r.unitPrice); Heard(id, r.quantity) end
end
-- A full scan on the newer Auction House arrives as a "replicate" list. The test only counts it,
-- a slice at a time so a big scan never stalls the game. The game fires REPLICATE_ITEM_LIST_UPDATE
-- thousands of times during one scan: only one walk runs at a time, and one more walk runs at the
-- end if the list changed meanwhile (thanks to a player's report: overlapping walks hitched the game).
local replicateBusy, replicateAgain = false, false
local function ReadReplicate()
  if replicateBusy then replicateAgain = true; return end
  local AH = C_AuctionHouse
  if not (AH and AH.GetNumReplicateItems and AH.GetReplicateItemInfo) then return end
  local ok, n = pcall(AH.GetNumReplicateItems)
  if not ok or not n or Secret(n) then return end
  if n > T.replicate then T.replicate = n end
  local i = 0
  local function slice()
    local t0 = Clock()
    local stop = math.min(n, i + 1000)
    for k = i, stop - 1 do
      local ok2, _, _, count, _, _, _, _, _, _, _, _, _, _, _, _, _, id = pcall(AH.GetReplicateItemInfo, k)
      if ok2 then T.replicateRead = T.replicateRead + 1; Heard(id, count) end
    end
    i = stop
    local ms = Clock() - t0
    if ms > T.slowMs then T.slowMs = ms end
    if i < n and C_Timer and C_Timer.After then
      C_Timer.After(0, function() local okS = pcall(slice); if not okS then replicateBusy = false end end)
    else
      replicateBusy = false
      if replicateAgain then
        replicateAgain = false
        if C_Timer and C_Timer.After then C_Timer.After(0, ReadReplicate) end
      end
    end
  end
  replicateBusy, replicateAgain = true, false
  local okS = pcall(slice)
  if not okS then replicateBusy = false end
end
local function ReadItem(itemKey)
  local AH = C_AuctionHouse
  if not (type(itemKey) == "table" and AH and AH.GetItemSearchResultInfo) then return end
  local ok, r = pcall(AH.GetItemSearchResultInfo, itemKey, 1)
  if ok and type(r) == "table" and r.buyoutAmount and r.buyoutAmount > 0 then
    FA.NotePrice(itemKey.itemID, r.buyoutAmount / math.max(1, r.quantity or 1))
    FA.NoteMarket(itemKey.itemID, r.buyoutAmount / math.max(1, r.quantity or 1))
  end
end

-- open crafting windows refresh their shopping lists, at most once a second while you browse
FA.PriceWatchers = FA.PriceWatchers or {}
local queued = false
function FA.PricesChanged()
  if queued then return end
  queued = true
  local function run()
    queued = false
    for _, fn in ipairs(FA.PriceWatchers) do pcall(fn) end
  end
  if C_Timer and C_Timer.After then C_Timer.After(1, run) else run() end
end

-- Item details (stack size, vendor price, name) can arrive a moment after a list first draws.
-- Ask the game for the ones still missing, and redraw once they're in, so numbers don't change
-- the next time you happen to click something.
local waiting = {}
local function ItemLoaded(id)
  local Info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  if not (Info and id) then return true end
  local ok, name = pcall(Info, id)
  return ok and name ~= nil
end
-- items the server says don't exist (Season of Discovery recipes the window lists on Forever): asked once
-- a session, never again, and no redraw for them (each redraw asked again, every 1-2 seconds)
local missing = {}
function FA.WaitForItem(id)
  id = tonumber(id)
  if not id or waiting[id] or missing[id] or ItemLoaded(id) then return end
  waiting[id] = true
  local Req = C_Item and C_Item.RequestLoadItemDataByID
  if Req then pcall(Req, id) end
end
local itemEv = CreateFrame("Frame")
pcall(itemEv.RegisterEvent, itemEv, "GET_ITEM_INFO_RECEIVED")
function FA.OnItemInfo(id, success)
  id = tonumber(id)
  if not (id and waiting[id]) then return end
  waiting[id] = nil
  if success == false then missing[id] = true; return end
  FA.PricesChanged()
end
itemEv:SetScript("OnEvent", function(_, _, id, success) FA.OnItemInfo(id, success) end)
FA.GuardEvents(itemEv)

local ev = CreateFrame("Frame")
local REG = {}
for _, e in ipairs({ "PLAYER_LOGIN", "AUCTION_ITEM_LIST_UPDATE", "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED",
  "AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "COMMODITY_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_UPDATED",
  "REPLICATE_ITEM_LIST_UPDATE" }) do
  REG[e] = pcall(ev.RegisterEvent, ev, e) and true or false
end
ev:SetScript("OnEvent", function(_, e, a1)
  if e ~= "PLAYER_LOGIN" then T.ev[e] = (T.ev[e] or 0) + 1 end
  local t0 = Clock()
  if e == "PLAYER_LOGIN" then pcall(FA.MergePriceOrphans); Prune(); PruneHistory()
  elseif e == "REPLICATE_ITEM_LIST_UPDATE" then ReadReplicate(); return
  elseif e == "AUCTION_ITEM_LIST_UPDATE" then ReadLegacyPage()
  elseif e == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or e == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then ReadBrowse()
  elseif e == "COMMODITY_SEARCH_RESULTS_UPDATED" then ReadCommodity(a1)
  elseif e == "ITEM_SEARCH_RESULTS_UPDATED" then ReadItem(a1)
  end
  local ms = Clock() - t0
  if ms > T.slowMs then T.slowMs = ms end
  if e ~= "PLAYER_LOGIN" then FA.PricesChanged() end
end)

-- /fa ahtest: what ForeverArtisan heard this session. /fa ahtest reset starts over.
function FA.AHTestReport(arg)
  local say = function(t) print("|cffffd200ForeverArtisan|r " .. t) end
  if arg == "reset" then TestReset(); say("AH listen test reset. Open the Auction House and scan."); return end
  local ev = {}
  for e, n in pairs(T.ev) do ev[#ev + 1] = e .. " x" .. n end
  table.sort(ev)
  say("AH listen test (this session, cleared by /reload):")
  print("  Events heard: " .. (#ev > 0 and table.concat(ev, ", ") or "none"))
  print(("  Different items heard: %d (%d with a listed count)"):format(T.nIds, T.withQty))
  print(("  Biggest result list: %d  ·  full-scan list: %d (read %d)"):format(T.biggest, T.replicate, T.replicateRead))
  print(("  Slowest read: %d ms"):format(math.floor(T.slowMs + 0.5)))
  -- what this client offers, and what a full scan left behind (still readable until the AH closes)
  local AH = C_AuctionHouse
  local has = {}
  if AH then has[#has + 1] = "C_AuctionHouse" end
  if AH and AH.ReplicateItems then has[#has + 1] = "ReplicateItems" end
  if AH and AH.GetNumReplicateItems then has[#has + 1] = "GetNumReplicateItems" end
  if QueryAuctionItems then has[#has + 1] = "QueryAuctionItems" end
  if GetNumAuctionItems then has[#has + 1] = "GetNumAuctionItems" end
  print("  Game AH functions: " .. (#has > 0 and table.concat(has, ", ") or "none"))
  local off = {}
  for e, okReg in pairs(REG) do if not okReg then off[#off + 1] = e end end
  table.sort(off)
  print("  Events the game refused: " .. (#off > 0 and table.concat(off, ", ") or "none"))
  if AH and AH.GetNumReplicateItems then
    local ok, n = pcall(AH.GetNumReplicateItems)
    print("  Full-scan list available right now: " .. (ok and not Secret(n) and tostring(n) or "not readable"))
  end
  if GetNumAuctionItems then
    local ok, n = pcall(GetNumAuctionItems, "list")
    print("  Classic result list right now: " .. (ok and not Secret(n) and tostring(n) or "not readable"))
  end
  local sv = _G.AUCTIONATOR_SAVEDVARS
  local last = type(sv) == "table" and tonumber(sv.TimeOfLastBrowseScan)
  if type(_G.Auctionator) == "table" then
    print("  Auctionator: installed" .. (last and time and ("; last full scan %d min ago"):format(math.floor((time() - last) / 60)) or ""))
  else
    print("  Auctionator: not installed")
  end
end
FA.GuardEvents(ev)

---------------------------------------------------------------- looking prices up
local function FromAuctionator(id)
  local A = _G.Auctionator
  local api = type(A) == "table" and A.API and A.API.v1
  if not (api and api.GetAuctionPriceByItemID) then return end
  local ok, price = pcall(api.GetAuctionPriceByItemID, "ForeverArtisan", id)
  if not ok or type(price) ~= "number" or price <= 0 then return end
  local age
  if api.GetAuctionAgeByItemID then
    local ok2, days = pcall(api.GetAuctionAgeByItemID, "ForeverArtisan", id)
    if ok2 and type(days) == "number" then age = days end
  end
  return price, age
end

-- cheapest vendor in your Trade Contacts, per unit
local function Vendor(id, name)
  local V = FA.Vendors
  if not (V and V.hitsForLink) then return end
  local ok, hits = pcall(V.hitsForLink, id and ("item:" .. id) or nil, name)
  if not ok or type(hits) ~= "table" then return end
  local best, who
  for _, h in ipairs(hits) do
    local it = h.item
    -- a trainer teaching a recipe of the same name ("Cerulean Dye" at an Alchemy trainer, 1s 50c)
    -- doesn't sell the item: its price is the training cost
    if it and not it.train and it.p and it.p > 0 and (not id or not it.id or it.id == id) then
      local unit = it.p / (it.stack or 1)
      if not best or unit < best then best, who = unit, h.npc and h.npc.n end
    end
  end
  return best, who
end

-- the nearest vendor for an item, as a Trade Contacts entry with a place to go, or nil: one you've met,
-- or one from Questie for a profession material. Within about the same distance, one you've met wins.
function FA.VendorNPC(id, name)
  local V = FA.Vendors
  if not (V and (V.sellers or V.hitsForLink)) or not (id or name) then return end
  if V.sellers then
    local ok, list = pcall(V.sellers, id, name)
    for _, h in ipairs(ok and type(list) == "table" and list or {}) do
      if h.npc and h.npc.m then return h.npc end -- the nearest one with a place to go
    end
    return nil
  end
  local ok, hits = pcall(V.hitsForLink, id and ("item:" .. id) or nil, name)
  if not ok or type(hits) ~= "table" then return end
  local best, bestUnit
  for _, h in ipairs(hits) do
    local it = h.item
    if h.npc and h.npc.m and not (it and it.train) and (not id or not (it and it.id) or it.id == id) then
      local unit = (it and it.p and it.p > 0) and (it.p / (it.stack or 1)) or math.huge
      if not best or unit < bestUnit then best, bestUnit = h.npc, unit end
    end
  end
  return best
end

-- The nearest trainer for a profession rank: "Mac's Tailoring (Journeyman)" in a list you opened and
-- "Journeyman Tailoring" in the built-in list are the same thing, so both spellings count together,
-- then the nearest wins. (Kerry, Nov 22, standing on The Drag: it sent him to Rhiannon Davis in
-- Undercity, because the first spelling found only her and the second was never looked at.)
-- Returns "Name, Place", from the built-in list?, npc
local RANK_ORDER = { Journeyman = 1, Expert = 2, Artisan = 3, Master = 4 }

-- Specialization trainers teach their specialty, not the ranks (0.9.62; Kerry, Dec 14: Blacksmithing
-- 75/75 named Okothos Ironrager <Armorsmith> for Journeyman, "Okothos doesn't train this"). Matched
-- by the words in the title, every profession: a "Master Axesmith" is not a Master trainer.
local SPECIALIST = { "armorsmith", "weaponsmith", "axesmith", "hammersmith", "swordsmith",
  "dragonscale", "elemental leather", "tribal leather", "gnomish", "gnome engineer", "goblin engineer",
  "shadoweave", "mooncloth", "spellfire" } -- Josephine Lister <Master Shadoweave Tailor>, Undercity
function FA.SpecialistTrainer(npc)
  local t = npc and type(npc.t) == "string" and npc.t:lower()
  if not t then return false end
  for _, w in ipairs(SPECIALIST) do if t:find(w, 1, true) then return true end end
  return false
end
-- How a rank shows on a trainer's list. Forever names some by the craft and some by the crafter:
-- "Journeyman Tailoring", "Expert Enchanting", but "Journeyman Blacksmith" (Snarl, Valley of Honor),
-- "Journeyman Alchemist", "Apprentice Engineer", "Journeyman Cook" (0.9.62: those lists never counted,
-- so FA guessed from titles). Every spelling counts.
local RANK_NOUNS = { Alchemy = "Alchemist", Blacksmithing = "Blacksmith", Engineering = "Engineer", Cooking = "Cook",
  Leatherworking = "Leatherworker", Tailoring = "Tailor", Enchanting = "Enchanter" }
function FA.RankKeys(prof, rankName)
  local keys = { prof .. " (" .. rankName .. ")", rankName .. " " .. prof }
  if RANK_NOUNS[prof] then keys[#keys + 1] = rankName .. " " .. RANK_NOUNS[prof] end
  return keys
end
-- one line of a trainer's list is this rank of this profession, any spelling
function FA.IsRankLine(line, prof, rankName)
  local l = type(line) == "string" and line:lower() or ""
  for _, k in ipairs(FA.RankKeys(prof, rankName)) do if l == k:lower() then return true end end
  return false
end
-- whether a trainer's saved list has a rank, any spelling ("Journeyman Blacksmith")
function FA.ListsRank(npc, prof, rankName)
  local V = FA.Vendors
  if not (npc and prof and rankName and V and V.hitsForLink) then return false end
  local k = npc.key or npc.id or npc.n
  for _, key in ipairs(FA.RankKeys(prof, rankName)) do
    local ok, hits = pcall(V.hitsForLink, nil, key)
    for _, h in ipairs(ok and type(hits) == "table" and hits or {}) do
      local hk = h.npc and (h.npc.key or h.npc.id or h.npc.n)
      if hk ~= nil and hk == k then return true end
    end
  end
  return false
end

function FA.RankTrainer(prof, rankName)
  local V = FA.Vendors
  if not (V and V.hitsForLink and prof and rankName) then return end
  local all, seen = {}, {}
  for _, key in ipairs(FA.RankKeys(prof, rankName)) do
    local ok, hits = pcall(V.hitsForLink, nil, key)
    for _, h in ipairs(ok and type(hits) == "table" and hits or {}) do
      local k = h.npc and (h.npc.key or h.npc.id or h.npc.n)
      if k and not seen[k] then seen[k] = true; all[#all + 1] = h end
    end
  end
  -- Nobody lists the rank: any trainer of the profession whose title is a rank ABOVE it. A trainer's
  -- title is one rank past what it teaches: Tepa <Expert Tailor> teaches up to Journeyman, Josef
  -- Gregorian <Artisan Tailor> teaches Expert, Daryl Stack <Master Tailor> Artisan (0.9.56; Kerry at
  -- Tailoring 150/150 was sent to Tepa: "This information is incorrect. Expert is not here").
  if #all == 0 then
    local want = RANK_ORDER[rankName]
    for _, low in ipairs(want and { "Apprentice", "Journeyman", "Expert" } or {}) do
      for _, key in ipairs(FA.RankKeys(prof, low)) do
        local ok, hits = pcall(V.hitsForLink, nil, key)
        for _, h in ipairs(ok and type(hits) == "table" and hits or {}) do
          local k = h.npc and (h.npc.key or h.npc.id or h.npc.n)
          local tr = h.npc and type(h.npc.t) == "string" and RANK_ORDER[h.npc.t:match("^(%a+)")]
          local spec = FA.SpecialistTrainer and FA.SpecialistTrainer(h.npc)
          if k and not seen[k] and tr and tr > want and not spec then seen[k] = true; all[#all + 1] = h end
        end
      end
    end
  end
  if V.sortHits then all = V.sortHits(all) or all end
  -- learning the profession itself: a trainer who takes beginners first (0.9.61, FA.BasicsFirst)
  if rankName == "Apprentice" and FA.BasicsFirst then all = FA.BasicsFirst(all) end
  local h = all[1]
  if h then return h.npc.n .. ", " .. (h.npc.s or h.npc.z or "?"), h.npc.seed, h.npc end
  -- Still nobody: the nearest trainer of the profession you've met or passed who can teach it (0.9.60;
  -- Kerry, Enchanting 75/75: it said "any Enchanting trainer" and named nobody). Journeyman: anyone but
  -- a Junior or a lower title. Expert and up: only a trainer whose title shows it, never a guess.
  local want = RANK_ORDER[rankName]
  local npc = FA.NearestRankCapable and FA.NearestRankCapable(prof, rankName, want and want > 1)
  if npc and npc.n then return npc.n .. ", " .. (npc.s or npc.z or "?"), npc.seed, npc end
end

-- The nearest trainer of a profession who can still teach a rank, when nobody lists it (0.9.56; Kerry,
-- "make sure the expert/journeyman issue isn't repeated for all other tradeskills"). Skipped:
-- "Junior <Prof> Trainer" (Apprentice only: Junior Mining Trainer in Undercity) and a rank title at or
-- below the rank (a "Journeyman Leatherworker" teaches Apprentice, an "Expert Tailor" Journeyman).
-- Gathering titles don't follow that ("Apprentice Herbalist" Faruza teaches Artisan): only rank words
-- from Journeyman up count.
-- strict: the title has to show it (Expert and up from the main tabs, 0.9.60).
-- prof: a specialist (Armorsmith, Master Axesmith, Tribal Leatherworker, Gnome Engineering...) only
-- when their saved list has the rank (0.9.62).
function FA.TrainerCanTeach(npc, rankName, strict, prof)
  if FA.SpecialistTrainer(npc) then return FA.ListsRank(npc, prof, rankName) end
  local t = npc and type(npc.t) == "string" and npc.t or ""
  if t:find("^Junior ") then return false end
  local tr = RANK_ORDER[t:match("^(%a+)") or ""]
  local want = RANK_ORDER[rankName]
  if tr and want and tr <= want then return false end
  if strict and not tr then return false end
  return true
end
function FA.NearestRankCapable(prof, rankName, strict)
  local V = FA.Vendors
  local hits
  if V and V.trainers then
    local ok, h = pcall(V.trainers, prof); hits = ok and type(h) == "table" and h or nil
  end
  if not hits then
    local ok, n = pcall(V and V.nearestTrainer or function() end, prof)
    return ok and n and FA.TrainerCanTeach(n, rankName, strict, prof) and n or nil
  end
  for _, h in ipairs(hits) do
    if h.npc and FA.TrainerCanTeach(h.npc, rankName, strict, prof) then return h.npc end
  end
end

-- Who to see for the next rank when it isn't a trainer's (Cooking and First Aid: a book at 150, a
-- quest at 225), for the Waypoint button every profession has (Kerry, Nov 22: "Every skill should
-- show this to be consistent"). spec = { prof, book = { id, name }, quest = { Horde = npc, Alliance = npc } }
-- (quest npc: { id, n, z, s, m, x, y }, Questie's spot wins when installed).
-- Returns npc, label ("Train Journeyman", "Buy Expert Cookbook", "Quest for Artisan"), rank name
local RANKS = { [75] = "Journeyman", [150] = "Expert", [225] = "Artisan" }

-- Too low to train the next rank? Fishing's wording, for every profession (0.9.56; Kerry at 32 with
-- Cooking capped at 225: the plan sent him to Dirge's Artisan quest, which needs level 35).
-- Character level each rank needs (Classic trainers; Cooking and First Aid only ask it for Artisan).
FA.RANK_LEVEL = { [75] = 10, [150] = 20, [225] = 35 }
-- " You're level 32, so that's 3 more levels first." or nil when you're there already
-- The empty Best crafts list at a rank's cap: who to see, like the main and Progress tabs (0.9.56;
-- Kerry, Tailoring 150/150: the list just said "train the next rank"). info = a profession's SkillInfo().
function FA.CapEmptyText(info)
  local base = "You're at this rank's cap: train the next rank and skill-up crafts show here again."
  local t = type(info) == "table" and info.trainer
  if not (t and t.n) then return base .. (type(info) == "table" and info.levelNote or "") end
  local what = info.nextLabel or ("Train " .. (info.nextRank or "the next rank"))
  return ("You're at this rank's cap. %s: %s, %s.%s Skill-up crafts show here again after that."):format(
    what, t.n, t.s or t.z or "?", info.levelNote or "")
end

function FA.LevelFirst(need)
  local lvl = UnitLevel and UnitLevel("player")
  if not (need and lvl and lvl < need) then return end
  return (" You're level %d, so that's %d more level%s first."):format(lvl, need - lvl, need - lvl == 1 and "" or "s")
end
function FA.NextRankNPC(spec, max)
  local rank = RANKS[max]
  if not (spec and rank) then return end
  if max == 75 or (max == 150 and not spec.book) or (max == 225 and not spec.quest) then
    local _, _, npc = FA.RankTrainer(spec.prof, rank)
    if not npc and FA.Vendors then npc = FA.NearestRankCapable(spec.prof, rank) end
    return npc, "Train " .. rank, rank
  end
  if max == 150 then
    -- a seller you've met, else the known one for your faction (0.9.60: no waypoint at First Aid 150/150)
    local fac = UnitFactionGroup and UnitFactionGroup("player")
    local known = spec.book.seller and spec.book.seller[fac == "Alliance" and "Alliance" or "Horde"]
    return FA.VendorNPC(spec.book.id, spec.book.name) or known, "Buy " .. spec.book.name, rank
  end
  local fac = UnitFactionGroup and UnitFactionGroup("player")
  local base = spec.quest[fac == "Alliance" and "Alliance" or "Horde"]
  if not base then return nil, "Quest for " .. rank, rank end
  local q = FA.QDB and FA.QDB.Npc and FA.QDB.Npc(base.id)
  if q and q.m and q.x then return { n = q.n or base.n, m = q.m, x = q.x, y = q.y, z = q.z or base.z, s = base.s }, "Quest for " .. rank, rank end
  return base, "Quest for " .. rank, rank
end

-- price per unit in copper, where it came from, how many days old (nil for vendors), vendor name
-- Auction House price only (Auctionator or your own visits), no vendors: what it sells for there.
-- price per unit, where it came from, how many days old
function FA.AHPrice(id)
  id = tonumber(id)
  if not id then return end
  local ah, age = FromAuctionator(id)
  local src = ah and "Auctionator" or nil
  local e = Store()[id]
  -- Auctionator keeps one price list for every house on the realm, so a scan at Booty Bay, Gadgetzan or
  -- Everlook replaces your faction's prices. When a goblin house saw this item after your own house
  -- did, Auctionator's price is the goblin one: use what your own house last showed instead.
  -- Only when that goblin visit is at least as recent as Auctionator's scan, though: a goblin price
  -- from weeks ago doesn't make today's scan a goblin one (0.9.61; Kerry: Rumsey Rum Black Label showed
  -- worth 50c, a 3-week-old price, while Auctionator had 2s 90c from today).
  local n = Store(true)[id]
  local nAge = n and math.floor((time() - (n.t or 0)) / 86400)
  if ah and n and (n.t or 0) > ((e and e.t) or 0) and (age == nil or nAge <= age) then
    if not e then return end
    ah, age, src = nil, nil, nil
  end
  -- your own Auction House visit wins when it's newer than Auctionator's scan (same day: Auctionator)
  if e then
    local mine = math.floor((time() - (e.t or 0)) / 86400)
    if not ah or (age and mine < age) then ah, age, src = e.p, mine, "your Auction House visits" end
  end
  return ah, src, age
end

function FA.ItemPrice(id, name)
  if not id and not name then return end
  local ah, src, age
  if id then ah, src, age = FA.AHPrice(id) end
  local v, who = Vendor(id, name)
  if v and (not ah or v <= ah) then return v, "vendor", nil, who end
  -- a vendor-only material (thread, dye, vials, flux...) before you've met a vendor for it: the usual
  -- price, so plans and costs work right away (fifth value true = the usual price, not a vendor's own)
  if not v then
    local est = FA.VendorEstimate and FA.VendorEstimate(id, name)
    if est and (not ah or est <= ah) then return est, "vendor", nil, nil, true end
  end
  return ah, src, age
end

---------------------------------------------------------------- showing prices
-- One line for item tooltips: the cheapest buyout you've seen at the Auction House.
-- Nil when Auctionator is installed (it shows its own), when there's no price, or when turned off
-- (/fa prices off). Vendors aren't repeated here: Trade Contacts already adds "Sold by" lines.
function FA.PriceTipsOn() return FA.TipOn("price") end
function FA.TooltipPrice(id)
  id = tonumber(id)
  if not id or not FA.PriceTipsOn() then return end
  if FromAuctionator(id) or (type(_G.Auctionator) == "table" and _G.Auctionator.API) then return end
  local e = Store()[id]
  if not (e and e.p) then return end
  local days = math.floor((time() - (e.t or 0)) / 86400)
  return ("Auction House: %s each (seen %s)"):format(FA.Money(e.p), FA.AgeText(days))
end

function FA.Money(copper)
  if not copper then return "" end
  copper = math.floor(copper + 0.5)
  if copper < 0 then return "-" .. FA.Money(-copper) end
  if GetCoinTextureString then return GetCoinTextureString(copper) end
  local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
  if g > 0 then return ("%dg %ds"):format(g, s) end
  if s > 0 then return c > 0 and ("%ds %dc"):format(s, c) or ("%ds"):format(s) end
  return ("%dc"):format(c)
end

-- "1g 20s", "50s", "25c", "1.5g", "2g50s" typed by a player, in copper. A number alone is silver.
-- nil when empty, false when it can't be read.
function FA.ParseMoney(text)
  text = tostring(text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if text == "" then return nil end
  local total, any = 0, false
  local rest = text:gsub("(%d+%.?%d*)%s*([gsc])", function(n, u)
    any = true
    total = total + tonumber(n) * (u == "g" and 10000 or u == "s" and 100 or 1)
    return ""
  end)
  rest = rest:gsub("[%s,]", "")
  if not any then
    local n = tonumber(rest)
    return n and n >= 0 and math.floor(n * 100 + 0.5) or false
  end
  if rest ~= "" then return false end
  return math.floor(total + 0.5)
end

-- money as plain text for a box the player types in ("1g 20s", "50s", "25c")
function FA.MoneyPlain(copper)
  if not copper then return "" end
  local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
  local t = {}
  if g > 0 then t[#t + 1] = g .. "g" end
  if s > 0 then t[#t + 1] = s .. "s" end
  if c > 0 or #t == 0 then t[#t + 1] = c .. "c" end
  return table.concat(t, " ")
end

-- the player's "hide crafts that make less than" (copper), or nil for none; every character shares it
function FA.MinProfit()
  local v = ForeverArtisanSettings and ForeverArtisanSettings.minProfit
  return (type(v) == "number" and v > 0) and v or nil
end
function FA.SetMinProfit(copper)
  ForeverArtisanSettings = ForeverArtisanSettings or {}
  ForeverArtisanSettings.minProfit = (type(copper) == "number" and copper > 0) and copper or nil
end

-- "Sell to a vendor": Best crafts counts what you make at the vendor's price, not the Auction House's
-- (a player's request, Nov 26: "include vendor price refund ... so it's a true cost if you're planning
-- on vendoring"; AH prices can be skewed by items that don't actually sell). Shared by every profession.
-- Best crafts' line under the mode buttons, and the empty Level + profit list, say vendor when the
-- "Sell to a vendor" box is ticked (0.9.56; Kerry: Profit still said "after the Auction House's cut",
-- Level + profit "sold or disenchanted" and "at today's prices"). One line each: the longest
-- Auction House line (72 characters) is the width that fits; longer wraps into the prices line.
local VENDOR_EXPLAIN = {
  profit = "Ranked by profit per craft at the vendor's price, with the return.",
  ["return"] = "Return at the vendor's price: +150% turns 1g of materials into 2g 50s.",
  level = "Skill-ups by cost per point less the vendor's price, cheapest first.",
  both = "Skill-ups that pay for themselves when you vendor what you make.",
}
function FA.BestExplain(mode, text)
  return FA.VendorOnly and FA.VendorOnly() and VENDOR_EXPLAIN[mode] or text
end
function FA.BestNoneText()
  return FA.VendorOnly and FA.VendorOnly() and "None of your skill-up recipes pays for itself at the vendor's price."
    or "None of your skill-up recipes pays for itself at today's prices."
end

function FA.VendorOnly() return ForeverArtisanSettings and ForeverArtisanSettings.bestVendor and true or false end
function FA.SetVendorOnly(on)
  ForeverArtisanSettings = ForeverArtisanSettings or {}
  ForeverArtisanSettings.bestVendor = on and true or nil
end

-- return on the materials: +150% means 1g of materials brings back 2.5g (1.5g profit)
function FA.ReturnText(ret)
  if not ret then return "" end
  local pct = math.floor(ret * 100 + 0.5)
  return (pct >= 0 and "+" or "") .. pct .. "%"
end

function FA.AgeText(days)
  if not days then return "" end
  if days < 1 then return "today" end
  if days < 2 then return "yesterday" end
  return ("%d days old"):format(days)
end

-- one line for a tooltip: "AH price: 12s each (Auctionator, 2 days old)"
function FA.PriceLine(id, name)
  local p, src, age, who, usual = FA.ItemPrice(id, name)
  if not p then
    return "No price yet. Search it at the Auction House (click the row there) and it's remembered."
  end
  if src == "vendor" and usual then return "Vendor price: about " .. FA.Money(p) .. " each (the usual price; a vendor you meet shows theirs)" end
  if src == "vendor" then return "Vendor price: " .. FA.Money(p) .. " each" .. (who and (" at " .. who) or "") end
  return ("Auction House: %s each (%s, %s)"):format(FA.Money(p), src, FA.AgeText(age))
end

-- The price line for a shopping list row's tooltip. Skipped when the item tooltip above it already
-- shows the same price (ForeverArtisan's own line, or Auctionator's).
function FA.RowPriceLine(id, name)
  local p, src = FA.ItemPrice(id, name)
  if p and src == "Auctionator" and type(_G.Auctionator) == "table" then return nil end
  if p and src == "your Auction House visits" and id and FA.TooltipPrice(id) then return nil end
  return FA.PriceLine(id, name)
end

---------------------------------------------------------------- what a craft is worth
-- what a vendor pays you for one (the game's sell price), or nil
local function VendorSell(id)
  if not id then return end
  local Info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  if not Info then return end
  local ok, r = pcall(function() return { Info(id) } end)
  local p = ok and r and r[11]
  if type(p) == "number" and p > 0 and not Secret(p) then return p end
end
FA.VendorSell = VendorSell

-- What a vendor usually charges for a vendor-only material (the fixed list in VendorItems.lua), before
-- you've met one: 4x what a vendor pays for it, how Classic prices vendor goods (Coarse Thread sells for
-- 2c and costs 10c, Fine Thread 25c and 1s, Empty Vial 1c and 4c). Within a few copper; nil when the
-- item isn't on the list or the game hasn't loaded it yet.
function FA.VendorEstimate(id, name)
  if not (FA.VendorHint and FA.VendorHint(name or id)) then return nil end
  if not id and type(name) == "string" then
    local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local ok, got = pcall(f or function() end, name)
    id = ok and tonumber(got) or nil
  end
  local sell = VendorSell(id)
  return sell and sell * 4 or nil
end

-- Tooltip lines for a recipe: what one craft's materials cost, what it sells for, and the difference.
-- Empty when nothing is known. Sale prices are before the Auction House cut.
FA.AH_CUT = 0.05

---------------------------------------------------------------- your Auction House or a goblin one
-- Booty Bay, Gadgetzan and Everlook share one set of listings and keep 15% of a sale; your faction's
-- house keeps 5%. Compare what one craft brings at each, after the cut. A house "wins" only when it
-- pays at least 25% and 50c more a craft, from a price no older than 3 days that isn't shaky. The goblin
-- house is suggested from anywhere; your own only while you stand at a goblin one.
FA.HOUSE_BETTER, FA.HOUSE_MIN, FA.HOUSE_FRESH = 1.25, 50, 3
-- Mailing it to a banker at the other house: 30c a mail slot, and a whole stack fits in one slot
FA.POSTAGE = 30
local function StackSize(id)
  local Info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  if not Info then return 1 end
  local ok, r = pcall(function() return { Info(id) } end)
  local n = ok and r and not Secret(r[8]) and tonumber(r[8])
  return (n and n > 0) and n or 1
end
function FA.Postage(id, makes)
  return math.ceil(FA.POSTAGE * (makes or 1) / StackSize(id))
end

function FA.HouseCompare(id, makes)
  id, makes = tonumber(id), makes or 1
  if not id then return end
  local home, _, hAge = FA.AHPrice(id)
  local g = Store(true)[id]
  if not (home and g and g.p) then return end
  local gAge = math.floor((time() - (g.t or 0)) / 86400)
  if gAge > 7 then return end
  local hc, gc = FA.PriceConfidence(id), FA.PriceConfidence(id, true)
  local c = {
    home = home, homeNet = math.floor(home * makes * (1 - FA.AH_CUT)), homeAge = hAge, homeListed = hc.listed, homeLevel = hc.level,
    gob = g.p, gobNet = math.floor(g.p * makes * (1 - FA.NEUTRAL_CUT)), gobAge = gAge, gobListed = gc.listed, gobLevel = gc.level,
  }
  -- the house you're not standing at needs a mail to your banker there
  c.postage = FA.Postage(id, makes)
  c.away = FA.AtNeutralAH() and "home" or "goblin"
  if c.away == "goblin" then c.gobNet = c.gobNet - c.postage else c.homeNet = c.homeNet - c.postage end
  local function wins(a, b, level, age)
    return a >= b * FA.HOUSE_BETTER and a - b >= FA.HOUSE_MIN and level ~= "shaky" and (age or 99) <= FA.HOUSE_FRESH
  end
  -- standing at a goblin house, only say so when your own pays more: you're already where the goblin price is
  if c.away == "goblin" and wins(c.gobNet, c.homeNet, c.gobLevel, c.gobAge) then
    c.better, c.diff = "goblin", c.gobNet - c.homeNet
  elseif c.away == "home" and wins(c.homeNet, c.gobNet, c.homeLevel, c.homeAge) then
    c.better, c.diff = "home", c.homeNet - c.gobNet
  end
  return c
end

-- short tag for a Best crafts row: "better at goblin AH: +16s", or nil when neither house clearly wins
function FA.HouseTag(c)
  if not (c and c.better) then return end
  -- selling to a vendor: which Auction House pays more doesn't apply (0.9.56, Kerry's Cooking screenshot)
  if FA.VendorOnly and FA.VendorOnly() then return end
  return (c.better == "goblin" and "better at goblin AH: +" or "better at your AH: +") .. FA.Money(c.diff)
end

-- "Where to sell" tooltip lines: both houses after their cuts, and which pays more.
-- unit: "a craft" (recipe tooltips, the default) or "each" (item tooltips)
function FA.HouseLines(id, makes, unit)
  local c = FA.HouseCompare(id, makes)
  if not c then return {} end
  unit = unit or "a craft"
  local function line(name, each, net, cut, age, listed, mailed)
    local bits = { FA.AgeText(age) }
    if listed then bits[#bits + 1] = listed .. " listed" end
    return ("%s: %s each, about %s %s after its %d%% cut%s"):format(name, FA.Money(each), FA.Money(net), unit, cut,
      mailed and " and postage" or "") .. FA.GRAY .. " (" .. table.concat(bits, ", ") .. ")|r"
  end
  local lines = { FA.GOLD .. "Where to sell|r",
    line("Your Auction House", c.home, c.homeNet, math.floor(FA.AH_CUT * 100 + 0.5), c.homeAge, c.homeListed, c.away == "home"),
    line("Goblin Auction House", c.gob, c.gobNet, math.floor(FA.NEUTRAL_CUT * 100 + 0.5), c.gobAge, c.gobListed, c.away == "goblin") }
  if c.better == "goblin" then
    lines[#lines + 1] = FA.GREEN .. "The goblin Auction House pays about " .. FA.Money(c.diff) .. " more " .. unit .. "|r"
      .. FA.GRAY .. " (Booty Bay, Gadgetzan, Everlook)|r"
  elseif c.better == "home" then
    lines[#lines + 1] = FA.GREEN .. "Your own Auction House pays about " .. FA.Money(c.diff) .. " more " .. unit .. "|r"
  end
  lines[#lines + 1] = FA.GRAY .. ("Postage to a banker there: %s %s (30c a mail slot, a full stack fits in one)."):format(FA.Money(c.postage), unit) .. "|r"
  return lines
end

function FA.CraftValueLines(r)
  local lines = {}
  if not r then return lines end
  local makes = r.makes or 1
  local cost = FA.CraftMoney and FA.CraftMoney(r)
  local ah, src, age = FA.AHPrice(r.itemId)
  local vend = VendorSell(r.itemId)
  if not (cost or ah or vend) then return lines end
  lines[#lines + 1] = FA.GOLD .. "What it's worth|r"
  if cost then lines[#lines + 1] = "Materials: about " .. FA.Money(cost) .. " a craft" end
  if ah then
    lines[#lines + 1] = ("Auction House: about %s each%s (%s, %s)"):format(FA.Money(ah),
      makes > 1 and (", makes " .. makes) or "", src, FA.AgeText(age))
  end
  if vend then lines[#lines + 1] = "Vendors pay " .. FA.Money(vend) .. " each" end
  local de = FA.DisenchantValue and FA.DisenchantValue(r.itemId)
  if de and de > 0 then lines[#lines + 1] = "Disenchanted: about " .. FA.Money(de) .. " each in materials (after the cut)" end
  if cost then
    -- the Auction House keeps 5% of a sale (your faction's house), so profit is what you'd actually get
    local best, where = nil, nil
    if ah then best, where = math.floor(ah * makes * (1 - FA.AH_CUT)), "at the Auction House, after its 5% cut" end
    if vend and (not best or vend * makes > best) then best, where = vend * makes, "to a vendor" end
    if best then
      local d = best - cost
      if d >= 0 then
        lines[#lines + 1] = FA.GREEN .. "Profit: about " .. FA.Money(d) .. " a craft"
          .. (cost > 0 and (" (" .. FA.ReturnText(d / cost):gsub("^%+", "") .. " return)") or "") .. "|r"
          .. FA.GRAY .. " (" .. where .. ")|r"
      else
        lines[#lines + 1] = FA.GRAY .. "Costs about " .. FA.Money(-d) .. " more than it sells for (" .. where .. ")|r"
      end
    end
  end
  local house = FA.HouseLines(r.itemId, makes)
  if #house > 0 then
    lines[#lines + 1] = " "
    for _, l in ipairs(house) do lines[#lines + 1] = l end
  end
  return lines
end

---------------------------------------------------------------- buy it or make it
-- A material the plan makes from plain materials (Bolt of Woolen Cloth from Wool Cloth) can just as well be
-- bought. It's listed once, as itself, with "AH or make: 147 Wool Cloth"; the cloth for it comes off the
-- cloth's own line. Either one fills it. (Kerry, Nov 22: "Both should be listed. For example 100 wool or
-- 10 Bolts ... Maybe list as AH/Make?")
--   o = { used, crafted, more, makes, trainMakes, stepMade, stepVia, ups }; changes o.used
--   (ups[id]: making it gives skill-ups the plan counts on, so it stays "craft")
--   returns [id] = { got = how many the plan makes, base = how many a skill step makes anyway, via }
function FA.BuyOrMake(o)
  local out = {}
  local function made(id) return o.makes[id] or o.trainMakes[id] or o.crafted[id] or o.stepMade[id] end
  local function plain(via)
    if not via or type(via.reagents) ~= "table" or #via.reagents == 0 then return false end
    for _, g in ipairs(via.reagents) do if not g.id or made(g.id) then return false end end
    return true
  end
  for id in pairs(o.used) do
    local via, times, base
    if o.crafted[id] then
      via, times, base = o.makes[id] or o.trainMakes[id], o.crafted[id], o.stepMade[id] or 0
    elseif o.more[id] then
      via, times = o.stepVia[id], o.more[id]
      base = (o.stepMade[id] or 0) - times * ((via and via.makes) or 1)
    end
    if times and times > 0 and plain(via) and not (o.ups and o.ups[id] and o.crafted[id]) then
      out[id] = { got = times * (via.makes or 1), base = math.max(0, base), via = via }
    end
  end
  for _, a in pairs(out) do
    local times = a.got / (a.via.makes or 1)
    for _, g in ipairs(a.via.reagents) do
      local left = (o.used[g.id] or 0) - times * (g.n or 1)
      o.used[g.id] = left > 0 and left or nil
    end
  end
  return out
end

-- e.alt = { makes, from = { { id, name, n } } }: how many you hold counting what you could make from the
-- materials (spare(id) = how many of that material aren't needed for anything else)
function FA.AltHave(alt, own, spare)
  if type(alt) ~= "table" or type(alt.from) ~= "table" or #alt.from == 0 then return own end
  local crafts
  for _, g in ipairs(alt.from) do
    local c = math.floor(math.max(0, spare(g.id) or 0) / math.max(1, g.n or 1))
    crafts = crafts and math.min(crafts, c) or c
  end
  return own + (crafts or 0) * (alt.makes or 1)
end

-- "AH or make: 147 Wool Cloth" for what's still short
function FA.AltNote(alt, short)
  if type(alt) ~= "table" or type(alt.from) ~= "table" then return nil end
  local crafts = math.ceil(math.max(0, short or 0) / math.max(1, alt.makes or 1))
  if crafts <= 0 then return nil end
  local parts = {}
  for _, g in ipairs(alt.from) do parts[#parts + 1] = (crafts * (g.n or 1)) .. " " .. (g.name or ("item " .. g.id)) end
  return "AH or make: " .. table.concat(parts, " + ")
end

---------------------------------------------------------------- shopping list totals
-- give each thing on a shopping list its price (things you craft yourself along the way don't need one)
function FA.PriceShopping(shopping)
  for _, e in ipairs(shopping or {}) do
    if not e.craft and not e.train then e.price, e.priceSrc, e.priceAge = FA.ItemPrice(e.id, e.name) end
  end
end

-- What the shopping list still costs to buy: total copper, how many missing things have no price,
-- the oldest Auction House price used (days) and how many different things you still need to buy.
-- Things you craft yourself along the way aren't counted (their materials are).
function FA.ShopCost(shopping)
  local total, unpriced, oldest, buying = 0, 0, nil, 0
  for _, e in ipairs(shopping or {}) do
    local buy = (e.need or 0) - (e.have or 0)
    if buy > 0 and not e.craft then
      buying = buying + 1
      if e.price then
        total = total + e.price * buy
        if e.priceAge and (not oldest or e.priceAge > oldest) then oldest = e.priceAge end
      else
        unpriced = unpriced + 1
      end
    end
  end
  return total, unpriced, oldest, buying
end

-- "To buy what's missing: about 4g 20s (Auction House prices up to 2 days old). 3 items have no price yet."
function FA.ShopCostText(shopping)
  local total, unpriced, oldest, buying = FA.ShopCost(shopping)
  if buying == 0 then return nil end
  if unpriced == buying then
    return "No prices yet. Open the Auction House and click a shopping list item to search it."
  end
  local t = "To buy what's missing: about " .. FA.Money(total)
  if oldest then
    local a = (oldest < 1 and "from today") or (oldest < 2 and "from yesterday") or ("up to %d days old"):format(oldest)
    t = t .. " (Auction House prices " .. a .. ")"
  end
  if unpriced > 0 then t = t .. (". %d item%s with no price yet"):format(unpriced, unpriced == 1 and "" or "s") end
  return t .. "."
end

---------------------------------------------------------------- Best crafts
-- Rank a module's learned recipes. mode: "profit" (most profit per craft after the Auction House
-- cut), "return" (profit per copper of materials), "level" (what the materials cost per skill point,
-- recipes that still give skill-ups; netPerPoint keeps the figure after selling or disenchanting),
-- "both" (skill-ups that pay for themselves, sold or disenchanted) or "disenchant" (crafted to disenchant: what it disenchants into minus materials). chanceOf(r) is the module's skill-up chance for the recipe right now.
-- Rows: { r, cost, sale, vend, chance, profit, perPoint, conf }
-- recipes Best crafts leaves out: Basic Campfire makes a kit, but it needs Flint and Tinder and has a
-- cooldown, so it's no way to earn or level
local BEST_SKIP = { ["Basic Campfire"] = true }

function FA.BestCrafts(recipes, chanceOf, mode)
  local out, makes, memo = {}, {}, {}
  for _, r in pairs(recipes or {}) do if r.learned and r.itemId then makes[r.itemId] = r end end
  for _, r in pairs(recipes or {}) do
    if r.learned and r.itemId and not BEST_SKIP[r.name] and not (FA.NotOnForever and FA.NotOnForever(r)) then
      FA.WaitForItem(r.itemId)
      for _, g in ipairs(r.reagents or {}) do FA.WaitForItem(g.id) end
      local n = r.makes or 1
      -- materials at what they cost to buy; one with no price counts at what it costs you to make
      local cost = FA.CraftMoney and (FA.CraftMoney(r) or FA.CraftMoney(r, makes, memo))
      local ah = FA.AHPrice(r.itemId)
      local vend = VendorSell(r.itemId)
      local vonly = FA.VendorOnly()
      local best = vonly and ((vend or 0) * n) or (math.max(ah and math.floor(ah * (1 - FA.AH_CUT)) or 0, vend or 0) * n)
      local ch = (chanceOf and chanceOf(r)) or 0
      local row = { r = r, cost = cost, sale = ah, vend = vend, chance = ch }
      if cost and best > 0 then row.profit = best - cost end
      -- return on the materials (profit for each copper they cost); none when they cost nothing
      if row.profit and cost > 0 then row.ret = row.profit / cost end
      -- what the crafted item disenchants into (greens and up, weapons and armor), for every one it makes
      local de = FA.DisenchantValue and FA.DisenchantValue(r.itemId)
      if de and de > 0 then
        row.de = de * n
        if cost then
          row.deProfit = row.de - cost
          if cost > 0 then row.deRet = row.deProfit / cost end
        end
      end
      -- what you'd get back is the better of selling it and disenchanting it
      local back, viaDE = best, nil
      if row.de and row.de > best and not vonly then back, viaDE = row.de, true end
      if cost and ch > 0 then
        -- net of selling or disenchanting: Level + profit ranks by it, and Cheapest to level shows it on hover
        row.netPerPoint, row.netViaDE = (cost - back) / ch, viaDE
        if mode == "level" and vonly then
          -- Sell to a vendor: the vendor's price is sure money, so it comes off the cost
          row.perPoint, row.vendorBack = (cost - back) / ch, true
        elseif mode == "level" then
          -- Cheapest to level: what the materials cost per skill-up, nothing taken off for selling
          -- (resale is a guess, worst at launch when everyone sells the same crafts)
          row.perPoint = cost / ch
        else
          row.perPoint, row.viaDE = row.netPerPoint, viaDE
        end
      end
      local keep = (mode == "level" and row.perPoint) or (mode == "both" and row.perPoint and row.perPoint < 0)
        or (mode == "return" and row.ret)
        or (mode == "disenchant" and row.deProfit)
        or ((mode == "profit" or not mode) and row.profit)
      -- the player's own minimum ("hide crafts that make less than"), for every list that's about profit
      local min = FA.MinProfit()
      local made = (mode == "disenchant" and row.deProfit) or row.profit
      if keep and min and mode ~= "level" and (made or 0) < min then keep = false end
      if keep then
        row.conf = FA.PriceConfidence(r.itemId)
        out[#out + 1] = row
      end
    end
  end
  table.sort(out, function(a, b)
    if mode == "level" then
      if a.perPoint ~= b.perPoint then return a.perPoint < b.perPoint end
    elseif mode == "return" then
      if a.ret ~= b.ret then return a.ret > b.ret end
      if a.profit ~= b.profit then return a.profit > b.profit end
    elseif mode == "disenchant" then
      if a.deProfit ~= b.deProfit then return a.deProfit > b.deProfit end
    elseif a.profit ~= b.profit then return a.profit > b.profit end
    return (a.r.name or "") < (b.r.name or "")
  end)
  return out
end

---------------------------------------------------------------- Market (the /fa panel's Market tab)
-- Each crafting module registers itself: { name, recipes() -> its recipes on this character or nil,
-- color(r) -> its difficulty color code, open(r) -> open its window on that recipe }.
local market = {}
function FA.RegisterMarket(p)
  if type(p) == "table" and p.name and p.recipes then market[#market + 1] = p end
end
-- every registered profession (the /fa search reads their recipes)
function FA.MarketProviders() return market end
-- every item with a price at your Auction House (the /fa search's item index)
function FA.PricedItemIds()
  local out = {}
  for id in pairs(Store()) do if type(id) == "number" then out[#out + 1] = id end end
  return out
end

-- Does this character know a recipe? true / false, or nil when that profession's window hasn't been read
-- (or no module for it is on). profName is the module's name ("Cooking", "First Aid").
-- a recipe by name in the professions you have (the window lists unlearned ones too): r, profession
function FA.RecipeForName(recipeName)
  if not recipeName then return nil end
  local want = recipeName:lower()
  for _, p in ipairs(market) do
    local ok, recs = pcall(p.recipes)
    if ok and type(recs) == "table" then
      for _, r in pairs(recs) do
        if r.name and r.name:lower() == want then return r, p.name end
      end
    end
  end
  return nil
end

function FA.MarketKnows(profName, recipeName)
  for _, p in ipairs(market) do
    if p.name == profName then
      local ok, recs = pcall(p.recipes)
      if not ok or not recs then return nil end
      local want = recipeName:lower()
      for _, r in pairs(recs) do
        if r.name and r.name:lower() == want then return r.learned and true or false end
      end
      return false
    end
  end
  return nil
end

-- The same for another of your characters (its key in the module's saved data): true / false, or nil when
-- that character hasn't opened the profession window with ForeverArtisan (its recipes aren't known).
function FA.MarketKnowsChar(profName, key, recipeName)
  for _, p in ipairs(market) do
    if p.name == profName and p.byChar then
      local ok, chars = pcall(p.byChar)
      local c = ok and type(chars) == "table" and chars[key]
      if not (c and type(c.recipes) == "table" and next(c.recipes)) then return nil end
      local want = recipeName:lower()
      for _, r in pairs(c.recipes) do
        if r.name and r.name:lower() == want then return r.learned and true or false end
      end
      return false
    end
  end
  return nil
end

-- Every profession's Best crafts in one list, by profit after the cut: rows from FA.BestCrafts,
-- each with .prof (the module). Second value: how many professions had recipes to read.
-- sortBy "return": best return on the materials first (crafts with free materials have no return
-- and go after the rest); otherwise most profit first.
function FA.MarketRows(sortBy)
  local out, read = {}, 0
  local mode = sortBy == "return" and "return" or "profit"
  for _, p in ipairs(market) do
    local ok, recs = pcall(p.recipes)
    if ok and recs then
      read = read + 1
      for _, row in ipairs(FA.BestCrafts(recs, nil, mode)) do
        row.prof = p
        out[#out + 1] = row
      end
    end
  end
  table.sort(out, function(a, b)
    if mode == "return" and a.ret ~= b.ret then return (a.ret or -1e9) > (b.ret or -1e9) end
    if a.profit ~= b.profit then return a.profit > b.profit end
    return (a.r.name or "") < (b.r.name or "")
  end)
  return out, read
end

-- Where Best crafts' prices come from, for the line at the top of the tab.
function FA.PriceSourceLines()
  local n = 0
  for _ in pairs(Store()) do n = n + 1 end
  local A = _G.Auctionator
  if type(A) == "table" and A.API then
    local sv = _G.AUCTIONATOR_SAVEDVARS
    local last = type(sv) == "table" and tonumber(sv.TimeOfLastBrowseScan)
    local when = last and FA.AgeText(math.floor((time() - last) / 86400)) or "not yet"
    -- Auctionator shares one price list across your characters: a scan on any of them updates it
    return { GRAY_LINE("Prices: Auctionator, full scan " .. when .. "  (scan again on any character to update prices)") }
  end
  return { GRAY_LINE(("Prices from your own Auction House visits · %d items, some may be old"):format(n)),
    GRAY_LINE("Works best with Auctionator: one scan prices the whole Auction House.") }
end

---------------------------------------------------------------- Auction House search box
-- Types the name in. Never presses Search: you do.
function FA.AuctionHouseOpen()
  return (AuctionHouseFrame and AuctionHouseFrame:IsShown()) or (AuctionFrame and AuctionFrame:IsShown()) or false
end
function FA.SearchAH(name)
  if not name or name == "" then return false end
  local box
  if AuctionHouseFrame and AuctionHouseFrame:IsShown() then
    box = AuctionHouseFrame.SearchBar and AuctionHouseFrame.SearchBar.SearchBox
  elseif AuctionFrame and AuctionFrame:IsShown() then
    box = BrowseName
  end
  if not (box and box.SetText) then return false end
  box:SetText(name)
  if box.SetFocus then box:SetFocus() end
  return true
end
