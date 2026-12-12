-- Copyright (c) 2026 ForeverArtisan. All rights reserved.
-- ForeverArtisan: Fishing: session stats (catches, skill-ups and gold per hour), day and night fish,
-- fishing pool alerts (with pool spots remembered per zone) and rare catch alerts.
local _, ns = ...
if not ns or not ns.DB then return end
local FA = ForeverArtisan
local GOLD, GRAY, GREEN = FA.GOLD or "|cffd4a94e", FA.GRAY or "|cff9d9d9d", FA.GREEN or "|cff40ff40"

local function S() local db = ns.DB(); return db and db.settings or {} end
-- pool and rare catch alerts: on unless turned off (Fishing tab checkbox)
function ns.AlertsOn() return S().alerts ~= false end

local function Info(id)
  local f = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  if f then return f(id) end
end
local function Instant(id)
  local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if f then return f(id) end
end
local function Money(c) return FA.Money and FA.Money(c) or (tostring(c) .. "c") end
-- on the Master channel: while the pole is on, splashes are turned up to full, and an alert on the
-- sound effects channel gets lost in them
local function Sound(kind, fallback)
  if S().alertSound == false then return end -- "Alert sound" off: banner and chat line only (0.9.49)
  local k = SOUNDKIT and SOUNDKIT[kind]
  pcall(PlaySound, k or fallback, "Master")
end

---------------------------------------------------------------- the alert banner
-- Its own banner, not the yellow "bobber out of reach" line: higher up, with an icon and its own color
-- (blue for a pool, the item's quality color for a rare catch), and casting again doesn't clear it.
local alertFrame
function ns.Alert(text, icon, r, g, b)
  if not alertFrame then
    alertFrame = CreateFrame("Frame", "ForeverArtisanFishingAlert", UIParent)
    alertFrame:SetSize(640, 44)
    alertFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 230)
    alertFrame:SetFrameStrata("HIGH")
    alertFrame:EnableMouse(false)
    alertFrame.text = alertFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    alertFrame.text:SetPoint("CENTER", 18, 0)
    alertFrame.icon = alertFrame:CreateTexture(nil, "OVERLAY")
    alertFrame.icon:SetSize(36, 36)
    alertFrame.icon:SetPoint("RIGHT", alertFrame.text, "LEFT", -8, 0)
  end
  alertFrame.text:SetText(text)
  alertFrame.text:SetTextColor(r or 1, g or 1, b or 1)
  alertFrame.icon:SetTexture(icon or 136245)
  alertFrame:SetAlpha(1)
  alertFrame:Show()
  alertFrame.until_ = GetTime() + 6
  alertFrame:SetScript("OnUpdate", function(self)
    local left = self.until_ - GetTime()
    if left <= 0 then self:Hide(); self:SetScript("OnUpdate", nil)
    elseif left < 1.5 then self:SetAlpha(left / 1.5) end
  end)
end

---------------------------------------------------------------- fish getting away
-- A warning when fish keep getting away at a spot (0.9.61): 3 of your last 10 casts there, counted from
-- the game's own "got away" message, so there are no guessed skill numbers per zone. Fish only get away
-- when your skill is low for the water, so the fix is more skill: a stronger lure. Once per spot per
-- session, with the pool and rare catch alerts.
local AWAY_LAST, AWAY_WARN = 10, 3
local away = {} -- [zone / sub] = { log = { true = got away, false = caught }, warned }
function ns.CastResult(key, escaped)
  if not key then return end
  local a = away[key]
  if not a then a = { log = {} }; away[key] = a end
  local log = a.log
  log[#log + 1] = escaped and true or false
  if #log > AWAY_LAST then table.remove(log, 1) end
  if not escaped or a.warned or not ns.AlertsOn() then return end
  local n = 0
  for _, v in ipairs(log) do if v then n = n + 1 end end
  if n < AWAY_WARN then return end
  a.warned = true
  local total = ns.SkillTotalText and ns.SkillTotalText()
  local msg = ("Fish are getting away here: %d of your last %d casts.%s A stronger lure will help."):format(
    n, #log, total and (" Your Fishing is " .. total .. ", low for this water.") or "")
  if ns.say then ns.say(msg) end
  ns.Alert("Fish are getting away here", nil, 1, 0.82, 0)
  Sound("RAID_WARNING", 8959)
  return true
end
function ns.AwayCount(key)
  local a, n = away[key], 0
  for _, v in ipairs(a and a.log or {}) do if v then n = n + 1 end end
  return n, a and #a.log or 0, a and a.warned or false
end
function ns.ResetAway() for k in pairs(away) do away[k] = nil end end

---------------------------------------------------------------- session stats
-- what one of an item is worth to you. Follows "Sell at the Auction House" / "Sell to a vendor" (Best
-- crafts and the Market tab, 0.9.61): vendor = the vendor price; AH = the Auction House after its 5%
-- cut, or the vendor price when that pays more (you'd vendor it then).
function ns.CatchValue(id)
  local vend = select(11, Info(id))
  if FA.VendorOnly and FA.VendorOnly() then return (vend and vend > 0) and vend or nil end
  local ah = FA.AHPrice and FA.AHPrice(id)
  local best = math.max(ah and math.floor(ah * 0.95) or 0, vend or 0)
  return best > 0 and best or nil
end

-- Trunks, crates and locked chests you fish up are worth what's inside, not their own price (0.9.61;
-- Kerry: "I got trunks too? How are those valued?"). They wait as "not opened yet"; opening one adds
-- its gold and items to the session. Known fishing containers, plus anything the game calls openable.
local TRUNKS = { [6351] = true, [6352] = true, [6353] = true, [6354] = true, [6355] = true, [6356] = true,
  [6357] = true, [13874] = true, [13875] = true, [13918] = true, [20708] = true, [21113] = true,
  [21150] = true, [21228] = true }
local trunkCache = {}
function ns.IsTrunk(id)
  id = tonumber(id)
  if not id then return false end
  if TRUNKS[id] then return true end
  if trunkCache[id] ~= nil then return trunkCache[id] end
  local yes = false
  local get = C_TooltipInfo and C_TooltipInfo.GetItemByID
  if get then
    local ok, data = pcall(get, id)
    for _, l in ipairs(ok and data and data.lines or {}) do
      local t = l.leftText
      if type(t) == "string" and ((ITEM_OPENABLE and t == ITEM_OPENABLE) or (LOCKED and t == LOCKED)) then yes = true end
    end
    trunkCache[id] = yes
  end
  return yes
end

local function AddValue(entry)
  local ses = ns.session
  if not ses then return end
  ses.value = ses.value or 0
  ses.unpriced = ses.unpriced or 0
  ses.trunks = ses.trunks or {}
  ses.started = ses.started or GetTime()
  for _, it in ipairs((entry and entry.items) or {}) do
    if ns.IsTrunk(it.id) then
      ses.trunks[it.id] = (ses.trunks[it.id] or 0) + (it.n or 1)
    else
      local v = ns.CatchValue(it.id)
      if v then ses.value = ses.value + v * (it.n or 1) else ses.unpriced = ses.unpriced + (it.n or 1) end
    end
  end
end
ns.AddValue = AddValue

-- trunks caught this session and not opened yet
function ns.TrunksWaiting()
  local n = 0
  for _, c in pairs((ns.session and ns.session.trunks) or {}) do n = n + c end
  return n
end

-- Opening one: the loot window shows what's inside. When it closes and one of this session's trunks is
-- gone from your bags, what you took (gold, and items at their worth) goes on the session.
local pending
local function BagCount(id) return (ns.ItemCount and ns.ItemCount(id)) or 0 end
function ns.TrunkLootOpened()
  local ses = ns.session
  pending = nil
  if not (ses and ses.trunks and next(ses.trunks)) then return end
  if IsFishingLoot and IsFishingLoot() then return end
  local p = { money = GetMoney and GetMoney() or 0, counts = {}, items = {} }
  for id in pairs(ses.trunks) do p.counts[id] = BagCount(id) end
  for i = 1, (GetNumLootItems and GetNumLootItems() or 0) do
    local link = GetLootSlotLink and GetLootSlotLink(i)
    local id = link and tonumber(link:match("item:(%d+)"))
    local _, _, qty = GetLootSlotInfo(i)
    if id then p.items[#p.items + 1] = { id = id, n = tonumber(qty) or 1 } end
  end
  pending = p
end
function ns.TrunkLootClosed()
  local p, ses = pending, ns.session
  pending = nil
  if not (p and ses and ses.trunks) then return end
  for id, before in pairs(p.counts) do
    if (ses.trunks[id] or 0) > 0 and BagCount(id) < before then
      local got = math.max(0, (GetMoney and GetMoney() or 0) - p.money)
      for _, it in ipairs(p.items) do got = got + (ns.CatchValue(it.id) or 0) * it.n end
      ses.value = (ses.value or 0) + got
      ses.trunks[id] = ses.trunks[id] - 1
      if ses.trunks[id] <= 0 then ses.trunks[id] = nil end
      if ns.OnChange then ns.OnChange() end
      return
    end
  end
end
local tev = CreateFrame("Frame")
pcall(tev.RegisterEvent, tev, "LOOT_OPENED")
pcall(tev.RegisterEvent, tev, "LOOT_CLOSED")
tev:SetScript("OnEvent", function(_, e)
  if e == "LOOT_OPENED" then pcall(ns.TrunkLootOpened)
  elseif C_Timer then C_Timer.After(0.5, function() pcall(ns.TrunkLootClosed) end)
  else pcall(ns.TrunkLootClosed) end
end)
if FA.GuardEvents then FA.GuardEvents(tev) end

-- Gold an hour at each spot, from your catch log at today's prices (0.9.61; Kerry: "where should I fish
-- for profit?"). Time fished = the gaps between catches at that spot, a gap over 5 minutes counting as
-- a break (one cast's worth instead). Trunks are counted, not valued: what's inside varies. A spot needs
-- 10 catches and 10 minutes before it gets a rate.
-- { [key] = { catches, value, mins, perHour or nil, trunks, unpriced } }, key = "zone / sub"
local BREAK, ONE_CAST, MIN_CATCHES, MIN_MINS = 300, 20, 10, 10
function ns.SpotWorth(raw)
  raw = raw or (ns.DB() and ns.DB().raw) or {}
  local by = {}
  for _, e in ipairs(raw) do
    if type(e) == "table" and e.t and e.zone then
      local key = e.zone .. " / " .. (e.sub ~= "" and e.sub or e.zone)
      by[key] = by[key] or {}
      table.insert(by[key], e)
    end
  end
  local memo, out = {}, {}
  local function Worth(id)
    if memo[id] == nil then memo[id] = ns.CatchValue(id) or false end
    return memo[id] or nil
  end
  for key, list in pairs(by) do
    table.sort(list, function(a, b) return a.t < b.t end)
    local r = { catches = #list, value = 0, secs = 0, trunks = 0, unpriced = 0 }
    for i, e in ipairs(list) do
      local gap = i > 1 and (e.t - list[i - 1].t) or ONE_CAST
      r.secs = r.secs + ((gap > 0 and gap <= BREAK) and gap or ONE_CAST)
      for _, it in ipairs(e.items or {}) do
        if ns.IsTrunk(it.id) then r.trunks = r.trunks + (it.n or 1)
        else
          local v = Worth(it.id)
          if v then r.value = r.value + v * (it.n or 1) else r.unpriced = r.unpriced + (it.n or 1) end
        end
      end
    end
    r.mins = r.secs / 60
    if r.catches >= MIN_CATCHES and r.mins >= MIN_MINS then r.perHour = math.floor(r.value * 60 / r.mins) end
    out[key] = r
  end
  return out
end

-- { catches, ups, value, unpriced, mins, perHour = { catches, ups, value } } (perHour after 5 minutes)
function ns.SessionStats()
  local ses = ns.session or {}
  local mins = ses.firstCatch and (GetTime() - ses.firstCatch) / 60 or 0
  local out = { catches = ses.catches or 0, ups = ses.ups or 0, value = ses.value or 0, unpriced = ses.unpriced or 0, mins = mins }
  if mins >= 5 then
    local h = mins / 60
    out.perHour = { catches = math.floor(out.catches / h + 0.5), ups = math.floor(out.ups / h + 0.5), value = math.floor(out.value / h) }
  end
  return out
end

function ns.SessionLine()
  local st = ns.SessionStats()
  if st.catches == 0 then return GRAY .. "This session: no catches yet.|r" end
  local wait = ns.TrunksWaiting()
  local worth = (st.value > 0 and ("worth ~" .. Money(st.value) .. " in all") or (GRAY .. "no prices yet|r"))
    .. (wait > 0 and (GRAY .. (" (+%d trunk%s not opened yet)|r"):format(wait, wait == 1 and "" or "s")) or "")
  if st.perHour then
    return ("This session: %d catches, %s   %s(%d catches, %d skill-ups, ~%s an hour)|r"):format(
      st.catches, worth, GRAY, st.perHour.catches, st.perHour.ups, Money(st.perHour.value))
  end
  return ("This session: %d catches, %s   %s(per hour after 5 minutes)|r"):format(st.catches, worth, GRAY)
end

---------------------------------------------------------------- day and night fish
-- Some fish only bite at certain hours of game time (the clock on the minimap). Known ones from Classic,
-- the rest learned from your catch log: a fish only ever caught at night, in waters you've also fished by day.
local NIGHT_FROM, NIGHT_TO = 18, 6
local KNOWN_TIME = { [13759] = "night", [13760] = "day" } -- Raw Nightfin Snapper, Raw Sunscale Salmon
local function IsNight(h) return h >= NIGHT_FROM or h < NIGHT_TO end
local timeCache, cacheSize = {}, -1

local function LearnTimes()
  local raw = ns.DB() and ns.DB().raw or {}
  if #raw == cacheSize then return end
  cacheSize = #raw
  wipe(timeCache)
  local byItem, byZone = {}, {}
  for _, e in ipairs(raw) do
    local h = e.gt and tonumber(e.gt:match("^(%d+)"))
    if h then
      local zk = (e.zone or "?") .. "/" .. (e.sub or "?")
      local z = byZone[zk] or { night = 0, day = 0 }; byZone[zk] = z
      if IsNight(h) then z.night = z.night + 1 else z.day = z.day + 1 end
      for _, it in ipairs(e.items or {}) do
        local b = byItem[it.id] or { night = 0, day = 0, zones = {} }; byItem[it.id] = b
        if IsNight(h) then b.night = b.night + 1 else b.day = b.day + 1 end
        b.zones[zk] = true
      end
    end
  end
  for id, b in pairs(byItem) do
    local only = (b.day == 0 and b.night >= 6 and "night") or (b.night == 0 and b.day >= 6 and "day") or nil
    if only then
      -- only counts when you also fished those waters at the other time and never caught it then
      local other = 0
      for zk in pairs(b.zones) do other = other + (only == "night" and byZone[zk].day or byZone[zk].night) end
      if other >= 6 then timeCache[id] = only end
    end
  end
end

-- "night", "day" or nil; second value: true when it comes from your own log
function ns.FishTime(id)
  if KNOWN_TIME[id] then return KNOWN_TIME[id], false end
  LearnTimes()
  if timeCache[id] then return timeCache[id], true end
end

function ns.FishTimeTip(id)
  local t, learned = ns.FishTime(id)
  if not t then return nil end
  local h, m = GetGameTime()
  local now = ("%02d:%02d"):format(h, m)
  local open = (t == "night") == IsNight(h)
  return ("Bites at %s only (about %s, game time)%s. Now %s: %s"):format(t,
    t == "night" and "18:00 to 06:00" or "06:00 to 18:00", learned and ", from your catch log" or "", now,
    open and (GREEN .. "biting|r") or (GRAY .. "come back " .. (t == "night" and "after 18:00" or "after 06:00") .. "|r"))
end

---------------------------------------------------------------- pool alerts
-- Fishing pools (schools, wreckage, oil spills) are world objects. When one is in view (the game's soft
-- target picks it up while the pole is on, or you mouse over it) you hear a ping and see its name, once a
-- minute per pool; its spot is remembered for the zone. The sound can be turned off on its own.
local POOL_PATTERNS = { "school$", "swarm$", "wreckage$", "debris$", "oil spill$", "elemental water$", "^school of " }
function ns.IsPoolName(name)
  if type(name) ~= "string" or name == "" then return false end
  local l = name:lower()
  for _, p in ipairs(POOL_PATTERNS) do if l:find(p) then return true end end
  return false
end

local lastPoolAlert = {}
function ns.SeenPool(name)
  if not ns.IsPoolName(name) or (FA.IsSecret and FA.IsSecret(name)) then return end
  local db = ns.DB(); if not db then return end
  local zone, sub, _, x, y = ns.Where()
  local key = (zone or "?") .. " / " .. (sub or "?")
  db.pools = db.pools or {}
  local zp = db.pools[key] or {}; db.pools[key] = zp
  local list = zp[name] or {}; zp[name] = list
  if x and y then
    local near
    for _, s in ipairs(list) do if math.abs(s.x - x) < 1.5 and math.abs(s.y - y) < 1.5 then near = s end end
    if near then near.n = (near.n or 1) + 1; near.t = time()
    elseif #list < 20 then list[#list + 1] = { x = x, y = y, n = 1, t = time() } end
  end
  local now = GetTime()
  if ns.AlertsOn() and now - (lastPoolAlert[name] or -1000) > 60 then
    lastPoolAlert[name] = now
    -- a soft map ping (0.9.49): the ready check sound startled players mid-fishing
    Sound("MAP_PING", 3175)
    ns.Alert("Fishing pool: " .. name, 136245, 0.35, 0.8, 1)
    ns.say(("Fishing pool in view: %s%s|r"):format(GOLD, name))
  end
  return true
end

-- pools seen at a catch-log spot ("Zone / Subzone"): { { name, spots, seen } } most seen first
function ns.PoolsAt(key)
  local db = ns.DB()
  local zp = db and db.pools and db.pools[key]
  local out = {}
  for name, list in pairs(zp or {}) do
    local seen = 0
    for _, s in ipairs(list) do seen = seen + (s.n or 1) end
    out[#out + 1] = { name = name, spots = #list, seen = seen }
  end
  table.sort(out, function(a, b) return a.seen > b.seen end)
  return out
end

local function SoftName()
  if not (UnitExists and UnitExists("softinteract")) then return end
  local n = UnitName and UnitName("softinteract")
  if n and not (FA.IsSecret and FA.IsSecret(n)) then return n end
end

---------------------------------------------------------------- rare catch alerts
local RARE_WORDS = { "chest", "box", "crate", "trunk", "footlocker", "lockbox", "strongbox" }
-- uncommon or better, a quest item, or a chest
function ns.IsRareCatch(id)
  local name, _, quality = Info(id)
  local classID = select(6, Instant(id))
  if quality and quality >= 2 then return true end
  if classID == 12 then return true end
  local l = name and name:lower() or ""
  for _, w in ipairs(RARE_WORDS) do if l:find(w, 1, true) then return true end end
  return false
end

local function RareAlert(entry)
  if not ns.AlertsOn() then return end
  for _, it in ipairs((entry and entry.items) or {}) do
    if ns.IsRareCatch(it.id) then
      local name, _, quality = Info(it.id)
      name = name or ns.ItemName(it.id)
      local c = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
      if not c or quality < 2 then c = { r = 0.1, g = 1, b = 0.1 } end
      Sound("UI_EPICLOOT_TOAST", 31578)
      ns.Alert("Rare catch: " .. name, select(5, Instant(it.id)), c.r, c.g, c.b)
      return true
    end
  end
end

---------------------------------------------------------------- fishing buff reminder (0.9.49)
-- Forever's fish foods make you Well Fed with +Fishing (eat 10 s), and the Shiny Silver Coin (toss it in
-- the water) gives +30. When you start fishing without either and carry one, one chat line names the best
-- one in your bags, at most every 10 minutes. It never eats or uses anything for you. Game data, build 1.60.1.
local BUFF_ITEMS = {
  { 286732, 30 },               -- Shiny Silver Coin
  { 8957, 18 }, { 13930, 18 },  -- Spinefin Halibut, Filet of Redgill
  { 4594, 12 },                 -- Rockscale Cod
  { 4593, 8 },                  -- Bristle Whisker Catfish
  { 5476, 5 },                  -- Fillet of Frenzy
  { 6316, 3 },                  -- Loch Frenzy Delight
}
local BUFF_AURAS = { 1249521, 1321323 }  -- Well Fed (+Fishing), Shiny Silver Coin
local FISH_SPELLS = { [7620] = true, [7731] = true, [7732] = true, [18248] = true }
local BUFF_EVERY = 600

function ns.HasFishingBuff()
  local get = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
  if get then
    for _, id in ipairs(BUFF_AURAS) do
      local ok, a = pcall(get, id)
      if ok and a then return true end
    end
    return false
  end
  if not UnitBuff then return false end
  for i = 1, 40 do
    local ok, name, _, _, _, _, _, _, _, _, sid = pcall(UnitBuff, "player", i)
    if not ok or not name then break end
    for _, id in ipairs(BUFF_AURAS) do if sid == id then return true end end
  end
  return false
end

-- the strongest fishing buff item in your bags: id, bonus (or nil)
function ns.BestFishingBuff()
  for _, b in ipairs(BUFF_ITEMS) do
    if (ns.ItemCount and ns.ItemCount(b[1]) or 0) > 0 then return b[1], b[2] end
  end
end

local lastBuffNote = -1000
function ns.BuffReminder()
  if not ns.AlertsOn() or GetTime() - lastBuffNote < BUFF_EVERY then return end
  if ns.HasFishingBuff() then return end
  local id, bonus = ns.BestFishingBuff()
  if not id then return end
  lastBuffNote = GetTime()
  local name = (ns.ItemName and ns.ItemName(id)) or (id == 286732 and "Shiny Silver Coin") or "fish food"
  ns.say(("No fishing buff: %s %s%s|r for +%d Fishing."):format(
    id == 286732 and "toss your" or "eat", GOLD, name, bonus))
end

local bev = CreateFrame("Frame")
pcall(bev.RegisterUnitEvent, bev, "UNIT_SPELLCAST_CHANNEL_START", "player")
bev:SetScript("OnEvent", function(_, _, unit, _, spellId)
  if unit == "player" and FISH_SPELLS[spellId] then pcall(ns.BuffReminder) end
end)
if FA.GuardEvents then FA.GuardEvents(bev) end

---------------------------------------------------------------- hooks
local baseOnCatch = ns.OnCatch
function ns.OnCatch(entry)
  if baseOnCatch then baseOnCatch(entry) end
  pcall(AddValue, entry)
  pcall(RareAlert, entry)
end

local ev = CreateFrame("Frame")
pcall(ev.RegisterEvent, ev, "PLAYER_SOFT_INTERACT_CHANGED")
ev:SetScript("OnEvent", function()
  local n = SoftName()
  if n then ns.SeenPool(n) end
end)
if FA.GuardEvents then FA.GuardEvents(ev) end

-- mousing over a pool counts too (the game's object tooltip)
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType
   and Enum.TooltipDataType.Object then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Object, function(tt)
    if tt ~= GameTooltip then return end
    local fs = _G[tt:GetName() .. "TextLeft1"]
    local n = fs and fs:GetText()
    if n then pcall(ns.SeenPool, n) end
  end)
end
