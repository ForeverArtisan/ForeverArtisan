-- Copyright (c) 2026 ForeverArtisan. All rights reserved.
-- ForeverArtisan: Trade Contacts: window (/fa contacts) with Search / Contacts / Limited stock tabs
local _, ns = ...
local FA = ForeverArtisan
local GOLD, GRAY, GREEN, YELLOW, RED = FA.GOLD, FA.GRAY, FA.GREEN, FA.YELLOW, FA.RED

ns.DB = ns.DB or function() return ForeverArtisanContactsDB end

local f
local pages, tabs = {}, {}
ns.Pages = pages -- for the test suite
local view = { tab = "search", searchOff = 0, listOff = 0, stockOff = 0, results = {} }

---------------------------------------------------------------- shared style kit (ForeverArtisan Core)
local K = FA.UI.Kit(ns, view)
local Text, Button, Check, Icon, Header = K.Text, K.Button, K.Check, K.Icon, K.Header
local MakeRows, Fill, Wheel = K.MakeRows, K.Fill, K.Wheel
local function S() return ns.DB().settings end

local function ClickToWaypoint(rows)
  for _, r in ipairs(rows) do
    r:SetScript("OnClick", function(self)
      local d = self.data
      if d and d.npc then ns.SetWaypoint(d.npc) end
    end)
  end
end

-- The Contacts tab is your address book: your own contacts and the beta trainers.
-- QuestieDB trainers show in search and Nearest trainer only, so the book stays readable.
local function Book()
  local out = {}
  for _, npc in ipairs(ns.Contacts()) do if not npc.questie then out[#out + 1] = npc end end
  return out
end

local function Counts()
  local v, t, b, q = 0, 0, 0, 0
  for _, npc in ipairs(ns.Contacts()) do
    if npc.k == "place" then -- innkeepers, flight masters, banks: not counted as contacts
    elseif npc.questie then q = q + 1
    elseif npc.seed then b = b + 1 elseif npc.k == "vendor" then v = v + 1 elseif npc.k == "trainer" then t = t + 1 end
  end
  return v, t, b, q
end

---------------------------------------------------------------- page 1: Search
local SEARCH_ROWS, SEARCH_MAX = 15, 28   -- normal height / dragged taller (0.9.49)

-- "350 yd" from a sorted hit; only the Nearest trainer list shows it
local function DistText(h)
  if not h.showDist or not h.dist then return "" end
  if h.dist >= 1e9 then return "other continent  ·  " end
  return ("%d yd  ·  "):format(math.floor(h.dist / 10 + 0.5) * 10)
end
-- seeded trainers (met on the Forever beta, not by you yet) carry a short tag in lists
local function BetaTag(npc) return (npc.seed and "  ·  built-in") or (npc.questie and "  ·  Questie") or "" end

local function SearchData(results)
  local data = {}
  for _, h in ipairs(results or view.results) do
    local npc, it = h.npc, h.item
    if it and it.q then
      -- from Questie's database: a recipe nobody you've met sells (Finder.lua)
      -- a material row reads like your own contacts' rows ("Vendor, Town · Questie"), so the tag fits
      local how = (it.mat and npc) and (npc.n .. ", " .. ns.Where(npc))
        or (it.how == "sold" and npc) and ("Sold by " .. npc.n .. ", " .. ns.Where(npc))
        or (it.how == "drop" and npc) and ("Drops from " .. npc.n .. ", " .. ns.Where(npc))
        or (it.how == "quest" and npc) and ("Quest from " .. npc.n .. ", " .. ns.Where(npc))
        or (it.how == "quest" and it.quest) and ("Quest: " .. it.quest)
        or (it.how == "other") and (RED .. (it.other or "Other faction") .. " only|r" .. GRAY)
        or ("Drops from " .. (it.drops or 0) .. " kinds of mobs")
      data[#data + 1] = { id = it.id, icon = it.id and Icon(it.id) or 134939, npc = npc, how = it.how,
        left = it.n, right = GRAY .. how .. "  ·  Questie|r", tail = "",
        tipFn = function()
          local lines = { (it.mat and "Sold by " or "") .. how .. (npc and npc.x and ("  (%.1f, %.1f)"):format(npc.x, npc.y) or "") }
          if it.how == "quest" and it.quest then lines[#lines + 1] = "Quest: " .. it.quest
          elseif it.quest then lines[#lines + 1] = "Also a quest reward: " .. it.quest end
          if it.how == "other" then
            lines[#lines + 1] = "Only " .. (it.other or "the other faction") .. " vendors or quests give it. Look for it on the Auction House."
          elseif not npc then
            lines[#lines + 1] = "No location in Questie's database for this one."
          end
          lines[#lines + 1] = GRAY .. (it.mat and "From Questie's database: a vendor you haven't met yet. Talk to them to save their prices."
            or "From Questie's database. You haven't met anyone who sells it.") .. "|r"
          return table.concat(lines, "\n")
        end }
    elseif it then
      -- a recipe a trainer teaches says so: "learn at Cooking 125" (Kerry, Nov 22)
      data[#data + 1] = { id = it.id, icon = it.id and Icon(it.id) or (it.train and 136235 or 134400), npc = npc, train = it.train,
        left = it.n .. (it.sk and (GRAY .. (it.train and "  learn at " or "  ") .. it.sk .. "|r") or ""),
        right = GRAY .. npc.n .. ", " .. ns.Where(npc) .. ns.AgeTag(npc, true) .. BetaTag(npc) .. "|r",
        tail = ns.Money(it),
        tipFn = function() return npc.n .. (npc.t and (" <" .. npc.t .. ">") or "") .. "\n" .. ns.DetailText(npc, it) end }
    elseif npc.seenOnly then
      data[#data + 1] = { icon = 134400, npc = npc, tipTitle = npc.n,
        left = GOLD .. npc.n .. "|r" .. (npc.t and (GRAY .. " <" .. npc.t .. ">|r") or ""),
        right = GRAY .. DistText(h) .. ns.Where(npc) .. "  ·  seen, talk to save|r",
        tip = ns.Where(npc) .. (npc.x and ("  (%.1f, %.1f)"):format(npc.x, npc.y) or "")
          .. "\nYou've passed this NPC but haven't talked to them yet.\n|cff80c0ffClick for a waypoint|r" }
    else
      data[#data + 1] = { icon = npc.k == "trainer" and 136235 or (npc.k == "place" and 136458) or 133784, npc = npc, tipTitle = npc.n, trainer = npc.k == "trainer", place = npc.place,
        left = GOLD .. npc.n .. "|r" .. (npc.t and (GRAY .. " <" .. npc.t .. ">|r") or ""),
        right = GRAY .. DistText(h) .. ns.Where(npc) .. ns.AgeTag(npc)
          .. (h.trains and ("  ·  trains " .. h.trains) or "")
          .. (h.ranks and ("  ·  " .. table.concat((function()
                local w = {} for _, r in ipairs(h.ranks) do w[#w + 1] = ns.RankWord(r) or r end return w end)(), ", ")) or "")
          .. (npc.k == "service" and "  ·  visited, no list yet" or "") .. BetaTag(npc) .. "|r",
        tipFn = function() return ns.DetailText(npc) end }
    end
  end
  return data
end

local function RunSearch()
  local p = pages.search
  local q = p.box:GetText() or ""
  view.hidden, view.hiddenName = 0, nil
  view.nearestLabel = nil
  if view.onlyNew then
    if q:match("^%s*$") then
      view.results = ns.Unvisited()
    else
      view.results = {}
      for _, h in ipairs(ns.Search(q)) do
        if h.seen then view.results[#view.results + 1] = h
        else
          -- keep count of what the checkbox hid, so an empty list can say why
          view.hidden = view.hidden + 1
          view.hiddenName = view.hiddenName or (h.npc and h.npc.n)
        end
      end
    end
  else
    view.results = ns.Search(q)
  end
  view.searchOff = 0
  ns.OnChange()
end

local function BuildSearchPage(p)
  p.box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
  p.box:SetSize(420, 22); p.box:SetPoint("TOPLEFT", 24, -4)
  p.box:SetAutoFocus(false)
  p.box:SetScript("OnTextChanged", function(_, user) if user then RunSearch() end end)
  p.box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  p.box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  p.status = Text(p, "GameFontHighlightSmall", "TOPLEFT", 20, -32); p.status:SetWidth(430)
  p.all = MakeRows(p, SEARCH_MAX, -50, false)
  p.rows = K.Visible(p.all, SEARCH_ROWS)
  ClickToWaypoint(p.all)
  p.checks = {
    K.Check(p, "Only not visited", 250, -414, function() return view.onlyNew end, function(v) view.onlyNew = v; RunSearch() end),
  }
  -- noting NPCs as you pass has no switch; it needs the game's friendly NPC nameplates, so say when they're off
  p.town = CreateFrame("Frame", nil, p)
  p.town:SetPoint("TOPLEFT", 16, -414); p.town:SetSize(228, 26)
  FA.UI.Tip(p.town, function() ns.ScoutTip(GameTooltip) end)
  p.townText = Text(p.town, "GameFontHighlightSmall", "LEFT", 4, 0, p.town, "LEFT"); p.townText:SetWidth(222)
  p.platesBtn = Button(p.town, "Turn on nameplates", 128, function()
    if FA.TurnOnFriendlyPlates then FA.TurnOnFriendlyPlates() end
    RunSearch()
  end)
  p.platesBtn:SetPoint("LEFT", p.town, "LEFT", 0, 0)
  FA.UI.Tip(p.platesBtn, function() ns.ScoutTip(GameTooltip) end)
  FA.UI.Tip(p.checks[1], function()
    GameTooltip:AddLine("Only not visited")
    GameTooltip:AddLine("Lists crafting NPCs you've passed but never talked to, nearest first. Talk to each one to save what it sells or trains.", 1, 1, 1, true)
  end)
  local help = Text(p, "GameFontDisableSmall", "BOTTOMLEFT", 20, 18, p, "BOTTOMLEFT"); help:SetWidth(430)
  help:SetText("Search items, recipes, vendors, towns or a profession. Click a row for a waypoint. Hover a checkbox to see what it does.")
  p.help = help
  p.under = { { p.checks[1], 250, -414 }, { p.town, 16, -414 } }
  Wheel(p, "searchOff", function() return #view.results - #p.rows end)
end

local function RefreshSearchPage(p)
  local data = SearchData()
  view.searchOff = math.min(view.searchOff, math.max(0, #data - #p.rows))
  Fill(p.rows, data, view.searchOff)
  for _, c in ipairs(p.checks) do c:Sync() end
  local platesOn = ns.ScoutOn()
  p.platesBtn:SetShown(not platesOn)
  p.townText:ClearAllPoints()
  if platesOn then
    p.townText:SetPoint("LEFT", p.town, "LEFT", 4, 0); p.townText:SetWidth(222)
    p.townText:SetText(GRAY .. "Crafting NPCs you pass are noted.|r")
  else
    p.townText:SetPoint("LEFT", p.platesBtn, "RIGHT", 6, 0); p.townText:SetWidth(94)
    p.townText:SetText(YELLOW .. "NPCs you pass aren't noted.|r")
  end
  local v, t, b, nq = Counts()
  local q = p.box:GetText() or ""
  local hid = view.hidden or 0
  -- under a trainer list, without Questie: say how to see every trainer (only here, only then)
  local qs = ns.QuestieStatus and ns.QuestieStatus()
  if p.help then
    p.help:SetText((view.nearestLabel and qs == "missing")
      and (YELLOW .. "Only trainers you've met or from the built-in list. With Questie installed, every profession trainer in the game shows here.|r")
      or "Search items, recipes, vendors, towns or a profession. Click a row for a waypoint. Hover a checkbox to see what it does.")
  end
  if view.nearestLabel then
    p.status:SetText(view.nearestLabel .. GRAY .. "  Click one for a waypoint.|r")
  elseif view.onlyNew and hid > 0 and #data == 0 then
    -- the search found someone, the checkbox hid them: say so instead of "nobody"
    p.status:SetText(YELLOW .. (hid == 1 and ((view.hiddenName or "1 NPC") .. " matches, but you've already visited.")
      or (hid .. " NPCs match, but you've already visited them.")) .. " Untick 'Only not visited' to see.|r")
  elseif view.onlyNew and hid > 0 then
    p.status:SetText(("%d not visited yet  " .. GRAY .. "(%d visited hidden. Untick 'Only not visited' to see all.)|r"):format(#data, hid))
  elseif view.onlyNew and q ~= "" and #data == 0 then
    p.status:SetText(GRAY .. "Nothing matches among the NPCs you've met or passed.|r")
  elseif view.onlyNew then
    p.status:SetText(#data == 0 and (GRAY .. "Nobody left to visit. Ride through a town and crafting NPCs you pass show up here.|r")
      or ("%d crafting NPC%s you've passed but not talked to, nearest first"):format(#data, #data == 1 and "" or "s"))
  elseif v + t + b + nq == 0 then
    p.status:SetText(YELLOW .. "No contacts yet. Talk to a crafting vendor or profession trainer and they show up here.|r")
  elseif q == "" then
    local extra = {}
    if b > 0 then extra[#extra + 1] = b .. " from the built-in list" end
    if nq > 0 then extra[#extra + 1] = nq .. " from Questie" end
    p.status:SetText(("%d vendors and %d trainers you've met%s. Type to search."):format(v, t,
      #extra > 0 and (", plus trainers: " .. table.concat(extra, ", ")) or ""))
  elseif #data == 0 then
    p.status:SetText(GRAY .. "Nothing matches among the NPCs you've met or passed. For a recipe, try the Recipe book search in that profession.|r")
  else
    p.status:SetText(("%d result%s"):format(#data, #data == 1 and "" or "s"))
  end
end

---------------------------------------------------------------- page 2: Contacts
-- Grouped by town, with a Zone picker and a Trade picker so the list stays short.
local LIST_ROWS, LIST_MAX = 14, 27

-- Which tradeskills an NPC is for, read from their title. Order is the picker's order.
local TRADES = {
  { "Alchemy", { "alchem", "herbalis" } },
  { "Blacksmithing", { "blacksmith", "armorsmith", "weaponsmith" } },
  { "Cooking", { "cook", "chef", "butcher" } },
  { "Enchanting", { "enchant" } },
  { "Engineering", { "engineer", "tinker" } },
  { "First Aid", { "first aid", "medic", "physician", "bandage" } },
  { "Fishing", { "fish", "tackle" } },
  { "Herbalism", { "herbalis" } },
  { "Leatherworking", { "leather", "tanner" } },
  { "Mining", { "mining", "miner" } },
  { "Skinning", { "skinn" } },
  { "Tailoring", { "tailor", "fabric", "cloth" } },
}
local GOODS = "Trade & general goods" -- supply vendors who sell to every trade (thread, vials, salt, spices)
local OTHER = "Other"

local function TradesOf(npc)
  local t = (npc.t or ""):lower()
  local out = {}
  for _, tr in ipairs(TRADES) do
    for _, w in ipairs(tr[2]) do if t:find(w, 1, true) then out[tr[1]] = true; break end end
  end
  -- a trainer with no job title (some Forever NPCs, like Cook Torka): what they teach says the trade.
  -- Their skill requirements read "Cooking 50", so the most common profession there wins.
  if not next(out) and npc.k == "trainer" then
    local count, best, bestN = {}, nil, 0
    for _, it in ipairs(npc.items or {}) do
      local prof = type(it.sk) == "string" and it.sk:match("^(.-)%s+%d+$")
      if prof then
        for _, tr in ipairs(TRADES) do
          if tr[1] == prof then
            count[prof] = (count[prof] or 0) + 1
            if count[prof] > bestN then best, bestN = prof, count[prof] end
          end
        end
      end
    end
    if best then out[best] = true end
  end
  if not next(out) then
    if t:find("suppl", 1, true) or t:find("goods", 1, true) or t:find("sundries", 1, true) or t:find("reagent", 1, true)
      or t:find("provision", 1, true) or t:find("import", 1, true) or t:find("wares", 1, true) then
      out[GOODS] = true
    else
      out[OTHER] = true
    end
  end
  return out
end

-- "crafting" (default) hides innkeepers, class and riding trainers and the like; "class" is class trainers only;
-- "all" shows everyone.
local function PassesTrade(npc, trade)
  if trade == "all" then return true end
  if trade == "class" then return ns.ClassTrainer ~= nil and ns.ClassTrainer(npc.t) ~= nil end
  if ns.IsIgnored and ns.IsIgnored(npc.t) then return false end
  if trade == "crafting" or not trade then return true end
  return TradesOf(npc)[trade] == true
end

local function ListFilters()
  local st = S()
  return st.listZone or "all", st.listTrade or "crafting"
end

local function ListData()
  local zone, trade = ListFilters()
  local here = GetRealZoneText and GetRealZoneText()
  if zone == "here" then zone = here or "all" end
  local list = {}
  for _, npc in ipairs(Book()) do
    if (zone == "all" or npc.z == zone) and PassesTrade(npc, trade) then list[#list + 1] = npc end
  end
  table.sort(list, function(a, b)
    if (a.z or "") ~= (b.z or "") then return (a.z or "") < (b.z or "") end
    if ns.Where(a) ~= ns.Where(b) then return ns.Where(a) < ns.Where(b) end
    return a.n < b.n
  end)
  -- count per town for the headers
  local per = {}
  for _, npc in ipairs(list) do local g = (npc.z or "?") .. "|" .. ns.Where(npc); per[g] = (per[g] or 0) + 1 end
  view.collapsed = view.collapsed or {}
  local data, lastGroup = {}, nil
  for _, npc in ipairs(list) do
    local g = (npc.z or "?") .. "|" .. ns.Where(npc)
    if g ~= lastGroup then
      lastGroup = g
      local shut = view.collapsed[g]
      local town, z = ns.Where(npc), npc.z
      data[#data + 1] = { header = g, noIcon = true,
        left = GOLD .. (shut and "+ " or "- ") .. town .. "|r" .. ((z and z ~= town) and (GRAY .. "  " .. z .. "|r") or ""),
        right = GRAY .. per[g] .. (shut and "  (click to open)" or "") .. "|r" }
    end
    if not view.collapsed[g] then
      local what = (npc.k == "service" and "visited, no list yet")
        or (npc.k == "trainer" and ("%d skills"):format(#npc.items)) or ("%d items"):format(#npc.items)
      local status = (npc.age >= ns.HIDE_AFTER) and "  ·  |cffff4040hidden|r" or ""
      local dim = npc.age > 0 or npc.seed
      local name = (dim and GRAY or "") .. npc.n .. (dim and "|r" or "")
      data[#data + 1] = { icon = npc.k == "trainer" and 136235 or 133784, npc = npc, tipTitle = npc.n, trainer = npc.k == "trainer",
        left = name .. (npc.t and (GRAY .. " <" .. npc.t .. ">|r") or ""),
        right = GRAY .. what .. BetaTag(npc) .. "|r" .. status,
        tipFn = function() return ns.DetailText(npc) .. (npc.age > 0 and "\n|cffff9020Not seen since a game update.|r" or "")
          .. (npc.seed and "\n|cff9d9d9dRight-click twice to hide this trainer.|r" or "\n|cff9d9d9dRight-click twice to forget this contact.|r") end }
    end
  end
  return data, #list
end

-- A button that opens a small list of choices under it (no Blizzard dropdown needed).
local openMenu
-- menu arrows on picker buttons (the game's own arrow art, not a letter v)
local ARROW_DOWN = "|TInterface\\Buttons\\Arrow-Down-Up:14:14:0:-3|t"
local ARROW_UP = "|TInterface\\Buttons\\Arrow-Up-Up:14:14:0:3|t"

local function Picker(p, x, w, label, options, get, set, menuW)
  local mw = menuW or w -- the menu can be wider than its button
  local b = Button(p, "", w, nil)
  b:SetPoint("TOPLEFT", x, -2)
  local menu = CreateFrame("Frame", nil, p)
  menu:SetFrameStrata("FULLSCREEN_DIALOG")
  menu:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -2) -- same width as the button, so it never pokes out of the window
  local edge = menu:CreateTexture(nil, "BACKGROUND"); edge:SetAllPoints(); edge:SetColorTexture(0.45, 0.38, 0.2, 1)
  local bg = menu:CreateTexture(nil, "BORDER"); bg:SetPoint("TOPLEFT", 1, -1); bg:SetPoint("BOTTOMRIGHT", -1, 1)
  bg:SetColorTexture(0.06, 0.06, 0.06, 1)
  menu:EnableMouse(true)
  menu:Hide()
  menu.items = {}
  local function Rebuild()
    local opts = options()
    for i, o in ipairs(opts) do
      local it = menu.items[i]
      if not it then
        it = CreateFrame("Button", nil, menu)
        it:SetSize(mw - 8, 18)
        it:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 18)
        it:SetHighlightTexture(FA.UI.HIGHLIGHT, "ADD")
        it.text = Text(it, "GameFontHighlightSmall", "LEFT", 4, 0, it, "LEFT"); it.text:SetWidth(mw - 16); it.text:SetWordWrap(false)
        menu.items[i] = it
      end
      it.text:SetText((o.value == get() and GOLD or "") .. o.text .. (o.value == get() and "|r" or ""))
      it:SetScript("OnClick", function() set(o.value); menu:Hide() end)
      it:Show()
    end
    for i = #opts + 1, #menu.items do menu.items[i]:Hide() end
    menu:SetSize(mw, #opts * 18 + 8)
  end
  b:SetScript("OnClick", function()
    if menu:IsShown() then menu:Hide(); return end
    if openMenu and openMenu ~= menu then openMenu:Hide() end
    Rebuild(); menu:Show(); openMenu = menu
  end)
  p:HookScript("OnHide", function() menu:Hide() end)
  b.menu = menu
  b.Sync = function()
    local cur, text = get(), nil
    for _, o in ipairs(options()) do if o.value == cur then text = o.short or o.text end end
    -- the pick can drop out of the list when the other picker narrows it; still name it
    text = text or ({ here = "Where I am", crafting = "All crafting", [GOODS] = "Trade goods" })[cur]
      or (cur == "all" and (label == "Zone" and "All zones" or "Everyone")) or cur
    b:SetText(label .. ": " .. text .. "  " .. ARROW_DOWN)
  end
  return b
end

-- Counts in each picker follow the other picker: with Trade = Leatherworking, the zone list counts leatherworkers.
local function ZoneOptions()
  local n, total = {}, 0
  local _, trade = ListFilters()
  for _, npc in ipairs(Book()) do
    if npc.z and PassesTrade(npc, trade) then n[npc.z] = (n[npc.z] or 0) + 1; total = total + 1 end
  end
  local here = GetRealZoneText and GetRealZoneText()
  local opts = { { value = "all", text = "All zones (" .. total .. ")", short = "All zones" } }
  if here and n[here] then opts[#opts + 1] = { value = "here", text = "Where I am (" .. here .. ")", short = "Where I am" } end
  local zs = {}
  for z in pairs(n) do zs[#zs + 1] = z end
  table.sort(zs)
  for _, z in ipairs(zs) do opts[#opts + 1] = { value = z, text = z .. " (" .. n[z] .. ")", short = z } end
  return opts
end

local function TradeOptions()
  local n, crafting, everyone, classes = {}, 0, 0, 0
  local zone = ListFilters()
  if zone == "here" then zone = (GetRealZoneText and GetRealZoneText()) or "all" end
  for _, npc in ipairs(Book()) do
    local inZone = zone == "all" or npc.z == zone
    if inZone then everyone = everyone + 1 end
    if inZone and ns.ClassTrainer and ns.ClassTrainer(npc.t) then classes = classes + 1 end
    if inZone and not (ns.IsIgnored and ns.IsIgnored(npc.t)) then
      crafting = crafting + 1
      for tr in pairs(TradesOf(npc)) do n[tr] = (n[tr] or 0) + 1 end
    end
  end
  local opts = { { value = "crafting", text = "All crafting (" .. crafting .. ")", short = "All crafting" } }
  for _, tr in ipairs(TRADES) do
    if n[tr[1]] then opts[#opts + 1] = { value = tr[1], text = tr[1] .. " (" .. n[tr[1]] .. ")", short = tr[1] } end
  end
  if n[GOODS] then opts[#opts + 1] = { value = GOODS, text = GOODS .. " (" .. n[GOODS] .. ")", short = "Trade goods" } end
  if n[OTHER] then opts[#opts + 1] = { value = OTHER, text = OTHER .. " (" .. n[OTHER] .. ")", short = OTHER } end
  opts[#opts + 1] = { value = "class", text = "Class trainers (" .. classes .. ")", short = "Class trainers" }
  opts[#opts + 1] = { value = "all", text = "Everyone, incl. innkeepers (" .. everyone .. ")", short = "Everyone" }
  return opts
end

---------------------------------------------------------------- nearest trainer (Search tab)
-- One click: a waypoint to the closest trainer you've met (or passed) for your class or a profession.
-- Only trainers from your own play; the menu lists only what you've found.
local NOT_TRAINER = { "suppl", "vendor", "merchant", "goods", "wares", "reagent", "provision", "sundries",
  "butcher", "tackle", "import", "fabric", "quartermaster" }
local TRAINER_WORDS = { Alchemy = { "alchem" } } -- herbalism trainers aren't alchemy trainers

local function LooksLikeTrainer(npc)
  if npc.k == "trainer" then return true end
  if npc.k == "vendor" or npc.k == "place" then return false end
  local t = (npc.t or ""):lower()
  if t == "" then return false end
  for _, w in ipairs(NOT_TRAINER) do if t:find(w, 1, true) then return false end end
  return true
end

local function TeachesTrade(npc, trade)
  local words = TRAINER_WORDS[trade]
  if not words then return TradesOf(npc)[trade] == true end
  local t = (npc.t or ""):lower()
  for _, w in ipairs(words) do if t:find(w, 1, true) then return true end end
  return false
end

local function MyClass() return UnitClass and UnitClass("player") end

local function TrainerHits(kind)
  local hits, mine = {}, MyClass()
  -- trainers you met before recent game updates still count: a trainer rarely moves, and the row
  -- says "(last seen Oct 2)". Hiding them left whole towns out of the list during the beta.
  local function consider(npc, seen)
    local cls = ns.ClassTrainer and ns.ClassTrainer(npc.t)
    local ok
    if kind == "class" then ok = cls ~= nil and mine ~= nil and cls == mine:lower()
    else ok = not cls and LooksLikeTrainer(npc) and TeachesTrade(npc, kind) end
    if ok then hits[#hits + 1] = { npc = npc, seen = seen or nil } end
  end
  for _, npc in ipairs(ns.Contacts()) do consider(npc) end
  for _, h in ipairs(ns.Unvisited and ns.Unvisited() or {}) do if not (h.npc.seed or h.npc.questie) then consider(h.npc, true) end end
  return ns.SortHits and ns.SortHits(hits) or hits
end

local function NearestOptions()
  local opts, mine = {}, MyClass()
  -- each line names the closest one, so you can see where you'd go before you click
  local function add(value, label)
    local hits = TrainerHits(value)
    local h = hits[1]
    if not h then return end
    opts[#opts + 1] = { value = value, text = label .. " trainer: " .. GOLD .. h.npc.n .. "|r" .. GRAY .. ", " .. ns.Where(h.npc)
      .. (h.npc.seed and " (built-in)" or h.npc.questie and " (Questie)" or h.seen and " (seen)" or "") .. (#hits > 1 and ("  +" .. (#hits - 1)) or "") .. "|r" }
  end
  if mine then add("class", mine) end
  for _, tr in ipairs(TRADES) do add(tr[1], tr[1]) end
  if #opts == 0 then opts[1] = { value = "none", text = "No trainers met yet. Keep exploring." } end
  return opts
end

-- Lists every trainer of that kind you've met or passed, nearest first with distance; you pick one.
local function GoNearest(kind)
  if kind == "none" then return end
  local hits = TrainerHits(kind)
  if #hits == 0 then return end
  for _, h in ipairs(hits) do h.showDist = true end
  local label = kind == "class" and (MyClass() or "Class") or kind
  pages.search.box:SetText("")
  view.results, view.searchOff = hits, 0
  view.nearestLabel = ("%s trainers, nearest first."):format(label)
  ns.OnChange()
end
ns.NearestTrainerHits, ns.NearestOptions, ns.GoNearest = TrainerHits, NearestOptions, GoNearest
ns.ContactCounts = Counts -- vendors met, trainers met, beta trainers, Questie trainers

local function AddNearest(p)
  local b = Picker(p, 16, 200, "Nearest trainer", NearestOptions, function() return nil end, GoNearest, 420)
  b:ClearAllPoints(); b:SetPoint("TOPLEFT", 16, -442)
  b.menu:ClearAllPoints(); b.menu:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 0, 2) -- opens upward
  b.Sync = function() b:SetText("Nearest trainer  " .. ARROW_UP) end -- its menu opens upward
  b.Sync()
  FA.UI.Tip(b, function()
    GameTooltip:AddLine("Nearest trainer")
    GameTooltip:AddLine("Pick your class or a profession for a waypoint to the closest trainer: ones you've met or passed, the built-in list, and Questie's when it's installed.", 1, 1, 1, true)
  end)
  p.nearest = b
  p.under = p.under or {}
  p.under[#p.under + 1] = { b, 16, -442 }
end

local function BuildListPage(p)
  p.zonePick = Picker(p, 16, 210, "Zone", ZoneOptions,
    function() return (ListFilters()) end, function(v) S().listZone = v; view.listOff = 0; ns.OnChange() end)
  p.tradePick = Picker(p, 234, 220, "Trade", TradeOptions,
    function() local _, t = ListFilters(); return t end, function(v) S().listTrade = v; view.listOff = 0; ns.OnChange() end)
  p.all = MakeRows(p, LIST_MAX, -32, false)
  p.rows = K.Visible(p.all, LIST_ROWS)
  -- town header: click to fold. NPC row: left-click waypoint, right-click twice (within 3 seconds) to forget.
  for _, r in ipairs(p.all) do
    r:SetScript("OnClick", function(self, button)
      local d = self.data
      if d and d.header then
        view.collapsed = view.collapsed or {}
        view.collapsed[d.header] = not view.collapsed[d.header] or nil
        ns.OnChange()
        return
      end
      if not (d and d.npc) then return end
      if button == "RightButton" then
        if self.armedKey == d.npc.key then
          self.armedKey = nil
          ns.Forget(d.npc.key)
        else
          self.armedKey = d.npc.key
          self.right:SetText(RED .. "Right-click again to forget|r")
          C_Timer.After(3, function() if self.armedKey then self.armedKey = nil; ns.OnChange() end end)
        end
      else
        ns.SetWaypoint(d.npc)
      end
    end)
  end
  p.empty = Text(p, "GameFontDisable", "TOP", 0, -100, p, "TOP"); p.empty:SetJustifyH("CENTER")
  p.header = Text(p, "GameFontDisableSmall", "TOPLEFT", 20, -32 - LIST_ROWS * 24 - 4); p.header:SetWidth(430)
  p.checks = {
    Check(p, "Show 'Sold by' on item tooltips", 16, -420,
      function() return S().tooltips ~= false and ForeverArtisan.TipOn("sold") end,
      function(v) S().tooltips = v; if v then ForeverArtisan.SetTip("sold", true, true) end end),
  }
  p.under = { { p.header, 20, -32 - LIST_ROWS * 24 - 4 }, { p.checks[1], 16, -420 } }
  local help = Text(p, "GameFontDisableSmall", "BOTTOMLEFT", 20, 18, p, "BOTTOMLEFT"); help:SetWidth(430)
  help:SetText("Click a town to fold it  ·  Click an NPC: waypoint  ·  Right-click twice: forget")
  Wheel(p, "listOff", function() return (p.count or 0) - #p.rows end)
end

local function RefreshListPage(p)
  local data, shown = ListData()
  p.count = #data
  local book = Book()
  local total, old, seeds = #book, 0, 0
  for _, npc in ipairs(book) do
    if npc.seed then seeds = seeds + 1 elseif npc.age > 0 then old = old + 1 end
  end
  p.zonePick.Sync(); p.tradePick.Sync()
  p.header:SetText(("Showing %d of %d contacts"):format(shown, total)
    .. (seeds > 0 and "  ·  built-in = from the built-in trainer list" or (old > 0 and "  ·  grey name = not seen since a game update" or "")))
  view.listOff = math.min(view.listOff, math.max(0, #data - #p.rows))
  Fill(p.rows, data, view.listOff)
  if total == 0 then p.empty:SetText("No contacts yet.\nTalk to a crafting vendor or profession trainer.")
  elseif shown == 0 then p.empty:SetText("Nobody here with these filters.\nSet Zone to All zones or Trade to All crafting.")
  else p.empty:SetText("") end
  for _, c in ipairs(p.checks) do c:Sync() end
end

---------------------------------------------------------------- page 3: Limited stock
local STOCK_ROWS, STOCK_MAX = 17, 30
local function StockData()
  local data = {}
  for _, npc in ipairs(ns.Contacts()) do
    for _, it in ipairs(npc.age < ns.HIDE_AFTER and npc.items or {}) do
      if it.lim then
        data[#data + 1] = { id = it.id, icon = it.id and Icon(it.id) or 134400, npc = npc,
          left = it.n, right = GRAY .. npc.n .. ", " .. ns.Where(npc) .. "|r  " .. (it.lim > 0 and (GREEN .. it.lim .. " left|r") or (RED .. "sold out|r")),
          tipFn = function() return npc.n .. "\n" .. ns.DetailText(npc, it) end }
      end
    end
  end
  table.sort(data, function(a, b) return a.left < b.left end)
  return data
end

local function BuildStockPage(p)
  p.header = Text(p, "GameFontHighlightSmall", "TOPLEFT", 20, -4); p.header:SetWidth(430)
  p.header:SetText("Limited-stock items (recipes, rare reagents) and how many were left when you last looked.")
  p.all = MakeRows(p, STOCK_MAX, -24, false)
  p.rows = K.Visible(p.all, STOCK_ROWS)
  ClickToWaypoint(p.all)
  p.empty = Text(p, "GameFontDisable", "TOP", 0, -100, p, "TOP"); p.empty:SetJustifyH("CENTER")
  Wheel(p, "stockOff", function() return (p.count or 0) - #p.rows end)
end

local function RefreshStockPage(p)
  local data = StockData()
  p.count = #data
  view.stockOff = math.min(view.stockOff, math.max(0, #data - #p.rows))
  Fill(p.rows, data, view.stockOff)
  p.empty:SetText(#data == 0 and "No limited-stock items seen yet." or "")
end

---------------------------------------------------------------- frame
local REFRESH = { search = RefreshSearchPage, contacts = RefreshListPage, stock = RefreshStockPage }

local function ShowTab(name)
  view.tab = name
  for k, pg in pairs(pages) do pg:SetShown(k == name) end
  for k, b in pairs(tabs) do b:SetEnabled(k ~= name) end
  if REFRESH[name] then REFRESH[name](pages[name]) end
end

local function Build()
  local order = { { "search", "Search" }, { "contacts", "Contacts" }, { "stock", "Limited stock" } }
  f = K.Window({ name = "ForeverArtisanContactsFrame", title = "Trade Contacts", tabs = order, pages = pages,
    tabButtons = tabs, onTab = ShowTab })
  BuildSearchPage(pages.search)
  BuildListPage(pages.contacts)
  AddNearest(pages.search)
  BuildStockPage(pages.stock)
  -- drag the corner to make the window taller: every list shows more rows (0.9.49)
  K.Tall(f, "height", 900, function(extra)
    if K.Grow(pages.search, SEARCH_ROWS, SEARCH_MAX, extra) and view.tab == "search" then ns.OnChange() end
    if K.Grow(pages.contacts, LIST_ROWS, LIST_MAX, extra) and view.tab == "contacts" then ns.OnChange() end
    if K.Grow(pages.stock, STOCK_ROWS, STOCK_MAX, extra) and view.tab == "stock" then ns.OnChange() end
  end, "pos")
  f:Hide()
  ShowTab("search")
end

function ns.ToggleWindow()
  if not ns.DB() then return end
  if not f then Build() end
  if f:IsShown() then f:Hide() else f:Show(); ShowTab(view.tab) end
end
function ForeverArtisanContactsToggle() ns.ToggleWindow() end   -- for the key binding
BINDING_NAME_FOREVERARTISAN_CONTACTS_OPEN = "ForeverArtisan: open Trade Contacts"

function ns.OpenSearch(q)
  if not ns.DB() then return end
  if not f then Build() end
  f:Show(); ShowTab("search")
  local box = pages.search.box
  if q and q ~= "" then box:SetText(q); RunSearch() else box:SetFocus() end
end

-- the /fa panel's Trade Contacts buttons: open the window on a tab, or with the Nearest trainer menu up
function ns.OpenTab(name)
  if not ns.DB() then return end
  if not f then Build() end
  f:Show(); ShowTab(pages[name] and name or "search")
end
function ns.OpenNearest()
  ns.OpenTab("search")
  local b = pages.search and pages.search.nearest
  if b and b.menu and not b.menu:IsShown() then
    local click = b:GetScript("OnClick")
    if click then click(b) end
  end
  return b and b.menu and b.menu:IsShown()
end

-- the /fa panel's Contacts tab searches without opening this window: same rows as the Search tab
function ns.SearchRows(q)
  if not ns.DB() then return {} end
  return SearchData(ns.Search(q or ""))
end
-- the /fa panel's search box asks Trade Contacts too (0.9.52)
ForeverArtisan.ContactsSearch = ns.SearchRows

ns.ShowTab = function(name) if f then ShowTab(name) end end -- for the test suite
function ns.OnChange()
  if f and f:IsShown() and REFRESH[view.tab] then REFRESH[view.tab](pages[view.tab]) end
end
