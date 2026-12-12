-- Copyright (c) 2026 ForeverArtisan. All rights reserved.
-- ForeverArtisan: Enchanting: window (/fa ench) with Enchanting / Progress / Craft log / Recipe book tabs
-- Same window as First Aid; tools/build_crafts.py writes this file from a template.
local _, ns = ...
if not ns or not ns.DB then return end

local ROW_H, W, H = 24, 470, 578
local FA = ForeverArtisan
local GOLD, GRAY, GREEN, YELLOW, RED = FA.GOLD, FA.GRAY, FA.GREEN, FA.YELLOW, FA.RED


local f
local pages, tabs = {}, {}
local view = { tab = "main", logOff = 0, guideOff = 0, bookShow = "all" }

---------------------------------------------------------------- shared style kit (ForeverArtisan Core)
local K = FA.UI.Kit(ns, view)
local Text, Button, Check, Icon, Header = K.Text, K.Button, K.Check, K.Icon, K.Header
-- a recipe's icon: the item it makes, or for an enchant (no item) the recipe's own icon or its spell's
local function RIcon(r)
  if not r then return Icon(nil) end
  if r.itemId then return Icon(r.itemId) end
  if r.icon then return r.icon end
  local tex = r.id and ((C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(r.id)) or (GetSpellTexture and GetSpellTexture(r.id)))
  return tex or Icon(nil)
end
local MakeRows, Fill, Wheel = K.MakeRows, K.Fill, K.Wheel
local function S() return ns.DB().settings end

local function ReagentTip(r, m)
  local lines = {}
  -- where it turns yellow, green and gray (the game's numbers), and where you are on it
  local band = FA.BandLine and FA.BandLine(r)
  if band then
    lines[#lines + 1] = band
    local st = FA.BandStatus(r, ns.Skill and ns.Skill())
    if st then lines[#lines + 1] = st end
    lines[#lines + 1] = " "
  end
  for _, t in ipairs(r.tools or {}) do
    if t.station then
      lines[#lines + 1] = GRAY .. "Made at: |r" .. t.name
    else
      local have = ns.Count(t.name) > 0
      lines[#lines + 1] = (have and GREEN or RED) .. "Tool: " .. t.name .. (have and "" or " (not in your bags)") .. "|r"
    end
  end
  for _, g in ipairs(r.reagents or {}) do
    local have = ns.Count(g.id)
    local col = have >= (g.n or 1) and GREEN or RED
    lines[#lines + 1] = ("%s%d/%d|r %s"):format(col, math.min(have, g.n or 1), g.n or 1, ns.ItemName(g.id, g.name))
      .. ((FA.BankCount and have < (g.n or 1) and FA.BankCount(g.id) > 0) and (GRAY .. "  (" .. FA.BankCount(g.id) .. " in your bank)|r") or "")
  end
  -- what one craft costs and what it sells for (Auction House or vendor)
  local more = (m and FA.MakeTipLines) and FA.MakeTipLines(r, m) or {}
  if #more > 0 then
    lines[#lines + 1] = " "
    for _, l in ipairs(more) do lines[#lines + 1] = l end
  end
  local value = FA.CraftValueLines and FA.CraftValueLines(r) or {}
  if #value > 0 then
    lines[#lines + 1] = " "
    for _, l in ipairs(value) do lines[#lines + 1] = l end
  end
  return table.concat(lines, "\n")
end

---------------------------------------------------------------- page 1: Enchanting
local NOW_ROWS, NOW_MAX = 9, 22   -- at the normal window height / when it's dragged taller
-- A taller window shows more Make now rows; the tooltip checkbox moves down under them.
-- True when the row count changed.
local function LayoutMain(p, extra)
  local n = math.min(NOW_MAX, NOW_ROWS + math.floor(math.max(0, extra or 0) / ROW_H))
  if p.rows and #p.rows == n then return false end
  p.rows = K.Visible(p.nowAll, n, p.rows)
  local c = p.checks and p.checks[1]
  if c then c:ClearAllPoints(); c:SetPoint("TOPLEFT", 16, -412 - (n - NOW_ROWS) * ROW_H) end
  return true
end
-- Click a recipe you know: open the game's Enchanting window on it (the window itself opens from a
-- secure button, "Open window", top right; this only works once the window is open or the client allows it).
local function OpenOnRecipe(r)
  if not (r and r.learned) or (InCombatLockdown and InCombatLockdown()) then return end
  local T = C_TradeSkillUI
  local function shown()
    for _, name in ipairs({ "ProfessionsFrame", "TradeSkillFrame", "CraftFrame" }) do
      if _G[name] and _G[name]:IsShown() then return true end
    end
  end
  if T and T.OpenRecipe and r.id then pcall(T.OpenRecipe, r.id) end
  -- if the client didn't open it for us, say how
  if C_Timer then C_Timer.After(0.3, function() if not shown() then print(FA.Prefix("Enchanting") .. "use Open window on the first tab, then pick " .. r.name .. ".") end end) end
end

local function BuildMainPage(p)
  p.skill = Text(p, "GameFontNormalLarge", "TOPLEFT", 18, -6)
  p.color = Text(p, "GameFontHighlightSmall", "TOPLEFT", 18, -28); p.color:SetWidth(430); p.color:SetWordWrap(true)
  p.find = Text(p, "GameFontHighlight", "TOPLEFT", 18, -60); p.find:SetWidth(330)
  p.learnBtn = FA.UI.Button(p, "Waypoint", 90, function()
    local V = ForeverArtisan.Vendors
    if p.learnFrom and V and V.waypoint then V.waypoint(p.learnFrom) end
  end)
  p.learnBtn:SetPoint("TOPRIGHT", -20, -56); p.learnBtn:Hide()
  FA.UI.Tip(p.learnBtn, function()
    local n = p.learnFrom
    GameTooltip:AddLine("Waypoint")
    if n then GameTooltip:AddLine(n.n .. ", " .. (n.s or n.z or "?"), 1, 1, 1) end
  end)

  Header(p, -88, "This session")
  p.sess = Text(p, "GameFontHighlight", "TOPLEFT", 18, -108); p.sess:SetWidth(430)
  p.last = Text(p, "GameFontHighlightSmall", "TOPLEFT", 18, -128); p.last:SetWidth(430)

  p.nowHead = Header(p, -158, "Make now")
  p.nowSub = Text(p, "GameFontDisableSmall", "TOPLEFT", 90, -160); p.nowSub:SetText("recipes that still give skill-ups")
  p.nowAll = MakeRows(p, NOW_MAX, -178, false)
  p.empty = Text(p, "GameFontDisable", "TOPLEFT", 20, -182); p.empty:SetWidth(420)
  p.open = FA.UI.ProfessionButton(p, "Enchanting", 240); p.open:SetPoint("TOPLEFT", 20, -208)
  -- not learned: plan ahead (the Progress tab plans from skill 1 and lists what to save)
  p.planBtn = FA.UI.Button(p, "Start planning", 120, function() if ns.ShowTab then ns.ShowTab("progress") end end)
  p.planBtn:SetPoint("TOPLEFT", 20, -180); p.planBtn:Hide()
  p.planTxt = Text(p, "GameFontDisableSmall", "LEFT", 10, 0, p.planBtn, "RIGHT"); p.planTxt:Hide()
  p.planTxt:SetText("see what to save before you learn Enchanting")
  -- always there once you know the profession: opens the game's own window
  p.openTop = FA.UI.ProfessionButton(p, "Enchanting", 110, "Open window", 22); p.openTop:SetPoint("TOPRIGHT", -16, -4)
  FA.UI.Tip(p.openTop, function()
    GameTooltip:AddLine("Open your Enchanting window")
    GameTooltip:AddLine("Opening it also refreshes your recipes here.", 1, 1, 1, true)
  end)
  for _, row in ipairs(p.nowAll) do
    row:SetScript("OnClick", function(self) if self.data and self.data.recipe then OpenOnRecipe(self.data.recipe) end end)
  end

  p.checks = {
    Check(p, "Show Enchanting info on material tooltips", 16, -412,
      function() return S().tooltips and ForeverArtisan.TipOn("prof") end,
      function(v) S().tooltips = v; if v then ForeverArtisan.SetTip("prof", true, true) end end),
  }
  -- mouse wheel over the list scrolls it
  K.ScrollRows(p.nowAll, "nowOff", function() return (p.nowCount or 0) - #p.rows end)
  LayoutMain(p, 0)
  local help = Text(p, "GameFontDisableSmall", "BOTTOMLEFT", 20, 18, p, "BOTTOMLEFT"); help:SetWidth(430)
  help:SetText("/fa ench next  ·  /fa ench plan 225  ·  open your Enchanting window to refresh recipes")
end

-- the only part of the first tab that changes with time (skill-ups/hour); the rest refreshes on change
function ns.RefreshSession(p)
  local s = ns.SessionInfo()
  if s.crafts > 0 then
    p.sess:SetText(("%d made  ·  %d skill-up%s%s"):format(s.crafts, s.ups, s.ups == 1 and "" or "s",
      s.upsPerHour and ("  ·  " .. GOLD .. s.upsPerHour .. " skill-ups/hour|r") or ""))
    p.last:SetText(s.last and (GRAY .. "Last craft: |r" .. s.last) or "")
  else
    p.sess:SetText(GRAY .. "Nothing made yet this session.|r"); p.last:SetText("")
  end
end

local function RefreshMainPage(p)
  local i = ns.SkillInfo()
  local knows = ns.Knows()
  if i.rank then
    p.skill:SetText(("Enchanting %d%s%s"):format(i.rank, i.max and (" / " .. i.max) or "",
      (i.mod and i.mod > 0) and (GREEN .. "  (+" .. i.mod .. ")|r") or ""))
    if i.capped then
      p.color:SetText(RED .. ("Capped at %d.|r "):format(i.max) .. (i.advice or "Train the next rank to keep gaining skill."))
    else
      p.color:SetText(i.advice and (GRAY .. "Next rank: " .. i.advice .. "|r") or "")
    end
  else
    p.skill:SetText("Enchanting")
    p.color:SetText(GRAY .. "You haven't learned Enchanting on this character.|r")
  end

  local list = {}
  if knows and ns.HasRecipes() then
    local c = ns.CharRec()
    local n, learned = 0, 0
    for _, r in pairs(c.recipes) do n = n + 1; if r.learned then learned = learned + 1 end end
    p.find:SetText(GREEN .. ("%d recipes read, %d learned|r"):format(n, learned))
    for _, e in ipairs((ns.MakeNow())) do
      list[#list + 1] = { id = e.r.itemId, icon = RIcon(e.r), recipe = e.r,
        left = ns.COLOR_CODE[e.color] .. e.r.name .. "|r",
        right = (#e.missing > 0 and (RED .. "needs " .. table.concat(e.missing, ", ") .. "|r"))
          or (e.make > 0 and (GREEN .. "can make " .. e.make .. "|r"
            .. (#e.stations > 0 and (GRAY .. "  ·  at " .. e.stations[1]:lower() .. "|r") or "")))
          or ((e.m and FA.MakeText and FA.MakeText(e.m)) or (GRAY .. "missing materials|r")),
        tip = ReagentTip(e.r, e.m) }
    end
    p.empty:SetText(#list == 0 and "None of your recipes give skill-ups right now. Learn new ones or train." or "")
  elseif knows then
    p.find:SetText(YELLOW .. "Your recipes haven't been read yet.|r")
    p.empty:SetText(YELLOW .. "Open the Enchanting window once and every recipe is read. Click here:|r")
  else
    p.find:SetText(""); p.empty:SetText("")
  end
  p.nowCount = #list
  view.nowOff = math.max(0, math.min(view.nowOff or 0, #list - #p.rows))
  Fill(p.rows, list, view.nowOff)

  ns.RefreshSession(p)
  p.open:ShowIf(knows and not ns.HasRecipes())
  p.openTop:ShowIf(knows and ns.HasRecipes())
  p.planBtn:SetShown(not knows); p.planTxt:SetShown(not knows)
  -- without the profession the heading is about planning ahead, not what you can make
  p.nowHead:SetText(FA.GOLD .. (knows and "Make now" or "Plan ahead") .. "|r")
  p.nowSub:SetText(knows and "recipes that still give skill-ups" or "")
  -- not learned: say where to learn it
  p.learnFrom = nil
  if not i.rank then
    local npc = ns.LearnFrom and ns.LearnFrom()
    p.learnFrom = npc
    if npc then
      p.find:SetText(GOLD .. "Learn from: " .. npc.n .. ", " .. (npc.s or npc.z or "?") .. "|r"
        .. (npc.seenOnly and (GRAY .. "  (seen, talk to them)|r") or "")
        .. (npc.seed and (GRAY .. "  (built-in trainer list)|r") or ""))
    else
      p.find:SetText(GRAY .. "Ask a city guard for " .. (("Enchanting"):find("^[AEIOU]") and "an" or "a") .. " Enchanting trainer.|r")
    end
  end
  -- capped: the Waypoint button goes to the nearest trainer for the next rank (0.9.50)
  if i.rank and i.capped and i.trainer then p.learnFrom = i.trainer end
  p.find:SetWidth(p.learnFrom and 330 or 430)
  p.learnBtn:SetShown(p.learnFrom ~= nil)
  for _, c in ipairs(p.checks) do c:Sync() end
end

---------------------------------------------------------------- page 2: Progress (plan + shopping list)
local PLAN_ROWS, SHOP_ROWS = 5, 8     -- at the normal window height
local PLAN_MAX, SHOP_MAX = 12, 20     -- when the window is dragged taller
-- A taller window shows more of both lists: a third of the extra rows go to the plan, the rest
-- to the shopping list (which moves down). True when the row counts changed.
local function LayoutProgress(p, extra)
  p.extra = extra or 0
  -- a note taller than two lines pushes the plan and the shopping list down, and the list gives up
  -- rows for it when the window has no height to spare (0.9.61; Kerry, Dec 11, capped at 75 with the
  -- trainer-list note under it: four lines of note ran over the first plan row, "text overwriting again")
  local shift = p.noteShift or 0
  local room = p.extra - shift
  local more = math.floor(math.max(0, room) / ROW_H)
  local addPlan = math.min(PLAN_MAX - PLAN_ROWS, math.ceil(more / 3))
  local addShop = math.min(SHOP_MAX - SHOP_ROWS, more - addPlan)
  if room < 0 then addShop = -math.min(SHOP_ROWS - 2, math.ceil(-room / ROW_H)) end
  if p.planRows and #p.planRows == PLAN_ROWS + addPlan and #p.shopRows == SHOP_ROWS + addShop and p.laidShift == shift then return false end
  p.laidShift = shift
  p.planRows = K.Visible(p.planAll, PLAN_ROWS + addPlan, p.planRows)
  p.shopRows = K.Visible(p.shopAll, SHOP_ROWS + addShop, p.shopRows)
  if p.planBox then p.planBox:ClearAllPoints(); p.planBox:SetPoint("TOPLEFT", 0, -100 - shift) end
  p.shopBox:ClearAllPoints(); p.shopBox:SetPoint("TOPLEFT", 0, -238 - addPlan * ROW_H - shift)
  return true
end
local function BuildProgressPage(p)
  p.skillBar = K.SkillBar(p, -2, "Enchanting")
  p.rate = Text(p, "GameFontHighlightSmall", "TOPLEFT", 18, -36); p.rate:SetWidth(430)

  Header(p, -54, "Plan to skill")
  -- pop the plan out into a see-through window on screen, like the goals list (Core PlanWindow.lua)
  -- one button for the plan and the shopping list (0.9.55)
  if FA.PlanPop then p.pop = FA.PlanPop.Button(p, "Enchanting", function() return view.shopping end) end
  p.target = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
  p.target:SetSize(46, 20); p.target:SetPoint("TOPLEFT", 120, -50)
  p.target:SetAutoFocus(false); p.target:SetNumeric(true); p.target:SetMaxLetters(3)
  p.target:SetScript("OnEnterPressed", function(self) self:ClearFocus(); local n = tonumber(self:GetText()); local again = n ~= nil and n == view.shown; view.target = n; if ns.SetPlanTarget then ns.SetPlanTarget(n) end; view.planOff, view.shopOff = 0, 0; if again and ns.FreshPlan then ns.FreshPlan() end; ns.OnChange() end) -- a new number keeps the plan's picks; Enter on the same number starts over (0.9.61)
  p.target:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  Text(p, "GameFontDisableSmall", "TOPLEFT", 176, -56):SetText("Enter on the same number: fresh plan")
  -- cap / stuck notes sit right under the target box so the reason for a short plan is obvious
  p.note = Text(p, "GameFontHighlightSmall", "TOPLEFT", 20, -74); p.note:SetWidth(430); p.note:SetJustifyH("LEFT")
  -- the plan's rows sit in a box of their own, so a tall note can push them down
  p.planBox = CreateFrame("Frame", nil, p); p.planBox:SetSize(W, 20); p.planBox:SetPoint("TOPLEFT", 0, -100)
  p.planAll = MakeRows(p.planBox, PLAN_MAX, 0, false)

  -- the shopping list moves down when the window is taller and the plan shows more rows
  p.shopBox = CreateFrame("Frame", nil, p); p.shopBox:SetSize(W, 20); p.shopBox:SetPoint("TOPLEFT", 0, -238)
  Header(p.shopBox, 0, "Shopping list")
  Text(p.shopBox, "GameFontDisableSmall", "TOPLEFT", 120, -2):SetText("have / need  ·  right-click: pop out one item")
  p.shopAll = MakeRows(p.shopBox, SHOP_MAX, -20, false)
  -- Pop out: the whole list goes on screen in the goals window (Core Tracker.lua); Pop in takes it off.
  -- Same word as the plan's button (Kerry, Nov 22: "a pop in and popout button for both plan and shopping")
  p.trackAll = Button(p.shopBox, "Pop out", 70, function()
    if not FA.Track then return end
    if FA.Track.AllOn("Enchanting") then FA.Track.UntrackAll("Enchanting")
    else FA.Track.TrackAll("Enchanting", view.shopping); if FA.Track.ShowList then FA.Track.ShowList() end end
    if ns.OnChange then ns.OnChange() end
  end)
  p.trackAll:SetHeight(18); p.trackAll:SetPoint("TOPRIGHT", p.shopBox, "TOPRIGHT", -24, 2); p.trackAll:Hide()
  K.Tip(p.trackAll, function()
    GameTooltip:AddLine("Pop the shopping list out")
    GameTooltip:AddLine("Puts the whole list on screen in the goals window, with have / need counts that move as you buy, loot or bank. Right-click one item to pop out just that one. /fa goals shows or hides the window.", 1, 1, 1, true)
  end)
  -- click a shopping list item at the Auction House: its name goes in the search box (you press Search)
  for _, r in ipairs(p.shopAll) do
    r:SetScript("OnClick", function(self, button)
      local d = self.data
      -- right-click: put it on the on-screen goals list (or take it off)
      if button == "RightButton" then
        if d and d.entry and FA.Track then FA.Track.Toggle("Enchanting", d.entry); if ns.OnChange then ns.OnChange() end end
        return
      end
      -- a Train line: waypoint to the trainer
      if d and d.waypoint and FA.Vendors and FA.Vendors.waypoint then FA.Vendors.waypoint(d.waypoint) return end
      if not (d and d.name) then return end
      -- a tool you make (Runed Silver Rod): say how, not "no vendor sells it" (0.9.60)
      if d.entry and d.entry.make then ns.say(d.name .. ": " .. (d.entry.source or ""):gsub("^Tool: ", "")) return end
      if FA.SearchAH and FA.SearchAH(d.name) then return end
      -- away from the Auction House: a waypoint to the cheapest vendor you've met who sells it
      local npc = FA.VendorNPC and FA.VendorNPC(d.id, d.name)
      if npc and FA.Vendors and FA.Vendors.waypoint then FA.Vendors.waypoint(npc) return end
      ns.say(("No vendor you've met sells %s. At the Auction House, click it here to search for it."):format(d.name))
    end)
  end
  -- mouse wheel over either list scrolls it
  K.ScrollRows(p.planAll, "planOff", function() return (p.planCount or 0) - #p.planRows end)
  K.ScrollRows(p.shopAll, "shopOff", function() return (p.shopCount or 0) - #p.shopRows end)
  LayoutProgress(p, 0)
  p.cost = Text(p, "GameFontHighlightSmall", "BOTTOMLEFT", 20, 36, p, "BOTTOMLEFT"); p.cost:SetWidth(430); p.cost:SetJustifyH("LEFT")
  p.empty = Text(p, "GameFontDisable", "TOPLEFT", 20, -104); p.empty:SetWidth(420)
  p.open = FA.UI.ProfessionButton(p, "Enchanting", 240); p.open:SetPoint("TOPLEFT", 20, -128)
  local help = Text(p, "GameFontDisableSmall", "BOTTOMLEFT", 20, 18, p, "BOTTOMLEFT"); help:SetWidth(430)
  help:SetText("Orange always skills up. Yellow and green counts are estimates (\"about\").")
end

local function RefreshProgressPage(p)
  local i = ns.SkillInfo()
  if i.rank then
    p.skillBar:Set(i.rank, i.max, i.capped)
    p.rate:SetText(i.cpp and ("About %.1f crafts per point lately"):format(i.cpp) or (GRAY .. "Make a few things and your pace shows here.|r"))
  else
    p.skillBar:Set(nil); p.rate:SetText(GRAY .. "You haven't learned Enchanting on this character.|r")
  end
  if i.rank then p.rate:SetText(("%d craft%s since your last skill-up  ·  "):format(i.sinceUp or 0, (i.sinceUp or 0) == 1 and "" or "s") .. (p.rate:GetText() or "")) end
  p.open:ShowIf(ns.Knows() and not ns.HasRecipes())
  -- without the profession, the plan plans ahead (from skill 1, with an alt's or the beta's recipes)
  local ahead = not ns.Knows()
  if ns.Knows() and not ns.HasRecipes() then
    Fill(p.planRows, {}, 0); Fill(p.shopRows, {}, 0); if p.trackAll then p.trackAll:Hide() end; p.note:SetText(""); p.cost:SetText(""); p.target:SetTextColor(1, 1, 1)
    p.empty:SetText(ns.Knows() and "Open your Enchanting window once so I can read your recipes." or "")
    if FA.PlanPop then FA.PlanPop.Set("Enchanting", { empty = p.empty:GetText() }) end
    return
  end
  p.empty:SetText("")
  local default = ahead and 75 or math.min((i.max and i.max > i.rank) and i.max or (i.rank + 25), 300)
  local target = view.target or (ns.PlanTarget and ns.PlanTarget()) or default
  view.shown = target; if not p.target:HasFocus() then p.target:SetText(tostring(target)) end
  local steps, shopping, stuck, _, _, hint, aheadInfo = ns.Plan(target)
  if aheadInfo and aheadInfo.none then
    Fill(p.planRows, {}, 0); Fill(p.shopRows, {}, 0); if p.trackAll then p.trackAll:Hide() end; p.note:SetText(""); p.cost:SetText(""); p.target:SetTextColor(1, 1, 1)
    p.empty:SetText("No Enchanting recipes on file yet. Learn it at a trainer on any character, open the Enchanting window once (you can drop it again), and this tab plans ahead for it.")
    if FA.PlanPop then FA.PlanPop.Set("Enchanting", { empty = p.empty:GetText() }) end
    return
  end
  if aheadInfo then
    p.rate:SetText(GRAY .. "Planning ahead from skill 1 with " .. (aheadInfo.from == "alt" and ("recipes your alt " .. (aheadInfo.who or "?"):match("^[^-]+") .. " has seen")
      or "the built-in recipe list") .. ". The list is what to save.|r")
  end

  local plan = {}
  for _, st in ipairs(steps) do
    local c = ns.ColorFor(st.r, st.from)
    -- materials made along the way (they give skill-ups too): "+ 300 Light Leather"
    local extra, tipExtra = {}, {}
    for sr, n in pairs(st.sub or {}) do
      extra[#extra + 1] = n .. " " .. sr.name
      tipExtra[#tipExtra + 1] = ("Also makes %d %s along the way (counted in the skill range)."):format(n, sr.name)
    end
    table.sort(extra)
    plan[#plan + 1] = { id = st.r.itemId, icon = RIcon(st.r),
      left = ns.COLOR_CODE[c] .. st.r.name .. "|r  " .. GRAY .. (st.est and "about x" or "x") .. st.crafts
        .. (#extra > 0 and ("  + " .. table.concat(extra, ", ")) or "") .. "|r",
      right = GRAY .. ("skill %d-%d"):format(st.from, st.to) .. "|r",
      tip = ReagentTip(st.r) .. (st.est and ("\n" .. GRAY .. "Yellow and green skill-ups are estimates: those crafts can miss.|r") or "") .. (#tipExtra > 0 and ("\n" .. table.concat(tipExtra, "\n")) or "") }
  end
  -- recipes to train on the way: say where and when
  for k, st in ipairs(steps) do
    local row = plan[k]
    if st.train and row then
      row.right = YELLOW .. ("train at %d"):format(st.train.at) .. "|r  " .. (row.right or "")
      row.train = st.train -- the goals window: a click points to this trainer (0.9.55)
      row.tip = YELLOW .. ("Not learned yet: train it at %d%s."):format(st.train.at,
        st.train.who and (" from " .. st.train.who) or "") .. "|r\n" .. (row.tip or "")
    end
  end
  if #plan == 0 and i.rank and target <= i.rank then
    plan[1] = { icon = 134400, left = GREEN .. "You're already there.|r", right = "" }
  end
  p.planCount = #plan
  view.planOff = math.max(0, math.min(view.planOff or 0, #plan - #p.planRows))
  Fill(p.planRows, plan, view.planOff)
  -- explain why the plan is short: capped rank first, then recipes running out
  local notes, unreachable = {}, false
  if i.capped and target > i.max then
    notes[#notes + 1] = RED .. ("Capped at %d. Train the next rank first; the plan past %d won't count until you do.%s|r"):format(i.max, i.max, i.levelNote or "")
    unreachable = true
  end
  if stuck and stuck < target then
    if aheadInfo then
      notes[#notes + 1] = YELLOW .. ("Trainer recipes we know of stop giving skill-ups at %d. Open a higher-rank Enchanting trainer's list (no need to learn it) to plan further.|r"):format(stuck)
    else
      notes[#notes + 1] = YELLOW .. ("Your recipes stop giving skill-ups at %d. Learn new recipes to go further.|r"):format(stuck)
      if hint then notes[#notes + 1] = GRAY .. hint .. "|r" end
    end
    unreachable = true
  end
  -- the plan reaches the target, but only with what you know: whose trainer list would do better (0.9.60)
  if hint and not (stuck and stuck < target) then notes[#notes + 1] = YELLOW .. hint .. "|r" end
  p.note:SetText(table.concat(notes, "\n"))
  -- two lines of note fit above the plan; more moves everything below it down
  do
    local nh = tonumber(p.note.GetStringHeight and p.note:GetStringHeight()) or 0
    local shift = math.max(0, math.ceil(nh) - 24)
    if shift ~= (p.noteShift or 0) then
      p.noteShift = shift
      if LayoutProgress(p, p.extra or 0) then return RefreshProgressPage(p) end
    end
  end
  -- capped: the goals window says where the next rank's trainer is too, first, click for a waypoint
  -- (0.9.61; Kerry, Dec 11: "Not showing location of next trainer")
  local popRows = plan
  if i.capped and i.trainer then
    local t = i.trainer
    popRows = { { icon = 136235, tipTitle = "Train " .. (i.nextRank or "the next rank"),
      left = YELLOW .. "Train " .. (i.nextRank or "next rank") .. ": " .. (t.n or "?") .. "|r",
      right = YELLOW .. (t.s or t.z or "") .. "|r",
      train = { npc = t, at = i.max, who = (t.n or "?") .. " (" .. (t.s or t.z or "?") .. ")" },
      tip = ("Capped at %d. Train %s to keep gaining skill.%s"):format(i.max, i.nextRank or "the next rank", (i.levelNote or "")) } }
    for _, r in ipairs(plan) do popRows[#popRows + 1] = r end
  end
  if FA.PlanPop then FA.PlanPop.Set("Enchanting", { rows = popRows, target = target, rank = i.rank, max = i.max, note = p.note:GetText() }) end
  if unreachable then p.target:SetTextColor(1, .4, .4) else p.target:SetTextColor(1, 1, 1) end

  -- training first: what you can learn now in one line, then the rest by the skill you need
  local shop = FA.TrainShopRows and FA.TrainShopRows(shopping, i.rank or (ahead and 1)) or {}
  -- capped: the trainer for the next rank comes first, click for a waypoint (0.9.50)
  if i.capped and i.trainer then
    local t = i.trainer
    table.insert(shop, 1, { icon = 136235, tipTitle = "Train " .. (i.nextRank or "the next rank"),
      left = YELLOW .. "Train " .. (i.nextRank or "next rank") .. ": " .. t.n .. "|r",
      right = YELLOW .. (t.s or t.z or "") .. "|r", waypoint = t,
      tip = ("Capped at %d. Train %s to keep gaining skill.%s\n|cff80c0ffClick for a waypoint to %s|r"):format(i.max, i.nextRank or "the next rank", (i.levelNote or ""), t.n) })
  end
  for _, e in ipairs(shopping) do
    if not e.train then
    local done = e.have >= e.need
    -- what's in your bags right now; the bank part shows as "· N in bank" (0.9.50: 5 / 5 with all 5 in
    -- the bank read as ready to craft). Green = in your bags, blue = covered once you visit the bank.
    -- AH or make (bolts): what you hold counts the cloth for them too
    local inBags = (e.tool or e.alt or not e.id) and e.have or math.min(e.have, ns.Count(e.id))
    local ready = inBags >= e.need
    local cost = (not done and not e.craft and e.price) and (GRAY .. "  ·  " .. FA.Money(e.price * (e.need - e.have)) .. "|r") or ""
    -- what your other characters hold (Syndicator), when it could save you buying
    local altNote, altTip = "", nil
    if not done and FA.AltShopText then altNote, altTip = FA.AltShopText(e.id, e.need - e.have, e.craft) end
    -- what's in your bank (as of your last visit): shown while your bags alone are short, done or not
    -- (10 / 10 with all 10 in the bank still means a trip to the bank)
    local inBank = (not e.tool and e.id and FA.BankCount and ns.Count(e.id) < e.need) and FA.BankCount(e.id) or 0
    if inBank > 0 then altNote = GREEN .. "  ·  " .. inBank .. " in bank|r" .. altNote end
    local tracked = FA.Track and FA.Track.IsTracked("Enchanting", e.id)
    shop[#shop + 1] = { id = e.id, icon = Icon(e.id), name = e.name, entry = e,
      left = (tracked and "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t " or "") .. (ready and GREEN or "") .. e.name .. (ready and "|r" or "") .. (e.tool and (GRAY .. "  (tool)|r") or ""),
      right = ("%s%d / %d|r"):format(ready and GREEN or (done and "|cff80c0ff") or YELLOW, math.min(inBags, e.need), e.need)
        .. (e.craft and (GOLD .. "  ·  craft " .. e.craft .. "|r") or "")
        .. ((e.alt and not done and FA.AltNote(e.alt, e.need - e.have)) and (GRAY .. "  ·  " .. FA.AltNote(e.alt, e.need - e.have) .. "|r") or "") .. altNote .. cost,
      tip = " \n" .. GOLD .. "Shopping list|r\n" .. e.source .. "\n|cff80c0ff" .. (tracked and "Right-click to stop tracking it on screen" or "Right-click to track it on screen") .. "|r"
        .. ((not e.craft and FA.VendorNPC and FA.VendorNPC(e.id, e.name)) and "\n|cff80c0ffClick for a waypoint to the vendor (at the Auction House: search it)|r" or "") .. ((not e.craft and FA.RowPriceLine and FA.RowPriceLine(e.id, e.name)) and ("\n" .. FA.RowPriceLine(e.id, e.name)) or "")
        .. (altTip and ("\n" .. altTip) or "") }
    end
  end
  p.shopCount = #shop
  view.shopOff = math.max(0, math.min(view.shopOff or 0, #shop - #p.shopRows))
  Fill(p.shopRows, shop, view.shopOff)
  view.shopping = shopping
  if FA.Track then
    FA.Track.Sync("Enchanting", shopping)
    p.trackAll:SetText(FA.Track.AllOn("Enchanting") and "Pop in" or "Pop out")
    p.trackAll:Hide() -- (0.9.55: the Pop out by "Plan to skill" pops the shopping list out too)
  end
  p.cost:SetText(ns.ShopCostText and ns.ShopCostText(shopping) or "")
end

---------------------------------------------------------------- page 3: Craft log
local LOG_ROWS, LOG_MAX = 15, 28   -- at the normal window height / dragged taller (0.9.49)
local function LogData()
  local c = ns.CharRec()
  local list, skill = {}, ns.Skill()
  for name, e in pairs(c.log or {}) do list[#list + 1] = { name = name, e = e } end
  table.sort(list, function(a, b) return a.e.n > b.e.n end)
  local data = {}
  for _, x in ipairs(list) do
    local r = c.recipes[x.name]
    local col = ns.ColorFor(r, skill)
    data[#data + 1] = { id = r and r.itemId, icon = RIcon(r),
      left = ns.COLOR_CODE[col] .. x.name .. "|r",
      right = ("x%d%s"):format(x.e.n, x.e.lo and (GRAY .. "  ·  at skill " .. (x.e.lo == x.e.hi and x.e.lo or (x.e.lo .. "-" .. x.e.hi)) .. "|r") or "") }
  end
  -- your disenchants (Core Disenchant.lua, every character): what each gave, and the totals
  if FA.DisenchantLogView then
    local ok, rows, totals, n, good = pcall(FA.DisenchantLogView)
    if ok and n and n > 0 then
      if #data > 0 then data[#data + 1] = { noIcon = true, left = " ", right = "" } end
      data[#data + 1] = { noIcon = true, left = GOLD .. "Disenchanted|r",
        right = GRAY .. ("%d  ·  %d match%s the usual table"):format(n, good, good == 1 and "es" or "")
          .. (n > good and (RED .. "  ·  " .. (n - good) .. (n - good == 1 and " doesn't" or " don't") .. "|r") or "") .. "|r",
        tipTitle = "Your disenchants",
        tip = "Every item you've disenchanted on any of your characters, newest first, and what it gave. "
          .. "Each one is checked against the usual disenchant table, so a different one on Forever shows up in red. "
          .. "/fa disenchant log lists them in chat." }
      local parts = {}
      for i = 1, math.min(4, #totals) do parts[#parts + 1] = totals[i].n .. " " .. totals[i].name end
      if #totals > 4 then parts[#parts + 1] = "+" .. (#totals - 4) .. " more" end
      local all = {}
      for _, t in ipairs(totals) do all[#all + 1] = t.n .. " " .. t.name end
      data[#data + 1] = { noIcon = true, left = "All of them", right = table.concat(parts, ", "),
        tipTitle = "What came out of all of them", tip = table.concat(all, "\n") }
      for _, e in ipairs(rows) do
        local when = e.t and date and date("%b %d", e.t) or nil
        data[#data + 1] = { id = e.id, icon = Icon(e.id), left = e.link or "?",
          right = (e.ok and "" or RED) .. e.outText .. (e.ok and "" or "|r"),
          tip = ("Item level %s %s%s\n"):format(tostring(e.il or "?"), e.w and "weapon" or "armor", when and (", " .. when) or "")
            .. (e.expectText and ("Usually: " .. e.expectText .. "\n") or "")
            .. (e.ok and (GREEN .. "Matches the usual table.|r") or (RED .. "Doesn't match the usual table.|r")) }
      end
    end
  end
  return data
end

local function BuildLogPage(p)
  p.header = Text(p, "GameFontHighlightSmall", "TOPLEFT", 20, -4); p.header:SetWidth(430)
  p.header:SetText("Everything you've made on this character, then your disenchants. Colors are for your skill now.")
  p.all = MakeRows(p, LOG_MAX, -24, false)
  p.rows = K.Visible(p.all, LOG_ROWS)
  p.empty = Text(p, "GameFontDisable", "TOP", 0, -100, p, "TOP"); p.empty:SetJustifyH("CENTER")
  local reset = Button(p, "Reset log", 110, function(self)
    if self.armed then
      ns.ResetLog(); self.armed = false; self:SetText("Reset log")
    else
      self.armed = true; self:SetText(RED .. "Click to confirm|r")
      C_Timer.After(3, function() self.armed = false; self:SetText("Reset log") end)
    end
  end)
  reset:SetPoint("BOTTOMRIGHT", -16, 12)
  Wheel(p, "logOff", function() return (p.count or 0) - #p.rows end)
end

local function RefreshLogPage(p)
  local data = LogData()
  p.count = #data
  view.logOff = math.min(view.logOff, math.max(0, #data - #p.rows))
  Fill(p.rows, data, view.logOff)
  p.empty:SetText(#data == 0 and "Nothing enchanted yet. Disenchant some greens for dust." or "")
end

---------------------------------------------------------------- page 4: Recipe book
local BOOK_ROWS, BOOK_MAX = 15, 28
local function BookData()
  local c = ns.CharRec()
  local skill = ns.Skill()
  local list = {}
  local show = view.bookShow or "all"
  local q = view.bookFind or ""
  local Match = FA.UI.RecipeMatches
  for _, r in pairs(c.recipes) do
    if (show == "all" or (show == "learned") == (r.learned and true or false)) and Match(r, q) then list[#list + 1] = r end
  end
  -- where to get each recipe you don't know (looked up once)
  local where = {}
  for _, r in ipairs(list) do
    if not r.learned then
      local w = {}
      if FA.RecipeWhere then
        w.lines, w.tag, w.npc = FA.RecipeWhere(r.name, ns.RecipePrefixes)
      else
        local src = ns.RecipeSource(r.name)
        w.lines = { src and ("Sold by: " .. src) or "Not from a vendor you've met yet." }
      end
      where[r] = w
    end
  end
  -- one list: what you know first, then what's still out there (ones you know a source for first),
  -- each by gray level
  table.sort(list, function(a, b)
    if a.learned ~= b.learned then return a.learned end
    if not a.learned then
      local fa, fb = where[a].tag ~= nil, where[b].tag ~= nil
      if fa ~= fb then return fa end
    end
    local ga, gb = ns.GrayAt(a) or 0, ns.GrayAt(b) or 0
    if ga ~= gb then return ga < gb end
    return a.name < b.name
  end)
  local data = {}
  local learned, unknown, headed = 0, 0, false
  for _, r in pairs(c.recipes) do
    if Match(r, q) then if r.learned then learned = learned + 1 else unknown = unknown + 1 end end
  end
  if learned > 0 and show ~= "unlearned" then
    data[#data + 1] = { header = true, noIcon = true, left = GOLD .. ("Learned (%d)"):format(learned) .. "|r" }
  end
  for _, r in ipairs(list) do
    if not r.learned and not headed then
      headed = true
      data[#data + 1] = { header = true, noIcon = true,
        left = GOLD .. ("Not learned yet (%d)"):format(unknown) .. "|r", right = GRAY .. "hover one for where to get it|r" }
    end
    local col = ns.ColorFor(r, skill)
    -- the hover text is built only on hover: it counts what's in your bags, so the list itself
    -- doesn't depend on them and isn't rebuilt when they change
    local tag, npc, lines
    if not r.learned then
      lines = where[r].lines
      tag, npc = where[r].tag, where[r].npc
    end
    local function tipFn()
      local tip = ReagentTip(r)
      if lines then
        tip = GOLD .. "Where to get it|r\n" .. table.concat(lines, "\n")
          .. (npc and ("\n|cff80c0ffClick for a waypoint|r") or "") .. "\n|cff80c0ffRight-click: where to get it, in chat|r\n\n" .. tip
      end
      return tip
    end
    data[#data + 1] = { id = r.itemId, icon = RIcon(r), recipe = r,
      left = ns.COLOR_CODE[col] .. r.name .. "|r",
      right = (function()
        local g = (r.grayAt and ("gray at " .. r.grayAt)) or (ns.GrayAt(r) and ("gray at ~" .. ns.GrayAt(r))) or nil
        local t = (not r.learned) and (tag or "not found yet") or nil
        return GRAY .. ((g and t) and (g .. "  ·  " .. t) or g or t or "") .. "|r"
      end)(),
      npc = npc,
      tipFn = tipFn }
  end
  return data
end

local function BuildGuidePage(p)
  -- type to filter by recipe name or material (cleared each time the window opens)
  p.search = FA.UI.SearchBox(p, 220, function(text) view.bookFind, view.guideOff = text, 0; ns.OnChange() end,
    "Search recipes or materials")
  p.search:SetPoint("TOPLEFT", 24, -4)
  p.all = MakeRows(p, BOOK_MAX, -30, false)
  for _, r in ipairs(p.all) do r.queueHint = true end -- right-click queues a recipe you know (0.9.56)
  p.rows = K.Visible(p.all, BOOK_ROWS)
  -- an unlearned recipe with a trainer or vendor you've met: click for a waypoint
  for _, r in ipairs(p.all) do
    if r.RegisterForClicks then r:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    r:SetScript("OnClick", function(self, button)
      local d = self.data
      -- right-click: queue it (Core Queue.lua, 0.9.56)
      if button == "RightButton" then
        if d and d.recipe and d.recipe.learned and FA.Queue then FA.Queue.Ask("Enchanting", d.recipe)
        -- one you don't know: where to get it, in chat (0.9.56)
        elseif d and d.recipe and FA.SayRecipeWhere then FA.SayRecipeWhere(d.recipe.name, ns.RecipePrefixes) end
        return
      end
      if d and d.recipe and d.recipe.learned then OpenOnRecipe(d.recipe)
      elseif d and d.npc and FA.Vendors and FA.Vendors.waypoint then FA.Vendors.waypoint(d.npc) end
    end)
  end
  p.empty = Text(p, "GameFontDisable", "TOP", 0, -100, p, "TOP"); p.empty:SetJustifyH("CENTER")
  p.open = FA.UI.ProfessionButton(p, "Enchanting", 240); p.open:SetPoint("TOP", 0, -126)
  -- Show: All (default each time the window opens) / Learned / Not learned. The one showing stays lit.
  local showLabel = Text(p, "GameFontNormal", "BOTTOMLEFT", 20, 46, p, "BOTTOMLEFT"); showLabel:SetText("Show:")
  p.showBtns = {}
  local prev
  for _, o in ipairs({ { "all", "All", 70 }, { "learned", "Learned", 90 }, { "unlearned", "Not learned", 110 } }) do
    local b = Button(p, o[2], o[3], function() view.bookShow, view.guideOff = o[1], 0; ns.OnChange() end)
    if prev then b:SetPoint("LEFT", prev, "RIGHT", 6, 0) else b:SetPoint("LEFT", showLabel, "RIGHT", 8, 0) end
    b.value = o[1]
    p.showBtns[#p.showBtns + 1] = b
    prev = b
  end
  local help = Text(p, "GameFontDisableSmall", "BOTTOMLEFT", 20, 16, p, "BOTTOMLEFT"); help:SetWidth(430)
  help:SetText("Click a recipe you know to open it, right-click to queue it. Hover one you don't know for where to get it, right-click it for chat.")
  Wheel(p, "guideOff", function() return (p.count or 0) - #p.rows end)
end

local function RefreshGuidePage(p)
  local data = BookData()
  p.count = #data
  ns.lastBook = data -- for the test suite
  for _, b in ipairs(p.showBtns or {}) do
    if b.value == (view.bookShow or "all") then
      if b.LockHighlight then b:LockHighlight() end
      b:SetText(GREEN .. (b.value == "all" and "All" or b.value == "learned" and "Learned" or "Not learned") .. "|r")
    else
      if b.UnlockHighlight then b:UnlockHighlight() end
      b:SetText(b.value == "all" and "All" or b.value == "learned" and "Learned" or "Not learned")
    end
  end
  if (view.bookFind or "") == "" and (p.search:GetText() or "") ~= "" and not p.search:HasFocus() then p.search:Reset() end
  view.guideOff = math.min(view.guideOff, math.max(0, #data - #p.rows))
  Fill(p.rows, data, view.guideOff)
  p.empty:SetText(#data > 0 and "" or ((view.bookFind or "") ~= "" and ('Nothing matches "' .. view.bookFind .. '". Press Escape to clear the search.'))
    or (not ns.Knows() and "This character hasn't learned Enchanting.")
    or (not ns.HasRecipes() and "Open your Enchanting window once so I can read your recipes.")
    or ((view.bookShow == "learned") and "You haven't learned any yet. Pick All to see every recipe.")
    or "You know every recipe in the list. Pick All to see them.")
  p.open:ShowIf(ns.Knows() and not ns.HasRecipes())
end

---------------------------------------------------------------- page 5: Best crafts
-- Your learned recipes ranked three ways. Prices: Auctionator's scan or your own Auction House
-- visits; the dot says how much to trust each price. Never searches, posts or buys.
local BEST_ROWS, BEST_MAX = 13, 27 -- 13: room for the Sell to a vendor box under the list (0.9.56)
local BEST_MODES = {
  { "profit", "Profit", 62, "Ranked by profit per craft after the Auction House's cut, with the return." },
  { "return", "Return", 62, "Ranked by return: +150% means 1g of materials brings back 2g 50s." },
  { "level", "Cheapest to level", 118, "Skill-ups by what the materials cost per point, cheapest first." },
  { "both", "Level + profit", 100, "Skill-ups that pay for themselves, sold or disenchanted." },
  { "disenchant", "Disenchant", 84, "Crafted to disenchant: what it disenchants into, minus the materials." },
}
local DOT = {
  good = "|TInterface\\COMMON\\Indicator-Green:14|t",
  ok = "|TInterface\\COMMON\\Indicator-Yellow:14|t",
  shaky = "|TInterface\\COMMON\\Indicator-Gray:14|t",
}
local CONF_WORD = { good = "steady price", ok = "price looks fair, check it", shaky = "shaky price: old, few listed or swinging" }

local function BestMode()
  local m = S().bestMode
  for _, x in ipairs(BEST_MODES) do if x[1] == m then return m end end
  return "profit"
end

local function ConfLines(c)
  if not c then return "" end
  local t = { (c.level == "good" and GREEN or c.level == "ok" and YELLOW or GRAY) .. CONF_WORD[c.level] .. "|r" }
  local bits = {}
  if c.listed then bits[#bits + 1] = c.listed .. " listed" end
  if c.age then bits[#bits + 1] = "seen " .. FA.AgeText(c.age) end
  if c.low and c.high and c.high > c.low then bits[#bits + 1] = "this week " .. FA.Money(c.low) .. " to " .. FA.Money(c.high) end
  if #bits > 0 then t[#t + 1] = GRAY .. table.concat(bits, "  ·  ") .. "|r" end
  return table.concat(t, "\n")
end

local GOLD_TAG = FA.GOLD
-- Cheapest to level hover: the skill-up chance in words, what selling or disenchanting would bring back,
-- and that the chances are averages
local function LevelTip(row)
  local ch = row.chance or 0
  local q = math.floor(ch * 4 + 0.5)
  local words = (ch >= 0.99 and "every craft") or (q >= 4 and "almost every craft") or (q == 3 and "about 3 in 4 crafts")
    or ("about 1 in %d crafts"):format(math.max(2, math.floor(1 / math.max(ch, 0.01) + 0.5)))
  local lines = { GOLD_TAG .. "Skill-up chance:|r " .. words }
  local net = row.netPerPoint
  if net then
    local how = row.netViaDE and "disenchant what you make" or (FA.VendorOnly() and "vendor what you make") or "sell what you make"
    lines[#lines + 1] = net >= 0 and ("If you " .. how .. ": about " .. FA.Money(math.floor(net + 0.5)) .. " a point")
      or (GREEN .. "If you " .. how .. ": earns about " .. FA.Money(math.floor(-net + 0.5)) .. " a point|r")
  end
  if ch < 0.99 then
    lines[#lines + 1] = GRAY .. "Chances are averages: luck can bring a streak of skill-ups, or a dozen crafts without one.|r"
  end
  return table.concat(lines, "\n")
end

local function BestData()
  local mode = BestMode()
  local base, bonus, cap = ns.Skill()
  local skill = base and (base + (bonus or 0))
  -- at your rank's cap nothing gives skill-ups until you train the next rank
  local capped = base and cap and cap > 0 and base >= cap
  local rows = FA.BestCrafts(ns.CharRec().recipes, function(r) return capped and 0 or ns.Chance(r, skill) end, mode)
  local data = {}
  for _, row in ipairs(rows) do
    local c = row.conf or {}
    if not (S().bestHideShaky and c.level == "shaky") then
      local r = row.r
      local col = ns.ColorFor(r, skill)
      local right, levelTip
      if mode == "level" then
        right = (row.perPoint >= 0 and (FA.Money(math.floor(row.perPoint + 0.5)) .. " a point")
          or (GREEN .. "earns " .. FA.Money(math.floor(-row.perPoint + 0.5)) .. " a point|r"))
          .. (row.viaDE and (GRAY .. "  ·  disenchant it|r") or (row.vendorBack and (GRAY .. "  ·  vendor it|r")) or "")
        levelTip = LevelTip(row)
      elseif mode == "disenchant" then
        local money = (row.deProfit >= 0 and (GREEN .. "+" .. FA.Money(row.deProfit)) or (RED .. FA.Money(row.deProfit))) .. "|r"
        right = money .. GRAY .. "  ·  |r" .. (row.deRet and ((row.deRet >= 0 and GREEN or RED) .. FA.ReturnText(row.deRet) .. "|r") or (GRAY .. "free mats|r"))
      else
        -- profit and return on every row, whichever sort is picked, so pocket-change crafts stand out;
        -- a clearly better house adds where to sell
        local tag = FA.HouseTag and FA.HouseTag(FA.HouseCompare(r.itemId, r.makes))
        local money = (row.profit >= 0 and (GREEN .. "+" .. FA.Money(row.profit)) or (RED .. FA.Money(row.profit))) .. "|r"
        local ret = row.ret and ((row.ret >= 0 and GREEN or RED) .. FA.ReturnText(row.ret) .. "|r") or (GRAY .. "free mats|r")
        if mode == "return" then right = ret .. GRAY .. "  ·  |r" .. money
        else right = money .. GRAY .. "  ·  |r" .. ret end
        if tag then right = right .. GOLD_TAG .. "  " .. tag .. "|r" end
      end
      data[#data + 1] = { id = r.itemId, icon = RIcon(r), recipe = r,
        left = (ns.COLOR_CODE[col] or "") .. r.name .. ((r.makes or 1) > 1 and (" x" .. r.makes) or "") .. "|r",
        right = right, tail = DOT[c.level or "shaky"],
        tip = (levelTip and (levelTip .. "\n\n") or "") .. ConfLines(c) .. "\n\n" .. ReagentTip(r) }  -- ReagentTip ends with "What it's worth" and "Where to sell"
    end
  end
  return data
end

local function BuildBestPage(p)
  p.modeBtns = {}
  local prev
  for _, m in ipairs(BEST_MODES) do
    local b = Button(p, m[2], m[3], function()
      S().bestMode = m[1]; view.bestOff = 0; ns.OnChange()
    end)
    if prev then b:SetPoint("LEFT", prev, "RIGHT", 4, 0) else b:SetPoint("TOPLEFT", 16, -4) end
    b.value, b.label = m[1], m[2]
    p.modeBtns[#p.modeBtns + 1] = b
    prev = b
  end
  p.explain = Text(p, "GameFontHighlightSmall", "TOPLEFT", 20, -32); p.explain:SetWidth(430)
  p.source = Text(p, "GameFontDisableSmall", "TOPLEFT", 20, -48); p.source:SetWidth(430)
  p.all = MakeRows(p, BEST_MAX, -80, false)
  for _, r in ipairs(p.all) do r.queueHint = true end -- right-click queues it (0.9.56)
  p.rows = K.Visible(p.all, BEST_ROWS)
  for _, row in ipairs(p.all) do
    if row.RegisterForClicks then row:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    row:SetScript("OnClick", function(self, button)
      local d = self.data
      if not (d and d.recipe) then return end
      -- right-click: queue it (Core Queue.lua, 0.9.56)
      if button == "RightButton" then
        if FA.Queue then FA.Queue.Ask("Enchanting", d.recipe) end
        return
      end
      -- at the Auction House: put the name in the search box (you press Search); else open the recipe
      if FA.AuctionHouseOpen and FA.AuctionHouseOpen() and FA.SearchAH then FA.SearchAH(d.recipe.name)
      else OpenOnRecipe(d.recipe) end
    end)
  end
  p.empty = Text(p, "GameFontDisable", "TOP", 0, -150, p, "TOP"); p.empty:SetJustifyH("CENTER"); p.empty:SetWidth(400)
  p.hide = K.Check(p, "Hide shaky prices", 16, -(80 + BEST_ROWS * 24 + 18),
    function() return S().bestHideShaky end, function(v) S().bestHideShaky = v or nil; view.bestOff = 0 end)
  -- sell at the Auction House or to a vendor, one or the other; every profession and the Market tab
  -- follow it (a player's request, 0.9.56; Kerry: "a checkbox for sell to AH, and sell to vendor ... either or")
  p.ahSell = K.Check(p, "Sell at the Auction House", 16, -(80 + BEST_ROWS * 24 + 42),
    function() return not FA.VendorOnly() end, function() FA.SetVendorOnly(false); view.bestOff = 0; ns.OnChange() end)
  p.vendor = K.Check(p, "Sell to a vendor", 260, -(80 + BEST_ROWS * 24 + 42),
    function() return FA.VendorOnly() end, function() FA.SetVendorOnly(true); view.bestOff = 0; ns.OnChange() end)
  if K.Tip then
    K.Tip(p.ahSell, function()
      GameTooltip:AddLine("Sell at the Auction House")
      GameTooltip:AddLine("Profit, Return and Level + profit count what you make at Auction House prices, after its cut. "
        .. "Every profession and the Market tab follow it.", 1, 1, 1, true)
    end)
    K.Tip(p.vendor, function()
      GameTooltip:AddLine("Sell to a vendor")
      GameTooltip:AddLine("For crafts you'll vendor rather than list. Profit, Return and Level + profit use the vendor's price "
        .. "instead of the Auction House's, and Cheapest to level takes the vendor's price off the cost. "
        .. "Every profession and the Market tab follow it.", 1, 1, 1, true)
    end)
  end
  -- the player's own minimum profit per craft (every profession and the Market tab share it)
  p.minLabel = Text(p, "GameFontHighlightSmall", "TOPLEFT", 200, -(80 + BEST_ROWS * 24 + 23))
  p.minLabel:SetText("Hide crafts making under")
  p.min = K.MoneyBox(p, 74, function() return FA.MinProfit() end,
    function(v) FA.SetMinProfit(v); view.bestOff = 0; ns.OnChange() end)
  p.min:SetPoint("LEFT", p.minLabel, "RIGHT", 8, 0)
  if K.Tip then
    K.Tip(p.min, function()
      GameTooltip:AddLine("Minimum profit per craft")
      GameTooltip:AddLine("Type an amount like 50s, 1g or 1g 20s (a number alone is silver). "
        .. "Crafts that make less are hidden here and on the Market tab. Empty shows everything.", 1, 1, 1, true)
    end)
  end
  local help = Text(p, "GameFontDisableSmall", "BOTTOMLEFT", 20, 16, p, "BOTTOMLEFT"); help:SetWidth(430)
  help:SetText(GOLD_TAG .. "Gold:|r a goblin Auction House (Booty Bay, Gadgetzan, Everlook) pays that much more a craft. Hover for both houses. Dots: green steady, yellow check it, gray shaky. Click: open the recipe (at the AH: search it). Right-click: queue it.")
  Wheel(p, "bestOff", function() return (p.count or 0) - #p.rows end)
end

local function RefreshBestPage(p)
  local mode = BestMode()
  for _, b in ipairs(p.modeBtns) do
    if b.value == mode then
      if b.LockHighlight then b:LockHighlight() end
      b:SetText(GREEN .. b.label .. "|r")
    else
      if b.UnlockHighlight then b:UnlockHighlight() end
      b:SetText(b.label)
    end
  end
  for _, m in ipairs(BEST_MODES) do if m[1] == mode then p.explain:SetText(FA.BestExplain and FA.BestExplain(mode, m[4]) or m[4]) end end
  p.source:SetText(table.concat(FA.PriceSourceLines(), "\n"))
  local data = ns.Knows() and BestData() or {}
  p.count = #data
  ns.lastBest = data -- for the test suite
  view.bestOff = math.min(view.bestOff or 0, math.max(0, #data - #p.rows))
  Fill(p.rows, data, view.bestOff)
  if p.hide.Sync then p.hide:Sync() end
  if p.vendor and p.vendor.Sync then p.vendor:Sync() end
  if p.ahSell and p.ahSell.Sync then p.ahSell:Sync() end
  if p.min and p.min.Sync and not (p.min.HasFocus and p.min:HasFocus()) then p.min:Sync() end
  p.empty:SetText(#data > 0 and "" or (not ns.Knows() and "This character hasn't learned Enchanting.")
    or (not ns.HasRecipes() and "Open your Enchanting window once so I can read your recipes.")
    or (mode ~= "profit" and (function() local b, _, c = ns.Skill(); return b and c and c > 0 and b >= c end)()
      and (FA.CapEmptyText and FA.CapEmptyText(ns.SkillInfo()) or "You're at this rank's cap: train the next rank and skill-up crafts show here again."))
    or (mode == "level" and "Nothing that still gives skill-ups has prices yet. Visit the Auction House, or scan with Auctionator.")
    or (mode == "both" and (FA.BestNoneText and FA.BestNoneText() or "None of your skill-up recipes pays for itself at today's prices."))
    or (mode == "disenchant" and "Nothing you craft disenchants for prices known yet. Disenchanting needs green or better weapons and armor, and Auction House prices for the dust, essences and shards.")
    or (FA.MinProfit() and ("Nothing makes at least " .. FA.Money(FA.MinProfit()) .. " a craft. Lower or clear the minimum below."))
    or "No prices yet for what you craft. Visit the Auction House, or scan with Auctionator.")
end

-- the /fa panel's Market tab ranks every profession's crafts together; it reads them through this
if FA.RegisterMarket then
  FA.RegisterMarket({
    name = "Enchanting",
    recipes = function() return ns.Knows() and ns.HasRecipes() and ns.CharRec().recipes or nil end,
    -- every character's recipes, by character key (recipe watch for your alts)
    byChar = function() local d = ns.DB and ns.DB(); return d and d.chars end,
    color = function(r)
      local base, bonus = ns.Skill()
      return ns.COLOR_CODE[ns.ColorFor(r, base and (base + (bonus or 0)))] or ""
    end,
    open = OpenOnRecipe,
  })
end

-- the items your recipes use and make get a short price history (Core), on every character
local function WatchMine()
  local db = ns.DB and ns.DB()
  if not (db and db.chars and FA.WatchItems) then return end
  local ids = {}
  for _, c in pairs(db.chars) do
    for _, r in pairs(c.recipes or {}) do
      if r.itemId then ids[#ids + 1] = r.itemId end
      for _, g in ipairs(r.reagents or {}) do if g.id then ids[#ids + 1] = g.id end end
    end
  end
  FA.WatchItems(ids)
end
ns.WatchMine = WatchMine
do
  local w = CreateFrame("Frame")
  for _, e in ipairs({ "PLAYER_LOGIN", "AUCTION_HOUSE_SHOW" }) do pcall(w.RegisterEvent, w, e) end
  w:SetScript("OnEvent", function() pcall(WatchMine) end)
end

---------------------------------------------------------------- frame
local REFRESH = { main = RefreshMainPage, progress = RefreshProgressPage, log = RefreshLogPage, guide = RefreshGuidePage,
  best = RefreshBestPage }

-- Craft log, Recipe book and Best crafts show more rows when the window is taller (0.9.49).
-- True when the row count changed. Best crafts moves its checkbox and minimum box under the rows.
local function LayoutList(p, base, max, extra)
  if not (p and p.all) then return false end
  local n = math.min(max, base + math.floor(math.max(0, extra or 0) / ROW_H))
  if p.rows and #p.rows == n then return false end
  p.rows = K.Visible(p.all, n, p.rows)
  if p.hide and p.minLabel then
    p.hide:ClearAllPoints(); p.hide:SetPoint("TOPLEFT", 16, -(80 + n * 24 + 18))
    p.minLabel:ClearAllPoints(); p.minLabel:SetPoint("TOPLEFT", 200, -(80 + n * 24 + 23))
  end
  return true
end

local function ShowTab(name)
  view.tab = name
  for k, pg in pairs(pages) do pg:SetShown(k == name) end
  for k, b in pairs(tabs) do b:SetEnabled(k ~= name) end
  if REFRESH[name] then REFRESH[name](pages[name]) end
end
ns.ShowTab = ShowTab -- for the tests

local function Build()
  local order = { { "main", "Enchanting" }, { "progress", "Progress" }, { "log", "Craft log" }, { "guide", "Recipe book" }, { "best", "Best crafts" } }
  f = K.Window({ name = "ForeverArtisanEnchantingFrame", title = "Enchanting", tabs = order, pages = pages, tabButtons = tabs, onTab = ShowTab })
  BuildMainPage(pages.main)
  BuildProgressPage(pages.progress)
  BuildLogPage(pages.log)
  BuildGuidePage(pages.guide)
  BuildBestPage(pages.best)
  -- drag the corner to make the window taller: the Progress tab shows more of the plan and list
  K.Tall(f, "height", 900, function(extra)
    local main = LayoutMain(pages.main, extra)
    if LayoutProgress(pages.progress, extra) and view.tab == "progress" then ns.OnChange() end
    if LayoutList(pages.log, LOG_ROWS, LOG_MAX, extra) and view.tab == "log" then ns.OnChange() end
    if LayoutList(pages.guide, BOOK_ROWS, BOOK_MAX, extra) and view.tab == "guide" then ns.OnChange() end
    if LayoutList(pages.best, BEST_ROWS, BEST_MAX, extra) and view.tab == "best" then ns.OnChange() end
    if main and view.tab == "main" then ns.OnChange() end
  end, "pos")

  f:SetScript("OnUpdate", function(self, el)
    self.t = (self.t or 0) + el
    if self.t > 5 then self.t = 0; if view.tab == "main" then ns.RefreshSession(pages.main) end end
  end)
  f:HookScript("OnShow", function() view.bookFind = ""; view.bookShow, view.guideOff, view.planOff, view.shopOff, view.nowOff = "all", 0, 0, 0, 0 end)
  f:Hide()
  ShowTab("main")
end

function ns.ToggleWindow()
  if not f then Build() end
  if f:IsShown() then f:Hide() else f:Show(); ShowTab(view.tab) end
end

-- why: "bags" when only your bags changed. The Recipe book doesn't depend on them (its hover text
-- reads your bags when shown), so it isn't rebuilt for every loot.
function ns.OnChange(why)
  if why == "bags" and view.tab == "guide" then return end
  if f and f:IsShown() and REFRESH[view.tab] then REFRESH[view.tab](pages[view.tab]) end
end
-- the on-screen goals list asks for a fresh shopping list when your bags change, so a material
-- made from another one (Light Leather from scraps, bolts from cloth) updates with the window closed
if FA.Track and FA.Track.Planner then
  FA.Track.Planner("Enchanting", function()
    if ns.Knows() and not ns.HasRecipes() then return nil end
    local i, ahead = ns.SkillInfo(), not ns.Knows()
    local rank = i.rank or 1
    local default = ahead and 75 or math.min((i.max and i.max > rank) and i.max or (rank + 25), 300)
    local _, shopping, _, _, _, _, aheadInfo = ns.Plan(view.target or (ns.PlanTarget and ns.PlanTarget()) or default)
    if aheadInfo and aheadInfo.none then return nil end
    return shopping
  end)
end
-- the popped-out plan (Core PlanWindow.lua) plans again with the window closed
if FA.PlanPop then
  FA.PlanPop.Register("Enchanting", function()
    if not f then Build() end
    RefreshProgressPage(pages.progress)
  end, function()
    if not f then Build() end
    f:Show(); ShowTab("progress")
  end)
end
-- new Auction House prices refresh the shopping list while it's open
if FA.PriceWatchers then
  table.insert(FA.PriceWatchers, function() if view.tab == "progress" or view.tab == "best" then ns.OnChange() end end)
end
