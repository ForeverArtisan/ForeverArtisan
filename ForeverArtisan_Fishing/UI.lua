-- Copyright (c) 2026 ForeverArtisan. All rights reserved.
-- ForeverArtisan: Fishing: window (/fa fish) with Fishing / Progress / Catch log tabs, and the lure bar
local _, ns = ...
if not ns or not ns.DB then return end

local LOG_ROWS, GOAL_ROWS, ROW_H, GOAL_H, BAR_W = 12, 7, 24, 34, 250
local LOG_MAX = 25   -- catch log rows when the window is dragged taller (0.9.49)
local GOLD, GRAY, GREEN, YELLOW, RED = ForeverArtisan.GOLD, ForeverArtisan.GRAY, ForeverArtisan.GREEN, ForeverArtisan.YELLOW, ForeverArtisan.RED

---------------------------------------------------------------- shared style kit (ForeverArtisan Core)
local FA = ForeverArtisan
local K = FA.UI.Kit(ns, {})
local Icon, QColor, Clock = K.Icon, K.QColor, K.Clock
local Text, Header, Button, Check, Tip = K.Text, K.Header, K.Button, K.Check, K.Tip
local SavePos, LoadPos, Draggable = K.SavePos, K.LoadPos, K.Draggable
local function S() return ns.DB().settings end

-- Reapply bindings + CVars after a setting change (out of combat only)
local function ApplyFishing()
  if InCombatLockdown() then return end
  ns.UpdateMode(); ns.UpdateEnv()
end

---------------------------------------------------------------- key capture
-- A full-screen overlay grabs the next key or mouse button (Space, F, Shift+Middle Mouse...).
local MOUSE = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }
local function Mods()
  return (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "")
end
local LABEL = { key = "Fishing key", reelKey = "Reel-in key", swapKey = "Swap key" }
local cap
local function Capture(field)
  if InCombatLockdown() then ns.say("Can't change keys in combat."); return end
  if not cap then
    cap = CreateFrame("Button", "ForeverArtisanFishingKeyCapture", UIParent)
    cap:SetAllPoints(UIParent)
    cap:SetFrameStrata("FULLSCREEN_DIALOG")
    local bg = cap:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0, 0, 0, 0.55)
    cap.title = cap:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    cap.title:SetPoint("CENTER", 0, 30)
    cap.sub = cap:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    cap.sub:SetPoint("TOP", cap.title, "BOTTOM", 0, -12)
    cap.sub:SetText("Press any key, mouse button or controller button (Shift / Ctrl / Alt combos work). Esc, left- or right-click cancels.")
    cap:EnableMouse(true)
    cap:RegisterForClicks("AnyUp")
    local function Done(key)
      cap:EnableKeyboard(false); cap:Hide()
      if cap.EnableGamePadButton then pcall(cap.EnableGamePadButton, cap, false) end
      if key then ns.SetKey(cap.field, key) else ns.OnChange() end
    end
    cap:SetScript("OnKeyDown", function(_, key)
      if key == "LSHIFT" or key == "RSHIFT" or key == "LCTRL" or key == "RCTRL" or key == "LALT" or key == "RALT" then return end
      if key == "ESCAPE" then Done(nil); return end
      Done(Mods() .. key)
    end)
    -- controller buttons (PAD1, PADLSHOULDER, PADDUP...). Needs controller support turned on in the
    -- game's options. A button set up as a Shift / Ctrl / Alt stand-in is a modifier, like LSHIFT above.
    cap:SetScript("OnGamePadButtonDown", function(_, button)
      if type(button) ~= "string" then return end
      for _, cv in ipairs({ "GamePadEmulateShift", "GamePadEmulateCtrl", "GamePadEmulateAlt" }) do
        local ok, v = pcall(GetCVar, cv)
        if ok and v == button then return end
      end
      Done(Mods() .. button)
    end)
    cap:SetScript("OnClick", function(_, button)
      if MOUSE[button] then Done(Mods() .. MOUSE[button]) else Done(nil) end
    end)
    cap:SetScript("OnMouseWheel", function(_, d) Done(Mods() .. (d > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")) end)
    cap:EnableMouseWheel(true)
    cap:Hide()
  end
  cap.field = field
  cap.title:SetText("Set " .. LABEL[field])
  cap:Show()
  cap:EnableKeyboard(true)
  if cap.EnableGamePadButton then pcall(cap.EnableGamePadButton, cap, true) end
  if cap.SetPropagateKeyboardInput then pcall(cap.SetPropagateKeyboardInput, cap, false) end
  if cap.SetPropagateGamePadInput then pcall(cap.SetPropagateGamePadInput, cap, false) end
end
ns.CaptureKey = Capture -- for the tests

local function KeyButton(parent, x, y, field, _, w)
  local kb = Button(parent, "", w or 150, function() Capture(field) end)
  kb:SetPoint("TOPLEFT", x, y)
  local clr = Button(parent, "Clear", 56, function() ns.SetKey(field, "") end)
  clr:SetPoint("LEFT", kb, "RIGHT", 6, 0)
  kb.field = field
  return kb
end
local function SyncKey(kb)
  local s = S()
  local k = s[kb.field]
  -- one-button fishing: the reel-in row shows the fishing key instead of "none"
  if kb.field == "reelKey" and (not k or k == "") and s.reelSameKey and s.key and s.key ~= "" then
    kb:SetText(ns.KeyLabel(s.key) .. GRAY .. " (same key)|r")
    return
  end
  kb:SetText((k and k ~= "") and ns.KeyLabel(k) or (GRAY .. "none|r"))
end

---------------------------------------------------------------- item drop slot
local function ItemSlot(parent, x, y, label, onDrop, onRight, tipFn)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(36, 36); b:SetPoint("TOPLEFT", x, y)
  local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0, 0, 0, 0.5)
  b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", 2, -2); b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
  local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.15)
  if label then
    local lab = Text(b, "GameFontDisableSmall", "TOP", 0, -2, b, "BOTTOM"); lab:SetJustifyH("CENTER"); lab:SetText(label)
  end
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local function Drop()
    local kind, id = GetCursorInfo()
    if kind ~= "item" or not id then return false end
    onDrop(b, id); ClearCursor()
    return true
  end
  b:SetScript("OnReceiveDrag", Drop)
  b:SetScript("OnClick", function(self, button)
    if Drop() then return end
    if button == "RightButton" and onRight then onRight(self) end
  end)
  Tip(b, function(self)
    if self.itemId then GameTooltip:SetHyperlink("item:" .. self.itemId) elseif label then GameTooltip:AddLine(label) end
    if tipFn then tipFn(self) end
  end)
  return b
end

---------------------------------------------------------------- rows (log, goals)
local view = { tab = "fish", mode = "spot", key = nil, offset = 0, gmode = "goals", goffset = 0, doffset = 0 }
local BuildDerbyPage, RefreshDerbyPage
local function MakeRows(parent, n, y, withAction, offsetKey, rowH)
  rowH = rowH or ROW_H
  local list = CreateFrame("Frame", nil, parent)
  list:SetPoint("TOPLEFT", 14, y); list:SetSize(436, n * rowH)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(_, d) view[offsetKey] = math.max(0, view[offsetKey] - d); ns.OnChange() end)
  local rows = {}
  for i = 1, n do
    local r = CreateFrame("Button", nil, list)
    r:SetSize(436, rowH); r:SetPoint("TOPLEFT", 0, -(i - 1) * rowH)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetHighlightTexture(FA.UI.HIGHLIGHT, "ADD")
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(20, 20); r.icon:SetPoint("LEFT", 4, 0)
    r.left = Text(r, "GameFontHighlight", "LEFT", 30, 0, r, "LEFT"); r.left:SetWidth(210)
    r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.right:SetJustifyH("RIGHT")
    if rowH > ROW_H then
      -- name on top, progress bar underneath
      r.left:ClearAllPoints(); r.left:SetPoint("TOPLEFT", 30, -3)
      r.bar = CreateFrame("Frame", nil, r)
      r.bar:SetSize(BAR_W, 8); r.bar:SetPoint("TOPLEFT", 30, -21)
      local bbg = r.bar:CreateTexture(nil, "BACKGROUND"); bbg:SetAllPoints(); bbg:SetColorTexture(1, 1, 1, 0.1)
      r.fill = r.bar:CreateTexture(nil, "ARTWORK"); r.fill:SetPoint("TOPLEFT"); r.fill:SetPoint("BOTTOMLEFT")
    end
    if withAction then
      r.act = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
      r.act:SetSize(58, 20); r.act:SetPoint("RIGHT", -2, 0)
      r.right:SetPoint("RIGHT", r.act, "LEFT", -6, 0)
      if rowH > ROW_H then
        -- editable target: type a number, press Enter (or click away)
        local eb = CreateFrame("EditBox", nil, r, "InputBoxTemplate")
        eb:SetSize(42, 18); eb:SetPoint("RIGHT", r.act, "LEFT", -6, 0)
        eb:SetAutoFocus(false); eb:SetNumeric(true); eb:SetMaxLetters(4); eb:SetJustifyH("CENTER")
        local function Apply(self)
          local n = tonumber(self:GetText())
          if n and n > 0 and r.goalIndex then ns.SetGoalWant(r.goalIndex, n) end
        end
        eb:SetScript("OnEnterPressed", function(self) Apply(self); self:ClearFocus() end)
        eb:SetScript("OnEditFocusLost", Apply)
        eb:SetScript("OnEscapePressed", function(self) self:ClearFocus(); ns.OnChange() end)
        Tip(eb, function() GameTooltip:AddLine("Goal amount"); GameTooltip:AddLine("Type a number and press Enter.", 1, 1, 1) end)
        r.edit = eb
      end
    else
      r.right:SetPoint("RIGHT", -6, 0)
    end
    Tip(r, function(self)
      if self.itemId then GameTooltip:SetHyperlink("item:" .. self.itemId) end
      if self.tip then GameTooltip:AddLine(self.tip, 0.6, 0.8, 1, true) end
    end)
    rows[i] = r
  end
  return rows
end

---------------------------------------------------------------- window
local f, pages, tabs = nil, {}, {}

local function ShowTab(name)
  view.tab = name
  for k, p in pairs(pages) do p:SetShown(k == name) end
  for k, t in pairs(tabs) do t:SetEnabled(k ~= name) end
  ns.OnChange()
end
ns._ShowTab, ns._view, ns._pages = ShowTab, view, pages -- for the test suite

---------- page 1: Fishing
local function BuildFishingPage(p)
  Header(p, -4, "Status")
  p.lureIcon = p:CreateTexture(nil, "ARTWORK")
  p.lureIcon:SetSize(36, 36); p.lureIcon:SetPoint("TOPRIGHT", -18, -6)
  p.lureCount = Text(p, "NumberFontNormal", "BOTTOMRIGHT", -1, 1, p.lureIcon, "BOTTOMRIGHT")
  p.s1 = Text(p, nil, "TOPLEFT", 20, -24)
  p.s2 = Text(p, nil, "TOPLEFT", 20, -42)
  p.s3 = Text(p, nil, "TOPLEFT", 20, -60)

  Header(p, -86, "Settings")
  p.checks = {
    Check(p, "Put a lure on automatically", 16, -104, function() return S().autoLure end, function(v) S().autoLure = v end),
    Check(p, "Same key reels in (press it again on the splash)", 16, -152,
      function() return S().reelSameKey end, function(v) S().reelSameKey = v end, ApplyFishing),
    Check(p, "Chat line for each catch", 16, -176, function() return S().verbose end, function(v) S().verbose = v end),
    Check(p, "Show lure bar on screen", 16, -200, function() return S().hud end, function(v) S().hud = v end),
    -- a ping and a line on screen for a fishing pool in view or a rare catch (Extras.lua)
    -- (on = nil, off = false: `v and nil or false` was always false, so once off they never came back on.
    -- Discord report, Nov 22)
    Check(p, "Alerts: pools, rare catches, getaways", 240, -176, function() return S().alerts ~= false end,
      function(v) if v then S().alerts = nil else S().alerts = false end end),
    Check(p, "Alert sound", 240, -200, function() return S().alertSound ~= false end,
      function(v) if v then S().alertSound = nil else S().alertSound = false end end),
  }

  -- Splash sound: Off / Soft / Medium / Loud, click to step through (0.9.49)
  Text(p, nil, "TOPLEFT", 22, -133):SetText("Splash sound:")
  local sb = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
  sb:SetSize(90, 22); sb:SetPoint("TOPLEFT", 130, -128)
  sb:SetScript("OnClick", function()
    local order, cur, nxt = ns.SPLASH_ORDER, S().splash or "off", 1
    for i, k in ipairs(order) do if k == cur then nxt = i % #order + 1 end end
    S().splash = order[nxt]
    ApplyFishing(); ns.OnChange()
  end)
  Tip(sb, function()
    GameTooltip:AddLine("Splash sound while fishing")
    GameTooltip:AddLine("Soft, Medium or Loud: turns up sound effects and mutes music and ambience while your pole is on, "
      .. "and you hear sounds from your character instead of the camera, so your own bobber sounds closer than "
      .. "other players' splashes. Off: your sound settings stay as they are. Everything goes back when the pole comes off.", 1, 1, 1, true)
  end)
  p.splashBtn = sb

  Text(p, nil, "TOPLEFT", 22, -238):SetText("Fishing key:")
  p.keyBtn = KeyButton(p, 130, -234, "key", ApplyFishing)
  Text(p, nil, "TOPLEFT", 22, -266):SetText("Reel-in key:")
  p.reelBtn = KeyButton(p, 130, -262, "reelKey", ApplyFishing)
  p.reelHint = Text(p, "GameFontDisableSmall", "TOPLEFT", 22, -288); p.reelHint:SetWidth(430)

  Text(p, nil, "TOPLEFT", 22, -314):SetText("Lure to use:")
  local lb = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
  -- wide enough for "Best: Aquadynamic Fish Attractor (+100)"; anything longer is cut with "..." inside the button
  lb:SetSize(300, 22); lb:SetPoint("TOPLEFT", 130, -310)
  local lfs = lb.GetFontString and lb:GetFontString()
  if lfs then lfs:SetWidth(288); lfs:SetWordWrap(false) end
  lb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  lb:SetScript("OnClick", function(_, button)
    if button == "RightButton" then S().lure = nil; ns.OnChange(); return end
    local opts = { false }
    for _, l in ipairs(ns.BagLures()) do if l.usable then opts[#opts + 1] = ns.ItemName(l.id) end end
    local cur, idx = S().lure, 1
    for i, name in ipairs(opts) do if name and cur and name:lower() == cur:lower() then idx = i end end
    S().lure = opts[(idx % #opts) + 1] or nil
    ns.OnChange()
  end)
  Tip(lb, function()
    GameTooltip:AddLine("Click: next lure in your bags you can use")
    GameTooltip:AddLine("Right-click: back to the best one", 1, 1, 1)
    for _, l in ipairs(ns.BagLures()) do
      if not l.usable then GameTooltip:AddLine(("%s (+%d): needs Fishing %d"):format(ns.ItemName(l.id), l.bonus, l.req), 0.6, 0.6, 0.6) end
    end
  end)
  p.lureBtn = lb

  Header(p, -348, "Weapon swap")
  local LBL = { pole = "Pole", mh = "Main hand", oh = "Off hand" }
  local RANGED_NOTE = "Your wand, bow or gun stays in the ranged slot. The pole only uses your hands, so there's nothing to swap."
  local function slot(kind, x)
    local b = ItemSlot(p, x, -368, LBL[kind],
      function(_, id)
        if ns.GearFits(id, kind) then ns.SetGear(kind, id)
        elseif ns.IsRanged(id) then ns.say(RANGED_NOTE)
        else
          -- say what kind of item it is, so a mismatch can be reported
          local loc = select(4, ((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant)(id))
          ns.say(("That can't go in the %s slot (%s)."):format(LBL[kind]:lower(), _G[loc or ""] or loc or "unknown type"))
        end
      end,
      function() ns.SetGear(kind, nil) end,
      function(self)
        GameTooltip:AddLine(self.auto and "What you wore before the pole: the swap puts this back." or "Drag an item here to swap to it instead (until you wear something else).", 0.6, 0.8, 1, true)
        GameTooltip:AddLine("Right-click to clear.", 0.6, 0.6, 0.6)
      end)
    b.slot = kind
    return b
  end
  p.slots = { slot("pole", 22), slot("mh", 72), slot("oh", 122) }
  -- the ranged slot, shown so a wand has an obvious home: read only, it stays on while you fish
  p.ranged = ItemSlot(p, 172, -368, "Ranged",
    function() ns.say(RANGED_NOTE) end, nil,
    function(self)
      GameTooltip:AddLine(self.itemId and "Stays on while you fish. The pole only uses your hands."
        or "Nothing in your ranged slot.", 0.6, 0.8, 1, true)
    end)
  Text(p, nil, "TOPLEFT", 222, -372):SetText("Swap key:")
  p.swapKeyBtn = KeyButton(p, 290, -368, "swapKey", ns.UpdateSwapKey, 100)
  local gh = Text(p, "GameFontDisableSmall", "TOPLEFT", 222, -396); gh:SetWidth(228)
  gh:SetText("Toggles pole <-> weapons, even in combat. Swaps back to what you wore before the pole. In combat, the fishing key grabs your weapons.")

  -- profession gear from your bags: a better pole, a fishing line to put on (hover for all)
  p.gearHover = CreateFrame("Frame", nil, p); p.gearHover:SetPoint("TOPLEFT", 20, -446); p.gearHover:SetSize(430, 32)
  p.gear = Text(p.gearHover, "GameFontHighlightSmall", "TOPLEFT", 0, 0); p.gear:SetWidth(430); p.gear:SetJustifyH("LEFT")
  K.Tip(p.gearHover, function()
    GameTooltip:AddLine("Fishing gear")
    for _, l in ipairs(ForeverArtisan.GearLines and ForeverArtisan.GearLines("Fishing") or {}) do GameTooltip:AddLine(l, 1, 1, 1, true) end
    GameTooltip:AddLine("Read from your gear and bags. ForeverArtisan never equips anything for you.", 0.6, 0.6, 0.6, true)
  end)
end

local function RefreshFishingPage(p)
  local s = S()
  local left, pole = ns.LureLeft(), ns.PoleEquipped()
  local lureTxt = left > 0 and ((left > 60 and GREEN or YELLOW) .. Clock(left) .. "|r") or (RED .. "none|r")
  -- the pole's +Fishing and its line, read from the tooltip
  local g = ForeverArtisan.GearFor and ForeverArtisan.GearFor("Fishing")
  local poleTxt = pole and (GREEN .. "equipped|r") or (GRAY .. "not equipped|r")
  if pole and g then
    local bits = {}
    if g.bonus and g.bonus > 0 then bits[#bits + 1] = "+" .. g.bonus end
    if g.line then bits[#bits + 1] = g.line end
    if #bits > 0 then poleTxt = poleTxt .. GRAY .. " (" .. table.concat(bits, ", ") .. ")|r" end
  end
  p.s1:SetText(("Pole: %s     Lure on pole: %s"):format(poleTxt, lureTxt))
  -- bag reminders only (what you wear is in the pole line)
  local bagLines = {}
  for _, l in ipairs(ForeverArtisan.GearLines and ForeverArtisan.GearLines("Fishing") or {}) do
    if l:find("In your bags", 1, true) then bagLines[#bagLines + 1] = l end
  end
  p.gear:SetText(table.concat(bagLines, "\n", 1, math.min(2, #bagLines)))
  p.gearHover:SetShown(#bagLines > 0)
  local i = ns.SkillInfo()
  p.s2:SetText(("Fishing skill: %s%s%s"):format(
    i.rank and ns.SkillTotalText(i)
      or (i.notLearned and (YELLOW .. "not learned yet|r" .. GRAY .. " (any Fishing trainer teaches it)|r"))
      or (GRAY .. "unknown (fills in at your next skill-up)|r"),
    "",
    i.capped and (RED .. "  capped: train|r") or ""))
  local zone, sub = ns.Where()
  p.s3:SetText(("Spot: %s%s|r  %s(%s)|r"):format(GOLD, sub, GRAY, zone))
  local id = ns.PickLure()
  p.lureIcon:SetTexture(id and Icon(id) or 134400)
  p.lureIcon:SetDesaturated(not id)
  p.lureCount:SetText(id and ns.ItemCount(id) or "")

  for _, c in ipairs(p.checks) do c:Sync() end
  local sp = s.splash or "off"
  p.splashBtn:SetText(sp:sub(1, 1):upper() .. sp:sub(2))
  SyncKey(p.keyBtn); SyncKey(p.reelBtn); SyncKey(p.swapKeyBtn)
  p.reelHint:SetText(GRAY .. "Right now: |r" .. ns.KeyNow() .. GRAY .. ".|r")

  local lures = ns.BagLures()
  if s.lure then
    local have = 0
    local need
    for _, l in ipairs(lures) do
      if ns.ItemName(l.id):lower() == s.lure:lower() then have = l.count; need = not l.usable and l.req end
    end
    p.lureBtn:SetText(("%s (%d)"):format(s.lure, have) .. (need and (RED .. " needs " .. need .. "|r") or ""))
  else
    local best = lures[1]
    p.lureBtn:SetText((best and best.usable) and ("Best: %s (+%d)"):format(ns.ItemName(best.id), best.bonus)
      or best and (GRAY .. "Best: none you can use yet|r")
      or (GRAY .. "Best (none in bags)|r"))
  end

  -- what you're wearing right now counts as "last worn" (the slots fill in without dragging)
  if ns.TrackGear then ns.TrackGear() end
  local mh, oh, poleId = ns.GearSet()
  local g = (ns.CharRec and ns.CharRec() or {}).gear or {}
  local eff = { pole = poleId, mh = mh, oh = oh }
  for _, sl in ipairs(p.slots) do
    local sid = eff[sl.slot]
    sl.itemId = sid
    sl.auto = sid and sl.slot ~= "pole" and g[sl.slot] ~= sid
    sl.icon:SetTexture(sid and Icon(sid) or nil)
    -- full color either way: gray read as "missing" (Kerry, Nov 20). The tooltip says which it is.
    sl.icon:SetDesaturated(false)
    sl.icon:SetAlpha(1)
  end
  local rid = GetInventoryItemID and GetInventoryItemID("player", 18)
  p.ranged.itemId = rid
  p.ranged.icon:SetTexture(rid and Icon(rid) or nil)
end

---------- page 2: Progress
local function BuildProgressPage(p)
  Header(p, -4, "Fishing skill")
  -- pop the skill bar out into a see-through window on screen (0.9.52)
  p.pop = Button(p, "Pop out", 70, function() ns.SkillPopSet(not ns.SkillPopOn()) end)
  p.pop:SetHeight(20); p.pop:SetPoint("TOPRIGHT", -24, -2)
  Tip(p.pop, function()
    GameTooltip:AddLine("Pop the skill bar out")
    GameTooltip:AddLine("Your skill, its bar and this session's pace in a small see-through window you can drag anywhere. The x puts it back.", 1, 1, 1, true)
  end)
  -- start this session's numbers over (0.9.61)
  p.resetSes = Button(p, "Reset session", 100, function() ns.ResetSession() end)
  p.resetSes:SetHeight(20); p.resetSes:SetPoint("RIGHT", p.pop, "LEFT", -6, 0)
  Tip(p.resetSes, function()
    GameTooltip:AddLine("Start the session over")
    GameTooltip:AddLine("Skill-ups, catches, worth, trunks and pace count from now. Your catch log is kept.", 1, 1, 1, true)
  end)
  p.big = Text(p, "GameFontNormalLarge", "TOPLEFT", 20, -24)
  local bar = CreateFrame("Frame", nil, p)
  bar:SetSize(420, 10); bar:SetPoint("TOPLEFT", 20, -50)
  local bg = bar:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(1, 1, 1, 0.1)
  p.fill = bar:CreateTexture(nil, "ARTWORK"); p.fill:SetPoint("TOPLEFT"); p.fill:SetPoint("BOTTOMLEFT")
  p.fill:SetColorTexture(0.83, 0.66, 0.31, 0.85)
  p.bar = bar
  p.l1 = Text(p, nil, "TOPLEFT", 20, -68)
  p.l2 = Text(p, nil, "TOPLEFT", 20, -86)
  p.l3 = Text(p, nil, "TOPLEFT", 20, -104)
  for _, fs in ipairs({ p.l1, p.l2, p.l3 }) do fs:SetWidth(430); fs:SetWordWrap(false) end
  p.l4 = Text(p, "GameFontHighlightSmall", "TOPLEFT", 20, -126); p.l4:SetWidth(430)
  -- Waypoint to whoever teaches the next rank (0.9.50)
  p.rankWay = Button(p, "Waypoint", 84, function()
    local V = ForeverArtisan.Vendors
    if p.rankNPC and V and V.waypoint then V.waypoint(p.rankNPC) end
  end)
  p.rankWay:SetPoint("TOPRIGHT", -16, -124); p.rankWay:Hide()
  Tip(p.rankWay, function()
    local n = p.rankNPC
    GameTooltip:AddLine("Waypoint")
    if n then GameTooltip:AddLine(n.n .. ", " .. (n.s or n.z or "?"), 1, 1, 1) end
  end)

  Header(p, -176, "Catch goals")
  p.newId = nil
  p.dropSlot = ItemSlot(p, 20, -196, nil,
    function(self, id) p.newId = id; self.itemId = id; self.icon:SetTexture(Icon(id)); self.plus:Hide() end,
    function(self) p.newId = nil; self.itemId = nil; self.icon:SetTexture(nil); self.plus:Show() end,
    function() GameTooltip:AddLine("Drag a fish (or any item) here from your bags, then click Add goal.", 0.6, 0.8, 1, true) end)
  -- make the empty slot obvious: gold border + a "+"
  local ds = p.dropSlot
  local edge = ds:CreateTexture(nil, "BORDER"); edge:SetPoint("TOPLEFT", -2, 2); edge:SetPoint("BOTTOMRIGHT", 2, -2)
  edge:SetColorTexture(0.83, 0.66, 0.31, 0.6)
  local inner = ds:CreateTexture(nil, "BORDER", nil, 1); inner:SetAllPoints(); inner:SetColorTexture(0.05, 0.05, 0.05, 1)
  ds.plus = ds:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge"); ds.plus:SetPoint("CENTER", 0, 1); ds.plus:SetText("+")
  local dl = Text(p, "GameFontDisableSmall", "TOP", 0, -4, ds, "BOTTOM"); dl:SetJustifyH("CENTER"); dl:SetText("drop item")
  Text(p, nil, "TOPLEFT", 66, -206):SetText("Amount")
  local eb = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
  eb:SetSize(44, 20); eb:SetPoint("TOPLEFT", 124, -202)
  eb:SetAutoFocus(false); eb:SetNumeric(true); eb:SetMaxLetters(4); eb:SetText("20")
  eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  p.amount = eb
  local add = Button(p, "Add goal", 84, function()
    if not p.newId then ns.say("Drag a fish from your bags into the + box (left of Amount), or right-click a fish in the Catch log.") return end
    ns.AddGoal(p.newId, tonumber(eb:GetText()) or 20)
    p.newId = nil; p.dropSlot.itemId = nil; p.dropSlot.icon:SetTexture(nil); p.dropSlot.plus:Show()
  end)
  add:SetPoint("TOPLEFT", 176, -201)
  p.suggestBtn = Button(p, "Suggest from Cooking", 170, function()
    view.gmode = (view.gmode == "cook") and "goals" or "cook"; view.goffset = 0; ns.OnChange()
  end)
  p.suggestBtn:SetPoint("TOPLEFT", 268, -201)
  p.ghead = Text(p, "GameFontHighlightSmall", "TOPLEFT", 20, -252); p.ghead:SetWidth(430)
  p.rows = MakeRows(p, GOAL_ROWS, -268, true, "goffset", GOAL_H)
  p.empty = Text(p, "GameFontDisable", "TOPLEFT", 30, -286); p.empty:SetWidth(400)
end

-- the skill block's text: { big, pct, capped, l1, l2, l3 } (the tab and its pop-out say the same thing)
function ns.SkillBlock()
  local i = ns.SkillInfo()
  local out = { info = i, pct = 0 }
  if i.rank then
    out.big = ns.SkillTotalText(i)
    out.pct = (i.max and i.max > 0) and math.min(1, i.rank / i.max) or 0
    out.capped = i.capped
  else
    out.big = i.notLearned and (GRAY .. "Fishing not learned yet|r") or (GRAY .. "Skill unknown|r")
  end
  local ses = ns.session
  -- this session: skill-ups, catches and what the catch is worth (Extras.lua); per hour on the pace line
  local st = ns.SessionStats and ns.SessionStats()
  local wait = ns.TrunksWaiting and ns.TrunksWaiting() or 0
  local trunkNote = wait > 0 and (GRAY .. (" (+%d trunk%s to open)|r"):format(wait, wait == 1 and "" or "s")) or ""
  local worth = ((st and st.value > 0) and (GRAY .. "   ·   worth ~|r" .. (FA.Money and FA.Money(st.value) or st.value)) or "") .. trunkNote
  out.l1 = ("This session: %s+%d|r skill-ups from %d catches%s"):format(GREEN, i.gained or 0, ses.catches, worth)
  out.l2 = ("%d catch%s since the last point%s"):format(i.sinceUp or 0, (i.sinceUp or 0) == 1 and "" or "es",
    i.cpp and ("   ·   about %.1f catches per point"):format(i.cpp) or "")
  if i.capped then
    out.l3 = RED .. "Capped. Catches aren't giving skill until you train.|r"
  elseif i.catchesToCap then
    out.l3 = ("~%d catches to %d%s"):format(i.catchesToCap, i.max,
      i.minsToCap and (" (~" .. i.minsToCap .. " min at this pace)") or "")
  else
    out.l3 = GRAY .. "Skill up once to see your pace.|r"
  end
  -- short forms for the pop-out window (Kerry, Nov 22: "about 2.0 catches per..." was cut off)
  local sep = GRAY .. "  ·  |r"
  out.s1 = ("%s+%d|r skill-up%s%s%d catch%s"):format(GREEN, i.gained or 0, (i.gained or 0) == 1 and "" or "s", sep,
    ses.catches, ses.catches == 1 and "" or "es") .. ((st and st.value > 0) and (sep .. GRAY .. "worth ~|r" .. (FA.Money and FA.Money(st.value) or st.value)) or "")
  out.s2 = ("%d since the last point"):format(i.sinceUp or 0) .. (i.cpp and (sep .. ("~%.1f per point"):format(i.cpp)) or "")
  if i.capped then out.s3 = RED .. "Capped: train to keep going|r"
  elseif i.catchesToCap then
    out.s3 = ("~%d catches to %d"):format(i.catchesToCap, i.max) .. (i.minsToCap and (sep .. "~" .. i.minsToCap .. " min") or "")
  else out.s3 = GRAY .. "Skill up once to see your pace|r" end
  out.perHour = st and st.perHour and (GRAY .. ("%d catches an hour, ~%s|r"):format(st.perHour.catches,
    FA.Money and FA.Money(st.perHour.value) or st.perHour.value)) or nil
  -- trunks not opened yet: on the last line of the pop-out (line 1 is full)
  if wait > 0 then
    local t = GRAY .. ("+%d trunk%s to open|r"):format(wait, wait == 1 and "" or "s")
    out.perHour = out.perHour and (out.perHour .. sep .. t) or t
  end
  return out
end

local function RefreshProgressPage(p)
  local sb = ns.SkillBlock()
  local i = sb.info
  p.big:SetText(sb.big)
  p.fill:SetWidth(math.max(1, 420 * sb.pct))
  p.fill:SetColorTexture(sb.capped and 1 or 0.83, sb.capped and 0.25 or 0.66, sb.capped and 0.25 or 0.31, 0.85)
  local st = ns.SessionStats and ns.SessionStats()
  p.l1:SetText(sb.l1); p.l2:SetText(sb.l2); p.l3:SetText(sb.l3)
  if p.pop then p.pop:SetText(ns.SkillPopOn() and "Pop in" or "Pop out") end
  if ns.RefreshSkillPop then ns.RefreshSkillPop() end
  p.l4:SetText(i.advice and (GOLD .. "Next rank (" .. (i.faction or "") .. "): |r" .. i.advice) or "")
  p.rankNPC = i.rankNPC
  p.rankWay:SetShown(i.rankNPC ~= nil)
  p.l4:SetWidth(i.rankNPC and 340 or 430)
  if st and st.perHour then
    p.l3:SetText(p.l3:GetText() .. GRAY .. ("   ·   per hour: %d catches, ~%s|r"):format(st.perHour.catches,
      FA.Money and FA.Money(st.perHour.value) or st.perHour.value))
  end

  -- goals or cooking suggestions
  local data = {}
  if view.gmode == "cook" then
    p.suggestBtn:SetText("Back to goals")
    local list, rank, why = ns.CookingSuggestions()
    if why then
      p.ghead:SetText(why)
    else
      p.ghead:SetText(("Fish your learned Cooking recipes use (Cooking %d). Amount = enough for up to 25 skill-ups."):format(rank or 0))
    end
    -- fish that are already goals say so (the goals list is one click away: Back to goals)
    local isGoal = {}
    for _, g in ipairs(ns.GoalRows()) do isGoal[g.id] = g end
    for _, sgt in ipairs(list) do
      local g = isGoal[sgt.id]
      data[#data + 1] = { id = sgt.id, icon = Icon(sgt.id), left = sgt.name,
        right = g and (GREEN .. ("goal: %d / %d"):format(g.have, g.want) .. "|r")
          or ("%s, gray at %d"):format(sgt.recipe, sgt.grayAt),
        act = g and "Goal set" or "+ Goal", actOff = g and true or nil,
        tip = ("%d per %s. Add a goal for %d."):format(sgt.per, sgt.recipe, sgt.want),
        -- add it and go back to the goals list, so you see it there
        onAct = function() ns.AddGoal(sgt.id, sgt.want, sgt.name); view.gmode = "goals"; view.goffset = 0; ns.OnChange() end }
    end
    p.empty:SetText((#data == 0 and not why) and "None of your learned recipes need fish right now." or "")
  else
    p.suggestBtn:SetText("Suggest from Cooking")
    local rows = ns.GoalRows()
    p.ghead:SetText(#rows > 0 and "Counts fish caught since you logged in (resets each login). Click a number to change a goal." or "")
    for _, g in ipairs(rows) do
      local done = g.have >= g.want
      data[#data + 1] = { id = g.id, icon = Icon(g.id), pct = math.min(1, g.have / math.max(g.want, 1)), done = done,
        left = (done and GREEN or "") .. g.name .. (done and "|r" or ""),
        right = ("%s%d  /|r"):format(done and GREEN or YELLOW, g.have), want = g.want, goalIndex = g.i,
        tip = (g.best and ("Best logged spot: " .. g.best) or "No logged spot yet.")
          .. (ns.FishTimeTip and ns.FishTimeTip(g.id) and ("\n" .. ns.FishTimeTip(g.id)) or ""),
        act = "Remove", onAct = function() ns.RemoveGoal(g.i) end }
    end
    p.empty:SetText(#data == 0 and "No goals yet. Drag a fish into the + box above, use Suggest from Cooking, or right-click a fish in the catch log." or "")
  end
  view.goffset = math.min(view.goffset, math.max(0, #data - GOAL_ROWS))
  for n, r in ipairs(p.rows) do
    local d = data[n + view.goffset]
    if d then
      r.icon:SetTexture(d.icon); r.left:SetText(d.left); r.right:SetText(d.right)
      r.itemId, r.tip = d.id, d.tip
      r.act:SetText(d.act); r.act:SetScript("OnClick", d.onAct)
      if r.act.SetEnabled then r.act:SetEnabled(not d.actOff) end
      r.goalIndex = d.goalIndex
      if r.edit then
        if d.want then
          r.edit:Show()
          r.right:ClearAllPoints(); r.right:SetPoint("RIGHT", r.edit, "LEFT", -8, 0)
          if not r.edit:HasFocus() then r.edit:SetText(tostring(d.want)) end
        else
          r.edit:Hide()
          r.right:ClearAllPoints(); r.right:SetPoint("RIGHT", r.act, "LEFT", -6, 0)
        end
      end
      if d.pct then
        r.bar:Show()
        r.fill:SetWidth(math.max(1, BAR_W * d.pct))
        if d.done then r.fill:SetColorTexture(0.25, 1, 0.25, 0.85) else r.fill:SetColorTexture(0.83, 0.66, 0.31, 0.85) end
      else
        r.bar:Hide()
      end
      r:Show()
    else
      r:Hide()
    end
  end
end

---------- page 3: Catch log
local function BuildLogPage(p)
  local tSpot = Button(p, "This spot", 90, function() view.mode, view.key, view.offset = "spot", nil, 0; ns.OnChange() end)
  tSpot:SetPoint("TOPLEFT", 16, -2)
  local tAll = Button(p, "All spots", 90, function() view.mode, view.offset = "all", 0; ns.OnChange() end)
  tAll:SetPoint("LEFT", tSpot, "RIGHT", 6, 0)
  p.tSpot, p.tAll = tSpot, tAll
  -- add everything on the current list as a goal (amount from the Progress tab)
  p.addAll = Button(p, "Add as goals", 120, function()
    local list = {}
    for _, e in ipairs(p.shown or {}) do
      if e.itemId then list[#list + 1] = { id = e.itemId, name = e.itemName } end
    end
    if #list == 0 then ns.say("Nothing on this list yet.") return end
    local amt = pages.progress and pages.progress.amount and tonumber(pages.progress.amount:GetText())
    ns.AddGoals(list, amt or 20)
  end)
  p.addAll:SetPoint("TOPRIGHT", -12, -2)
  Tip(p.addAll, function()
    GameTooltip:AddLine("Add as goals")
    GameTooltip:AddLine("Adds everything on this list, using the Amount on the Progress tab. Skips anything already a goal.", 1, 1, 1, true)
  end)
  p.header = Text(p, "GameFontHighlightSmall", "TOPLEFT", 20, -32); p.header:SetWidth(430)
  p.all = MakeRows(p, LOG_MAX, -50, false, "offset")
  p.rows = {}
  for i = 1, LOG_ROWS do p.rows[i] = p.all[i] end
  for i = LOG_ROWS + 1, LOG_MAX do p.all[i]:Hide() end
  for _, r in ipairs(p.all) do
    r:SetScript("OnClick", function(self, button)
      if button == "RightButton" and self.itemId then
        ns.AddGoal(self.itemId, 20, self.itemName)
      elseif self.spotKey then
        view.mode, view.key, view.offset = "spot", self.spotKey, 0; ns.OnChange()
      end
    end)
  end
  p.empty = Text(p, "GameFontDisable", "TOP", 0, -100, p, "TOP"); p.empty:SetJustifyH("CENTER")
  p.footer = Text(p, "GameFontHighlightSmall", "BOTTOMLEFT", 20, 40, p, "BOTTOMLEFT")
  -- kept inside the window: a long "Pools seen here" line wraps instead of running past the edge (0.9.61)
  p.footer:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -20, 40)
  p.footer:SetJustifyH("LEFT"); p.footer:SetWordWrap(true)
  local reset = Button(p, "Reset log", 110, function(self)
    if self.armed then
      ns.ResetLog(); self.armed = false; self:SetText("Reset log")
    else
      self.armed = true; self:SetText(RED .. "Click to confirm|r")
      C_Timer.After(3, function() self.armed = false; self:SetText("Reset log") end)
    end
  end)
  reset:SetPoint("BOTTOMRIGHT", -16, 12)
  local help = Text(p, "GameFontDisableSmall", "BOTTOMLEFT", 20, 18, p, "BOTTOMLEFT"); help:SetWidth(310)
  help:SetText("Wheel: scroll  ·  Click a spot: open it  ·  Right-click a fish: goal")
end

local function SpotItems(z)
  local list = {}
  for id, it in pairs(z.items) do list[#list + 1] = { id = id, it = it } end
  table.sort(list, function(a, b) return a.it.hauls > b.it.hauls end)
  return list
end

local function RefreshLogPage(p)
  local db = ns.DB()
  local data = {}
  p.tSpot:SetEnabled(not (view.mode == "spot" and not view.key))
  p.tAll:SetEnabled(view.mode ~= "all")
  if view.mode == "all" then
    local spots, total = {}, 0
    -- best gold an hour first; spots without enough catches yet after them, by catches (0.9.61)
    local worth = ns.SpotWorth and ns.SpotWorth() or {}
    for key, z in pairs(db.zones) do
      if z.catches > 0 or z.casts > 0 then spots[#spots + 1] = { key = key, z = z, w = worth[key] } end
    end
    table.sort(spots, function(a, b)
      local pa, pb = a.w and a.w.perHour, b.w and b.w.perHour
      if (pa ~= nil) ~= (pb ~= nil) then return pa ~= nil end
      if pa and pb and pa ~= pb then return pa > pb end
      return a.z.catches > b.z.catches
    end)
    for _, sp in ipairs(spots) do
      local z = sp.z
      total = total + z.catches
      local top = SpotItems(z)[1]
      local rate = z.casts > 0 and math.floor(z.catches * 100 / z.casts + 0.5) .. "% hooked" or ""
      local w = sp.w
      local gph = (w and w.perHour) and (GOLD .. "~" .. FA.Money(w.perHour) .. "/hr|r   ") or (GRAY .. "--/hr   |r")
      local tip
      if w then
        tip = ("Worth ~%s over %d catches in about %d min, at today's prices%s%s.%s"):format(
          FA.Money(w.value), w.catches, math.floor(w.mins + 0.5),
          w.trunks > 0 and (", plus " .. w.trunks .. " trunk" .. (w.trunks == 1 and "" or "s") .. " (not valued)") or "",
          w.unpriced > 0 and (", " .. w.unpriced .. " with no price yet") or "",
          w.perHour and "" or "\nNeeds 10 catches and 10 minutes here for a rate.")
      end
      data[#data + 1] = { icon = top and Icon(top.id), left = z.sub .. GRAY .. "  " .. z.zone .. "|r",
        right = gph .. ("%d catches   %s"):format(z.catches, rate), spotKey = sp.key, tip = tip }
    end
    p.header:SetText(("%d spots logged, %d catches total. Best gold an hour first."):format(#spots, total))
    p.empty:SetText(#spots == 0 and "Nothing logged yet. Go catch something." or "")
  else
    local z
    if view.key then z = db.zones[view.key] end
    if not z then z = ns.ZoneRec() end
    local c = math.max(z.catches, 1)
    for _, e in ipairs(SpotItems(z)) do
      local it = e.it
      data[#data + 1] = { icon = Icon(e.id), itemId = e.id, itemName = it.name,
        left = QColor(it.q) .. (ns.NameOr(it.name, e.id)) .. "|r",
        right = ("%d%%   %d caught%s%s"):format(math.floor(it.hauls * 100 / c + 0.5), it.n,
          it.minSkill and ("   skill " .. it.minSkill) or "",
          (ns.FishTime and ns.FishTime(e.id)) and (GOLD .. "   " .. ns.FishTime(e.id) .. "|r") or ""),
        tip = ("Seen %d times here%s. Right-click to make it a goal."):format(it.hauls, it.lastSeen and (", last " .. it.lastSeen) or "")
          .. (ns.FishTimeTip and ns.FishTimeTip(e.id) and ("\n" .. ns.FishTimeTip(e.id)) or "") }
    end
    local rate = z.casts > 0 and (", " .. math.floor(z.catches * 100 / z.casts + 0.5) .. "% hooked") or ""
    p.header:SetText(("%s%s|r %s(%s)|r   %d catches, %d casts, %d got away%s"):format(
      GOLD, z.sub, GRAY, z.zone, z.catches, z.casts, z.escaped, rate))
    p.empty:SetText(#data == 0 and "No catches at this spot yet." or "")
    local pools = ns.PoolsAt and ns.PoolsAt(z.zone .. " / " .. z.sub) or {}
    if #pools > 0 then
      local names = {}
      for k2 = 1, math.min(3, #pools) do names[#names + 1] = ("%s (%d)"):format(pools[k2].name, pools[k2].spots) end
      p.poolLine = GOLD .. "Pools seen here: |r" .. table.concat(names, ", ")
    else
      p.poolLine = nil
    end
  end
  if view.mode == "all" then p.poolLine = nil end
  p.shown = data
  local spotView = view.mode ~= "all"
  p.addAll:SetShown(spotView)
  view.offset = math.min(view.offset, math.max(0, #data - #p.rows))
  for i, r in ipairs(p.rows) do
    local d = data[i + view.offset]
    if d then
      r.icon:SetTexture(d.icon or 134400); r.left:SetText(d.left); r.right:SetText(d.right)
      r.itemId, r.itemName, r.spotKey, r.tip = d.itemId, d.itemName, d.spotKey, d.tip
      r:Show()
    else
      r:Hide()
    end
  end
  p.footer:SetText(p.poolLine or ("%d catches in the raw log%s"):format(#db.raw,
    #data > #p.rows and ("   |   showing %d-%d of %d"):format(view.offset + 1, math.min(#data, view.offset + #p.rows), #data) or ""))
end

---------- page 4: Cast marker
BuildDerbyPage = function(p)
  Header(p, -2, "Cast marker")
  -- pop it out into a see-through window on screen (0.9.52)
  p.pop = Button(p, "Pop out", 70, function() ns.CastPopSet(not ns.CastPopOn()) end)
  p.pop:SetHeight(20); p.pop:SetPoint("TOPRIGHT", -24, 0)
  Tip(p.pop, function()
    GameTooltip:AddLine("Pop the cast marker out")
    GameTooltip:AddLine("Its controls in a small see-through window you can drag anywhere. The x puts it back.", 1, 1, 1, true)
  end)
  p.mstat = Text(p, nil, "TOPLEFT", 20, -20); p.mstat:SetWidth(430)
  local set = Button(p, "Set marker", 96, function() ns.CalibrateMarker(false) end)
  set:SetPoint("TOPLEFT", 16, -40)
  Tip(set, function()
    GameTooltip:AddLine("Set marker (start over)")
    GameTooltip:AddLine("Cast first, then click this and click on your bobber. Also saves your camera view.", 1, 1, 1, true)
  end)
  local add = Button(p, "Add cast", 84, function() ns.CalibrateMarker(true) end)
  add:SetPoint("LEFT", set, "RIGHT", 6, 0)
  Tip(add, function()
    GameTooltip:AddLine("Add cast")
    GameTooltip:AddLine("Cast again without turning, then click this and click the new bobber. 4-5 casts gives a reliable average and scatter ring.", 1, 1, 1, true)
  end)
  local snap = Button(p, "Snap camera", 100, function() ns.SnapCamera() end)
  snap:SetPoint("LEFT", add, "RIGHT", 6, 0)
  Tip(snap, function()
    GameTooltip:AddLine("Snap camera")
    GameTooltip:AddLine("Puts the camera back where it was when you set the marker. Also bindable: Key Bindings > AddOns > Snap to fishing camera.", 1, 1, 1, true)
  end)
  p.show = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
  p.show:SetSize(24, 24); p.show:SetPoint("LEFT", snap, "RIGHT", 10, 0)
  local sl = Text(p.show, "GameFontHighlight", "LEFT", 24, 0, p.show, "LEFT"); sl:SetText("Show")
  p.show:SetScript("OnClick", function(self) S().showMarker = self:GetChecked() and true or false; ns.UpdateMarker() end)
  local hint = Text(p, "GameFontDisableSmall", "TOPLEFT", 20, -70); hint:SetWidth(430)
  hint:SetText("Casts land roughly the same spot ahead of you, with some random scatter. Stand still, cast 4-5 times and " ..
    "Add cast each time; then turn so the ring covers the pool. Hold right mouse to turn so the camera stays behind you. " ..
    "Red = zoom changed: click Snap camera.")

  -- (0.9.52: the fishing derby section is gone; the game announces the derby itself, Kerry, Nov 22)
end

RefreshDerbyPage = function(p)
  p.mstat:SetText(ns.MarkerLine())
  p.show:SetChecked(S().showMarker and true or false)
  if p.pop then p.pop:SetText(ns.CastPopOn() and "Pop in" or "Pop out") end
  if ns.RefreshCastPop then ns.RefreshCastPop() end
end

-- the marker's status line (the tab and the pop-out window say the same thing)
function ns.MarkerLine()
  local m = S().marker
  if m and m.x then
    local z = GetCameraZoom and GetCameraZoom()
    local off = z and m.zoom and math.abs(z - m.zoom) > 0.75
    local n = m.samples and #m.samples or 1
    return off and (RED .. "Marker set, but your camera zoom changed. Click Snap camera.|r")
      or (GREEN .. ("Marker set from %d cast%s.|r "):format(n, n == 1 and "" or "s") ..
        (n < 4 and "Add a few more casts for a reliable spot." or "Shows while your pole is equipped."))
  end
  return GRAY .. "Not set yet. Cast, click Set marker, then click on your bobber.|r"
end

---------- the Cast marker tab, popped out (0.9.52)
-- Kerry, Nov 22 (fishing the Extravaganza): "make cast marker pop out and transparent?". A small
-- see-through window like the goals list: the marker line and its four controls. Drag to move; x puts
-- it back. Saved per account.
local cp
function ns.CastPopOn() return S().castPop and S().castPop.on and true or false end
local function PopSet(on)
  S().castPop = S().castPop or {}
  S().castPop.on = on or nil
  if ns.RefreshCastPop then ns.RefreshCastPop() end
  if pages and pages.derby and pages.derby.pop then pages.derby.pop:SetText(on and "Pop in" or "Pop out") end
end
ns.CastPopSet = PopSet
local CP_W = 300
local function BuildCastPop()
  cp = CreateFrame("Frame", "ForeverArtisanCastMarkerFrame", UIParent)
  cp:SetSize(CP_W, 100); cp:SetFrameStrata("LOW"); cp:SetClampedToScreen(true)
  cp:SetMovable(true); cp:EnableMouse(true); cp:RegisterForDrag("LeftButton")
  cp:SetScript("OnDragStart", function(self) self:StartMoving() end)
  cp:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, rel, x, y = self:GetPoint()
    S().castPop = S().castPop or {}
    S().castPop.pos = { point, rel, x, y }
  end)
  cp.bg = cp:CreateTexture(nil, "BACKGROUND"); cp.bg:SetAllPoints(); cp.bg:SetColorTexture(0, 0, 0, 0.35)
  cp.title = Text(cp, "GameFontNormal", "TOPLEFT", 6, -4); cp.title:SetText(GOLD .. "Cast marker|r")
  if FA.UI.Badge then FA.UI.Badge(cp, cp.title) end
  cp.close = CreateFrame("Button", nil, cp); cp.close:SetSize(16, 16); cp.close:SetPoint("TOPRIGHT", -4, -2)
  cp.close.t = Text(cp.close, "GameFontHighlight", "CENTER", 0, 0); cp.close.t:SetText("x")
  cp.close:SetScript("OnClick", function() PopSet(false) end)
  Tip(cp.close, function() GameTooltip:AddLine("Put it back on the Cast marker tab") end)
  cp.stat = Text(cp, "GameFontHighlightSmall", "TOPLEFT", 8, -22); cp.stat:SetWidth(CP_W - 16); cp.stat:SetText("")
  local set = Button(cp, "Set", 54, function() ns.CalibrateMarker(false) end)
  set:SetHeight(20); set:SetPoint("TOPLEFT", 6, -52)
  Tip(set, function()
    GameTooltip:AddLine("Set marker (start over)")
    GameTooltip:AddLine("Cast first, then click this and click on your bobber. Also saves your camera view.", 1, 1, 1, true)
  end)
  local add = Button(cp, "Add cast", 74, function() ns.CalibrateMarker(true) end)
  add:SetHeight(20); add:SetPoint("LEFT", set, "RIGHT", 4, 0)
  Tip(add, function()
    GameTooltip:AddLine("Add cast")
    GameTooltip:AddLine("Cast again without turning, then click this and click the new bobber. 4-5 casts gives a reliable average and scatter ring.", 1, 1, 1, true)
  end)
  local snap = Button(cp, "Snap camera", 92, function() ns.SnapCamera() end)
  snap:SetHeight(20); snap:SetPoint("LEFT", add, "RIGHT", 4, 0)
  Tip(snap, function()
    GameTooltip:AddLine("Snap camera")
    GameTooltip:AddLine("Puts the camera back where it was when you set the marker. Also bindable: Key Bindings > AddOns > Snap to fishing camera.", 1, 1, 1, true)
  end)
  cp.show = CreateFrame("CheckButton", nil, cp, "UICheckButtonTemplate")
  cp.show:SetSize(22, 22); cp.show:SetPoint("LEFT", snap, "RIGHT", 4, 0)
  local sl = Text(cp.show, "GameFontHighlightSmall", "LEFT", 22, 0, cp.show, "LEFT"); sl:SetText("Show")
  cp.show:SetScript("OnClick", function(self) S().showMarker = self:GetChecked() and true or false; ns.UpdateMarker() end)
  local acc = 0
  cp:SetScript("OnUpdate", function(_, el)
    acc = acc + (el or 0)
    if acc >= 2 then acc = 0; ns.RefreshCastPop() end -- the zoom warning and derby clock
  end)
  local pos = S().castPop and S().castPop.pos
  if pos then cp:SetPoint(pos[1], UIParent, pos[2] or pos[1], pos[3] or 0, pos[4] or 0)
  else cp:SetPoint("CENTER", UIParent, "CENTER", 0, 180) end
end
function ns.RefreshCastPop()
  if not ns.CastPopOn() then if cp then cp:Hide() end return end
  if not cp then BuildCastPop() end
  cp:Show()
  cp.stat:SetText(ns.MarkerLine())
  cp.show:SetChecked(S().showMarker and true or false)
  -- (0.9.52: no derby clock here; the game announces the derby itself, Kerry, Nov 22)
  cp:SetHeight(80)
end

---------- the skill bar, popped out (0.9.52)
-- Kerry, Nov 22: "Also pop out the progress bar in a similar fashion". Fishing skill, the bar and the
-- three pace lines from the Progress tab, in a see-through window like the cast marker's.
local sp
function ns.SkillPopOn() return S().skillPop and S().skillPop.on and true or false end
function ns.SkillPopSet(on)
  S().skillPop = S().skillPop or {}
  S().skillPop.on = on or nil
  ns.RefreshSkillPop()
  if pages and pages.progress and pages.progress.pop then pages.progress.pop:SetText(on and "Pop in" or "Pop out") end
end
local SP_W = 320 -- (0.9.61: 300 cut off "256 / 300 + 113 buffs = 369" next to reset)
local function BuildSkillPop()
  sp = CreateFrame("Frame", "ForeverArtisanFishingSkillFrame", UIParent)
  sp:SetSize(SP_W, 96); sp:SetFrameStrata("LOW"); sp:SetClampedToScreen(true)
  sp:SetMovable(true); sp:EnableMouse(true); sp:RegisterForDrag("LeftButton")
  sp:SetScript("OnDragStart", function(self) self:StartMoving() end)
  sp:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, rel, x, y = self:GetPoint()
    S().skillPop = S().skillPop or {}
    S().skillPop.pos = { point, rel, x, y }
  end)
  sp.bg = sp:CreateTexture(nil, "BACKGROUND"); sp.bg:SetAllPoints(); sp.bg:SetColorTexture(0, 0, 0, 0.35)
  sp.title = Text(sp, "GameFontNormal", "TOPLEFT", 6, -4); sp.title:SetText("")
  if FA.UI.Badge then FA.UI.Badge(sp, sp.title) end
  sp.close = CreateFrame("Button", nil, sp); sp.close:SetSize(16, 16); sp.close:SetPoint("TOPRIGHT", -4, -2)
  sp.close.t = Text(sp.close, "GameFontHighlight", "CENTER", 0, 0); sp.close.t:SetText("x")
  sp.close:SetScript("OnClick", function() ns.SkillPopSet(false) end)
  -- start the session over, from the pop-out too (0.9.61)
  sp.reset = CreateFrame("Button", nil, sp); sp.reset:SetSize(40, 16); sp.reset:SetPoint("RIGHT", sp.close, "LEFT", -6, 0)
  sp.reset.t = Text(sp.reset, "GameFontHighlightSmall", "CENTER", 0, 0); sp.reset.t:SetText(GRAY .. "reset|r")
  sp.reset:SetScript("OnClick", function() ns.ResetSession() end)
  -- a long title ("234 / 300 + 38 buffs = 272") stops short of the buttons
  sp.title:SetPoint("RIGHT", sp.reset, "LEFT", -4, 0); sp.title:SetJustifyH("LEFT"); sp.title:SetWordWrap(false)
  Tip(sp.reset, function()
    GameTooltip:AddLine("Start the session over")
    GameTooltip:AddLine("Skill-ups, catches, worth, trunks and pace count from now. Your catch log is kept.", 1, 1, 1, true)
  end)
  Tip(sp.close, function() GameTooltip:AddLine("Put it back on the Progress tab") end)
  local bar = CreateFrame("Frame", nil, sp)
  bar:SetSize(SP_W - 16, 8); bar:SetPoint("TOPLEFT", 8, -24)
  local bg = bar:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(1, 1, 1, 0.1)
  sp.fill = bar:CreateTexture(nil, "ARTWORK"); sp.fill:SetPoint("TOPLEFT"); sp.fill:SetPoint("BOTTOMLEFT")
  sp.lines = {}
  for k = 1, 4 do
    sp.lines[k] = Text(sp, "GameFontHighlightSmall", "TOPLEFT", 8, -24 - k * 14); sp.lines[k]:SetWidth(SP_W - 16)
    sp.lines[k]:SetWordWrap(true); sp.lines[k]:SetText("")
  end
  local acc = 0
  sp:SetScript("OnUpdate", function(_, el)
    acc = acc + (el or 0)
    if acc >= 5 then acc = 0; ns.RefreshSkillPop() end -- catches redraw it too (Progress refresh)
  end)
  local pos = S().skillPop and S().skillPop.pos
  if pos then sp:SetPoint(pos[1], UIParent, pos[2] or pos[1], pos[3] or 0, pos[4] or 0)
  else sp:SetPoint("CENTER", UIParent, "CENTER", 0, 300) end
end
function ns.RefreshSkillPop()
  if not ns.SkillPopOn() then
    if sp then sp:Hide() end
    if ns.DockHUD then ns.DockHUD(nil) end
    return
  end
  if not sp then BuildSkillPop() end
  sp:Show()
  local sb = ns.SkillBlock()
  -- the short form fits beside reset and x: "256 / 300 +113 = 369" (Kerry's screenshot, 0.9.61)
  local i = sb.info
  local short = (i and i.rank and i.mod and i.mod > 0)
    and (("%d%s +%d = %d"):format(i.rank, i.max and (" / " .. i.max) or "", i.mod, i.rank + i.mod)) or sb.big
  sp.title:SetText(GOLD .. "Fishing|r  " .. short)
  sp.fill:SetWidth(math.max(1, (SP_W - 16) * sb.pct))
  sp.fill:SetColorTexture(sb.capped and 1 or 0.83, sb.capped and 0.25 or 0.66, sb.capped and 0.25 or 0.31, 0.85)
  -- short forms of the tab's lines, so nothing is cut off; the per-hour pace on a line of its own
  local lines = { sb.s1, sb.s2, sb.s3 }
  if sb.perHour then lines[#lines + 1] = sb.perHour end
  -- a line too long for the window wraps instead of being cut off
  local y = -38
  for k, fs in ipairs(sp.lines) do
    fs:SetText(lines[k] or "")
    fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", 8, y)
    if lines[k] and lines[k] ~= "" then
      local h = tonumber(fs.GetStringHeight and fs:GetStringHeight()) or 0
      y = y - math.max(14, h + 2)
    end
  end
  -- the lure bar (lure timer and pole swap) sits inside it while both show (Kerry, Nov 22: "Include the
  -- lure information on the popup")
  local extra = ns.DockHUD and ns.DockHUD(sp, y - 2, SP_W - 8) or 0
  sp:SetHeight(-y + 6 + extra)
end

---------- frame
local function Build()
  local order = { { "fish", "Fishing" }, { "progress", "Progress" }, { "log", "Catch log" }, { "derby", "Cast marker" } }
  f = K.Window({ name = "ForeverArtisanFishingFrame", title = "Fishing", tabs = order, pages = pages, tabButtons = tabs,
    onTab = ShowTab, defaultPos = { "CENTER", 0, 40 } })
  BuildFishingPage(pages.fish)
  BuildProgressPage(pages.progress)
  BuildLogPage(pages.log)
  BuildDerbyPage(pages.derby)
  -- drag the corner to make the window taller: the catch log shows more rows (0.9.49)
  K.Tall(f, "height", 900, function(extra)
    local lp = pages.log
    local n = math.min(LOG_MAX, LOG_ROWS + math.floor(math.max(0, extra or 0) / ROW_H))
    if #lp.rows == n then return end
    lp.rows = {}
    for i, r in ipairs(lp.all) do if i <= n then lp.rows[i] = r else r:Hide() end end
    if view.tab == "log" then ns.OnChange() end
  end, "pos")

  f:SetScript("OnUpdate", function(self, el)
    self.t = (self.t or 0) + el
    -- clocks tick once a second; the Fishing tab's other lines refresh on change, so redraw it every 2s
    if self.t > 1 then
      self.t = 0; self.n = (self.n or 0) + 1
      if view.tab == "derby" then RefreshDerbyPage(pages.derby)
      elseif view.tab == "fish" and self.n % 2 == 0 then RefreshFishingPage(pages.fish)
      elseif view.tab == "progress" and self.n % 4 == 0 then RefreshProgressPage(pages.progress) end
    end
  end)
  f:Hide()
  ShowTab("fish")
end

---------------------------------------------------------------- lure bar + swap button
local hud
local lastPoleAt = -1000
local HUD_LINGER = 300

local function AttachSwap()
  local sw = ns.swapButton
  if not hud or not sw or sw.attached or InCombatLockdown() then return end
  sw:SetParent(hud)
  sw:ClearAllPoints()
  sw:SetSize(26, 26)
  sw:SetPoint("RIGHT", -3, 0)
  sw.icon = sw:CreateTexture(nil, "ARTWORK"); sw.icon:SetAllPoints()
  local hl = sw:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.2)
  sw:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(ns.PoleEquipped() and "Equip weapons" or "Equip fishing pole")
    GameTooltip:AddLine("Works in combat.", 1, 1, 1)
    GameTooltip:Show()
  end)
  sw:HookScript("OnLeave", function() GameTooltip:Hide() end)
  sw:Show()
  sw.attached = true
end

-- the lure bar inside the popped-out skill window (0.9.52): put it there while both show, give it back
-- its own spot when the window closes. Out of combat only (it holds the secure pole-swap button).
-- Returns the height it takes in the window.
function ns.DockHUD(win, y, w)
  if not hud or (InCombatLockdown and InCombatLockdown()) then return hud and hud.docked and 34 or 0 end
  local want = win and win:IsShown() and hud:IsShown()
  if want then
    hud:ClearAllPoints(); hud:SetPoint("TOPLEFT", win, "TOPLEFT", 4, y)
    hud:SetWidth(w or 292)
    if hud.bg then hud.bg:SetColorTexture(0, 0, 0, 0) end
    hud.cap:Hide()
    hud.docked = true
    return 34
  elseif hud.docked then
    hud.docked = nil
    hud:ClearAllPoints(); hud:SetWidth(180)
    LoadPos(hud, "hudPos", "CENTER", 0, -180)
    if hud.bg then hud.bg:SetColorTexture(0, 0, 0, 0.55) end
    hud.cap:Show()
  end
  return 0
end

local function BuildHUD()
  hud = CreateFrame("Button", "ForeverArtisanFishingHUD", UIParent)
  hud:SetSize(180, 30)
  Draggable(hud, "hudPos")
  LoadPos(hud, "hudPos", "CENTER", 0, -180)
  -- docked in the skill window: it moves with the window, not on its own
  local ds, de = hud:GetScript("OnDragStart"), hud:GetScript("OnDragStop")
  hud:SetScript("OnDragStart", function(self, ...) if self.docked then return end if ds then ds(self, ...) end end)
  hud:SetScript("OnDragStop", function(self, ...) if self.docked then return end if de then de(self, ...) end end)
  local bg = hud:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0, 0, 0, 0.55)
  hud.bg = bg
  hud.icon = hud:CreateTexture(nil, "ARTWORK"); hud.icon:SetSize(24, 24); hud.icon:SetPoint("LEFT", 3, 0)
  hud.text = Text(hud, "GameFontHighlight", "LEFT", 32, 0, hud, "LEFT")
  hud.cap = Text(hud, "GameFontNormalSmall", "BOTTOMLEFT", 0, 2, hud, "TOPLEFT")
  hud:RegisterForClicks("LeftButtonUp")
  hud:SetScript("OnClick", function() ns.ToggleUI() end)
  Tip(hud, function()
    GameTooltip:AddLine("ForeverArtisan: Fishing")
    GameTooltip:AddLine("Click to open, drag to move. Right icon swaps pole/weapons.", 1, 1, 1)
    if ns.SessionLine then GameTooltip:AddLine(ns.SessionLine(), 1, 1, 1, true) end
  end)
  hud:SetScript("OnUpdate", function(self, el)
    self.t = (self.t or 0) + el
    if self.t < 0.5 then return end
    self.t = 0
    local pole = ns.PoleEquipped()
    if pole then lastPoleAt = GetTime() end
    local left = ns.LureLeft()
    local id = ns.PickLure()
    if not pole then
      self.text:SetText(GRAY .. "Weapons on|r")
      self.icon:SetDesaturated(true)
    elseif left > 0 then
      self.text:SetText((left > 60 and GREEN or YELLOW) .. "Lure " .. Clock(left) .. "|r")
      self.icon:SetDesaturated(false)
    else
      self.text:SetText(id and (YELLOW .. "Lure ready|r") or (RED .. "No lures|r"))
      self.icon:SetDesaturated(true)
    end
    self.icon:SetTexture(id and Icon(id) or 134400)
    -- skill and derby lines change slowly: every 5 seconds (the derby clock counts in minutes)
    self.n = (self.n or 0) + 1
    if self.n % 10 == 1 then
      local i = ns.SkillInfo()
      if i.capped then self.cap:SetText(RED .. "Fishing capped at " .. i.max .. ": train|r")
      elseif i.rank and i.max then self.cap:SetText(GRAY .. "Fishing " .. ns.SkillTotalText(i) .. "|r")
      else self.cap:SetText("") end
    end
    local sw = ns.swapButton
    if sw and sw.icon then
      local mh, _, poleId = ns.GearSet()
      local nextId = pole and mh or poleId
      sw.icon:SetTexture(nextId and Icon(nextId) or 134400)
      sw.icon:SetDesaturated(not nextId)
    end
    if not InCombatLockdown() and not pole and GetTime() - lastPoleAt > HUD_LINGER then ns.OnChange() end
  end)
  AttachSwap()
end

local function UpdateHUD()
  if not hud or InCombatLockdown() then return end
  AttachSwap()
  local pole = ns.PoleEquipped()
  if pole then lastPoleAt = GetTime() end
  if S().hud and (pole or GetTime() - lastPoleAt < HUD_LINGER) then hud:Show() else hud:Hide() end
end

---------------------------------------------------------------- minimap button
-- The minimap button now belongs to ForeverArtisan Core (one button for every module).
function ns.MinimapCommand(arg)
  if ForeverArtisan and ForeverArtisan.minimap then ForeverArtisan.minimap(arg) end
end
ns.ToggleMinimapButton = function() ns.MinimapCommand("") end

---------------------------------------------------------------- hooks
function ns.OnChange()
  UpdateHUD()
  -- popped-out windows follow a catch right away
  if ns.RefreshSkillPop then pcall(ns.RefreshSkillPop) end
  if ns.RefreshCastPop then pcall(ns.RefreshCastPop) end
  if not (f and f:IsShown()) then return end
  if view.tab == "fish" then RefreshFishingPage(pages.fish)
  elseif view.tab == "progress" then RefreshProgressPage(pages.progress)
  elseif view.tab == "derby" then RefreshDerbyPage(pages.derby)
  else RefreshLogPage(pages.log) end
end
ns.RefreshStatus = function() if f and f:IsShown() and view.tab == "fish" then RefreshFishingPage(pages.fish) end end

function ns.ToggleUI()
  if not f then Build() end
  if f:IsShown() then f:Hide() else f:Show(); ns.OnChange() end
end
function ForeverArtisanFishingToggle() ns.ToggleUI() end   -- for the key binding

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "ZONE_CHANGED",
  "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "PLAYER_REGEN_ENABLED", "CHAT_MSG_SKILL", "LOOT_CLOSED" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, e)
  if e == "PLAYER_LOGIN" then BuildHUD(); if ns.RefreshCastPop then pcall(ns.RefreshCastPop) end; if ns.RefreshSkillPop then pcall(ns.RefreshSkillPop) end end
  if e == "BAG_UPDATE_DELAYED" and ns.InvalidateLure then ns.InvalidateLure() end
  if e == "ZONE_CHANGED" or e == "ZONE_CHANGED_INDOORS" or e == "ZONE_CHANGED_NEW_AREA" then
    if view.mode == "spot" then view.key = nil end
  end
  ns.OnChange()
end)

-- hidden values: skip events that carry them, and drop their errors quietly (Core UI.lua)
ForeverArtisan.GuardEvents(ev)
