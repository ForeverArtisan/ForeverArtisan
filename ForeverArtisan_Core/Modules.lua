-- Copyright (c) 2026 ForeverArtisan. All rights reserved.
-- ForeverArtisan Core: module manager.
-- /fa            open the module panel
-- /fa <module>   pass a command to a module (/fa fish zone, /fa log help)
-- /fa <text>     anything else searches vendors
-- Modules are any installed addon named ForeverArtisan_<Name>. A module can add
-- "## X-FA-Slash: <SlashCmdList key>" and "## X-FA-Alias: <short name>" to its TOC
-- so /fa can forward commands to it.
local ADDON = ...
local FA = ForeverArtisan
local GOLD, GREY, GREEN, RED = FA.GOLD, FA.GRAY, FA.GREEN, FA.RED
local PREFIX = FA.Prefix()
local MODULE_PREFIX = "ForeverArtisan_"

---------------------------------------------------------------- addon API (works on old and new clients)

local A = C_AddOns or {}
local GetNum = A.GetNumAddOns or GetNumAddOns
local GetInfo = A.GetAddOnInfo or GetAddOnInfo
local IsLoaded = A.IsAddOnLoaded or IsAddOnLoaded
local GetMeta = A.GetAddOnMetadata or GetAddOnMetadata
local EnableAO = A.EnableAddOn or EnableAddOn
local DisableAO = A.DisableAddOn or DisableAddOn

-- Changes made in the panel this session (the game only applies them after a reload).
local intent = {}

-- Is this addon turned on for the character you're playing?
-- What you changed in the panel this session first. Otherwise: no module loads on demand, so a loaded
-- module is on, and one that isn't loaded didn't load at login: it's off for this character (or can't
-- load), and a reload won't change that. 0.9.63: this used to ask the game by character name, but on
-- Forever UnitName gives "Aunt" while the game keeps the character as "Aunt-Banks", and the answer came
-- back "on", so modules turned off for one character showed "Reload to apply" forever.
local function isEnabled(name)
  if intent[name] ~= nil then return intent[name] end
  local loaded = A.IsAddOnLoaded or IsAddOnLoaded
  return loaded(name) and true or false
end
FA.ModuleEnabled = isEnabled -- for the tests

-- Turn an addon on or off for this character and for all characters,
-- so a per-character setting can't quietly keep it off.
local function setAddOn(name, on)
  local f = on and EnableAO or DisableAO
  pcall(f, name)
  pcall(f, name, UnitName("player"))
  intent[name] = on
end

local function meta(name, field)
  local ok, v = pcall(GetMeta, name, field)
  return ok and v or nil
end

---------------------------------------------------------------- module list

local modules, pending = {}, false

-- Planned modules. Any that aren't installed show in the panel as "Coming soon".
local PLANNED = {
  "Alchemy", "Blacksmithing", "Cooking", "Enchanting", "Engineering", "First Aid",
  "Fishing", "Herbalism", "Leatherworking", "Mining", "Skinning", "Tailoring",
}
local SOON_COLS, SOON_H = 3, 18

local function comingSoon()
  local have, out = {}, {}
  for _, m in ipairs(modules) do have[m.title:lower()] = true; have[m.key] = true end
  for _, name in ipairs(PLANNED) do
    local k = name:lower()
    if not have[k] and not have[(k:gsub("%s", ""))] then out[#out + 1] = name end
  end
  return out
end

local SKILL_LINE_NAMES = { [171] = "alchemy", [164] = "blacksmithing", [185] = "cooking", [333] = "enchanting",
  [202] = "engineering", [129] = "first aid", [356] = "fishing", [182] = "herbalism", [165] = "leatherworking",
  [186] = "mining", [393] = "skinning", [197] = "tailoring" }

-- The professions this character knows: lowercase name -> { rank, max }. Read from the skill list,
-- so it works with every module on or off.
local function learnedTrades()
  local out = {}
  local function add(name, rank, maxr)
    if type(name) ~= "string" or (FA.IsSecret and (FA.IsSecret(name) or FA.IsSecret(rank) or FA.IsSecret(maxr))) then return end
    out[name:lower()] = { rank = tonumber(rank), max = tonumber(maxr) }
  end
  if GetNumSkillLines and GetSkillLineInfo then
    local ok, n = pcall(GetNumSkillLines)
    for i = 1, (ok and tonumber(n) or 0) do
      local ok2, name, header, _, rank, _, _, maxr = pcall(GetSkillLineInfo, i)
      if ok2 and not header then add(name, rank, maxr) end
    end
  end
  if GetProfessions and GetProfessionInfo then
    local ok, a, b, c, d, e, f = pcall(GetProfessions)
    if ok then
      -- pairs: a slot you lack (Archaeology, Fishing) is nil, and ipairs would stop there
      for _, idx in pairs({ a, b, c, d, e, f }) do
        local ok2, name, _, rank, maxr, _, _, line = pcall(GetProfessionInfo, idx)
        if ok2 then
          add(name, rank, maxr)
          -- the skill line ID names it too, in case the game's name differs from the module's
          local byLine = SKILL_LINE_NAMES[tonumber(line) or 0]
          if byLine and not (FA.IsSecret and (FA.IsSecret(rank) or FA.IsSecret(maxr))) then
            out[byLine] = out[byLine] or { rank = tonumber(rank), max = tonumber(maxr) }
          end
        end
      end
    end
  end
  return out
end

FA.LearnedTrades = learnedTrades -- for the tests

local function scan()
  wipe(modules)
  for i = 1, GetNum() do
    local name, title, notes = GetInfo(i)
    if name and name:sub(1, #MODULE_PREFIX) == MODULE_PREFIX and name ~= ADDON then
      local key = name:sub(#MODULE_PREFIX + 1):lower()
      modules[#modules + 1] = {
        name = name,
        key = key,
        alias = (meta(name, "X-FA-Alias") or ""):lower(),
        slash = meta(name, "X-FA-Slash"),
        title = (title or name):gsub("^ForeverArtisan:%s*", ""),
        notes = notes or "",
        loaded = IsLoaded(name) and true or false,
        version = meta(name, "Version"),
        enabled = isEnabled(name),
      }
    end
  end
  -- what this character has first (professions it knows, plus Camping, which everyone has), then
  -- the other professions, then Trade Contacts; A to Z inside each group
  local isProf = {}
  for _, n in ipairs(PLANNED) do isProf[n:lower()] = true end
  local known = learnedTrades()
  for _, m in ipairs(modules) do
    m.isProf = isProf[m.title:lower()] or false
    m.learned = m.isProf and known[m.title:lower()] or nil
  end
  -- professions this character doesn't have but another of yours does get their own group, with who
  -- and their skill on the row (Kerry, Nov 22: "Learned on your other characters")
  local alts = FA.AltTrades and FA.AltTrades() or {}
  for _, m in ipairs(modules) do
    m.alts = (m.isProf and not m.learned) and alts[m.title:lower()] or nil
    m.group = (m.learned or m.key == "camping") and 1 or (m.alts and 2) or (m.isProf and 3 or 4)
  end
  table.sort(modules, function(a, b)
    local ga, gb = a.group, b.group
    if ga ~= gb then return ga < gb end
    return a.title < b.title
  end)
  return modules
end

-- what people type for a profession: the person ("blacksmith", "enchanter") or a short start of it
local NOUNS = {
  blacksmith = "blacksmithing", smith = "blacksmithing", armorsmith = "blacksmithing", weaponsmith = "blacksmithing",
  tailor = "tailoring", engineer = "engineering", enchanter = "enchanting", alchemist = "alchemy",
  leatherworker = "leatherworking", cook = "cooking", chef = "cooking", fisher = "fishing", fisherman = "fishing",
  herbalist = "herbalism", herbs = "herbalism", miner = "mining", skinner = "skinning", firstaid = "firstaid",
  medic = "firstaid", contacts = "contacts", vendors = "contacts",
  campfire = "camping", camps = "camping", campsite = "camping",
}

local function find(word)
  word = (word or ""):lower()
  if word == "" then return end
  local mods = scan()
  for _, m in ipairs(mods) do
    if m.key == word or m.alias == word or m.title:lower() == word then return m end
  end
  local key = NOUNS[word] or NOUNS[(word:gsub("s$", ""))]
  if key then
    for _, m in ipairs(mods) do if m.key == key then return m end end
  end
  -- a clear start of one profession's name ("black", "leather", "engin"), never a shared one
  if #word >= 4 then
    local hit
    for _, m in ipairs(mods) do
      if m.isProf and (m.key:sub(1, #word) == word or m.title:lower():sub(1, #word) == word) then
        if hit then return end
        hit = m
      end
    end
    return hit
  end
end

local function setEnabled(m, on)
  setAddOn(m.name, on)
  m.enabled = on
  pending = true
  print(PREFIX .. m.title .. (on and " turned on." or " turned off.") .. " Type /reload to apply.")
end

-- Turning Trade Contacts off asks first: nothing you meet is saved while it's off.
-- after(): refresh whatever asked (the panel), whichever button was pressed.
local function confirmContactsOff(m, after)
  if not (StaticPopupDialogs and StaticPopup_Show) then setEnabled(m, false); if after then after() end; return end
  StaticPopupDialogs.FOREVERARTISAN_CONTACTS_OFF = {
    text = "Turn off Trade Contacts?\n\nWhile it's off, vendors and trainers you meet aren't saved. "
      .. "Shopping lists lose vendor prices and waypoints, and recipe books can't say where to train.\n\n"
      .. "Everything already saved stays, and comes back when you turn it on.",
    button1 = "Turn off", button2 = "Keep it on",
    OnAccept = function() setEnabled(m, false); if after then after() end end,
    OnCancel = function() if after then after() end end,
    timeout = 0, whileDead = true, hideOnEscape = true, showAlert = true, preferredIndex = 3,
  }
  StaticPopup_Show("FOREVERARTISAN_CONTACTS_OFF")
end

---------------------------------------------------------------- panel

local NEWS -- release headlines, filled in under "what's new"; the Info tab shows the newest three
local PAGE_TOP = 86 -- the tabs' pages start here, under the search box and the tab buttons (0.9.52)
local ROW_H = 30 -- compact: every profession has a module now, so notes live in the hover tooltip
local panel

-- a module whose version doesn't match Core came from a different download
local function outdated(m)
  return m.loaded and m.version and m.version ~= FA.Version()
end

local function statusText(m)
  if outdated(m) then return RED .. "Update needed|r" end
  if m.enabled and m.loaded then return GREEN .. "Running|r" end
  if not m.enabled and not m.loaded then return GREY .. "Off|r" end
  return GOLD .. "Reload to apply|r"
end

-- the "Works best with" line as text, for the test suite
local function addonsText()
  return panel and panel.works and panel.works.text:GetText() or ""
end

local refreshSettings -- the Settings tab (defined with it, below)
local refreshContactsSearch -- the Contacts tab's search (defined with it, below)
local refreshMarket -- the Market tab (defined with it, below)
local showTrend -- its price-trend view (defined after it)
local showWatch -- its recipe watch list (defined after it)
local function refreshPanel()
  if not panel then return end
  scan()
  -- rows flow down the Modules tab under a heading for each group
  local y, prev = -6, nil
  for _, h in ipairs(panel.headings) do h:Hide() end
  for i, row in ipairs(panel.rows) do
    local m = modules[i]
    if m then
      if m.group ~= prev then
        if prev then y = y - 8 end
        local h = panel.headings[m.group]
        h:ClearAllPoints(); h:SetPoint("TOPLEFT", 18, y); h:Show()
        y = y - 20
      end
      prev = m.group
      row:ClearAllPoints(); row:SetPoint("TOPLEFT", 16, y)
      y = y - ROW_H
      row.m = m
      row.check:SetChecked(m.enabled)
      -- trades you know: name in white with your skill; the others gray
      local L = m.learned
      local name = (m.isProf and not L) and (GREY .. m.title .. "|r") or m.title
      local skill = (L and L.rank) and (GOLD .. "  " .. L.rank .. (L.max and ("/" .. L.max) or "") .. "|r") or ""
      -- known by another of your characters: the best one and their skill ("Boom 111", "+1 more")
      if m.alts then
        local a1 = m.alts[1]
        name = m.title
        skill = GOLD .. "  " .. a1.who .. " " .. a1.rank .. "|r" .. (#m.alts > 1 and (GREY .. " +" .. (#m.alts - 1) .. "|r") or "")
      end
      row.title:SetText(name .. skill .. (m.alias ~= "" and (GREY .. "   /fa " .. m.alias .. "|r") or ""))
      row.notes:SetText(m.notes)
      row.status:SetText(statusText(m))
      row.open:SetShown(m.loaded and m.slash ~= nil)
      row:Show()
    else
      row.m = nil
      row:Hide()
    end
  end
  panel.empty:SetShown(#modules == 0)
  panel.reload:SetShown(pending)

  -- Trade Contacts tab: what it knows and where it came from, and its buttons only while it runs
  for _, b in ipairs(panel.tcButtons) do b:SetShown(FA.Vendors ~= nil); b.desc:SetShown(FA.Vendors ~= nil) end
  if FA.Vendors and FA.Vendors.counts then
    local v, t, b, q = FA.Vendors.counts()
    local qs = FA.QuestieStatus and FA.QuestieStatus() or "missing"
    local lines = { ("You've met: |cffffffff%d vendors and %d trainers|r"):format(v, t) }
    if b > 0 then lines[#lines + 1] = ("Built-in list: |cffffffff%d more trainers|r you haven't met"):format(b) end
    lines[#lines + 1] = (qs == "missing") and (GREY .. "From Questie: not installed. With it, every profession trainer in the game is included.|r")
      or (qs == "off") and (GREY .. "From Questie: turned off|r")
      -- it reads Questie's database a few seconds after login (longer after a Questie update)
      or (qs == "reading" or qs == "installed") and (GREY .. "From Questie: reading its trainers, a moment...|r")
      or ("From Questie: |cffffffff%d more trainers|r for your faction you haven't met"):format(q)
    local qv = (qs == "on" and FA.Vendors.questieVendors) and FA.Vendors.questieVendors() or 0
    if qv > 0 then
      lines[#lines + 1] = ("From Questie: |cffffffff%d more vendors|r of profession materials you haven't met"):format(qv)
    end
    -- each NPC counts once: one you've met is left out of the beta and Questie numbers
    if b + q + qv > 0 then lines[#lines + 1] = ("All together: |cffffffff%d trainers and %d vendors|r"):format(t + b + q, v + qv) end
    panel.known:SetText(table.concat(lines, "\n"))
  else
    -- (turning it off already asks first and says what's lost; this is the reminder while it's off)
    panel.known:SetText(GOLD .. "Trade Contacts is off, so vendors and trainers you meet aren't saved. Turn it on in the Modules tab.|r")
  end
  -- names in town: a status line, and a button when the friendly nameplates they need are off
  if FA.TownStatus then
    local text, off = FA.TownStatus()
    panel.town:SetText(text)
    panel.plates:SetShown(off)
  end
  refreshSettings()
  refreshContactsSearch()
  if panel.tab == "market" then refreshMarket() end

  if panel.works then
    local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:16|t "
    -- installed and used: check mark + name. Installed but off: name (off). Missing: gray name.
    local broken = {}
    for _, a in ipairs(FA.AddonHealth and FA.AddonHealth() or {}) do if a.state == "broken" then broken[a.name] = true end end
    local function show(name, installed, on, loading)
      if broken[name] then return name .. RED .. " (can't read)|r" end
      if loading then return name .. GREY .. " (loading)|r" end
      if not installed then return GREY .. name .. "|r" end -- gray = not installed (the tooltip says so)
      if not on then return name .. GREY .. " (off)|r" end
      return CHECK .. name
    end
    local st = FA.QuestieStatus and FA.QuestieStatus() or "missing"
    local gs = FA.GatherStatus and FA.GatherStatus() or "missing"
    panel.works.text:SetText(GOLD .. "Works best with|r" .. GREY .. "  (hover for what each adds)|r\n"
      .. show("Auctionator", type(_G.Auctionator) == "table", true)
      .. GREY .. "  ·  |r" .. show("Questie", st ~= "missing" and st ~= "incompatible", st ~= "off", st == "loading" or st == "reading")
      .. GREY .. "  ·  |r" .. show("Syndicator", FA.SyndicatorStatus and FA.SyndicatorStatus() ~= "missing", not (FA.SyndicatorStatus and FA.SyndicatorStatus() == "off"))
      .. "\n" .. show("GatherMate2", gs ~= "missing", gs ~= "off")
      .. GREY .. "  ·  |r" .. show("TomTom", type(rawget(_G, "TomTom")) == "table", true))
  end

  -- "Coming soon" grid under the installed modules
  local shown = math.min(#modules, #panel.rows)
  local top = (shown > 0) and (y - 10) or -60
  -- your other characters and their professions (0.9.52)
  -- (0.9.52: the per-character lines gave way to the "Learned on your other characters" group)
  local altRows = {}
  if panel.altHead then
    panel.altHead:SetShown(#altRows > 0)
    if #altRows > 0 then
      panel.altHead:ClearAllPoints(); panel.altHead:SetPoint("TOPLEFT", 18, top + 2)
      top = top - 20
    end
    for i, f in ipairs(panel.alts) do
      local r = altRows[i]
      if r then
        f:ClearAllPoints(); f:SetPoint("TOPLEFT", 22, top)
        f.key, f.who, f.tip, f.armed = r.key, r.who, r.tip, nil
        f.text:SetText(r.title .. "   " .. r.line); f:Show()
        top = top - 18
      else
        f:Hide(); f.key = nil
      end
    end
    if #altRows > 0 then top = top - 10 end
  end
  -- your account: legacy points and crafting cooldowns
  local acctFns = { FA.LegacyLines, FA.CooldownLines }
  for i, f in ipairs(panel.acct or {}) do
    local ok, line, tip = false, nil, nil
    if acctFns[i] then ok, line, tip = pcall(acctFns[i]) end
    if ok and line then
      f:ClearAllPoints(); f:SetPoint("TOPLEFT", 18, top - 2)
      f.text:SetText(line); f.tip = tip; f:Show()
      top = top - 20
    else
      f:Hide()
    end
  end
  if panel.acct and panel.acct[1]:IsShown() then top = top - 8 end
  local soon = comingSoon()
  panel.soonHeader:ClearAllPoints()
  panel.soonHeader:SetPoint("TOPLEFT", 18, top)
  panel.soonHeader:SetShown(#soon > 0)
  local colW = 420 / SOON_COLS
  for i, fs in ipairs(panel.soon) do
    local name = soon[i]
    if name then
      local r, c = math.floor((i - 1) / SOON_COLS), (i - 1) % SOON_COLS
      fs:ClearAllPoints()
      fs:SetPoint("TOPLEFT", 22 + c * colW, top - 20 - r * SOON_H)
      fs:SetText(GREY .. name .. "|r")
      fs:Show()
    else
      fs:Hide()
    end
  end
  -- the Modules tab sets the height (the longest); the other tabs fit in it
  local gridRows = #soon > 0 and math.ceil(#soon / SOON_COLS) or 0
  local listEnd = #soon > 0 and (-top + 20 + gridRows * SOON_H) or -top
  -- the pages start under the search box now (0.9.52: 86 down, was 56), so count that too (Kerry,
  -- Nov 22: legacy points, cooldowns and "Works best with" ran into each other)
  local need = PAGE_TOP + 2 + listEnd + 112 -- room for the works-with line and Reload UI
  panel.needH = need
  -- never shorter than you dragged it
  panel:SetHeight(math.max(628, need, tonumber(ForeverArtisanSettings and ForeverArtisanSettings.panelHeight) or 0))
end

-- Trade Contacts calls this when its contacts change (a new NPC, Questie's trainers read), so the open
-- panel's counts stay current
function FA.RefreshPanel()
  if panel and panel:IsShown() then pcall(refreshPanel) end
end

local TABS = { { "modules", "Modules" }, { "market", "Market" }, { "contacts", "Contacts" }, { "settings", "Settings" }, { "tips", "Tooltips" }, { "info", "Info" } }

local function selectTab(name)
  if not (panel and panel.pages[name]) then name = "modules" end
  panel.tab = name
  FA.UI.SelectTab(panel.pages, panel.tabs, name)
  if name == "market" and panel.market then refreshMarket() end
end

-- the game can't open links: each address sits in a box, click it and Ctrl+C
local function CopyBox(parent, text, w, title, tip)
  local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
  box:SetSize(w, 20)
  box:SetAutoFocus(false); box:SetText(text)
  box:SetScript("OnTextChanged", function(self, user) if user then self:SetText(text); self:HighlightText() end end)
  box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  FA.UI.Tip(box, function()
    GameTooltip:AddLine(title)
    GameTooltip:AddLine(tip .. " Click the box, press Ctrl+C, then paste it in your browser.", 1, 1, 1, true)
  end)
  return box
end

local function Txt(parent, font, x, y, w, text)
  local fs = parent:CreateFontString(nil, "OVERLAY", font)
  fs:SetPoint("TOPLEFT", x, y)
  if w then fs:SetWidth(w) end
  fs:SetJustifyH("LEFT")
  if text then fs:SetText(text) end
  return fs
end

local function Head(parent, y, text)
  return Txt(parent, "GameFontNormal", 16, y, nil, GOLD .. text .. "|r")
end

local function buildModulesTab(p)
  panel.rows = {}
  for i = 1, 16 do
    local row = CreateFrame("Frame", nil, p)
    row:SetSize(420, ROW_H)
    row:SetPoint("TOPLEFT", 16, -6 - (i - 1) * ROW_H)
    row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
    row.check:SetPoint("LEFT", 0, 0)
    row.check:SetScript("OnClick", function(self)
      if not row.m then return end
      local on = self:GetChecked() and true or false
      if not on and row.m.key == "contacts" then
        self:SetChecked(true) -- stays on until they confirm
        confirmContactsOff(row.m, refreshPanel)
        return
      end
      setEnabled(row.m, on); refreshPanel()
    end)
    row.title = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.title:SetPoint("LEFT", 34, 0); row.title:SetJustifyH("LEFT")
    row.open = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    row.open:SetSize(60, 20); row.open:SetPoint("RIGHT", -2, 0); row.open:SetText("Open")
    row.open:SetScript("OnClick", function()
      local m = row.m
      if m and m.slash and SlashCmdList[m.slash] then panel:Hide(); SlashCmdList[m.slash]("") end
    end)
    row.status = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.status:SetPoint("RIGHT", -70, 0)
    row.notes = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.notes:SetPoint("TOPLEFT", 34, -22); row.notes:SetWidth(310); row.notes:SetJustifyH("LEFT"); row.notes:SetWordWrap(false)
    row.notes:Hide() -- shown in the hover tooltip instead
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self)
      if not self.m then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(self.m.title)
      GameTooltip:AddLine(self.m.notes, 1, 1, 1, true)
      if self.m.isProf then
        local L = self.m.learned
        GameTooltip:AddLine(L and ("You know " .. self.m.title .. (L.rank and (" (" .. L.rank .. (L.max and ("/" .. L.max) or "") .. ")") or "") .. ".")
          or "Not learned on this character. Turn it on to plan ahead, or leave it off.", 0.83, 0.66, 0.31, true)
        for _, a in ipairs(self.m.alts or {}) do GameTooltip:AddLine(a.full .. ": " .. a.rank, 1, 1, 1) end
      end
      GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    panel.rows[i] = row
  end

  -- one heading per group: what this character has, the professions it doesn't, and tools
  panel.headings = {}
  for i, text in ipairs({ "Your trades", "Learned on your other characters", "Not learned on any character", "Tools" }) do
    local h = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    h:SetText(GOLD .. text .. "|r")
    h:Hide()
    panel.headings[i] = h
  end

  panel.empty = p:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  panel.empty:SetPoint("TOP", 0, -30)
  panel.empty:SetText("No modules installed yet.")

  -- your account: legacy points and crafting cooldowns (Account.lua), one line each, details on hover
  -- your other characters, one line each (0.9.52): the same list on every character
  panel.altHead = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  panel.altHead:SetText(GOLD .. "Your other characters|r"); panel.altHead:Hide()
  panel.alts = {}
  for i = 1, 10 do
    local f = CreateFrame("Button", nil, p)
    f:SetSize(428, 18)
    f:RegisterForClicks("RightButtonUp")
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.text:SetPoint("LEFT", 0, 0); f.text:SetWidth(424); f.text:SetJustifyH("LEFT"); f.text:SetWordWrap(false); f.text:SetText("")
    f:SetScript("OnClick", function(self)
      if not (self.key and FA.ForgetCharacter) then return end
      if self.armed then
        FA.ForgetCharacter(self.key); self.armed = nil; refreshPanel()
      else
        -- a second right-click removes it (no accidents)
        self.armed = true
        self.text:SetText(RED .. "Right-click again to remove " .. (self.who or "it") .. " from this list|r")
      end
    end)
    f:SetScript("OnEnter", function(self)
      if not self.tip then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      for j, l in ipairs(self.tip) do
        if j == 1 then GameTooltip:AddLine(l) else GameTooltip:AddLine(l, 1, 1, 1, true) end
      end
      GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function(self)
      GameTooltip:Hide()
      if self.armed then self.armed = nil; refreshPanel() end
    end)
    f:Hide()
    panel.alts[i] = f
  end

  panel.acct = {}
  for i = 1, 2 do
    local f = CreateFrame("Frame", nil, p)
    f:SetSize(428, 18)
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.text:SetPoint("LEFT", 0, 0); f.text:SetWidth(428); f.text:SetJustifyH("LEFT"); f.text:SetWordWrap(false)
    f:EnableMouse(true)
    f:SetScript("OnEnter", function(self)
      if not self.tip then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      for j, l in ipairs(self.tip) do
        if j == 1 then GameTooltip:AddLine(l) else GameTooltip:AddLine(l, 1, 1, 1, true) end
      end
      GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f:Hide()
    panel.acct[i] = f
  end

  panel.soonHeader = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  panel.soonHeader:SetText(GOLD .. "Coming soon|r")
  panel.soon = {}
  for i = 1, #PLANNED do
    panel.soon[i] = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  end

  -- other addons ForeverArtisan reads when you have them (named in game only)
  local works = CreateFrame("Button", nil, p)
  works:SetPoint("BOTTOMLEFT", 16, 44); works:SetSize(428, 56)
  works.text = works:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  works.text:SetPoint("LEFT"); works.text:SetJustifyH("LEFT"); works.text:SetSpacing(4)
  works:SetScript("OnClick", function()
    -- a click turns Questie's trainers on or off, when Questie is installed
    if FA.QuestieStatus and SlashCmdList.FACONTACTS then
      local st = FA.QuestieStatus()
      if st == "on" or st == "reading" then SlashCmdList.FACONTACTS("questie off")
      elseif st == "off" or st == "installed" then SlashCmdList.FACONTACTS("questie on") end
      refreshPanel()
    end
  end)
  FA.UI.Tip(works, function()
    local hasA = type(_G.Auctionator) == "table"
    local st, n = "missing", 0
    if FA.QuestieStatus then st, n = FA.QuestieStatus() end
    GameTooltip:AddLine("Works best with")
    GameTooltip:AddLine("All optional and free on CurseForge and Wago. ForeverArtisan reads what they know; it works fine without them.", 1, 1, 1, true)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Auctionator" .. (hasA and " (installed)" or " (not installed)"), 1, 0.82, 0)
    GameTooltip:AddLine(hasA and "After a full scan, every price is current: plans, shopping lists, Make now and the Market tab. Recipe watch reads its scans too, for recipes you and your alts don't know."
      or "One scan prices the whole Auction House, and recipe watch reads it for recipes you and your alts don't know. Without it, prices come from Auction House pages you browse.", 1, 1, 1, true)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Questie" .. ((st == "missing") and " (not installed)" or (st == "off") and " (installed, turned off)"
      or (st == "loading" or st == "reading") and " (installed, still loading its data)" or " (installed)"), 1, 0.82, 0)
    GameTooltip:AddLine((st == "on") and (n .. " trainers for your faction from its database, in search and Nearest trainer, plus vendors for materials and herb and ore spots. Click to turn off.")
      or (st == "off") and "Click to use its database again: trainers, vendors for materials, and herb and ore spots."
      or (st == "missing") and "Every trainer in the game in search and Nearest trainer, vendors for materials you haven't met, and where herbs and ores spawn."
      or "Reading its database...", 1, 1, 1, true)
    if st ~= "missing" and st ~= "off" then
      GameTooltip:AddLine("Also: who sells, drops or gives each recipe and material, in Trade Contacts search, recipe books and shopping lists, and the vendor price to compare in recipe watch.", 1, 1, 1, true)
    end
    local ss = FA.SyndicatorStatus and FA.SyndicatorStatus() or "missing"
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Syndicator" .. ((ss == "missing") and " (not installed)" or (ss == "off") and " (installed, turned off)" or " (installed)"), 1, 0.82, 0)
    GameTooltip:AddLine((ss == "missing") and "Comes with Baganator, or on its own (no bag window, so it works next to any bag addon). Shopping lists and Make now show what your alts hold, so you mail it over instead of buying."
      or (ss == "off") and "Turned off: /fa alts on."
      or "Shopping lists and Make now show what your alts hold (bags, bank, mailbox), who has it and how many more crafts it adds. Alts show by full name. /fa alts off turns it off.", 1, 1, 1, true)
    local gs = FA.GatherStatus and FA.GatherStatus() or "missing"
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("GatherMate2" .. ((gs == "missing") and " (not installed)" or (gs == "off") and " (installed, turned off)"
      or (gs == "incompatible") and " (installed, can't read it)" or " (installed)"), 1, 0.82, 0)
    GameTooltip:AddLine((gs == "missing") and "With its data pack, Herbalism and Mining show where to find herbs and ores you haven't logged yet, with a waypoint to the nearest one."
      or (gs == "off") and "Turned off: /fa gather on."
      or (gs == "incompatible") and "This version of GatherMate2 doesn't share its spots the way ForeverArtisan reads them."
      or "Herbalism and Mining show where to find herbs and ores you haven't logged yet. Click a Pick next row for a waypoint. /fa gather off turns it off.", 1, 1, 1, true)
    local hasT = type(rawget(_G, "TomTom")) == "table"
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("TomTom" .. (hasT and " (installed)" or " (not installed)"), 1, 0.82, 0)
    GameTooltip:AddLine(hasT and "Every waypoint (trainers, vendors, herb and ore spots) shows as an arrow on your screen."
      or "Waypoints show as an arrow on your screen. Without it, ForeverArtisan uses the game's own map pin.", 1, 1, 1, true)
  end)
  panel.works = works

  panel.reload = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
  panel.reload:SetSize(130, 24)
  panel.reload:SetPoint("BOTTOMRIGHT", -16, 12)
  panel.reload:SetText("Reload UI")
  panel.reload:SetScript("OnClick", ReloadUI)
end

-- (0.9.52: the Contacts tab's own search box is gone: the box at the top of the panel searches all of it)
refreshContactsSearch = function() end

local function buildContactsTab(p)
  -- what's in it, by where it came from, so the buttons below are clear about what they search
  Head(p, -8, "What Trade Contacts knows")
  panel.known = Txt(p, "GameFontHighlightSmall", 16, -30, 428)
  panel.known:SetSpacing(3)

  panel.tcHead = Head(p, -116, "Open Trade Contacts")
  -- each button opens the Trade Contacts window on that tab; Nearest trainer opens with its menu up
  local TC = {
    { "Open search", function() FA.Vendors.open() end, "Trade Contacts' own search window, with filters. The box at the top of this panel searches them too." },
    { "Contacts", function() FA.Vendors.openTab("contacts") end, "Your contact book: the vendors and trainers you've met, by zone and trade." },
    { "Limited stock", function() FA.Vendors.openTab("stock") end, "Limited-stock items at vendors you've met, and when they come back." },
    { "Nearest trainer", function() FA.Vendors.openNearest() end, "The closest trainer for your class or a profession, from everything above." },
  }
  panel.tcButtons = {}
  for i, t in ipairs(TC) do
    local y = -138 - (i - 1) * 34
    local b = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    b:SetSize(130, 24); b:SetPoint("TOPLEFT", 16, y); b:SetText(t[1])
    b:SetScript("OnClick", function() if FA.Vendors then panel:Hide(); t[2]() end end)
    b.desc = Txt(p, "GameFontHighlightSmall", 156, y - 1, 288, t[3])
    panel.tcButtons[i] = b
  end
  refreshContactsSearch()

end

-- Settings: every switch that used to be a slash command only. Each row: a box, a name, one gray line.
-- get() true/false (nil = can't be used here: grayed, with need shown); set(on) does what the command does.
local function CSettings() return ForeverArtisanContactsDB and ForeverArtisanContactsDB.settings end
local SETTINGS = {
  { head = "General" },
  { key = "minimap", label = "Minimap button", desc = "Left-click opens this panel, right-click opens it on the search box.",
    get = function() return not (ForeverArtisanSettings and ForeverArtisanSettings.minimapHide) end,
    set = function(on)
      if (not (ForeverArtisanSettings and ForeverArtisanSettings.minimapHide)) ~= on and FA.minimap then FA.minimap("") end
    end },
  { key = "updates", label = "Remind me to check for updates", desc = "Once a version is more than 7 days old, one line at login (at most once a week).",
    get = function() return not FA.UpdateCheckOn or FA.UpdateCheckOn() end,
    set = function(on) if on then ForeverArtisanSettings.updateCheck = nil else ForeverArtisanSettings.updateCheck = false end end },
  { head = "Trade Contacts" },
  { key = "questie", label = "Trainers from Questie", desc = "Every profession trainer for your faction, in search and Nearest trainer.",
    get = function()
      if not (FA.Vendors and FA.QuestieStatus) then return nil end
      local st = FA.QuestieStatus()
      if st == "missing" or st == "incompatible" then return nil end
      return st ~= "off"
    end,
    need = function() return FA.Vendors and "Needs Questie." or "Needs Trade Contacts on." end,
    set = function(on) if SlashCmdList.FACONTACTS then SlashCmdList.FACONTACTS(on and "questie on" or "questie off") end end },
  { key = "seeds", label = "Built-in trainer list", desc = "Trainers from the built-in list, shown until you meet them yourself.",
    get = function() local st = CSettings(); if not (FA.Vendors and st) then return nil end; return not st.seedsOff end,
    need = function() return "Needs Trade Contacts on." end,
    set = function(on) if SlashCmdList.FACONTACTS then SlashCmdList.FACONTACTS(on and "seeds on" or "seeds off") end end },
  { head = "From your other addons" },
  { key = "alts", label = "What your alts hold, on shopping lists", desc = "Bags, bank and mailbox of your other characters.",
    get = function()
      local st = FA.SyndicatorStatus and FA.SyndicatorStatus() or "missing"
      if st == "missing" then return nil end
      return st ~= "off"
    end,
    need = function() return "Needs Syndicator (Baganator installs it)." end,
    set = function(on) ForeverArtisanSettings.altsOff = (not on) or nil end },
  { key = "gather", label = "Herb and ore spots", desc = "Herbalism and Mining show where to find what you haven't logged.",
    get = function()
      local st = FA.GatherStatus and FA.GatherStatus() or "missing"
      local questie = FA.QDB and FA.QDB.Lib and FA.QDB.Lib() ~= nil
      if (st == "missing" or st == "incompatible") and not questie then return nil end
      return not (ForeverArtisanSettings and ForeverArtisanSettings.gatherOff)
    end,
    need = function() return "Needs Questie, or GatherMate2 and its data pack." end,
    set = function(on) ForeverArtisanSettings.gatherOff = (not on) or nil; if FA.GatherReset then FA.GatherReset() end end },
  { head = "Names in town" },
  { key = "titles", label = "Job titles under NPC names", desc = "\"Cooking Trainer\", \"Trade Supplies\" and so on, in towns.",
    get = function() return FA.TownNamesOn and FA.TownNamesOn() end,
    set = function(on) if FA.SetTownNames then FA.SetTownNames(on, true) end end,
    note = function()
      local other = FA.OtherPlatesAddon and FA.OtherPlatesAddon()
      return (other and (ForeverArtisanSettings or {}).titlesPick == nil) and ("Off on its own while " .. other .. " shows NPC names.") or nil
    end },
}

-- the Tooltips tab: one switch per kind of line ForeverArtisan adds to tooltips (0.9.51)
local TIPS = { { head = "Lines on tooltips" } }
for _, k in ipairs(FA.TIP_KINDS or {}) do
  TIPS[#TIPS + 1] = { key = "tip_" .. k.key, label = k.label, desc = k.desc, note = k.note,
    need = k.need,
    get = function() if k.need and k.need() then return nil end; return FA.TipOn(k.key) end,
    set = function(on) FA.SetTip(k.key, on) end }
end

function refreshSettings()
  for _, r in ipairs(panel.settingRows) do
    local d = r.def
    local on = d.get()
    local usable = on ~= nil
    r.check:SetChecked(on and true or false)
    r.check:SetEnabled(usable)
    r.label:SetText((usable and "" or GREY) .. d.label .. (usable and "" or "|r"))
    local extra = (not usable and d.need and d.need()) or (d.note and d.note()) or nil
    r.desc:SetText(GREY .. d.desc .. (extra and (" " .. extra) or "") .. "|r")
  end
end

local function settingRows(p, list)
  panel.settingRows = panel.settingRows or {}
  local y = -8
  for _, d in ipairs(list) do
    if d.head then
      if y < -8 then y = y - 6 end
      Head(p, y, d.head)
      y = y - 22
    else
      local r = { def = d }
      r.check = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
      r.check:SetSize(24, 24); r.check:SetPoint("TOPLEFT", 14, y + 4)
      r.label = Txt(p, "GameFontHighlight", 42, y, 400)
      r.desc = Txt(p, "GameFontHighlightSmall", 42, y - 15, 400) -- wraps to a second line (notes, "Needs ...")
      r.check:SetScript("OnClick", function(self)
        ForeverArtisanSettings = ForeverArtisanSettings or {}
        d.set(self:GetChecked() and true or false)
        refreshPanel()
      end)
      panel.settingRows[#panel.settingRows + 1] = r
      panel.settingRows[d.key] = r
      y = y - 44 -- tight enough that every row fits above the panel's bottom bar
    end
  end
  return y
end

local function buildTipsTab(p)
  local y = settingRows(p, TIPS)
  local function all(on)
    for _, k in ipairs(FA.TIP_KINDS or {}) do FA.SetTip(k.key, on) end
    refreshPanel()
  end
  local on = FA.UI.Button(p, "All on", 90, function() all(true) end)
  on:SetPoint("TOPLEFT", 42, y - 4)
  local off = FA.UI.Button(p, "All off", 90, function() all(false) end)
  off:SetPoint("LEFT", on, "RIGHT", 8, 0)
  Txt(p, "GameFontDisableSmall", 42, y - 34, 400, "Each window's own tooltip checkbox still works for that window alone.")
end

local function buildSettingsTab(p)
  local y = settingRows(p, SETTINGS)
  -- the game's friendly nameplates carry the titles: a status line, and a button when they're off
  local townHover = CreateFrame("Frame", nil, p)
  townHover:SetPoint("TOPLEFT", 42, y + 2); townHover:SetSize(400, 30)
  panel.town = Txt(townHover, "GameFontHighlightSmall", 0, 0, 400)
  FA.UI.Tip(townHover, function() if FA.TownNamesTip then FA.TownNamesTip(GameTooltip) end end)
  panel.plates = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
  panel.plates:SetSize(150, 24)
  panel.plates:SetPoint("TOPLEFT", 42, y - 30)
  panel.plates:SetText("Turn on nameplates")
  panel.plates:SetScript("OnClick", function()
    if FA.TurnOnFriendlyPlates then FA.TurnOnFriendlyPlates() end
    refreshPanel()
  end)
  FA.UI.Tip(panel.plates, function() if FA.TownNamesTip then FA.TownNamesTip(GameTooltip) end end)
end

-- Market: every profession's Best crafts in one list, by profit after the Auction House cut.
-- Flagged BETA before launch only: beta realm prices swing too much to trust fully.
local MARKET_ROWS, MARKET_MAX = 14, 27 -- normal height / the panel dragged taller (0.9.49; 14 in 0.9.56 for the AH or vendor row)
local MARKET_TOP = -106 -- first row, under the "click a craft" line
-- this week's direction, on rows and in the trend view
local ARROW = { up = "|TInterface\\Buttons\\Arrow-Up-Up:12|t", down = "|TInterface\\Buttons\\Arrow-Down-Up:12|t" }
local MARKET_DOT = {
  good = "|TInterface\\COMMON\\Indicator-Green:14|t",
  ok = "|TInterface\\COMMON\\Indicator-Yellow:14|t",
  shaky = "|TInterface\\COMMON\\Indicator-Gray:14|t",
}
local MARKET_CONF = { good = "steady price", ok = "price looks fair, check it", shaky = "shaky price: old, few listed or swinging" }

-- "beta" before launch, nil after (0.9.46: the launch-week "early days" flag is gone)
function FA.MarketStage()
  local now, at = (time and time()) or 0, FA.LAUNCH_AT or 0
  if now < at then return "beta" end
end

local function marketData()
  local rows, read = {}, 0
  if FA.MarketRows then rows, read = FA.MarketRows(ForeverArtisanSettings and ForeverArtisanSettings.marketSort) end
  local hide = ForeverArtisanSettings and ForeverArtisanSettings.marketHideShaky
  local data = {}
  for _, row in ipairs(rows) do
    local c = row.conf or {}
    if not (hide and c.level == "shaky") then data[#data + 1] = row end
  end
  return data, read
end

function refreshMarket()
  local p = panel.market
  if p.showing then showTrend(p.showing) return end
  if p.watching then showWatch() return end
  local stage = FA.MarketStage()
  p.badge:SetText(stage and ("|cffff9020BETA|r") or "")
  p.note:SetText(stage == "beta" and ("|cffff9020These are beta Auction House prices.|r " .. GREY .. "They swing a lot, so treat the ranking as a rough guide until launch.|r")
    or (GREY .. (FA.VendorOnly and FA.VendorOnly() and "Recipes you know, in every profession, ranked by profit per craft at the vendor's price."
      or "Recipes you know, in every profession, ranked by profit per craft after the Auction House cut.") .. "|r"))
  p.source:SetText(FA.PriceSourceLines and table.concat(FA.PriceSourceLines(), "\n") or "")
  local okW, wline, wtip = false, nil, nil
  if FA.RecipeWatchLines then okW, wline, wtip = pcall(FA.RecipeWatchLines) end
  p.watch.text:SetText(okW and wline or ""); p.watch.tip = okW and wtip or nil
  p.watch:SetShown(okW and wline ~= nil)
  local data, read = marketData()
  p.data = data
  p.off = math.max(0, math.min(p.off or 0, #data - #p.rows))
  for i = #p.rows + 1, #(p.all or {}) do p.all[i].row = nil; p.all[i]:Hide() end
  for i, r in ipairs(p.rows) do
    local row = data[i + p.off]
    r.row = row
    if row then
      local rec = row.r
      r.icon:SetTexture(FA.UI.Icon(rec.itemId))
      r.left:SetText((row.prof.color and row.prof.color(rec) or "") .. rec.name .. ((rec.makes or 1) > 1 and (" x" .. rec.makes) or "") .. "|r"
        .. GREY .. "  " .. row.prof.name .. "|r")
      local tag = FA.HouseTag and FA.HouseCompare and FA.HouseTag(FA.HouseCompare(rec.itemId, rec.makes))
      local tr = FA.PriceTrend(rec.itemId)
      -- profit and return on every row; the one it's sorted by comes first
      local money = (row.profit >= 0 and (GREEN .. "+" .. FA.Money(row.profit)) or (RED .. FA.Money(row.profit))) .. "|r"
      local ret = row.ret and ((row.ret >= 0 and GREEN or RED) .. FA.ReturnText(row.ret) .. "|r") or ""
      local byReturn = ForeverArtisanSettings and ForeverArtisanSettings.marketSort == "return"
      local both = byReturn and (ret ~= "" and (ret .. GREY .. "  ·  |r") or "") .. money
        or money .. (ret ~= "" and (GREY .. "  ·  |r" .. ret) or "")
      -- short here ("goblin AH +51c"); the legend under the list says what gold means
      if tag then tag = tag:gsub("^better at goblin AH: ", "goblin AH "):gsub("^better at your AH: ", "your AH ") end
      r.right:SetText(((tr.dir == "up" or tr.dir == "down") and (ARROW[tr.dir] .. " ") or "")
        .. both .. (tag and (GOLD .. "  " .. tag .. "|r") or ""))
      -- the name gets what the numbers leave (it ends in "..." when it doesn't fit), so they never overlap
      local w = r.right.GetStringWidth and r.right:GetStringWidth()
      local rw = type(w) == "number" and w or 170
      r.left:SetWidth(math.max(110, 428 - 26 - 44 - rw - 10))
      r.dot:SetText(MARKET_DOT[(row.conf or {}).level or "shaky"])
      r:Show()
    else
      r:Hide()
    end
  end
  -- what the list is (crafts you already know, not recipes to buy) and that rows open a chart
  p.clickHint:SetText(("Crafts you know, by %s. Red loses money. Click one for its price chart and trend.")
    :format((ForeverArtisanSettings and ForeverArtisanSettings.marketSort == "return") and "return" or "profit"))
  p.clickHint:SetShown(#data > 0)
  p.empty:SetText(#data > 0 and ""
    or (read == 0 and "Learn a crafting profession and open its window once, so ForeverArtisan can read your recipes.")
    or (FA.MinProfit and FA.MinProfit() and ("Nothing makes at least " .. FA.Money(FA.MinProfit()) .. " a craft. Lower or clear the minimum below."))
    or "No prices yet for what you craft. Visit the Auction House, or scan with Auctionator.")
  p.hide:SetChecked(ForeverArtisanSettings and ForeverArtisanSettings.marketHideShaky and true or false)
  if p.ahSell then p.ahSell:SetChecked(not FA.VendorOnly()); p.vendor:SetChecked(FA.VendorOnly()) end
  local byReturn = ForeverArtisanSettings and ForeverArtisanSettings.marketSort == "return"
  p.sortBtn:SetText(byReturn and "Sort: best return" or "Sort: most profit")
  if p.min.Sync and not p.min:HasFocus() then p.min:Sync() end
end

---------------------------------------------------------------- Market: one craft's price trend
-- Click a Market row: a 14-day chart of what it sells for (each day's lowest price at your Auction
-- House), whether it's trending up or down, and the same for each material.
local CHART_W, CHART_H, CHART_DAYS = 380, 130, 14

-- "up 12% this week" (green/red as good for the seller), or why there's no trend yet.
-- withTurn adds the last move when it went the other way: "down 16% this week, up 29% since yesterday",
-- so the words match the chart's last segment.
local function moveWords(dir, frac, sellerView, tail)
  local pct = math.floor(math.abs(frac) * 100 + 0.5)
  -- for something you sell, up is good; for a material you buy, down is good
  local good = (dir == "up") == (sellerView and true or false)
  return (good and GREEN or RED) .. dir .. " " .. pct .. "% " .. tail .. "|r"
end
local function trendWords(t, sellerView, withTurn)
  if not t or not t.now then return GREY .. "no prices seen yet|r" end
  if not t.dir then return GREY .. "one day seen so far: check back after another scan|r" end
  local week = (t.dir == "flat") and (GREY .. "steady this week|r") or moveWords(t.dir, t.change, sellerView, "this week")
  local flat = FA.TREND_FLAT or 0.05
  local turn = t.step and ((t.step > flat and "up") or (t.step < -flat and "down")) or nil
  if withTurn and turn and turn ~= t.dir then
    local today = FA.Day and FA.Day() or 0
    local since = (t.prevDay == (t.last or today) - 1) and "since yesterday"
      or ("since " .. date("%b ", t.prevDay * 86400) .. tonumber(date("%d", t.prevDay * 86400)))
    week = week .. GREY .. ", |r" .. moveWords(turn, t.step, sellerView, since)
  end
  return week
end
FA.TrendWords = trendWords

-- line (default) or bar chart, remembered; bars only when the client can't draw lines
local function chartMode()
  local m = ForeverArtisanSettings and ForeverArtisanSettings.marketChart
  if not (panel.market.detail and panel.market.detail.canLine) then return "bar" end
  return m == "bar" and "bar" or "line"
end

local function trendArrow(t)
  return t and t.dir and ARROW[t.dir] or ""
end

function showTrend(row, chartId)
  local p = panel.market
  local d = p.detail
  if p.showing ~= row then d.chartId = nil end
  p.showing = row
  if chartId ~= nil then d.chartId = (chartId ~= row.r.itemId) and chartId or nil end
  for _, w in ipairs(p.listParts) do w:Hide() end
  d:Show()
  local rec = row.r
  d.title:SetText((row.prof.color and row.prof.color(rec) or "") .. rec.name .. "|r" .. GREY .. "  " .. row.prof.name .. "|r")
  -- the chart shows the craft, or the material you clicked; the line above it says which
  local mat
  for _, g in ipairs(rec.reagents or {}) do if d.chartId and g.id == d.chartId then mat = g end end
  if not mat then d.chartId = nil end
  local t = FA.PriceTrend(mat and mat.id or rec.itemId)
  d.trend = t
  if mat then
    local now = t.now or (FA.AHPrice and FA.AHPrice(mat.id))
    d.sells:SetText(GOLD .. "Chart: " .. (mat.name or "material") .. "|r  costs " .. (now and FA.Money(now) or "?") .. " each  ·  "
      .. trendWords(t, false, true) .. (t.listed and (GREY .. "  ·  " .. t.listed .. " listed|r") or ""))
  else
    d.sells:SetText(GOLD .. "Chart: " .. rec.name .. "|r  sells for " .. (t.now and FA.Money(t.now) or (row.sale and FA.Money(row.sale)) or "?")
      .. " each  ·  " .. trendWords(t, true, true) .. (t.listed and (GREY .. "  ·  " .. t.listed .. " listed|r") or ""))
  end
  local byDay, hi, lo = {}, 0, nil
  for _, e in ipairs(t.days) do
    byDay[e.day] = e
    if e.p > hi then hi = e.p end
    if not lo or e.p < lo then lo = e.p end
  end
  local today = FA.Day and FA.Day() or 0
  local bw = math.floor(CHART_W / CHART_DAYS)
  local mode = chartMode()
  d.lineBtn:SetEnabled(d.canLine and mode ~= "line"); d.barBtn:SetEnabled(d.canLine and mode ~= "bar")
  d.lineBtn:SetShown(d.canLine); d.barBtn:SetShown(d.canLine)
  -- bars start at 0 (sizes compare); the line spans low to high (the shape shows the trend)
  local bot, top = 0, hi
  if mode == "line" and lo then
    local pad = math.max(1, math.floor((hi - lo) * 0.15 + 0.5))
    if hi == lo then pad = math.max(1, math.floor(hi * 0.1 + 0.5)) end
    bot, top = math.max(0, lo - pad), hi + pad
  end
  local function y(pr) return (top > bot) and ((pr - bot) / (top - bot) * (CHART_H - 4) + 2) or (CHART_H / 2) end
  local prevX, prevY, nLine = nil, nil, 0
  for i = 1, CHART_DAYS do
    local bar, dot = d.bars[i], d.dots[i]
    local e = byDay[today - (CHART_DAYS - i)]
    local latest = e and (i == CHART_DAYS or (t.last and e.day == t.last))
    bar:Hide(); dot:Hide()
    if e and hi > 0 then
      if mode == "bar" then
        bar:SetHeight(math.max(2, math.floor(CHART_H * e.p / hi + 0.5)))
        -- the latest day stands out; the rest in brand gold
        if latest then bar:SetColorTexture(1, 0.82, 0, 0.95) else bar:SetColorTexture(0.83, 0.66, 0.31, 0.7) end
        bar:Show()
      else
        local x, yy = (i - 1) * bw + bw / 2, y(e.p)
        dot:ClearAllPoints(); dot:SetPoint("CENTER", d.chart, "BOTTOMLEFT", x, yy)
        dot:SetSize(latest and 8 or 6, latest and 8 or 6)
        if latest then dot:SetColorTexture(1, 0.82, 0, 1) else dot:SetColorTexture(0.83, 0.66, 0.31, 1) end
        dot:Show()
        -- a line from the last day with a price, across any days without one
        if prevX then
          nLine = nLine + 1
          local ln = d.lines[nLine]
          ln:SetStartPoint("BOTTOMLEFT", d.chart, prevX, prevY)
          ln:SetEndPoint("BOTTOMLEFT", d.chart, x, yy)
          ln:Show()
        end
        prevX, prevY = x, yy
      end
    end
    d.hits[i].e = e
  end
  for k = nLine + 1, #d.lines do d.lines[k]:Hide() end
  -- the week before's average: what "up/down this week" is measured against
  if t.base and hi > 0 then
    local by = (mode == "bar") and (CHART_H * t.base / hi) or y(t.base)
    d.avg:ClearAllPoints(); d.avg:SetPoint("BOTTOMLEFT", d.chart, "BOTTOMLEFT", 0, by); d.avg:SetPoint("RIGHT", d.chart, "RIGHT", 0, 0)
    d.avg:Show()
    d.avgText:ClearAllPoints(); d.avgText:SetPoint("BOTTOMLEFT", d.chart, "BOTTOMLEFT", 4, by + 2)
    d.avgText:SetText("week before: " .. FA.Money(math.floor(t.base + 0.5)))
    d.avgText:Show()
  else
    d.avg:Hide(); d.avgText:Hide()
  end
  d.hiText:SetText(hi > 0 and FA.Money(top) or "")
  d.loText:SetText(hi > 0 and (bot > 0 and FA.Money(bot) or "0") or "")
  d.empty:SetText(#t.days == 0 and "No prices seen for this yet. Scan the Auction House (or browse it) and the chart fills in, one point a day." or "")
  -- materials: what each costs now and which way it's going; click one to chart it
  local n = 0
  for _, g in ipairs(rec.reagents or {}) do
    n = n + 1
    local b = d.matBtns[n]
    if not b then break end
    local mt = FA.PriceTrend(g.id)
    local now = mt.now or (FA.AHPrice and FA.AHPrice(g.id))
    local on = (d.chartId == g.id)
    b.id = g.id
    b.text:SetText((on and (GOLD .. "> |r") or "") .. ("%s%dx %s|r  %s  %s %s"):format("|cffffffff", g.n or 1, g.name or ("item " .. tostring(g.id)),
      now and FA.Money(now) or (GREY .. "no price|r"), trendArrow(mt), trendWords(mt, false)))
    b:Show()
  end
  for k = n + 1, #d.matBtns do d.matBtns[k]:Hide() end
  n = math.min(n, #d.matBtns)
  d.mats:SetText(n == 0 and (GREY .. "No materials listed.|r") or "")
  d.profit:ClearAllPoints()
  d.profit:SetPoint("TOPLEFT", d, "TOPLEFT", 16, -64 - CHART_H - 50 - math.max(1, n) * 18 - 10)
  d.profit:SetText("Profit per craft now: " .. (row.profit >= 0 and (GREEN .. "+" .. FA.Money(row.profit)) or (RED .. FA.Money(row.profit))) .. "|r"
    .. GREY .. "  (after the Auction House cut)|r")
  d.ah:SetEnabled(FA.AuctionHouseOpen and FA.AuctionHouseOpen() and true or false)
end

-- recipe watch list (RecipeWatch.lua): what's on the Auction House that you don't know yet
local WATCH_ROWS = 15
local function hideWatch()
  local p = panel.market
  p.watching = nil
  p.wview:Hide()
  for _, w in ipairs(p.listParts) do w:Show() end
  refreshMarket()
end

function showWatch()
  local p = panel.market
  local v = p.wview
  p.watching = true
  for _, w in ipairs(p.listParts) do w:Hide() end
  v:Show()
  local all = FA.RecipeWatchList and FA.RecipeWatchList() or {}
  local tr = FA.LearnedTrades and FA.LearnedTrades() or {}
  -- who's on the list (you first, then most recipes), and the one picked with the filter button
  local counts, order = {}, {}
  for _, e in ipairs(all) do
    local k = e.who or "you"
    if not counts[k] then counts[k] = 0; order[#order + 1] = k end
    counts[k] = counts[k] + 1
  end
  table.sort(order, function(a, b)
    if (a == "you") ~= (b == "you") then return a == "you" end
    if counts[a] ~= counts[b] then return counts[a] > counts[b] end
    return a < b
  end)
  v.order, v.counts = order, counts
  if v.filter and not counts[v.filter] then v.filter = nil end
  local list = all
  if v.filter then
    list = {}
    for _, e in ipairs(all) do if (e.who or "you") == v.filter then list[#list + 1] = e end end
  end
  v.filterBtn:SetText(v.filter and ((v.filter == "you" and "You" or v.filter) .. " (" .. counts[v.filter] .. ")  >")
    or ("All characters (" .. #all .. ")  >"))
  v.filterBtn:SetShown(#order > 1 or v.filter ~= nil)
  v.data = list
  v.off = math.max(0, math.min(v.off or 0, #list - WATCH_ROWS))
  for i, r in ipairs(v.rows) do
    local e = list[i + v.off]
    r.e = e
    if e then
      local req = FA.RecipeWatchReq and FA.RecipeWatchReq(e)
      -- the skill of whoever it's for (you, or the alt in e.who)
      local have = e.whoRank or (tr[e.prof:lower()] and tr[e.prof:lower()].rank)
      r.icon:SetTexture(FA.UI.Icon(e.id))
      -- "Recipe: " / "Pattern: " is dropped here (the title says what they are), so the name and who it's
      -- for fit; the hover shows the whole item
      local short = e.name:gsub("^%a+: ", "")
      -- learnable now: the name in the color it is at their skill (the game's numbers)
      local rec = e.ready and FA.RecipeForName and FA.RecipeForName(short)
      local col = rec and FA.BandColor and FA.BandColor(rec, have)
      if col then short = FA.BAND_COL[col] .. short .. "|r" end
      -- "for Medz" only on the All list: once you've picked a character, every row is theirs
      r.left:SetText((e.ready and "" or GREY) .. short .. "|r" .. ((e.who and not v.filter) and (GOLD .. "  for " .. e.who .. "|r") or ""))
      local npcText, cheaper = FA.RecipeNpcText and FA.RecipeNpcText(e)
      r.right:SetText(FA.Money(e.price) .. GREY .. " AH|r"
        .. (npcText and ((cheaper and GREEN or GREY) .. "  ·  " .. npcText .. "|r") or "")
        .. (req and (GREY .. "  ·  " .. ((have and have < req) and (RED .. "needs " .. req .. "|r") or ("needs " .. req))) or "") .. "|r")
      -- the name takes whatever the prices leave
      local rw = r.right.GetStringWidth and r.right:GetStringWidth()
      r.left:SetWidth(math.max(160, 388 - (tonumber(rw) or 200)))
      r:Show()
    else
      r:Hide()
    end
  end
  v.empty:SetShown(#list == 0)
  v.hint:SetText(GREY .. (#list > WATCH_ROWS and ("Scroll for more. ") or "")
    .. "Green: cheaper at a trainer or vendor (hover for who). Red: the skill is too low for it. Click to search the Auction House, right-click for a waypoint.|r")
end

local function buildWatch(p)
  local v = CreateFrame("Frame", nil, p)
  v:SetPoint("TOPLEFT", 0, -80); v:SetPoint("BOTTOMRIGHT", 0, 0)
  v:Hide()
  p.wview = v
  v.back = CreateFrame("Button", nil, v, "UIPanelButtonTemplate")
  v.back:SetSize(80, 22); v.back:SetPoint("TOPLEFT", 16, -4); v.back:SetText("< Back")
  v.back:SetScript("OnClick", hideWatch)
  v.title = Txt(v, "GameFontNormal", 104, -8, 170, GOLD .. "Recipes on the AH|r")
  -- one character at a time: All, then each of yours on the list (click to step, right-click to go back)
  v.filterBtn = CreateFrame("Button", nil, v, "UIPanelButtonTemplate")
  v.filterBtn:SetSize(170, 22); v.filterBtn:SetPoint("TOPRIGHT", -16, -4)
  v.filterBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  v.filterBtn:SetScript("OnClick", function(_, button)
    local list = { false }
    for _, k in ipairs(v.order or {}) do list[#list + 1] = k end
    local at = 1
    for i, k in ipairs(list) do if k == (v.filter or false) then at = i end end
    at = button == "RightButton" and (at - 2) % #list + 1 or at % #list + 1
    v.filter = list[at] or nil
    v.off = 0
    showWatch()
  end)
  v.filterBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Show one character's recipes")
    GameTooltip:AddLine("Click for the next character, right-click to go back.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  v.filterBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  v.rows = {}
  for i = 1, WATCH_ROWS do
    local r = CreateFrame("Button", nil, v)
    r:SetSize(428, 22); r:SetPoint("TOPLEFT", 16, -36 - (i - 1) * 24)
    r:SetHighlightTexture(FA.UI.HIGHLIGHT, "ADD")
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(18, 18); r.icon:SetPoint("LEFT", 2, 0)
    r.left = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    r.left:SetPoint("LEFT", 26, 0); r.left:SetWidth(200); r.left:SetJustifyH("LEFT"); r.left:SetWordWrap(false)
    r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.right:SetPoint("RIGHT", -4, 0); r.right:SetJustifyH("RIGHT")
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(self, button)
      if not self.e then return end
      if button == "RightButton" then
        local src = FA.RecipeNpcSource and FA.RecipeNpcSource(self.e)
        if src and src.npc and FA.Vendors and FA.Vendors.waypoint then FA.Vendors.waypoint(src.npc)
        else print(PREFIX .. "No trainer or vendor you've met sells " .. self.e.name .. ".") end
        return
      end
      if FA.AuctionHouseOpen and FA.AuctionHouseOpen() and FA.SearchAH then
        FA.SearchAH(self.e.name)
      else
        print(PREFIX .. "Open the Auction House, then click " .. self.e.name .. " to search for it.")
      end
    end)
    r:SetScript("OnEnter", function(self)
      if not self.e then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetItemByID(self.e.id)
      GameTooltip:AddLine(" ")
      GameTooltip:AddLine("Auction House: " .. FA.Money(self.e.price) .. " (cheapest seen)", 1, 1, 1)
      local e = self.e
      GameTooltip:AddLine("For: " .. (e.who or "you") .. " (" .. e.prof .. (e.whoRank and (" " .. e.whoRank) or "") .. ")"
        .. ((e.others or 0) > 0 and ("  ·  " .. e.others .. " more of your characters could use it") or ""), 0.83, 0.66, 0.31, true)
      local rec = FA.RecipeForName and FA.RecipeForName((e.name:gsub("^%a+: ", "")))
      local band = rec and FA.BandLine and FA.BandLine(rec)
      if band then
        GameTooltip:AddLine(band, 1, 1, 1, true)
        local tr = FA.LearnedTrades and FA.LearnedTrades()[e.prof:lower()]
        local st = FA.BandStatus(rec, e.whoRank or (tr and tr.rank))
        if st then GameTooltip:AddLine(st, 1, 1, 1, true) end
      end
      local npcText, cheaper, src = nil, nil, nil
      if FA.RecipeNpcText then npcText, cheaper, src = FA.RecipeNpcText(self.e) end
      if src then
        GameTooltip:AddLine((src.kind == "trainer" and "Trainer: " or "Vendor: ") .. src.npc.n .. ", " .. (src.npc.z or "?")
          .. "  " .. (src.price and FA.Money(src.price) or "price not seen yet") .. (src.questie and " (from Questie)" or ""),
          cheaper and 0.25 or 1, 1, cheaper and 0.25 or 1, true)
        if cheaper then GameTooltip:AddLine("Cheaper there than on the Auction House.", 0.25, 1, 0.25) end
        GameTooltip:AddLine("Right-click for a waypoint to them.", 0.5, 0.75, 1, true)
      else
        GameTooltip:AddLine("No trainer or vendor you've met sells it.", 0.6, 0.6, 0.6, true)
      end
      GameTooltip:AddLine("Click with the Auction House open to search for it.", 0.5, 0.75, 1, true)
      GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:Hide()
    v.rows[i] = r
  end
  v:EnableMouseWheel(true)
  v:SetScript("OnMouseWheel", function(_, delta)
    if not p.watching then return end
    v.off = math.max(0, math.min((v.off or 0) - delta * 3, #(v.data or {}) - WATCH_ROWS))
    showWatch()
  end)
  v.empty = Txt(v, "GameFontDisable", 16, -60, 428, "Nothing yet. Browse the Auction House or run an Auctionator scan.")
  v.hint = Txt(v, "GameFontDisableSmall", 16, -36 - WATCH_ROWS * 24 - 8, 428)
end

local function hideTrend()
  local p = panel.market
  p.showing = nil
  p.detail:Hide()
  for _, w in ipairs(p.listParts) do w:Show() end
  refreshMarket()
end

local function buildTrend(p)
  local d = CreateFrame("Frame", nil, p)
  d:SetPoint("TOPLEFT", 0, -80); d:SetPoint("BOTTOMRIGHT", 0, 0)
  d:Hide()
  p.detail = d
  d.back = CreateFrame("Button", nil, d, "UIPanelButtonTemplate")
  d.back:SetSize(80, 22); d.back:SetPoint("TOPLEFT", 16, -4); d.back:SetText("< Back")
  d.back:SetScript("OnClick", hideTrend)
  d.title = Txt(d, "GameFontNormal", 104, -8, 230)
  d.title:SetWordWrap(false)
  d.sells = Txt(d, "GameFontHighlightSmall", 16, -36, 428)
  -- chart: a frame with a faint background and baseline, the highest price at top left
  local c = CreateFrame("Frame", nil, d)
  c:SetSize(CHART_W, CHART_H); c:SetPoint("TOPLEFT", 48, -64)
  local bg = c:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0, 0, 0, 0.35)
  local base = c:CreateTexture(nil, "BORDER"); base:SetHeight(1); base:SetPoint("BOTTOMLEFT"); base:SetPoint("BOTTOMRIGHT")
  base:SetColorTexture(0.6, 0.6, 0.6, 0.8)
  d.hiText = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  d.hiText:SetPoint("TOPRIGHT", c, "TOPLEFT", -4, 0)
  local lo = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  lo:SetPoint("BOTTOMRIGHT", c, "BOTTOMLEFT", -4, 0)
  d.loText = lo
  local left = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  left:SetPoint("TOPLEFT", c, "BOTTOMLEFT", 0, -3); left:SetText("2 weeks ago")
  local right = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  right:SetPoint("TOPRIGHT", c, "BOTTOMRIGHT", 0, -3); right:SetText("today")
  d.chart = c
  -- a faint line at the week before's average, labeled, so "up/down this week" has something to point at
  d.avg = c:CreateTexture(nil, "BORDER"); d.avg:SetHeight(1); d.avg:SetColorTexture(0.75, 0.75, 0.75, 0.45); d.avg:Hide()
  d.avgText = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); d.avgText:Hide()
  -- Line or Bars, top right; the choice is remembered
  d.canLine = type(c.CreateLine) == "function"
  local function setMode(m)
    ForeverArtisanSettings = ForeverArtisanSettings or {}
    ForeverArtisanSettings.marketChart = m
    if p.showing then showTrend(p.showing) end
  end
  d.barBtn = CreateFrame("Button", nil, d, "UIPanelButtonTemplate")
  d.barBtn:SetSize(56, 22); d.barBtn:SetPoint("TOPRIGHT", -16, -4); d.barBtn:SetText("Bars")
  d.barBtn:SetScript("OnClick", function() setMode("bar") end)
  d.lineBtn = CreateFrame("Button", nil, d, "UIPanelButtonTemplate")
  d.lineBtn:SetSize(56, 22); d.lineBtn:SetPoint("RIGHT", d.barBtn, "LEFT", -4, 0); d.lineBtn:SetText("Line")
  d.lineBtn:SetScript("OnClick", function() setMode("line") end)
  d.lines, d.dots = {}, {}
  for i = 1, CHART_DAYS do
    local dot = c:CreateTexture(nil, "OVERLAY")
    dot:Hide()
    d.dots[i] = dot
    if d.canLine and i < CHART_DAYS then
      local ln = c:CreateLine(nil, "ARTWORK")
      ln:SetThickness(2); ln:SetColorTexture(0.83, 0.66, 0.31, 0.9)
      ln:Hide()
      d.lines[i] = ln
    end
  end
  d.bars, d.hits = {}, {}
  local bw = math.floor(CHART_W / CHART_DAYS)
  for i = 1, CHART_DAYS do
    local bar = c:CreateTexture(nil, "ARTWORK")
    bar:SetWidth(bw - 4); bar:SetPoint("BOTTOMLEFT", (i - 1) * bw + 2, 1)
    bar:Hide()
    d.bars[i] = bar
    -- a hover area per day (the whole column), so short bars are easy to point at
    local hit = CreateFrame("Frame", nil, c)
    hit:SetSize(bw, CHART_H); hit:SetPoint("BOTTOMLEFT", (i - 1) * bw, 0)
    hit:EnableMouse(true)
    hit:SetScript("OnEnter", function(self)
      local e = self.e
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      local ago = CHART_DAYS - i
      GameTooltip:AddLine(ago == 0 and "Today" or ago == 1 and "Yesterday" or (ago .. " days ago"))
      if e then
        GameTooltip:AddLine("Lowest price: " .. FA.Money(e.p), 1, 1, 1)
        if e.q then GameTooltip:AddLine(e.q .. " listed", 1, 1, 1) end
      else
        GameTooltip:AddLine("No prices seen that day.", 0.6, 0.6, 0.6)
      end
      GameTooltip:Show()
    end)
    hit:SetScript("OnLeave", function() GameTooltip:Hide() end)
    d.hits[i] = hit
  end
  d.empty = Txt(c, "GameFontDisable", 20, -40, CHART_W - 40)
  d.empty:SetJustifyH("CENTER")

  Txt(d, "GameFontNormal", 16, -64 - CHART_H - 30, nil, GOLD .. "Materials|r" .. GREY .. "  (click one to chart it, click again for the craft)|r")
  d.mats = Txt(d, "GameFontHighlightSmall", 16, -64 - CHART_H - 50, 428)
  d.matBtns = {}
  for i = 1, 6 do
    local b = CreateFrame("Button", nil, d)
    b:SetSize(428, 16); b:SetPoint("TOPLEFT", 14, -64 - CHART_H - 48 - (i - 1) * 18)
    b:SetHighlightTexture(FA.UI.HIGHLIGHT, "ADD")
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", 2, 0); b.text:SetJustifyH("LEFT"); b.text:SetWidth(424); b.text:SetWordWrap(false)
    b:SetScript("OnClick", function(self)
      local row = p.showing
      if row then showTrend(row, (d.chartId == self.id) and row.r.itemId or self.id) end
    end)
    b:Hide()
    d.matBtns[i] = b
  end
  -- below the materials, however many there are
  d.profit = d:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  d.profit:SetPoint("TOPLEFT", d.mats, "BOTTOMLEFT", 0, -12); d.profit:SetWidth(428); d.profit:SetJustifyH("LEFT")

  d.open = CreateFrame("Button", nil, d, "UIPanelButtonTemplate")
  d.open:SetSize(130, 24); d.open:SetPoint("TOPLEFT", d.profit, "BOTTOMLEFT", 0, -12); d.open:SetText("Open recipe")
  d.open:SetScript("OnClick", function() local row = p.showing; if row and row.prof.open then row.prof.open(row.r) end end)
  d.ah = CreateFrame("Button", nil, d, "UIPanelButtonTemplate")
  d.ah:SetSize(170, 24); d.ah:SetPoint("LEFT", d.open, "RIGHT", 8, 0); d.ah:SetText("Search Auction House")
  d.ah:SetScript("OnClick", function() local row = p.showing; if row and FA.SearchAH then FA.SearchAH(row.r.name) end end)
  if d.ah.SetMotionScriptsWhileDisabled then d.ah:SetMotionScriptsWhileDisabled(true) end
  FA.UI.Tip(d.ah, function()
    GameTooltip:AddLine("Search Auction House")
    GameTooltip:AddLine("Puts the name in the Auction House search box (you press Search). Open the Auction House first.", 1, 1, 1, true)
  end)
  local note = d:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  note:SetPoint("TOPLEFT", d.open, "BOTTOMLEFT", 0, -12); note:SetWidth(428); note:SetJustifyH("LEFT")
  note:SetText("Each day is that day's lowest price at your faction's Auction House, from your scans and visits. Hover a day for its price and how many were listed.")
end
FA.MarketTrend = function(row) if panel and panel.market then showTrend(row) end end -- for the test suite

local function buildMarketTab(p)
  panel.market = p
  p.head = Head(p, -8, "Market")
  p.badge = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  p.badge:SetPoint("LEFT", p.head, "RIGHT", 8, 0)
  p.note = Txt(p, "GameFontHighlightSmall", 16, -28, 428)
  -- recipe watch (RecipeWatch.lua): recipes you don't know, seen on the Auction House
  p.watch = CreateFrame("Frame", nil, p)
  p.watch:SetSize(220, 16); p.watch:SetPoint("TOPRIGHT", -16, -8)
  p.watch.text = p.watch:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  p.watch.text:SetPoint("RIGHT", 0, 0); p.watch.text:SetJustifyH("RIGHT")
  p.watch:EnableMouse(true)
  p.watch:SetScript("OnEnter", function(self)
    if not self.tip then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    for j, l in ipairs(self.tip) do
      if j == 1 then GameTooltip:AddLine(l) else GameTooltip:AddLine(l, 1, 1, 1, true) end
    end
    GameTooltip:Show()
  end)
  p.watch:SetScript("OnLeave", function() GameTooltip:Hide() end)
  p.watch:SetScript("OnMouseUp", function() GameTooltip:Hide(); if showWatch then showWatch() end end)
  p.source = Txt(p, "GameFontDisableSmall", 16, -58, 428)
  p.rows, p.all = {}, {}
  for i = 1, MARKET_MAX do
    local r = CreateFrame("Button", nil, p)
    r:SetSize(428, 22); r:SetPoint("TOPLEFT", 16, MARKET_TOP - (i - 1) * 24)
    r:SetHighlightTexture(FA.UI.HIGHLIGHT, "ADD")
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(18, 18); r.icon:SetPoint("LEFT", 2, 0)
    r.left = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    r.left:SetPoint("LEFT", 26, 0); r.left:SetWidth(250); r.left:SetJustifyH("LEFT"); r.left:SetWordWrap(false)
    -- a "next page" arrow at the end of every row says there's more behind it
    r.chart = r:CreateTexture(nil, "OVERLAY"); r.chart:SetSize(22, 22); r.chart:SetPoint("RIGHT", 2, 0)
    r.chart:SetTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
    r.dot = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    r.dot:SetPoint("RIGHT", -24, 0)
    r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.right:SetPoint("RIGHT", -44, 0); r.right:SetJustifyH("RIGHT")
    r:SetScript("OnClick", function(self)
      if self.row then showTrend(self.row) end
    end)
    r:SetScript("OnEnter", function(self)
      local row = self.row
      if not row then return end
      local c = row.conf or {}
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(row.r.name)
      GameTooltip:AddLine(row.prof.name, 1, 1, 1)
      GameTooltip:AddDoubleLine("Materials", FA.Money(row.cost or 0), 1, 1, 1, 1, 1, 1)
      if row.sale then GameTooltip:AddDoubleLine("Sells for (Auction House)", FA.Money(row.sale * (row.r.makes or 1)), 1, 1, 1, 1, 1, 1) end
      if row.vend then GameTooltip:AddDoubleLine("Vendor pays", FA.Money(row.vend * (row.r.makes or 1)), 1, 1, 1, 1, 1, 1) end
      GameTooltip:AddDoubleLine("Profit after the cut", FA.Money(row.profit), 1, 1, 1, 1, 1, 1)
      if row.ret then GameTooltip:AddDoubleLine("Return on the materials", FA.ReturnText(row.ret), 1, 1, 1, 1, 1, 1) end
      -- what one craft would bring disenchanted instead (Core Disenchant.lua, beta)
      if FA.DisenchantRowLines then pcall(FA.DisenchantRowLines, GameTooltip, row.r.itemId, row.r.makes, row.cost) end
      GameTooltip:AddLine(" ")
      local col = c.level == "good" and GREEN or c.level == "ok" and "|cffffff00" or GREY
      GameTooltip:AddLine(col .. (MARKET_CONF[c.level or "shaky"]) .. "|r")
      GameTooltip:AddLine("Click for its price chart.", 0.5, 0.75, 1, true)
      GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:Hide()
    p.all[i] = r
    if i <= MARKET_ROWS then p.rows[i] = r end
  end
  p:EnableMouseWheel(true)
  p:SetScript("OnMouseWheel", function(_, delta)
    p.off = math.max(0, math.min((p.off or 0) - delta * 3, #(p.data or {}) - #p.rows))
    refreshMarket()
  end)
  p.empty = Txt(p, "GameFontDisable", 16, -140, 428)
  p.empty:SetJustifyH("CENTER")
  p.hide = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
  p.hide:SetSize(24, 24); p.hide:SetPoint("TOPLEFT", 14, MARKET_TOP - MARKET_ROWS * 24 - 6)
  -- the words sit on the box's middle, and clicking them ticks it too (same as every other checkbox)
  local hl = p.hide:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  hl:SetPoint("LEFT", p.hide, "RIGHT", 2, 0); hl:SetText("Hide shaky prices")
  p.hide:SetHitRectInsets(0, -((hl:GetStringWidth() or 110) + 4), 0, 0)
  p.hide:SetScript("OnClick", function(self)
    ForeverArtisanSettings = ForeverArtisanSettings or {}
    ForeverArtisanSettings.marketHideShaky = self:GetChecked() and true or nil
    p.off = 0
    refreshMarket()
  end)
  -- sort: most profit or best return (return on the materials); both show on every row
  p.sortBtn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
  p.sortBtn:SetSize(138, 22); p.sortBtn:SetPoint("TOPLEFT", 160, MARKET_TOP - MARKET_ROWS * 24 - 6)
  p.sortBtn:SetScript("OnClick", function()
    ForeverArtisanSettings = ForeverArtisanSettings or {}
    ForeverArtisanSettings.marketSort = ForeverArtisanSettings.marketSort ~= "return" and "return" or nil
    p.off = 0
    refreshMarket()
  end)
  FA.UI.Tip(p.sortBtn, function()
    GameTooltip:AddLine("Most profit or best return")
    GameTooltip:AddLine("Best return: +150% means 1g of materials brings back 2g 50s. Every row shows both the profit per craft and the return.", 1, 1, 1, true)
  end)
  -- the player's own minimum profit per craft (shared with every profession's Best crafts)
  local ml = Txt(p, "GameFontHighlightSmall", 306, MARKET_TOP - MARKET_ROWS * 24 - 11, 64, "Hide under")
  p.min = FA.UI.MoneyBox(p, 70, function() return FA.MinProfit() end, function(v) FA.SetMinProfit(v); p.off = 0; refreshMarket() end)
  p.min:SetPoint("TOPLEFT", 372, MARKET_TOP - MARKET_ROWS * 24 - 7)
  FA.UI.Tip(p.min, function()
    GameTooltip:AddLine("Minimum profit per craft")
    GameTooltip:AddLine("Type an amount like 50s, 1g or 1g 20s (a number alone is silver). Crafts that make less are hidden here and in every profession's Best crafts. Empty shows everything.", 1, 1, 1, true)
  end)
  -- sell at the Auction House or to a vendor, one or the other, shared with every profession's Best crafts
  -- (0.9.56; Kerry: "a checkbox for sell to AH, and sell to vendor ... either or")
  local function Box(x, label, vendor, tip)
    local c = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
    c:SetSize(24, 24); c:SetPoint("TOPLEFT", x, MARKET_TOP - MARKET_ROWS * 24 - 30)
    local fs = c:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetPoint("LEFT", c, "RIGHT", 2, 0); fs:SetText(label)
    c:SetHitRectInsets(0, -((fs:GetStringWidth() or 150) + 4), 0, 0)
    c.label = label
    c:SetScript("OnClick", function() FA.SetVendorOnly(vendor); p.off = 0; refreshMarket() end)
    FA.UI.Tip(c, function() GameTooltip:AddLine(label); GameTooltip:AddLine(tip, 1, 1, 1, true) end)
    return c
  end
  p.ahSell = Box(14, "Sell at the Auction House", false,
    "Profit and return at Auction House prices, after its cut. Every profession's Best crafts follows it.")
  p.vendor = Box(240, "Sell to a vendor", true,
    "Profit and return at the vendor's price, for crafts you'll vendor rather than list. Every profession's Best crafts follows it.")
  -- say it big, right above the list: rows open a price chart
  p.clickHint = Txt(p, "GameFontNormal", 16, -82, 428,
    "Click any craft to see its price chart and whether it's trending up or down.")
  local help = Txt(p, "GameFontDisableSmall", 16, MARKET_TOP - MARKET_ROWS * 24 - 62, 428,
    "Arrows: the price is up or down this week. Dots: green steady price, yellow check it, gray shaky. "
    .. GOLD .. "Gold:|r a goblin Auction House pays that much more.")
  p.listParts = { p.hide, p.ahSell, p.vendor, help, p.empty, p.clickHint }
  for _, r in ipairs(p.all) do p.listParts[#p.listParts + 1] = r end
  -- under the list: they move down when the panel is dragged taller (0.9.49)
  local y = MARKET_TOP - MARKET_ROWS * 24
  p.under = { { p.hide, 14, y - 6 }, { p.sortBtn, 160, y - 6 }, { ml, 306, y - 11 }, { p.min, 372, y - 7 }, { p.ahSell, 14, y - 30 }, { p.vendor, 240, y - 30 }, { help, 16, y - 62 } }
  buildTrend(p)
  buildWatch(p)
end

local function buildInfoTab(p)
  Head(p, -8, "About")
  local about = {
    { "Version", FA.Version() },
    { "Built for", "WoW Forever" .. (GetBuildInfo and (" " .. (select(1, GetBuildInfo()) or "")) or "") },
    { "License", "Free to download and use. All rights reserved." },
  }
  for i, l in ipairs(about) do
    local y = -30 - (i - 1) * 18
    Txt(p, "GameFontDisable", 16, y, 90, l[1])
    Txt(p, "GameFontHighlight", 110, y, 330, l[2])
  end

  Head(p, -100, "Contact")
  -- until launch day the Discord gets a call-out
  panel.discordNews = Txt(p, "GameFontHighlight", 16, -122, 428,
    FA.Prelaunch() and (GREEN .. "The Discord is now live.|r Send your ideas before the November 4 launch.") or "")
  local y0 = FA.Prelaunch() and -146 or -122
  Txt(p, "GameFontHighlightSmall", 16, y0, 428, "Questions, bug reports and ideas: the ForeverArtisan Discord")
  panel.discord = CopyBox(p, FA.DISCORD, 300, "ForeverArtisan Discord", "Questions, bug reports and ideas, and release news.")
  panel.discord:SetPoint("TOPLEFT", 22, y0 - 16)
  Txt(p, "GameFontHighlightSmall", 16, y0 - 46, 428, "Guides, the changelog and the bug form: the site")
  panel.site = CopyBox(p, FA.WEBSITE, 300, "foreverartisan.app", "Guides, the changelog, ideas and the bug form.")
  panel.site:SetPoint("TOPLEFT", 22, y0 - 62)

  -- a quiet way to back it: no popups, never unlocks anything
  Head(p, y0 - 96, "Support")
  Txt(p, "GameFontHighlightSmall", 16, y0 - 118, 428, "If ForeverArtisan made your grind easier, your support is appreciated:")
  panel.support = CopyBox(p, FA.SUPPORT, 300, "Support ForeverArtisan",
    "Tip any amount or join monthly. Backers get an Artisan role in Discord and their name on the site. Support never unlocks features.")
  panel.support:SetPoint("TOPLEFT", 22, y0 - 134)
  Txt(p, "GameFontDisableSmall", 16, y0 - 162, 428, "The game can't open links: click a box, press Ctrl+C, then paste it in your browser.")

  -- the newest releases, from the same lines as the What's new note in chat
  Head(p, y0 - 192, "What's new")
  panel.news = Txt(p, "GameFontHighlightSmall", 16, y0 - 214, 428)
  panel.news:SetSpacing(3)
  local cur = FA.Version()
  local lines = {}
  for i = #NEWS, 1, -1 do
    local n = NEWS[i]
    local a, b = tostring(n[1]), tostring(cur)
    -- only releases up to the one running (a dev build may carry the next one's line already)
    local function num(v) local x, y, z = v:match("^(%d+)%.(%d+)%.(%d+)"); return x and (x * 1000000 + y * 1000 + z) end
    if not num(b) or not num(a) or num(a) <= num(b) then
      lines[#lines + 1] = GOLD .. n[1] .. "|r  " .. n[2]
      if #lines == 3 then break end
    end
  end
  panel.news:SetText(table.concat(lines, "\n\n") .. "\n\n" .. GREY .. "/fa help lists every command. Full changelog on the site.|r")

  local enjoy = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  enjoy:SetPoint("BOTTOMLEFT", 16, 16); enjoy:SetText("Enjoy the journey!")
end

---------------------------------------------------------------- one search for everything (0.9.52)
-- The box above the tabs. While it has 2+ letters the results replace the tab you're on; clearing it
-- (Esc, or clicking a tab) brings the tab back. Groups and clicks: Core/Search.lua.
local SEARCH_ROW_H = 20
local search = { q = "", expanded = {}, off = 0, rows = {} }

local function searchRowClick(d, button)
  if not d then return end
  if d.more then search.expanded[d.more] = true; FA.RefreshSearch() return end
  if d.craft then
    search.box:Reset(); search.q = ""; FA.RefreshSearch()
    selectTab("market"); showTrend(d.craft)
  elseif d.recipe then
    if d.recipe.prof and d.recipe.prof.open then pcall(d.recipe.prof.open, d.recipe.r) end
  elseif d.npc and FA.Vendors and FA.Vendors.waypoint then
    if d.item and FA.SearchAH and FA.SearchAH(d.item.name) then return end
    FA.Vendors.waypoint(d.npc)
  elseif d.item then
    if not (FA.SearchAH and FA.SearchAH(d.item.name)) then
      print(PREFIX .. d.item.name .. ": open the Auction House and click it again to search for it.")
    end
  end
end

local function buildSearch(p)
  search.page = p
  for i = 1, 40 do
    local r = CreateFrame("Button", nil, p)
    r:SetSize(428, SEARCH_ROW_H)
    r:SetPoint("TOPLEFT", 16, -6 - (i - 1) * SEARCH_ROW_H)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(16, 16); r.icon:SetPoint("LEFT", 0, 0)
    r.left = Txt(r, "GameFontHighlightSmall", 22, -4, 250)
    r.left:SetWordWrap(false); r.left:SetText("")
    r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.right:SetPoint("RIGHT", -2, 0); r.right:SetJustifyH("RIGHT"); r.right:SetText("")
    r:Hide()
    local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
    r:SetScript("OnClick", function(self, button) searchRowClick(self.data, button) end)
    FA.UI.Tip(r, function(self)
      local d = self.data
      if not d then return end
      if d.id and GameTooltip.SetItemByID then GameTooltip:SetItemByID(d.id)
      else GameTooltip:AddLine((d.left or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
      local extra = d.tipFn and d.tipFn() or d.tip
      if extra then GameTooltip:AddLine(extra, 1, 1, 1, true) end
      -- (a contact's details already end with "Click for a waypoint")
      if d.hint and not (type(extra) == "string" and extra:find(d.hint, 1, true)) then GameTooltip:AddLine(d.hint, 0.5, 0.75, 1) end
    end)
    r:EnableMouseWheel(true)
    r:SetScript("OnMouseWheel", function(_, delta)
      search.off = math.max(0, math.min(search.off - delta * 3, (search.count or 0) - (search.fit or 0)))
      FA.RefreshSearch()
    end)
    search.rows[i] = r
  end
  search.empty = Txt(p, "GameFontHighlight", 20, -10, 420)
  search.empty:SetWordWrap(true)
  search.foot = Txt(p, "GameFontDisableSmall", 20, 0, 420)
end

function FA.RefreshSearch()
  if not (panel and search.page) then return end
  local active = #(search.q or "") >= (FA.SEARCH_MIN or 2)
  if not active then
    search.page:Hide()
    if panel.pages[panel.tab or "modules"] then panel.pages[panel.tab or "modules"]:Show() end
    return
  end
  for _, pg in pairs(panel.pages) do pg:Hide() end
  search.page:Show()
  -- the flat list: a heading per group, its rows, then "N more" to show the rest
  local list = {}
  if not (InCombatLockdown and InCombatLockdown()) then
    for _, g in ipairs(FA.SearchAll(search.q, search.expanded)) do
      list[#list + 1] = { head = true, left = GOLD .. g.title .. "|r", right = GREY .. g.total .. (g.total == 1 and " match" or " matches") .. "|r" }
      for _, d in ipairs(g.rows) do list[#list + 1] = d end
      if g.more > 0 then list[#list + 1] = { more = g.key, left = "|cff80c0ff" .. g.more .. " more: click to show them|r", right = "" } end
    end
  end
  local h = search.page:GetHeight() or 500
  search.fit = math.max(5, math.min(#search.rows, math.floor((h - 40) / SEARCH_ROW_H)))
  search.count = #list
  search.off = math.max(0, math.min(search.off, #list - search.fit))
  for i, r in ipairs(search.rows) do
    local d = (i <= search.fit) and list[i + search.off] or nil
    r.data = (d and not d.head) and d or nil
    if d then
      -- headings and "N more" rows have no icon (Kerry, Nov 22: a "?" sat on every heading;
      -- `d.head and nil or ...` always took the "or")
      if d.head or d.more then r.icon:SetTexture(nil); r.icon:Hide()
      else r.icon:SetTexture(d.icon or 134400); r.icon:Show() end
      r.left:SetFontObject(d.head and "GameFontNormal" or "GameFontHighlightSmall")
      r.left:SetText(d.left or ""); r.right:SetText(d.right or "")
      r.left:ClearAllPoints(); r.left:SetPoint("TOPLEFT", d.head and 0 or 22, d.head and -2 or -4)
      -- name and detail share the row and never overlap (Kerry, Nov 22: long vendor rows ran into
      -- the item name): the detail gets up to 60%, the name the rest, cut off with "..." (hover for all)
      local x0 = d.head and 0 or 22
      local avail = 428 - x0 - 10
      r.right:SetWidth(0); r.left:SetWidth(0)
      local rw = tonumber(r.right.GetStringWidth and r.right:GetStringWidth()) or 0
      local lw = tonumber(r.left.GetStringWidth and r.left:GetStringWidth()) or 0
      -- too long for one row: the detail's last "  ·  " parts go first ("Questie", "today", "built-in";
      -- the hover still has them), so names and places aren't cut mid-word (0.9.63, Kerry Dec 23:
      -- "Pattern: Filigreed Shadow Leg..." next to "...Shadowfang Keep  ·  Q...")
      local right = d.right or ""
      while lw + rw > avail do
        local shorter = right:match("^(.*)  ·  ")
        if not shorter then break end
        right = shorter .. ((shorter:find("|c", 1, true) and not shorter:find("|r$")) and "|r" or "")
        r.right:SetText(right)
        rw = tonumber(r.right.GetStringWidth and r.right:GetStringWidth()) or 0
      end
      if lw + rw > avail then
        -- a long detail is cut to 60%, or to what a short name leaves
        if rw > avail * 0.6 then
          rw = math.min(math.max(math.floor(avail * 0.6), avail - lw), avail - 60)
          r.right:SetWidth(rw); r.right:SetWordWrap(false)
        end
      end
      r.left:SetWidth(math.max(60, math.min(lw > 0 and lw or avail, avail - rw)))
      r:Show()
    else
      r:Hide()
    end
  end
  if InCombatLockdown and InCombatLockdown() then
    search.empty:SetText("Search waits until you're out of combat.")
  else
    -- what the box covers, so a quest giver's name with no result doesn't look broken (Kerry, Nov 22)
    search.empty:SetText(#list == 0 and ("Nothing found for \"" .. search.q .. "\".\n\n"
      .. "This searches for your professions: crafts, Auction House prices, recipes, vendors, trainers, "
      .. "and the nearest innkeeper, flight master or bank. Quest givers and other NPCs aren't in it: "
      .. "your quest addon or the world map finds those.\n\n"
      .. GREY .. "Missing a price or a vendor? Scan the Auction House, and talk to vendors and trainers you pass.|r") or "")
  end
  search.foot:ClearAllPoints(); search.foot:SetPoint("BOTTOMLEFT", 20, 14)
  local loading = FA.QDB and FA.QDB.IndexState and FA.QDB.IndexState() == "building"
  search.foot:SetText((loading and "Questie's vendors and drops are still loading...")
    or (#list > search.fit and "Scroll for more  ·  Esc or a tab clears the search" or "Esc or a tab clears the search"))
end

-- /fa find <words>: open the panel with the search filled in
function FA.FindInPanel(text)
  if FA.ShowPanel then FA.ShowPanel() end
  if not (panel and search.box) then return end
  search.box:SetText(text or ""); search.q = text or ""; search.off = 0; search.expanded = {}
  FA.RefreshSearch()
end

-- the minimap button's right-click: the panel with the search box ready to type in (0.9.55)
function FA.OpenSearchBox()
  FA.FindInPanel("")
  if search.box and search.box.SetFocus then search.box:SetFocus() end
end

local function buildPanel()
  panel = FA.UI.Frame({ name = "ForeverArtisanPanel", width = 460, height = 628,
    getPos = function() return ForeverArtisanSettings and ForeverArtisanSettings.panelPos end,
    setPos = function(pos) ForeverArtisanSettings = ForeverArtisanSettings or {}; ForeverArtisanSettings.panelPos = pos end,
    defaultPos = { "CENTER", 0, 0 } })
  panel.pages, panel.tabs = {}, {}
  -- clicking a tab clears the search box and shows that tab (0.9.52)
  FA.UI.Tabs(panel, TABS, panel.pages, panel.tabs, function(name)
    if search.box and (search.q or "") ~= "" then search.box:Reset(); search.q = "" end
    if search.page then search.page:Hide() end
    selectTab(name)
  end, PAGE_TOP - 30)
  search.box = FA.UI.SearchBox(panel, 300, function(text)
    search.q, search.off, search.expanded = text, 0, {}
    -- a short pause after typing: no rebuild on every letter
    local mine = text
    if C_Timer and C_Timer.After then
      C_Timer.After(0.25, function() if search.q == mine then FA.RefreshSearch() end end)
    else
      FA.RefreshSearch()
    end
  end, "Search everything: items, crafts, recipes, vendors, trainers")
  -- easy to spot (Kerry, Nov 22: "make the Search more prominent"): the full width, a magnifying
  -- glass and a brighter hint
  search.box:SetSize(420, 26)
  search.box:SetPoint("TOPLEFT", 22, -28)
  search.box:SetMaxLetters(60)
  if search.box.SetTextInsets then search.box:SetTextInsets(20, 6, 0, 0) end
  search.box:SetFontObject("ChatFontNormal")
  local glass = search.box:CreateTexture(nil, "OVERLAY")
  glass:SetTexture("Interface\\Common\\UI-Searchbox-Icon"); glass:SetSize(14, 14)
  glass:SetPoint("LEFT", 2, -1); glass:SetVertexColor(1, 0.82, 0)
  search.box.hint:ClearAllPoints(); search.box.hint:SetPoint("LEFT", search.box, "LEFT", 22, 0)
  search.box.hint:SetFontObject("GameFontHighlight"); search.box.hint:SetTextColor(0.75, 0.75, 0.75)
  FA.UI.Tip(search.box, function()
    GameTooltip:AddLine("Search everything")
    GameTooltip:AddLine("Type 2 letters or more: your crafts (with profit), Auction House prices, recipes, vendors and trainers, in one list. With Questie: the nearest innkeeper, flight master or bank too. Esc clears it. /fa find <words> works too.", 1, 1, 1, true)
  end)
  local sp = CreateFrame("Frame", nil, panel)
  sp:SetPoint("TOPLEFT", 0, -PAGE_TOP); sp:SetPoint("BOTTOMRIGHT", 0, 0)
  sp:Hide()
  buildSearch(sp)
  buildModulesTab(panel.pages.modules)
  buildMarketTab(panel.pages.market)
  buildContactsTab(panel.pages.contacts)
  buildSettingsTab(panel.pages.settings)
  buildTipsTab(panel.pages.tips)
  buildInfoTab(panel.pages.info)
  -- drag the corner to make the panel taller: the Market list shows more rows (0.9.49)
  local PK = FA.UI.Kit({
    DB = function() ForeverArtisanSettings = ForeverArtisanSettings or {}; return { settings = ForeverArtisanSettings } end,
    OnChange = function() if panel and panel.tab == "market" then refreshMarket() end end,
  }, {})
  PK.Tall(panel, "panelHeight", 900, function(extra)
    if PK.Grow(panel.pages.market, MARKET_ROWS, MARKET_MAX, extra) and panel.tab == "market" then refreshMarket() end
  end, "panelPos")
  panel.AddonsText = addonsText
  selectTab("modules")
  panel:SetScript("OnShow", refreshPanel)
  panel:Hide()
end

local function togglePanel()

  if not panel then buildPanel() end
  if panel:IsShown() then panel:Hide() else panel:Show() end
end

---------------------------------------------------------------- Blizzard options entry (Esc > Options > AddOns)

local function registerOptions()
  local canvas = CreateFrame("Frame")
  canvas.name = "ForeverArtisan"
  local h = canvas:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  h:SetPoint("TOPLEFT", 16, -16)
  h:SetText("ForeverArtisan")
  local t = canvas:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  t:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -8)
  t:SetText("Turn modules on or off, and search vendors.")
  local b = CreateFrame("Button", nil, canvas, "UIPanelButtonTemplate")
  b:SetSize(160, 24)
  b:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -12)
  b:SetText("Open module panel")
  b:SetScript("OnClick", function()
    if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
    if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then InterfaceOptionsFrame:Hide() end
    if not panel then buildPanel() end
    panel:Show()
  end)
  if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
    local cat = Settings.RegisterCanvasLayoutCategory(canvas, "ForeverArtisan")
    Settings.RegisterAddOnCategory(cat)
  elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(canvas)
  end
end

---------------------------------------------------------------- first run
-- A fresh install opens the module panel once, so new players pick their professions and see the
-- site and Discord boxes. (0.9.21 retired the separate welcome notice; the panel says it all.)
-- until launch day (Nov 4, 2026, 00:00 UTC) the panel calls out the Discord
local LAUNCH_AT = 1793750400
FA.LAUNCH_AT = LAUNCH_AT
function FA.Prelaunch()
  return ((time and time()) or 0) < LAUNCH_AT
end

local function showPanel(tab)
  if not panel then buildPanel() end
  if type(tab) == "string" then selectTab(tab) end
  panel:Show()
end
FA.ShowPanel = showPanel

---------------------------------------------------------------- what's new (chat, once per update)
-- After an update, the first login prints the headline features of every release since the one you last
-- ran (up to three). A fresh install opens the module panel instead. /fa new prints it again.
-- Add one line per release, newest last; players only see releases newer than the one they had.
NEWS = {
  { "0.9.8", "Camping: your camp items, the camp cooldown and campfire kits, with a reminder at a fire (/fa camp). "
    .. "Tauren: herb tooltips say when Cultivation is ready." },
  { "0.9.9", "New gold FA and map pin minimap buttons, this What's new note after updates (/fa new), "
    .. "and a fix for a Lua error near crowded nameplates." },
  { "0.9.10", "Job titles under NPC names in town, no switch needed (they need friendly NPC nameplates on: /fa nameplates). "
    .. "Plays nice with Plater and other nameplate addons. Fewer Lua errors in combat. Bugs: " .. FA.BUG_URL },
  { "0.9.11", "Fixed Mining, Herbalism and Skinning not counting nodes with auto loot. Every node and skin counts again." },
  { "0.9.12", "Prices in your crafting plans: each shopping list shows what missing materials cost and a total. "
    .. "No other addon needed (it remembers Auction House prices you see); uses Auctionator too if you have it." },
  { "0.9.13", "Plans include recipes you can still train, with a \"Train now\" line and the cost. They pick the cheaper "
    .. "recipe when two are close. Drag the window's corner to make it taller; long lists scroll." },
  { "0.9.14", "Auction House prices on item tooltips (Auctionator users keep theirs). Click a Train line or a material "
    .. "on a shopping list for a waypoint to the trainer or vendor. \"Dropped by\" now works with auto loot." },
  { "0.9.15", "Recipe tooltips show what a craft is worth: materials, sale price and profit after the Auction House cut. "
    .. "Profession gear: the Fishing tab shows your pole's bonus and line, and gathering tabs point out better gear in your bags." },
  { "0.9.16", "Best crafts: a new tab ranks your recipes by profit or cheapest leveling, and says when a goblin Auction House "
    .. "pays more (works best with Auctionator). Fishing keys take controller buttons, and new key bindings open the panel, "
    .. "Fishing and Trade Contacts. Characters with the same first name no longer share data." },
  { "0.9.17", "Controller fishing without the Gamepad UI: when a cast lands out of reach, the same button casts again. "
    .. "With the Gamepad UI on, put the white dot on a far bobber. Tested on PlayStation 5 and Xbox-style controllers." },
  { "0.9.18", "Shopping lists and plans show a material's name instead of \"item:2450\" when the game sends it late." },
  { "0.9.19", "Works with your favorite addons: Questie (every profession trainer, where recipes and materials come from), "
    .. "Syndicator (what your alts hold) and GatherMate2 (herb and ore spots). Trainers from the Forever beta come built in." },
  { "0.9.20", "Fishing catches count again with auto loot. Nearest trainer lists trainers from before game updates and "
    .. "trainers with no title under their name, like Cook Torka." },
  { "0.9.21", "The ForeverArtisan Discord is now live: " .. FA.DISCORD .. ". Send your ideas before the November 4 launch. "
    .. "The /fa panel has tabs now: Modules, Market (beta: your most profitable crafts in every profession), Contacts, Settings and Info (the Discord link is there). "
    .. "Right-click the FA minimap button for Trade Contacts; its own map-pin button is gone." },
  { "0.9.22", "Market price charts are clearer: the line above the chart says what it shows, a faint line marks the week before's "
    .. "average, and you can click a material to chart it. When the last day moved the other way, the words say so." },
  { "0.9.23", "Search boxes: type a recipe or material in any Recipe book, or an item, vendor or town on the /fa panel's Contacts tab. "
    .. "With auto loot, herbs, ore, leather and recipe drops now count every time." },
  { "0.9.24", "A new minimap button: a clean gold FA that's easy to spot. /fa feedback shows the Discord link, and ideas go in #suggestions. "
    .. "Another addon using /fa? Open ForeverArtisan with /artisan or /foreverartisan." },
  { "0.9.25", "Modules tab: legacy points and crafting cooldowns. Trade Contacts finds recipes too, "
    .. "and the lure button picks the best lure you can use. The Discord is live: come help shape ForeverArtisan." },
  { "0.9.26", "Fixed a long game hitch during full Auction House scans from some auction addons." },
  { "0.9.27", "Make now counts your bank and vendor mats, and recipe watch finds recipes on the Auction House for you and your alts (/fa market)." },
  { "0.9.28", "Disenchanting (beta) on item tooltips and the Enchanting Craft log. Best crafts and the Market tab sort by best return, "
    .. "you can hide crafts that make less than an amount you choose, and vendor materials have a price right away." },
  { "0.9.29", "Plan ahead: open a profession you don't have and the Progress tab lists what to save to level it. "
    .. "Best crafts has a Disenchant sort, Cheapest to level counts disenchanting, and Make now scrolls." },
  { "0.9.30", "Cheapest to level ranks by what the materials cost per skill-up. Hover a row for the chance and what selling would bring back." },
  { "0.9.31", "Track shopping list items on screen like quest objectives: right-click one, or Track all. Gathering goals show there too (/fa goals). "
    .. "Fishing weapon swap now brings back your off hand: a second weapon, shield or orb." },
  { "0.9.32", "Fishing weapon swap puts back what you wore before the pole, and two of the same weapon both come back." },
  { "0.9.33", "Fishing weapon swap: two of the same weapon now both come back (fixes 0.9.32)." },
  { "0.9.34", "Launch fixes: no more server spam from Season of Discovery recipes (now hidden), small herb nodes show their color, and a Settings box for disenchant tooltips." },
  { "0.9.35", "Fishing pool and rare catch alerts, session gold per hour, day and night fish, Where to sell on every item tooltip, and recipe lists from the live game." },
  { "0.9.36", "With Questie, the nearest vendor for any profession material, even ones you haven't met. Shopping list waypoints go to the nearest vendor, and a tidier Market tab." },
  { "0.9.37", "With Questie, where every herb and ore spawns, with a waypoint to the nearest one, and your class trainers in Nearest trainer." },
  { "0.9.38", "Shopping lists no longer count your reagent bag as bank. Open your bank once after updating." },
  { "0.9.39", "The goals list updates what you still need as you loot and craft, with the profession window closed." },
  { "0.9.40", "Plans know exactly where recipes turn yellow and green, say \"about\" for yellow and green crafts, and buy Heavy Leather instead of crafting it up from scraps." },
  { "0.9.41", "Recipe tooltips show where each recipe turns yellow, green and gray, and where you are on it. GatherMate2 spots work in every game language." },
  { "0.9.42", "Material costs no longer use a trainer's price for learning a recipe of the same name." },
  { "0.9.43", "The fishing weapon swap puts back weapons like \"... of the Wolf\". Plans send you to the nearest trainer." },
  { "0.9.44", "Everything from 0.9.40 to 0.9.43 for CurseForge: exact recipe colors, \"about\" counts, color ranges on tooltips and the fishing swap fix." },
  { "0.9.45", "Keen Skinning Knife and Gnomish Army Knife count as a Skinning Knife. Rock Chipper, Vindael's Spectral Pickaxe and Gnomish Army Knife count as a Mining Pick. Smoother scrolling in every list, and less work in the background while you loot." },
  { "0.9.46", "The Market tab and disenchant values are out of beta. The Skinning tooltip line only shows on corpses the game marks Skinnable, so it's never wrong." },
  { "0.9.47", "A Support section on the Info tab with a link to copy, and /fa support. ForeverArtisan stays free, and support never unlocks features." },
  { "0.9.48", "ForeverArtisan windows are no longer always on top. Click the Auction House, a profession window or an FA window to bring it to the front." },
  { "0.9.49", "Drag any profession window, Trade Contacts, Fishing or this panel taller from its corner and every list shows more rows. Fishing: a soft ping for pools, splash sound levels, and a reminder when you fish without a fishing buff." },
  { "0.9.50", "Shopping lists count what's in your bags (bank shown apart), and plans keep using materials you already bought. Capped? A Waypoint button takes you to the next rank's trainer." },
  { "0.9.51", "New Tooltips tab: turn each kind of tooltip line on or off. Click a Goals line for the nearest vendor, and track training there too. Linked professions from chat no longer count as yours." },
  { "0.9.52", "One search box at the top of /fa for crafts, prices, recipes, trainers and vendors (/fa find). Pop out your crafting plan, fishing or gathering skill and the cast marker. The Modules tab shows your alts' professions. A Waypoint to your next rank in every profession." },
  { "0.9.53", "0.9.52 showed its version as 0.9.51. This build has the right number, so you see what's new." },
  { "0.9.54", "A search with no results now says what the box covers. The Fishing alert boxes turn back on again." },
  { "0.9.55", "One Pop out puts your plan and shopping list on screen; right-click a heading to close it. Recipe tooltips show which of your alts know it or can learn it. Shopping lists offer \"AH or make\" for bolts and the like. The Yeti Skinner counts as a Skinning Knife." },
  { "0.9.56", "Craft queue: right-click a recipe, say how many, and its materials go on your goals list. Best crafts and the Market can count what you make at the vendor's price. Capped professions name the trainer for the next rank and the level you need." },
  { "0.9.58", "Recipe tooltips at a vendor now list which of your characters know the recipe or can learn it, like they do in your bags. Craft queue materials show their names instead of item numbers." },
  { "0.9.59", "Fixed a Lua error that popped up when players died near you, in battlegrounds, dungeons and groups." },
  { "0.9.60", "Every crafting profession names the trainer for your next rank, with a Waypoint. Tools you make yourself, like the Runed Silver Rod, say how to make them, and the shopping list adds a line to learn them. Leveling plans use more trainer recipes, and say whose trainer list to open when they can't. Fishing no longer fights other addons over the soft-target setting." },
  { "0.9.61", "Leveling plans show one row when two recipes take turns, remember the skill you typed, and send beginners to a trainer who teaches the basics. The goals window counts your bags (bank noted), keeps following your plan and names your next trainer. Fishing: gold an hour per spot, and a warning when fish keep getting away." },
  { "0.9.62", "Your next rank's trainer is the right one: specialists like Armorsmiths and Shadoweave Tailors are skipped, and the trainer lists you open count in every profession. Plans that could use more trainer recipes say whose list to open and how many recipes it adds." },
  { "0.9.63", "With Questie, recipes that drop in a dungeon say which one, with a Waypoint to its entrance, and search shows Questie's vendors and drops right after you log in. Search puts drops and quest rewards under their own heading and keeps long rows readable. The Modules tab shows a module as off when it's turned off for that character." },
  { "0.9.64", "Gear saved in one of your equipment sets says \"Keep\" instead of \"Worth more disenchanted\". Vendor prices for a stack say how many they're for, like \"60s for 5\"." },
}

local function verNum(v)
  local a, b, c = tostring(v or ""):match("^(%d+)%.(%d+)%.(%d+)")
  if not a then return nil end
  return tonumber(a) * 1000000 + tonumber(b) * 1000 + tonumber(c)
end

-- the releases after `since`, up to the running version
local function newsSince(since)
  local from, to = verNum(since) or 0, verNum(FA.Version()) or math.huge
  local out = {}
  for _, n in ipairs(NEWS) do
    local v = verNum(n[1])
    if v and v > from and v <= to then out[#out + 1] = n end
  end
  while #out > 3 do table.remove(out, 1) end
  return out
end

local function showNews(list, all)
  if all then list = NEWS end
  if #list == 0 then print(PREFIX .. "nothing new to show for " .. FA.Version() .. ".") return end
  print(PREFIX .. GOLD .. "What's new" .. (all and "" or (" in " .. FA.Version())) .. ":|r")
  for i = math.max(1, #list - 2), #list do
    print("  " .. GOLD .. list[i][1] .. "|r  " .. list[i][2])
  end
  if not all then print("  " .. GREY .. "/fa new shows this again. Full changelog: " .. FA.WEBSITE .. "|r") end
  print("  " .. GREY .. FA.BUG_LINE .. "|r")
end

local function checkNews()
  local s = ForeverArtisanSettings
  local cur = FA.Version()
  if not verNum(cur) then return end
  local last = s.lastVersion
  -- before 0.9.9 nothing recorded the version: someone who already saw the welcome is updating from 0.9.7 or 0.9.8
  if not last and s.welcomeSeen then last = "0.9.7" end
  s.lastVersion = cur
  if not last or last == cur then return end -- fresh install (the panel opens instead) or same version
  local list = newsSince(last)
  if #list > 0 then
    if C_Timer then C_Timer.After(6, function() showNews(list) end) else showNews(list) end
  end
end

-- the Discord ask: /fa feedback, and once in chat after login
local function feedbackLines()
  print(PREFIX .. "Discord: " .. FA.DISCORD .. "  " .. GREY .. "(ideas go in #suggestions)|r")
end

-- The Discord popup: once before launch, and once more on or after launch day (Nov 4) for everyone,
-- 20 seconds after login and never in combat. The link sits in a box to copy (the game can't open links).
local function discordText(launch)
  return (launch and ("WoW Forever is live, and so is the ForeverArtisan Discord.\n\n"
      .. "Get release news, ask questions and tell us what to build next (#suggestions).\n\n")
    or ("The ForeverArtisan Discord is now live.\n\n"
      .. "Join the Discord to help shape ForeverArtisan before launch on November 4. "
      .. "Get release news, ask questions and tell us what to build next (#suggestions).\n\n"))
    .. "Copy the link below (Ctrl+C) and paste it in your browser."
end

function FA.ShowDiscordPopup(launch)
  if not (StaticPopupDialogs and StaticPopup_Show) then feedbackLines(); return false end
  StaticPopupDialogs.FOREVERARTISAN_DISCORD = {
    text = discordText(launch),
    button1 = "Got it",
    hasEditBox = true, editBoxWidth = 260,
    OnShow = function(self)
      local eb = self.editBox or self.EditBox or (self.GetEditBox and self:GetEditBox())
      if eb then eb:SetText(FA.DISCORD); eb:SetFocus(); eb:HighlightText() end
    end,
    EditBoxOnTextChanged = function(eb, data)
      if eb:GetText() ~= FA.DISCORD then eb:SetText(FA.DISCORD); eb:HighlightText() end
    end,
    EditBoxOnEnterPressed = function(eb) eb:GetParent():Hide() end,
    EditBoxOnEscapePressed = function(eb) eb:GetParent():Hide() end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
  }
  -- counts as shown only if the game actually opened it (it can refuse, e.g. with other popups up)
  local dlg = StaticPopup_Show("FOREVERARTISAN_DISCORD")
  return dlg ~= nil
end

-- which one is due: "pre" before launch, "launch" on or after it, or nil when it's been shown
function FA.DiscordPopupDue()
  local s = ForeverArtisanSettings or {}
  if FA.Prelaunch() then return (not s.discordPopupPre) and "pre" or nil end
  return (not s.discordPopupLaunch) and "launch" or nil
end

local popupWait
local function discordPopup()
  local due = FA.DiscordPopupDue()
  if not due then return end
  if InCombatLockdown and InCombatLockdown() then
    -- after the fight
    if not popupWait then
      popupWait = CreateFrame("Frame")
      popupWait:SetScript("OnEvent", function(f) f:UnregisterAllEvents(); pcall(discordPopup) end)
    end
    popupWait:RegisterEvent("PLAYER_REGEN_ENABLED")
    return
  end
  local s = ForeverArtisanSettings
  if FA.ShowDiscordPopup(due == "launch") then
    if due == "pre" then s.discordPopupPre = true else s.discordPopupLaunch = true end
  end
end

local function askOnce(freshInstall)
  -- a fresh install already opens the /fa panel, which shows the Discord: the popup waits for the next login
  if freshInstall then return end
  if C_Timer then C_Timer.After(20, function() pcall(discordPopup) end) else pcall(discordPopup) end
end

-- another addon that also registers /fa can win it: say once which command still opens ForeverArtisan
function FA.SlashClash()
  for k, v in pairs(_G) do
    if type(k) == "string" and type(v) == "string" and k:find("^SLASH_") and not k:find("^SLASH_FOREVERARTISAN")
      and v:lower() == "/fa" then
      return k:match("^SLASH_(.-)%d*$")
    end
  end
end

local function slashNote()
  local s = ForeverArtisanSettings
  if s.slashClashSeen or not FA.SlashClash() then return end
  s.slashClashSeen = true
  local line = PREFIX .. "another addon also uses /fa. Use |cffffffff/artisan|r (or /foreverartisan) to open ForeverArtisan."
  if C_Timer then C_Timer.After(8, function() print(line) end) else print(line) end
end

-- warn once per login if any module is from a different release than Core
local function checkVersions()
  local bad = {}
  for _, m in ipairs(scan()) do
    if outdated(m) then bad[#bad + 1] = m.title .. " " .. m.version end
  end
  if #bad > 0 then
    print(PREFIX .. RED .. "Some parts are from a different release than Core " .. FA.Version() .. ": |r"
      .. table.concat(bad, ", ") .. ". Reinstall the whole ForeverArtisan download so they match.")
  end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
-- learn or drop a trade with the panel open: move it to the right group right away
pcall(ev.RegisterEvent, ev, "SKILL_LINES_CHANGED")
ev:SetScript("OnEvent", function(_, event)
  if event == "SKILL_LINES_CHANGED" then
    if panel and panel:IsShown() then pcall(refreshPanel) end
    return
  end
  pcall(registerOptions)
  pcall(checkVersions)
  FA.Migrate("ForeverArtisanSettings", "MatsledgerSettings")
  ForeverArtisanSettings = ForeverArtisanSettings or {}
  local s = ForeverArtisanSettings
  -- a fresh install (nothing recorded yet) opens the module panel once
  local fresh = false
  if not s.lastVersion and not s.welcomeSeen then
    s.welcomeSeen = true
    fresh = true
    if C_Timer then C_Timer.After(4, function() showPanel("modules") end) else showPanel("modules") end
  end
  pcall(checkNews)
  pcall(askOnce, fresh)
  pcall(slashNote)
end)

---------------------------------------------------------------- /fa

local function help()
  print(PREFIX .. "version " .. FA.Version() .. "  -  commands (/artisan and /foreverartisan work too, if another addon has /fa)")
  print("  /fa  - module panel (turn modules on/off)")
  print("  /fa version  - suite version, and a check that every part matches")
  print("  /fa feedback  - tell us what to build next (Discord)")
  print("  /fa bug  - where to report an error (" .. FA.BUG_URL .. ")")
  print("  /fa discord  - the ForeverArtisan Discord (" .. FA.DISCORD .. ")")
  print("  /fa support  - help keep ForeverArtisan going (" .. FA.SUPPORT .. ")")
  print("  /fa find <words>  - search everything: your crafts, Auction House prices, recipes, vendors and trainers")
  print("  /fa market  - your most profitable crafts, every profession in one list")
  print("  /fa goals  - show or hide the on-screen goals list (lock | unlock | reset | clear)")
  print("  /fa queue  - what's queued to craft (clear to empty it). Right-click a recipe to queue it.")
  print("  /fa new  - what's new in recent releases")
  if FA.RECIPE_WATCH_READY then print("  /fa recipewatch on | quiet | off  - recipes you or your alts don't know, noted when you see them on the Auction House (quiet: no chat)") end
  print("  /fa disenchant on | off | log  - what greens, blues and purples disenchant into and what that's worth, on item tooltips")
  print("  /fa nameplates on | off  - the game's friendly nameplates (job titles in town need them; also shows them over players)")
  print("  /fa titles on | off | auto  - job titles under NPC names (auto leaves them to Plater and other nameplate addons)")
  print("  /fa prices on | off  - Auction House prices on item tooltips (off while Auctionator shows its own)")
  print("  /fa alts on | off  - what your other characters hold, on shopping lists (needs Syndicator)")
  print("  /fa gather on | off  - herb and ore spots in Herbalism and Mining (needs GatherMate2)")
  local hasA = type(_G.Auctionator) == "table"
  local hasQ = FA.QDB and FA.QDB.Present and FA.QDB.Present() or false
  local hasS = type(rawget(_G, "Syndicator")) == "table"
  local hasG = FA.GatherStatus and FA.GatherStatus() ~= "missing"
  print("  Works best with: Auctionator (" .. (hasA and "installed" or "not installed") .. ") for current prices, Questie ("
    .. (hasQ and "installed" or "not installed") .. ") for trainers, vendors, recipe sources and herb and ore spots, Syndicator ("
    .. (hasS and "installed" or "not installed") .. ") for what your alts hold, GatherMate2 ("
    .. (hasG and "installed" or "not installed") .. ") for herb and ore spots, TomTom ("
    .. (type(rawget(_G, "TomTom")) == "table" and "installed" or "not installed") .. ") for waypoint arrows. All optional.")
  print("  /fa minimap [angle | reset]  - show/hide or move the minimap button (right-click it to search)")
  if FA.Vendors then print("  /fa <item, vendor or town>  - search your Trade Contacts") end
  print("  /fa enable <module>  |  /fa disable <module>")
  scan()
  local soon = comingSoon()
  if #soon > 0 then print("  " .. GREY .. "Coming soon: " .. table.concat(soon, ", ") .. "|r") end
  for _, m in ipairs(modules) do
    local word = m.alias ~= "" and m.alias or m.key
    print(("  /fa %s ...  - %s %s"):format(word, m.title, m.loaded and "" or (GREY .. "(off)|r")))
  end
end

SLASH_FOREVERARTISAN1 = "/fa"
SLASH_FOREVERARTISAN2 = "/artisan"
SLASH_FOREVERARTISAN3 = "/foreverartisan"
SlashCmdList.FOREVERARTISAN = function(msg)
  msg = strtrim(msg or "")
  local word, rest = msg:match("^(%S*)%s*(.-)$")
  local lower = (word or ""):lower()

  if msg == "" then
    togglePanel()
  elseif lower == "minimap" then
    if ForeverArtisan and ForeverArtisan.minimap then ForeverArtisan.minimap(rest) end
  elseif lower == "feedback" or lower == "ideas" or lower == "idea" then
    feedbackLines()
    showPanel("info")
  elseif lower == "bug" or lower == "bugs" then
    print(PREFIX .. FA.BUG_LINE .. "  " .. GREY .. "(ideas: " .. FA.WEBSITE .. ", Discord: " .. FA.DISCORD .. ")|r")
    showPanel("info")
  elseif lower == "discord" then
    print(PREFIX .. "Discord: " .. FA.DISCORD .. "  " .. GREY .. "(copy it from the box on the Info tab)|r")
    showPanel("info")
  elseif lower == "support" or lower == "donate" or lower == "tip" then
    print(PREFIX .. "If ForeverArtisan made your grind easier, your support is appreciated: " .. FA.SUPPORT .. "  " .. GREY .. "(copy it from the box on the Info tab)|r")
    showPanel("info")
  elseif lower == "goals" or lower == "goal" or lower == "track" then
    if FA.Track then FA.Track.Slash(rest) end
  elseif lower == "plan" or lower == "plans" then
    if FA.PlanPop then FA.PlanPop.Slash(rest) end
  elseif lower == "queue" then
    if FA.Queue then FA.Queue.Slash(rest) end
  elseif lower == "market" then
    showPanel("market")
  elseif lower == "beta" or lower == "welcome" or lower == "about" then
    showPanel("info")
  elseif lower == "new" or lower == "news" or lower == "whatsnew" then
    showNews({}, true)
  elseif lower == "version" or lower == "ver" then
    print(PREFIX .. "ForeverArtisan " .. FA.Version()
      .. ((FA.VersionAgeDays and FA.VersionAgeDays()) and (GREY .. "  (released " .. FA.VersionAgeDays() .. " days ago)|r") or ""))
    checkVersions()
    -- the other addons it reads, when installed
    for _, a in ipairs(FA.AddonHealth and FA.AddonHealth() or {}) do
      if a.state ~= "missing" then
        print(("  %s %s: %s"):format(a.name, a.version,
          (a.state == "ok" and (GREEN .. "read OK|r")) or (a.state == "off" and (GREY .. "turned off|r"))
          or (RED .. "can't read this version, " .. a.what .. " are off. Please report it at " .. FA.BUG_URL .. "|r")))
      end
    end
    if (FA.secretSkips or 0) > 0 then
      print(GREY .. ("  Hidden game values skipped this session: %d (harmless)"):format(FA.secretSkips) .. "|r")
    end
  elseif (lower == "recipewatch" or lower == "watch") and FA.RECIPE_WATCH_READY then
    local r = (rest or ""):lower()
    ForeverArtisanSettings = ForeverArtisanSettings or {}
    if r == "off" then ForeverArtisanSettings.recipeWatchOff = true
    elseif r == "on" then ForeverArtisanSettings.recipeWatchOff, ForeverArtisanSettings.recipeWatchQuiet = nil, nil
    elseif r == "quiet" then ForeverArtisanSettings.recipeWatchOff, ForeverArtisanSettings.recipeWatchQuiet = nil, true end
    local list = FA.RecipeWatchList and FA.RecipeWatchList() or {}
    local state = ForeverArtisanSettings.recipeWatchOff and "off"
      or ForeverArtisanSettings.recipeWatchQuiet and "quiet (the Market list, no chat lines)" or "on"
    print(PREFIX .. "Recipe watch " .. state .. ". "
      .. (#list > 0 and (#list .. " recipe" .. (#list == 1 and "" or "s") .. " you don't know seen on the Auction House (type /fa market and click the gold line).") or "Nothing seen yet.")
      .. GREY .. " /fa recipewatch on | quiet | off|r")
  elseif lower == "nameplates" or lower == "plates" then
    if (rest or ""):lower():match("^%s*off") then
      if FA.TurnOffFriendlyPlates then FA.TurnOffFriendlyPlates() end
    elseif FA.TurnOnFriendlyPlates then FA.TurnOnFriendlyPlates() end
    if panel and panel:IsShown() then refreshPanel() end
  elseif lower == "titles" or lower == "names" then
    local r = (rest or ""):lower()
    if r == "on" or r == "off" then
      FA.SetTownNames(r == "on")
    elseif r == "auto" then
      FA.SetTownNames(nil)
    else
      local other = FA.OtherPlatesAddon()
      local auto = (ForeverArtisanSettings or {}).titlesPick == nil
      print(PREFIX .. "Job titles under NPC names: " .. (FA.TownNamesOn() and "on" or "off")
        .. (auto and (other and (" (automatic: " .. other .. " shows NPC names)") or " (automatic)") or "")
        .. ". /fa titles on | off | auto")
      if not FA.FriendlyPlatesOn() then print(PREFIX .. FA.PLATES_OFF_LINE) end
    end
    if panel and panel:IsShown() then refreshPanel() end
  elseif lower == "find" or lower == "search" then
    FA.FindInPanel(rest or "")
  elseif lower == "prices" or lower == "price" then
    local r = (rest or ""):lower()
    ForeverArtisanSettings = ForeverArtisanSettings or {}
    if r == "on" then FA.SetTip("price", true)
    elseif r == "off" then FA.SetTip("price", false) end
    print(PREFIX .. "Auction House prices on item tooltips: " .. (FA.PriceTipsOn and FA.PriceTipsOn() and "on" or "off")
      .. ((type(_G.Auctionator) == "table" and _G.Auctionator.API) and " (Auctionator shows its own, so ForeverArtisan stays quiet)" or "")
      .. ". /fa prices on | off")
  elseif lower == "alts" then
    local r = (rest or ""):lower()
    ForeverArtisanSettings = ForeverArtisanSettings or {}
    if r == "on" then ForeverArtisanSettings.altsOff = nil
    elseif r == "off" then ForeverArtisanSettings.altsOff = true end
    local st = FA.SyndicatorStatus and FA.SyndicatorStatus() or "missing"
    print(PREFIX .. "What your other characters hold, on shopping lists: "
      .. (st == "missing" and "needs Syndicator (Baganator installs it)" or st)
      .. ". /fa alts on | off")
    if panel and panel:IsShown() then refreshPanel() end
  elseif lower == "gather" then
    local r = (rest or ""):lower()
    ForeverArtisanSettings = ForeverArtisanSettings or {}
    if r == "on" then ForeverArtisanSettings.gatherOff = nil
    elseif r == "off" then ForeverArtisanSettings.gatherOff = true end
    if FA.GatherReset then FA.GatherReset() end
    local st = FA.GatherStatus and FA.GatherStatus() or "missing"
    print(PREFIX .. "Herb and ore spots in Herbalism and Mining: "
      .. (st == "missing" and "needs GatherMate2 and its data pack" or st == "incompatible" and "can't read this GatherMate2" or st)
      .. ". /fa gather on | off")
    if panel and panel:IsShown() then refreshPanel() end
  elseif lower == "ahtest" then
    if FA.AHTestReport then FA.AHTestReport((rest or ""):lower()) end
  elseif lower == "help" then
    help()
  elseif lower == "modules" then
    togglePanel()
  elseif lower == "enable" or lower == "disable" then
    local m = find(rest)
    if not m then print(PREFIX .. "no module called '" .. rest .. "'. /fa help lists them.") return end
    if lower == "disable" and m.key == "contacts" then confirmContactsOff(m, refreshPanel) return end
    setEnabled(m, lower == "enable")
    refreshPanel()
  elseif lower == "search" then
    if SlashCmdList.FASEARCH then SlashCmdList.FASEARCH(rest) end
  else
    local m = find(lower)
    if m then
      if not m.loaded then
        print(PREFIX .. m.title .. " is off. Tick it in the /fa panel (or /fa enable " .. (m.alias ~= "" and m.alias or m.key)
          .. "), then /reload. To search vendors and trainers instead: /fa search " .. m.title:lower() .. ".")
      elseif m.slash and SlashCmdList[m.slash] then
        SlashCmdList[m.slash](rest)
      else
        print(PREFIX .. m.title .. " has no commands.")
      end
    else
      -- anything else searches the vendors you've met (Trade Contacts)
      if SlashCmdList.FASEARCH then
        SlashCmdList.FASEARCH(msg)
      else
        print(PREFIX .. "no module called '" .. word .. "'. Turn on Trade Contacts to search vendors you've met. /fa help lists modules.")
      end
    end
  end
end

---------------------------------------------------------------- public

FA.modules, FA.open, FA.isEnabled = scan, togglePanel, isEnabled
function ForeverArtisanTogglePanel() togglePanel() end   -- for the key binding
BINDING_NAME_FOREVERARTISAN_PANEL = "ForeverArtisan: open the panel (/fa)"

-- hidden values: skip events that carry them, and drop their errors quietly (Core UI.lua)
ForeverArtisan.GuardEvents(ev)
