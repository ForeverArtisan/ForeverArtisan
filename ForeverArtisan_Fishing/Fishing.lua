-- Copyright (c) 2026 ForeverArtisan. All rights reserved.
-- ForeverArtisan: Fishing
-- One key casts Fishing, and puts a lure on the pole first whenever it's missing.
-- Every catch is logged by zone/subzone with skill, lure and game time.

local ADDON, ns = ...
-- backpack + 4 bags, plus the reagent bag slot (5) on newer clients: herbs and leather often sit there
local LAST_BAG = NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5
ADDON = ADDON or "ForeverArtisan_Fishing"
ns = ns or {}
local LURE_GUARD = 8          -- seconds after applying a lure before we'd try again
local LURE_MIN_LEFT = 5       -- treat a lure with less than this many seconds left as gone
-- splash sound levels: the effects volume while the pole is on (nil = leave your settings alone)
ns.SPLASH_VOL = { off = nil, soft = "0.5", medium = "0.75", loud = "1.0" }
ns.SPLASH_ORDER = { "off", "soft", "medium", "loud" }
local RAW_CAP = 5000          -- max raw catch entries kept

BINDING_HEADER_FOREVERARTISAN_FISHING = "ForeverArtisan: Fishing"
-- Forever's Key Bindings list shows these under "AddOns" without our header, so each name says whose it is
_G["BINDING_NAME_CLICK ForeverArtisanFishingCastButton:LeftButton"] = "ForeverArtisan: cast / apply lure"
_G["BINDING_NAME_CLICK ForeverArtisanFishingSwapButton:LeftButton"] = "ForeverArtisan: swap pole / weapons"
BINDING_NAME_FOREVERARTISAN_FISHING_OPEN = "ForeverArtisan: open Fishing"

-- Known lures (itemID -> skill bonus). Unknown lures are picked up by tooltip text.
local KNOWN_LURES = {
  [6529] = 25,  -- Shiny Bauble
  [6530] = 50,  -- Nightcrawlers
  [6811] = 50,  -- Aquadynamic Fish Lens
  [6532] = 75,  -- Bright Baubles
  [7307] = 75,  -- Flesh Eating Worm
  [6533] = 100, -- Aquadynamic Fish Attractor
}
-- the Fishing skill each lure needs (Classic values; the tooltip's "Requires Fishing (N)" wins)
local KNOWN_REQ = { [6529] = 0, [6530] = 50, [6811] = 50, [6532] = 100, [7307] = 100, [6533] = 100 }
local FISHING_IDS = { [7620]=true, [7731]=true, [7732]=true, [18248]=true }

local db
local lureCache = {}          -- itemID -> bonus or false
local lastLureAt = -100
local lastLootAt = -100
local castAt                  -- GetTime() of the last Fishing cast that hasn't logged a catch yet
local lastEntry, lastEntryAt  -- the newest catch, so a second "You receive loot" line joins it
local warnedNoLure = false

local say = ForeverArtisan.Printer("Fishing")

---------------------------------------------------------------- API wrappers
local function SpellName(id)
  if C_Spell and C_Spell.GetSpellInfo then
    local i = C_Spell.GetSpellInfo(id); return i and i.name
  end
  if GetSpellInfo then return (GetSpellInfo(id)) end
end
local FISHING = SpellName(7620) or "Fishing"

local function ItemInstant(id)
  local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if f then return f(id) end
end

-- An item the game hasn't loaded yet has no name: ask for it, show "Loading..." meanwhile, and redraw
-- when it arrives (GET_ITEM_INFO_RECEIVED below). Was "item:6361" until something else redrew (0.9.50).
local namePending = {}
local function ItemName(id)
  local f = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  local n = f and f(id)
  if n then return n end
  if id and not namePending[id] then
    namePending[id] = true
    local req = C_Item and C_Item.RequestLoadItemDataByID
    if req then pcall(req, id) end
  end
  -- meanwhile, Questie knows most items by name
  local q = ForeverArtisan.QuestieItemName and ForeverArtisan.QuestieItemName(id)
  return q or "Loading item..."
end
ns.namePending = namePending
-- the name only when the game has it (nil while loading): for names that get saved
function ns.KnownName(id)
  local f = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  return id and f and (f(id)) or nil
end
-- a saved name that is really a placeholder ("item:6361", "Loading item...")
function ns.PlaceholderName(n)
  return type(n) == "string" and (n:find("^item:%d+$") ~= nil or n == "Loading item...")
end
-- a saved name if it's real, else the game's (or "Loading item...")
function ns.NameOr(saved, id)
  if saved and not ns.PlaceholderName(saved) then return saved end
  return ItemName(id)
end

local NumSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
local SlotItemID = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID

-- Item counts: newer clients moved GetItemCount to C_Item. Fall back to counting bags ourselves.
local CountAPI = (C_Item and C_Item.GetItemCount) or GetItemCount
local function SlotCount(bag, slot)
  if C_Container and C_Container.GetContainerItemInfo then
    local info = C_Container.GetContainerItemInfo(bag, slot)
    return info and info.stackCount or 0
  elseif GetContainerItemInfo then
    local _, count = GetContainerItemInfo(bag, slot)
    return count or 0
  end
  return 0
end
local function ItemCount(id, includeBank)
  if not id then return 0 end
  if CountAPI then
    local ok, n = pcall(CountAPI, id, includeBank)
    if ok and type(n) == "number" then return n end
  end
  local n = 0
  for bag = 0, LAST_BAG do
    for slot = 1, (NumSlots(bag) or 0) do
      if SlotItemID(bag, slot) == id then n = n + SlotCount(bag, slot) end
    end
  end
  return n
end
ns.ItemCount = ItemCount

---------------------------------------------------------------- lures
local scanTip = CreateFrame("GameTooltip", "ForeverArtisanFishingScanTip", nil, "GameTooltipTemplate")

local function TooltipBonus(bag, slot)
  scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")
  scanTip:ClearLines()
  scanTip:SetBagItem(bag, slot)
  for i = 2, scanTip:NumLines() do
    local fs = _G["ForeverArtisanFishingScanTipTextLeft" .. i]
    local t = fs and fs:GetText()
    -- a real lure says it goes on your pole: "When applied to your fishing pole, increases Fishing by 75"
    local l = t and t:lower()
    if l and l:find("fishing pole") and l:find("increase") then
      local n = tonumber(l:match("by (%d+)"))
      if n and n > 0 and n <= 200 then return n end
    end
  end
  return false
end

local function LureBonus(id, bag, slot)
  if KNOWN_LURES[id] then return KNOWN_LURES[id] end
  if lureCache[id] ~= nil then return lureCache[id] end
  local _, _, _, _, _, classID, subclassID = ItemInstant(id)
  if classID and classID ~= 0 then lureCache[id] = false; return false end -- consumables only
  if subclassID == 5 then lureCache[id] = false; return false end         -- never food or drink
  local b = TooltipBonus(bag, slot)
  lureCache[id] = b
  if b then say(("Learned new lure: %s (+%d)"):format(ItemName(id), b)) end
  return b
end

-- the Fishing skill a lure needs, read once per item from its tooltip ("Requires Fishing (50)")
local reqCache = {}
local function LureReq(id, bag, slot)
  if reqCache[id] ~= nil then return reqCache[id] end
  local req
  if bag and slot then
    scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")
    scanTip:ClearLines()
    scanTip:SetBagItem(bag, slot)
    for i = 2, scanTip:NumLines() do
      local fs = _G["ForeverArtisanFishingScanTipTextLeft" .. i]
      local t = fs and fs:GetText()
      local n = t and tonumber(t:match("^Requires Fishing %((%d+)%)"))
      if n then req = n; break end
    end
  end
  req = req or KNOWN_REQ[id] or 0
  reqCache[id] = req
  return req
end
ns.LureReq = function(id) return reqCache[id] or KNOWN_REQ[id] or 0 end

-- your Fishing skill without lures, or nil when the game hasn't said yet (then every lure counts as usable)
local function SkillNow() return ns.SkillRankNow and ns.SkillRankNow() or nil end
local function Usable(req, skill) return not skill or (req or 0) <= skill end

-- Returns itemID, bonus of the lure to use (pinned name first, else the biggest one your skill allows).
local function PickLure()
  local best, bestBonus, pinned
  local want = db.settings.lure and db.settings.lure:lower()
  local skill = SkillNow()
  for bag = 0, LAST_BAG do
    for slot = 1, (NumSlots(bag) or 0) do
      local id = SlotItemID(bag, slot)
      if id then
        local b = LureBonus(id, bag, slot)
        if b and Usable(LureReq(id, bag, slot), skill) then
          if want and ItemName(id):lower() == want then pinned = id end
          if not bestBonus or b > bestBonus then best, bestBonus = id, b end
        end
      end
    end
  end
  if pinned then return pinned, LureBonus(pinned) or KNOWN_LURES[pinned] or 0 end
  return best, bestBonus
end

local function PoleEquipped()
  local id = GetInventoryItemID("player", 16)
  if not id then return false end
  local _, _, _, _, _, classID, subclassID = ItemInstant(id)
  return classID == 2 and subclassID == 20
end

-- seconds of lure left on the main hand (0 if none)
local function LureLeft()
  local has, ms = GetWeaponEnchantInfo()
  if has and ms then return ms / 1000 end
  return 0
end

---------------------------------------------------------------- the button
local btn = CreateFrame("Button", "ForeverArtisanFishingCastButton", UIParent, "SecureActionButtonTemplate, SecureHandlerStateTemplate")
btn:RegisterForClicks("AnyUp", "AnyDown")
btn:SetAttribute("type", "macro")
btn:SetAttribute("macrotext", "/cast " .. FISHING)
btn.mode = "cast"
-- In combat the fishing key equips your weapons instead (runs securely, so it works mid-fight).
btn:SetAttribute("_onstate-combat", [[
  if newstate == "fight" then
    local m = self:GetAttribute("weaponmacro")
    if m and m ~= "" then self:SetAttribute("macrotext", m) end
  end
]])
RegisterStateDriver(btn, "combat", "[combat] fight; fish")

btn:SetScript("PreClick", function(self, _, down)
  -- in combat this click equips your weapons: the off hand follows once the main hand is on
  if InCombatLockdown() then
    if ns.ExpectOffHand and (not GetCVarBool or down == GetCVarBool("ActionButtonUseKeyDown")) then ns.ExpectOffHand() end
    return
  end
  local text, mode = "/cast " .. FISHING, "cast"
  if db.settings.autoLure and PoleEquipped()
     and LureLeft() < LURE_MIN_LEFT and (GetTime() - lastLureAt) > LURE_GUARD then
    local id, bonus = PickLure()
    if id then
      text, mode = ("/use item:%d\n/use 16"):format(id), "lure"
      self.lureId, self.lureBonus = id, bonus
      warnedNoLure = false
    elseif not warnedNoLure then
      local first = ns.BagLures and ns.BagLures()[1]
      say(first and ("No lure you can use yet (%s needs Fishing %d). Casting without one."):format(ItemName(first.id), first.req or 0)
        or "No lures in your bags. Casting without one.")
      warnedNoLure = true
    end
  end
  self.mode = mode
  self:SetAttribute("macrotext", text)
end)

btn:SetScript("PostClick", function(self, _, down)
  if self.mode == "lure" and down == GetCVarBool("ActionButtonUseKeyDown") then
    lastLureAt = GetTime()
    say(("Applying %s (+%d). Press again to cast."):format(ItemName(self.lureId), self.lureBonus or 0))
  end
end)

---------------------------------------------------------------- fishing mode key
local owner = CreateFrame("Frame")
local pendingMode = false
local channeling = false
-- Reel-in uses Blizzard's own "Interact with target" binding on the bobber (soft targeting).
ns.reelOK = GetCVar and GetCVar("SoftTargetInteract") ~= nil

-- Reel-in command: if the game soft-targets the bobber we use "Interact with Target"
-- (no aiming). If it doesn't (Classic clients often don't), we use "Interact with Mouseover":
-- rest the mouse on the bobber and press the key instead of right-clicking it.
local softSeen = false
local farOut = false   -- controller: the game never targeted the bobber (landed past its reach)
local castToken = 0
local function ReelCommand()
  return (ns.reelOK and softSeen) and "INTERACTTARGET" or "INTERACTMOUSEOVER"
end
local function IsPad(k) return type(k) == "string" and k:find("PAD") ~= nil end
-- Options > Gamepad (Alpha) > Enable Gamepad UI. With it on there's a white dot to aim with;
-- with it off a controller has nothing to point at the bobber.
local function GamepadUI()
  local ok, v = pcall(GetCVar, "InputDeviceInterfaceStyle")
  return ok and tostring(v) == "1"
end
ns.GamepadUI = GamepadUI
ns.ReelMode = function()
  if ns.reelOK and softSeen then return "target" end
  if farOut and db and db.settings.reelSameKey and IsPad(db.settings.key) then return "recast" end
  return "mouseover"
end

local function UpdateMode()
  if InCombatLockdown() then pendingMode = true; return end
  pendingMode = false
  ClearOverrideBindings(owner)
  if not PoleEquipped() then return end
  local s = db.settings
  local key, reel = s.key, s.reelKey
  if key and key ~= "" then
    if channeling and s.reelSameKey and not (farOut and not softSeen and IsPad(key)) then
      SetOverrideBinding(owner, true, key, ReelCommand())
    else
      -- not fishing yet, or (controller) the bobber landed past the game's reach: the button casts again
      SetOverrideBindingClick(owner, true, key, "ForeverArtisanFishingCastButton", "LeftButton")
    end
  end
  if reel and reel ~= "" and reel ~= key then
    SetOverrideBinding(owner, true, reel, ReelCommand())
  end
end

-- Is the fishing key actually bound right now? (Another addon, a bindings reload, or equip timing can drop it.)
local CAST_ACTION = "CLICK ForeverArtisanFishingCastButton:LeftButton"
local function KeyActive()
  local k = db and db.settings.key
  if not k or k == "" or not GetBindingAction then return false end
  local ok, action = pcall(GetBindingAction, k, true)
  return ok and (action == CAST_ACTION or (channeling and action and action:find("^INTERACT"))) or false
end
ns.KeyActive = KeyActive

-- Re-apply shortly after something changes, and keep checking while the pole is on.
local function UpdateModeSoon()
  if not C_Timer then UpdateMode(); return end
  C_Timer.After(0.3, function() if not InCombatLockdown() then UpdateMode() end end)
  C_Timer.After(1.5, function() if not InCombatLockdown() then UpdateMode() end end)
end
ns.UpdateModeSoon = UpdateModeSoon
if C_Timer and C_Timer.NewTicker then
  C_Timer.NewTicker(2, function()
    if not db or InCombatLockdown() or channeling then return end
    local k = db.settings.key
    if k and k ~= "" and PoleEquipped() and not KeyActive() then UpdateMode() end
  end)
end

local function Diag() db.diag = db.diag or {}; return db.diag end

-- Our own on-screen warning (the game's error area can be hidden by other addons): one yellow
-- line above the middle of the screen that fades after a few seconds.
local warnFrame
local function FarWarn(show, text)
  if not show then
    if warnFrame then warnFrame:Hide() end
    return
  end
  if not warnFrame then
    warnFrame = CreateFrame("Frame", "ForeverArtisanFishingFarWarn", UIParent)
    warnFrame:SetSize(600, 40)
    warnFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 160)
    warnFrame:SetFrameStrata("HIGH")
    warnFrame:EnableMouse(false)
    warnFrame.text = warnFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    warnFrame.text:SetPoint("CENTER")
    warnFrame.text:SetTextColor(1, 0.82, 0)
  end
  warnFrame.text:SetText(text or "Bobber out of reach: put the white dot (or cursor) on it, or recast")
  warnFrame:Show()
  if warnFrame.SetAlpha then warnFrame:SetAlpha(1) end
  warnFrame.until_ = (GetTime and GetTime() or 0) + 4
  warnFrame:SetScript("OnUpdate", function(self)
    local left = self.until_ - (GetTime and GetTime() or 0)
    if left <= 0 then self:Hide(); self:SetScript("OnUpdate", nil)
    elseif left < 1 and self.SetAlpha then self:SetAlpha(left) end
  end)
end
ns.FarWarn = FarWarn

-- is the game's soft interact target our bobber (not a mailbox or an NPC)?
-- Fishing pools (schools) are game objects too, and the game may soft-target the pool
-- instead of your bobber. Only a named bobber counts; any other named object doesn't.
local function SoftIsBobber(guid)
  if ForeverArtisan.IsSecret(guid) then return false end -- hidden: can't tell, so don't switch the key
  if guid and not tostring(guid):find("^GameObject") then return false end
  local name = UnitName and UnitName("softinteract")
  if ForeverArtisan.IsSecret(name) then return false end
  if db then db.diag = db.diag or {}; db.diag.softName = name or "(none)" end
  if not name or name == "" then return true end
  return name:lower():find("bobber") ~= nil
end

local function StartChannel()
  channeling, softSeen, farOut = true, false, false
  castToken = castToken + 1
  local tok = castToken
  local d = Diag(); d.channels = (d.channels or 0) + 1
  -- the soft-target settings may not have gone on at login (gear still loading): make sure now
  if ns.EnvMissing and ns.EnvMissing() then ns.UpdateEnv() end
  d.softCVar = GetCVar and GetCVar("SoftTargetInteract") or "missing"
  UpdateMode()
  -- once the game soft-targets the bobber, switch to Interact with Target (no aiming).
  -- The bobber can land, or come into view, a moment after the cast: keep looking for a few seconds.
  if C_Timer then
    -- About 2 seconds without the bobber means it isn't coming: count the miss, and on a controller
    -- let the fishing button cast again instead. Keep looking anyway, in case it turns up later.
    local function Look(n)
      if tok ~= castToken or not channeling or softSeen then return end
      if UnitExists and UnitExists("softinteract") and SoftIsBobber(UnitGUID and UnitGUID("softinteract")) then
        softSeen, farOut = true, false; d.softHits = (d.softHits or 0) + 1
        if n > 5 then d.softLate = (d.softLate or 0) + 1; FarWarn(false) end
        local sn = UnitName and UnitName("softinteract")
        d.lastSoft = (sn and not ForeverArtisan.IsSecret(sn)) and sn or "?"
        UpdateMode()
        return
      end
      if n == 5 then
        local other = UnitExists and UnitExists("softinteract") and UnitName and UnitName("softinteract")
        if other and not ForeverArtisan.IsSecret(other) then
          d.softOther = d.softOther or {}
          d.softOther[other] = (d.softOther[other] or 0) + 1
        else
          d.softNone = (d.softNone or 0) + 1
        end
        d.missCVars = tostring(GetCVar and GetCVar("SoftTargetInteract")) .. "/" .. tostring(GetCVar and GetCVar("SoftTargetInteractArc"))
          .. "/" .. tostring(GetCVar and GetCVar("SoftTargetInteractRange"))
        local s = db.settings
        -- controller: say so on screen, like the game's own warnings, so you know to aim this one
        local reelKey = (s.reelKey and s.reelKey ~= "") and s.reelKey or (s.reelSameKey and s.key)
        -- With the Gamepad UI on, the white dot aims, so the button stays "interact".
        -- With it off a controller can't aim at all, so one-button fishing casts again instead.
        -- (padRecast = true / false forces it on / off for testing.)
        local recast = s.reelSameKey and IsPad(s.key)
        if s.padRecast == false then recast = false
        elseif s.padRecast ~= true and GamepadUI() then recast = false end
        if IsPad(reelKey) then
          local label = ns.KeyLabel(recast and s.key or reelKey)
          FarWarn(true, recast and ("Bobber out of reach: press %s to cast again"):format(label)
            or GamepadUI() and "Bobber out of reach: put the white dot on it, or recast"
            or "Bobber out of reach: recast")
          d.farWarn = (d.farWarn or 0) + 1
        end
        if recast then
          farOut = true
          UpdateMode()
          if ns.OnChange then ns.OnChange() end
        end
      end
      if n < 100 then C_Timer.After(0.3, function() Look(n + 1) end) end
    end
    C_Timer.After(0.5, function() Look(0) end)
    -- safety: never leave the key stuck on reel-in
    C_Timer.After(30, function() if tok == castToken and channeling then channeling = false; UpdateMode() end end)
  end
end

local channelStopAt = -100
local function StopChannel()
  if not channeling then return end
  channelStopAt = GetTime()
  channeling, softSeen, farOut = false, false, false
  FarWarn(false)
  UpdateMode()
end

---------------------------------------------------------------- fishing environment (CVars)
-- While the pole is on: soft-target the bobber for reel-in, and boost splash sounds.
-- Your own values are saved in ForeverArtisanFishingDB and put back when the pole comes off or you log out.
local function WantedCVars()
  local s, w = db.settings, {}
  if ns.reelOK and (s.reelSameKey or (s.reelKey and s.reelKey ~= "")) then
    -- softArc / softRange: hidden settings for testing how far and wide the game looks for the bobber
    w.SoftTargetInteract = "3"
    w.SoftTargetInteractArc = tostring(s.softArc or 2)
    w.SoftTargetInteractRange = tostring(s.softRange or 30)
  end
  -- Splash sound (0.9.49): Soft / Medium / Loud set the effects volume with music and ambience off, and
  -- hear sounds from your character instead of the camera, so your own bobber (the nearest) sounds closer
  -- than other players' splashes. Off leaves your sound settings alone.
  local vol = ns.SPLASH_VOL[s.splash or "off"]
  if vol then
    w.Sound_EnableSFX, w.Sound_SFXVolume, w.Sound_MusicVolume, w.Sound_AmbienceVolume = "1", vol, "0", "0"
    w.Sound_ListenerAtCharacter = "1"
  end
  return w
end

-- Sharing settings with other addons (0.9.60; a player's interact addon kept saying Fishing changed
-- SoftTargetInteractRange back every cast). The soft-target settings only need to be at least what
-- reel-in wants: a higher value someone else set is left as it is. And a setting another addon
-- changes after we set it is theirs: Fishing stops touching it until you log in or /reload.
local AT_LEAST = { SoftTargetInteract = true, SoftTargetInteractArc = true, SoftTargetInteractRange = true }
local function Satisfied(k, cur, want)
  if AT_LEAST[k] then
    local a, b = tonumber(cur), tonumber(want)
    if a and b then return a >= b end
  end
  return tostring(cur) == want
end
local yielded, yieldSaid = {}, false
ns.EnvYielded = function(k) return yielded[k] or false end
ns.EnvForget = function() yielded, yieldSaid = {}, false end -- (tests)

local function RestoreEnv()
  if not db.envSaved then return end
  local set = db.envSet or {}
  for k, v in pairs(db.envSaved) do
    local cur = GetCVar and GetCVar(k)
    -- still what we set (or saved by an older version that didn't note it): put yours back
    if set[k] == nil or cur == nil or tostring(cur) == set[k] then
      pcall(SetCVar, k, v)
    else
      yielded[k] = true
      if AT_LEAST[k] and not yieldSaid then
        yieldSaid = true
        say("Another addon changed " .. k .. ". Fishing leaves it alone now, so reeling in with the same key may miss a far bobber. /reload to hand it back.")
      end
    end
  end
  db.envSaved, db.envSet = nil, nil
end

-- true when the pole is on but our fishing settings aren't (for example, gear still loading at login)
function ns.EnvMissing()
  if not PoleEquipped() then return false end
  for k, v in pairs(WantedCVars()) do
    local cur = GetCVar(k)
    if cur ~= nil and not yielded[k] and not Satisfied(k, cur, v) then return true end
  end
  return false
end

function ns.UpdateEnv()
  RestoreEnv()
  if not PoleEquipped() then return end
  db.envSaved, db.envSet = {}, {}
  for k, v in pairs(WantedCVars()) do
    local cur = GetCVar(k)
    if cur ~= nil and not yielded[k] and not Satisfied(k, cur, v) then
      db.envSaved[k], db.envSet[k] = cur, v
      pcall(SetCVar, k, v)
    end
  end
end
ns.RestoreEnv = RestoreEnv

---------------------------------------------------------------- weapon swap
-- Toggle: pole on -> equip your weapons; weapons on -> equip the pole. Works in combat
-- because the choice is made by a secure state driver, not by addon code.
local POLE_TYPE = (GetItemSubClassInfo and GetItemSubClassInfo(2, 20)) or "Fishing Poles"
local MH_OK = { INVTYPE_WEAPON = true, INVTYPE_2HWEAPON = true, INVTYPE_WEAPONMAINHAND = true }
local OH_OK = { INVTYPE_WEAPONOFFHAND = true, INVTYPE_HOLDABLE = true, INVTYPE_SHIELD = true, INVTYPE_WEAPON = true }

local swap = CreateFrame("Button", "ForeverArtisanFishingSwapButton", UIParent, "SecureActionButtonTemplate, SecureHandlerStateTemplate")
swap:RegisterForClicks("AnyUp", "AnyDown")
swap:SetAttribute("type", "macro")
swap:SetAttribute("_onstate-pole", [[
  if newstate == "yes" then
    self:SetAttribute("macrotext", self:GetAttribute("weaponmacro"))
  else
    self:SetAttribute("macrotext", self:GetAttribute("polemacro"))
  end
]])
RegisterStateDriver(swap, "pole", "[equipped:" .. POLE_TYPE .. "] yes; no")
ns.swapButton = swap
-- before each swap (out of combat): note the weapons you're wearing right now, so the way back
-- works even when they weren't readable at login, and say so when there's nothing to go back to
swap:SetScript("PreClick", function(_, _, down)
  if not db then return end
  -- the button hears both the press and the release, but only one of them swaps (the
  -- ActionButtonUseKeyDown setting): only that one counts, or the release after putting the
  -- pole on looks like a swap back to weapons
  if GetCVarBool and down ~= GetCVarBool("ActionButtonUseKeyDown") then return end
  if ns.TrackGear then ns.TrackGear() end
  if ns.ExpectOffHand then ns.ExpectOffHand() end
  if InCombatLockdown() then return end
  if ns.UpdateGear then ns.UpdateGear() end
  if ns.PoleEquipped and ns.PoleEquipped() and (swap:GetAttribute("weaponmacro") or "") == "" then
    say("No weapons to swap back to yet. Put them in the Main hand / Off hand slots on the Fishing tab (/fa fish), or wear them once.")
  end
end)

local function IsPole(id)
  if not id then return false end
  local _, _, _, _, _, classID, subclassID = ItemInstant(id)
  return classID == 2 and subclassID == 20
end
local function EquipLoc(id) if id then return select(4, ItemInstant(id)) end end

-- a wand, bow, gun or thrown weapon: lives in the ranged slot, which fishing never touches
local RANGED = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true }
function ns.IsRanged(id) return id and RANGED[EquipLoc(id) or ""] or false end

-- which slot(s) an item may go in: "pole", "mh", "oh"
function ns.GearFits(id, slot)
  if slot == "pole" then return IsPole(id) end
  local loc = EquipLoc(id)
  if IsPole(id) then return false end
  if slot == "mh" then return MH_OK[loc] or false end
  return OH_OK[loc] or false
end

-- Per-character data (skill, pole, swap weapons). The DB is shared by the whole account,
-- so an alt must not show your main's skill or try to equip your main's pole.
local function Has(id)
  if not id then return false end
  if IsEquippedItem and IsEquippedItem(id) then return true end
  return ItemCount(id) > 0
end
function ns.CharRec()
  if not db then return nil end
  db.byChar = db.byChar or {}
  local key = ForeverArtisan.CharKey(db.byChar)
  local c = db.byChar[key]
  if not c then c = { gear = {} }; db.byChar[key] = c end
  c.gear = c.gear or {}
  if not c.adopted then ns.AdoptOldGear(c) end
  return c
end

-- Older versions kept one set for the whole account: each character takes over only the
-- items it has. Bags and gear aren't readable right at load, so this repeats until the
-- world is entered (then c.adopted is set and it never runs again).
function ns.AdoptOldGear(c)
  local s = db.settings or {}
  if not c.pole and Has(s.pole) then c.pole = s.pole end
  for _, k in ipairs({ "mh", "oh" }) do
    if not c.gear[k] and s.gear and Has(s.gear[k]) then c.gear[k] = s.gear[k] end
  end
  if not c.lastGear and db.lastGear and Has(db.lastGear.mh) then c.lastGear = { mh = db.lastGear.mh, oh = db.lastGear.oh } end
end

-- remember what you wear so empty slots still work
function ns.TrackGear()
  local c = ns.CharRec(); if not c then return end
  local mh, oh = GetInventoryItemID("player", 16), GetInventoryItemID("player", 17)
  if IsPole(mh) then c.pole = mh
  elseif mh then
    -- swapping back fires once per slot: the main hand can land before the off hand does, so
    -- an empty off hand next to a one-hander keeps the off hand we already knew
    if not oh and EquipLoc(mh) ~= "INVTYPE_2HWEAPON" and c.lastGear and c.lastGear.mh == mh then oh = c.lastGear.oh end
    local l = c.lastGear
    -- when it changed: the newer of "what you wore" and "what you put in the slots" wins
    local at = (l and l.mh == mh and l.oh == oh and l.at) or time()
    c.lastGear = { mh = mh, oh = oh, at = at }
  end
end

-- effective set: slots you filled win, otherwise what you last wore
function ns.GearSet()
  local c = ns.CharRec() or { gear = {} }
  local g = c.gear
  local last = c.lastGear or {}
  -- swap back to what you wore right before the pole, unless you set the slots since then
  local mh, oh
  if last.mh and (not g.mh or (last.at or 0) >= (g.at or 0)) then mh, oh = last.mh, last.oh
  else
    mh, oh = g.mh, g.oh
    -- an empty Off hand slot (never filled, or right-click cleared) means "what I wear", not
    -- "nothing": a held-in-off-hand item like Runic Stave was left out of the swap back
    if not oh and last.oh and last.oh ~= mh then oh = last.oh end
  end
  if not mh then mh, oh = last.mh, (g.oh or last.oh) end
  if EquipLoc(mh) == "INVTYPE_2HWEAPON" then oh = nil end
  return mh, oh, c.pole
end

-- what the swap's macro lines equip: the item's ID ("item:2030"), not its name. An item with a random
-- suffix is named "Sturdy Quarterstaff" by its ID but "Sturdy Quarterstaff of the Wolf" in your bags,
-- so equipping by name found nothing and the swap back did nothing. By ID it also works in every game
-- language.
local function EquipName(id)
  return "item:" .. id
end

-- The game won't put an off-hand item on while the two-handed pole is still in your hands, and
-- both lines of the swap run in the same instant. So when the swap (or the fishing key in combat)
-- heads back to weapons, the addon remembers the off hand and puts it on as soon as the main hand
-- has landed (PLAYER_EQUIPMENT_CHANGED below). Weapons can be changed this way in combat too.
function ns.ExpectOffHand()
  if not PoleEquipped() then return end
  local mh, oh = ns.GearSet()
  ns.pendingOH = (mh or oh) and { mh = mh, oh = oh, till = GetTime() + 4 } or nil
  -- the equip event can come while the item is still locked mid-swap: keep trying a few times a second
  if ns.pendingOH and C_Timer then
    local function Try()
      if not ns.pendingOH then return end
      ns.FinishOffHand()
      if ns.pendingOH then C_Timer.After(0.25, Try) end
    end
    C_Timer.After(0.25, Try)
  end
end

-- put an item from a bag slot into an equipment slot (16 main hand, 17 off hand). From a bag slot,
-- not by name: with two of the same weapon, by name can grab the one already in your other hand
local function EquipFromBags(id, invSlot)
  local pick = (C_Container and C_Container.PickupContainerItem) or PickupContainerItem
  if not (pick and EquipCursorItem) then return false, "no pickup function" end
  for bag = 0, LAST_BAG do
    for slot = 1, (NumSlots(bag) or 0) do
      if SlotItemID(bag, slot) == id then
        if ClearCursor then ClearCursor() end
        local ok, err = pcall(function() pick(bag, slot); EquipCursorItem(invSlot) end)
        -- anything still on the cursor (the item was locked mid-swap) goes back to the bag
        if CursorHasItem and CursorHasItem() and ClearCursor then ClearCursor() end
        return true, ok and "the game didn't take it from your bags" or tostring(err)
      end
    end
  end
  return false, "not in your bags"
end

-- after the swap back to weapons: make sure both hands hold what they should. The swap's own lines
-- can miss one: the pole blocks the off hand, and with two of the same weapon both lines can pick
-- the same copy (only one hand gets it)
function ns.FinishOffHand()
  local p = ns.pendingOH
  if not p then return end
  local inMH, inOH = GetInventoryItemID("player", 16), GetInventoryItemID("player", 17)
  local mhOk = not p.mh or inMH == p.mh
  local ohOk = not p.oh or inOH == p.oh
  if mhOk and ohOk then ns.pendingOH = nil; return end
  if GetTime() > p.till then
    ns.pendingOH = nil
    -- still holding the pole: you went fishing, not back to weapons; nothing to report
    if PoleEquipped() then return end
    local which, id = (not mhOk) and "main hand" or "off hand", (not mhOk) and p.mh or p.oh
    say(("Couldn't put %s back in your %s (%s). Please tell us at %s"):format(ItemName(id), which, p.why or "no reason given",
      ForeverArtisan.BUG_URL or "foreverartisan.app/bug"))
    return
  end
  -- the swap's main hand line hasn't landed yet: wait for it
  if inMH and IsPole(inMH) then p.why = "main hand not on yet: still the pole"; return end
  if not mhOk then
    local found, why = EquipFromBags(p.mh, 16)
    if not found and not inMH then
      local equip = (C_Item and C_Item.EquipItemByName) or EquipItemByName
      if equip and inOH ~= p.mh then pcall(equip, p.mh, 16); why = "the game didn't take it" end
    end
    p.why = why
    return
  end
  if inMH and EquipLoc(inMH) == "INVTYPE_2HWEAPON" then p.why = "a two-handed weapon is in your main hand"; return end
  local found, why = EquipFromBags(p.oh, 17)
  if not found then
    -- not in the bags: by name, unless the main hand holds the same item (it would move it)
    if inMH == p.oh then p.why = "the second copy isn't in your bags"; return end
    local equip = (C_Item and C_Item.EquipItemByName) or EquipItemByName
    if not equip then p.why = "no equip function"; return end
    local ok, err = pcall(equip, p.oh, 17)
    why = ok and "the game didn't take it" or tostring(err)
  end
  p.why = why
end

local function WeaponMacro()
  local mh, oh = ns.GearSet()
  local lines = {}
  -- off hand first: equipping it takes the two-handed pole off, so the main hand has a free slot.
  -- (main hand first left the off hand blocked by the pole, so dual-wielders got only one weapon)
  -- two of the same weapon: by name, both lines can pick the same copy, so only the main hand line
  -- runs here and the addon puts the second copy on from your bags (FinishOffHand)
  if oh and oh ~= mh then lines[#lines + 1] = "/equipslot 17 " .. EquipName(oh) end
  if mh then lines[#lines + 1] = "/equipslot 16 " .. EquipName(mh) end
  return table.concat(lines, "\n")
end

function ns.UpdateGear()
  if InCombatLockdown() then ns.gearPending = true; return end
  ns.gearPending = false
  local _, _, pole = ns.GearSet()
  local wm = WeaponMacro()
  local pm = pole and ("/equip " .. EquipName(pole)) or ""
  swap:SetAttribute("weaponmacro", wm)
  swap:SetAttribute("polemacro", pm)
  swap:SetAttribute("macrotext", PoleEquipped() and wm or pm)
  btn:SetAttribute("weaponmacro", wm)
end

function ns.SetGear(slot, id)
  local c = ns.CharRec(); if not c then return end
  if slot == "pole" then c.pole = id else c.gear[slot] = id; c.gear.at = time() end
  ns.UpdateGear()
  if ns.OnChange then ns.OnChange() end
end

local swapOwner = CreateFrame("Frame")
function ns.UpdateSwapKey()
  if InCombatLockdown() then return end
  ClearOverrideBindings(swapOwner)
  local k = db.settings.swapKey
  if k and k ~= "" then SetOverrideBindingClick(swapOwner, true, k, "ForeverArtisanFishingSwapButton", "LeftButton") end
end

---------------------------------------------------------------- key assignment
-- One key per job. Setting a key that another ForeverArtisan Fishing job uses moves it here.
local KEY_JOBS = { key = "Fishing key", reelKey = "Reel-in key", swapKey = "Swap key" }
local function KeyLabel(k)
  if not k or k == "" then return "none" end
  return (GetBindingText and GetBindingText(k, "KEY_")) or k
end
ns.KeyLabel = KeyLabel

function ns.SetKey(field, key)
  if InCombatLockdown() then say("Can't change keys in combat."); return end
  key = (key and key ~= "") and key:upper() or ""
  if key == "OFF" or key == "NONE" then key = "" end
  local s = db.settings
  if key ~= "" then
    if field == "reelKey" and key == s.key then
      -- reel on the fishing key = the "same key reels in" option
      s.reelKey, s.reelSameKey = "", true
      say(("Reel-in key: %s, same as your fishing key. Cast, then press it again on the splash. If it doesn't catch, rest your mouse on the bobber first."):format(KeyLabel(key)))
      UpdateMode(); ns.UpdateEnv(); if ns.OnChange then ns.OnChange() end
      return
    end
    for other, label in pairs(KEY_JOBS) do
      if other ~= field and s[other] == key then
        s[other] = ""
        say(("%s was also %s. Cleared it there."):format(label, KeyLabel(key)))
      end
    end
  end
  s[field] = key
  -- Clear on the reel-in row also turns off "same key reels in", so Clear clears what the row shows
  if field == "reelKey" and key == "" then s.reelSameKey = false end
  if key == "SPACE" and field ~= "swapKey" then
    say("Heads up: Space won't jump while your fishing pole is equipped. It goes back to jumping when the pole comes off.")
  end
  say(("%s: %s"):format(KEY_JOBS[field], KeyLabel(key)))
  UpdateMode(); ns.UpdateSwapKey(); ns.UpdateEnv()
  if ns.OnChange then ns.OnChange() end
end

-- what a key does right now (for the status line)
function ns.KeyNow()
  local s = db.settings
  if not PoleEquipped() then return "pole off: your keys work normally" end
  if InCombatLockdown() then return "in combat: fishing key equips weapons" end
  if channeling and s.reelSameKey then
    local m = ns.ReelMode()
    return m == "target" and "bobber out: fishing key reels in"
      or m == "recast" and "bobber out of reach: fishing key casts again"
      or "bobber out: point at the bobber and press your fishing key"
  end
  return "ready: fishing key casts (or puts a lure on first)"
end

---------------------------------------------------------------- catch log
-- Forever uses the modern profession API, so try several sources and remember which worked.
local FISHING_SKILL_LINE = 356
local skillSource = "none"

local function IsFishingName(n) return n and (n == FISHING or n == "Fishing") end

local CharSkill = ns.CharRec

local FishingSkillLive
local noFishing = false -- the game's profession list loaded and Fishing isn't on it
local function FishingSkill()
  local r, m, mx = FishingSkillLive()
  local c = CharSkill()
  if r and skillSource ~= "chat" and c then c.r = r; if mx and mx > 0 then c.max = mx end end
  return r, m, mx or (c and c.max)
end
ns.SkillRankNow = function()
  local ok, r = pcall(FishingSkill)
  if ok and r then return r end
  local c = CharSkill()
  return c and c.r or nil
end
function ns.FishingNotLearned() return noFishing end
-- Core's gear reminders ask here when the profession list can't say (this reads chat too)
if ForeverArtisan then
  ForeverArtisan.SkillFrom = ForeverArtisan.SkillFrom or {}
  ForeverArtisan.SkillFrom.Fishing = function() return (FishingSkill()) end
end
FishingSkillLive = function()
  noFishing = false
  local listed = false
  -- 1) modern: GetProfessions() -> fishing slot -> GetProfessionInfo
  if GetProfessions and GetProfessionInfo then
    local ok, p1, p2, arch, fish, cook = pcall(GetProfessions)
    listed = ok and (p1 or p2 or arch or fish or cook) and true or false
    if ok then
      for _, idx in pairs({ fish, p1, p2, cook, arch }) do -- pairs: a profession you lack is nil, and ipairs would stop there
        if idx then
          local name, _, rank, maxr, _, _, line, mod = GetProfessionInfo(idx)
          if rank and (line == FISHING_SKILL_LINE or IsFishingName(name)) then
            skillSource = "GetProfessionInfo"; return rank, mod, maxr
          end
        end
      end
    end
  end
  -- 2) modern: C_TradeSkillUI by skill line id
  -- (not while the window shows someone else's profession: that would be their skill, 0.9.51)
  if C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoBySkillLineID
    and not (ForeverArtisan.OthersTradeSkill and ForeverArtisan.OthersTradeSkill()) then
    local ok, info = pcall(C_TradeSkillUI.GetProfessionInfoBySkillLineID, FISHING_SKILL_LINE)
    if ok and type(info) == "table" and (info.skillLevel or 0) > 0 then
      skillSource = "C_TradeSkillUI"; return info.skillLevel, info.skillModifier, info.maxSkillLevel
    end
  end
  -- 3) classic: skill lines
  if GetNumSkillLines and GetSkillLineInfo then
    for i = 1, GetNumSkillLines() do
      local name, header, _, rank, _, mod, maxr = GetSkillLineInfo(i)
      if not header and IsFishingName(name) and rank then
        skillSource = "GetSkillLineInfo"; return rank, mod, maxr
      end
    end
  end
  -- 4) last value seen in chat ("Your skill in Fishing has increased to N."), this character only
  local c = CharSkill()
  if c and c.r then skillSource = "chat"; return c.r, nil, c.max end
  -- the profession list loaded (this character has at least one) and none of it is Fishing
  if listed then noFishing = true end
end

local function Where()
  local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  local x, y
  if mapID then
    local pos = C_Map.GetPlayerMapPosition(mapID, "player")
    if pos then x, y = pos:GetXY() end
  end
  local zone = GetRealZoneText() or GetZoneText() or "?"
  local sub = GetSubZoneText() or ""
  if sub == "" then sub = zone end
  return zone, sub, mapID, x and math.floor(x * 1000 + 0.5) / 10, y and math.floor(y * 1000 + 0.5) / 10
end

local function ZoneRec()
  local zone, sub, mapID = Where()
  local key = zone .. " / " .. sub
  local z = db.zones[key]
  if not z then
    z = { zone = zone, sub = sub, mapID = mapID, casts = 0, catches = 0, escaped = 0, items = {} }
    db.zones[key] = z
  end
  return z, key
end

local function Today() return date("%Y-%m-%d") end

-- what's in the loot window: { { id, n, name, quality, link } }, or empty when auto loot already took it
local function SlotItems()
  local out = {}
  local ok, num = pcall(GetNumLootItems)
  for i = 1, (ok and tonumber(num)) or 0 do
    local okL, link = pcall(GetLootSlotLink, i)
    if okL and type(link) == "string" and not (ForeverArtisan.IsSecret and ForeverArtisan.IsSecret(link)) then
      local id = tonumber(link:match("item:(%d+)"))
      if id then
        local _, name, qty, _, quality = GetLootSlotInfo(i)
        out[#out + 1] = { id = id, n = qty or 1, name = name, q = quality, link = link }
      end
    end
  end
  return out
end

-- items: from the loot window, or one "You receive loot" line when auto loot skipped the window
local function LogCatch(items, fromChat)
  local now = GetTime()
  if now - lastLootAt < 1 then return end
  items = items or SlotItems()
  if #items == 0 then return end
  lastLootAt, castAt = now, nil
  local zone, sub, mapID, x, y = Where()
  local z, zkey = ZoneRec()
  local rank, mod = FishingSkill()
  local lure = LureLeft() > 0 and 1 or 0
  local h, m = GetGameTime()
  local entry = { d = Today(), t = time(), zone = zone, sub = sub, mapID = mapID, x = x, y = y,
                  skill = rank, mod = mod, lure = lure, gt = ("%02d:%02d"):format(h, m), items = {} }
  local got = {}
  for _, li in ipairs(items) do
    local id, name, qty, quality, link = li.id, li.name, li.n or 1, li.q, li.link
    do
      entry.items[#entry.items + 1] = { id = id, n = qty }
      local it = z.items[id]
      if not it then it = { name = name, q = quality, n = 0, hauls = 0 }; z.items[id] = it end
      it.n = it.n + qty
      it.hauls = it.hauls + 1
      it.name = name or it.name
      it.lastSeen = Today()
      if rank then
        it.minSkill = math.min(it.minSkill or rank, rank)
      end
      got[#got + 1] = (qty > 1 and (qty .. "x ") or "") .. (link or name)
    end
  end
  if #entry.items == 0 then return end
  z.catches = z.catches + 1
  z.lastSeen = Today()
  if ns.CastResult then ns.CastResult(zkey, false) end
  -- only a catch read from chat takes more chat lines; the loot window already listed everything
  lastEntry, lastEntryAt = fromChat and { entry = entry, z = z } or nil, now
  local raw = db.raw
  raw[#raw + 1] = entry
  -- trim the oldest 10% at once instead of shifting the whole log on every catch
  if #raw > RAW_CAP then
    local n, drop = #raw, math.floor(RAW_CAP / 10)
    for i = 1, n - drop do raw[i] = raw[i + drop] end
    for i = n - drop + 1, n do raw[i] = nil end
  end
  if db.settings.verbose then say("Caught " .. table.concat(got, ", ")) end
  if ns.OnCatch then ns.OnCatch(entry) end
  if ns.OnDerbyCatch then ns.OnDerbyCatch(entry) end
  if ns.OnChange then ns.OnChange() end
end

-- Auto loot on Forever can skip the loot window entirely: then the catch comes from the
-- "You receive loot" line right after a Fishing cast. A second line a moment later (a fish and a
-- chest, say) joins the same catch.
local function OnChatLoot(msg, guid)
  local li = ForeverArtisan.ParseSelfLoot and ForeverArtisan.ParseSelfLoot(msg, guid)
  if not li then return end
  local now = GetTime()
  -- still fishing, or the cast just ended (the loot line comes right after): a mob's loot later isn't a fish
  if castAt and now - castAt < 30 and (channeling or now - channelStopAt < 3) then
    LogCatch({ { id = li.id, n = li.qty, name = li.name, link = li.link } }, true)
  elseif lastEntry and now - lastEntryAt < 2 then
    lastEntryAt = now
    lastEntry.entry.items[#lastEntry.entry.items + 1] = { id = li.id, n = li.qty }
    local it = lastEntry.z.items[li.id]
    if not it then it = { name = li.name, n = 0, hauls = 0 }; lastEntry.z.items[li.id] = it end
    it.n, it.hauls, it.name, it.lastSeen = it.n + li.qty, it.hauls + 1, li.name or it.name, Today()
    if ns.OnCatch then ns.OnCatch({ items = { { id = li.id, n = li.qty } } }) end
    if ns.OnChange then ns.OnChange() end
  end
end

---------------------------------------------------------------- pole durability
-- A broken pole (0 durability) still looks equipped, but the game says
-- "Must have a Fishing Pole equipped". Say what's really wrong instead.
local lastPoleWarn, poleWarnedLow = -100, false
local function CheckPole(fromError)
  if not PoleEquipped() or not GetInventoryItemDurability then return end
  local cur, max = GetInventoryItemDurability(16)
  if not cur or not max or max == 0 then return end
  if cur == 0 then
    if fromError or GetTime() - lastPoleWarn > 30 then
      lastPoleWarn = GetTime()
      say("|cffff4040Your fishing pole is broken (0 durability).|r Repair it at any vendor with a Repair option. That's why the game says a pole isn't equipped.")
      pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959)
    end
  elseif cur / max <= 0.2 then
    if not poleWarnedLow then
      poleWarnedLow = true
      say(("|cffffff00Your fishing pole is almost broken (%d/%d durability).|r Repair it soon."):format(cur, max))
    end
  else
    poleWarnedLow = false
  end
end
ns.CheckPole = CheckPole

---------------------------------------------------------------- events
local ev = CreateFrame("Frame")
local function Reg(e) pcall(ev.RegisterEvent, ev, e) end
-- spell events for the player only, not for every party member and target
local function RegPlayer(e)
  if ev.RegisterUnitEvent and pcall(ev.RegisterUnitEvent, ev, e, "player") then return end
  Reg(e)
end
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "PLAYER_EQUIPMENT_CHANGED",
  "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "LOOT_OPENED",
  "UI_ERROR_MESSAGE", "UI_INFO_MESSAGE", "CHAT_MSG_SKILL", "GET_ITEM_INFO_RECEIVED",
  "PLAYER_LOGOUT", "BAG_UPDATE_DELAYED",
  "PLAYER_SOFT_INTERACT_CHANGED", "LOOT_CLOSED", "UPDATE_INVENTORY_DURABILITY", "UPDATE_BINDINGS", "CHAT_MSG_LOOT" }) do Reg(e) end
for _, e in ipairs({ "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP" }) do RegPlayer(e) end

local FISH_AWAY = ERR_FISH_ESCAPED or "Fish escaped!"
local ESCAPED = { [FISH_AWAY] = true, [ERR_FISH_NOT_HOOKED or "No fish are hooked."] = true }

ev:SetScript("OnEvent", function(_, e, a1, a2, a3, ...)
  if e == "ADDON_LOADED" and a1 == ADDON then
    ForeverArtisan.Migrate("ForeverArtisanFishingDB", "MatsFishDB")
    ForeverArtisanFishingDB = ForeverArtisanFishingDB or {}
    db = ForeverArtisanFishingDB
    db.version = ForeverArtisan.Version()
    db.settings = db.settings or {}
    local s = db.settings
    if s.autoLure == nil then s.autoLure = true end
    if s.key == nil then s.key = "BUTTON3" end
    if s.verbose == nil then s.verbose = false end
    if s.hud == nil then s.hud = true end
    if s.swapKey == nil then s.swapKey = "" end
    if s.reelSameKey == nil then s.reelSameKey = true end
    if s.reelKey == nil then s.reelKey = "" end
    -- the old "Boost splash sound" checkbox becomes Loud
    if s.splash == nil then s.splash = s.soundBoost and "loud" or "off" end
    s.soundBoost = nil
    -- older versions let two jobs share one key; keep the first, clear the rest
    local seenKey = {}
    for _, f in ipairs({ "key", "swapKey", "reelKey" }) do
      local k = s[f]
      if k and k ~= "" then
        if seenKey[k] then s[f] = "" else seenKey[k] = true end
      end
    end
    db.goals = db.goals or {}
    db.skillLog = db.skillLog or {}
    db.zones = db.zones or {}
    db.raw = db.raw or {}
  elseif not db then
    return
  elseif e == "BAG_UPDATE_DELAYED" then
    ns.InvalidateLure()
  elseif e == "PLAYER_EQUIPMENT_CHANGED" and a1 and a1 ~= 16 and a1 ~= 17 and a1 ~= 18 then
    -- fires once per slot on a gear swap; only the weapon slots matter here
    return
  elseif e == "PLAYER_ENTERING_WORLD" or e == "PLAYER_EQUIPMENT_CHANGED" or e == "PLAYER_REGEN_ENABLED" then
    if e == "PLAYER_EQUIPMENT_CHANGED" then ns.TrackGear(); CheckPole(); ns.FinishOffHand() end
    if e == "PLAYER_ENTERING_WORLD" then
      local c = ns.CharRec()
      if c and not c.adopted then ns.AdoptOldGear(c); c.adopted = true end
      ns.TrackGear() -- a pole or weapons you log in wearing count as "last worn"
    end
    if e ~= "PLAYER_REGEN_ENABLED" then ns.UpdateEnv() end
    -- at login the pole may not read as equipped yet: try again once gear has loaded
    if e == "PLAYER_ENTERING_WORLD" and C_Timer then
      C_Timer.After(3, function() if ns.EnvMissing() and not InCombatLockdown() then ns.UpdateEnv() end end)
      -- the off hand (and sometimes the main hand) isn't readable right at login: note them again
      C_Timer.After(3, function() ns.TrackGear(); if not InCombatLockdown() then ns.UpdateGear() end end)
    end
    if e ~= "PLAYER_REGEN_ENABLED" or pendingMode then UpdateMode() end
    if e ~= "PLAYER_REGEN_ENABLED" then UpdateModeSoon() end
    if e ~= "PLAYER_REGEN_ENABLED" or ns.gearPending then ns.UpdateGear() end
    if e == "PLAYER_ENTERING_WORLD" then ns.UpdateSwapKey() end
    -- only nag about the key once you're actually holding a pole (once per session)
    if e ~= "PLAYER_REGEN_ENABLED" and (db.settings.key or "") == "" and not ns.warnedNoKey and PoleEquipped() then
      ns.warnedNoKey = true
      say("No fishing key set. Type /fa fish and click Fishing key, or /fa fish key SPACE.")
    end
    if ns.OnChange then ns.OnChange() end
  elseif e == "UPDATE_BINDINGS" then
    -- the game reloaded key bindings; put the fishing key back if the pole is on and it was lost
    -- (our own rebind fires this too, so only act when the key is actually gone)
    if not InCombatLockdown() and not channeling and PoleEquipped() and not KeyActive() then UpdateModeSoon() end
  elseif e == "PLAYER_REGEN_DISABLED" then
    -- still allowed to rebind here: make sure the fishing key isn't stuck on "reel in"
    channeling = false
    UpdateMode()
  elseif e == "PLAYER_LOGOUT" then
    RestoreEnv()
  elseif (e == "UNIT_SPELLCAST_CHANNEL_START" or e == "UNIT_SPELLCAST_CHANNEL_STOP") and a1 == "player" then
    if FISHING_IDS[a3] or SpellName(a3) == FISHING then
      if e == "UNIT_SPELLCAST_CHANNEL_START" then
        if not channeling then StartChannel() end
      else
        channelStopAt = GetTime()
        StopChannel()
      end
    end
  elseif e == "PLAYER_SOFT_INTERACT_CHANGED" then
    if channeling and a2 and a2 ~= "" and not softSeen and SoftIsBobber(a2) then
      softSeen = true
      local d = Diag(); d.softHits = (d.softHits or 0) + 1; d.lastSoft = tostring(a2):match("^(%a+)") or "?"
      UpdateMode()
    end
  elseif e == "LOOT_CLOSED" then
    StopChannel()
  elseif e == "GET_ITEM_INFO_RECEIVED" then
    -- a name we were waiting for: redraw once (fires for every item the game loads, so only ours)
    if a1 and namePending[a1] then
      namePending[a1] = nil
      if not ns.nameRedraw and C_Timer then
        ns.nameRedraw = true
        C_Timer.After(0.2, function() ns.nameRedraw = nil; if ns.OnChange then ns.OnChange() end end)
      end
    end
    -- fires for every item the game loads (Auction House, vendors): only our gear matters
    local mh, oh, pole = ns.GearSet()
    if a1 and (a1 == mh or a1 == oh or a1 == pole) then ns.UpdateGear() end
  elseif e == "LOOT_OPENED" then
    if IsFishingLoot and IsFishingLoot() then LogCatch() end
  elseif e == "CHAT_MSG_LOOT" then
    OnChatLoot(a1, (select(9, ...)))
  elseif e == "UNIT_SPELLCAST_SUCCEEDED" and a1 == "player" then
    if FISHING_IDS[a3] or SpellName(a3) == FISHING then
      local z = ZoneRec(); z.casts = z.casts + 1
      castAt = GetTime()
      if not channeling then StartChannel() end
    end
  elseif e == "CHAT_MSG_SKILL" then
    if type(a1) == "string" and (a1:find(FISHING, 1, true) or a1:find("Fishing", 1, true)) then
      local n = tonumber(a1:match("(%d+)"))
      if n then
        local c = CharSkill(); if c then c.r = n end
        if ns.OnSkillUp then ns.OnSkillUp(n) end
        if ns.OnChange then ns.OnChange() end
      end
    end
  elseif e == "UPDATE_INVENTORY_DURABILITY" then
    CheckPole()
  elseif e == "UI_ERROR_MESSAGE" or e == "UI_INFO_MESSAGE" then
    local msg = type(a2) == "string" and a2 or a1
    if ESCAPED[msg] then
      local z, zkey = ZoneRec(); z.escaped = z.escaped + 1; castAt = nil
      -- only a fish that got away counts toward the warning, not a click before the bite
      if msg == FISH_AWAY and ns.CastResult then ns.CastResult(zkey, true) end
    end
    if type(msg) == "string" and msg:lower():find("fishing pole") then CheckPole(true) end
  end
end)

---------------------------------------------------------------- slash
local function ZoneReport(z, limit)
  local list = {}
  for id, it in pairs(z.items) do list[#list + 1] = { id = id, it = it } end
  table.sort(list, function(a, b) return a.it.hauls > b.it.hauls end)
  local c = math.max(z.catches, 1)
  say(("%s: %d catches, %d casts, %d got away"):format(z.sub, z.catches, z.casts, z.escaped))
  for i = 1, math.min(limit or 99, #list) do
    local it = list[i].it
    say(("  %s  %d%%  (%d total%s)"):format(it.name or list[i].id, math.floor(it.hauls * 100 / c + 0.5), it.n,
      it.minSkill and (", seen at skill " .. it.minSkill) or ""))
  end
end

SLASH_FAFISH1 = "/fafish"
SlashCmdList.FAFISH = function(msg)
  local cmd, rest = (msg or ""):match("^(%S*)%s*(.-)$")
  cmd = cmd:lower()
  local s = db.settings
  if cmd == "key" or cmd == "reelkey" or cmd == "swapkey" then
    local field = (cmd == "key" and "key") or (cmd == "reelkey" and "reelKey") or "swapKey"
    if rest == "" then
      say(("%s: %s. Examples: /fa fish %s SPACE, /fa fish %s BUTTON3 (middle mouse), /fa fish %s F, or off."):format(
        KEY_JOBS[field], KeyLabel(s[field]), cmd, cmd, cmd))
    else
      ns.SetKey(field, rest:gsub("%s+", ""))
    end
  elseif cmd == "lure" then
    if rest == "" or rest:lower() == "best" then s.lure = nil; say("Using the best lure in your bags.")
    elseif rest:lower() == "off" then s.autoLure = false; say("Auto-lure off.")
    elseif rest:lower() == "on" then s.autoLure = true; say("Auto-lure on.")
    else s.lure = rest; s.autoLure = true; say("Preferring " .. rest .. " when you have it.") end
  elseif cmd == "zone" then
    local z = ZoneRec(); ZoneReport(z)
  elseif cmd == "zones" then
    for _, z in pairs(db.zones) do if z.catches > 0 then say(("%s / %s: %d catches"):format(z.zone, z.sub, z.catches)) end end
  elseif cmd == "verbose" then
    s.verbose = not s.verbose; say("Catch messages " .. (s.verbose and "on" or "off") .. ".")
  elseif cmd == "minimap" and ns.MinimapCommand then
    ns.MinimapCommand(rest)
  elseif cmd == "hud" then
    s.hud = not s.hud; if ns.OnChange then ns.OnChange() end; say("Lure timer " .. (s.hud and "shown" or "hidden") .. ".")
  elseif cmd == "goal" and ns.AddGoalByName then
    local n, name = rest:match("^(%d+)%s+(.+)$")
    if n then ns.AddGoalByName(name, tonumber(n)) else say("Usage: /fa fish goal 20 Raw Mithril Head Trout") end
  elseif cmd == "derby" and ns.DerbyStatus then
    local st, sec = ns.DerbyStatus()
    say(st == "live" and ("Derby is LIVE, ends in " .. ns.DerbyClock(sec) .. ".")
      -- where the time came from, like the Derby tab says
      or ("Next derby: " .. ns.DerbyWhen() .. ", in " .. ns.DerbyClock(sec) .. ", "
        .. ((ns.derby and ns.derby.source == "calendar") and "from the in-game calendar."
          or "estimated (Sunday 2 PM server time). It isn't in the in-game calendar yet.")))
  elseif cmd == "padsnap" then
    -- hidden: save every controller-related setting, addon and frame, to find what the
    -- "Enable Gamepad UI (Alpha)" checkbox changes. Run once with it on and once off, then /reload.
    local label = (rest ~= "" and rest:lower()) or "snap"
    local snap = { cvars = {}, addons = {}, frames = {}, t = time and time() }
    local list = ConsoleGetAllCommands and ConsoleGetAllCommands()
    for _, c in ipairs(list or {}) do
      local n = c.command and c.command:lower() or ""
      if n ~= "" then  -- every setting: the checkbox may not have "gamepad" in its name
        local ok, v = pcall(GetCVar, c.command)
        snap.cvars[c.command] = ok and tostring(v) or "?"
      end
    end
    local NumAddOns = (C_AddOns and C_AddOns.GetNumAddOns) or GetNumAddOns
    local Info = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    local Loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    for i = 1, (NumAddOns and NumAddOns() or 0) do
      local name = Info(i)
      if type(name) == "string" and (name:lower():find("gamepad") or name:lower():find("navig")) then
        snap.addons[name] = Loaded(name) and "loaded" or "not loaded"
      end
    end
    for k, v in pairs(_G) do
      if type(k) == "string" and type(v) == "table" and (k:lower():find("gamepad") or k:find("SmartNav"))
         and type(v.IsShown) == "function" then
        local ok, shown = pcall(v.IsShown, v)
        if ok then snap.frames[k] = shown and "shown" or "hidden" end
      end
    end
    db.padSnap = db.padSnap or {}
    db.padSnap[label] = snap
    local nc, na, nf = 0, 0, 0
    for _ in pairs(snap.cvars) do nc = nc + 1 end
    for _ in pairs(snap.addons) do na = na + 1 end
    for _ in pairs(snap.frames) do nf = nf + 1 end
    say(("Saved snapshot \"%s\": %d settings, %d addons, %d frames. /reload so it's written to disk."):format(label, nc, na, nf))
  elseif cmd == "marker" and ns.CalibrateMarker then
    if rest == "off" or rest == "on" then
      s.showMarker = (rest == "on"); if ns.UpdateMarker then ns.UpdateMarker() end
      say("Cast marker " .. rest .. ".")
    elseif rest == "add" then
      ns.CalibrateMarker(true)
    elseif rest == "test" then
      ns.TestMarker()
    elseif rest == "status" then
      ns.MarkerStatus()
    else
      ns.CalibrateMarker()
    end
  elseif cmd == "snap" and ns.SnapCamera then
    ns.SnapCamera()
  elseif cmd == "goals" and rest == "reset" and ns.ResetGoalProgress then
    ns.ResetGoalProgress()
  elseif cmd == "reset" and rest == "confirm" then
    db.zones, db.raw = {}, {}; say("Catch log cleared.")
  elseif cmd == "" and ns.ToggleUI then
    ns.ToggleUI()
  else
    local id, bonus = PickLure()
    local left = LureLeft()
    local rank, mod = FishingSkill()
    say(("Pole: %s | Lure on pole: %s | Best in bags: %s | Skill: %s | Key: %s | Auto-lure: %s"):format(
      PoleEquipped() and "yes" or "no",
      left > 0 and (math.floor(left / 60) .. "m " .. math.floor(left % 60) .. "s") or "none",
      id and (ItemName(id) .. " (+" .. bonus .. ")") or "none",
      rank and (rank .. (mod and mod > 0 and (" +" .. mod) or "") .. " via " .. skillSource) or "? (no source)",
      (s.key and s.key ~= "") and (s.key .. (PoleEquipped() and (KeyActive() and " (active)" or " (not active yet, fixing in 2s)") or " (waits for pole)")) or "off",
      s.autoLure and "on" or "off"))
    local z = db.zones[select(2, ZoneRec())]
    if z and z.catches > 0 then ZoneReport(z, 5) end
    say("Commands: /fa fish (window), key||reelkey||swapkey <KEY||off>, lure <best||name||on||off>, goal <amount> <item name>, zone, zones, verbose, hud, minimap [angle||reset], goals reset, derby, marker [add||on||off||test||status], snap, reset confirm, help")
  end
end

---------------------------------------------------------------- shared with UI.lua
-- every lure in your bags: { {id=, bonus=, count=}, ... } sorted by bonus
local function BagLures()
  local seen, list = {}, {}
  local skill = SkillNow()
  for bag = 0, LAST_BAG do
    for slot = 1, (NumSlots(bag) or 0) do
      local id = SlotItemID(bag, slot)
      if id and not seen[id] then
        local b = LureBonus(id, bag, slot)
        if b then
          seen[id] = true
          local req = LureReq(id, bag, slot)
          list[#list + 1] = { id = id, bonus = b, count = ItemCount(id), req = req, usable = Usable(req, skill) }
        end
      end
    end
  end
  -- the ones you can use first, biggest bonus first
  table.sort(list, function(a, b)
    if a.usable ~= b.usable then return a.usable end
    if a.bonus ~= b.bonus then return a.bonus > b.bonus end
    return a.id < b.id
  end)
  return list
end

ns.DB = function() return db end
-- the lure bar and window ask often; the bags only change on BAG_UPDATE_DELAYED, so remember the pick until then
local lurePick, lurePicked
function ns.InvalidateLure() lurePicked = false end
local function CachedPickLure()
  local skill = SkillNow()
  if not lurePicked or lurePick.skill ~= skill then lurePick = { PickLure() }; lurePick.skill = skill; lurePicked = true end
  return lurePick[1], lurePick[2]
end
ns.say, ns.PickLure, ns.BagLures, ns.LureLeft = say, CachedPickLure, BagLures, LureLeft
ns.PoleEquipped, ns.FishingSkill, ns.Where, ns.ItemName = PoleEquipped, FishingSkill, Where, ItemName
ns.UpdateMode, ns.ZoneRec, ns.Today = UpdateMode, ZoneRec, Today
ns.SkillSource = function() return skillSource end
ns.ResetLog = function() db.zones, db.raw = {}, {}; if ns.OnChange then ns.OnChange() end end

-- hidden values: skip events that carry them, and drop their errors quietly (Core UI.lua)
ForeverArtisan.GuardEvents(ev)
