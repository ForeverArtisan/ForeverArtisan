-- ForeverArtisan smoke test: loads every module with a stubbed WoW API and exercises the main paths.
-- run from the repo:  lua5.1 tools/tests/suite.lua .     (needs Lua 5.1; ends with "SUITE OK")
io.stdout:setvbuf("no")
-- smoke test: load the whole ForeverArtisan suite with stubbed WoW API
local ROOT = arg[1]
date=os.date tinsert=table.insert wipe=function(t) for k in pairs(t) do t[k]=nil end return t end
strtrim=function(s) return (s:gsub("^%s+",""):gsub("%s+$","")) end
local frames, noop = {}, function() end
local fonts = {} -- every font string (and texture) made, for tests that check page text
local function obj()
  local o={scripts={},attrs={},_w=470,_h=578}
  return setmetatable(o,{__index=function(t,k)
    if k=="SetScript" then return function(s,n,fn) s.scripts[n]=fn end end
    if k=="HookScript" then return function(s,n,fn) s.scripts[n]=fn end end
    if k=="GetScript" then return function(s,n) return s.scripts[n] end end
    if k=="SetAttribute" then return function(s,a,v) s.attrs[a]=v end end
    if k=="CreateFontString" or k=="CreateTexture" or k=="CreateLine" then return function() local x=obj(); fonts[#fonts+1]=x; return x end end
    if k=="SetText" then return function(s,v) s._text=v end end
    if k=="GetText" then return function(s) return s._text end end
    if k=="GetParent" then return function(s) return rawget(s,"_parent") end end
    if k=="GetPoint" then return function() return "CENTER",nil,"CENTER",0,0 end end
    if k=="IsShown" or k=="IsVisible" then return function(s) return s._shown end end
    if k=="Show" then return function(s) s._shown=true end end
    if k=="Hide" then return function(s) s._shown=false end end
    if k=="SetShown" then return function(s,v) s._shown=v and true or false end end
    if k=="GetChecked" or k=="HasFocus" then return function() return false end end
    if k=="SetSize" then return function(s,w,h) s._w, s._h = w, h end end
    if k=="SetFrameStrata" then return function(s,v) s._strata=v end end
    if k=="SetToplevel" then return function(s,v) s._top=v end end
    if k=="SetDesaturated" then return function(s,v) s._desat=v end end
    if k=="Raise" then return function(s) s._raised=(rawget(s,"_raised") or 0)+1 end end
    if k=="SetWidth" then return function(s,w) s._w=w end end
    if k=="GetWidth" then return function(s) return s._w end end
    if k=="GetHeight" then return function(s) return s._h end end
    if k=="GetCenter" then return function() return 100,100 end end
    if k=="GetChildren" then return function() end end
    if k=="GetNumPoints" or k=="GetFrameLevel" or k=="NumLines" then return function() return 0 end end
    if k=="GetItem" then return function() return nil end end
    if type(k)=="string" and k:match("^%l") then return nil end
    return noop end})
end
local U; U=setmetatable({},{__index=function() return U end,__call=function() return nil end})
CreateFrame=function(kind,name,parent) local f=obj(); f._parent=parent; frames[#frames+1]=f; if name then _G[name]=f end; return f end
UIParent=obj(); WorldFrame=obj(); GameTooltip=obj(); ItemRefTooltip=obj(); Minimap=obj(); UISpecialFrames={}
local chat={}
DEFAULT_CHAT_FRAME={AddMessage=function(_,m) chat[#chat+1]=m; print("CHAT:",(tostring(m):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""))) end}
print=print
SlashCmdList={}
InCombatLockdown=function() return false end GetTime=function() return 1000 end
-- the clock runs as if it were two days before launch (Nov 4, 2026), so the pre-launch tests still pass after it
local SUITE_SHIFT=math.max(0, os.time()-(1793750400-2*86400))
time=function(t) if t then return os.time(t) end return os.time()-SUITE_SHIFT end
UnitName=function() return "Tester" end UnitFactionGroup=function() return "Horde" end UnitLevel=function() return 20 end
UnitExists=function() return false end UnitGUID=function() return nil end
GetRealZoneText=function() return "Desolace" end GetSubZoneText=function() return "Shadowprey Village" end GetZoneText=GetRealZoneText GetMinimapZoneText=GetSubZoneText
C_Map={GetBestMapForUnit=function() return 1443 end, GetPlayerMapPosition=function() return {GetXY=function() return .2,.7 end} end, GetMapInfo=function() return {name="Desolace"} end}
C_Timer={After=noop, NewTicker=function() return {Cancel=noop} end}
GetProfessions=function() return 1,2,3,4,5,6,7,8 end
GetProfessionInfo=function(i) local t={[1]={"Herbalism",182},[2]={"Mining",186},[3]={"Skinning",393},[4]={"Fishing",356},[5]={"Cooking",185},[6]={"First Aid",129},[7]={"Alchemy",171},[8]={"Leatherworking",165}} local e=t[i] return e[1],1,150,225,0,0,e[2],0 end
GetCVar=function() return "1" end SetCVar=noop GetCVarBool=function() return true end
ClearOverrideBindings=noop SetOverrideBindingClick=noop SetOverrideBinding=noop RegisterStateDriver=noop GetBindingText=function(k) return k end
GetInventoryItemID=function() return nil end GetWeaponEnchantInfo=function() return false end
COUNTS={} NAMES={}
GetItemInfo=function(id) return NAMES[id] end GetItemIcon=function() return 1 end GetItemCount=function(id) return COUNTS[id] or 0 end
ITEM_QUALITY_COLORS={} PlaySound=noop IsAltKeyDown=noop IsControlKeyDown=noop IsShiftKeyDown=noop GetCursorInfo=noop ClearCursor=noop
GetNumLootItems=function() return 0 end
C_DateAndTime={GetCurrentCalendarTime=function() return {year=2026,month=9,monthDay=27,hour=12,minute=30,weekday=1} end}
C_Calendar={OpenCalendar=noop, GetMonthInfo=function() return {numDays=30,month=9,year=2026} end, GetNumDayEvents=function() return 0 end}
GetCameraZoom=function() return 8 end SaveView=noop SetView=noop GetCursorPosition=function() return 0,0 end
ReloadUI=noop HideUIPanel=noop
GetContainerNumSlots=function(b) return TEST_BAGS and TEST_BAGS[b] and #TEST_BAGS[b] or 0 end GetContainerItemID=function(b,sl) return TEST_BAGS and TEST_BAGS[b] and TEST_BAGS[b][sl] end GetContainerItemLink=noop GetContainerItemInfo=noop
GetGameTime=function() return 12,0 end
GetBuildInfo=function() return "1.16.0","16001","Sep 1 2026",11601 end
GetLocale=function() return "enUS" end GetRealmName=function() return "Beta" end UnitClass=function() return "Druid","DRUID" end UnitRace=function() return "Tauren","Tauren" end GetMoney=function() return 0 end
-- addon list
local ADDONS={"ForeverArtisan_Core","ForeverArtisan_Contacts","ForeverArtisan_Fishing","ForeverArtisan_Cooking","ForeverArtisan_Herbalism","ForeverArtisan_Mining","ForeverArtisan_Skinning","ForeverArtisan_FirstAid","ForeverArtisan_Alchemy","ForeverArtisan_Leatherworking","ForeverArtisan_Blacksmithing","ForeverArtisan_Tailoring","ForeverArtisan_Engineering","ForeverArtisan_Enchanting","ForeverArtisan_Camping"}
local META={}
C_AddOns={GetNumAddOns=function() return #ADDONS end,
  GetAddOnInfo=function(i) local n=type(i)=="number" and ADDONS[i] or i; return n, "ForeverArtisan: "..n:gsub("ForeverArtisan_",""), "notes", true, nil end,
  IsAddOnLoaded=function() return true end, GetAddOnMetadata=function(n,f) return META[n] and META[n][f] end,
  EnableAddOn=noop, DisableAddOn=noop, GetAddOnEnableState=function() return 2 end}
-- Old SavedVariables present -> migration test
MatsledgerSettings={tooltips=false, minimapAngle=200}
MatsFishDB={settings={key="SPACE"}, zones={}, goals={{id=8365,want=7}}}
ForeverArtisanLoggerDB={entries={
 ["vendor:2394"]={kind="vendor",name="Mallen Swain",title="Tailoring Supplies",zone="Hillsbrad Foothills",subzone="Tarren Mill",mapID=1424,x=62.1,y=19.5,lastSeen=1790000000,
   items={{name="Silken Thread",itemId=4291,priceCopper=500},{name="Pattern: Red Woolen Bag",itemId=5772,priceCopper=500,limited=1,requires={"Requires Tailoring (115)"}}}},
 ["trainer:3363"]={kind="trainer",name="Magar",title="Tailoring Trainer",zone="Orgrimmar",mapID=1454,x=63,y=51,skills={{name="Bolt of Silk Cloth",priceCopper=1000,skillReq="Tailoring 125"}}},
 ["service:1"]={kind="service",name="Banker Bob",service="banker"}}}
ForeverArtisanHerbDB={settings={}, zones={}, goals={}}
setmetatable(_G,{__index=function(_,k) if type(k)=="string" and (k:match("^C_") or k:match("^Enum") or k=="SOUNDKIT" or k=="Settings" or k=="TooltipDataProcessor") then return nil end return nil end})
local loadedFrames={}
for _,a in ipairs(ADDONS) do
  local toc=io.open(ROOT.."/"..a.."/"..a..".toc"):read("*a")
  META[a]={}
  for k,v in toc:gmatch("## ([%w%-]+): ([^\n]*)") do META[a][k]=v end
  local ns={}
  local first=#frames
  for line in toc:gmatch("[^\n]+") do
    if line:match("%.lua$") then
      local fn=assert(loadfile(ROOT.."/"..a.."/"..line))
      local ok,err=pcall(fn,a,ns); if not ok then print("LOAD ERROR",a,line,err) os.exit(1) end
    end
  end
  loadedFrames[a]={first=first+1,last=#frames,ns=ns}
end
local function fire(ev,...) for _,f in ipairs(frames) do local h=f.scripts.OnEvent if h then local ok,err=pcall(h,f,ev,...) if not ok then print("EVENT ERROR",ev,err) os.exit(1) end end end end
for _,a in ipairs(ADDONS) do fire("ADDON_LOADED",a) end
fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD", true, false)
print("MIGRATE settings", ForeverArtisanSettings and ForeverArtisanSettings.tooltips, MatsledgerSettings)
print("MIGRATE fish", ForeverArtisanFishingDB and ForeverArtisanFishingDB.settings.key, MatsFishDB, #ForeverArtisanFishingDB.goals)
print("MIGRATE contacts", ForeverArtisanContactsDB and ForeverArtisanContactsDB.entries["vendor:2394"] ~= nil, ForeverArtisanLoggerDB)
print("MIGRATE herb", ForeverArtisanHerbalismDB ~= nil, ForeverArtisanHerbDB)
local function run(cmd, arg)
  local ok,err=pcall(SlashCmdList[cmd], arg or "")
  if not ok then print("SLASH ERROR",cmd,arg,err) os.exit(1) end
end
for k in pairs(SlashCmdList) do io.write(k," ") end print()
-- the older tests use their own made-up contacts: keep the beta trainers out until the 0.9.19 tests
ForeverArtisanContactsDB.settings.seedsOff=true; loadedFrames["ForeverArtisan_Contacts"].ns.OnContactsChanged()
run("FOREVERARTISAN",""); run("FOREVERARTISAN","help"); run("FOREVERARTISAN","silk"); run("FASEARCH","tailoring")
local cns=loadedFrames["ForeverArtisan_Contacts"].ns
local r=cns.Search("silk"); print("SEARCH silk", #r, r[1] and (r[1].item and r[1].item.n or r[1].npc.n))
r=cns.Search("tailoring"); print("SEARCH tailoring", #r)
local h=ForeverArtisan.Vendors.hitsForLink(nil,"Pattern: Red Woolen Bag"); print("HITS", #h, h[1] and h[1].npc.n, h[1] and h[1].item.lim, h[1] and h[1].item.sk)
print("CONTACTS", #cns.Contacts())
-- freshness: three builds, contacts seen on each
local db=ForeverArtisanContactsDB
db.builds={"15000","15500","16001"}
db.entries["vendor:2394"].build="15000"   -- 2 updates ago -> hidden
db.entries["trainer:3363"].build="15500"  -- 1 update ago -> marked
cns.OnContactsChanged()
local r2=cns.Search("silk"); print("FRESH search silk", #r2, r2[1] and r2[1].npc.n, r2[1] and r2[1].npc.age)
print("FRESH hits pattern", #ForeverArtisan.Vendors.hitsForLink(nil,"Pattern: Red Woolen Bag"))
for _,n in ipairs(cns.Contacts()) do print("AGE", n.n, n.age, cns.AgeNote(n)) end
-- passing by refreshes
UnitExists=function() return true end UnitIsPlayer=function() return false end UnitReaction=function() return 5 end
UnitGUID=function() return "Creature-0-0-0-0-2394-0" end CheckInteractDistance=function() return true end
C_Map.GetPlayerMapPosition=function() return {GetXY=function() return .5,.5 end} end
cns.TouchContact(2394,"target")
for _,n in ipairs(cns.Contacts()) do print("AFTER TOUCH", n.n, n.age, n.x, n.y, n.s) end
cns.Forget("trainer:3363"); print("AFTER FORGET", #cns.Contacts())
for _,alias in ipairs({"fish","cook","herb","mine","skin","aid","contacts","alch","lw","bs","tailor","eng","ench","camp"}) do run("FOREVERARTISAN", alias.." help") end
-- open every module window and click every tab
local wins={ForeverArtisanFishingFrame="FAFISH",ForeverArtisanCookingFrame="FACOOK",ForeverArtisanHerbalismFrame="FAHERB",ForeverArtisanMiningFrame="FAMINING",ForeverArtisanSkinningFrame="FASKIN",ForeverArtisanFirstAidFrame="FAAID",ForeverArtisanContactsFrame="FACONTACTS",ForeverArtisanAlchemyFrame="FAALCH",ForeverArtisanLeatherworkingFrame="FALW",ForeverArtisanBlacksmithingFrame="FABS",ForeverArtisanTailoringFrame="FATAILOR",ForeverArtisanEngineeringFrame="FAENG",ForeverArtisanEnchantingFrame="FAENCH",ForeverArtisanCampingFrame="FACAMP"}
for wname,cmd in pairs(wins) do
  local before=#frames
  run(cmd,"")
  local w=_G[wname]
  if not w then print("NO WINDOW",wname) os.exit(1) end
  print("WINDOW",wname,"title:",(w.title._text or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""), "shown", w._shown)
  for i=before+1,#frames do local b=frames[i]
    if b._text and b.scripts.OnClick and ({Progress=1,Fishing=1,["Catch log"]=1,["Cast marker"]=1,Herbalism=1,Mining=1,Skinning=1,Cooking=1,["Gather log"]=1,["Herb guide"]=1,["Mining log"]=1,["Node guide"]=1,["Skinning log"]=1,["Level guide"]=1,["Cook log"]=1,["Recipe book"]=1,["First Aid"]=1,["Craft log"]=1,Search=1,Contacts=1,["Limited stock"]=1,Alchemy=1,Leatherworking=1,Blacksmithing=1,Tailoring=1,Engineering=1,Enchanting=1,Camp=1,["Campfire kits"]=1})[b._text] then
      local ok,err=pcall(b.scripts.OnClick,b) if not ok then print("TAB ERROR",wname,b._text,err) os.exit(1) end
    end
  end
  if w.scripts.OnUpdate then local ok,err=pcall(w.scripts.OnUpdate,w,2) if not ok then print("UPDATE ERROR",wname,err) os.exit(1) end end
end
-- goals with bars + editable amounts in gathering modules
for _,a in ipairs({"ForeverArtisan_Herbalism","ForeverArtisan_Mining","ForeverArtisan_Skinning"}) do
  local ns=loadedFrames[a].ns
  ns.AddGoal(2447,20,"Peacebloom"); ns.SetGoalWant(1,35); ns.OnChange()
  print("GOAL",a,ns.DB().goals[1].want, ns.GoalRows()[1].want)
end
-- First Aid window scan
local RECIPES={[3275]={name="Linen Bandage",learned=true,maxTrivialLevel=50,relativeDifficulty=1,out=1251,reag={{2589,1}}},
 [3276]={name="Heavy Linen Bandage",learned=true,maxTrivialLevel=80,relativeDifficulty=0,out=2581,reag={{2589,2}}},
 [3277]={name="Wool Bandage",learned=false,maxTrivialLevel=115,relativeDifficulty=0,out=3530,reag={{2592,1}}}}
C_TradeSkillUI={GetAllRecipeIDs=function() local t={} for k in pairs(RECIPES) do t[#t+1]=k end return t end,
 GetRecipeInfo=function(id) local r=RECIPES[id] return {name=r.name,learned=r.learned,maxTrivialLevel=r.maxTrivialLevel,relativeDifficulty=r.relativeDifficulty} end,
 GetTradeSkillLineForRecipe=function() return 129,"First Aid",129 end,
 GetRecipeSchematic=function(id) local r=RECIPES[id] local sl={} for _,g in ipairs(r.reag) do sl[#sl+1]={reagents={{itemID=g[1]}},quantityRequired=g[2]} end return {outputItemID=r.out,reagentSlotSchematics=sl} end}
C_Timer={After=function(_,fn) fn() end}
fire("TRADE_SKILL_SHOW")
local aid=loadedFrames["ForeverArtisan_FirstAid"].ns
local now=aid.MakeNow(); print("MAKE NOW",#now, now[1] and now[1].r.name, now[1] and now[1].color)
local steps,shop,stuck,target=aid.Plan(100); print("PLAN to",target,#steps,"stuck",stuck)
for _,st in ipairs(steps) do print("  ",st.r.name,st.crafts,st.from,st.to) end
for _,e in ipairs(shop) do print("  shop",e.name,e.need,e.source) end
run("FAAID","next"); run("FAAID","plan 100"); run("FAAID","")
run("FAAID","") ; run("FAAID","")
for i=1,#frames do local b=frames[i] if b._text and b.scripts.OnClick and ({Progress=1,["Craft log"]=1,["Recipe book"]=1})[b._text] then pcall(b.scripts.OnClick,b) end end
print("ADVICE", aid.SkillInfo().advice)
aid.OnChange()
local fishns=loadedFrames["ForeverArtisan_Fishing"].ns
fishns.DB().zones = {x={items={[6308]={name="Raw Bristle Whisker Catfish"}}}}
ForeverArtisanCookingDB.chars = {["Tester-Beta"]={skill=163,recipes={["Bristle Whisker Catfish"]={name="Bristle Whisker Catfish",learned=true,grayAt=180,reagents={{id=6308,n=1,name="Raw Bristle Whisker Catfish"}}}}}}
local list,rank,why=fishns.CookingSuggestions(); print("FISH SUGGEST",#list,rank,why,list[1] and list[1].name,list[1] and list[1].want)

-- ===== Alchemy + Leatherworking =====
local alch=loadedFrames["ForeverArtisan_Alchemy"].ns
local lw=loadedFrames["ForeverArtisan_Leatherworking"].ns
-- the First Aid window above must not be read by the new modules
print("FOREIGN WINDOW alch", alch.HasRecipes(), "lw", lw.HasRecipes())
assert(not alch.HasRecipes() and not lw.HasRecipes(), "new modules read the First Aid window")
local counts=COUNTS
NAMES[783]="Light Hide" NAMES[4289]="Salt" NAMES[4231]="Cured Light Hide" NAMES[2318]="Light Leather" NAMES[2319]="Medium Leather"
NAMES[2320]="Coarse Thread" NAMES[2321]="Fine Thread" NAMES[785]="Mageroyal" NAMES[2449]="Earthroot" NAMES[3371]="Empty Vial" NAMES[118]="Minor Healing Potion"
C_Item={GetItemInfoInstant=function(id) if id==2449 or id==785 then return id,"Herb","Herb","",1,7,9 end return id,"x","x","",1,7,0 end}
-- Leatherworking window: Cured Light Hide = Light Hide + Salt; Hillman's Shoulders uses 2 Cured Light Hide
local LW={[3816]={name="Cured Light Hide",learned=true,maxTrivialLevel=55,relativeDifficulty=0,out=4231,reag={{783,1},{4289,1}}},
 [3761]={name="Fine Leather Tunic",learned=true,maxTrivialLevel=115,relativeDifficulty=0,out=4243,reag={{2318,6},{2320,2}}},
 [3768]={name="Hillman's Shoulders",learned=true,maxTrivialLevel=130,relativeDifficulty=0,out=4251,reag={{4231,2},{2319,4},{2321,1}}},
 [3777]={name="Guardian Leather Bracers",learned=false,maxTrivialLevel=215,relativeDifficulty=0,out=5964,reag={{4234,6}}}}
C_TradeSkillUI={GetAllRecipeIDs=function() local t={} for k in pairs(LW) do t[#t+1]=k end return t end,
 GetRecipeInfo=function(id) local r=LW[id] return {name=r.name,learned=r.learned,maxTrivialLevel=r.maxTrivialLevel,relativeDifficulty=r.relativeDifficulty} end,
 GetTradeSkillLineForRecipe=function() return 165,"Leatherworking",165 end,
 GetRecipeSchematic=function(id) local r=LW[id] local sl={} for _,g in ipairs(r.reag) do sl[#sl+1]={reagents={{itemID=g[1]}},quantityRequired=g[2]} end return {outputItemID=r.out,reagentSlotSchematics=sl,quantityMin=1} end}
ForeverArtisanSkinningDB.zones={z={zone="The Barrens",sub="The Crossroads",items={[783]={n=40}}}}
counts[4231]=1  -- one Cured Light Hide in bags already
local baseProf=GetProfessionInfo
GetProfessionInfo=function(i) if i==8 then return "Leatherworking",1,100,150,0,0,165,0 end return baseProf(i) end
fire("TRADE_SKILL_SHOW")
print("LW read", lw.HasRecipes(), "alch", alch.HasRecipes())
assert(lw.HasRecipes() and not alch.HasRecipes())
local st,sh,stk,tg=lw.Plan(140)
print("LW PLAN to",tg,"steps",#st,"stuck",stk)
for _,x in ipairs(st) do print("   step",x.r.name,x.crafts,x.from,x.to) end
local cured,hide
for _,e in ipairs(sh) do if e.id==4231 then cured=e end if e.id==783 then hide=e end end
-- 0.9.55: buy it or make it, one line: "Cured Light Hide 1 / 207 (AH or make: 206 Light Hide + 206 Salt)"
assert(cured and cured.alt and not cured.craft, "cured hide: AH or make")
local hillCrafts=0 for _,x in ipairs(st) do if x.r.name=="Hillman's Shoulders" then hillCrafts=hillCrafts+x.crafts end end
local directCured=0 for _,x in ipairs(st) do if x.r.name=="Cured Light Hide" then directCured=directCured+x.crafts end end
assert(cured.need==hillCrafts*2-directCured, "cured need: all the shoulders use, less what the Cured step makes")
assert(cured.have==1, "the one in bags")
assert(ForeverArtisan.AltNote(cured.alt, cured.need-cured.have)=="AH or make: 206 Light Hide + 206 Salt", tostring(ForeverArtisan.AltNote(cured.alt, cured.need-cured.have)))
assert(hide and hide.need==directCured, "light hide line: only the Cured step's own")
assert(hide.source:find("Crossroads") and hide.source:find("Skinning log"), "light hide should point to Skinning log")
run("FALW","plan 140"); run("FALW","next"); run("FALW","")
print("LW ADVICE", lw.SkillInfo().advice)
-- a trainer you met wins over the Classic answer
ForeverArtisanContactsDB.entries["trainer:9000"]={kind="trainer",name="Una",title="Leatherworking Trainer",zone="Thunder Bluff",mapID=1456,x=40,y=60,
  skills={{name="Leatherworking",rank="Artisan",skillReq="Leatherworking 200",levelReq=35}}}
loadedFrames["ForeverArtisan_Contacts"].ns.OnContactsChanged()
GetProfessionInfo=function(i) if i==8 then return "Leatherworking",1,225,225,0,0,165,0 end return baseProf(i) end
local inf=lw.SkillInfo(); print("LW CAPPED", inf.capped, inf.advice)
assert(inf.capped and inf.advice:find("Una") and inf.advice:find("Trade Contacts"), "trainer from contacts")
-- 0.9.50: capped, the main page's Waypoint button goes to that trainer
assert(inf.trainer and inf.trainer.n=="Una", "trainer for the Waypoint button")
do
  if not _G.ForeverArtisanLeatherworkingFrame then pcall(lw.ToggleWindow) end
  local f=_G.ForeverArtisanLeatherworkingFrame
  if f and not f:IsShown() then pcall(lw.ToggleWindow) end
  if lw.ShowTab then lw.ShowTab("main") end
  local went
  local V=ForeverArtisan.Vendors; local oW=V.waypoint; V.waypoint=function(n) went=n end
  -- the Leatherworking main page's Waypoint button (other windows have their own)
  local btn
  for _,fr in ipairs(frames) do
    if rawget(fr,"_text")=="Waypoint" and rawget(fr,"_shown") then
      went=nil; fr.scripts.OnClick(fr)
      if went and went.n=="Una" then btn=fr end
    end
  end
  V.waypoint=oW
  assert(btn, "Waypoint button shown when capped, and it waypoints the trainer")
  -- Progress: the trainer for the next rank is the first shopping list line, click for a waypoint
  if lw.ShowTab then lw.ShowTab("progress") end
  local row
  for _,fr in ipairs(frames) do
    local d=rawget(fr,"data")
    if type(d)=="table" and d.waypoint and d.waypoint.n=="Una" and type(d.left)=="string" and d.left:find("Train Artisan: Una",1,true) then row=fr end
  end
  assert(row, "capped: Train Artisan: Una on the shopping list")
  went=nil; V.waypoint=function(n) went=n end
  row.scripts.OnClick(row, "LeftButton")
  V.waypoint=oW
  assert(went and went.n=="Una", "shopping list line waypoints the trainer")
  if f and f:IsShown() then pcall(lw.ToggleWindow) end
end
GetProfessionInfo=baseProf
-- Alchemy window: transmute must be skipped by the plan; herb points to Herbalism log
local AL={[2330]={name="Minor Healing Potion",learned=true,maxTrivialLevel=55,relativeDifficulty=0,out=118,reag={{2447,1},{765,1},{3371,1}}},
 [2337]={name="Lesser Healing Potion",learned=true,maxTrivialLevel=165,relativeDifficulty=0,out=858,reag={{118,1},{2450,1}}},
 [3452]={name="Elixir of Wisdom",learned=true,maxTrivialLevel=170,relativeDifficulty=0,out=3383,reag={{785,1},{2449,2},{3371,1}}},
 [11479]={name="Transmute: Iron to Gold",learned=true,maxTrivialLevel=240,relativeDifficulty=0,out=3577,reag={{3575,1}}}}
C_TradeSkillUI={GetAllRecipeIDs=function() local t={} for k in pairs(AL) do t[#t+1]=k end return t end,
 GetRecipeInfo=function(id) local r=AL[id] return {name=r.name,learned=r.learned,maxTrivialLevel=r.maxTrivialLevel,relativeDifficulty=r.relativeDifficulty} end,
 GetTradeSkillLineForRecipe=function() return 171,"Alchemy",171 end,
 GetRecipeSchematic=function(id) local r=AL[id] local sl={} for _,g in ipairs(r.reag) do sl[#sl+1]={reagents={{itemID=g[1]}},quantityRequired=g[2]} end return {outputItemID=r.out,reagentSlotSchematics=sl} end}
ForeverArtisanHerbalismDB.zones={a={zone="Mulgore",sub="Red Rocks",items={[785]={hauls=12}}}}
fire("TRADE_SKILL_SHOW")
local lwCount=0 for _ in pairs(lw.CharRec().recipes) do lwCount=lwCount+1 end
print("ALCH read", alch.HasRecipes(), "LW still", lwCount)
assert(alch.HasRecipes() and lwCount==4, "alchemy scan must not touch leatherworking")
local ast,ash=alch.Plan(180)
for _,x in ipairs(ast) do print("   step",x.r.name,x.crafts,x.from,x.to) assert(not x.r.name:find("^Transmute"), "transmute in plan") end
local mage,earth
for _,e in ipairs(ash) do print("   shop",e.name,e.need,e.have,e.craft,e.source) if e.id==785 then mage=e end if e.id==2449 then earth=e end end
assert(mage.source:find("Red Rocks") and mage.source:find("Herbalism log"), "mageroyal from herb log")
assert(earth.source:find("not in your Herbalism log"), "earthroot not logged yet")
-- Lesser Healing Potion uses Minor Healing Potion: made, not bought
local minor for _,e in ipairs(ash) do if e.id==118 then minor=e end end
print("   minor potion craft", minor and minor.craft)
local now=alch.MakeNow() for _,e in ipairs(now) do assert(not e.r.name:find("^Transmute")) end
run("FAALCH","plan 180"); run("FAALCH","next"); run("FAALCH","tooltips"); run("FAALCH","tooltips"); run("FAALCH","")
for i=1,#frames do local b=frames[i] if b._text and b.scripts.OnClick and ({Progress=1,["Craft log"]=1,["Recipe book"]=1})[b._text] then local ok,err=pcall(b.scripts.OnClick,b) if not ok then print("TAB ERROR",err) os.exit(1) end end end
alch.OnChange(); lw.OnChange()
-- crafting logs
fire("UNIT_SPELLCAST_SUCCEEDED","player",nil,2330); fire("CHAT_MSG_SKILL","Your skill in Alchemy has increased to 151.")
print("ALCH session", alch.SessionInfo().crafts, alch.SessionInfo().ups, alch.CharRec().skill)
assert(alch.SessionInfo().crafts==1 and alch.SessionInfo().ups==1)
assert(lw.SessionInfo().ups==0, "alchemy skill-up counted in leatherworking")
-- regression: First Aid learned, Cooking not (GetProfessions returns nil for the cooking slot)
GetProfessions=function() return 1,2,nil,4,nil,6 end
local realName=UnitName; UnitName=function() return "Fresh" end  -- new character: nothing saved yet
local aidInfo=aid.SkillInfo(); print("AID WITHOUT COOKING", aidInfo.rank)
assert(aidInfo.rank, "First Aid not found when Cooking is missing")
UnitName=realName
GetProfessions=function() return 1,2,3,4,5,6,7,8 end
-- Trade Contacts search: status words, one row per trainer, seen-only NPCs
do
  local db=ForeverArtisanContactsDB
  db.entries["trainer:777"]={kind="trainer",npcId=777,name="Chaw Stronghide",title="Journeyman Leatherworker",zone="Mulgore",subzone="Bloodhoof Village",mapID=1412,x=45,y=61.5,
    skills={{name="Camp Tent",rank="unavailable",skillReq="Leatherworking 30"},{name="Cured Light Hide",rank="available",skillReq="Leatherworking 35"},
            {name="Journeyman Leatherworking",rank="available",skillReq="Leatherworking 50"}}}
  db.scouted=db.scouted or {}
  db.scouted[888]={name="Carolai Anise",title="Journeyman Alchemist",zone="Tirisfal Glades",subzone="Brill",mapID=1420,x=59.6,y=52.1,relevant=true,lastSeen=1}
  db.scouted[889]={name="Tavern Keeper",title="Innkeeper",zone="Tirisfal Glades",subzone="Salty Tavern",relevant=nil}
  local cns3=loadedFrames["ForeverArtisan_Contacts"].ns
  cns3.OnContactsChanged()
  local r=cns3.Search("leatherworking")
  local rows, trains, status = 0, nil, false
  for _,h in ipairs(r) do
    if h.npc.n=="Chaw Stronghide" then rows=rows+1; if h.trains then trains=h.trains end end
    if h.item and h.item.n:find("available") then status=true end
  end
  local ranks
  for _,h in ipairs(r) do if h.npc.n=="Chaw Stronghide" then ranks=h.ranks end end
  print("SEARCH GROUPED", rows, trains, status, ranks and #ranks)
  assert(trains==2, "trainer recipes should collapse into one row")
  assert(rows==1, "one row per trainer, rank rows folded in")
  assert(ranks and #ranks==1, "Journeyman Leatherworking folded into the trainer row")
  assert(not status, "status words must not show as ranks")
  local a=cns3.Search("alchemy"); local seen=false
  for _,h in ipairs(a) do if h.seen and h.npc.n=="Carolai Anise" then seen=true end end
  print("SEARCH SEEN", seen)
  assert(seen, "seen-only alchemist should be found by 'alchemy'")
  for _,h in ipairs(cns3.Search("salty")) do assert(not h.seen, "seen-only NPCs match on name/title only") end
  -- nearest first across zones: you're in Brill (Tirisfal), Chaw is on another continent
  CreateVector2D=function(x,y) return {x=x,y=y} end
  local oldWorld=C_Map.GetWorldPosFromMapPos
  C_Map.GetWorldPosFromMapPos=function(m,v) local c=({[1420]=0,[1412]=1})[m]; if c==nil then return nil end return c,{x=v.x*1000,y=v.y*1000} end
  C_Map.GetBestMapForUnit=function() return 1420 end
  C_Map.GetPlayerMapPosition=function() return {GetXY=function() return .618,.528 end} end
  local j=cns3.Search("journeyman")
  print("SEARCH NEAREST", j[1] and j[1].npc.n)
  assert(j[1] and j[1].npc.n=="Carolai Anise", "closest NPC should come first even if only seen")
  C_Map.GetWorldPosFromMapPos=oldWorld
end
-- where to learn: an Expert-only trainer is skipped, the Apprentice one is named
do
  local db=ForeverArtisanContactsDB
  db.entries["trainer:901"]={kind="trainer",npcId=901,name="Brawn",title="Expert Leatherworker",zone="Stranglethorn Vale",subzone="Grom'gol Base Camp",mapID=1434,x=31.6,y=28.8,
    skills={{name="Expert Leatherworking",skillReq="Leatherworking 125"}}}
  db.entries["trainer:777"].skills[#db.entries["trainer:777"].skills+1]={name="Apprentice Leatherworking",rank="available"}
  loadedFrames["ForeverArtisan_Contacts"].ns.OnContactsChanged()
  local who=lw.LearnFrom()
  print("LEARN FROM", who and who.n)
  assert(who and who.n=="Chaw Stronghide", "should name the trainer who teaches Apprentice, not Brawn")
  -- no Apprentice alchemy trainer on file: falls back to the closest alchemy trainer you passed
  local a=alch.LearnFrom()
  assert(a and a.n=="Carolai Anise" and a.seenOnly, "falls back to a seen alchemy trainer")
  -- talked to, but only the chat window opened: a contact, not "seen"
  db.entries["service:902"]={kind="service",npcId=902,name="Brawn Two",title="Expert Leatherworker",zone="Stranglethorn Vale",subzone="Grom'gol Base Camp",mapID=1434,x=31.6,y=28.8,service="expert leatherworker"}
  db.scouted[902]={name="Brawn Two",title="Expert Leatherworker",zone="Stranglethorn Vale",subzone="Grom'gol Base Camp",mapID=1434,x=31.6,y=28.8,relevant=true}
  loadedFrames["ForeverArtisan_Contacts"].ns.OnContactsChanged()
  local cn=loadedFrames["ForeverArtisan_Contacts"].ns
  local found
  for _,h in ipairs(cn.Search("leatherworker")) do if h.npc.n=="Brawn Two" then found=h end end
  print("CHAT-ONLY CONTACT", found and found.npc.k, found and found.seen)
  assert(found and found.npc.k=="service" and not found.seen, "chat-only visit should be a contact")
  local un=cn.Unvisited(); local hasBrawn=false
  for _,h in ipairs(un) do if h.npc.n=="Brawn Two" then hasBrawn=true end end
  assert(not hasBrawn, "a visited NPC is not in Only not visited")
  print("UNVISITED", #un)
  assert(cn.SetScout==nil and cn.SetScoutFromUI==nil, "no scout switch any more")
end
-- Contacts tab: grouped by town, Zone and Trade pickers
do
  local cn=loadedFrames["ForeverArtisan_Contacts"].ns
  local db=ForeverArtisanContactsDB
  db.entries["vendor:903"]={kind="vendor",npcId=903,name="Innkeeper Test",title="Innkeeper",zone="Stranglethorn Vale",subzone="Grom'gol Base Camp",mapID=1434,x=31,y=28,items={}}
  cn.OnContactsChanged()
  local function tab(name) for _,b in ipairs(frames) do if b._text==name and b.scripts.OnClick then b.scripts.OnClick(b) end end end
  local function visible()
    local out={}
    for _,r in ipairs(cn.Pages.contacts.rows) do if r.data and r._shown then out[#out+1]=(r.data.header and "H:" or "")..(r.left._text or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","") end end
    return out
  end
  local set=db.settings
  set.listZone, set.listTrade = "all", "crafting"
  ForeverArtisanContactsFrame:Show()
  tab("Contacts")
  local v=visible(); local inn=false, false
  for _,t in ipairs(v) do if t:find("Innkeeper Test") then inn=true end end
  assert(not inn, "innkeepers hidden under All crafting")
  set.listTrade="Leatherworking"; cn.OnChange(); v=visible()
  local heads, lw, other = 0, 0, 0
  for _,t in ipairs(v) do if t:find("^H:") then heads=heads+1 elseif t:find("Leatherwork") then lw=lw+1 else other=other+1 end end
  print("CONTACTS LW", heads, lw, other, table.concat(v," ; "))
  assert(heads>0 and lw>0 and other==0, "Leatherworking filter shows only leatherworkers, under town headers")
  set.listTrade="all"; set.listZone="Stranglethorn Vale"; cn.OnChange(); v=visible()
  inn=false; for _,t in ipairs(v) do if t:find("Innkeeper Test") then inn=true end end
  assert(inn, "Everyone + zone shows the innkeeper")
  for _,r in ipairs(cn.Pages.contacts.rows) do if r.data and r.data.header and r._shown then r.scripts.OnClick(r,"LeftButton") break end end
  v=visible(); print("FOLDED", #v, v[1]); assert(#v==1 and v[1]:find("^H:%+"), "clicking a town folds it")
  -- both pickers open, list their choices, and only one menu is open at a time
  local pg=cn.Pages.contacts
  pg.zonePick.scripts.OnClick(pg.zonePick); pg.tradePick.scripts.OnClick(pg.tradePick)
  assert(pg.tradePick.menu._shown and not pg.zonePick.menu._shown, "one picker menu at a time")
  local tn=0 for _,it in ipairs(pg.tradePick.menu.items) do if it._shown then tn=tn+1 end end
  print("TRADE CHOICES", tn, pg.tradePick._text); assert(tn>=3)
  set.listZone, set.listTrade = nil, nil
end
-- Fishing: skill and gear are per character (an alt without Fishing must not show the main's skill or pole)
do
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local main=fns.SkillInfo()
  print("FISH MAIN", main.rank, main.notLearned)
  assert(main.rank, "main reads its fishing skill")
  fns.SetGear("pole", 6256)
  assert(select(3, fns.GearSet())==6256, "main keeps its pole")
  local oldName, oldProf = UnitName, GetProfessions
  UnitName=function() return "Alt" end
  GetProfessions=function() return 7,nil,nil,nil,5,6 end
  local alt=fns.SkillInfo()
  print("FISH ALT", alt.rank, alt.notLearned, select(3, fns.GearSet()))
  assert(alt.rank==nil and alt.notLearned, "alt without Fishing shows not learned")
  assert(select(3, fns.GearSet())==nil, "alt doesn't get the main's pole")
  UnitName, GetProfessions = oldName, oldProf
  assert(fns.SkillInfo().rank and select(3, fns.GearSet())==6256, "back on the main, all still there")
  -- old account-wide pole: a character takes it over once its bags are readable
  ForeverArtisanFishingDB.settings.pole=6256
  UnitName=function() return "Old" end
  assert(select(3, fns.GearSet())==nil, "bags not loaded yet: no pole")
  COUNTS[6256]=1
  assert(select(3, fns.GearSet())==6256, "adopts the old pole once it has one")
  COUNTS[6256]=nil
  UnitName=oldName
  -- the Fishing tab renders the not-learned line without errors
  UnitName=function() return "Alt" end GetProfessions=function() return 7,nil,nil,nil,5,6 end
  run("FAFISH",""); run("FAFISH","")
  UnitName, GetProfessions = oldName, oldProf
end
-- Plan: materials you craft (Light Leather from scraps) give skill-ups too, so fewer vests are needed
do
  local function lwWindow(leatherLearned)
    local R={[2881]={name="Light Leather",learned=leatherLearned,maxTrivialLevel=40,relativeDifficulty=0,out=2318,reag={{2934,3}}},
     [3753]={name="Handstitched Leather Vest",learned=true,maxTrivialLevel=75,relativeDifficulty=0,out=5957,reag={{2318,3},{2320,1}}},
     [9058]={name="Handstitched Leather Cloak",learned=true,maxTrivialLevel=75,relativeDifficulty=0,out=5961,reag={{2318,2},{2320,1}}}}
    C_TradeSkillUI={GetAllRecipeIDs=function() local t={} for k in pairs(R) do t[#t+1]=k end return t end,
     GetRecipeInfo=function(id) local r=R[id] return {name=r.name,learned=r.learned,maxTrivialLevel=r.maxTrivialLevel,relativeDifficulty=r.relativeDifficulty} end,
     GetTradeSkillLineForRecipe=function() return 165,"Leatherworking",165 end,
     GetRecipeSchematic=function(id) local r=R[id] local sl={} for _,g in ipairs(r.reag) do sl[#sl+1]={reagents={{itemID=g[1]}},quantityRequired=g[2]} end return {outputItemID=r.out,reagentSlotSchematics=sl,quantityMin=1} end}
    wipe(lw.CharRec().recipes) -- only these two recipes
    fire("TRADE_SKILL_SHOW")
  end
  local baseProf2=GetProfessionInfo
  GetProfessionInfo=function(i) if i==8 then return "Leatherworking",1,30,75,0,0,165,0 end return baseProf2(i) end
  local function vests(st) local n,sub=0,0 for _,x in ipairs(st) do if x.r.name~="Light Leather" then n=n+x.crafts for _,k in pairs(x.sub) do sub=sub+k end end end return n,sub end
  lwWindow(false)
  local bought=vests((lw.Plan(60)))
  lwWindow(true)
  local st,sh=lw.Plan(60)
  local made,sub=vests(st)
  local leather for _,e in ipairs(sh) do if e.id==2318 then leather=e end end
  print("PLAN SUBSKILL vests bought-leather", bought, "made-leather", made, "leather made along the way", sub, leather and leather.craft)
  assert(sub>0 and leather and leather.craft==sub, "Light Leather made along the way")
  assert(made<bought, "leather crafts should count toward skill, so fewer vests")
  local names={} for _,x in ipairs(st) do names[#names+1]=x.r.name end
  print("PLAN PICKS", table.concat(names,", "))
  assert(not table.concat(names,","):find("Vest"), "same skill-up chance: the cloak uses less leather than the vest")
  GetProfessionInfo=baseProf2
end
-- 0.9.40: Heavy Leather from Medium from Light is a chain: the plan crafts it only from what you
-- hold and buys the rest as Heavy Leather (Discord report: "Dusky Bracers x5 + 1403 Light Leather")
do
  local R={[2881]={name="Light Leather",maxTrivialLevel=40,out=2318,reag={{2934,3}}},
   [20648]={name="Medium Leather",maxTrivialLevel=85,out=2319,reag={{2318,4}}},
   [20649]={name="Heavy Leather",maxTrivialLevel=135,out=4234,reag={{2319,5}}},
   [9201]={name="Dusky Bracers",maxTrivialLevel=200,out=7378,reag={{4234,16},{2325,1}}}}
  C_TradeSkillUI={GetAllRecipeIDs=function() local t={} for k in pairs(R) do t[#t+1]=k end return t end,
   GetRecipeInfo=function(id) local r=R[id] return {name=r.name,learned=true,maxTrivialLevel=r.maxTrivialLevel,relativeDifficulty=(r.out==7378) and 0 or 3} end,
   GetTradeSkillLineForRecipe=function() return 165,"Leatherworking",165 end,
   GetRecipeSchematic=function(id) local r=R[id] local sl={} for _,g in ipairs(r.reag) do sl[#sl+1]={reagents={{itemID=g[1]}},quantityRequired=g[2]} end return {outputItemID=r.out,reagentSlotSchematics=sl,quantityMin=1} end}
  wipe(lw.CharRec().recipes)
  local baseProf3=GetProfessionInfo
  GetProfessionInfo=function(i) if i==8 then return "Leatherworking",1,150,225,0,0,165,0 end return baseProf3(i) end
  fire("TRADE_SKILL_SHOW")
  local function plan()
    local st,sh=lw.Plan(155)
    local subs={} for _,x in ipairs(st) do for r,k in pairs(x.sub) do subs[r.name]=(subs[r.name] or 0)+k end end
    local by={} for _,e in ipairs(sh) do if e.id then by[e.id]=e end end
    return subs,by,st
  end
  for _,id in ipairs({2318,2319,4234,2934}) do COUNTS[id]=nil end
  local subs,by,st=plan()
  local nm={} for _,x in ipairs(st) do nm[#nm+1]=x.r.name.." x"..x.crafts end print("CHAIN PLAN", table.concat(nm,", "), "stuck", select(3,lw.Plan(155)))
  assert(#st==1 and st[1].r.name=="Dusky Bracers", "bracers planned")
  assert(not subs["Light Leather"] and not subs["Medium Leather"] and not subs["Heavy Leather"], "nothing crafted up from scraps")
  assert(by[4234] and not by[4234].craft and by[4234].need==16*st[1].crafts, "buys Heavy Leather: "..tostring(by[4234] and by[4234].need))
  assert(not by[2934] and not by[2318], "no scraps or Light Leather on the list")
  -- 40 Light Leather in the bags: 10 Medium, 2 Heavy made from them, the rest bought
  COUNTS[2318]=40
  subs,by=plan()
  assert(subs["Heavy Leather"]==2 and subs["Medium Leather"]==10 and not subs["Light Leather"], "crafts what you hold: "..tostring(subs["Heavy Leather"]).."/"..tostring(subs["Medium Leather"]))
  assert(by[4234].craft==2, "2 Heavy Leather crafted, the rest bought")
  COUNTS[2318]=nil
  -- "about": orange the whole way is an exact count, a step that runs into yellow is an estimate
  local st1=lw.Plan(155) assert(not st1[1].est, "orange only: exact")
  local st2=lw.Plan(185) local anyEst=false for _,x in ipairs(st2) do if x.est then anyEst=true end end
  assert(anyEst, "yellow on the way: estimate")
  -- the game's own numbers (RecipeBandsData.lua): Dusky Bracers yellow at 180, gray at 200, green at 190
  local FA0=ForeverArtisan
  local db={name="Dusky Bracers",id=9201,grayAt=200}
  local y0,g0=FA0.RecipeBands(db,200) assert(y0==180 and g0==190, "exact bands: "..tostring(y0).."/"..tostring(g0))
  assert(lw.ColorFor({name="x",id=9201,grayAt=200,learned=true},179)=="orange" and lw.ColorFor({name="x",id=9201,grayAt=200,learned=true},180)=="yellow"
    and lw.ColorFor({name="x",id=9201,grayAt=200,learned=true},190)=="green", "colors from the game data")
  -- orange to 179: plan to 179 from 150 is exactly 29 crafts, no "about"
  local st3=lw.Plan(179) assert(st3[1].crafts==29 and not st3[1].est, "orange is exact: "..tostring(st3[1].crafts))
  -- the Discord case: Barbaric Shoulders stays orange to 169, so 153 -> 160 is 7
  local bs={name="Barbaric Shoulders",id=7151,grayAt=190,learned=true}
  local n,sk=0,153 while sk<160 do sk=sk+lw.Chance(bs,sk) n=n+1 end
  assert(n==7, "Barbaric Shoulders 153-160: "..n)
  -- a patch moved the recipe (gray differs from the data): back to the guess
  assert(FA0.RecipeBands({name="x",id=9201,grayAt=205},205)==165, "moved recipe: guess")
  -- no gray read yet: the data's gray point is used
  assert(lw.GrayAt({name="x",id=9201})==200, "gray from the data")
  -- 0.9.41: color ranges and where you stand, from the game's numbers
  local bs2={name="Barbaric Shoulders",id=7151,grayAt=190}
  local plain=function(t) return (t:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")) end
  assert(plain(FA0.BandLine(bs2))=="Orange to 169  ·  Yellow 170-179  ·  Green 180-189  ·  Gray at 190", "band line: "..plain(FA0.BandLine(bs2)))
  assert(plain(FA0.BandStatus(bs2,153))=="At 153: orange for 17 more points: every craft is a skill-up", "status orange")
  assert(plain(FA0.BandStatus(bs2,169))=="At 169: orange for 1 more point: every craft is a skill-up", "one point")
  assert(plain(FA0.BandStatus(bs2,175)):find("yellow: usually a skill%-up, green at 180") and plain(FA0.BandStatus(bs2,185)):find("green: sometimes a skill%-up, gray at 190")
    and plain(FA0.BandStatus(bs2,190)):find("gray: no more skill%-ups"), "status yellow, green, gray")
  assert(FA0.BandLine({name="Mystery",id=1}) == nil and FA0.BandStatus({name="Mystery",id=1},10) == nil, "no data: nothing")
  assert(FA0.BandColor(bs2,169)=="orange" and FA0.BandColor(bs2,170)=="yellow" and FA0.BandColor(bs2,180)=="green" and FA0.BandColor(bs2,190)=="gray", "colors")
  -- a recipe item on the AH or in your bags, for a profession you have: its ranges and your skill
  local oldLT2=FA0.LearnedTrades
  FA0.RegisterMarket({name="Testcraft", recipes=function() return {["Barbaric Shoulders"]={name="Barbaric Shoulders",id=7151,grayAt=190}} end})
  FA0.LearnedTrades=function() return { testcraft={rank=160} } end
  local bl=FA0.RecipeItemBandLines("Pattern: Barbaric Shoulders")
  assert(bl and plain(bl[1]):find("Orange to 169",1,true) and plain(bl[2])=="At 160: orange for 10 more points: every craft is a skill-up", "recipe item lines")
  assert(FA0.RecipeItemBandLines("Barbaric Shoulders")==nil and FA0.RecipeItemBandLines("Pattern: Nobody Knows")==nil, "not a recipe item / unknown recipe")
  FA0.LearnedTrades=oldLT2
  -- the profession window's tooltips start with the ranges (plan step, recipe book, best crafts)
  local tipFound
  run("FALW","")
  for _,f in ipairs(frames) do local d=rawget(f,"data") if type(d)=="table" and type(d.tip)=="string" and plain(d.tip):find("Gray at",1,true) then tipFound=true end end
  assert(tipFound, "a Leatherworking row tooltip shows the color ranges")
  -- the data matches the built-in recipe lists (gray points read from real windows)
  for _,m in ipairs({"Alchemy","Blacksmithing","Cooking","Enchanting","Engineering","FirstAid","Leatherworking","Tailoring"}) do
    local ns=loadedFrames["ForeverArtisan_"..m].ns local have,bad=0,0
    for _,r in pairs(ns.SeedRecipes()) do local b=FA0.RECIPE_BANDS[r.id]
      if b and r.grayAt then have=have+1 if b[2]~=r.grayAt then bad=bad+1 end end end
    assert(have>20 and bad==0, m.." bands vs built-in list: "..have.." checked, "..bad.." differ")
  end
  -- colors other players saw (the built-in list) move where yellow starts, same gray level only
  local FA=ForeverArtisan
  local r={name="Dusky Bracers",grayAt=200}
  assert(FA.RecipeBands(r,200)==160, "default guess: 40 below gray")
  FA.SeedSeen({["Dusky Bracers"]=r}, function() return {["Dusky Bracers"]={grayAt=200,seen={o=179}}} end)
  assert(FA.RecipeBands(r,200)==180, "seed says orange at 179: yellow from 180")
  assert(not r.seedSeen and not r.seen, "nothing written into the saved recipe")
  local r2={name="Dusky Bracers",grayAt=205}
  FA.SeedSeen({["Dusky Bracers"]=r2}, function() return {["Dusky Bracers"]={grayAt=200,seen={o=179}}} end)
  assert(FA.RecipeBands(r2,205)==165, "different gray level: seed ignored")
  -- your own yellow sighting wins over a later orange in the seed
  local r3={name="Dusky Bracers",grayAt=200,seen={ylo=172}}
  FA.SeedSeen({["Dusky Bracers"]=r3}, function() return {["Dusky Bracers"]={grayAt=200,seen={o=179}}} end)
  assert(FA.RecipeBands(r3,200)==172, "seen yellow at 172 stays")
  GetProfessionInfo=baseProf3
  print("leather chain ok")
end
-- unlearning a profession: the saved skill must not keep it "learned"
do
  local hns=loadedFrames["ForeverArtisan_Herbalism"].ns
  local cns2=loadedFrames["ForeverArtisan_Cooking"].ns
  assert(hns.Skill() and cns2.Skill(), "learned at first")
  local oldProf=GetProfessions
  local was={} for n,r in pairs(cns2.CharRec().recipes) do was[n]=r.learned end
  GetProfessions=function() return nil,2,nil,4,nil,6 end -- Herbalism and Cooking dropped
  print("UNLEARNED", hns.Skill(), hns.Knows(), cns2.Skill())
  assert(hns.Skill()==nil and not hns.Knows(), "herbalism unlearned")
  assert(cns2.Skill()==nil, "cooking unlearned")
  GetProfessions=oldProf
  for n,r in pairs(cns2.CharRec().recipes) do r.learned=was[n] end -- a rescan after relearning restores these
  assert(hns.Skill(), "relearned shows again")
end
-- one-button fishing: reel-in key = fishing key turns on "same key reels in"
do
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local st=ForeverArtisanFishingDB.settings
  fns.SetKey("key","F"); st.reelSameKey=false
  fns.SetKey("reelKey","F")
  assert(st.key=="F" and st.reelKey=="" and st.reelSameKey==true, "same key turns on one-button fishing")
  fns.SetKey("reelKey","")
  assert(st.reelSameKey==false and st.key=="F", "Clear on reel-in turns it off, fishing key kept")
  st.reelSameKey=true
  -- controller buttons in the key box: PAD1 as the fishing key; a pad button used as Shift is a modifier
  local oldKey=st.key
  fns.CaptureKey("swapKey")
  local cap=_G.ForeverArtisanFishingKeyCapture
  cap.scripts.OnGamePadButtonDown(cap, "PADDUP")
  assert(st.swapKey=="PADDUP", "controller button as the swap key: "..tostring(st.swapKey))
  local oCV, oSh = GetCVar, IsShiftKeyDown
  GetCVar=function(k) if k=="GamePadEmulateShift" then return "PADLTRIGGER" end return oCV(k) end
  IsShiftKeyDown=function() return true end
  fns.CaptureKey("swapKey")
  cap.scripts.OnGamePadButtonDown(cap, "PADLTRIGGER")
  assert(st.swapKey=="PADDUP", "the Shift stand-in alone doesn't count")
  cap.scripts.OnGamePadButtonDown(cap, "PAD2")
  assert(st.swapKey=="SHIFT-PAD2", "Shift + a controller button: "..tostring(st.swapKey))
  GetCVar, IsShiftKeyDown = oCV, oSh
  fns.SetKey("swapKey","") st.key=oldKey
  -- 0.9.25: a wand dropped on a hand slot gets a clear note; the ranged slot is never part of the swap
  do
    local oldC, oldI = C_Item, GetItemInfoInstant
    local inst=function(id) if id==5069 then return id,"Weapon","Wand","INVTYPE_RANGEDRIGHT",1,2,19 end return oldC.GetItemInfoInstant(id) end
    C_Item=setmetatable({GetItemInfoInstant=inst}, {__index=oldC}); GetItemInfoInstant=inst
    assert(fns.IsRanged(5069) and not fns.GearFits(5069,"mh") and not fns.GearFits(5069,"oh"), "wand: ranged slot only")
    C_Item, GetItemInfoInstant = oldC, oldI
    print("0.9.25 wand note ok")
  end
  -- 0.9.25: the best lure is the best one your skill allows
  do
    local oldSkill, oldLure = fns.SkillRankNow, ForeverArtisanFishingDB.settings.lure
    ForeverArtisanFishingDB.settings.lure = nil
    TEST_BAGS = { [0] = { 6533, 6529 } }
    fns.SkillRankNow = function() return 44 end
    fns.InvalidateLure()
    assert(fns.PickLure() == 6529, "skill 44: Shiny Bauble, not the Attractor")
    local l = fns.BagLures()
    assert(l[1].id == 6529 and l[1].usable and l[2].id == 6533 and not l[2].usable and l[2].req == 100, "usable lures listed first")
    fns.SkillRankNow = function() return 100 end
    assert(fns.PickLure() == 6533, "skill 100: the Attractor (cache follows the skill)")
    fns.SkillRankNow = function() return 44 end
    ForeverArtisanFishingDB.settings.lure = "Aquadynamic Fish Attractor"
    fns.InvalidateLure()
    assert(fns.PickLure() == 6529, "a picked lure you can't use yet is skipped")
    TEST_BAGS = nil; fns.SkillRankNow = oldSkill; ForeverArtisanFishingDB.settings.lure = oldLure; fns.InvalidateLure()
    print("0.9.25 usable lure ok")
  end
  -- key bindings that open windows (a controller button can be set in the game's Key Bindings)
  assert(type(ForeverArtisanTogglePanel)=="function" and type(ForeverArtisanFishingToggle)=="function"
    and type(ForeverArtisanContactsToggle)=="function", "binding functions exist")
  assert(BINDING_NAME_FOREVERARTISAN_PANEL:find("^ForeverArtisan:") and BINDING_NAME_FOREVERARTISAN_FISHING_OPEN:find("^ForeverArtisan:")
    and BINDING_NAME_FOREVERARTISAN_CONTACTS_OPEN:find("^ForeverArtisan:") and BINDING_NAME_FOREVERARTISAN_FISHING_SNAPCAMERA:find("^ForeverArtisan:"),
    "binding names say ForeverArtisan")
  ForeverArtisanFishingToggle() ForeverArtisanFishingToggle()
  ForeverArtisanContactsToggle() ForeverArtisanContactsToggle()
  ForeverArtisanTogglePanel() ForeverArtisanTogglePanel()
  for _,b in ipairs({"ForeverArtisan_Core/Bindings.xml","ForeverArtisan_Contacts/Bindings.xml","ForeverArtisan_Fishing/Bindings.xml"}) do
    local fh=assert(io.open((arg[1] or ".").."/"..b)); local x=fh:read("*a"); fh:close()
    for fn in x:gmatch("%s([%w_]+)%(%)") do assert(type(_G[fn])=="function", b.." calls missing "..fn) end
  end
  -- reel-in on a controller: settings reapplied at cast if missing, bobber picked up after a late landing
  do
    local lf=loadedFrames["ForeverArtisan_Fishing"]
    local evf
    for i=lf.first,lf.last do local fr=frames[i]; if fr.scripts.OnEvent and not evf then
      local ok=pcall(fr.scripts.OnEvent, fr, "UNIT_SPELLCAST_CHANNEL_STOP", "player", nil, 7620)
      if ok then evf=fr end end end
    local oInv, oII, oCI3, oT, oUE, oUG, oCV, oSCV = GetInventoryItemID, GetItemInfoInstant, C_Item, C_Timer, UnitExists, UnitGUID, GetCVar, SetCVar
    local cv={SoftTargetInteract="0", SoftTargetInteractArc="0", SoftTargetInteractRange="10"}
    GetCVar=function(k) if cv[k] then return cv[k] end return oCV(k) end
    SetCVar=function(k,v) if cv[k] then cv[k]=v end end
    GetInventoryItemID=function(_,slot) if slot==16 then return 6256 end end
    local inst=function() return 6256,"","","INVTYPE_2HWEAPON",1,2,20 end
    GetItemInfoInstant=inst C_Item={GetItemInfoInstant=inst, GetItemInfo=function() end}
    local queue={}
    -- short timers run on tick(); the 30-second safety timer never comes due in this test
    C_Timer={After=function(d,fn) if d<10 then queue[#queue+1]=fn end end, NewTicker=function() return {Cancel=function() end} end}
    local soft=false
    UnitExists=function(u) if u=="softinteract" then return soft end return oUE and oUE(u) end
    UnitGUID=function(u) if u=="softinteract" then return soft and "GameObject-0-1-2-3-35591-9" or nil end return oUG and oUG(u) end
    local oUN=UnitName
    UnitName=function(u) if u=="softinteract" then return soft and "Fishing Bobber" or nil end return oUN(u) end
    fns.SetKey("key","PAD1") fns.SetKey("reelKey","PAD1") ForeverArtisanFishingDB.settings.padRecast=true
    cv.SoftTargetInteract, cv.SoftTargetInteractArc, cv.SoftTargetInteractRange = "0", "0", "10"  -- as if they never went on at login
    ForeverArtisanFishingDB.envSaved, ForeverArtisanFishingDB.envSet = nil, nil -- (nothing of ours on yet)
    assert(fns.EnvMissing(), "settings off at login are noticed")
    evf.scripts.OnEvent(evf, "UNIT_SPELLCAST_CHANNEL_START", "player", nil, 7620)
    assert(cv.SoftTargetInteract=="3", "cast turns soft targeting on: "..cv.SoftTargetInteract)
    assert(fns.ReelMode()=="mouseover", "no bobber yet")
    local function tick() local q=queue; queue={}; for _,fn in ipairs(q) do fn() end end
    tick() tick() assert(fns.ReelMode()=="mouseover", "still nothing targeted")
    -- a cast with nothing targeted for about 2 seconds is a miss; on a controller the key casts again
    local dg=ForeverArtisanFishingDB.diag or {}
    local none0=dg.softNone or 0
    for _=1,8 do tick() end
    assert((ForeverArtisanFishingDB.diag.softNone or 0)==none0+1, "a missed cast is counted")
    local wf=_G.ForeverArtisanFishingFarWarn
    assert(wf and wf._shown and wf.text._text:find("out of reach"), "controller miss shows the on-screen warning")
    assert(fns.ReelMode()=="recast", "controller key casts again on a far bobber: "..fns.ReelMode())
    assert(wf.text._text:find("cast again"), "forced recast says so: "..tostring(wf.text._text))
    -- the bobber turns up later after all: back to reeling in
    soft=true tick() tick()
    assert(fns.ReelMode()=="target", "a late bobber still switches to reel-in")
    assert(not wf._shown, "the warning clears when the bobber turns up late")
    soft=false
    evf.scripts.OnEvent(evf, "UNIT_SPELLCAST_CHANNEL_STOP", "player", nil, 7620)
    -- no forcing: Gamepad UI off -> the button casts again; Gamepad UI on -> it stays interact (white dot)
    ForeverArtisanFishingDB.settings.padRecast=nil
    local style="0"
    local oCV2=GetCVar
    GetCVar=function(k) if k=="InputDeviceInterfaceStyle" then return style end return oCV2(k) end
    evf.scripts.OnEvent(evf, "UNIT_SPELLCAST_CHANNEL_START", "player", nil, 7620)
    for _=1,8 do tick() end
    assert(fns.ReelMode()=="recast" and wf.text._text:find("cast again"), "Gamepad UI off: recast")
    evf.scripts.OnEvent(evf, "UNIT_SPELLCAST_CHANNEL_STOP", "player", nil, 7620)
    style="1"
    evf.scripts.OnEvent(evf, "UNIT_SPELLCAST_CHANNEL_START", "player", nil, 7620)
    for _=1,8 do tick() end
    assert(fns.ReelMode()=="mouseover" and wf.text._text:find("white dot"), "Gamepad UI on: aim the dot, "..fns.ReelMode())
    GetCVar=oCV2
    evf.scripts.OnEvent(evf, "UNIT_SPELLCAST_CHANNEL_STOP", "player", nil, 7620)
    evf.scripts.OnEvent(evf, "UNIT_SPELLCAST_CHANNEL_START", "player", nil, 7620)
    tick() tick()
    soft=true tick() tick()
    assert(fns.ReelMode()=="target", "a late bobber is picked up: "..fns.ReelMode())
    evf.scripts.OnEvent(evf, "UNIT_SPELLCAST_CHANNEL_STOP", "player", nil, 7620)
    GetInventoryItemID, GetItemInfoInstant, C_Item, C_Timer, UnitExists, UnitGUID, GetCVar, SetCVar, UnitName = oInv, oII, oCI3, oT, oUE, oUG, oCV, oSCV, oUN
    ForeverArtisanFishingDB.settings.padRecast=nil
    fns.RestoreEnv() fns.UpdateEnv()
    print("CONTROLLER REEL ok")
  end
  -- hidden /fa fish padsnap: saves controller settings, addons and frames for comparing Gamepad UI on/off
  ConsoleGetAllCommands=function() return {{command="GamePadEnable"},{command="SmartNavigationCursorAppearance"},{command="cameraZoomSpeed"}} end
  SlashCmdList.FAFISH("padsnap on")
  local ps=ForeverArtisanFishingDB.padSnap and ForeverArtisanFishingDB.padSnap.on
  assert(ps and ps.cvars.GamePadEnable and ps.cvars.SmartNavigationCursorAppearance and ps.cvars.cameraZoomSpeed, "padsnap saves every setting")
  ForeverArtisanFishingDB.padSnap=nil ConsoleGetAllCommands=nil
  print("CONTROLLER KEYS ok")
end
-- the four new crafting modules: Tailoring makes its own bolts, Blacksmithing points ore to the Mining log,
-- Enchanting reads the old Craft window (Classic) and logs casts
do
  local tl=loadedFrames["ForeverArtisan_Tailoring"].ns
  local bs=loadedFrames["ForeverArtisan_Blacksmithing"].ns
  local en=loadedFrames["ForeverArtisan_Enchanting"].ns
  local eg=loadedFrames["ForeverArtisan_Engineering"].ns
  assert(not tl.Knows() and not bs.Knows() and not en.Knows() and not eg.Knows(), "not learned on this character")
  local baseProf3=GetProfessionInfo
  local extra={[9]={"Tailoring",197},[10]={"Blacksmithing",164},[11]={"Enchanting",333},[12]={"Engineering",202}}
  local oldProfs=GetProfessions
  GetProfessions=function() return 1,2,3,4,5,6,7,8,9,10,11,12 end
  GetProfessionInfo=function(i) local e=extra[i] if e then return e[1],1,60,75,0,0,e[2],0 end return baseProf3(i) end
  -- Tailoring: Bolt of Linen Cloth is crafted for the Linen Bag
  local TR={[2963]={name="Bolt of Linen Cloth",learned=true,maxTrivialLevel=75,relativeDifficulty=0,out=2996,reag={{2589,2}}},
   [3755]={name="Linen Bag",learned=true,maxTrivialLevel=95,relativeDifficulty=0,out=4238,reag={{2996,3},{2320,3}}}}
  local function window(R,line,name,tools)
    C_TradeSkillUI={GetRecipeTools=tools,GetAllRecipeIDs=function() local t={} for k in pairs(R) do t[#t+1]=k end return t end,
     GetRecipeInfo=function(id) local r=R[id] return {name=r.name,learned=r.learned,maxTrivialLevel=r.maxTrivialLevel,relativeDifficulty=r.relativeDifficulty} end,
     GetTradeSkillLineForRecipe=function() return line,name,line end,
     GetRecipeSchematic=function(id) local r=R[id] local sl={} for _,g in ipairs(r.reag) do sl[#sl+1]={reagents={{itemID=g[1]}},quantityRequired=g[2]} end return {outputItemID=r.out,reagentSlotSchematics=sl,quantityMin=1} end}
    fire("TRADE_SKILL_SHOW")
  end
  window(TR,197,"Tailoring")
  assert(tl.HasRecipes() and not bs.HasRecipes(), "tailoring read only by tailoring")
  local st,sh=tl.Plan(80)
  local bolt for _,e in ipairs(sh) do if e.id==2996 then bolt=e end end
  print("TAILOR PLAN", #st, bolt and bolt.need, bolt and bolt.craft)
  assert(bolt and bolt.craft, "bolts are crafted, not bought")
  -- 0.9.55: a bolt step you still have to train makes 11, later steps need more: the rest is made from
  -- cloth too, not bought (Kerry, Nov 22: Bolt of Silk Cloth 0/100 and Silk Cloth 0/44)
  do
    local tl3=loadedFrames["ForeverArtisan_Tailoring"].ns
    local oTR=ForeverArtisan.TrainableRecipe
    ForeverArtisan.TrainableRecipe=function(prof,name) if name=="Bolt of Linen Cloth" then return {at=1,cost=100,who="Test Trainer"} end end
    local TR2={[2963]={name="Bolt of Linen Cloth",learned=false,maxTrivialLevel=75,relativeDifficulty=0,out=2996,reag={{2589,2}}},
     [3755]={name="Linen Bag",learned=true,maxTrivialLevel=95,relativeDifficulty=0,out=4238,reag={{2996,3},{2320,3}}}}
    window(TR2,197,"Tailoring")
    local st3,sh3=tl3.Plan(90)
    local bolt3, cloth3
    for _,e in ipairs(sh3) do if e.id==2996 then bolt3=e end if e.id==2589 then cloth3=e end end
    local steps={} for _,x in ipairs(st3) do steps[#steps+1]=x.r.name.." x"..x.crafts end
    print("BOLT PLAN", table.concat(steps,", "), bolt3 and bolt3.need, bolt3 and bolt3.craft, cloth3 and cloth3.need)
    assert(bolt3 and bolt3.craft and (bolt3.source:find("Made by the plan itself",1,true) or bolt3.source:find("yourself",1,true)), "bolts: made by the plan, not bought: "..tostring(bolt3 and bolt3.source))
    assert(cloth3 and cloth3.need>=bolt3.need*2-((bolt3.have or 0)*2), "cloth for every bolt: "..tostring(cloth3 and cloth3.need).." for "..tostring(bolt3.need))
    -- 0.9.55: the bolt recipe isn't learned and isn't a step (gray), the Linen Bag needs bolts: the plan
    -- trains it and makes them from cloth, not "buy bolts" (Kerry, Nov 22: Bolt of Woolen Cloth on the list)
    local TR4={[2963]={name="Bolt of Linen Cloth",learned=false,maxTrivialLevel=20,relativeDifficulty=0,out=2996,reag={{2589,2}}},
     [3755]={name="Linen Bag",learned=true,maxTrivialLevel=95,relativeDifficulty=0,out=4238,reag={{2996,3},{2320,3}}}}
    window(TR4,197,"Tailoring")
    local st4,sh4=tl3.Plan(70)
    local bolt4, cloth4, train4
    for _,e in ipairs(sh4) do if e.id==2996 then bolt4=e end if e.id==2589 then cloth4=e end if e.name=="Train Bolt of Linen Cloth" then train4=e end end
    for _,x in ipairs(st4) do assert(x.r.name~="Bolt of Linen Cloth", "gray bolt isn't a step") end
    -- and listed once: "Bolt of Linen Cloth 0 / N (AH or make: 2N Linen Cloth)", no separate cloth line
    assert(bolt4 and bolt4.alt and not bolt4.craft, "untrained bolt recipe: AH or make: "..tostring(bolt4 and bolt4.source))
    assert(not cloth4, "the cloth for the bolts is in the bolt line, not its own")
    assert(ForeverArtisan.AltNote(bolt4.alt, bolt4.need-bolt4.have)==("AH or make: "..((bolt4.need-bolt4.have)*2).." "..bolt4.alt.from[1].name), "note")
    -- cloth in bags counts toward the bolts
    counts[2589]=6
    local _,sh5=tl3.Plan(70)
    local bolt5 for _,e in ipairs(sh5) do if e.id==2996 then bolt5=e end end
    assert(bolt5.have==3, "6 cloth = 3 bolts: "..tostring(bolt5.have))
    counts[2589]=nil
    assert(train4 and train4.train and train4.source:find("instead of buying",1,true), "training the bolt recipe is on the list")
    ForeverArtisan.TrainableRecipe=oTR
    window(TR,197,"Tailoring")
  end
  -- the Progress plan counts your bank too: bolts in the bank aren't crafted again
  do
    local tl2=loadedFrames["ForeverArtisan_Tailoring"].ns
    ForeverArtisanSettings.bank=nil
    local _,sh1=tl2.Plan(80)
    local b1 for _,e in ipairs(sh1) do if e.id==2996 then b1=e end end
    assert(b1, "bolts on the shopping list")
    TEST_BAGS={[-1]={2996}}
    local oldInfo=GetContainerItemInfo
    GetContainerItemInfo=function() return 1, 20 end
    ForeverArtisan._SetBankOpen(true); ForeverArtisan.ReadBank(); ForeverArtisan._SetBankOpen(false)
    GetContainerItemInfo=oldInfo; TEST_BAGS=nil
    local _,sh2=tl2.Plan(80)
    local b2 for _,e in ipairs(sh2) do if e.id==2996 then b2=e end end
    print("PLAN BANK", b1.have, b1.craft, b2 and b2.have, b2 and b2.craft)
    assert(b2 and b2.have==b1.have+20 and (b2.craft or 0) < (b1.craft or 0), "bank bolts counted, fewer to craft")
    ForeverArtisanSettings.bank=nil
  end
  -- Blacksmithing: copper bars and rough stone; ore and stone sources
  NAMES[2770]="Copper Ore"; NAMES[2835]="Rough Stone"; NAMES[2840]="Copper Bar"
  local BR={[2660]={name="Rough Sharpening Stone",learned=true,maxTrivialLevel=65,relativeDifficulty=0,out=2862,reag={{2835,1}}},
   [2663]={name="Copper Bracers",learned=true,maxTrivialLevel=80,relativeDifficulty=0,out=2853,reag={{2840,2}}}}
  window(BR,164,"Blacksmithing",function(id) if id==2663 then return "|cffff2020Blacksmith Hammer|r, Anvil" end end)
  assert(bs.HasRecipes(), "blacksmithing read")
  -- tools: the hammer isn't in the bags, so Copper Bracers says what it needs, and the plan lists the hammer
  COUNTS[2840]=10
  local now=bs.MakeNow() local brac for _,e in ipairs(now) do if e.r.name=="Copper Bracers" then brac=e end end
  print("TOOLS", brac and table.concat(brac.missing,","), brac and table.concat(brac.stations,","), brac and brac.make)
  assert(brac and brac.missing[1]=="Blacksmith Hammer" and brac.stations[1]=="Anvil" and brac.make==0, "missing hammer, made at anvil")
  local _,tsh=bs.Plan(80) local hammer for _,e in ipairs(tsh) do if e.tool then hammer=e end end
  assert(hammer and hammer.name=="Blacksmith Hammer" and hammer.have==0 and tsh[1]==hammer, "hammer first on the shopping list")
  COUNTS["Blacksmith Hammer"]=1
  now=bs.MakeNow() for _,e in ipairs(now) do if e.r.name=="Copper Bracers" then brac=e end end
  assert(#brac.missing==0 and brac.make==5, "with the hammer in bags it can be made")
  COUNTS["Blacksmith Hammer"]=nil COUNTS[2840]=nil
  -- newer windows: tools come from the recipe's requirements ("Requires: Runed Copper Rod")
  window(BR,164,"Blacksmithing")
  C_TradeSkillUI.GetRecipeRequirements=function(id) if id==2663 then return {{name="Blacksmith Hammer",met=false},{name="Anvil",met=true}} end return {} end
  fire("TRADE_SKILL_SHOW"); COUNTS[2840]=10
  now=bs.MakeNow() brac=nil for _,e in ipairs(now) do if e.r.name=="Copper Bracers" then brac=e end end
  print("TOOLS FROM REQUIREMENTS", brac and table.concat(brac.missing,","), brac and table.concat(brac.stations,","))
  assert(brac and brac.missing[1]=="Blacksmith Hammer" and brac.stations[1]=="Anvil", "tools read from requirements")
  COUNTS[2840]=nil
  run("FABS","next"); bs.OnChange()
  local _,bsh=bs.Plan(80)
  for _,e in ipairs(bsh) do print("   bs shop",e.name,e.need,e.source) end
  local bar,stone for _,e in ipairs(bsh) do if e.id==2840 then bar=e end if e.id==2835 then stone=e end end
  assert(bar and bar.source:find("smelt") , "bars: smelt ore")
  assert(stone and (stone.source:find("Stone") or stone.source:find("Mining")), "stone points to mining")
  -- Enchanting through the Classic Craft window
  C_TradeSkillUI=nil
  local CR={{"Enchanting","","header"},{"Enchant Bracer - Minor Health","","optimal",10},{"Runed Copper Rod","","easy",nil}}
  GetCraftDisplaySkillLine=function() return "Enchanting",60,75 end
  GetNumCrafts=function() return #CR end
  GetCraftInfo=function(i) local c=CR[i] return c[1],c[2],c[3] end
  GetCraftItemLink=function(i) if i==2 then return "|cffffffff|Henchant:7418|h[Enchant Bracer - Minor Health]|h|r" end return "|cffffffff|Hitem:6218|h[Runed Copper Rod]|h|r" end
  GetCraftNumReagents=function(i) return i==2 and 1 or 2 end
  GetCraftReagentInfo=function(i,j) if i==2 then return "Strange Dust",nil,1 end return (j==1 and "Copper Rod" or "Strange Dust"),nil,1 end
  GetCraftReagentItemLink=function(i,j) if i==2 or j==2 then return "|Hitem:10940|h" end return "|Hitem:6217|h" end
  GetCraftSpellFocus=function(i) if i==2 then return "Runed Copper Rod",nil end end
  NAMES[10940]="Strange Dust"
  fire("CRAFT_SHOW")
  print("ENCH read", en.HasRecipes(), "tailor still", tl.HasRecipes())
  assert(en.HasRecipes(), "enchanting read from the Craft window")
  local r=en.CharRec().recipes["Enchant Bracer - Minor Health"]
  assert(r and r.id==7418 and r.reagents[1].id==10940, "enchant spell id and dust read")
  assert(r.tools and r.tools[1].name=="Runed Copper Rod" and not r.tools[1].station, "rod read as a tool")
  local rodShop=select(2,en.Plan(70)) local rod for _,e in ipairs(rodShop) do if e.tool then rod=e end end
  print("ROD", rod and rod.source)
  -- 0.9.55: you know how to make it: its materials are on the list and the line says so (Kerry, Nov 22)
  assert(rod and rod.make=="Runed Copper Rod" and rod.source:find("make it yourself from",1,true), "rod: make it: "..tostring(rod and rod.source))
  local crod for _,e in ipairs(rodShop) do if e.id==6217 then crod=e end end
  assert(crod and crod.need>=1, "the Copper Rod for it is on the list")
  for _,e in ipairs(rodShop) do assert(e.name~="Train Runed Copper Rod", "known rod: no Train line") end
  -- 0.9.60: a rod you still have to learn gets its Train line (Kerry, Runed Silver Rod 0 / 1 on the plan to 150)
  local rrec=en.CharRec().recipes["Runed Copper Rod"]
  if rrec then
    rrec.train={ at=50, who="Godan", cost=500 }
    local trodShop=select(2,en.Plan(70)) local tl2 for _,e in ipairs(trodShop) do if e.name=="Train Runed Copper Rod" then tl2=e end end
    print("ROD TRAIN", tl2 and tl2.source)
    assert(tl2 and tl2.train.at==50 and tl2.source:find("to make the Runed Copper Rod the plan needs",1,true), "rod to learn: Train line")
    rrec.train=nil
  end
  local _,esh=en.Plan(70)
  local dust for _,e in ipairs(esh) do if e.id==10940 then dust=e end end
  print("ENCH dust", dust and dust.need, dust and dust.source)
  assert(dust and dust.source:find("Disenchant"), "dust comes from disenchanting")
  fire("UNIT_SPELLCAST_SUCCEEDED","player","guid",7418)
  assert(en.SessionInfo().crafts==1, "enchant cast logged")
  run("FAENCH","plan 70"); run("FAENCH","next"); run("FABS","plan 80"); run("FATAILOR","plan 80"); run("FAENG","")
  GetCraftDisplaySkillLine,GetNumCrafts,GetCraftInfo,GetCraftItemLink,GetCraftNumReagents,GetCraftReagentInfo,GetCraftReagentItemLink,GetCraftSpellFocus=nil
  GetProfessions,GetProfessionInfo=oldProfs,baseProf3
end
-- where to get a recipe you don't have: trainers and vendors you've met, drops you looted, quest rewards
do
  local FA=ForeverArtisan
  ForeverArtisanContactsDB.entries["trainer:9100"]={kind="trainer",npcId=9100,name="Magar",title="Tailoring Trainer",zone="Orgrimmar",mapID=1454,x=63,y=51,
    skills={{name="Bolt of Silk Cloth",priceCopper=1000,skillReq="Tailoring 125"}}}
  loadedFrames["ForeverArtisan_Contacts"].ns.OnContactsChanged()
  local lines,tag,npc,sk=FA.RecipeWhere("Bolt of Silk Cloth",{"Pattern: "})
  print("WHERE trainer", tag, npc and npc.n, sk, lines[1])
  assert(tag=="trainer" and npc and npc.n=="Magar" and lines[1]:find("Train: Magar"), "trainer you met")
  lines,tag,npc=FA.RecipeWhere("Red Woolen Bag",{"Pattern: "})
  print("WHERE vendor", tag, lines[1])
  assert(tag=="vendor" and lines[1]:find("Sold by: Mallen Swain") and lines[1]:find("limited"), "vendor you met")
  lines,tag=FA.RecipeWhere("Goretusk Liver Pie",{"Recipe: "})
  assert(tag==nil and lines[1]:find("Not found yet"), "unknown source")
  -- loot a recipe from the mob you're targeting
  local saved={GetNumLootItems,GetLootSlotLink,GetLootSourceInfo,UnitGUID,UnitName}
  GetNumLootItems=function() return 1 end
  GetLootSlotLink=function() return "|cffffffff|Hitem:2697|h[Recipe: Goretusk Liver Pie]|h|r" end
  GetLootSourceInfo=function() return "Creature-0-1-2-3-157-0000" end
  UnitGUID=function(u) if u=="target" then return "Creature-0-1-2-3-157-0000" end end
  UnitName=function(u) if u=="target" then return "Goretusk" end return "Tester" end
  fire("LOOT_OPENED")
  lines,tag=FA.RecipeWhere("Goretusk Liver Pie",{"Recipe: "})
  print("WHERE drop", tag, lines[1])
  assert(tag=="drop" and lines[1]:find("Dropped by Goretusk") and lines[1]:find("Desolace"), "drop you looted")
  -- a crafting material off a mob you didn't target: named from the combat log, counted by quantity
  -- you moused over it while fighting, then looted it without it being your target
  local oldExists,oldPlayer=UnitExists,UnitIsPlayer
  UnitExists=function(u) return u=="mouseover" end UnitIsPlayer=function() return false end
  UnitGUID=function(u) if u=="mouseover" then return "Creature-0-1-2-3-1513-0001" end end
  UnitName=function(u) if u=="mouseover" then return "Mangy Duskbat" end return "Tester" end
  fire("UPDATE_MOUSEOVER_UNIT")
  UnitExists,UnitIsPlayer=oldExists,oldPlayer
  UnitGUID=function() return nil end
  GetLootSlotLink=function() return "|cffffffff|Hitem:12223|h[Meaty Bat Wing]|h|r" end
  GetLootSourceInfo=function() return "Creature-0-1-2-3-1513-0001" end
  GetLootSlotInfo=function() return 0,"Meaty Bat Wing",2 end
  fire("LOOT_OPENED"); fire("LOOT_OPENED")
  local mw=FA.MaterialWhere(12223)
  print("MATERIAL", mw)
  assert(mw and mw:find("Dropped by Mangy Duskbat") and mw:find("2 times"), "material drop remembered")
  local ck=loadedFrames["ForeverArtisan_Cooking"].ns
  assert(ck.SourceFor(12223,"Meaty Bat Wing"):find("Mangy Duskbat"), "cooking shopping list names the mob")
  -- from a chest or herb node: not a mob drop
  GetLootSourceInfo=function() return "GameObject-0-1-2-3-999-0001" end
  GetLootSlotLink=function() return "|cffffffff|Hitem:2589|h[Linen Cloth]|h|r" end
  fire("LOOT_OPENED")
  assert(FA.MaterialWhere(2589)==nil, "chest loot isn't a mob drop")
  GetLootSlotInfo=nil
  GetNumLootItems,GetLootSlotLink,GetLootSourceInfo,UnitGUID,UnitName=saved[1],saved[2],saved[3],saved[4],saved[5]
  -- a quest that rewards a recipe
  GetTitleText=function() return "Kaldorei Spider Kabob" end
  GetNumQuestRewards=function() return 1 end GetNumQuestChoices=function() return 0 end
  GetQuestItemLink=function() return "|Hitem:5482|h[Recipe: Kaldorei Spider Kabob]|h" end
  fire("QUEST_DETAIL")
  lines,tag=FA.RecipeWhere("Kaldorei Spider Kabob",{"Recipe: "})
  print("WHERE quest", tag, lines[1])
  assert(tag=="quest" and lines[1]:find("Quest reward: Kaldorei Spider Kabob"), "quest reward")
  GetTitleText,GetNumQuestRewards,GetNumQuestChoices,GetQuestItemLink=nil
  -- the Recipe book renders unlearned recipes with a source tag
  local oldGP=GetProfessions
  run("FATAILOR",""); run("FACOOK",""); run("FAAID","")
  loadedFrames["ForeverArtisan_Tailoring"].ns.OnChange(); loadedFrames["ForeverArtisan_Cooking"].ns.OnChange()
  for _,name in ipairs({"FACOOK","FATAILOR"}) do end
  for _,f in pairs(frames) do if f._text=="Recipe book" and f.scripts.OnClick then f.scripts.OnClick(f) end end
  local book=loadedFrames["ForeverArtisan_Cooking"].ns.lastBook
  if book then
    print("BOOK", book[1] and book[1].left, #book)
    assert(book[1].header and book[1].left:find("Learned"), "learned header first")
    local seenUnknown, order = false, true
    for _,d in ipairs(book) do
      if d.header and d.left:find("Not learned") then seenUnknown=true
      elseif d.recipe and seenUnknown and d.recipe.learned then order=false end
    end
    assert(order, "learned recipes come before unlearned ones")
    local cns=loadedFrames["ForeverArtisan_Cooking"].ns
    local function click(t) local n=0 for _,f in pairs(frames) do if type(f._text)=="string" and f._text:find(t) and f.scripts.OnClick then f.scripts.OnClick(f) n=n+1 end end return n>0 end
    assert(click("Not learned"), "Not learned button")
    _G.ForeverArtisanCookingFrame:Show(); cns.OnChange()
    print("BOOK AFTER", cns.lastBook[1] and cns.lastBook[1].left, #cns.lastBook)
    for _,d in ipairs(cns.lastBook) do assert(not (d.recipe and d.recipe.learned), "Not learned shows only unlearned") end
    _G.ForeverArtisanCookingFrame:Hide(); _G.ForeverArtisanCookingFrame:Show()
    local h=_G.ForeverArtisanCookingFrame.scripts.OnShow
    print("BOOK FILTER ok")
    -- Recipe book search: type part of a name, only matches show; Escape clears it
    click("^All$")
    _G.ForeverArtisanCookingFrame:Show(); cns.OnChange()
    local first
    for _,d in ipairs(cns.lastBook) do if d.recipe then first=d.recipe.name break end end
    local box
    for _,f in pairs(frames) do if f.hint and f.hint._text=="Search recipes or materials" and f.scripts.OnTextChanged then
      box=box or {} box[#box+1]=f end end
    assert(box and #box>=1 and first, "recipe book has a search box")
    for _,f in ipairs(box) do f._text=first:sub(2,6); f.scripts.OnTextChanged(f,true) end
    local n=0
    for _,d in ipairs(cns.lastBook) do if d.recipe then n=n+1; assert(d.recipe.name:lower():find(first:sub(2,6):lower(),1,true), "only matching recipes show") end end
    assert(n>=1, "search keeps the recipe it was typed from")
    for _,f in ipairs(box) do f._text="zzqqxx"; f.scripts.OnTextChanged(f,true) end
    for _,d in ipairs(cns.lastBook) do assert(not d.recipe, "nonsense search shows nothing") end
    for _,f in ipairs(box) do f.scripts.OnEscapePressed(f) end
    local back=0 for _,d in ipairs(cns.lastBook) do if d.recipe then back=back+1 end end
    assert(back>=n, "Escape clears the search")
    print("BOOK SEARCH ok", n, back)
  end
end
-- first run: a fresh install opens the module panel once (the welcome notice is gone)
do
  assert(not _G.ForeverArtisanWelcome, "no welcome notice")
  local T0, keep = C_Timer, { lv = ForeverArtisanSettings.lastVersion, ws = ForeverArtisanSettings.welcomeSeen }
  C_Timer={After=function(_,fn) fn() end, NewTicker=T0.NewTicker}
  if _G.ForeverArtisanPanel then _G.ForeverArtisanPanel:Hide() end
  ForeverArtisanSettings.lastVersion, ForeverArtisanSettings.welcomeSeen = nil, nil
  fire("PLAYER_LOGIN")
  assert(_G.ForeverArtisanPanel and _G.ForeverArtisanPanel._shown, "fresh install opens the module panel")
  assert(ForeverArtisanSettings.welcomeSeen, "only once")
  _G.ForeverArtisanPanel:Hide()
  fire("PLAYER_LOGIN")
  assert(not _G.ForeverArtisanPanel._shown, "not on the next login")
  C_Timer = T0
  ForeverArtisanSettings.lastVersion = keep.lv
  run("FOREVERARTISAN","welcome")
  assert(_G.ForeverArtisanPanel._shown, "/fa welcome opens the panel")
  _G.ForeverArtisanPanel:Hide()
end
-- class trainers: saved and searchable, kept out of the crafting lists, own class only in "not visited"
do
  local db=ForeverArtisanContactsDB
  local cns=loadedFrames["ForeverArtisan_Contacts"].ns
  db.entries["trainer:3033"]={kind="trainer",npcId=3033,name="Turak Runetotem",title="Druid Trainer",zone="Thunder Bluff",subzone="Elder Rise",mapID=1456,x=76.5,y=27.3,
    skills={{name="Moonfire",rank="Rank 2",levelReq=10}}}
  db.scouted[4501]={name="Ursyn Ghull",title="Mage Trainer",zone="Thunder Bluff",subzone="Spirit Rise",mapID=1456,x=25,y=20,lastSeen=1}
  db.scouted[4502]={name="Kym Wildmane",title="Druid Trainer",zone="Thunder Bluff",subzone="Elder Rise",mapID=1456,x=76,y=28,lastSeen=1}
  cns.OnContactsChanged()
  assert(cns.ClassTrainer("Druid Trainer")=="druid" and cns.ClassTrainer("Pet Trainer")==nil and cns.ClassTrainer("Leatherworking Trainer")==nil, "class trainer titles")
  assert(cns.IsRelevant("Mage Trainer") and cns.IsIgnored("Mage Trainer"), "relevant for saving, ignored for crafting lists")
  local found=false
  for _,n in ipairs(cns.Contacts()) do if n.n=="Turak Runetotem" then found=true end end
  assert(found, "class trainer is a contact")
  db.entries["trainer:3033"].skills={{name="Moonfire",rank="Rank 2",levelReq=10,priceCopper=200},{name="Rejuvenation",rank="Rank 3",levelReq=16,priceCopper=900},
    {name="Healing Touch",rank="Rank 1",levelReq=1,priceCopper=10}}
  cns.OnContactsChanged()
  local oldLvl=UnitLevel; UnitLevel=function() return 12 end
  for _,n in ipairs(cns.Contacts()) do if n.n=="Turak Runetotem" then
    local d=cns.DetailText(n); print("CLASS TIP", (d:gsub("\n"," | ")))
    assert(d:find("Teaches 3 spells") and d:find("Rejuvenation") and d:find("level 16"), "class trainer tooltip lists spells")
    assert(d:find("Rejuvenation") < d:find("Moonfire"), "next spells for your level come first")
  end end
  UnitLevel=oldLvl
  local mage=false
  for _,h in ipairs(cns.Search("mage")) do if h.npc.n=="Ursyn Ghull" then mage=true end end
  assert(mage, "search finds a seen mage trainer")
  local mine, other=false, false
  for _,h in ipairs(cns.Unvisited()) do
    if h.npc.n=="Kym Wildmane" then mine=true end
    if h.npc.n=="Ursyn Ghull" then other=true end
  end
  print("CLASS TRAINERS", found, mage, mine, other)
  assert(mine and not other, "not-visited lists only your own class's trainer")
  -- nearest trainer button: your class, and professions only from trainers (not supply vendors)
  db.entries["vendor:7777"]={kind="vendor",npcId=7777,name="Hide Seller",title="Leatherworking Supplies",zone="Mulgore",mapID=1412,x=40,y=40,items={}}
  db.scouted[4503]={name="Brewer Bob",title="Alchemy Supplies",zone="Thunder Bluff",mapID=1456,x=40,y=40,lastSeen=1}
  db.scouted[4504]={name="Herb Teacher",title="Herbalism Trainer",zone="Thunder Bluff",mapID=1456,x=41,y=41,lastSeen=1}
  cns.OnContactsChanged()
  local names=function(k) local t={} for _,h in ipairs(cns.NearestTrainerHits(k)) do t[h.npc.n]=true end return t end
  local cl, lw, al = names("class"), names("Leatherworking"), names("Alchemy")
  assert(cl["Turak Runetotem"] and cl["Kym Wildmane"] and not cl["Ursyn Ghull"], "nearest class trainer: own class only")
  assert(lw["Chaw Stronghide"] and not lw["Hide Seller"], "nearest leatherworking trainer skips the supplies vendor")
  assert(not al["Brewer Bob"] and not al["Herb Teacher"], "alchemy: no supply vendor, no herbalism trainer")
  local opt=cns.NearestOptions(); print("NEAREST OPTS", opt[1].text, #opt)
  assert(opt[1].value=="class" and opt[1].text:find("Druid trainer: ") and opt[1].text:find("Turak") or opt[1].text:find("Kym"), "your class comes first, closest named")
  _G.ForeverArtisanContactsFrame:Show(); cns.ShowTab("search")
  cns.GoNearest("class")
  assert(cns.Pages.search.nearest, "button on the Search tab")
  local st=cns.Pages.search.status:GetText() or ""
  local r1=cns.Pages.search.rows[1].data
  print("NEAREST LIST", st, r1 and r1.right)
  assert(st:find("Druid trainers, nearest first"), "nearest list status")
  assert(r1 and (r1.npc.n=="Turak Runetotem" or r1.npc.n=="Kym Wildmane") and r1.right:find("yd") or r1.right:find("other continent"), "rows show distance")
end
-- /fa <profession>: key, alias, the person's name or a clear start all reach the module
do
  local oldBS, oldSearch, hits, searched = SlashCmdList.FABS, SlashCmdList.FASEARCH, 0, 0
  SlashCmdList.FABS=function() hits=hits+1 end
  SlashCmdList.FASEARCH=function() searched=searched+1 end
  for _,w in ipairs({"blacksmithing","bs","blacksmith","Blacksmith","black","smith"}) do SlashCmdList.FOREVERARTISAN(w) end
  SlashCmdList.FOREVERARTISAN("copper rod")
  SlashCmdList.FABS, SlashCmdList.FASEARCH = oldBS, oldSearch
  print("FA ROUTE", hits, searched)
  assert(hits==6 and searched==1, "all six reach Blacksmithing, copper rod searches contacts")
end
-- scrolling lists say how many more are below
do
  local K=ForeverArtisan.UI.Kit({}, {})
  local holder=CreateFrame("Frame")
  local rows=K.MakeRows(holder, 3, 0, false)
  for _,r in ipairs(rows) do r.GetParent=function() return holder end end
  local data={} for i=1,10 do data[i]={left="r"..i} end
  K.Fill(rows, data, 0)
  print("MORE", rows.more and rows.more._text)
  assert(rows.more and rows.more._text=="7 more below: scroll or click", "more-below hint")
  K.Fill(rows, data, 7)
  assert(rows.more._text:find("end of list"), "end of list hint")
  K.Fill(rows, {data[1]}, 0)
  -- a price (tail) stays whole at the right; the next fill without one hides it
  K.Fill(rows, {{left="Fishing Pole", right="Felicia Doan, Trade Quarter (before update)", tail="23c"}}, 0)
  assert(rows[1].tail and rows[1].tail._text=="23c" and rows[1].tail:IsShown(), "price tail shown")
  K.Fill(rows, {{left="Fishing Pole", right="Old Man Heming"}}, 0)
  assert(not rows[1].tail:IsShown(), "tail hidden without a price")
  print("PRICE TAIL ok")
end
-- minimap: one button (the FA); right-click opens the search (0.9.55), the old map-pin button is gone
do
  local mmb=_G.ForeverArtisanMinimapButton
  assert(mmb and not _G.ForeverArtisanContactsMinimapButton, "one minimap button")
  -- 0.9.55: right-click opens the /fa panel with the search box ready (it opened Trade Contacts before)
  local focused
  mmb.scripts.OnClick(mmb,"RightButton")
  local pnl=_G.ForeverArtisanPanel
  assert(pnl and pnl._shown, "right-click opens the panel")
  pnl:Hide()
  local P0=print; local out={}
  print=function(...) out[#out+1]=table.concat({...}," ") end
  ForeverArtisan.minimap("contacts"); print=P0
  assert(out[1] and out[1]:find("/fa contacts",1,true), "/fa minimap contacts says where it went")
end
-- Tauren Cultivation: ready line on herb tooltips, one nudge, per-herb level learned from your own casts
do
  local hns=loadedFrames["ForeverArtisan_Herbalism"].ns
  local CULT=99001
  local cdStart, cdDur = 0, 0
  GetSpellInfo=function(x) if x=="Cultivation" or x==CULT then return "Cultivation",nil,1,0,0,0,CULT end if x==2366 then return "Herb Gathering",nil,1,0,0,0,2366 end end
  IsPlayerSpell=function(id) return id==CULT end
  GetSpellCooldown=function() return cdStart, cdDur end
  local function tip(name) local lines={} local tt={AddLine=function(_,l) lines[#lines+1]=l end} hns.CultivationTip(tt,name) return table.concat(lines,"\n") end
  assert(hns.KnowsCultivation(), "knows cultivation")
  assert(hns.CultivationStatus():find("ready"), "status ready")
  assert(tip("Peacebloom"):find("Cultivation ready"), "ready line on tooltip")
  local before=#chat
  fire("UNIT_SPELLCAST_SENT","player","Peacebloom","g1",2366)
  fire("UNIT_SPELLCAST_SENT","player","Silverleaf","g2",2366)
  local nudges=0 for i=before+1,#chat do if chat[i]:find("Cultivation is ready") then nudges=nudges+1 end end
  print("CULT NUDGES", nudges)
  assert(nudges==1, "one nudge per ready period")
  -- too low for Kingsblood: the game's error names the level
  fire("UNIT_SPELLCAST_SENT","player","Kingsblood","g3",CULT)
  fire("UI_ERROR_MESSAGE",0,"Requires level 25")
  local ok,need=hns.CultivationLevelOK("Kingsblood")
  print("CULT KINGSBLOOD", ok, need, tip("Kingsblood"))
  assert(ok==false and need==25 and tip("Kingsblood"):find("needs level 25"), "learned level from the error")
  -- an error with no number: too low at your level
  fire("UNIT_SPELLCAST_SENT","player","Liferoot","g4",CULT)
  fire("UI_ERROR_MESSAGE",0,"Your level is too low")
  ok,need=hns.CultivationLevelOK("Liferoot")
  assert(ok==false and need==30, "rule: Liferoot 150 / 5 = level 30")
  assert(hns.CultivationRuleLevel("Peacebloom")==1 and hns.CultivationRuleLevel("Earthroot")==3 and hns.CultivationRuleLevel("Black Lotus")==60, "rule levels")
  assert(tip("Goldthorn"):find("needs level 34"), "never-tried herb shows its rule level: "..tip("Goldthorn"))
  -- a success: works at 20, cooldown starts, no ready line
  fire("UNIT_SPELLCAST_SENT","player","Mageroyal","g5",CULT)
  cdStart, cdDur = 990, 3600
  fire("UNIT_SPELLCAST_SUCCEEDED","player","g5",CULT)
  assert(hns.CultivationLevelOK("Mageroyal")==true, "worked at 20")
  assert(ForeverArtisanHerbalismDB.cultivate.casts==1, "cast counted")
  print("CULT STATUS", hns.CultivationStatus())
  assert(hns.CultivationStatus():find("60 min") and tip("Peacebloom")=="", "on cooldown")
  -- ready again: speaks only if you picked a herb in the last 10 minutes
  do
    local oT, oGT = C_Timer, GetTime
    local now = 5000
    GetTime=function() return now end
    C_Timer={After=function(d,fn) if d>600 then cdStart, cdDur = 0, 0 end fn() end, NewTicker=oT.NewTicker}
    cdStart, cdDur = now - 10, 900
    local b=#chat
    fire("UNIT_SPELLCAST_SUCCEEDED","player","g6",CULT)
    local spoke=false for i=b+1,#chat do if chat[i]:find("ready again") then spoke=true end end
    assert(not spoke, "no herb picked lately: quiet")
    cdStart, cdDur = now - 10, 900
    fire("UNIT_SPELLCAST_SENT","player","Peacebloom","g7",2366)
    b=#chat
    fire("UNIT_SPELLCAST_SUCCEEDED","player","g8",CULT)
    spoke=false for i=b+1,#chat do if chat[i]:find("ready again") then spoke=true end end
    assert(spoke, "gathering: says ready again")
    C_Timer, GetTime = oT, oGT
    cdStart, cdDur = 990, 3600
  end
  run("FAHERB","cultivation")
  run("FAHERB","cultivation off")
  cdStart, cdDur = 0, 0
  assert(tip("Peacebloom")=="", "off: no line"); run("FAHERB","cultivation on")
  -- a character without the spell hears nothing
  IsPlayerSpell=function() return false end
  assert(not hns.KnowsCultivation() and tip("Peacebloom")=="" and hns.CultivationStatus()==nil, "not known: silent")
  GetSpellInfo=nil IsPlayerSpell=nil GetSpellCooldown=nil
end
-- Camping: your camp item per profession, kits by Cooking, cooldown after placing, reminder at a fire
do
  local cp=loadedFrames["ForeverArtisan_Camping"].ns
  local rows=cp.Rows()
  local fish for _,r in ipairs(rows) do if r.prof=="Fishing" then fish=r end end
  print("CAMP ROWS", #rows, fish and fish.now, fish and fish.next, fish and fish.nextAt)
  assert(fish and fish.now=="Fish Bowl" and fish.next=="Fishing Rack" and cp.NextText(fish)=="Fishing Rack: needs a Blueprint", "skill 150, no Blueprint item: tier 1")
  local kits,cook=cp.KitRows()
  assert(cook==150 and kits[1].state=="use" and kits[2].state=="use" and kits[3].state=="low", "kits by cooking 150")
  assert(cp.CampItem("Anarchist's Workbench").prof=="Engineering" and cp.CampItem("Trapper's Workbench").prof=="Skinning", "workbench names")
  assert(cp.Left()==0 and cp.Status():find("ready"), "ready at start")
  -- a Fish Bowl in the bags, placed at a fire
  local oldNum,oldLink=GetContainerNumSlots,GetContainerItemLink
  GetContainerNumSlots=function(b) return b==0 and 1 or 0 end
  cp.InvalidateBags()
  GetContainerItemLink=function() return "|cffffffff|Hitem:990001::|h[Fish Bowl]|h|r" end
  cp.InvalidateBags()
  local AURA=false
  UnitBuff=function(_,i) if AURA and i==1 then return "Campfire Nearby" end end
  local before=#chat
  AURA=true; fire("UNIT_AURA","player")
  local nudged=false for i=before+1,#chat do if chat[i]:find("Your Fish Bowl %(%+stats%) is ready") then nudged=true end end
  print("CAMP NUDGE", nudged, cp.AtFire())
  assert(nudged and cp.AtFire(), "reminder at the fire")
  -- placed by a cast with a different name: seen when the Fish Bowl leaves the bags at the fire
  fire("BAG_UPDATE_DELAYED") -- the bowl is in the bags
  GetSpellInfo=function(id) if id==77001 then return "Set Up Camp Feature" end end
  fire("UNIT_SPELLCAST_SUCCEEDED","player","g",77001)
  assert(cp.Left()==0, "cast name alone doesn't match")
  GetContainerItemLink=function() return nil end
  cp.InvalidateBags()
  fire("BAG_UPDATE_DELAYED")
  print("CAMP CASTNAMES", ForeverArtisanCampingDB.castNames and ForeverArtisanCampingDB.castNames["Set Up Camp Feature"])
  assert(ForeverArtisanCampingDB.castNames["Set Up Camp Feature"]=="Fish Bowl", "learned the cast name")
  GetContainerItemLink=function() return "|cffffffff|Hitem:990001::|h[Fish Bowl]|h|r" end
  cp.InvalidateBags()
  print("CAMP STATUS", cp.Status())
  assert(cp.Left()>3500 and cp.Status():find("placed Fish Bowl"), "cooldown after placing")
  assert(cp.KitLeft()==nil, "no kit in bags")
  GetContainerItemLink=function() return "|cffffffff|Hitem:990002::|h[Basic Campfire Kit]|h|r" end
  cp.InvalidateBags()
  GetItemCooldown=function() return 900, 300 end
  print("CAMP KIT", cp.KitLeft())
  assert(cp.KitLeft()>150, "campfire kit's own 5-minute cooldown")
  GetItemCooldown=nil
  GetContainerItemLink=function() return "|cffffffff|Hitem:990001::|h[Fish Bowl]|h|r" end
  cp.InvalidateBags()
  AURA=false; fire("UNIT_AURA","player"); AURA=true
  before=#chat; fire("UNIT_AURA","player")
  for i=before+1,#chat do assert(not chat[i]:find("is ready"), "no reminder while on cooldown") end
  -- Craft: opens the profession window on the camp item's recipe
  do
    local oldT, oldAfter = C_TradeSkillUI, C_Timer.After
    local opened, picked
    C_Timer.After=function(_,fn) fn() end
    C_TradeSkillUI={OpenTradeSkill=function(line) opened=line; _G.ProfessionsFrame=_G.ProfessionsFrame or CreateFrame("Frame"); ProfessionsFrame:Show() end,
      GetAllRecipeIDs=function() return {501,502} end,
      GetRecipeInfo=function(id) return {name=(id==502) and "Fish Bowl" or "Raw Fish"} end,
      OpenRecipe=function(id) picked=id end}
    cp.OpenCraft("Fishing",356,"Fish Bowl")
    print("CAMP CRAFT", opened, picked)
    assert(opened==356 and picked==502, "craft opens the window on the recipe")
    -- another profession's window already open: still switches
    opened=nil; cp.OpenCraft("Skinning",393,"Camp Chair"); assert(opened==393, "switches to Skinning")
    ProfessionsFrame:Hide()
    C_TradeSkillUI={}
    local before=#chat
    cp.OpenCraft("Fishing",356,"Fish Bowl")
    assert(chat[#chat]:find("Open your Fishing window"), "hint when the window won't open")
    C_TradeSkillUI, C_Timer.After = oldT, oldAfter
  end
  -- materials: seed reagents counted from the bags; Craft is gray without them
  do
    local oldLink=GetContainerItemLink
    local can, lines = cp.CanMake("Fish Bowl", {})
    assert(can==0 and lines[1]:find("0/1") and lines[1]:find("Raw Brilliant Smallfish"), "no mats")
    can = cp.CanMake("Camp Chair", {["light leather"]=7, ["simple wood"]=5})
    assert(can==2, "camp chair: 7 leather / 3, 5 wood / 2 -> 2")
    assert(cp.CanMake("Molten Foundry")==nil, "unknown reagents")
    GetContainerItemLink=function(_,s) return "|cffffffff|Hitem:1::|h[Raw Brilliant Smallfish]|h|r" end
    cp.InvalidateBags()
    local fish for _,r in ipairs(cp.Rows()) do if r.prof=="Fishing" then fish=r end end
    print("CAMP MATS", fish.can, fish.mats and fish.mats[1])
    assert(fish.can==0, "fish but no vial")
    GetContainerItemLink=oldLink
    cp.InvalidateBags()
  end
  run("FACAMP","status"); run("FACAMP","debug"); run("FACAMP","reminder"); run("FACAMP","reminder")
  GetContainerNumSlots,GetContainerItemLink=oldNum,oldLink
  cp.InvalidateBags()
  UnitBuff=nil GetSpellInfo=nil
end
-- what's new: fresh install stays quiet and records the version; an update prints the releases since
do
  assert(ForeverArtisanSettings.lastVersion==ForeverArtisan.Version(), "fresh install records the version")
  local out={} local P=print
  print=function(...) local t={} for i=1,select("#",...) do t[#t+1]=tostring(select(i,...)) end out[#out+1]=table.concat(t," ") end
  ForeverArtisanSettings.lastVersion="0.9.8"
  fire("PLAYER_LOGIN")
  local txt=table.concat(out,"\n")
  print=P
  -- the three newest up to the running version (whatever it is now)
  local cur=ForeverArtisan.Version()
  local _, nShown = txt:gsub("|cffd4a94e0%.9%.%d+|r", "")
  assert(txt:find("What's new") and txt:find(cur, 1, true) and nShown==3 and not txt:find("Gamepad UI"), "update prints the last three releases: "..txt)
  assert(txt:find("foreverartisan.app/bug", 1, true), "news ends with the bug line")
  assert(ForeverArtisanSettings.lastVersion==ForeverArtisan.Version(), "remembers the new version")
  out={} print=function(...) out[#out+1]=table.concat({...}," ") end
  fire("PLAYER_LOGIN")
  print=P
  assert(not table.concat(out,"\n"):find("What's new"), "same version stays quiet")
  out={} print=function(...) out[#out+1]=table.concat({...}," ") end
  run("FOREVERARTISAN","new")
  print=P
  assert(table.concat(out,"\n"):find(ForeverArtisan.Version(), 1, true), "/fa new prints it")
  print("NEWS ok")
end
-- hidden ("secret") values: events carrying them are skipped, their errors dropped, other errors still raised
do
  local FA=ForeverArtisan
  local SECRET=setmetatable({},{__tostring=function() return "<secret>" end})
  local old=issecretvalue
  issecretvalue=function(v) return v==SECRET end
  local calls=0
  local fr={scripts={},GetScript=function(s,n) return s.scripts[n] end,SetScript=function(s,n,fn) s.scripts[n]=fn end}
  fr.scripts.OnEvent=function(_,e,a) calls=calls+1; if e=="BOOM" then error("attempt to compare a secret value") end; if e=="BUG" then error("real bug") end end
  FA.GuardEvents(fr)
  local before=FA.secretSkips
  fr.scripts.OnEvent(fr,"UNIT_SPELLCAST_SENT",SECRET)
  assert(calls==0 and FA.secretSkips==before+1, "event with a hidden argument is skipped")
  fr.scripts.OnEvent(fr,"BOOM","x")
  assert(calls==1 and FA.secretSkips==before+2, "hidden-value error dropped")
  local ok=pcall(fr.scripts.OnEvent,fr,"BUG","x")
  assert(not ok, "other errors still surface")
  assert(FA.IsSecret(SECRET) and not FA.IsSecret("a") and FA.AnySecret(1,SECRET) and not FA.AnySecret(1,2), "helpers")
  issecretvalue=old
  print("SECRET GUARD ok")
end
-- names in town: Core owns the switch and titles; Trade Contacts only adds known titles and relevance
do
  local FA=ForeverArtisan
  assert(type(FA.TownNamesOn)=="function" and type(FA.SetTownNames)=="function" and type(FA.NpcTitle)=="function", "Core has names in town")
  local was=FA.TownNamesOn()
  -- /fa titles off|on changes only the titles, never the player's nameplate settings
  local cv={nameplateShowFriends="0", nameplateShowFriendlyNPCs="1"}
  local oldGet, oldSet = GetCVar, SetCVar
  local sets=0
  GetCVar=function(k) return cv[k] end
  SetCVar=function(k,v) sets=sets+1; cv[k]=v end
  FA.SetTownNames(false,true); assert(FA.TownNamesOn()==false, "titles off")
  FA.SetTownNames(true,true); assert(FA.TownNamesOn()==true, "titles on")
  assert(sets==0, "titles never touch nameplate settings")
  assert(not FA.FriendlyPlatesOn(), "either setting off = plates off")
  local st, off = FA.TownStatus()
  assert(off and st:find("nameplates are off"), "status says plates are off")
  local cn=loadedFrames["ForeverArtisan_Contacts"].ns
  assert(not cn.ScoutOn(), "Trade Contacts knows scouting needs the plates")
  FA.TurnOnFriendlyPlates()
  assert(cv.nameplateShowFriends=="1" and cv.nameplateShowFriendlyNPCs=="1" and FA.FriendlyPlatesOn() and cn.ScoutOn(), "turn on, only when asked")
  st, off = FA.TownStatus(); assert(not off and st:find("Job titles show"), "status when on")
  for _,c in ipairs({"","titles","titles off","titles on","nameplates",""}) do SlashCmdList.FOREVERARTISAN(c) end
  assert(FA.TownNamesOn()==true, "/fa titles on")
  SlashCmdList.FOREVERARTISAN("contacts scout"); SlashCmdList.FOREVERARTISAN("contacts todo")
  -- 0.9.25: /fa nameplates off undoes it, and the in-town reminder stays quiet after that
  SlashCmdList.FOREVERARTISAN("nameplates off")
  assert(cv.nameplateShowFriends=="0" and cv.nameplateShowFriendlyNPCs=="0" and not FA.FriendlyPlatesOn() and ForeverArtisanSettings.platesOffPick, "nameplates off")
  SlashCmdList.FOREVERARTISAN("nameplates")
  assert(FA.FriendlyPlatesOn() and not ForeverArtisanSettings.platesOffPick, "and back on")
  print("0.9.25 nameplates off ok")
  GetCVar, SetCVar = oldGet, oldSet
  -- an older install that had turned it off in Trade Contacts keeps it off
  -- automatic: on by itself, off when a nameplate addon like Plater runs, and the old switch doesn't count
  local oldLoaded=C_AddOns.IsAddOnLoaded
  local running={}
  C_AddOns.IsAddOnLoaded=function(n) return running[n]==true end
  ForeverArtisanSettings.titlesPick=nil; ForeverArtisanContactsDB.scoutOff=true
  assert(FA.TownNamesOn()==true and FA.OtherPlatesAddon()==nil, "auto, old switch ignored")
  running.Plater=true
  assert(FA.OtherPlatesAddon()=="Plater" and FA.TownNamesOn()==false, "leaves titles to Plater")
  assert(FA.TownStatus():find("Plater runs your nameplates"), "says why")
  FA.SetTownNames(true,true); assert(FA.TownNamesOn()==true, "player can still pick on")
  FA.SetTownNames(nil,true); assert(FA.TownNamesOn()==false, "back to auto")
  SlashCmdList.FOREVERARTISAN("titles"); SlashCmdList.FOREVERARTISAN("titles auto")
  C_AddOns.IsAddOnLoaded=oldLoaded
  FA.SetTownNames(was,true)
  assert(FA.KnownTitle and FA.KnownTitle(888)=="Journeyman Alchemist", "Trade Contacts supplies saved titles")
  assert(FA.TitleRelevant and FA.TitleRelevant("Journeyman Alchemist") and not FA.TitleRelevant("Innkeeper"), "crafting titles are gold")
  local lines={} local tt={AddLine=function(_,l) lines[#lines+1]=l end}
  FA.TownNamesTip(tt)
  local txt=table.concat(lines,"\n")
  assert(txt:find("Leatherworking Trainer") and txt:find("NPCs seen so far") and txt:find("nameplates"), "tooltip, with the Trade Contacts part")
  print("TOWN NAMES ok")
end
-- gathering still counts when the cast events never arrive: ore or a herb looted from a world object
do
  local mn=loadedFrames["ForeverArtisan_Mining"].ns
  local hb=loadedFrames["ForeverArtisan_Herbalism"].ns
  local mdb,hdb=mn.DB(),hb.DB()
  local sv={GetTime,GetNumLootItems,GetLootSlotLink,GetLootSourceInfo,GetLootSlotInfo}
  local clock=5000
  GetTime=function() return clock end
  GetNumLootItems=function() return 1 end
  local function loot(id,name,src) clock=clock+10
    GetLootSlotLink=function() return "|cffffffff|Hitem:"..id.."|h["..name.."]|h|r" end
    GetLootSlotInfo=function() return 0,name,1,nil,1 end
    GetLootSourceInfo=function() return src end
    fire("LOOT_OPENED") end
  local m0,h0=mdb.sinceUp or 0,hdb.sinceUp or 0
  loot(2770,"Copper Ore","GameObject-0-1-2-3-1731-0001")
  assert((mdb.sinceUp or 0)==m0+1, "mined node counted without cast events")
  loot(2770,"Copper Ore","Creature-0-1-2-3-2735-0001")
  assert((mdb.sinceUp or 0)==m0+1, "ore off a mob is not a mined node")
  loot(2447,"Peacebloom","GameObject-0-1-2-3-1617-0001")
  assert((hdb.sinceUp or 0)==h0+1, "picked herb counted without cast events")
  assert(mdb.raw[#mdb.raw].node=="Copper Vein", "node name from the ore")
  local sk=loadedFrames["ForeverArtisan_Skinning"].ns
  local sdb=sk.DB() local s0=sdb.sinceUp or 0
  loot(2318,"Light Leather","Creature-0-1-2-3-1985-0001")
  assert((sdb.sinceUp or 0)==s0+1, "skin counted without cast events")
  -- a normal corpse loot with coins in it is not a skin
  local oldLink=GetLootSlotLink
  GetNumLootItems=function() return 2 end
  clock=clock+10
  GetLootSlotLink=function(i) if i==1 then return "|Hitem:2318|h[Light Leather]|h" end end
  fire("LOOT_OPENED")
  assert((sdb.sinceUp or 0)==s0+1, "corpse loot with coins is not a skin")
  GetNumLootItems=function() return 1 end
  GetTime,GetNumLootItems,GetLootSlotLink,GetLootSourceInfo,GetLootSlotInfo=sv[1],sv[2],sv[3],sv[4],sv[5]
  -- auto loot with no loot window: the "You receive loot" line counts the node (ore + stone = one node)
  do
    local oldG,oldT=UnitGUID,GetTime
    GetTime=function() return clock end
    UnitGUID=function(u) if u=="player" then return "Player-1-ME" end end
    clock=clock+10
    local m1,items1=mdb.sinceUp or 0,#mdb.raw
    fire("UNIT_SPELLCAST_SENT","player","Copper Vein","Cast-1",2575)
    fire("UNIT_SPELLCAST_SUCCEEDED","player","Cast-1",2575)
    local function line(msg,guid) fire("CHAT_MSG_LOOT",msg,"Me","","","Me","",0,0,"",0,201,guid or "Player-1-ME") end
    line("You receive loot: |cffffffff|Hitem:2770::::::::14:::::|h[Copper Ore]|h|rx2.")
    line("You receive loot: |cffffffff|Hitem:2835::::::::14:::::|h[Rough Stone]|h|r.")
    assert((mdb.sinceUp or 0)==m1+1 and #mdb.raw==items1+1, "one node from the loot lines")
    local e=mdb.raw[#mdb.raw]
    assert(#e.items==2 and e.items[1].n==2 and e.node=="Copper Vein", "ore and stone on the same node")
    clock=clock+10
    line("You receive loot: |cffffffff|Hitem:2770::::::::14:::::|h[Copper Ore]|h|r.")
    assert((mdb.sinceUp or 0)==m1+1, "loot with no cast before it is not a node")
    clock=clock+10
    fire("UNIT_SPELLCAST_SENT","player","Copper Vein","Cast-2",2575)
    fire("UNIT_SPELLCAST_SUCCEEDED","player","Cast-2",2575)
    line("Someone receives loot: |cffffffff|Hitem:2770::::::::14:::::|h[Copper Ore]|h|r.","Player-1-OTHER")
    assert((mdb.sinceUp or 0)==m1+1, "someone else's loot doesn't count")
    local h1=hdb.sinceUp or 0
    clock=clock+10
    fire("UNIT_SPELLCAST_SENT","player","Peacebloom","Cast-3",2366)
    fire("UNIT_SPELLCAST_SUCCEEDED","player","Cast-3",2366)
    line("You receive loot: |cffffffff|Hitem:2447::::::::14:::::|h[Peacebloom]|h|rx3.")
    assert((hdb.sinceUp or 0)==h1+1, "herb from the loot line")
    UnitIsDead=UnitIsDead or function() return true end
    local sdb2=loadedFrames["ForeverArtisan_Skinning"].ns.DB() local k1=sdb2.sinceUp or 0
    clock=clock+10
    fire("UNIT_SPELLCAST_SENT","player","Mangy Wolf","Cast-4",8613)
    fire("UNIT_SPELLCAST_SUCCEEDED","player","Cast-4",8613)
    line("You receive loot: |cffffffff|Hitem:2318::::::::14:::::|h[Light Leather]|h|r.")
    assert((sdb2.sinceUp or 0)==k1+1, "skin from the loot line")
    -- 0.9.23: auto loot opens the loot window already empty, then the chat line still counts the node
    local oldN=GetNumLootItems; GetNumLootItems=function() return 0 end
    for _,c in ipairs({ {hdb,"Peacebloom",2366,"|cnIQ1:|Hitem:2447::::::::14:::::|h[Peacebloom]|h|r."},
                        {mdb,"Copper Vein",2575,"|cnIQ1:|Hitem:2770::::::::14:::::|h[Copper Ore]|h|r."},
                        {sdb2,"Mangy Wolf",8613,"|cnIQ1:|Hitem:2318::::::::14:::::|h[Light Leather]|h|r."} }) do
      local before=c[1].sinceUp or 0
      clock=clock+10
      fire("UNIT_SPELLCAST_SENT","player",c[2],"Cast-E"..c[3],c[3])
      fire("UNIT_SPELLCAST_SUCCEEDED","player","Cast-E"..c[3],c[3])
      fire("LOOT_OPENED")
      line("You receive loot: "..c[4])
      assert((c[1].sinceUp or 0)==before+1, "empty loot window, node still counted from chat: "..c[2])
    end
    GetNumLootItems=oldN
    print("0.9.23 empty loot window ok (herb, ore, skin)")
    UnitGUID,GetTime=oldG,oldT
  end
  SlashCmdList.FAMINING("debug")
  GetNumLootItems=function() return 1 end
  GetLootSlotLink=function() return "|Hitem:2770|h[Copper Ore]|h" end
  GetLootSourceInfo=function() return "GameObject-1" end
  GetLootSlotInfo=function() return 0,"Copper Ore",2 end
  fire("LOOT_OPENED") fire("UNIT_SPELLCAST_SENT","player","Copper Vein","guid",2575)
  SlashCmdList.FAMINING("debug")
  GetNumLootItems,GetLootSlotLink,GetLootSourceInfo,GetLootSlotInfo=sv[2],sv[3],sv[4],sv[5]
  print("GATHER FALLBACK ok (mining, herbalism, skinning)")
end
-- material prices for crafting plans: works with no other addon; Auctionator and vendors when there
do
  local FA=ForeverArtisan
  assert(FA.ItemPrice(4306)==nil, "no price before you've seen one")
  local lw=loadedFrames["ForeverArtisan_Leatherworking"].ns
  assert(lw.ShopCostText({{id=4306,name="Silk Cloth",need=4,have=0}}):find("No prices yet"), "says how to get prices")
  -- an Auction House page you looked at (Classic-style)
  GetNumAuctionItems=function() return 2 end
  GetAuctionItemInfo=function(_,i)
    if i==1 then return "Silk Cloth",nil,20,1,true,0,"",0,0,4000,0,nil,nil,"a",nil,0,4306,true end
    return "Silk Cloth",nil,5,1,true,0,"",0,0,750,0,nil,nil,"b",nil,0,4306,true
  end
  fire("AUCTION_ITEM_LIST_UPDATE")
  local p,src,age=FA.ItemPrice(4306)
  assert(p==150 and src=="your Auction House visits" and age==0, "cheapest per unit remembered: "..tostring(p))
  -- the newer Auction House
  C_AuctionHouse={GetBrowseResults=function() return {{itemKey={itemID=2589},minPrice=40}} end}
  fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
  assert(FA.ItemPrice(2589)==40, "browse results remembered")
  -- listen test: counts what it heard, including a full-scan (replicate) list read in slices
  C_AuctionHouse={GetNumReplicateItems=function() return 2500 end,
    GetReplicateItemInfo=function(i) return "x",nil,3,1,true,1,0,0,0,100,0,nil,nil,"o",nil,0,50000+(i%1200),true end}
  fire("REPLICATE_ITEM_LIST_UPDATE")
  assert(FA.AHTest.replicate==2500 and FA.AHTest.replicateRead==2500, "full scan read: "..FA.AHTest.replicateRead)
  assert(FA.AHTest.nIds>=1200 and FA.AHTest.withQty>=1200, "distinct items heard: "..FA.AHTest.nIds)
  -- 0.9.26: the scan fires the event thousands of times; only one walk runs, plus one at the end
  do
    local q, oldT = {}, C_Timer
    C_Timer={After=function(_,fn) q[#q+1]=fn end, NewTicker=function() return {Cancel=function() end} end}
    local before=FA.AHTest.replicateRead
    for _=1,50 do fire("REPLICATE_ITEM_LIST_UPDATE") end
    local guard=0
    while #q>0 and guard<1000 do local fn=table.remove(q,1); fn(); guard=guard+1 end
    C_Timer=oldT
    assert(FA.AHTest.replicateRead-before==5000, "one walk plus one final walk, not 50: "..(FA.AHTest.replicateRead-before))
  end
  local outT={} local P0=print print=function(...) outT[#outT+1]=table.concat({...}," ") end
  run("FOREVERARTISAN","ahtest") print=P0
  local rep=table.concat(outT,"\n")
  assert(rep:find("REPLICATE_ITEM_LIST_UPDATE x51") and rep:find("full%-scan list: 2500"), "report: "..rep)
  run("FOREVERARTISAN","ahtest reset")
  assert(FA.AHTest.nIds==0, "reset")
  print("AH LISTEN TEST ok")
  C_AuctionHouse=nil GetNumAuctionItems=nil GetAuctionItemInfo=nil
  -- Auctionator, when installed, is used first
  Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) if id==4306 then return 120 end end,
    GetAuctionAgeByItemID=function() return 2 end}}}
  p,src,age=FA.ItemPrice(4306)
  assert(p==150 and src=="your Auction House visits", "your visit today beats a 2-day-old Auctionator scan")
  Auctionator.API.v1.GetAuctionAgeByItemID=function() return 0 end
  p,src,age=FA.ItemPrice(4306)
  assert(p==120 and src=="Auctionator" and age==0, "same day: Auctionator")
  -- a vendor in Trade Contacts wins when cheaper
  local oldV=FA.Vendors
  FA.Vendors={hitsForLink=function() return {{npc={n="Tamar"},item={id=4306,p=500,stack=5}}} end}
  p,src=FA.ItemPrice(4306,"Silk Cloth")
  assert(p==100 and src=="vendor", "cheaper vendor wins")
  -- 0.9.42: a trainer teaching a recipe with the item's name isn't a vendor (Cerulean Dye: 1s 50c to learn)
  FA.Vendors={hitsForLink=function() return {{npc={n="Trainer"},item={n="Silk Cloth",p=50,train=true}}} end}
  p,src=FA.ItemPrice(4306,"Silk Cloth")
  assert(p==120 and src=="Auctionator", "training cost is not a price: "..tostring(p).." "..tostring(src))
  FA.Vendors=oldV Auctionator=nil
  -- every recipe the built-in trainers teach: its name never gets a price from the trainer
  local taught=0
  if FA.Vendors and FA.Vendors.hitsForLink then
    for _,nm in ipairs({"Bolt of Woolen Cloth","Bolt of Silk Cloth","Cured Light Hide","Cured Heavy Hide","Coarse Grinding Stone","Sulfuric Acid","Coarse Blasting Powder","Handful of Copper Bolts","Cerulean Dye","Minor Mana Potion"}) do
      local isTrain=false
      for _,h in ipairs(FA.Vendors.hitsForLink(nil,nm)) do if h.item and h.item.train then isTrain=true end end
      if isTrain then taught=taught+1
        local pp,ss=FA.ItemPrice(nil,nm)
        assert(pp==nil, nm.." priced from a trainer: "..tostring(pp).." "..tostring(ss))
      end
    end
  end
  assert(taught>=1, "the built-in trainers teach these: "..taught)
  -- the shopping list total
  local list={{id=4306,name="Silk Cloth",need=10,have=2,price=150,priceAge=3},{id=2321,name="Fine Thread",need=4,have=0},
    {id=4305,name="Bolt of Silk Cloth",need=5,have=0,craft=5}}
  local total,unpriced,oldest,buying=lw.ShopCost(list)
  assert(total==1200 and unpriced==1 and oldest==3 and buying==2, "cost counts only what you still buy")
  local t=lw.ShopCostText(list)
  print("COST", t)
  assert(t:find("up to 3 days old") and t:find("1 item with no price"), "cost line")
  -- clicking a row types into the Auction House search box, nothing more
  local typed
  AuctionFrame={IsShown=function() return true end} BrowseName={SetText=function(_,x) typed=x end}
  assert(FA.SearchAH("Silk Cloth") and typed=="Silk Cloth", "fills the search box")
  AuctionFrame=nil BrowseName=nil
  assert(not FA.SearchAH("Silk Cloth"), "nothing when the Auction House is closed")
  print("PRICES ok")
end
-- plans include recipes a trainer you've met still teaches
do
  local FA=ForeverArtisan
  local fa=loadedFrames["ForeverArtisan_FirstAid"].ns
  local recs=fa.CharRec().recipes
  recs["Test Bandage"]={name="Test Bandage",learned=false,grayAt=240,itemId=999001,reagents={{id=2589,name="Linen Cloth",n=1}}}
  local oldV=FA.Vendors
  FA.Vendors={hitsForLink=function(_,name)
    if name=="Test Bandage" then return {{npc={n="Arnok",s="Undercity"},item={n="Test Bandage",train=true,sk="First Aid 150",p=180}}} end
    return {} end}
  local t=FA.TrainableRecipe("First Aid","Test Bandage")
  assert(t and t.at==150 and t.cost==180 and t.who=="Arnok (Undercity)", "trainer on file")
  assert(FA.TrainableRecipe("Cooking","Test Bandage")==nil, "another profession's trainer doesn't count")
  local steps,shop,stuck,_,_,hint=fa.Plan(170)
  local trainStep,trainLine
  for _,st in ipairs(steps) do if st.train then trainStep=st end end
  for _,e in ipairs(shop) do if e.train then trainLine=e end end
  assert(trainStep and trainStep.r.name=="Test Bandage", "plan uses the recipe you can train")
  assert(trainLine and trainLine.name=="Train Test Bandage" and trainLine.price==180 and trainLine.source:find("Arnok"), "shopping list says where to train")
  assert(shop[1]==trainLine, "training comes first on the list")
  assert(recs["Test Bandage"].learned==false, "the saved recipe stays unlearned")
  -- no trainer on file: a hint instead
  FA.Vendors={hitsForLink=function() return {} end}
  steps,shop,stuck,_,_,hint=fa.Plan(300)
  assert(stuck and hint and hint:find("trainer"), "hint to visit a trainer: "..tostring(hint))
  FA.Vendors=oldV recs["Test Bandage"]=nil
  -- the crafting template does the same
  local lw=loadedFrames["ForeverArtisan_Leatherworking"].ns
  local lr=lw.CharRec().recipes
  lr["Test Belt"]={name="Test Belt",learned=false,grayAt=240,itemId=999002,reagents={{id=2318,name="Light Leather",n=2}}}
  FA.Vendors={hitsForLink=function(_,name)
    if name=="Test Belt" then return {{npc={n="Shelene"},item={n="Test Belt",train=true,sk="Leatherworking 150",p=500}}} end
    return {} end}
  steps,shop=lw.Plan(170)
  local found
  for _,e in ipairs(shop) do if e.train and e.name=="Train Test Belt" then found=e end end
  assert(found and found.price==500, "template plan trains too")
  local total=lw.ShopCost(shop)
  assert(total>=500, "training cost counts in the total")
  FA.Vendors=oldV lr["Test Belt"]=nil
  print("TRAINABLE ok")
end
-- colors you've seen move the guess; close recipes go to the cheaper one per skill point
do
  local FA=ForeverArtisan
  -- bands: guessed 40/20 below gray until you've seen better
  local r={name="Linen",grayAt=60}
  local y,g=FA.RecipeBands(r,60) assert(y==20 and g==40, "default guess")
  FA.NoteRecipeColor(nil,{name="Linen",grayAt=60,color="orange",scanSkill=21}) -- no old: nothing kept but this scan
  local a={name="Linen",grayAt=60,color="orange",scanSkill=21} FA.NoteRecipeColor(nil,a)
  local b={name="Linen",grayAt=60,color="orange",scanSkill=29} FA.NoteRecipeColor(a,b)
  assert(b.seen.o==29, "highest orange kept")
  y,g=FA.RecipeBands(b,60) assert(y==30 and g==40, "yellow moves past what you saw: "..y)
  assert(math.abs(FA.FadeChance(b,60,30)-1)<1e-9 and math.abs(FA.FadeChance(b,60,45)-0.5)<1e-9, "chance falls from yellow to gray")
  local c={name="Linen",grayAt=60,color="green",scanSkill=36} FA.NoteRecipeColor(b,c)
  y,g=FA.RecipeBands(c,60) assert(y==30 and g==36, "green seen early pulls green in")
  local d={name="Linen",grayAt=75,color="yellow",scanSkill=40} FA.NoteRecipeColor(c,d)
  assert(d.seen.o==nil and d.seen.ylo==40, "a new gray level starts over")
  local fa=loadedFrames["ForeverArtisan_FirstAid"].ns
  assert(fa.ColorFor({learned=true,grayAt=60,seen={o=29}},25)=="orange", "First Aid uses what you've seen")
  -- picking
  local cheap,dear={name="cheap"},{name="dear"}
  local price={cheap=23,dear=31}
  local function M(r) return price[r.name] end
  local pick=FA.PickRecipe({{r=dear,ch=1,score=1},{r=cheap,ch=0.95,score=0.95}},M)
  assert(pick.r==cheap, "close enough: cheaper per point wins")
  pick=FA.PickRecipe({{r=dear,ch=1,score=1},{r=cheap,ch=0.5,score=0.5}},M)
  assert(pick.r==dear, "far apart: the better chance wins")
  price.cheap=nil
  pick=FA.PickRecipe({{r=dear,ch=1,score=1},{r=cheap,ch=0.95,score=0.95}},M)
  assert(pick.r==dear, "no price: the better chance wins")
  price.cheap=23
  pick=FA.PickRecipe({{r=dear,ch=1,score=1.15,bag=true},{r=cheap,ch=1,score=1}},M)
  assert(pick.r==dear, "what you can make from your bags still comes first")
  -- money through things you make yourself
  local bolt={name="Bolt",makes=1,reagents={{id=2589,name="Linen Cloth",n=2}}}
  local shirt={name="Shirt",reagents={{id=2996,name="Bolt",n=3}}}
  local oldIP=FA.ItemPrice
  FA.ItemPrice=function(id) if id==2589 then return 10 end end
  assert(FA.CraftMoney(shirt,{[2996]=bolt})==60, "counts through crafted materials")
  assert(FA.CraftMoney(shirt,nil)==nil, "unknown price: nil")
  FA.ItemPrice=oldIP
  print("CHEAPEST ok")
end
-- training lines: what you can learn now in one line, the rest by the skill you learn it at
do
  local FA=ForeverArtisan
  local shop={
    {name="Train Wool Bandage",train={at=80,who="Nurse Neela"},price=250,source="x"},
    {name="Train Lesser Healing Potion",train={at=55,who="Nurse Neela"},price=150,source="x"},
    {name="Train Heavy Linen Bandage",train={at=40,who="Nurse Neela"},price=100,source="x"},
    {name="Train Simple Poultice",train={at=90},price=250,source="x"},
    {name="Linen Cloth",need=2,have=0},
  }
  local rows=FA.TrainShopRows(shop,55)
  assert(#rows==3, "now + 2 later: "..#rows)
  assert(rows[1].left:find("Train now: Heavy Linen Bandage, Lesser Healing Potion") or rows[1].left:find("Train now: Lesser Healing Potion, Heavy Linen Bandage"), rows[1].left)
  assert(rows[1].right:find("2 to learn") and rows[1].right:find("2s 50c"), rows[1].right)
  assert(rows[1].tip:find("Nurse Neela"), "who to see")
  assert(rows[2].left:find("Wool Bandage") and rows[2].right:find("at 80"), "soonest next")
  assert(rows[3].left:find("Simple Poultice") and rows[3].right:find("at 90"), "then later")
  assert(#FA.TrainShopRows(shop,10)==4, "nothing learnable yet: one line each")
  -- the plan's shopping list puts training in that order too
  local fa=loadedFrames["ForeverArtisan_FirstAid"].ns
  local recs=fa.CharRec().recipes
  recs["T1"]={name="T1",learned=false,grayAt=200,itemId=999011,reagents={{id=2589,name="Linen Cloth",n=1}}}
  recs["T2"]={name="T2",learned=false,grayAt=260,itemId=999012,reagents={{id=2589,name="Linen Cloth",n=1}}}
  local oldV=FA.Vendors
  FA.Vendors={hitsForLink=function(_,name)
    if name=="T1" then return {{npc={n="A"},item={n="T1",train=true,sk="First Aid 160",p=1}}} end
    if name=="T2" then return {{npc={n="A"},item={n="T2",train=true,sk="First Aid 150",p=1}}} end
    return {} end}
  local _,sh=fa.Plan(240)
  local order={}
  for _,e in ipairs(sh) do if e.train then order[#order+1]=e.train.at end end
  for k=2,#order do assert(order[k-1]<=order[k], "train lines by skill") end
  FA.Vendors=oldV recs["T1"]=nil recs["T2"]=nil
  print("TRAIN ORDER ok")
end
-- the Progress tab draws in every crafting window, at normal height and dragged taller
do
  local n=0
  for _,f in ipairs(frames) do
    if f._text=="Progress" and f.scripts.OnClick then
      local ok,err=pcall(f.scripts.OnClick,f) assert(ok,"progress tab: "..tostring(err)) n=n+1
    end
  end
  assert(n>=8, "progress tabs clicked: "..n)
  local sized=0
  for _,f in ipairs(frames) do
    if f.scripts.OnSizeChanged then
      local ok,err=pcall(f.scripts.OnSizeChanged,f,470,820) assert(ok,"taller: "..tostring(err))
      ok,err=pcall(f.scripts.OnSizeChanged,f,470,578) assert(ok,"back: "..tostring(err))
      sized=sized+1
    end
  end
  assert(sized>=8, "resizable windows: "..sized)
  local wheeled=0
  for _,f in ipairs(frames) do
    if f.scripts.OnMouseWheel and wheeled<40 then
      local ok,err=pcall(f.scripts.OnMouseWheel,f,-1) assert(ok,"wheel: "..tostring(err)) wheeled=wheeled+1
    end
  end
  print("WINDOWS ok", n, sized)
end
-- Make now on the first tab scrolls with the mouse wheel and shows more rows in a taller window
do
  local aid=loadedFrames["ForeverArtisan_FirstAid"].ns
  local oldNow=aid.MakeNow
  aid.MakeNow=function() local t={} for i=1,30 do t[i]={r={name="Fake "..i,itemId=1251,reagents={}},color="orange",missing={},make=1,stations={}} end return t end
  for _,f in ipairs(frames) do if f._text=="First Aid" and f.scripts.OnClick then f.scripts.OnClick(f) end end
  local function shown()
    local list={} for _,f in ipairs(frames) do
      local t=f.left and f._shown and f.left._text
      local i=t and tonumber(t:match("Fake (%d+)")) if i then list[#list+1]=i end
    end table.sort(list) return list end
  local first=shown()
  assert(#first==9 and first[1]==1, "make now: 9 rows from the top, got "..#first)
  local row for _,f in ipairs(frames) do if f.left and f._shown and f.left._text and f.left._text:find("Fake 1|r",1,true) then row=f end end
  assert(row and row.scripts.OnMouseWheel, "make now rows take the mouse wheel")
  row.scripts.OnMouseWheel(row,-1)
  local after=shown()
  assert(after[1]==4 and #after==9, "make now scrolled 3: "..tostring(after[1]))
  -- the "more below" line is a button too: a page down per click, and back to the top at the end
  local mb for _,f in ipairs(frames) do local t=rawget(f,"_text") if f._shown and type(t)=="string" and t=="18 more below: scroll or click" then mb=f end end
  assert(mb, "more-below button")
  mb.scripts.OnClick(mb)
  assert(shown()[1]==13, "click: a page down: "..tostring(shown()[1]))
  for _=1,10 do if tostring(rawget(mb,"_text")):find("click for the top") then break end mb.scripts.OnClick(mb) end
  local endBtn for _,f in ipairs(frames) do local t=rawget(f,"_text") if f._shown and type(t)=="string" and t:find("click for the top") then endBtn=f end end
  assert(endBtn and shown()[9]==30, "at the end of the list: "..tostring(endBtn).." "..tostring(shown()[9]).." "..tostring(rawget(mb,"_text")))
  endBtn.scripts.OnClick(endBtn)
  assert(shown()[1]==1, "click at the end: back to the top")
  row.scripts.OnMouseWheel(row,-1)
  for _,f in ipairs(frames) do if f.scripts.OnSizeChanged then f.scripts.OnSizeChanged(f,470,578+24*5) end end
  local tall=shown()
  assert(#tall==14, "taller window: 14 make now rows, got "..#tall)
  for _,f in ipairs(frames) do if f.scripts.OnSizeChanged then f.scripts.OnSizeChanged(f,470,578) end end
  assert(#shown()==9, "back to 9 rows")
  aid.MakeNow=oldNow aid.OnChange()
  print("MAKE NOW SCROLL ok")
end
-- prices on item tooltips, and Train lines that set a waypoint
do
  local FA=ForeverArtisan
  local oldA=_G.Auctionator _G.Auctionator=nil
  FA.NotePrice(765, 26)
  local line=FA.TooltipPrice(765)
  assert(line and line:find("26c") and line:find("today"), "tooltip price: "..tostring(line))
  assert(FA.TooltipPrice(999999)==nil, "no price, no line")
  run("FOREVERARTISAN","prices off")
  assert(FA.TooltipPrice(765)==nil and not FA.PriceTipsOn(), "/fa prices off")
  run("FOREVERARTISAN","prices on")
  assert(FA.TooltipPrice(765), "/fa prices on")
  _G.Auctionator={API={v1={}}}
  assert(FA.TooltipPrice(765)==nil, "quiet when Auctionator shows its own")
  _G.Auctionator=oldA
  -- waypoints
  local neela={n="Nurse Neela",m=1420,x=61,y=52}
  local rows=FA.TrainShopRows({
    {name="Train A",train={at=40,npc=neela},price=100,source="x"},
    {name="Train B",train={at=80,npc=neela},price=250,source="y"}},55)
  assert(rows[1].waypoint==neela and rows[1].tip:find("Click for a waypoint to Nurse Neela"), "train now: waypoint")
  assert(rows[2].waypoint==neela and rows[2].tip:find("waypoint"), "later: waypoint")
  local oldV=FA.Vendors
  FA.Vendors={hitsForLink=function(_,name)
    if name=="X" then return {{npc=neela,item={n="X",train=true,sk="First Aid 40",p=100}}} end return {} end}
  assert(FA.TrainableRecipe("First Aid","X").npc==neela, "trainer contact kept")
  -- 0.9.43: same skill: the nearest trainer, not the cheapest (Crossroads: Razor Hill, not Bloodhoof for 15c less)
  local vira={n="Vira Younghoof",s="Bloodhoof Village"} local rawrk={n="Rawrk",s="Razor Hill"} local mary={n="Mary Edras",s="Undercity"}
  FA.Vendors={hitsForLink=function(_,name)
      return {{npc=vira,item={n=name,train=true,sk="First Aid 55",p=135}},{npc=mary,item={n=name,train=true,sk="First Aid 55",p=150}},
              {npc=rawrk,item={n=name,train=true,sk="First Aid 55",p=150}}} end,
    sortHits=function(l) local d={[rawrk]=1,[vira]=2,[mary]=3} table.sort(l,function(a,b) return d[a.npc]<d[b.npc] end) return l end}
  local tn=FA.TrainableRecipe("First Aid","Lesser Healing Potion")
  assert(tn.npc==rawrk and tn.cost==150 and tn.at==55, "nearest trainer: "..tostring(tn.npc and tn.npc.n))
  -- distance is what matters: the nearest, with the skill that trainer asks for
  FA.Vendors.hitsForLink=function(_,name) return {{npc=vira,item={n=name,train=true,sk="First Aid 55",p=135}},{npc=rawrk,item={n=name,train=true,sk="First Aid 60",p=150}}} end
  local ty=FA.TrainableRecipe("First Aid","Y")
  assert(ty.npc==rawrk and ty.at==60, "nearest, its own skill")
  FA.Vendors=oldV
  print("TOOLTIP PRICES ok")
end
-- 0.9.14 fixes from in-game testing
do
  local FA=ForeverArtisan
  -- TomTom: the arrow comes back even when TomTom already has that waypoint
  local added, arrowed, removed = 0, nil, nil
  local oldTT=TomTom
  TomTom={profile={arrow={arrival=15}},
    AddWaypoint=function(_,m,x,y,o) added=added+1 return "uid"..added end,
    RemoveWaypoint=function(_,u) removed=u end,
    SetCrazyArrow=function(_,u) arrowed=u end}
  local cns=loadedFrames["ForeverArtisan_Contacts"].ns
  cns.SetWaypoint({n="Nurse Neela",m=1420,x=61,y=52,z="Tirisfal Glades"})
  assert(arrowed=="uid1", "arrow pointed at the waypoint")
  cns.SetWaypoint({n="Nurse Neela",m=1420,x=61,y=52,z="Tirisfal Glades"})
  assert(removed=="uid1" and arrowed=="uid2", "old one replaced, arrow shown again")
  TomTom=oldTT
  -- material rows: waypoint to the cheapest vendor with a place on the map
  local a={n="Far",m=1,x=1,y=1} local b2={n="Cheap",m=1,x=2,y=2} local c={n="NoMap"}
  local oldV=FA.Vendors
  FA.Vendors={hitsForLink=function() return {
    {npc=a,item={id=3371,p=20}},{npc=b2,item={id=3371,p=10}},{npc=c,item={id=3371,p=1}},
    {npc=a,item={id=3371,train=true,p=1}}} end}
  assert(FA.VendorNPC(3371,"Empty Vial")==b2, "cheapest vendor you can walk to")
  FA.Vendors={hitsForLink=function() return {} end}
  assert(FA.VendorNPC(3371,"Empty Vial")==nil, "none met: nil")
  FA.Vendors=oldV
  -- no price twice: the row skips it when the item tooltip already shows it
  local oldA=_G.Auctionator _G.Auctionator=nil
  FA.NotePrice(2447, 24)
  assert(FA.TooltipPrice(2447) and FA.RowPriceLine(2447,"Peacebloom")==nil, "own price already on the tooltip")
  assert(FA.RowPriceLine(999998,"Nothing"):find("No price yet"), "no price: the hint stays")
  _G.Auctionator=oldA
  -- herbs never say "Drops from mobs"
  assert(FA.HerbSkill and FA.HerbSkill(2447)==1 and FA.HerbSkill(2589)==nil, "herb skill lookup")
  local fa=loadedFrames["ForeverArtisan_FirstAid"].ns
  local src=fa.SourceFor(2449,"Earthroot")
  assert(src:find("Herbalism 15") and not src:find("Drops from mobs"), "First Aid: "..src)
  local ck=loadedFrames["ForeverArtisan_Cooking"].ns
  assert(ck.SourceFor(2449,"Earthroot"):find("Herbalism"), "Cooking herb source")
  -- auto loot: a mob drop counts from the chat line, with the dead target as the source
  local oldT,oldD,oldN,oldE,oldP,oldI=GetTime,UnitIsDead,UnitName,UnitExists,UnitIsPlayer,GetItemInfoInstant
  local clock=5000 GetTime=function() return clock end
  UnitExists=function(u) return u=="target" end UnitIsDead=function(u) return u=="target" end
  UnitIsPlayer=function() return false end
  UnitName=function(u) if u=="target" then return "Vampire Bat" end return "Me" end
  GetItemInfoInstant=function(id) return id,"Trade Goods","Trade Goods","",0,7,0 end
  local me=UnitGUID and UnitGUID("player") or "Player-1"
  fire("CHAT_MSG_LOOT","You receive loot: |cffffffff|Hitem:3685::::::::|h[Bat Wing]|h|r.","","","","","","","","","",me)
  local w=FA.MaterialWhere(3685)
  assert(w and w:find("Vampire Bat"), "drop from chat: "..tostring(w))
  -- right after a gathering cast: not a mob drop
  GetSpellInfo=function() return "Skinning" end
  fire("UNIT_SPELLCAST_SUCCEEDED","player","cast",8613)
  clock=clock+1
  fire("CHAT_MSG_LOOT","You receive loot: |cffffffff|Hitem:4234::::::::|h[Heavy Leather]|h|r.","","","","","","","","","",me)
  assert(FA.MaterialWhere(4234)==nil, "skinning isn't a drop")
  GetTime,UnitIsDead,UnitName,UnitExists,UnitIsPlayer,GetItemInfoInstant=oldT,oldD,oldN,oldE,oldP,oldI GetSpellInfo=nil
  print("IN-GAME FIXES ok")
end
-- module panel: trades you know first, with your skill; a note about Trade Contacts
do
  local oldN,oldI=GetNumSkillLines,GetSkillLineInfo
  local lines={{"Professions",true},{"Tailoring",false,52,75},{"Cooking",false,30,75},{"Secondary Skills",true},{"First Aid",false,51,150}}
  GetNumSkillLines=function() return #lines end
  GetSkillLineInfo=function(i) local l=lines[i] return l[1],l[2],nil,l[3],nil,0,l[4] end
  run("FOREVERARTISAN","")
  local panel=_G.ForeverArtisanPanel
  assert(panel and panel.rows, "panel built")
  panel.scripts.OnShow(panel)
  local titles={}
  for i,row in ipairs(panel.rows) do if row.m then titles[#titles+1]=(row.title._text or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","") end end
  local all=table.concat(titles," | ")
  local lastKnown, firstOther = 0, nil
  for i,t in ipairs(titles) do
    if t:find("%d+/%d+") then lastKnown=i elseif not firstOther and not t:find("^Camping") then firstOther=i end
  end
  assert(lastKnown>0 and firstOther and lastKnown<firstOther, "known trades first: "..all)
  assert(all:find("Tailoring  52/75"), "skill shown: "..all)
  for i=2,lastKnown do assert(titles[i-1]<titles[i], "known A to Z: "..all) end
  assert(titles[firstOther]:find("^Alchemy"), "then the other trades A to Z: "..all)
  local campAt
  for i,x in ipairs(titles) do if x:find("^Camping") then campAt=i end end
  assert(campAt and campAt<firstOther, "Camping with what you have: "..all)
  -- (no other characters yet: no "Learned on your other characters" group)
  assert(panel.headings[1]._shown and not panel.headings[2]._shown and panel.headings[3]._shown and panel.headings[4]._shown, "a heading per group")
  assert(panel.headings[1]._text:find("Your trades") and panel.headings[3]._text:find("Not learned on any"), "heading text")
  assert(not panel.contacts, "no keep-it-on note: turning it off asks first")
  assert(panel.site and panel.site._text=="foreverartisan.app", "site address to copy")
  -- turning Trade Contacts off asks first
  local shownPopup
  StaticPopupDialogs={} StaticPopup_Show=function(name) shownPopup=name end
  local crow
  for _,row in ipairs(panel.rows) do if row.m and row.m.key=="contacts" then crow=row end end
  local checked=false
  crow.check.GetChecked=function() return checked end
  crow.check.SetChecked=function(_,v) checked=v end
  crow.check.scripts.OnClick(crow.check)
  assert(shownPopup=="FOREVERARTISAN_CONTACTS_OFF" and checked==true, "asks first, stays checked")
  assert(crow.m.enabled~=false, "not turned off yet")
  StaticPopupDialogs.FOREVERARTISAN_CONTACTS_OFF.OnCancel()
  assert(crow.m.enabled~=false, "Keep it on: still on")
  shownPopup=nil
  run("FOREVERARTISAN","disable contacts")
  assert(shownPopup=="FOREVERARTISAN_CONTACTS_OFF", "/fa disable contacts asks too")
  StaticPopupDialogs=nil StaticPopup_Show=nil
  run("FOREVERARTISAN","")
  GetNumSkillLines,GetSkillLineInfo=oldN,oldI
  print("PANEL ORDER ok")
end
-- profession gear read from tooltips, and what a craft is worth
do
  local FA=ForeverArtisan
  local worn={[16]={"Strong Fishing Pole","Equip: Increased Fishing +5.","Enchanted: Eternium Line","Requires Fishing (10)"},
              [7]={"Smelting Pants","Equip: 25% faster smelting."}}
  local bags={[0]={
    {"Arcanite Fishing Pole","Equip: Increased Fishing +35.","Requires Fishing (300)"},
    {"Master Angler's Fishing Hat","Cosmetic","Head","Use: Add this appearance to your Account collection."},
    {"High Test Eternium Fishing Line","Use: Replaces the fishing line on your fishing pole with a high test eternium line.","Requires Fishing (150)"},
    {"Miner's Gloves","Equip: Increased Mining +5."},
    {"Cookie Stirring Rod","Equip: 25% faster cooking."},
    {"Herbalist's Gloves","Enchanted: Herbalism +5"}}}
  local function L(t) local out={} for _,x in ipairs(t) do out[#out+1]={leftText=x} end return {lines=out} end
  local oTI,oC,oL,oN,oI,oInst=C_TooltipInfo,C_Container,GetInventoryItemLink,GetNumSkillLines,GetSkillLineInfo,GetItemInfoInstant
  C_TooltipInfo={GetInventoryItem=function(_,slot) return worn[slot] and L(worn[slot]) end,
                 GetBagItem=function(bag,slot) return bags[bag] and bags[bag][slot] and L(bags[bag][slot]) end}
  C_Container={GetContainerNumSlots=function(bag) return bags[bag] and #bags[bag] or 0 end,
               GetContainerItemLink=function(bag,slot) local it=bags[bag] and bags[bag][slot] return it and ("|Hitem:1|h["..it[1].."]|h") end}
  GetInventoryItemLink=function(_,slot) return worn[slot] and ("|Hitem:2|h["..worn[slot][1].."]|h") end
  GetNumSkillLines=function() return 2 end
  GetSkillLineInfo=function(i) if i==1 then return "Fishing",false,nil,225 end return "Mining",false,nil,41 end
  GetItemInfoInstant=function(link)
    if link:find("Pole") then return 1,"","","INVTYPE_2HWEAPON" end
    if link:find("Gloves") then return 1,"","","INVTYPE_HAND" end
    return 1,"","","INVTYPE_WEAPON" end
  FA.GearChanged()
  local g=FA.GearFor("Fishing")
  assert(g.bonus==5 and g.line=="Eternium Line", "worn pole +5 with the line: "..tostring(g.bonus).." "..tostring(g.line))
  assert(g.better[1] and g.better[1].name=="Arcanite Fishing Pole" and g.better[1].ready==false and g.better[1].req==300, "better pole, not yet")
  local lines=table.concat(FA.GearLines("Fishing"),"\n")
  assert(lines:find("usable at 300") and not lines:find("Hat") and not lines:find("use it on your pole"), "fishing lines: "..lines)
  -- plain pole worn, Strong pole in bags: the one you can use now comes first, even when the
  -- skill list hides Fishing (read from the profession list instead)
  do
    local keep=worn[16]
    worn[16]={"Fishing Pole"}
    table.insert(bags[0], 1, {"Strong Fishing Pole","Equip: Increased Fishing +5.","Enchanted: Eternium Line","Requires Fishing (10)"})
    local sN,sI,oP,oPI=GetNumSkillLines,GetSkillLineInfo,GetProfessions,GetProfessionInfo
    GetNumSkillLines=function() return 0 end
    GetProfessions=function() return nil,nil,nil,7,nil end
    GetProfessionInfo=function(i) if i==7 then return "Fishing",nil,225,225 end end
    FA.GearChanged()
    local gl=FA.GearLine("Fishing")
    assert(gl:find("Strong Fishing Pole") and gl:find("equip it"), "usable pole first: "..tostring(gl))
    local all=table.concat(FA.GearLines("Fishing"),"\n")
    assert(all:find("Arcanite"), "hover lists the 300 pole too: "..all)
    GetNumSkillLines,GetSkillLineInfo,GetProfessions,GetProfessionInfo=sN,sI,oP,oPI
    table.remove(bags[0],1); worn[16]=keep
    FA.GearChanged()
  end
  -- the line still in bags shows until one is on the pole
  worn[16]={"Strong Fishing Pole","Equip: Increased Fishing +5."}
  FA.GearChanged()
  lines=table.concat(FA.GearLines("Fishing"),"\n")
  assert(lines:find("High Test Eternium Fishing Line") and lines:find("use it on your pole"), "line reminder: "..lines)
  -- Mining: gloves are better, pants worn count as worn perk
  g=FA.GearFor("Mining")
  assert(g.better[1] and g.better[1].name=="Miner's Gloves", "mining gloves")
  assert(#g.worn==1 and g.worn[1].perk:find("smelting"), "smelting pants worn")
  assert(FA.GearLine("Mining"):find("Miner's Gloves"), "bags first")
  local hb=FA.GearFor("Herbalism")
  assert(hb.better[1] and hb.better[1].name=="Herbalist's Gloves" and hb.better[1].bonus==5, "glove enchant counts")
  local ck=FA.GearFor("Cooking")
  assert(ck.perks[1] and ck.perks[1].name=="Cookie Stirring Rod", "cooking perk in bags")
  C_TooltipInfo,C_Container,GetInventoryItemLink,GetNumSkillLines,GetSkillLineInfo,GetItemInfoInstant=oTI,oC,oL,oN,oI,oInst
  FA.GearChanged()
  -- craft value: materials, Auction House, vendor, profit
  local oA,oGI=_G.Auctionator,GetItemInfo _G.Auctionator=nil
  FA.NotePrice(990001, 10) FA.NotePrice(990002, 60)
  GetItemInfo=function(id) if id==990002 then return "Thing",nil,1,1,1,"","",1,"",1,15 end end
  local r={itemId=990002, reagents={{id=990001,name="Bit",n=3}}}
  local v=table.concat(FA.CraftValueLines(r),"\n")
  assert(v:find("Materials: about 30c") and v:find("Auction House: about 60c each") and v:find("Vendors pay 15c"), v)
  assert(v:find("Profit: about 27c a craft") and v:find("after its 5%% cut"), "profit after the cut: "..v)
  FA.NotePrice(990003, 5)
  local loss=table.concat(FA.CraftValueLines({itemId=990003, reagents={{id=990001,n=3}}}),"\n")
  assert(loss:find("more than it sells for"), "leveling cost: "..loss)
  -- a vendor that pays more than the Auction House after its cut wins
  FA.NotePrice(990004, 29)
  GetItemInfo=function(id) if id==990004 then return "Poultice",nil,1,1,1,"","",1,"",1,28 end end
  local pv=table.concat(FA.CraftValueLines({itemId=990004, reagents={{id=990001,n=7}}}),"\n")
  assert(pv:find("Costs about 42c more than it sells for %(to a vendor%)"), "vendor beats the house after its cut: "..pv)
  _G.Auctionator,GetItemInfo=oA,oGI
  print("GEAR AND VALUE ok")
end
-- Best crafts: ranking, confidence from price history, goblin houses kept apart, the tab itself
do
  local FA=ForeverArtisan
  local oA=_G.Auctionator _G.Auctionator=nil
  FA.WatchItems({991001,991002,991003,991004})
  FA.NotePrice(991001, 10) FA.NotePrice(991002, 100) FA.NotePrice(991003, 300)
  local oZ=GetMinimapZoneText
  -- today's listings at your faction house: plenty listed, steady
  GetMinimapZoneText=function() return "Valley of Strength" end
  FA.NoteMarket(991002, 100, 40) FA.NoteMarket(991003, 300, 2)
  -- Booty Bay sees a much higher price: stays in its own memory
  GetMinimapZoneText=function() return "Booty Bay" end
  FA.NotePrice(991002, 5000) FA.NoteMarket(991002, 5000, 1)
  GetMinimapZoneText=oZ
  assert(FA.AHPrice(991002)==100, "goblin house price doesn't leak into your faction's: "..tostring(FA.AHPrice(991002)))
  assert(FA.PriceConfidence(991002).level=="good", "40 listed today is steady")
  assert(FA.PriceConfidence(991003).level=="shaky", "2 listed is shaky")
  local recipes={
    A={name="Cheap Thing", learned=true, itemId=991002, reagents={{id=991001,n=2}}},  -- 95-20 = +75
    B={name="Pricey Thing", learned=true, itemId=991003, reagents={{id=991001,n=5}}}, -- 285-50 = +235
    C={name="Loser", learned=true, itemId=991001, reagents={{id=991003,n=1}}},         -- sells 9, costs 300
    D={name="Unknown", learned=false, itemId=991004, reagents={{id=991001,n=1}}},
  }
  recipes.E={name="Basic Campfire", learned=true, itemId=991002, reagents={{id=991001,n=1}}} -- would earn, but left out
  local chance={["Cheap Thing"]=1, ["Loser"]=0.5, ["Basic Campfire"]=1}
  local rows=FA.BestCrafts(recipes, function(r) return chance[r.name] or 0 end, "profit")
  assert(rows[1].r.name=="Pricey Thing" and rows[2].r.name=="Cheap Thing" and rows[3].r.name=="Loser" and #rows==3, "most profit first")
  -- best return: profit for each copper of materials; a cheap craft with a big return goes first
  assert(math.abs(rows[1].ret - 235/50) < 0.001 and rows[1].r.name=="Pricey Thing", "return on the row")
  recipes.F={name="Tiny Thing", learned=true, itemId=991002, reagents={{id=991001,n=1}}} -- 95-10 = +85, +850%
  rows=FA.BestCrafts(recipes, nil, "return")
  assert(rows[1].r.name=="Tiny Thing" and rows[2].r.name=="Pricey Thing" and rows[#rows].r.name=="Loser", "best return first")
  assert(FA.ReturnText(rows[1].ret)=="+850%" and FA.ReturnText(-0.5)=="-50%", "return text")
  -- the player's minimum profit: typed as money, hides crafts that make less (both sorts, not leveling)
  assert(FA.ParseMoney("1g 20s")==12000 and FA.ParseMoney("50s")==5000 and FA.ParseMoney("25c")==25
    and FA.ParseMoney("2g50s")==25000 and FA.ParseMoney("1.5g")==15000 and FA.ParseMoney("80")==8000
    and FA.ParseMoney("")==nil and FA.ParseMoney("lots")==false and FA.ParseMoney("5x")==false, "money typed by a player")
  assert(FA.MoneyPlain(12000)=="1g 20s" and FA.MoneyPlain(25)=="25c" and FA.MoneyPlain(5000)=="50s", "money as plain text")
  FA.SetMinProfit(80)
  rows=FA.BestCrafts(recipes, nil, "return")
  assert(#rows==2 and rows[1].r.name=="Tiny Thing" and rows[2].r.name=="Pricey Thing", "min 80c: 75c and the loser hidden")
  rows=FA.BestCrafts(recipes, function(r) return chance[r.name] or 0 end, "level")
  assert(#rows==2, "leveling ignores the minimum")
  FA.SetMinProfit(nil); recipes.F=nil
  assert(FA.MinProfit()==nil, "cleared")
  rows=FA.BestCrafts(recipes, function(r) return chance[r.name] or 0 end, "level")
  -- Cheapest to level: what the materials cost per skill-up (20c, and 300c at a 50% chance), nothing off for selling;
  -- the net figure (Cheap Thing sells for 95c after the cut) is kept for the hover
  assert(#rows==2 and rows[1].r.name=="Cheap Thing" and rows[1].perPoint==20 and rows[1].netPerPoint==-75
    and rows[2].perPoint==600, "cheapest to level: material cost per point")
  rows=FA.BestCrafts(recipes, function(r) return chance[r.name] or 0 end, "both")
  assert(#rows==1 and rows[1].r.name=="Cheap Thing", "both: skill-ups that pay")
  -- 0.9.29: disenchanting. "Loser" sells for 9c but disenchants for 4s: it levels you for profit,
  -- and tops the Disenchant sort
  local oDV=FA.DisenchantValue
  FA.DisenchantValue=function(id) if id==991001 then return 400 end end
  -- Cheapest to level doesn't move for it (materials only); the hover's net figure and Level + profit count it
  rows=FA.BestCrafts(recipes, function(r) return chance[r.name] or 0 end, "level")
  assert(rows[1].r.name=="Cheap Thing" and rows[2].r.name=="Loser" and rows[2].perPoint==600 and not rows[2].viaDE,
    "a good disenchant or sale price doesn't lift a recipe in Cheapest to level")
  assert(rows[2].netViaDE and math.abs(rows[2].netPerPoint+200)<0.001, "hover: disenchanting earns 2s a point")
  rows=FA.BestCrafts(recipes, function(r) return chance[r.name] or 0 end, "both")
  local loser for _,x in ipairs(rows) do if x.r.name=="Loser" then loser=x end end
  assert(#rows==2 and loser and loser.viaDE and math.abs(loser.perPoint+200)<0.001, "Level + profit counts disenchanting")
  rows=FA.BestCrafts(recipes, nil, "disenchant")
  assert(#rows==1 and rows[1].r.name=="Loser" and rows[1].deProfit==100 and math.abs(rows[1].deRet-1/3)<0.001, "disenchant sort")
  FA.SetMinProfit(101)
  assert(#FA.BestCrafts(recipes, nil, "disenchant")==0, "the minimum applies to the disenchant profit")
  FA.SetMinProfit(nil)
  assert(table.concat(FA.CraftValueLines(recipes.C),"\n"):find("Disenchanted: about"), "recipe tooltip: disenchant value")
  FA.DisenchantValue=oDV
  local src=table.concat(FA.PriceSourceLines(),"\n")
  assert(src:find("own Auction House visits") and src:find("Works best with Auctionator"), "source line without Auctionator: "..src)
  _G.Auctionator={API={v1={}}} AUCTIONATOR_SAVEDVARS={TimeOfLastBrowseScan=time()}
  src=table.concat(FA.PriceSourceLines(),"\n")
  assert(src:find("Auctionator, full scan today") and not src:find("Works best"), "source line with Auctionator: "..src)
  _G.Auctionator=oA AUCTIONATOR_SAVEDVARS=nil
  -- the tab: open Cooking, click Best crafts, switch modes
  local ck=loadedFrames["ForeverArtisan_Cooking"].ns
  local c=ck.CharRec()
  c.recipes["Cheap Thing"]=recipes.A c.recipes["Pricey Thing"]=recipes.B
  for _,f in pairs(frames) do if f._text=="Best crafts" and f.scripts.OnClick then f.scripts.OnClick(f) end end
  assert(ck.lastBest and #ck.lastBest>=2, "best tab rendered: "..tostring(ck.lastBest and #ck.lastBest))
  assert(ck.lastBest[1].left:find("Pricey Thing") and ck.lastBest[1].tail:find("Indicator"), "row with a confidence dot")
  assert(ck.lastBest[1].right:find("%%"), "profit rows show the return too: "..ck.lastBest[1].right)
  for _,f in pairs(frames) do if f._text=="Return" and f.scripts.OnClick then f.scripts.OnClick(f) end end
  assert(ck.DB().settings.bestMode=="return" and ck.lastBest[1].right:find("^|c%x+%+%d+%%"), "best return: % first: "..tostring(ck.lastBest[1] and ck.lastBest[1].right))
  -- the Disenchant sort: only in professions that craft weapons and armor; elsewhere a saved one shows Profit
  local deBtns=0
  for _,f in pairs(frames) do if f._text=="Disenchant" and f.scripts.OnClick then local ok,err=pcall(f.scripts.OnClick,f) assert(ok,"disenchant mode: "..tostring(err)) deBtns=deBtns+1 end end
  assert(deBtns==5, "Disenchant button in 5 professions: "..deBtns)
  ck.DB().settings.bestMode="disenchant" ck.OnChange()
  assert(ck.lastBest[1].right:find("^|c%x+%+%d+s"), "cooking has no Disenchant sort: profit first: "..tostring(ck.lastBest[1] and ck.lastBest[1].right))
  -- the minimum box: typed money, saved for every profession
  local mbox for _,f in pairs(frames) do if f.Sync and f.hint and f.scripts.OnEditFocusLost and f._w==74 then mbox=f end end
  assert(mbox, "min profit box on Best crafts")
  mbox:SetText("2s"); mbox.scripts.OnEditFocusLost(mbox)
  assert(FA.MinProfit()==200 and mbox._text=="2s", "typed 2s: saved and shown back")
  mbox:SetText("junk"); mbox.scripts.OnEditFocusLost(mbox)
  assert(FA.MinProfit()==200 and mbox._text=="2s", "nonsense: kept the old value")
  mbox:SetText(""); mbox.scripts.OnEditFocusLost(mbox)
  assert(FA.MinProfit()==nil, "empty: no minimum")
  for _,f in pairs(frames) do if f._text=="Cheapest to level" and f.scripts.OnClick then f.scripts.OnClick(f) end end
  assert(ck.DB().settings.bestMode=="level", "mode remembered")
  -- the row hover: skill-up chance in words, what selling would bring back, and the luck note
  local oCh=ck.Chance ck.Chance=function() return 0.5 end ck.OnChange()
  local lt = ck.lastBest[1] and ck.lastBest[1].tip or ""
  ck.Chance=oCh
  assert(lt:find("Skill%-up chance:") and lt:find("If you sell what you make"), "cheapest to level hover: "..lt)
  assert(ck.lastBest[1].right:find("a point") and lt:find("about 1 in 2 crafts") and lt:find("luck"), "row shows the material cost a point, chance in words, luck note")
  -- Market: every profession's crafts in one list (Cooking's here), by profit, flagged beta before launch
  local mrows, nread = FA.MarketRows()
  assert(nread>=1 and mrows[1] and mrows[1].r.name=="Pricey Thing" and mrows[1].prof.name=="Cooking", "market ranks across professions")
  local seenProf={}
  for _,r in ipairs(mrows) do seenProf[r.prof.name]=true end
  run("FOREVERARTISAN","market")
  local pnl=_G.ForeverArtisanPanel
  assert(pnl._shown and pnl.tab=="market", "/fa market opens the tab")
  local mk=pnl.market
  assert(mk.rows[1]._shown and mk.rows[1].left._text:find("Pricey Thing") and mk.rows[1].left._text:find("Cooking"), "row names the recipe and profession")
  assert(mk.rows[1].right._text:find("%+") and mk.rows[1].dot._text:find("Indicator"), "profit and confidence dot")
  assert(mk.rows[1].left._w and mk.rows[1].left._w>=110 and mk.rows[1].left._w<=260, "name sized to what the numbers leave: "..tostring(mk.rows[1].left._w))
  assert(mk.clickHint._shown and mk.clickHint._text:find("Crafts you know, by profit",1,true) and mk.clickHint._text:find("Click one"), "the heading above the list")
  -- Market: sort by return, and the shared minimum
  assert(mk.sortBtn._text=="Sort: most profit", "market sort button")
  mk.sortBtn.scripts.OnClick(mk.sortBtn)
  assert(ForeverArtisanSettings.marketSort=="return" and mk.sortBtn._text=="Sort: best return" and mk.rows[1].right._text:find("%%") and mk.clickHint._text:find("by return",1,true), "market by return")
  mk.sortBtn.scripts.OnClick(mk.sortBtn)
  assert(ForeverArtisanSettings.marketSort==nil, "back to profit")
  FA.SetMinProfit(1000000); run("FOREVERARTISAN","market")
  assert(mk.empty._text:find("Nothing makes at least"), "min hides everything: says so")
  FA.SetMinProfit(nil); run("FOREVERARTISAN","market")
  assert(FA.MarketStage()=="beta" and mk.badge._text:find("BETA") and mk.note._text:find("beta Auction House prices"), "beta before launch")
  local oT=time
  time=function(t) if t then return oT(t) end return FA.LAUNCH_AT + 3*86400 end
  assert(FA.MarketStage()==nil, "0.9.46: no flag after launch")
  run("FOREVERARTISAN","market")
  assert(mk.badge._text=="" and not mk.note._text:find("beta",1,true) and not mk.note._text:find("Early days",1,true), "0.9.46: no BETA badge or early-days note after launch")
  time=function(t) if t then return oT(t) end return FA.LAUNCH_AT + 30*86400 end
  assert(FA.MarketStage()==nil, "no flag a month in")
  time=oT
  mk.hide.GetChecked=function() return true end
  mk.hide.scripts.OnClick(mk.hide)
  for _,r in ipairs(mk.rows) do if r._shown then assert(not r.left._text:find("Pricey Thing"), "shaky hidden") end end
  ForeverArtisanSettings.marketHideShaky=nil
  pnl:Hide()
  -- trend: 14 days of a price, up or down against the week before
  local oT2=time
  local base=oT2()
  local function onDay(ago, fn) time=function(t) if t then return oT2(t) end return base - ago*86400 end; fn(); time=oT2 end
  onDay(5, function() FA.NoteMarket(991003, 200, 20) end)
  onDay(3, function() FA.NoteMarket(991003, 220, 20) end)
  onDay(0, function() FA.NoteMarket(991003, 300, 25) end)
  local tr=FA.PriceTrend(991003)
  assert(tr.now==300 and tr.dir=="up" and #tr.days>=3, "trending up: "..tostring(tr.dir).." "..tostring(tr.change))
  assert(FA.TrendWords(tr, true):find("up %d+%% this week"), "words: "..FA.TrendWords(tr, true))
  assert(FA.TrendWords(tr, false):find("ff4040"), "a material going up is red for the buyer")
  assert(FA.PriceTrend(999999).dir==nil and FA.TrendWords(FA.PriceTrend(999999), true):find("no prices"), "no data, no trend")
  ForeverArtisanSettings.marketHideShaky=nil
  run("FOREVERARTISAN","market")
  mk=pnl.market
  local prow
  for _,r in ipairs(mk.rows) do if r._shown and r.left._text:find("Pricey Thing") then prow=r end end
  assert(prow and prow.right._text:find("Arrow%-Up"), "row shows the up arrow: "..tostring(prow and prow.right._text))
  prow.scripts.OnClick(prow)
  local d=mk.detail
  assert(d._shown and not prow._shown and d.title._text:find("Pricey Thing"), "click opens the trend view")
  assert(d.sells._text:find("up") and d.dots[14]._shown and d.lines[1]._shown and not d.bars[14]._shown, "line chart by default: today's point and a line")
  assert(d.loText._text ~= "0" and d.hiText._text ~= "", "the line spans low to high")
  d.barBtn.scripts.OnClick(d.barBtn)
  assert(ForeverArtisanSettings.marketChart=="bar" and d.bars[14]._shown and not d.dots[14]._shown and not d.lines[1]._shown and d.loText._text=="0", "bars when picked")
  d.lineBtn.scripts.OnClick(d.lineBtn)
  assert(ForeverArtisanSettings.marketChart=="line" and d.dots[14]._shown, "back to the line")
  assert(d.matBtns[1]._shown and d.matBtns[1].text._text:find("5x"), "materials listed: "..tostring(d.matBtns[1].text._text))
  assert(d.sells._text:find("Chart: Pricey Thing"), "the line above the chart names what it shows: "..d.sells._text)
  assert(d.avg._shown and d.avgText._text:find("week before"), "the week before's average is drawn")
  -- click a material: the chart switches to it; click it again: back to the craft
  d.matBtns[1].scripts.OnClick(d.matBtns[1])
  assert(d.chartId==991001 and d.sells._text:find("costs") and d.matBtns[1].text._text:find("> "), "material charted: "..d.sells._text)
  d.matBtns[1].scripts.OnClick(d.matBtns[1])
  assert(d.chartId==nil and d.sells._text:find("Chart: Pricey Thing"), "back to the craft")
  -- the words say when the last move went the other way, so they match the chart's last segment
  local tw=FA.TrendWords({now=1, dir="down", change=-0.16, step=0.29, prevDay=FA.Day()-1, last=FA.Day()}, true, true)
  assert(tw:find("down 16%% this week") and tw:find("up 29%% since yesterday"), tw)
  assert(not FA.TrendWords({now=1, dir="up", change=0.2, step=0.1, prevDay=FA.Day()-1, last=FA.Day()}, true, true):find("since"), "same way: no turn")
  -- leave the tab and come back while the trend is up (this errored in game)
  pnl.tabs.info.scripts.OnClick(pnl.tabs.info)
  pnl.tabs.market.scripts.OnClick(pnl.tabs.market)
  assert(d._shown and d.title._text:find("Pricey Thing"), "trend view kept across tabs")
  run("FOREVERARTISAN","alts") -- a redraw of the open panel
  d.back.scripts.OnClick(d.back)
  assert(not d._shown and prow._shown, "back to the list")
  pnl:Hide()
  print("MARKET TREND ok")
  print("MARKET ok")
  assert(FA.Money(-30)=="-30c" and FA.Money(-12345)=="-1g 23s", "losses read as losses: "..FA.Money(-30))
  ck.DB().settings.bestMode=nil
  c.recipes["Cheap Thing"]=nil c.recipes["Pricey Thing"]=nil
  -- Auctionator after a Booty Bay scan: its price is the goblin one, so your own house's wins
  do
    local oA2, oZ2 = _G.Auctionator, GetMinimapZoneText
    local aucP = {[991005]=2500, [991006]=900, [991007]=300}
    _G.Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) return aucP[id] end, GetAuctionAgeByItemID=function() return 0 end}}}
    GetMinimapZoneText=function() return "Undercity" end FA.NotePrice(991005, 450)
    GetMinimapZoneText=function() return "Booty Bay" end
    local oT=time; time=function() return oT()+5 end
    FA.NotePrice(991005, 2500) FA.NotePrice(991007, 300)
    time=oT GetMinimapZoneText=oZ2
    local p, src = FA.AHPrice(991005)
    assert(p==450, "goblin scan doesn't change your house's price: "..tostring(p).." "..tostring(src))
    assert(FA.AHPrice(991006)==900, "items the goblin house didn't see still use Auctionator")
    assert(FA.AHPrice(991007)==nil, "seen only at a goblin house: no price for your own")
    -- 0.9.61: a goblin visit weeks before today's scan doesn't make the scan a goblin one (Rumsey Rum: 50c
    -- from 3 weeks ago beat Auctionator's 2s 90c from today)
    GetMinimapZoneText=function() return "Undercity" end
    time=function() return oT()-30*86400 end FA.NotePrice(991008, 50)
    GetMinimapZoneText=function() return "Booty Bay" end
    time=function() return oT()-20*86400 end FA.NotePrice(991008, 80)
    time=oT GetMinimapZoneText=oZ2
    aucP[991008]=290
    assert(FA.AHPrice(991008)==290, "today's scan beats old prices: "..tostring(FA.AHPrice(991008)))
    _G.Auctionator=oA2
  end
  -- where to sell: the goblin house pays clearly more (after 15% vs 5%), with a steady price
  do
    local oZ3 = GetMinimapZoneText
    FA.WatchItems({991010, 991011, 991012})
    GetMinimapZoneText=function() return "Undercity" end
    FA.NotePrice(991010, 500) FA.NoteMarket(991010, 500, 12)   -- home 4s 75c after cut
    FA.NotePrice(991011, 500) FA.NoteMarket(991011, 500, 12)
    FA.NotePrice(991012, 3000) FA.NoteMarket(991012, 3000, 12)
    GetMinimapZoneText=function() return "Booty Bay" end
    FA.NotePrice(991010, 2500) FA.NoteMarket(991010, 2500, 6)  -- goblin 21s 25c after cut: wins
    FA.NotePrice(991011, 2500) FA.NoteMarket(991011, 2500, 1)  -- only 1 listed: shaky, no tag
    FA.NotePrice(991012, 1000) FA.NoteMarket(991012, 1000, 8)  -- home pays more: tag only at a goblin house
    assert(FA.HouseCompare(991012).better=="home", "at Booty Bay: your own house pays more")
    assert(FA.HouseCompare(991010).better==nil, "at Booty Bay: no goblin tag, you're already there")
    GetMinimapZoneText=function() return "Undercity" end
    local c = FA.HouseCompare(991010)  -- no item info: a stack of 1, so the full 30c postage
    assert(c and c.better=="goblin" and c.homeNet==475 and c.gobNet==2095 and c.postage==30, "goblin wins after postage: "..tostring(c and c.gobNet))
    assert(FA.HouseTag(c)=="better at goblin AH: +16s 20c", FA.HouseTag(c))
    local oGI, oCI=GetItemInfo, C_Item
    C_Item=nil GetItemInfo=function(id) if id==991010 then return "Goblin Thing",nil,1,1,1,"Consumable","Food",20 end return oGI(id) end
    assert(FA.Postage(991010)==2 and FA.HouseCompare(991010).gobNet==2123, "a stack of 20 shares one 30c slot")
    GetItemInfo, C_Item = oGI, oCI
    -- an item whose details haven't arrived: asked for, and lists redraw when they come in
    local asked, redrawn = nil, 0
    local oCI2, oPC = C_Item, FA.PricesChanged
    C_Item={GetItemInfo=function() return nil end, RequestLoadItemDataByID=function(id) asked=id end}
    FA.PricesChanged=function() redrawn=redrawn+1 end
    FA.WaitForItem(991099)
    assert(asked==991099, "asked the game for the item")
    FA.OnItemInfo(991098) assert(redrawn==0, "items nobody waited on don't redraw")
    FA.OnItemInfo(991099)
    assert(redrawn==1, "redraw once it arrives: "..redrawn)
    -- an item the server says doesn't exist: no redraw, and never asked again (asked every redraw before)
    asked=nil
    FA.WaitForItem(991097); assert(asked==991097, "asked once")
    FA.OnItemInfo(991097, false)
    assert(redrawn==1, "no redraw for a missing item")
    asked=nil; FA.WaitForItem(991097)
    assert(asked==nil, "missing item not asked again")
    C_Item, FA.PricesChanged = oCI2, oPC
    assert(FA.HouseCompare(991011).better==nil, "a shaky goblin price doesn't win")
    assert(FA.HouseCompare(991012).better==nil, "at home, no tag for your own house")
    local lines = table.concat(FA.HouseLines(991010), "\n")
    assert(lines:find("Where to sell") and lines:find("Goblin Auction House: 25s each, about 20s 95c a craft after its 15%% cut and postage")
      and lines:find("pays about 16s 20c more") and lines:find("Postage to a banker there: 30c"), lines)
    -- item tooltips say "each", not "a craft"
    local each = table.concat(FA.HouseLines(991010, 1, "each"), "\n")
    assert(each:find("about 20s 95c each after its 15%% cut and postage") and each:find("more each") and not each:find("a craft"), each)
    local worth = table.concat(FA.CraftValueLines({name="Goblin Thing", itemId=991010, reagents={{id=991001,n=1}}}), "\n")
    assert(worth:find("Where to sell"), "What it's worth includes both houses: "..worth)
    assert(#FA.HouseLines(991001)==0, "no goblin price: no block")
    -- the Best crafts row shows the tag in place of "sells"
    local ck=loadedFrames["ForeverArtisan_Cooking"].ns
    local cr=ck.CharRec()
    cr.recipes["Goblin Thing"]={name="Goblin Thing", learned=true, itemId=991010, reagents={{id=991001,n=1}}}
    ck.DB().settings.bestMode="profit"
    for _,f in pairs(frames) do if f._text=="Best crafts" and f.scripts.OnClick then f.scripts.OnClick(f) end end
    local found
    for _,d in ipairs(ck.lastBest or {}) do if d.left:find("Goblin Thing") then found=d end end
    assert(found and found.right:find("better at goblin AH: %+16s 20c") and not found.right:find("sells"), "row tag: "..tostring(found and found.right))
    local _, nWhere = found.tip:gsub("Where to sell", "")
    assert(nWhere==1, "row tooltip shows Where to sell once: "..nWhere)
    cr.recipes["Goblin Thing"]=nil ck.DB().settings.bestMode=nil
    GetMinimapZoneText=oZ3
    print("WHERE TO SELL ok")
  end
  -- the Modules panel finds Cooking when the Archaeology and Fishing slots are empty (Styzza Artisan)
  local oP, oN = GetProfessions, GetNumSkillLines
  GetProfessions=function() return 7,8,nil,nil,5 end GetNumSkillLines=function() return 0 end
  local known=FA.LearnedTrades()
  assert(known.cooking and known.alchemy and known.leatherworking, "cooking after empty slots")
  GetProfessions, GetNumSkillLines = oP, oN
  print("BEST CRAFTS ok")
end
-- Forever names: first + last. Two "Styzza"s on one realm keep separate records.
do
  local FA=ForeverArtisan
  local oG,oN,oR=UnitGUID,UnitName,GetRealmName
  UnitName=function() return "Styzza" end GetRealmName=function() return "PvE" end
  local t={ ["Styzza-PvE"]={ skill=50 } }
  UnitGUID=function() return "Player-1234-0A1B2C3D" end
  local k1=FA.CharKey(t)
  assert(k1=="Styzza-PvE-0A1B2C3D" and t[k1].skill==50 and t["Styzza-PvE"]==nil, "first one adopts the old record: "..k1)
  UnitGUID=function() return "Player-1234-0E0F1011" end
  local k2=FA.CharKey(t)
  assert(k2~=k1 and t[k2]==nil, "the second Styzza starts fresh")
  UnitGUID=nil
  assert(FA.CharKey({})=="Styzza-PvE", "no game ID yet: plain name-realm")
  UnitGUID,UnitName,GetRealmName=oG,oN,oR
  -- a character without Cooking doesn't show another character's learned recipes
  local ck=loadedFrames["ForeverArtisan_Cooking"].ns
  local rec=ck.CharRec()
  rec.recipes["Old Thing"]={name="Old Thing", learned=true, itemId=1}
  local oGP,oGS,oGN=GetProfessions,GetSkillLineInfo,GetNumSkillLines
  GetProfessions=function() return 1,nil,nil,nil,nil end GetProfessionInfo=GetProfessionInfo or function() end
  GetNumSkillLines=function() return 0 end
  local skillAPI=C_TradeSkillUI C_TradeSkillUI=nil
  assert(ck.Skill()==nil and rec.recipes["Old Thing"].learned==false, "learned flags from another character cleared")
  rec.recipes["Old Thing"]=nil
  GetProfessions,GetSkillLineInfo,GetNumSkillLines,C_TradeSkillUI=oGP,oGS,oGN,skillAPI
  print("CHAR KEY ok")
end
-- 0.9.18: names that load late
do
  local FA=ForeverArtisan
  -- a name the game hasn't loaded yet asks for it, so the list redraws with the real name
  local asked
  local oldW, oldInfo, oldC = FA.WaitForItem, GetItemInfo, C_Item and C_Item.GetItemInfo
  FA.WaitForItem=function(id) asked=id end
  GetItemInfo=function() return nil end
  if C_Item then C_Item.GetItemInfo=nil end
  local fns=loadedFrames["ForeverArtisan_FirstAid"].ns
  assert(fns.ItemName(2450)=="item:2450" and asked==2450, "missing name requested")
  FA.WaitForItem, GetItemInfo = oldW, oldInfo
  if C_Item then C_Item.GetItemInfo=oldC end
  print("0.9.18 ok")
end
-- 0.9.19: seeded trainers (profession trainers met on the Forever beta)
do
  local db=ForeverArtisanContactsDB
  local cns=loadedFrames["ForeverArtisan_Contacts"].ns
  local saved=db.entries
  db.entries={}; db.settings.seedsOff=nil; db.settings.hiddenSeeds=nil; db.scouted={}
  cns.OnContactsChanged()
  assert(#(cns.SEED_TRAINERS or {}) > 0, "seed file loaded")
  -- nothing in the seed names a character or realm
  for _, sd in ipairs(cns.SEED_TRAINERS) do
    assert(sd.seenBy==nil and sd.build==nil and sd.reaction==nil, "seed keeps only what players need")
    assert(sd.f=="Horde" or sd.f=="Alliance" or sd.f=="Both", "every seed has a faction")
  end
  local f=io.open(ROOT.."/ForeverArtisan_Contacts/SeedTrainers.lua"):read("*a")
  assert(not f:find("seenBy") and not f:find("Classic Beta") and not f:find("%-%u%l+ PvE"), "no character or realm names in the seed file")
  -- a fresh install: Victor Ward (Undercity) teaches Bolt of Woolen Cloth, marked as a seed
  local victor
  for _, npc in ipairs(cns.Contacts()) do if npc.n=="Victor Ward" then victor=npc end end
  assert(victor and victor.seed and victor.key:find("^seed:"), "seeded trainer in contacts")
  local hits=ForeverArtisan.Vendors.hitsForLink(nil,"Bolt of Woolen Cloth")
  local found
  for _, h in ipairs(hits) do if h.npc.n=="Victor Ward" then found=h end end
  assert(found and found.npc.seed, "seeded trainer answers recipe lookups")
  local t=ForeverArtisan.TrainableRecipe("Tailoring","Bolt of Woolen Cloth")
  assert(t and t.npc.seed and t.who:find("built-in trainer list",1,true), "plans label a seeded trainer")
  assert(cns.DetailText(victor):find("From the built-in trainer list",1,true), "detail says where it came from")
  -- your own visit replaces the seed: one Victor Ward, not seeded
  db.entries["trainer:"..victor.id]={kind="trainer",npcId=victor.id,name="Victor Ward",title="Journeyman Tailor",zone="Undercity",
    subzone="Magic Quarter",mapID=1458,x=70,y=30,skills={{name="Bolt of Woolen Cloth",skillReq="Tailoring 55",priceCopper=100}}}
  cns.OnContactsChanged()
  local n, seeded = 0, false
  for _, npc in ipairs(cns.Contacts()) do if npc.n=="Victor Ward" then n=n+1; seeded=npc.seed or seeded end end
  assert(n==1 and not seeded, "your own record replaces the seed")
  db.entries={}
  cns.OnContactsChanged()
  -- faction: an Alliance player doesn't get Horde trainers, but keeps the neutral Booty Bay one
  local oldF=UnitFactionGroup
  UnitFactionGroup=function() return "Alliance" end
  cns.OnContactsChanged()
  local horde, bb = false, false
  for _, npc in ipairs(cns.Contacts()) do
    if npc.n=="Victor Ward" then horde=true end
    if npc.n=="Myizz Luckycatch" then bb=true end
  end
  assert(not horde and bb, "faction filter keeps neutral towns only")
  UnitFactionGroup=oldF
  cns.OnContactsChanged()
  -- hide one (right-click twice), turn them all off, reset
  cns.Forget("seed:"..victor.id)
  for _, npc in ipairs(cns.Contacts()) do assert(npc.n~="Victor Ward", "hidden seed stays hidden") end
  run("FACONTACTS","seeds off")
  assert(#cns.Contacts()==0, "seeds off: only NPCs you've met")
  run("FACONTACTS","seeds reset")
  local back=false
  for _, npc in ipairs(cns.Contacts()) do if npc.n=="Victor Ward" then back=true end end
  assert(back, "reset brings hidden seeds back")
  -- "Only not visited" lists seeds once, and Nearest trainer doesn't count them twice
  local un=0
  for _, h in ipairs(cns.Unvisited()) do if h.npc.n=="Victor Ward" then un=un+1 end end
  assert(un==1, "seed listed once as not visited")
  local th=0
  for _, h in ipairs(cns.NearestTrainerHits("Tailoring")) do if h.npc.n=="Victor Ward" then th=th+1 end end
  assert(th==1, "nearest trainer lists a seed once")
  -- preview: your own record of a seeded trainer steps aside until preview ends
  db.entries={["trainer:"..victor.id]={kind="trainer",npcId=victor.id,name="Victor Ward",title="Journeyman Tailor",zone="Undercity",
    skills={{name="Bolt of Woolen Cloth",skillReq="Tailoring 55",priceCopper=100}}}}
  cns.OnContactsChanged()
  run("FACONTACTS","seeds preview")
  local pv
  for _, npc in ipairs(cns.Contacts()) do if npc.n=="Victor Ward" then assert(not pv, "one row in preview"); pv=npc end end
  assert(pv and pv.seed, "preview shows the seed in place of your record")
  run("FACONTACTS","seeds preview")
  for _, npc in ipairs(cns.Contacts()) do if npc.n=="Victor Ward" then assert(not npc.seed, "preview off: your record back") end end
  run("FACONTACTS","seeds")
  db.entries=saved; db.settings.seedsOff=true
  cns.OnContactsChanged()
  print("0.9.19 seeds ok")
end
-- 0.9.19: trainers from QuestieDB (stubbed LibQuestieDB)
do
  local FA=ForeverArtisan
  local db=ForeverArtisanContactsDB
  local cns=loadedFrames["ForeverArtisan_Contacts"].ns
  local saved, oldTimer = db.entries, C_Timer
  C_Timer={After=function(_,fn) fn() end, NewTicker=function() return {Cancel=function() end} end}
  db.entries={}; db.settings.seedsOff=nil; db.settings.questieOff=nil; db.settings.questieNoted=nil; db.questieCache=nil
  local npcs={
    [9001]={name="Grumbo",sub="Journeyman Tailor",flags=19,fr="H",sp={[1637]={{60,50}}}},
    [9002]={name="Ally Tailor",sub="Expert Tailor",flags=19,fr="A",sp={[1519]={{43,74}}}},
    [9003]={name="Quartie",sub="Horde Cloth Quartermaster",flags=19,fr="H",sp={[1637]={{1,1}}}},
    [9004]={name="Newbie Cook",sub="Cook",fr="AH",sp={[1637]={{2,2}}}},
    [9005]={name="Gruff Guard",sub="Orgrimmar Grunt",flags=0,fr="H",sp={[1637]={{3,3}}}},
    [11048]={name="Victor Ward",sub="Journeyman Tailor",flags=19,fr="H",sp={[1497]={{70,29}}}},
    [7940]={name="Darnall",sub="Cloth Merchant",flags=4,fr="AH",sp={[493]={{51,51}}}},
    [9100]={name="Ally Seller",sub="Trade Goods",flags=4,fr="A",sp={[1519]={{50,50}}}},
    [4831]={name="Gelihast",flags=0,sp={[719]={{30,40}}}},
    -- wolves for a long drop list (0.9.49): levels and zones differ
    [8001]={name="Elder Wolf",flags=0,sp={[493]={{20,20}}},lo=30,hi=31},
    [8002]={name="Young Wolf",flags=0,sp={[1519]={{20,20}}},lo=11,hi=12},
    [8003]={name="Gray Wolf",flags=0,sp={[1519]={{21,21}}},lo=13,hi=14},
    [8004]={name="Dire Wolf",flags=0,sp={[1519]={{22,22}}},lo=40,hi=41},
    [8005]={name="Mangy Wolf",flags=0,sp={[493]={{23,23}}},lo=12,hi=13},
  }
  local items={
    [14469]={name="Pattern: Runecloth Robe",class=9,vendors={7940,9100}},
    [273141]={name="Blueprint: Fishing Rack",class=9,npcDrops={4831}},
    [16083]={name="Expert Fishing - The Bass and You",class=9,questRewards={555}},
    [3182]={name="Spider's Silk",class=7,npcDrops={4831}},
    [2589]={name="Linen Cloth",class=7,npcDrops={}},
    [2672]={name="Stringy Wolf Meat",class=7,npcDrops={8001,8002,8003,8004,8005}},
  }
  for k=1,20 do items[2589].npcDrops[k]=4831 end
  for k=6,18 do items[2672].npcDrops[k]=8001 end
  local function field(k) return function(id) local n=npcs[id]; return n and n[k] end end
  LibQuestieDB={ contractVersion=3, RequireContract=function(v) return v>=1 and v<=3 end,
    Npc={ GetAllIds=function() local t={} for id in pairs(npcs) do t[#t+1]=id end table.sort(t) return t end,
      name=field("name"), subName=field("sub"), npcFlags=field("flags"), friendlyToFaction=field("fr"), spawns=field("sp"),
      minLevel=field("lo"), maxLevel=field("hi") },
    Item={ GetAllIds=function() local t={} for id in pairs(items) do t[#t+1]=id end table.sort(t) return t end,
      name=function(id) return items[id] and items[id].name end, class=function(id) return items[id] and items[id].class end,
      vendors=function(id) return items[id] and items[id].vendors end, npcDrops=function(id) return items[id] and items[id].npcDrops end,
      questRewards=function(id) return items[id] and items[id].questRewards end },
    Quest={ name=function(q) return q==555 and "Nat Pagle, Angler Extreme" or nil end },
    Support={ Get=function() return { private={ areaIdToUiMapId="return {[1637]=1454,[1519]=1453,[1497]=1458,[493]=1450,[719]=221}" } } end } }
  cns.QuestieReset(); cns.BuildQuestieTrainers()
  local found={}
  for _, npc in ipairs(cns.Contacts()) do if npc.questie then found[npc.n]=npc end end
  assert(found["Grumbo"] and found["Grumbo"].m==1454 and found["Grumbo"].x==60, "Horde tailor from QuestieDB, on the game's map")
  assert(not found["Ally Tailor"], "other faction left out")
  assert(not found["Quartie"] and not found["Gruff Guard"], "quartermasters and guards aren't trainers")
  assert(found["Newbie Cook"], "a new NPC with a trainer title but no flags is kept")
  assert(not found["Victor Ward"], "a beta trainer wins over QuestieDB")
  assert(db.settings.questieNoted, "one-time note about Questie")
  -- your out-of-date record (met before two game updates): it still shows in Nearest trainer,
  -- marked "(last seen ...)", so there's one row for that trainer, not a QuestieDB copy too
  local oldBuilds=db.builds
  db.builds={"1","2","3"}
  db.entries["service:9001"]={kind="service",npcId=9001,name="Grumbo",title="Journeyman Tailor",zone="Orgrimmar",build="1"}
  cns.OnContactsChanged()
  local q, mine=false, false
  for _, npc in ipairs(cns.Contacts()) do if npc.n=="Grumbo" then if npc.questie then q=true else mine=true end end end
  assert(mine and not q, "stale record: your own row, no QuestieDB copy")
  local nearOld=false
  for _, h in ipairs(cns.NearestTrainerHits("Tailoring")) do if h.npc.n=="Grumbo" and not h.npc.questie and h.npc.age>=2 then nearOld=true end end
  assert(nearOld, "Nearest trainer keeps trainers met before recent updates")
  for _, npc in ipairs(cns.Contacts()) do if npc.n=="Grumbo" and not npc.questie then
    npc.seen=time({year=2026,month=10,day=2,hour=12})
    assert(cns.AgeTag(npc)=="  ·  met Oct 2" and cns.AgeTag(npc,true)==" (met Oct 2)", "row tag: "..cns.AgeTag(npc))
    local note=cns.AgeNote(npc)
    assert(note:find("You last saw them Oct 2, 2 game updates ago") and note:find("Still listed") and not note:find("Hidden"), "tooltip note: "..note)
    npc.seen=nil
    assert(cns.AgeTag(npc)=="  ·  met a while ago", "no date")
  end end
  db.entries["service:9001"].build="3"
  cns.OnContactsChanged()
  for _, npc in ipairs(cns.Contacts()) do assert(not (npc.n=="Grumbo" and npc.questie), "current record wins over QuestieDB") end
  db.entries["service:9001"]=nil; db.builds=oldBuilds
  cns.OnContactsChanged()
  local near=false
  for _, h in ipairs(cns.NearestTrainerHits("Tailoring")) do if h.npc.n=="Grumbo" then near=true end end
  assert(near, "Nearest trainer includes QuestieDB trainers")
  assert(cns.DetailText(found["Grumbo"]):find("From Questie's database"), "detail says where it came from")
  -- saved per QuestieDB version: the next login reads the list, not the database
  assert(db.questieCache and #db.questieCache.list==4, "cache holds every trainer QuestieDB knows (both factions)")
  local inv
  LibQuestieDB.InvalidateCache=function(dt) inv=dt end
  local reads=0
  local oldIds=LibQuestieDB.Npc.GetAllIds
  LibQuestieDB.Npc.GetAllIds=function() reads=reads+1 return oldIds() end
  cns.QuestieReset(); db.questieCache={version="?",contract=3,schema=3,list={{id=9001,n="Grumbo",t="Journeyman Tailor",prof="Tailoring",f="Horde",m=1454,x=60,y=50}}}
  cns.BuildQuestieTrainers()
  assert(reads==0, "cached list used")
  cns.QuestieReset(); db.questieCache=nil; cns.BuildQuestieTrainers()
  assert(inv=="Npc", "QuestieDB's cache released after the one-time read")
  -- off switch
  run("FACONTACTS","questie off")
  for _, npc in ipairs(cns.Contacts()) do assert(not npc.questie, "questie off hides them") end
  run("FACONTACTS","questie on"); run("FACONTACTS","questie")
  local back=false
  for _, npc in ipairs(cns.Contacts()) do if npc.questie then back=true end end
  assert(back, "questie on brings them back")
  -- recipe books and shopping lists: where a recipe or material comes from
  FA.QDB.Reset(); FA.QDB.BuildRecipeIndex()
  local rl, rtag, rnpc = FA.RecipeWhere("Runecloth Robe", {"Pattern: "})
  local rtxt = table.concat(rl, " | ")
  print("QUESTIE RECIPE", rtxt, rtag)
  assert(rtxt:find("Sold by: Darnall") and rtxt:find("from Questie") and not rtxt:find("Ally Seller"), "recipe vendor for your faction")
  assert(rtag=="Questie" and rnpc and rnpc.n=="Darnall" and rnpc.m==1450, "waypoint to the vendor")
  rl = FA.RecipeWhere("Fishing Rack", {"Blueprint: "})
  assert(table.concat(rl," "):find("Drops from: Gelihast"), "recipe drop from Questie")
  rl = FA.RecipeWhere("Expert Fishing - The Bass and You", {"Pattern: "})
  assert(table.concat(rl," "):find("Quest reward: Nat Pagle, Angler Extreme"), "quest reward from Questie")
  assert(FA.QuestieMaterial(3182):find("Drops from: Gelihast"), "material drop")
  assert(FA.QuestieMaterial(2589)==nil, "cloth keeps the built-in answer")
  -- 0.9.49: an item many mobs drop names the ones nearest you: your zone first, then your level
  do
    local oMap, oLvl = C_Map, UnitLevel
    C_Map={GetBestMapForUnit=function() return 1453 end} UnitLevel=function() return 12 end
    local line=FA.QuestieMaterial(2672)
    assert(line and line:find("Drops from: Young Wolf") and line:find("Gray Wolf") and not line:find("Dire Wolf")
      and line:find("+16 more"), "nearest droppers first: "..tostring(line))
    C_Map={GetBestMapForUnit=function() return 1450 end}
    line=FA.QuestieMaterial(2672)
    assert(line:find("Drops from: Mangy Wolf"), "your zone first: "..line)
    C_Map, UnitLevel = oMap, oLvl
  end
  -- a recipe you've seen at a vendor yourself: your contact, not Questie
  db.entries["vendor:7940"]={kind="vendor",npcId=7940,name="Darnall",title="Cloth Merchant",zone="Moonglade",mapID=1450,x=51,y=51,
    items={{name="Pattern: Runecloth Robe",itemId=14469,priceCopper=5000}}}
  cns.OnContactsChanged()
  rl = FA.RecipeWhere("Runecloth Robe", {"Pattern: "})
  assert(not table.concat(rl," "):find("from Questie"), "your own vendor wins")
  db.entries["vendor:7940"]=nil; cns.OnContactsChanged()
  -- off switch covers recipes too
  run("FACONTACTS","questie off")
  assert(FA.QuestieRecipeSources("Runecloth Robe",{"Pattern: "})==nil and FA.QuestieMaterial(3182)==nil, "questie off: no recipe or material lines")
  run("FACONTACTS","questie on")
  print("0.9.19 questie items ok")
  -- 0.9.25: Trade Contacts search finds recipe items from Questie when nobody you've met sells them
  local function rowsFor(q2)
    local out = {}
    for _, d in ipairs(cns.SearchRows(q2)) do if (d.right or ""):find("Questie") and d.id then out[#out + 1] = d end end
    return out
  end
  local rr = rowsFor("runecloth")
  assert(#rr == 1 and rr[1].left == "Pattern: Runecloth Robe" and rr[1].right:find("Sold by Darnall") and rr[1].npc and rr[1].npc.m == 1450,
    "recipe search: seller for your faction, with a waypoint")
  assert(rr[1].tipFn():find("From Questie's database"), "recipe row tooltip")
  rr = rowsFor("fishing rack")
  assert(#rr == 1 and rr[1].right:find("Drops from Gelihast"), "recipe search: drop")
  rr = rowsFor("bass and you")
  assert(#rr == 1 and rr[1].right:find("Quest: Nat Pagle") and not rr[1].npc, "recipe search: quest reward, no waypoint")
  -- quests: a waypoint to the quest giver for your side; the other side's quest and vendors say so
  items[9998]={name="Recipe: Hordish Boar Bites",class=9,questRewards={557}}
  items[9999]={name="Recipe: Beer Basted Boar Ribs",class=9,questRewards={556},vendors={9100}}
  local qstart={[556]={{9002}},[557]={{9001}}}
  local qname={[555]="Nat Pagle, Angler Extreme",[556]="Beer Basted Boar Ribs",[557]="Boar Bites"}
  LibQuestieDB.Quest={ name=function(q) return qname[q] end, startedBy=function(q) return qstart[q] end,
    requiredRaces=function(q) return q==556 and 77 or 0 end }
  LibQuestieDB.Enum={ factionRaceMasks={ Alliance=77, Horde=178 } }
  FA.QDB.Reset(); FA.QDB.BuildRecipeIndex()
  rr = rowsFor("boar")
  local byName = {}
  for _, d in ipairs(rr) do byName[d.left] = d end
  local hb, bb = byName["Recipe: Hordish Boar Bites"], byName["Recipe: Beer Basted Boar Ribs"]
  assert(hb and hb.right:find("Quest from Grumbo") and hb.npc and hb.npc.m == 1454, "quest giver for your side, with a waypoint")
  assert(bb and bb.right:find("Alliance only") and not bb.npc and bb.tipFn():find("Auction House"), "other side's recipe says so")
  assert(#rowsFor("ru") == 0, "two letters: no recipe lookups")
  assert(#rowsFor("spider") == 0, "materials aren't recipes")
  db.entries["vendor:7940"]={kind="vendor",npcId=7940,name="Darnall",title="Cloth Merchant",zone="Moonglade",mapID=1450,x=51,y=51,
    items={{name="Pattern: Runecloth Robe",itemId=14469,priceCopper=5000}}}
  cns.OnContactsChanged()
  local mine, qrow = 0, 0
  for _, d in ipairs(cns.SearchRows("runecloth")) do
    if d.left:find("Runecloth Robe") then if d.right:find("Questie") then qrow = qrow + 1 else mine = mine + 1 end end
  end
  assert(mine == 1 and qrow == 0, "your own vendor wins in search too")
  db.entries["vendor:7940"]=nil; cns.OnContactsChanged()
  run("FACONTACTS","questie off")
  assert(#rowsFor("runecloth") == 0, "questie off: no recipe rows")
  run("FACONTACTS","questie on")
  print("0.9.25 questie recipe search ok")
  -- 0.9.36: Questie vendors for materials. In Undercity, the nearest seller of Mild Spices is the
  -- Undercity one from Questie, not Tai'tasi in Durotar (the only one you've met).
  npcs[9200]={name="UC Spicer",sub="Trade Goods",flags=4,fr="H",sp={[1497]={{60,40}}}}
  npcs[9201]={name="Ally Spicer",sub="Trade Goods",flags=4,fr="A",sp={[1497]={{61,41}}}}
  items[2678]={name="Mild Spices",class=7,vendors={9200,9201}}
  items[117]={name="Tough Jerky",class=0,vendors={9200}}
  db.entries["vendor:3184"]={kind="vendor",npcId=3184,name="Tai'tasi",title="Trade Supplies",zone="Durotar",mapID=1411,x=50,y=50,
    items={{name="Mild Spices",itemId=2678,priceCopper=40}}}
  cns.QuestieVendorsReset(); cns.OnContactsChanged()
  local oBest, oPos, oWorld = C_Map.GetBestMapForUnit, C_Map.GetPlayerMapPosition, C_Map.GetWorldPosFromMapPos
  C_Map.GetWorldPosFromMapPos=nil
  C_Map.GetBestMapForUnit=function() return 1458 end
  C_Map.GetPlayerMapPosition=function() return {GetXY=function() return .59,.41 end} end
  local v=FA.VendorNPC(2678,"Mild Spices")
  assert(v and v.n=="UC Spicer" and v.questie and v.m==1458, "Undercity: nearest seller is Questie's Undercity vendor: "..tostring(v and v.n))
  for _, h in ipairs(FA.Vendors.sellers(2678,"Mild Spices")) do assert(h.npc.n~="Ally Spicer", "other faction's vendor left out") end
  local fan=loadedFrames["ForeverArtisan_FirstAid"] and loadedFrames["ForeverArtisan_FirstAid"].ns
  if fan and fan.SourceFor then
    local src=fan.SourceFor(2678,"Mild Spices")
    assert(src:find("UC Spicer",1,true) and src:find("from Questie",1,true), "shopping list names the nearest vendor: "..src)
  end
  -- search finds the material with Questie's nearest vendor, and the /fa count includes it
  FA.QDB.Reset(); FA.QDB.BuildRecipeIndex(); cns.QuestieVendorsReset()
  local srow
  for _, d in ipairs(cns.SearchRows("spices")) do if d.left=="Mild Spices" and (d.right or ""):find("Questie") then srow=d end end
  assert(srow and srow.right:find("UC Spicer, ",1,true) and not srow.right:find("Sold by",1,true) and srow.npc and srow.npc.m==1458, "search: Questie vendor for a material")
  assert(srow.tipFn():find("a vendor you haven't met yet",1,true) and srow.tipFn():find("Sold by UC Spicer",1,true), "material row tooltip")
  local mineRow
  for _, d in ipairs(cns.SearchRows("spices")) do if d.left=="Mild Spices" and not (d.right or ""):find("Questie") then mineRow=d end end
  assert(mineRow and mineRow.right:find("Tai'tasi",1,true), "your own vendor still listed")
  for _, d in ipairs(cns.SearchRows("spices")) do assert(not (d.right or ""):find("Ally Spicer",1,true), "other faction's vendor not searched") end
  assert(FA.Vendors.questieVendors()==1, "count: one Horde material vendor you haven't met, got "..tostring(FA.Vendors.questieVendors()))
  for _, d in ipairs(cns.SearchRows("jerky")) do assert(not (d.right or ""):find("Questie"), "food isn't indexed") end
  -- in Durotar, the vendor you've met there is nearest
  C_Map.GetBestMapForUnit=function() return 1411 end
  C_Map.GetPlayerMapPosition=function() return {GetXY=function() return .5,.5 end} end
  v=FA.VendorNPC(2678,"Mild Spices")
  assert(v and v.n=="Tai'tasi" and not v.questie, "Durotar: the vendor you've met")
  -- once you've met the Undercity vendor, your own record replaces Questie's copy
  C_Map.GetBestMapForUnit=function() return 1458 end
  C_Map.GetPlayerMapPosition=function() return {GetXY=function() return .59,.41 end} end
  db.entries["vendor:9200"]={kind="vendor",npcId=9200,name="UC Spicer",title="Trade Goods",zone="Undercity",mapID=1458,x=60,y=40,
    items={{name="Mild Spices",itemId=2678,priceCopper=40}}}
  cns.OnContactsChanged()
  local mineN, qN = 0, 0
  for _, h in ipairs(FA.Vendors.sellers(2678,"Mild Spices")) do if h.npc.n=="UC Spicer" then if h.npc.questie then qN=qN+1 else mineN=mineN+1 end end end
  assert(mineN==1 and qN==0, "met vendor replaces the Questie copy")
  assert(FA.Vendors.questieVendors()==0, "met vendor leaves the Questie count")
  db.entries["vendor:9200"]=nil; cns.OnContactsChanged()
  -- not a profession material: no Questie vendors
  local oInst=C_Item.GetItemInfoInstant
  C_Item.GetItemInfoInstant=function(id) if id==117 then return 117,"x","x","",1,0,0 end return oInst(id) end
  cns.QuestieVendorsReset()
  assert(#FA.Vendors.sellers(117,"Tough Jerky")==0, "food isn't a profession material")
  C_Item.GetItemInfoInstant=oInst
  -- Questie off: back to the vendors you've met
  run("FACONTACTS","questie off")
  v=FA.VendorNPC(2678,"Mild Spices")
  assert(v and v.n=="Tai'tasi", "questie off: only vendors you've met")
  for _, d in ipairs(cns.SearchRows("spices")) do assert(not (d.right or ""):find("Questie"), "questie off: no Questie search rows") end
  assert(FA.Vendors.questieVendors()==0, "questie off: no count")
  run("FACONTACTS","questie on")
  db.entries["vendor:3184"]=nil; cns.QuestieVendorsReset(); cns.OnContactsChanged()
  C_Map.GetBestMapForUnit, C_Map.GetPlayerMapPosition, C_Map.GetWorldPosFromMapPos = oBest, oPos, oWorld
  print("0.9.36 questie vendors ok")
  -- 0.9.37: /fafish derby says where the time came from, like the Derby tab
  do
    local fns2=loadedFrames["ForeverArtisan_Fishing"].ns
    local d=fns2.derby
    local oS, oE, oSrc = d.start, d.stop, d.source
    d.start, d.stop, d.source = time()+3600*30, time()+3600*32, "calendar"
    local oR=fns2.RefreshDerby; fns2.RefreshDerby=function() return d end
    local n0=#chat; run("FAFISH","derby")
    local line=tostring(chat[#chat] or "")
    assert(#chat>n0 and line:find("Next derby:",1,true) and line:find("from the in-game calendar",1,true), "derby source: calendar: "..line)
    d.source="schedule"; run("FAFISH","derby")
    line=tostring(chat[#chat] or "")
    assert(line:find("estimated",1,true) and line:find("in-game calendar yet",1,true), "derby source: estimate: "..line)
    fns2.RefreshDerby=oR; d.start, d.stop, d.source = oS, oE, oSrc
  end
  -- 0.9.37: class trainers from Questie, your class only; an older saved list is read again once
  npcs[9010]={name="Orgy Druid",sub="Druid Trainer",flags=19,fr="H",sp={[1637]={{40,40}}}}
  npcs[9011]={name="Orgy Warrior",sub="Warrior Trainer",flags=19,fr="H",sp={[1637]={{41,41}}}}
  -- 0.9.52: innkeepers, flight masters and banks too (search: "nearest innkeeper"), never as trainers
  npcs[9020]={name="Innkeeper Gryshka",sub="Innkeeper",flags=65667,fr="H",sp={[1637]={{54,68}}}}
  npcs[9021]={name="Innkeeper Allison",sub="Innkeeper",flags=65667,fr="A",sp={[1519]={{52,65}}}}
  npcs[9022]={name="Doras",sub="Wind Rider Master",flags=8195,fr="H",sp={[1637]={{45,63}}}}
  db.questieCache={version="?",contract=3,list={}} -- no schema: saved before class trainers
  cns.QuestieReset(); db.questieCache={version="?",contract=3,list={}}; cns.BuildQuestieTrainers(); cns.OnContactsChanged()
  assert(db.questieCache.schema==3, "old saved list read again")
  do
    local FA=ForeverArtisan
    local pg
    for _,g in ipairs(FA.SearchAll("innkeeper")) do if g.key=="places" then pg=g end end
    assert(pg and pg.rows[1] and pg.rows[1].left:find("Innkeeper Gryshka",1,true), "search finds your faction's innkeeper")
    for _,r in ipairs(pg.rows) do assert(not r.left:find("Allison",1,true), "not the other faction's") end
    for _,g in ipairs(FA.SearchAll("innkeeper")) do assert(g.key~="trainers", "an innkeeper isn't a trainer") end
    local fg
    for _,g in ipairs(FA.SearchAll("wind rider")) do if g.key=="places" then fg=g end end
    assert(fg and fg.rows[1].left:find("Doras",1,true), "flight master")
    -- "flight" finds a Wind Rider Master too (Kerry, Booty Bay); "inn" an Innkeeper; "bank" doesn't
    local fl
    for _,g in ipairs(FA.SearchAll("flight")) do if g.key=="places" then fl=g end end
    local hasDoras=false for _,r in ipairs(fl and fl.rows or {}) do if r.left:find("Doras",1,true) then hasDoras=true end end
    assert(hasDoras, "flight finds the wind rider master")
    local ig
    for _,g in ipairs(FA.SearchAll("inn")) do if g.key=="places" then ig=g end end
    assert(ig and ig.rows[1].left:find("Gryshka",1,true), "inn finds the innkeeper")
    for _,g in ipairs(FA.SearchAll("bank")) do if g.key=="places" then for _,r in ipairs(g.rows) do assert(not r.left:find("Doras",1,true), "bank isn't a flight master") end end end
    for _, h in ipairs(cns.NearestTrainerHits("class")) do assert(h.npc.k~="place", "not a class trainer") end
    assert(cns.DetailText(fg.rows[1].npc):find("From Questie's database.",1,true) and not cns.DetailText(fg.rows[1].npc):find("training window",1,true), "detail: no training note")
    print("0.9.52 innkeepers and flights ok")
  end
  local cl={}
  for _, h in ipairs(cns.NearestTrainerHits("class")) do cl[h.npc.n]=h.npc end
  assert(cl["Orgy Druid"] and cl["Orgy Druid"].questie, "Questie class trainer for your class")
  local anyWar=false
  for _, npc in ipairs(cns.Contacts()) do if npc.n=="Orgy Warrior" then anyWar=true end end
  assert(not anyWar, "other classes' trainers left out")
  -- other continent: your capitals first, and a city's subzones sort with it
  local hs={ {npc={n="A",z="Hillsbrad Foothills",m=999,x=1,y=1,age=0}}, {npc={n="B",z="Undercity",s="Magic Quarter",m=998,x=1,y=1,age=0}},
             {npc={n="C",z="Undercity",m=997,x=1,y=1,age=0}}, {npc={n="D",z="Arathi Highlands",m=996,x=1,y=1,age=0}} }
  cns.SortHits(hs)
  local order=hs[1].npc.n..hs[2].npc.n..hs[3].npc.n..hs[4].npc.n
  assert(order=="BCDA" or order=="CBDA", "capitals first, then zones: "..order)
  npcs[9010]=nil; npcs[9011]=nil; cns.QuestieReset(); db.questieCache=nil; cns.BuildQuestieTrainers(); cns.OnContactsChanged()
  -- a QuestieDB we can't read: the feature stays off, no errors
  LibQuestieDB.RequireContract=function() return false end
  cns.QuestieReset(); db.questieCache=nil; cns.BuildQuestieTrainers(); cns.OnContactsChanged()
  for _, npc in ipairs(cns.Contacts()) do assert(not npc.questie, "incompatible QuestieDB ignored") end
  run("FACONTACTS","questie")
  LibQuestieDB=nil; cns.QuestieReset(); cns.OnContactsChanged()
  run("FACONTACTS","questie")
  -- the /fa panel names what it works with
  run("FOREVERARTISAN","")
  local pnl=_G.ForeverArtisanPanel
  local wt=pnl and pnl.AddonsText and pnl.AddonsText()
  print("WORKS LINE", wt)
  assert(wt and wt:find("Works best with") and wt:find("Questie") and wt:find("Syndicator") and not wt:find("ReadyCheck"), "works-with line, nothing checked without the addons")
  C_Timer=oldTimer
  db.entries=saved; db.settings.seedsOff=true
  cns.OnContactsChanged()
  print("0.9.19 questie ok")
end
-- 0.9.19: what your alts hold (stubbed Syndicator)
do
  local FA=ForeverArtisan
  local oldName=UnitName
  UnitName=function() return "Tester" end
  Syndicator={ API={ IsReady=function() return true end,
    GetInventoryInfoByItemID=function(id) if id==2589 then return { characters={
      {character="Tester",bags=3,bank=0,mail=0}, {character="Altie",bags=5,bank=4,mail=0}, {character="Banky",bags=0,bank=0,mail=2} }, guilds={} } end
      return { characters={}, guilds={} } end } }
  local total, list = FA.AltStock(2589)
  assert(total==11 and list[1].name=="Altie" and list[1].n==9, "alts counted, you left out, most first")
  local note, tip = FA.AltShopText(2589, 20)
  assert(note:find("11 on alts") and tip:find("Altie: 5 in bags, 4 in the bank") and tip:find("Covers 11 of the 20"), "shopping row note")
  note, tip = FA.AltShopText(2589, 5)
  assert(tip:find("instead of buying"), "enough on alts")
  note, tip = FA.AltShopText(2589, 5, 5)
  assert(note:find("11 on alts") and tip:find("instead of crafting"), "craft rows show alts too")
  assert(FA.AltShopText(2589, 0)=="" , "nothing missing: no note")
  assert(FA.AltStock(9999)==nil, "nobody has it")
  -- Forever names: you're "Boomz Dynamitez", UnitName says "Boomz"; another alt is "Boomz Dynamite"
  UnitName=function() return "Boomz" end
  local inv={characters={{character="Boomz Dynamitez",realmNormalized="PvE",bags=0,bank=8,mail=0},
    {character="Boomz Dynamite",realmNormalized="PvE",bags=3,bank=0,mail=0}},guilds={}}
  Syndicator.API.GetInventoryInfoByItemID=function() return inv end
  Syndicator.API.GetCurrentCharacter=function() return "Boomz Dynamitez-PvE" end
  total, list = FA.AltStock(2450)
  assert(total==3 and #list==1 and list[1].name=="Boomz Dynamite", "your own bank isn't 'on alts': "..tostring(total))
  -- an older Syndicator without GetCurrentCharacter: first name and the same bags count
  Syndicator.API.GetCurrentCharacter=nil
  COUNTS[2450]=0
  total, list = FA.AltStock(2450)
  assert(total==3 and list[1].name=="Boomz Dynamite", "fallback: first name plus matching bags")
  COUNTS[2450]=nil
  UnitName=function() return "Tester" end
  Syndicator.API.GetInventoryInfoByItemID=function(id) if id==2589 then return { characters={
      {character="Tester",bags=3,bank=0,mail=0}, {character="Altie",bags=5,bank=4,mail=0}, {character="Banky",bags=0,bank=0,mail=2} }, guilds={} } end
      return { characters={}, guilds={} } end
  run("FOREVERARTISAN","alts off")
  assert(FA.AltStock(2589)==nil and FA.SyndicatorStatus()=="off", "alts off")
  run("FOREVERARTISAN","alts on")
  assert(FA.AltStock(2589), "alts back on")
  Syndicator.API.GetInventoryInfoByItemID=function() error("changed") end
  assert(FA.AltStock(2589)==nil, "a Syndicator we can't read: quietly nothing")
  Syndicator=nil
  assert(FA.AltStock(2589)==nil and FA.SyndicatorStatus()=="missing", "no Syndicator")
  UnitName=oldName
  print("0.9.19 alts ok")
end
-- 0.9.19: herb and ore spots (stubbed GatherMate2)
do
  local FA=ForeverArtisan
  assert(FA.GatherStatus()=="missing" and FA.GatherZones("herb","Peacebloom")==nil, "no GatherMate2: nothing")
  local function enc(x,y) return math.floor(x*100)*1000000 + math.floor(y*100)*100 end
  GatherMate2={ nodeIDs={["Herb Gathering"]={Peacebloom=401, Silverleaf=402, Liferoot=412}, Mining={["Copper Vein"]=201}},
    GetIDForNode=function(self,t,n) return self.nodeIDs[t][n] end,
    gmdbs={} }
  -- like GatherMate2 itself: a lookup table over the main storage and a storage add-on
  local function proxy(base, extra)
    return setmetatable({__gm2_prefix="X", __gm2_base_storage=base, __gm2_storage_map={Data=extra}},
      {__index=function(_,k) return extra[k] or base[k] end})
  end
  GatherMate2.gmdbs["Herb Gathering"]=proxy({ [1443]={[enc(20,71)]=401,[enc(50,50)]=401,[enc(30,30)]=402,[enc(60,20)]=412} },
    { [1412]={[enc(40,40)]=401,[enc(41,41)]=401,[enc(42,42)]=401} })
  GatherMate2.gmdbs["Mining"]=proxy({}, { [1412]={[enc(60,60)]=201} })
  assert(FA.GatherStatus()=="on", "GatherMate2 on")
  local oldBest, oldPos=C_Map.GetBestMapForUnit, C_Map.GetPlayerMapPosition
  C_Map.GetBestMapForUnit=function() return 1443 end
  C_Map.GetPlayerMapPosition=function() return {GetXY=function() return .2,.7 end} end
  local list,total=FA.GatherZones("herb","Peacebloom")
  assert(total==5 and list[1].m==1443 and list[1].here and list[2].n==3, "your zone first, then most spots")
  assert(FA.GatherZoneText("herb","Peacebloom"):find("Desolace"), "zone text")
  local tip=FA.GatherTip("herb","Peacebloom")
  assert(tip:find("from GatherMate2") and tip:find("you're here") and tip:find("waypoint"), "tooltip")
  assert(FA.GatherZones("mine","Copper Vein"), "mining spots")
  assert(FA.GatherZones("herb","Black Lotus")==nil, "unknown node: nothing")
  local oldV=FA.Vendors; local got
  FA.Vendors={waypoint=function(n) got=n end}
  assert(FA.GatherWaypoint("herb","Peacebloom") and got.m==1443 and math.abs(got.x-20)<0.01 and math.abs(got.y-71)<0.01, "nearest spot on your map")
  FA.Vendors=oldV
  -- Herbalism and Mining pick next use it, chat and windows don't error
  local hns=loadedFrames["ForeverArtisan_Herbalism"].ns
  local now,_,hsk=hns.PickNext()
  assert(now[1].name=="Liferoot" and not now[1].where and now[1].gm=="Desolace", "pick next shows GatherMate2 zones")
  -- the Progress page: the row says where, hovers list the spots, a click sets the waypoint
  run("FAHERB",""); run("FAHERB","")
  for i=1,#frames do local b=frames[i] if b._text=="Progress" and b.scripts.OnClick then pcall(b.scripts.OnClick,b) end end
  local row
  for _,t in ipairs({"Progress","Herb guide"}) do
    for i=1,#frames do local b=frames[i] if b._text==t and b.scripts.OnClick then pcall(b.scripts.OnClick,b) end end
  end
  local rows=0
  for i=1,#frames do local r=frames[i]
    if r.data and r.data.node=="Liferoot" and r.scripts.OnClick and r.right._text:find("GatherMate2") then row=r; rows=rows+1 end
  end
  assert(rows>=2, "Pick next and the Herb guide both show GatherMate2 zones")
  assert(row and row.right._text:find("GatherMate2"), "Pick next row names the zone")
  assert(row.tipFn():find("Known spots"), "row tooltip lists the spots")
  got=nil; FA.Vendors={waypoint=function(n) got=n end}
  row.scripts.OnClick(row)
  assert(got and got.n=="Liferoot" and got.m==1443, "row click sets the waypoint")
  FA.Vendors=oldV
  run("FAHERB","next"); run("FAMINING","next")
  run("FOREVERARTISAN","gather off")
  assert(FA.GatherStatus()=="off" and FA.GatherZones("herb","Peacebloom")==nil, "gather off")
  run("FOREVERARTISAN","gather on")
  run("FOREVERARTISAN","")
  local pnl=_G.ForeverArtisanPanel
  local wt=pnl.AddonsText()
  assert(wt:find("GatherMate2"), "Add-ons tab names GatherMate2")
  -- 0.9.42: a German client (GatherMate2 looks names up in the game's language): still readable
  local enIDs=GatherMate2.nodeIDs
  GatherMate2.nodeIDs={["Herb Gathering"]={["Friedensblume"]=401,["Silberblatt"]=402,["Lebenswurz"]=412}, Mining={["Kupfervorkommen"]=201}}
  FA.GatherReset()
  assert(FA.GatherStatus()=="on", "German client: on")
  local _,tot2=FA.GatherZones("herb","Peacebloom")
  assert(tot2==5 and FA.GatherZones("mine","Copper Vein"), "German client: spots by GatherMate2's fixed ids")
  GatherMate2.nodeIDs=enIDs
  -- the fixed ids cover every herb and ore the modules know
  for _,h in ipairs(loadedFrames["ForeverArtisan_Herbalism"].ns.HERBS) do assert(FA._GM_IDS.herb[h[2]], "GatherMate2 id for "..h[2]) end
  for _,n in ipairs(loadedFrames["ForeverArtisan_Mining"].ns.NODES) do assert(FA._GM_IDS.mine[n[2]], "GatherMate2 id for "..n[2]) end
  GatherMate2.GetIDForNode=function() error("changed") end; GatherMate2.nodeIDs=nil
  FA.GatherReset()
  assert(FA.GatherStatus()=="incompatible" and FA.GatherZones("herb","Peacebloom")==nil, "a GatherMate2 we can't read: nothing")
  GatherMate2=nil; FA.GatherReset()
  assert(FA.GatherStatus()=="missing", "gone")
  -- 0.9.37: no GatherMate2, Questie installed: its herb and ore spawn points
  local oLQ=rawget(_G,"LibQuestieDB")
  local spawns={ [1618]={[405]={{20,71},{50,50}}}, [656160]={[405]={{22,70}}}, [1731]={[17]={{60,60}}}, [2041]={[405]={{-1,-1}}} }
  LibQuestieDB={ contractVersion=3, RequireContract=function(v) return v>=1 and v<=3 end,
    Object={ spawns=function(id) return spawns[id] end },
    Support={ Get=function() return { private={ areaIdToUiMapId="return {[405]=1443,[17]=1413}" } } end } }
  FA.QDB.Reset(); FA.GatherReset()
  C_Map.GetBestMapForUnit=function() return 1443 end
  C_Map.GetPlayerMapPosition=function() return {GetXY=function() return .21,.70 end} end
  local ql,qt,qsrc=FA.GatherZones("herb","Peacebloom")
  assert(ql and qsrc=="Questie" and FA.GatherSource("herb","Peacebloom")=="Questie" and qt==3 and ql[1].m==1443 and ql[1].here, "Questie herb spots, with the small node")
  assert(FA.GatherTip("herb","Peacebloom"):find("from Questie",1,true), "tooltip names Questie")
  assert(FA.GatherZones("mine","Copper Vein") and FA.GatherZones("mine","Copper Vein")[1].m==1413, "Questie ore spots")
  assert(FA.GatherZones("herb","Liferoot")==nil, "no real spot: nothing")
  assert(FA.GatherZones("herb","Not A Herb")==nil, "unknown node: nothing")
  local qgot; local oldV2=FA.Vendors; FA.Vendors={waypoint=function(n) qgot=n end}
  assert(FA.GatherWaypoint("herb","Peacebloom") and qgot.m==1443 and math.abs(qgot.x-22)<0.01 and math.abs(qgot.y-70)<0.01, "nearest Questie spot")
  FA.Vendors=oldV2
  run("FOREVERARTISAN","gather off")
  assert(FA.GatherZones("herb","Peacebloom")==nil, "gather off: Questie spots off too")
  run("FOREVERARTISAN","gather on")
  ForeverArtisanContactsDB.settings.questieOff=true; FA.GatherReset()
  assert(FA.GatherZones("herb","Peacebloom")==nil, "questie off: no Questie spots")
  ForeverArtisanContactsDB.settings.questieOff=nil; FA.GatherReset()
  -- Questie clears the common nodes' spawns (Bruiseweed): read QuestieDB's stored row instead
  local oMeta, oEnc = C_AddOns and C_AddOns.GetAddOnMetadata, rawget(_G,"C_EncodingUtil")
  C_AddOns = C_AddOns or {}
  local store={ ["X-Object-1622-4"]="~2~", ["X-Object-1622-4-1"]="BRUISE", ["X-Object-1622-4-2"]="WEED" }
  C_AddOns.GetAddOnMetadata=function(addon,key) if addon=="QuestieDB" then return store[key] end return oMeta and oMeta(addon,key) end
  C_EncodingUtil={ DecodeBase64=function(v) return "bytes:"..v end,
    DeserializeCBOR=function(b) if b=="bytes:BRUISEWEED" then return {[405]={{40,40},{41,41}}} end end }
  FA.GatherReset()
  local bl,bt,bs=FA.GatherZones("herb","Bruiseweed")
  assert(bl and bs=="Questie" and bt==2 and bl[1].m==1443, "cleared node read from QuestieDB's stored row")
  store["X-Object-1622-4-2"]=nil; FA.GatherReset()
  assert(FA.GatherZones("herb","Bruiseweed")==nil, "a missing part: nothing, no error")
  C_AddOns.GetAddOnMetadata=oMeta; C_EncodingUtil=oEnc; FA.GatherReset()
  -- every node in Herbalism and Mining has its Questie IDs
  for _, h in ipairs(loadedFrames["ForeverArtisan_Herbalism"].ns.HERBS) do assert(FA.GATHER_QIDS.herb[h[2]], "Questie IDs for "..h[2]) end
  for _, n in ipairs(loadedFrames["ForeverArtisan_Mining"].ns.NODES) do assert(FA.GATHER_QIDS.mine[n[2]], "Questie IDs for "..n[2]) end
  LibQuestieDB=oLQ; FA.QDB.Reset(); FA.GatherReset()
  C_Map.GetBestMapForUnit, C_Map.GetPlayerMapPosition=oldBest, oldPos
  print("0.9.19 gather ok")
end
-- 0.9.19: a warning when another addon updates and we can't read it any more
do
  local FA=ForeverArtisan
  local P0=print; local out={}
  local function cap() out={} print=function(...) local t={} for i=1,select("#",...) do t[#t+1]=tostring(select(i,...)) end out[#out+1]=table.concat(t," ") end end
  local function said(w) for _,l in ipairs(out) do if l:find(w,1,true) then return true end end end
  ForeverArtisanSettings.addonWarned=nil
  for _,a in ipairs(FA.AddonHealth()) do assert(a.state=="missing", a.name.." missing") end
  Syndicator={API={IsReady=function() return true end}} -- an update without the call we use
  cap(); FA.AddonWarn(); print=P0
  assert(said("can't read this version of Syndicator") and said("foreverartisan.app/bug"), "warns once")
  cap(); FA.AddonWarn(); print=P0
  assert(not said("Syndicator"), "not again for the same version")
  cap(); run("FOREVERARTISAN","version"); print=P0
  assert(said("Syndicator") and said("can't read this version"), "/fa version says so")
  run("FOREVERARTISAN","")
  if not _G.ForeverArtisanPanel._shown then run("FOREVERARTISAN","") end
  run("FOREVERARTISAN","alts") -- redraws the open panel
  local wt=_G.ForeverArtisanPanel.AddonsText()
  assert(wt:find("can't read"), "panel marks it")
  Syndicator.API.GetInventoryInfoByItemID=function() return {characters={}} end
  cap(); FA.AddonWarn(); print=P0
  assert(not said("Syndicator") and ForeverArtisanSettings.addonWarned.Syndicator==nil, "readable again: quiet, and re-armed")
  Syndicator=nil
  print("0.9.19 addon check ok")
end
-- 0.9.19.1: fishing with auto loot that skips the loot window: the catch comes from the chat line
do
  local db=loadedFrames["ForeverArtisan_Fishing"].ns.DB()
  local function total() local c=0 for _,z in pairs(db.zones) do c=c+(z.catches or 0) end return c end
  local function items(id) local n=0 for _,z in pairs(db.zones) do local it=z.items[id] if it then n=n+it.n end end return n end
  local oldT=GetTime; local clock=5000; GetTime=function() return clock end
  local fish="You receive loot: |cffffffff|Hitem:6291|h[Raw Brilliant Smallfish]|h|r."
  local c0, f0, r0 = total(), items(6291), #db.raw
  fire("UNIT_SPELLCAST_SUCCEEDED","player","guid",7620)
  fire("UNIT_SPELLCAST_CHANNEL_START","player","guid",7620)
  clock=clock+10
  fire("UNIT_SPELLCAST_CHANNEL_STOP","player","guid",7620)
  fire("CHAT_MSG_LOOT", fish)
  assert(total()==c0+1 and items(6291)==f0+1 and #db.raw==r0+1, "auto-looted catch counted from chat")
  clock=clock+0.5
  fire("CHAT_MSG_LOOT", "You receive loot: |cffffffff|Hitem:6358|h[Oily Blackmouth]|h|rx2.")
  assert(total()==c0+1 and items(6358)>=2 and #db.raw[#db.raw].items==2, "a second line joins the same catch")
  -- mob loot later, no cast: not a fish
  clock=clock+60
  fire("CHAT_MSG_LOOT", "You receive loot: |cffffffff|Hitem:2589|h[Linen Cloth]|h|r.")
  assert(total()==c0+1 and items(2589)==0, "loot away from fishing isn't a catch")
  -- loot window path, then its chat line: counted once
  local saved={GetNumLootItems,GetLootSlotLink,GetLootSlotInfo,IsFishingLoot}
  GetNumLootItems=function() return 1 end
  GetLootSlotLink=function() return "|cffffffff|Hitem:6291|h[Raw Brilliant Smallfish]|h|r" end
  GetLootSlotInfo=function() return 0,"Raw Brilliant Smallfish",1,nil,1 end
  IsFishingLoot=function() return true end
  fire("UNIT_SPELLCAST_SUCCEEDED","player","guid",7620)
  fire("UNIT_SPELLCAST_CHANNEL_START","player","guid",7620)
  clock=clock+5
  fire("LOOT_OPENED")
  fire("UNIT_SPELLCAST_CHANNEL_STOP","player","guid",7620)
  fire("CHAT_MSG_LOOT", fish)
  assert(total()==c0+2, "loot window catch not counted twice")
  GetNumLootItems,GetLootSlotLink,GetLootSlotInfo,IsFishingLoot=saved[1],saved[2],saved[3],saved[4]
  -- a cast that got away, then a mob: nothing
  clock=clock+30
  fire("UNIT_SPELLCAST_SUCCEEDED","player","guid",7620)
  fire("UI_ERROR_MESSAGE", 0, ERR_FISH_ESCAPED or "Fish escaped!")
  fire("CHAT_MSG_LOOT", fish)
  assert(total()==c0+2, "escaped cast: no catch")
  GetTime=oldT
  print("0.9.19.1 auto-loot fishing ok")
end
-- 0.9.20: a trainer with no job title (Cook Torka) still counts for its trade
do
  local cdb=ForeverArtisanContactsDB
  local cns=loadedFrames["ForeverArtisan_Contacts"].ns
  cdb.entries["trainer:777001"]={kind="trainer",npcId=777001,name="Cook Torka",zone="Durotar",mapID=1411,x=50,y=50,
    skills={{name="Journeyman Cook",skillReq="Cooking 50",priceCopper=500},{name="Spiced Wolf Meat",skillReq="Cooking 10"},{name="Boiled Clams",skillReq="Cooking 50"}}}
  cns.OnContactsChanged()
  local found=false
  for _,h in ipairs(cns.NearestTrainerHits("Cooking")) do if h.npc.n=="Cook Torka" then found=true end end
  assert(found, "untitled trainer listed under Cooking from what it teaches")
  local fa=false
  for _,h in ipairs(cns.NearestTrainerHits("First Aid")) do if h.npc.n=="Cook Torka" then fa=true end end
  assert(not fa, "and not under other trades")
  cdb.entries["trainer:777001"]=nil; cns.OnContactsChanged()
  print("0.9.20 untitled trainer ok")
end
-- Discord link: a copy box and a call-out on the panel, and /fa discord
do
  run("FOREVERARTISAN","")
  local pnl=_G.ForeverArtisanPanel
  assert(pnl.discord and (pnl.discord._text or pnl.discord:GetText())==ForeverArtisan.DISCORD, "panel has the Discord box")
  local P0=print; local out={}
  print=function(...) out[#out+1]=table.concat({...}," ") end
  run("FOREVERARTISAN","discord"); print=P0
  local saw=false for _,l in ipairs(out) do if l:find("discord.gg",1,true) then saw=true end end
  assert(saw and pnl._shown and pnl.tab=="info", "/fa discord names it and opens the Info tab")
  if ForeverArtisan.Prelaunch() then
    assert(pnl.discordNews and pnl.discordNews._text:find("now live"), "pre-launch Discord call-out")
  end
  print("0.9.21 discord link ok")
end
-- 0.9.24 feedback: /fa feedback is one Discord line; login shows it once
do
  local P0=print; local out={}
  local cap=function(...) local t={} for i=1,select("#",...) do t[#t+1]=tostring(select(i,...)) end out[#out+1]=table.concat(t," ") end
  print=cap; run("FOREVERARTISAN","feedback"); print=P0
  local txt=table.concat(out,"\n")
  assert(#out==1 and txt:find(ForeverArtisan.DISCORD,1,true) and txt:find("#suggestions",1,true), "/fa feedback is one Discord line: "..txt)
  assert(_G.ForeverArtisanPanel.tab=="info", "/fa feedback opens Info")
  assert(not txt:find("!",1,true), "no exclamation marks")
  -- 0.9.25: a Discord popup once before launch and once more at launch, 20 s after login, never in combat
  local S=ForeverArtisanSettings
  local oldT, oldTime, oldCombat = C_Timer, time, InCombatLockdown
  C_Timer={After=function(_,fn) fn() end, NewTicker=function() return {Cancel=function() end} end}
  local shown={}
  StaticPopupDialogs={} StaticPopup_Show=function(name) shown[#shown+1]=StaticPopupDialogs[name].text return {} end
  S.discordPopupPre, S.discordPopupLaunch = nil, nil
  out={} print=cap; fire("PLAYER_LOGIN"); print=P0
  assert(#shown==1 and shown[1]:find("now live") and shown[1]:find("help shape ForeverArtisan before launch on November 4") and S.discordPopupPre and not shown[1]:find("!",1,true), "popup before launch")
  local dlg=StaticPopupDialogs.FOREVERARTISAN_DISCORD
  local eb={_t="",SetText=function(e,t) e._t=t end,GetText=function(e) return e._t end,SetFocus=function() end,HighlightText=function() end}
  dlg.OnShow({editBox=eb}); assert(eb._t==ForeverArtisan.DISCORD, "link in the box")
  eb._t="x"; dlg.EditBoxOnTextChanged(eb); assert(eb._t==ForeverArtisan.DISCORD, "the box can't be edited")
  fire("PLAYER_LOGIN"); assert(#shown==1, "only once before launch")
  time=function(t) if t then return oldTime(t) end return ForeverArtisan.LAUNCH_AT + 3600 end
  InCombatLockdown=function() return true end
  fire("PLAYER_LOGIN"); assert(#shown==1, "not in combat")
  InCombatLockdown=oldCombat
  fire("PLAYER_REGEN_ENABLED")
  assert(#shown==2 and shown[2]:find("WoW Forever is live") and S.discordPopupLaunch, "once more at launch, after the fight")
  fire("PLAYER_LOGIN"); assert(#shown==2, "then never again")
  C_Timer, time = oldT, oldTime
  StaticPopupDialogs=nil StaticPopup_Show=nil
  out={} print=cap; run("FOREVERARTISAN","bug"); print=P0
  assert(table.concat(out,"\n"):find("foreverartisan.app/bug",1,true), "/fa bug still points at the bug form")
  print("0.9.24 feedback ok")
end
-- 0.9.24 /fa clash: /foreverartisan works; another addon's /fa gets one note naming /artisan
do
  assert(SLASH_FOREVERARTISAN3=="/foreverartisan", "long command registered")
  local P0=print; local out={}
  local cap=function(...) local t={} for i=1,select("#",...) do t[#t+1]=tostring(select(i,...)) end out[#out+1]=table.concat(t," ") end
  assert(not ForeverArtisan.SlashClash(), "no clash on its own")
  ForeverArtisanSettings.slashClashSeen=nil
  print=cap; fire("PLAYER_LOGIN"); print=P0
  assert(not table.concat(out,"\n"):find("another addon also uses /fa",1,true), "quiet without a clash")
  _G.SLASH_OTHERAURAS1="/FA"
  assert(ForeverArtisan.SlashClash()=="OTHERAURAS", "spots the other /fa")
  out={} print=cap; fire("PLAYER_LOGIN"); print=P0
  local txt=table.concat(out,"\n")
  assert(txt:find("another addon also uses /fa",1,true) and txt:find("/artisan",1,true), "names /artisan: "..txt)
  out={} print=cap; fire("PLAYER_LOGIN"); print=P0
  assert(not table.concat(out,"\n"):find("another addon also uses /fa",1,true), "only once")
  _G.SLASH_OTHERAURAS1=nil
  print("0.9.24 slash clash ok")
end
-- Trade Contacts buttons on the /fa panel: each opens its tab; Nearest trainer opens with the menu up
do
  if not _G.ForeverArtisanPanel._shown then run("FOREVERARTISAN","") end
  local pnl=_G.ForeverArtisanPanel
  assert(pnl._shown and #pnl.tcButtons==4, "four Trade Contacts buttons")
  local cns=loadedFrames["ForeverArtisan_Contacts"].ns
  local function click(label)
    if not pnl._shown then run("FOREVERARTISAN","") end
    for _,b in ipairs(pnl.tcButtons) do if b._text==label then b.scripts.OnClick(b) end end
    return _G.ForeverArtisanContactsFrame
  end
  local cf=click("Contacts"); assert(cf and cf._shown and not pnl._shown, "Contacts opens the window")
  cf:Hide(); click("Limited stock"); assert(cf._shown, "Limited stock opens the window")
  cf:Hide(); click("Open search"); assert(cf._shown, "Open search opens the window")
  cf:Hide()
  local menuUp
  local O=cns.OpenNearest; cns.OpenNearest=function() menuUp=O() end
  click("Nearest trainer"); cns.OpenNearest=O
  assert(cf._shown and menuUp, "Nearest trainer opens the window with its menu up")
  cf:Hide()
  print("0.9.21 panel contacts buttons ok")
  -- 0.9.52: no second search box on the Contacts tab (the panel's own box searches Trade Contacts)
  run("FOREVERARTISAN","")
  assert(not pnl.tcSearch and not pnl.tcRows, "no search box on the Contacts tab")
  assert(pnl.tcButtons[1]._text=="Open search", "the button says what it does")
  print("0.9.52 contacts tab without its own search ok")
end
-- the /fa panel's tabs: Modules, Trade Contacts, Info
do
  local pnl=_G.ForeverArtisanPanel
  for _,k in ipairs({"modules","market","contacts","settings","info"}) do assert(pnl.pages[k] and pnl.tabs[k], "tab "..k) end
  assert(not pnl.pages.addons, "no Add-ons tab: the works-with line covers it")
  if not pnl._shown then run("FOREVERARTISAN","") end
  pnl.tabs.contacts.scripts.OnClick(pnl.tabs.contacts)
  assert(pnl.tab=="contacts" and pnl.pages.contacts._shown and not pnl.pages.modules._shown, "switches tabs")
  -- what Trade Contacts knows, by source
  local kt=pnl.known._text or pnl.known:GetText()
  assert(kt:find("You've met:") and kt:find("From Questie"), "says where its contacts come from: "..kt)
  -- Questie still being read: say so, then the count once it's done (the open panel redraws itself)
  local FA=ForeverArtisan
  local oQS, oC = FA.QuestieStatus, FA.Vendors.counts
  local ready=false
  FA.QuestieStatus=function() if ready then return "on", 77 end return "reading", 0 end
  FA.Vendors.counts=function() return 110, 52, 0, ready and 77 or 0 end
  FA.RefreshPanel()
  kt=pnl.known._text
  assert(kt:find("reading") and not kt:find("0 trainers"), "no '0 from Questie' while reading: "..kt)
  ready=true
  loadedFrames["ForeverArtisan_Contacts"].ns.OnContactsChanged()
  kt=pnl.known._text
  assert(kt:find("77 more trainers") and kt:find("129 trainers"), "count shows once read: "..kt)
  FA.QuestieStatus, FA.Vendors.counts = oQS, oC
  -- Settings: the slash-command switches as boxes
  local R=pnl.settingRows
  -- 0.9.51: the tooltip switches moved to the Tooltips tab (tip_<kind>)
  for _,k in ipairs({"minimap","tip_price","updates","questie","seeds","alts","gather","titles"}) do assert(R[k], "setting "..k) end
  local function click(k, on) R[k].check._checked=on; R[k].check.GetChecked=function() return on end; R[k].check.scripts.OnClick(R[k].check) end
  click("tip_price", false); assert(ForeverArtisanSettings.priceTips==false and not FA.PriceTipsOn(), "prices off")
  click("tip_price", true); assert(FA.PriceTipsOn(), "prices back on")
  assert(R.tip_de, "setting tip_de")
  click("tip_de", false); assert(ForeverArtisanSettings.deTips==false and not FA.DisenchantTipsOn(), "disenchant tooltips off")
  click("tip_de", true); assert(FA.DisenchantTipsOn() and ForeverArtisanSettings.deTips==nil, "disenchant tooltips back on")
  -- the update reminder could never be turned off ("(not on) and false or nil" is always nil)
  click("updates", false); assert(ForeverArtisanSettings.updateCheck==false and not FA.UpdateCheckOn(), "update reminder off")
  click("updates", true); assert(FA.UpdateCheckOn() and ForeverArtisanSettings.updateCheck==nil, "update reminder back on")
  local hidden0=ForeverArtisanSettings.minimapHide
  click("minimap", false); assert(ForeverArtisanSettings.minimapHide, "minimap hidden")
  click("minimap", true); assert(not ForeverArtisanSettings.minimapHide, "minimap shown")
  ForeverArtisanSettings.minimapHide=hidden0
  assert(R.alts.desc._text:find("Needs Syndicator"), "a missing addon says what it needs: "..R.alts.desc._text)
  click("titles", false); assert(not FA.TownNamesOn(), "titles off")
  click("titles", true); assert(FA.TownNamesOn(), "titles on")
  ForeverArtisanSettings.titlesPick=nil
  assert(pnl.town and pnl.plates, "names in town on the Settings tab")
  -- Info: the newest releases up to the running version
  local nt=pnl.news._text
  local _, nNews = nt:gsub("|cffd4a94e%d+%.%d+%.%d+|r", "")
  assert(nt:find(ForeverArtisan.Version(), 1, true) and nNews==3 and not nt:find("0.9.17"), "three newest: "..nt)
  run("FOREVERARTISAN","welcome"); assert(pnl.tab=="info", "/fa welcome opens Info")
  print("0.9.21 panel tabs ok")
end
-- launch: Forever's smaller herb nodes count as the herb; ore names with a word in front too
do
  local hb=loadedFrames["ForeverArtisan_Herbalism"].ns
  assert(hb.HerbByNode("Wilted Peacebloom").name=="Peacebloom" and hb.HerbByNode("Stunted Silverleaf").name=="Silverleaf", "small herb nodes")
  assert(hb.HerbByNode("Peacebloom").name=="Peacebloom" and hb.HerbByNode("Mailbox")==nil and hb.HerbByNode(nil)==nil, "exact and unknown")
  assert(hb.CultivationRuleLevel("Wilted Peacebloom")==1, "cultivation level for the small node")
  local mn=loadedFrames["ForeverArtisan_Mining"].ns
  assert(mn.NormalizeNode("Ooze Covered Mithril Deposit")=="Mithril Deposit" and mn.NormalizeNode("Small Copper Vein")=="Copper Vein"
    and mn.NormalizeNode("Copper Vein")=="Copper Vein" and mn.NormalizeNode("Strange Rock")=="Strange Rock", "ore node names")
  print("launch node names ok")
end
-- 0.9.35 fishing: session stats, day and night fish, pool alerts, rare catch alerts
do
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local FA=ForeverArtisan
  local oT, oAH, oGI, oCI, oGT, oPS, oGGT = GetTime, FA.AHPrice, GetItemInfo, C_Item, GetTime, PlaySound, GetGameTime
  local clock=10000 GetTime=function() return clock end
  local sounds, lastSound, lastChannel=0 PlaySound=function(k,ch) sounds=sounds+1 lastSound, lastChannel=k, ch end
  local info={[6291]={"Raw Brilliant Smallfish",1,1},[6358]={"Oily Blackmouth",1,1},[13759]={"Raw Nightfin Snapper",1,1},
    [6351]={"Dented Crate",1,1},[6360]={"Steelscale Crushfish",2,1},[777001]={"Odd Fish",1,1}}
  GetItemInfo=function(id) local e=info[id] if e then return e[1],nil,e[2],1,1,"Trade Goods","Meat",20,"",134400,e[3] end end
  C_Item=nil
  FA.AHPrice=function(id) if id==6358 then return 100 end end
  -- session value: Oily Blackmouth at the AH (95c after the cut), smallfish to a vendor (1c)
  local ses=fns.session
  ses.catches, ses.ups, ses.firstCatch, ses.value, ses.unpriced = 0, 0, nil, nil, nil
  fns.OnCatch({items={{id=6358,n=2},{id=6291,n=3}}})
  local st=fns.SessionStats()
  assert(st.value==2*95+3*1 and st.catches==1 and not st.perHour, "session value: "..tostring(st.value))
  clock=clock+30*60
  st=fns.SessionStats()
  assert(st.perHour and st.perHour.catches==2 and st.perHour.value==386, "per hour after 5 minutes")
  assert(fns.SessionLine():find("an hour"), fns.SessionLine())
  -- rare catches: a crate, an uncommon fish; a plain fish is not
  local warned
  local oFW=fns.Alert fns.Alert=function(txt) warned=txt end
  assert(fns.IsRareCatch(6351) and fns.IsRareCatch(6360) and not fns.IsRareCatch(6291), "rare catch rules")
  sounds=0; fns.OnCatch({items={{id=6351,n=1}}})
  assert(sounds==1 and warned and warned:find("Dented Crate"), "rare catch alert")
  ForeverArtisanFishingDB.settings.alerts=false; warned=nil
  fns.OnCatch({items={{id=6360,n=1}}})
  assert(not warned, "alerts off: quiet")
  ForeverArtisanFishingDB.settings.alerts=nil
  -- pools: names, a spot remembered, one alert a minute
  assert(fns.IsPoolName("Oily Blackmouth School") and fns.IsPoolName("Floating Wreckage") and fns.IsPoolName("School of Deviate Fish")
    and not fns.IsPoolName("Fishing Bobber") and not fns.IsPoolName("Mailbox"), "pool names")
  sounds=0; warned=nil
  assert(fns.SeenPool("Oily Blackmouth School") and sounds==1 and warned:find("Oily Blackmouth School"), "pool alert")
  assert(lastSound==3175 and lastChannel=="Master", "pool sound: a soft map ping (not the ready check), on Master")
  fns.SeenPool("Oily Blackmouth School")
  assert(sounds==1, "once a minute")
  local zone, sub = fns.Where()
  local pools=fns.PoolsAt(zone.." / "..sub)
  assert(#pools==1 and pools[1].spots==1 and pools[1].seen==2, "pool spot remembered")
  assert(fns.SeenPool("Fishing Bobber")==nil, "the bobber isn't a pool")
  fns.Alert=oFW
  -- the banner itself draws, with an icon
  fns.Alert("Fishing pool: Oily Blackmouth School", 136245, 0.35, 0.8, 1)
  assert(_G.ForeverArtisanFishingAlert and _G.ForeverArtisanFishingAlert:IsShown(), "alert banner shown")
  -- day and night: Nightfin is known; a fish only caught at night where you also fish by day is learned
  assert(fns.FishTime(13759)=="night" and fns.FishTime(6291)==nil, "known night fish")
  local raw=ForeverArtisanFishingDB.raw
  local keep=#raw
  for i=1,6 do raw[#raw+1]={zone="Test Zone",sub="Cove",gt="21:00",items={{id=777001,n=1}}} end
  for i=1,6 do raw[#raw+1]={zone="Test Zone",sub="Cove",gt="12:00",items={{id=6291,n=1}}} end
  local tm, learned = fns.FishTime(777001)
  assert(tm=="night" and learned, "learned night fish: "..tostring(tm))
  GetGameTime=function() return 12,30 end
  assert(fns.FishTimeTip(777001):find("come back after 18:00"), fns.FishTimeTip(777001))
  for i=#raw,keep+1,-1 do raw[i]=nil end
  -- the windows draw with it all
  run("FAFISH","")
  for _,f in ipairs(frames) do if (f._text=="Progress" or f._text=="Catch log" or f._text=="Fishing") and f.scripts.OnClick then local ok,err=pcall(f.scripts.OnClick,f) assert(ok,"fishing tab: "..tostring(err)) end end
  local hud=_G.ForeverArtisanFishingHUD if hud and hud.scripts.OnEnter then local ok,err=pcall(hud.scripts.OnEnter,hud) assert(ok,"hud tip: "..tostring(err)) end
  fns.OnChange()
  local ff=_G.ForeverArtisanFishingFrame ff:Show()
  for _,f in ipairs(frames) do if f._text=="Progress" and f.scripts.OnClick and rawget(f,"_parent")==ff then f.scripts.OnClick(f) end end
  fns.OnChange()
  local sesShown, perHour for _,x in ipairs(fonts) do local s=rawget(x,"_text")
    if type(s)=="string" and s:find("This session:") and s:find("worth ~") then sesShown=true end
    if type(s)=="string" and s:find("per hour: %d+ catches") then perHour=true end end
  assert(sesShown and perHour, "Progress tab: worth on the session line, per hour on the pace line")
  GetTime, FA.AHPrice, GetItemInfo, C_Item, PlaySound, GetGameTime = oT, oAH, oGI, oCI, oPS, oGGT
  print("0.9.35 fishing extras ok")
end
-- 0.9.35: update reminder once the version is more than 7 days old (release.py stamps the date)
do
  local FA=ForeverArtisan
  local oMeta, oT = C_AddOns.GetAddOnMetadata, time
  local relDate
  C_AddOns.GetAddOnMetadata=function(n,f) if n=="ForeverArtisan_Core" and f=="X-Release-Date" then return relDate end return oMeta(n,f) end
  local rel=oT({year=2026,month=11,day=7,hour=12})
  local now=rel
  time=function(t) if t then return oT(t) end return now end
  ForeverArtisanSettings.updateNagAt=nil
  relDate=nil
  assert(FA.VersionAgeDays()==nil and FA.UpdateReminder()==nil, "no release date (test build): quiet")
  relDate="2026-11-07"
  now=rel+3*86400
  assert(FA.VersionAgeDays()==3 and FA.UpdateReminder()==nil, "3 days: quiet")
  now=rel+9*86400
  local line=FA.UpdateReminder()
  assert(line and line:find("9 days old") and line:find("CurseForge") and not line:find("!"), "9 days: "..tostring(line))
  assert(FA.UpdateReminder()==nil, "once a week")
  now=now+8*86400
  assert(FA.UpdateReminder(), "a week later: again")
  run("FOREVERARTISAN","updates off")
  now=now+8*86400
  assert(not FA.UpdateCheckOn() and FA.UpdateReminder()==nil, "off: quiet")
  run("FOREVERARTISAN","updates on") assert(FA.UpdateCheckOn(), "back on")
  run("FOREVERARTISAN","version")
  C_AddOns.GetAddOnMetadata, time = oMeta, oT
  ForeverArtisanSettings.updateNagAt=nil
  print("0.9.35 update reminder ok")
end
print("CRAFTS OK")
-- 0.9.23: auto loot opens an empty loot window, then the chat line is the only record of a recipe
-- drop (it used to be skipped for 3 seconds after any loot window). New |cn link colors too.
do
  local sv={GetTime,GetNumLootItems,UnitGUID,UnitExists,UnitIsDead,UnitName,UnitIsPlayer}
  local clock=99999
  GetTime=function() return clock end
  UnitGUID=function(u) if u=="player" then return "Player-1-ME" end end
  UnitExists=function(u) return u=="target" end
  UnitIsDead=function(u) return u=="target" end
  UnitIsPlayer=function() return false end
  UnitName=function(u) if u=="target" then return "Savannah Raptor" end return "Me" end
  GetNumLootItems=function() return 0 end
  fire("LOOT_OPENED")
  fire("CHAT_MSG_LOOT","You receive loot: |cnIQ1:|Hitem:250187::::::::13:1482:::::::::|h[Recipe: Tasty Raptor Bites]|h|r.","Me","","","Me","",0,0,"",0,201,"Player-1-ME")
  local f=ForeverArtisanSettings.recipeFinds["Recipe: Tasty Raptor Bites"]
  local hit
  for k,e in pairs(f and f.drops or {}) do if e.from=="Savannah Raptor" then hit=e end end
  assert(hit and hit.n==1, "auto-looted recipe drop is logged after an empty loot window")
  -- looted with no target: still kept, as "a mob"
  UnitExists=function() return false end
  clock=clock+10
  fire("CHAT_MSG_LOOT","You receive loot: |cnIQ1:|Hitem:250187::::::::13:1482:::::::::|h[Recipe: Tasty Raptor Bites]|h|r.","Me","","","Me","",0,0,"",0,201,"Player-1-ME")
  local anon
  for k,e in pairs(f.drops) do if e.from=="a mob" then anon=e end end
  assert(anon, "a recipe looted without a target is still logged")
  GetTime,GetNumLootItems,UnitGUID,UnitExists,UnitIsDead,UnitName,UnitIsPlayer=sv[1],sv[2],sv[3],sv[4],sv[5],sv[6],sv[7]
  print("0.9.23 auto-loot recipe drops ok")
end
-- 0.9.25: skill-ups per hour after 5 minutes, instead of crafts per hour after 1
do
  local fa=loadedFrames["ForeverArtisan_FirstAid"].ns
  local oldT, sess = GetTime, fa.session
  local saved = { sess.crafts, sess.ups, sess.start }
  GetTime=function() return 1000 end
  sess.crafts, sess.ups, sess.start = 24, 16, 1000 - 76
  local i = fa.SessionInfo()
  assert(i.upsPerHour == nil and i.perHour == nil, "a quick batch shows no rate")
  sess.start = 1000 - 600
  i = fa.SessionInfo()
  assert(i.upsPerHour == 96, "16 skill-ups in 10 minutes = 96/hour, got "..tostring(i.upsPerHour))
  sess.crafts, sess.ups, sess.start = saved[1], saved[2], saved[3]; GetTime=oldT
  print("0.9.25 skill-ups per hour ok")
end
-- 0.9.25: legacy points (estimate), crafting cooldowns, recipe watch
do
  local FA=ForeverArtisan
  local oldLT, oldAcct = FA.LearnedTrades, ForeverArtisanSettings.account
  FA.LearnedTrades=function() return { tailoring={rank=74}, cooking={rank=50} } end
  ForeverArtisanSettings.account={ chars={
    a={ name="Boomz", class="MAGE", className="Mage", level=26, profs={ Tailoring=160 }, cds={} },
    b={ name="Alt", class="MAGE", className="Mage", level=10, profs={ Tailoring=230, Alchemy=50 }, cds={} } } }
  FA.NoteCharacter() -- this character: Druid 20, Tailoring 74 (Cooking doesn't count)
  local total, rows = FA.LegacyPoints()
  local by={} for _, r in ipairs(rows) do by[r.name]=r end
  assert(by.Mage.earned==1 and by.Mage.best==26 and by.Mage.who=="Boomz", "class points from the best character of that class")
  assert(by.Tailoring.earned==2 and by.Tailoring.next==300 and by.Alchemy.earned==0 and not by.Cooking, "profession points, crafting only")
  assert(total==3, "total "..total)
  local line, tip = FA.LegacyLines()
  assert(line:find("3") and line:find("level 25 Druid %(best 20%)") and line:find("Tailoring 300 %(best 230%)"), "next milestones for this character: "..line)
  assert(#tip > 4, "tooltip lists each class and profession")
  -- cooldowns from the profession window
  local o1,o2,o3 = GetNumTradeSkills, GetTradeSkillInfo, GetTradeSkillCooldown
  GetNumTradeSkills=function() return 2 end
  GetTradeSkillInfo=function(i) if i==1 then return "Transmute: Arcanite","optimal" end return "Elixir of Minor Fortitude","easy" end
  GetTradeSkillCooldown=function(i) if i==1 then return 7200 end end
  FA._AccountReadTradeSkill()
  local cds = FA.CooldownList()
  assert(#cds==1 and cds[1].name=="Transmute: Arcanite" and cds[1].mine and not cds[1].ready, "cooldown saved")
  local cl = FA.CooldownLines()
  assert(cl:find("Transmute: Arcanite 2h") or cl:find("Transmute: Arcanite 1h 59m"), "cooldown line: "..cl)
  for _, c in pairs(ForeverArtisanSettings.account.chars) do if c.cds["Transmute: Arcanite"] then c.cds["Transmute: Arcanite"].readyAt = time() - 5 end end
  FA._AccountTellReady()
  assert(FA.CooldownLines():find("ready"), "ready shows")
  local told=false
  for _, c in pairs(ForeverArtisanSettings.account.chars) do local cd=c.cds["Transmute: Arcanite"]; if cd and cd.told then told=true end end
  assert(told, "said once after login")
  GetNumTradeSkills, GetTradeSkillInfo, GetTradeSkillCooldown = o1,o2,o3
  print("0.9.25 legacy and cooldowns ok")
  -- recipe watch
  local oldC, oldI, oldKnows = C_Item, GetItemInfoInstant, FA.MarketKnows
  local inst=function(id)
    if id==9999 then return id,"Recipe","Cooking","",1,9,5 end
    if id==9998 then return id,"Recipe","Leatherworking","",1,9,1 end
    if id==9997 then return id,"Trade Goods","x","",1,7,0 end
    return oldC.GetItemInfoInstant(id)
  end
  C_Item=setmetatable({GetItemInfoInstant=inst}, {__index=oldC}); GetItemInfoInstant=inst
  FA.MarketKnows=function(prof, name) return name=="Known Stew" end
  assert(FA.RECIPE_WATCH_READY==true, "on since 0.9.27")
  ForeverArtisanSettings.recipeWatch=nil; FA._RecipeWatchReset()
  local oldTimer=C_Timer; C_Timer={After=function() end, NewTicker=function() return {Cancel=function() end} end}
  FA.NoteRecipeListing(9999, "Recipe: Beer Basted Boar Ribs", 6000)
  FA.NoteRecipeListing(9998, "Pattern: Thick Armor Kit", 500)      -- no Leatherworking here
  FA.NoteRecipeListing(9997, "Recipe: Not Really", 100)             -- not a recipe item
  local said={}
  local oldPrint, oldReq = print, FA.RecipeWatchReq
  print=function(...) said[#said+1]=table.concat({tostringall and tostringall(...) or tostring((...))}," ") end
  FA.RecipeWatchReq=function(e) return e.id==9999 and 300 or nil end
  FA._RecipeWatchFlush()
  print=oldPrint
  assert(#said==0, "chat stays quiet when you can't learn any of them yet")
  FA.RecipeWatchReq=oldReq
  FA._RecipeWatchReset()
  FA.NoteRecipeListing(9999, "Recipe: Beer Basted Boar Ribs", 6000)
  said={} print=function(...) said[#said+1]=tostring((...)) end
  FA._RecipeWatchFlush()
  print=oldPrint
  assert(#said==1 and said[1]:find("Beer Basted"), "a recipe you can learn gets a line")
  C_Timer=oldTimer
  local wl = FA.RecipeWatchList()
  assert(#wl==1 and wl[1].name=="Recipe: Beer Basted Boar Ribs" and wl[1].prof=="Cooking" and wl[1].price==6000, "only recipes for your professions")
  local wline = FA.RecipeWatchLines()
  local wline, wtip = FA.RecipeWatchLines()
  assert(wline and wline:find("1 recipe for you on the AH") and wtip[2]:find("1 you can learn now"), "Market tab line and short hover")
  FA.NoteRecipeListing(9999, "Recipe: Beer Basted Boar Ribs", 4000)
  assert(FA.RecipeWatchList()[1].price==4000, "cheaper price wins")
  -- a vendor you've met sells it for less: both prices, the cheaper one in green
  local cdb=ForeverArtisanContactsDB
  cdb.entries["vendor:7777"]={kind="vendor",npcId=7777,name="Cookie",title="Cooking Supplies",zone="Orgrimmar",mapID=1454,x=50,y=50,
    items={{name="Recipe: Beer Basted Boar Ribs",itemId=9999,priceCopper=300}}}
  loadedFrames["ForeverArtisan_Contacts"].ns.OnContactsChanged()
  local ntext, cheaper, src = FA.RecipeNpcText(FA.RecipeWatchList()[1])
  assert(ntext and ntext:find("^vendor") and cheaper and src.npc.n=="Cookie" and src.price==300, "vendor price to compare: "..tostring(ntext))
  -- the Market tab's gold line opens the list
  SlashCmdList.FOREVERARTISAN("market")
  local pm=_G.ForeverArtisanPanel.pages.market
  assert(pm.watch:IsShown(), "gold line shows")
  pm.watch:GetScript("OnMouseUp")(pm.watch)
  assert(pm.wview:IsShown() and pm.wview.rows[1].e and pm.wview.rows[1].e.id==9999, "click: the list")
  assert(pm.wview.rows[1].right._text:find("AH") and pm.wview.rows[1].right._text:find("vendor"), "row shows both prices")
  pm.wview.rows[1]:GetScript("OnClick")(pm.wview.rows[1])
  pm.wview.rows[1]:GetScript("OnClick")(pm.wview.rows[1], "RightButton")
  pm.wview.rows[1]:GetScript("OnEnter")(pm.wview.rows[1])
  cdb.entries["vendor:7777"]=nil; loadedFrames["ForeverArtisan_Contacts"].ns.OnContactsChanged()
  pm.wview.back:GetScript("OnClick")(pm.wview.back)
  assert(not pm.wview:IsShown() and not pm.watching, "back to the crafts")
  FA.MarketKnows=function() return true end
  assert(#FA.RecipeWatchList()==0, "once you learn it, it drops off")
  FA.MarketKnows=function() return false end
  ForeverArtisanSettings.recipeWatch=nil
  SlashCmdList.FOREVERARTISAN("recipewatch off")
  FA.NoteRecipeListing(9999, "Recipe: Beer Basted Boar Ribs", 4000)
  assert(#FA.RecipeWatchList()==0, "off: nothing noted")
  SlashCmdList.FOREVERARTISAN("recipewatch on")
  SlashCmdList.FOREVERARTISAN("") -- the panel draws the new lines without errors
  -- 0.9.27: your alts (same realm and faction, recipes read) count too
  ForeverArtisanSettings.recipeWatch=nil; FA._RecipeWatchReset()
  FA.NoteCharacter()
  local myKey=FA.MyCharKey()
  Syndicator={API={GetCurrentCharacter=function() return "Tester Smith-Beta" end, GetInventoryInfoByItemID=function() return {characters={}} end}}
  FA.NoteCharacter()
  assert(ForeverArtisanSettings.account.chars[myKey].fullName=="Tester Smith", "full name from Syndicator")
  Syndicator=nil
  local me=ForeverArtisanSettings.account.chars[myKey]
  assert(me.realm=="Beta" and me.faction=="Horde" and me.trades.tailoring==74 and me.trades.cooking==50, "this character's realm, faction and trades saved")
  ForeverArtisanSettings.account.chars.lw={name="Hide",fullName="Hide Tanner",realm="Beta",faction="Horde",trades={leatherworking=120}}
  ForeverArtisanSettings.account.chars.lw2={name="Lowbie",realm="Beta",faction="Horde",trades={leatherworking=20}}
  ForeverArtisanSettings.account.chars.ally={name="Other",realm="Beta",faction="Alliance",trades={leatherworking=200}}
  ForeverArtisanSettings.account.chars.unread={name="Unread",realm="Beta",faction="Horde",trades={leatherworking=250}}
  local oldKC=FA.MarketKnowsChar
  FA.MarketKnowsChar=function(prof,key,name)
    if key=="lw" or key=="lw2" or key=="ally" then return name=="Known Kit" end
    return nil -- not read on that character
  end
  FA.RecipeWatchReq=function(e) return e.id==9998 and 100 or nil end
  C_Timer={After=function() end, NewTicker=function() return {Cancel=function() end} end}
  FA.NoteRecipeListing(9998, "Pattern: Thick Armor Kit", 500)
  local who=FA.RecipeWatchWho("Leatherworking","Thick Armor Kit")
  local names={} for _,c in ipairs(who) do names[#names+1]=c.name end
  assert(#who==2 and not table.concat(names,","):find("Other") and not table.concat(names,","):find("Unread"), "alts on this realm and faction, recipes read: "..table.concat(names,","))
  wl=FA.RecipeWatchList()
  local kit for _,e in ipairs(wl) do if e.id==9998 then kit=e end end
  assert(kit and kit.who=="Hide Tanner" and kit.ready and kit.whoRank==120 and kit.others==1, "for the alt who can learn it now (full name)")
  said={} print=function(...) said[#said+1]=tostring((...)) end
  FA._RecipeWatchFlush()
  print=oldPrint
  assert(#said==1 and said[1]:find("Thick Armor Kit for Hide Tanner"), "chat says who it's for: "..tostring(said[1]))
  -- the list row says who it's for (and one of yours, so the filter has two characters)
  FA.NoteRecipeListing(9999, "Recipe: Beer Basted Boar Ribs", 6000)
  SlashCmdList.FOREVERARTISAN("market")
  pm.watch:GetScript("OnMouseUp")(pm.watch)
  local rowKit for _,r in ipairs(pm.wview.rows) do if r.e and r.e.id==9998 then rowKit=r end end
  assert(rowKit and rowKit.left._text:find("for Hide Tanner"), "row: for Hide: "..tostring(rowKit and rowKit.left._text))
  rowKit:GetScript("OnEnter")(rowKit)
  -- filter by character: All, then each one on the list
  local fb=pm.wview.filterBtn
  assert(fb:IsShown() and fb._text:find("All characters"), "filter: all: "..tostring(fb._text))
  fb:GetScript("OnClick")(fb, "LeftButton")
  assert(pm.wview.filter and fb._text:find(pm.wview.filter == "you" and "You" or pm.wview.filter, 1, true), "filter: one character: "..tostring(fb._text))
  for _,r in ipairs(pm.wview.rows) do if r.e then assert((r.e.who or "you")==pm.wview.filter and not r.left._text:find(" for "), "only that character's rows, no 'for'") end end
  fb:GetScript("OnClick")(fb, "RightButton")
  assert(pm.wview.filter==nil, "right-click: back to all")
  pm.wview.back:GetScript("OnClick")(pm.wview.back)
  -- an old "Name-Realm" record of this same character isn't an alt
  ForeverArtisanSettings.account.chars["Tester-Beta"]={name="Tester",realm="Beta",faction="Horde",trades={leatherworking=300}}
  local oldKC2=FA.MarketKnowsChar
  FA.MarketKnowsChar=function(prof,key,name) if key=="Tester-Beta" then return false end return oldKC2(prof,key,name) end
  for _,c in ipairs(FA.RecipeWatchWho("Leatherworking","Thick Armor Kit")) do assert(c.key~="Tester-Beta", "your old record isn't an alt") end
  FA.MarketKnowsChar=oldKC2; ForeverArtisanSettings.account.chars["Tester-Beta"]=nil
  -- only the lowbie could use it: listed, but not ready (red), and no chat line
  ForeverArtisanSettings.account.chars.lw.trades.leatherworking=nil
  wl=FA.RecipeWatchList() kit=nil for _,e in ipairs(wl) do if e.id==9998 then kit=e end end
  assert(kit and kit.who=="Lowbie" and not kit.ready, "the lowbie: needs 100")
  -- learned on the alt: hidden
  FA.MarketKnowsChar=function() return true end
  wl=FA.RecipeWatchList() kit=nil for _,e in ipairs(wl) do if e.id==9998 then kit=e end end
  assert(not kit, "learned: hidden")
  -- chat once per recipe, across sessions: a new login doesn't repeat it
  FA.MarketKnowsChar=oldKC; FA.RecipeWatchReq=function() return nil end
  ForeverArtisanSettings.recipeWatch=nil; FA._RecipeWatchReset()
  local function scan(price)
    said={} print=function(...) said[#said+1]=tostring((...)) end
    FA.NoteRecipeListing(9999, "Recipe: Beer Basted Boar Ribs", price)
    FA._RecipeWatchFlush()
    print=oldPrint
    return said[1]
  end
  assert(scan(6000), "new: a line")
  FA._RecipeWatchReset() -- a new session
  assert(not scan(6000), "same recipe next login: quiet")
  assert(not scan(5000), "a bit cheaper: quiet")
  FA._RecipeWatchReset()
  local l = scan(4000)
  assert(l and l:find("was"), "a quarter cheaper: a line with the old price: "..tostring(l))
  FA._RecipeWatchReset()
  -- someone's skill reaches it: a line then
  ForeverArtisanSettings.recipeWatch=nil
  FA.RecipeWatchReq=function() return 999 end
  assert(not scan(6000), "nobody can learn it yet: quiet")
  FA.RecipeWatchReq=function() return nil end
  FA._RecipeWatchReset()
  l = scan(6000)
  assert(l and l:find("can learn it now"), "skill reached it: "..tostring(l))
  -- quiet: the list, no chat
  ForeverArtisanSettings.recipeWatch=nil; FA._RecipeWatchReset()
  SlashCmdList.FOREVERARTISAN("recipewatch quiet")
  assert(not scan(6000) and #FA.RecipeWatchList()>0, "quiet: listed, no chat")
  SlashCmdList.FOREVERARTISAN("recipewatch on")
  assert(not ForeverArtisanSettings.recipeWatchQuiet, "on: chat back")
  FA.MarketKnowsChar=oldKC; FA.RecipeWatchReq=oldReq; C_Timer=oldTimer
  for _,k in ipairs({"lw","lw2","ally","unread"}) do ForeverArtisanSettings.account.chars[k]=nil end
  print("0.9.27 recipe watch for alts ok")
  -- cloth is never a skin: not from the Skinning log in shopping lists
  NAMES[2589]="Linen Cloth"
  assert(FA.IsCloth(nil,"Linen Cloth") and not FA.IsCloth(nil,"Bolt of Linen Cloth") and not FA.IsCloth(nil,"Light Leather"), "cloth by name")
  local oldSk=ForeverArtisanSkinningDB
  ForeverArtisanSkinningDB={zones={["Durotar"]={zone="Durotar",items={[2589]={n=15,hauls=5}}}}}
  local src=loadedFrames["ForeverArtisan_Tailoring"].ns.SourceFor(2589,"Linen Cloth")
  assert(not src:find("^Skin"), "cloth: not 'Skin:': "..src)
  ForeverArtisanSkinningDB=oldSk

  -- Questie loaded, its database not ready yet: "loading", not "not installed"
  local oldQ, oldIAL = rawget(_G,"Questie"), IsAddOnLoaded
  local cns=loadedFrames["ForeverArtisan_Contacts"].ns
  local oldQDB, oldLQ = FA.QDB, rawget(_G,"LibQuestieDB")
  cns.QuestieReset(); FA.QDB=nil; LibQuestieDB=nil
  Questie=nil
  local oldIAL2=C_AddOns.IsAddOnLoaded; C_AddOns.IsAddOnLoaded=function(n) return n~="Questie" end
  assert(FA.QuestieStatus()=="missing", "no Questie: missing, got "..tostring(FA.QuestieStatus()))
  Questie={}
  assert(FA.QuestieStatus()=="loading", "Questie loaded, data not ready: loading, got "..tostring(FA.QuestieStatus()))
  SlashCmdList.FOREVERARTISAN("modules")
  local wt=FA._WorksText and FA._WorksText() or (_G.ForeverArtisanPanel and _G.ForeverArtisanPanel.works and _G.ForeverArtisanPanel.works.text._text) or ""
  Questie=oldQ; FA.QDB=oldQDB; LibQuestieDB=oldLQ; C_AddOns.IsAddOnLoaded=oldIAL2
  print("0.9.27 Questie loading ok", (tostring(wt):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")))
  C_Item, GetItemInfoInstant, FA.MarketKnows = oldC, oldI, oldKnows
  FA.LearnedTrades, ForeverArtisanSettings.account, ForeverArtisanSettings.recipeWatch = oldLT, oldAcct, nil
  print("0.9.25 recipe watch ok")
end
-- 0.9.27: bank mats and vendor mats in "Make now"
do
  local FA=ForeverArtisan
  local oldV=FA.Vendors
  FA.Vendors={hitsForLink=function(_,name)
    if name=="Coarse Thread" then return {{npc={n="Tamar"},item={id=2320,p=10,stack=1}}} end
    if name=="Rare Spice" then return {{npc={n="Tamar"},item={id=7777,p=50,stack=1,limited=2}}} end
    return {} end}
  FA._StockReset()
  ForeverArtisanSettings.bank=nil
  local r={name="Linen Bag",reagents={{id=2996,name="Bolt of Linen Cloth",n=3},{id=2320,name="Coarse Thread",n=3}}}
  local C=function(id) return COUNTS[id] or 0 end
  COUNTS[2996]=30; COUNTS[2320]=0
  local m=FA.MakeCounts(r,C)
  assert(m.bags==0 and m.bank==0 and m.buy==10 and #m.buyList==1 and m.buyList[1].n==30 and m.buyCost==300, "buy thread: make 10 "..tostring(m.buy))
  local t=FA.MakeText(m); print("MAKE TEXT", t)
  assert(t:find("buy Coarse Thread: make 10"), "row text")
  local tip=table.concat(FA.MakeTipLines(r,m),"\n")
  assert(tip:find("30 Coarse Thread") and tip:find("Open your bank once"), "tip: what to buy, bank hint")
  -- limited stock isn't a vendor mat (it can sell out)
  local isV=FA._VendorBuy(7777,"Rare Spice"); assert(not isV, "limited stock doesn't count")
  -- the bank: read while it's open
  TEST_BAGS={[-1]={2320,2320,2996},[5]={2996}}
  local oldInfo=GetContainerItemInfo
  GetContainerItemInfo=function(b,sl) return 1, 3 end
  FA._SetBankOpen(true); FA.ReadBank(); FA._SetBankOpen(false)
  GetContainerItemInfo=oldInfo; TEST_BAGS=nil
  assert(FA.BankCount(2320)==6 and FA.BankCount(2996)==6 and FA.BankSeenAt(), "bank read: "..tostring(FA.BankCount(2320)))
  -- 0.9.38: bank tabs (Forever): read the tabs, not your reagent bag (slot 5)
  do
    local oE=Enum
    Enum=setmetatable({BagIndex={CharacterBankTab_1=6,CharacterBankTab_2=7,ReagentBag=5}},{__index=oE})
    local bb=FA._BankBags()
    assert(#bb==2 and bb[1]==6 and bb[2]==7, "bank tabs only")
    local function copy(t) if type(t)~="table" then return t end local o={} for k,v in pairs(t) do o[k]=copy(v) end return o end
    local saved=copy(ForeverArtisanSettings.bank)
    TEST_BAGS={[5]={2450,2450},[6]={2450}}
    local oI=GetContainerItemInfo; GetContainerItemInfo=function() return 1, 1 end
    FA._SetBankOpen(true); FA.ReadBank(); FA._SetBankOpen(false)
    GetContainerItemInfo=oI; TEST_BAGS=nil
    assert(FA.BankCount(2450)==1, "reagent bag isn't bank: "..tostring(FA.BankCount(2450)))
    Enum=oE
    -- an old snapshot (before 0.9.38) is set aside until the next bank visit
    local key; for k in pairs(ForeverArtisanSettings.bank) do key=k end
    ForeverArtisanSettings.bank[key].v=nil
    local n, seen = FA.BankCount(2450)
    assert(n==0 and not seen and not FA.BankSeenAt(), "old snapshot ignored")
    ForeverArtisanSettings.bank=saved
  end
  COUNTS[2996]=0
  m=FA.MakeCounts(r,C)
  assert(m.bags==0 and m.bank==2 and not m.buy, "bank: make 2, buying adds nothing")
  assert(FA.MakeText(m):find("2 with bank mats"), "bank row text")
  COUNTS[2996]=30
  m=FA.MakeCounts(r,C)
  assert(m.bank==2 and m.buy==12 and m.buyList[1].n==30, "bank thread used first, then buy the rest")
  assert(#m.fetch==2 and m.fetch[1].n==6 and m.fetch[2].n==6, "take the bank bolts and thread first")
  assert(FA.MakeText(m):find("2 with bank mats"), "bank first on the row, buying in the hover")
  assert(table.concat(FA.MakeTipLines(r,m),"\n"):find("take from your bank"), "tip says what to take from the bank")
  -- bank Briarthorn plus bought vials and spices (the potion case)
  COUNTS[2450]=0
  ForeverArtisanSettings.bank[next(ForeverArtisanSettings.bank)].items[2450]=8
  local pot={reagents={{id=2450,name="Briarthorn",n=1},{id=3371,name="Empty Vial",n=1},{id=2678,name="Mild Spices",n=2}}}
  m=FA.MakeCounts(pot,C)
  assert(m.buy==8 and #m.buyList==2 and #m.fetch==1 and m.fetch[1].n==8, "potion: bank herb, buy the rest")
  assert(FA.MakeText(m):find("bank %+ vendor mats: make 8"), "potion row: "..FA.MakeText(m))
  assert(#m.limits==1 and m.limits[1].id==2450, "Briarthorn caps it")
  local oldAlt=FA.AltStock
  FA.AltStock=function(id) if id==2450 then return 12, {{name="Boomz Dynamitez-PvE",n=5},{name="Kaz Stone-PvE",n=3},{name="Mo Bell",n=2},{name="Boomz Dynamite-PvE",n=1},{name="Pip",n=1}} end end
  local ptip=table.concat(FA.MakeTipLines(pot,m),"\n")
  assert(ptip:find("%(12 more crafts, mail them over%)"), "alts in crafts: 8 here + 12 on alts, 1 each: 12 more: "..ptip)
  assert(ptip:find("12 more Briarthorn on your alts") and ptip:find("Boomz Dynamitez: 5") and ptip:find("  Kaz Stone: 3") and ptip:find("  Mo Bell: 2") and not ptip:find("PvE") and not ptip:find("Pip") and ptip:find("and 2 more"), "alts by name, top 3: "..ptip)
  assert(m.buy==8, "alts don't change the count")
  -- nothing on this character, but alts have it: the row says so, the count stays 0
  ForeverArtisanSettings.bank[next(ForeverArtisanSettings.bank)].items[2450]=nil
  m=FA.MakeCounts(pot,C)
  assert(m.bags==0 and m.bank==0 and not m.buy, "nothing here")
  assert(FA.MakeText(m) and FA.MakeText(m):find("Briarthorn on alts"), "row: on alts: "..tostring(FA.MakeText(m)))
  -- alts with too few for one craft: no "on alts" on the row, and the hover says so
  local sash={reagents={{id=2996,name="Bolt of Linen Cloth",n=12},{id=2321,name="Fine Thread",n=2}}}
  COUNTS[2996]=0; ForeverArtisanSettings.bank[next(ForeverArtisanSettings.bank)].items[2996]=nil
  FA.AltStock=function(id) if id==2996 then return 11, {{name="Chama",n=4},{name="Styzza",n=4},{name="Boomz",n=3}} end end
  local ms=FA.MakeCounts(sash,C)
  assert(FA.MakeText(ms)==nil, "11 of 12 on alts: plain missing materials")
  local stip=table.concat(FA.MakeTipLines(sash,ms),"\n")
  assert(stip:find("not enough for one %(needs 12%)") and stip:find("Chama: 4"), "hover: not enough: "..stip)
  FA.AltStock=function(id) if id==2996 then return 12, {{name="Chama",n=12}} end end
  assert(FA.MakeText(ms):find("Bolt of Linen Cloth on alts"), "12 on alts: enough for one")
  COUNTS[2996]=nil
  FA.AltStock=function() return nil end
  assert(FA.MakeText(m)==nil, "no alts: plain missing materials")
  FA.AltStock=oldAlt
  -- every mat from a vendor: no count (it would be unlimited)
  m=FA.MakeCounts({reagents={{id=2320,name="Coarse Thread",n=1}}},C)
  assert(not m.buy, "all vendor: no buy count")
  -- the Tailoring page draws it (rows and tips)
  local tl=loadedFrames["ForeverArtisan_Tailoring"].ns
  COUNTS[2320]=0
  for _,e in ipairs(tl.MakeNow()) do assert(e.m and e.tier, "MakeNow has counts") end
  SlashCmdList.FOREVERARTISAN("")
  COUNTS[2996]=nil; COUNTS[2320]=nil; ForeverArtisanSettings.bank=nil
  FA.Vendors=oldV; FA._StockReset()
  print("0.9.27 bank and vendor mats ok")
end
-- vendor-only mats before you've met a vendor: the usual price (4x what a vendor pays)
do
  local FA=ForeverArtisan
  local oldGI, oldCI, oldV = GetItemInfo, C_Item, FA.Vendors
  local info={[2320]={"Coarse Thread",2},[2321]={"Fine Thread",25},[2589]={"Linen Cloth",13}}
  local GI=function(id) local e=info[id]; if not e then return oldGI(id) end
    return e[1],nil,1,1,1,"Trade Goods","Cloth",20,"",134400,e[2] end
  GetItemInfo=GI; C_Item=setmetatable({GetItemInfo=GI}, {__index=oldC or oldCI})
  FA.Vendors={hitsForLink=function() return {} end}
  assert(FA.VendorEstimate(2320,"Coarse Thread")==8 and FA.VendorEstimate(2321,"Fine Thread")==100, "usual price: 4x the sell price")
  assert(FA.VendorEstimate(2589,"Linen Cloth")==nil, "not a vendor item: no estimate")
  local p, src, _, _, usual = FA.ItemPrice(2321, "Fine Thread")
  assert(p==100 and src=="vendor" and usual, "ItemPrice falls back to the usual price")
  assert(FA.PriceLine(2321, "Fine Thread"):find("about") , "tooltip says it's the usual price")
  FA._StockReset()
  local ok2, price, u2 = FA.VendorBuy(2320, "Coarse Thread")
  assert(ok2 and price==8 and u2, "Make now's vendor mats get the usual price too")
  -- a met vendor's own price wins
  FA.Vendors={hitsForLink=function(_, name) if name=="Fine Thread" then return {{npc={n="Tamar"},item={id=2321,p=90,stack=1}}} end return {} end}
  FA._StockReset()
  p, src, _, _, usual = FA.ItemPrice(2321, "Fine Thread")
  assert(p==90 and not usual, "met vendor's price wins")
  GetItemInfo, C_Item, FA.Vendors = oldGI, oldCI, oldV; FA._StockReset()
  print("usual vendor prices ok")
end
-- disenchant log: auto loot emptied the loot window, so the chat loot lines are what's saved
do
  local FA=ForeverArtisan
  local T=FA._DisenchantTest
  assert(T, "disenchant test hooks")
  ForeverArtisanSettings.deLog=nil
  local oldT=C_Timer; C_Timer={After=function(_, f) f() end, NewTicker=function() return {Cancel=function() end} end}
  T.setPending({ link="|cff1eff00|Hitem:2077::::::::|h[Magician Staff]|h|r", at=GetTime() })
  T.chat("You receive loot: |cffffffff|Hitem:10940::::::::|h[Strange Dust]|h|rx2.", nil)
  T.chat("You receive loot: |cffffffff|Hitem:2589::::::::|h[Linen Cloth]|h|r.", nil) -- not from the disenchant
  local L=ForeverArtisanSettings.deLog
  assert(L and #L.list==1 and L.list[1].out[10940]==2 and not L.list[1].out[2589], "logged from chat: "..tostring(L and #L.list))
  -- no cast: chat lines are ignored
  T.setPending(nil)
  T.chat("You receive loot: |cffffffff|Hitem:10940::::::::|h[Strange Dust]|h|r.", nil)
  assert(#ForeverArtisanSettings.deLog.list==1, "no cast, nothing logged")
  FA.DisenchantCommand("debug"); assert(ForeverArtisanSettings.deDebug, "debug on")
  FA.DisenchantCommand("debug"); assert(not ForeverArtisanSettings.deDebug, "debug off")
  FA.DisenchantLogSummary()
  -- the Enchanting Craft log tab lists them, with totals
  local vrows, vtot, vn, vok = FA.DisenchantLogView()
  assert(vn==1 and #vrows==1 and vrows[1].outText:find("2 ") and #vtot==1 and vtot[1].n==2, "log view: one row, totals")
  local ens=loadedFrames["ForeverArtisan_Enchanting"].ns
  run("FAENCH",""); ens.ShowTab("log")
  C_Timer=oldT; ForeverArtisanSettings.deLog=nil
  print("disenchant chat loot ok")
end
-- 0.9.29: the disenchant tooltip always shows what the item sells for, and says "About even" when close
do
  local FA=ForeverArtisan
  local oldGI, oldAH = GetItemInfo, FA.AHPrice
  local PR={}
  GetItemInfo=function(item)
    local id=type(item)=="number" and item or tonumber(tostring(item):match("item:(%d+)") or item)
    if id==9001 then return "Test Vest",nil,2,20,15,"Armor","Cloth",1,"INVTYPE_CHEST",134400,40,4 end
    return oldGI(item)
  end
  FA.AHPrice=function(id) return PR[id] end
  local function tip()
    local lines={} local tt={AddLine=function(_,a) lines[#lines+1]=a end, AddDoubleLine=function(_,a,b) lines[#lines+1]=a.." = "..b end}
    FA.DisenchantTipLines(tt, 9001) return table.concat(lines,"\n") end
  PR[10940]=100 PR[10938]=300
  local value=FA.DisenchantValue(9001)
  assert(value and value>0, "test vest has a disenchant value")
  -- no AH price for the item: the vendor price, said so
  local t=tip()
  assert(t:find("Sold as it is") and t:find("vendor, no AH price yet"), "vendor only: "..t)
  -- AH price close to the disenchant value: about even, and the price after the cut is shown
  PR[9001]=math.floor(value/0.95+0.5)
  t=tip()
  assert(t:find("AH, after the 5%% cut") and t:find("About even"), "about even: "..t)
  local sale=FA.DisenchantSale(9001)
  assert(math.abs(sale-value)<=1, "sale is the AH price after the cut")
  PR[9001]=value*3
  assert(tip():find("Worth more sold as it is"), "selling wins")
  PR[9001]=math.floor(value/3)
  assert(tip():find("Worth more disenchanted"), "disenchanting wins")
  -- 0.9.55: soulbound can't go on the AH: the vendor price, not the AH one (Kerry, Nov 22: soulbound cuffs)
  PR[9001]=value*3
  _G.FATestTipTextLeft2={GetText=function() return "Soulbound" end}
  local function boundTip()
    local lines={} local tt={GetName=function() return "FATestTip" end, NumLines=function() return 3 end,
      AddLine=function(_,a) lines[#lines+1]=a end, AddDoubleLine=function(_,a,b) lines[#lines+1]=a.." = "..b end}
    FA.DisenchantTipLines(tt, 9001) return table.concat(lines,"\n") end
  t=boundTip()
  _G.FATestTipTextLeft2=nil
  assert(t:find("soulbound, no AH",1,true) and not t:find("AH, after",1,true), "soulbound: vendor only: "..t)
  assert(select(1,FA.DisenchantSale(9001,true))==40, "soulbound sale = vendor price")
  -- 0.9.55: the combine hint only when it's worth something, in plain words (Kerry, Nov 23: "+1c each")
  PR[9001]=nil
  -- this vest gives Greater Magic Essence: 3 Lesser sell for a hair more, not worth saying
  PR[10939]=900 PR[10938]=301
  t=tip()
  assert(not t:find("split",1,true), "3c more: no hint: "..t)
  PR[10938]=1500
  t=tip()
  assert(t:find("right-click to split into 3",1,true), "worth it: say how: "..t)
  PR[10938]=100 PR[10939]=nil
  GetItemInfo, FA.AHPrice = oldGI, oldAH
  print("disenchant sale line ok")
end
-- 0.9.29: planning ahead. Without Tailoring the Progress tab plans from skill 1 with the beta recipes;
-- the shopping list is the raw materials (bolts are crafted along the way)
do
  local FA=ForeverArtisan
  local tl=loadedFrames["ForeverArtisan_Tailoring"].ns
  local oldPL=FA.ProfessionListLoaded FA.ProfessionListLoaded=function() return true end
  assert(not tl.Skill(), "the tester has no Tailoring")
  local steps, shop, stuck, target, _, _, ahead = tl.Plan(75)
  assert(ahead and ahead.from=="beta", "plans ahead with the beta recipes")
  assert(#steps>0 and steps[1].from==1, "from skill 1: "..tostring(steps[1] and steps[1].from))
  local linen, bolt, trains, starterTrain
  for _,e in ipairs(shop) do
    if e.id==2589 then linen=e end
    if e.id==2996 then bolt=e end
    if e.train then trains=(trains or 0)+1 if e.train.at==1 and not e.price then starterTrain=e end end
  end
  assert(linen and linen.need>0, "Linen Cloth to save")
  assert(not bolt or bolt.craft, "bolts are crafted from the linen, not bought")
  assert(trains and trains>0, "trainer recipes on the way")
  for _,st in ipairs(steps) do
    if st.train then assert(st.train.who:find("built-in trainer list",1,true), "beta trainer named") end
  end
  print("AHEAD tailoring", #steps, "steps to", steps[#steps].to, "stuck", stuck)
  if os.getenv("AHEAD_DUMP") then
    for _,mod in ipairs({"Tailoring","Leatherworking","Blacksmithing","Alchemy","Enchanting","Engineering","Cooking","FirstAid"}) do
      local n=loadedFrames["ForeverArtisan_"..mod].ns
      if not n.Skill() then
        local st,sh,stk=n.Plan(tonumber(os.getenv("AHEAD_DUMP")))
        print("== "..mod.." stuck", stk)
        for _,x in ipairs(st) do print("  ", x.r.name, x.crafts, x.from, x.to, x.train and ("train "..x.train.at) or "") end
        for _,e in ipairs(sh) do if not e.train then print("    shop", e.name, e.need, e.craft and ("craft "..e.craft) or "") end end
      else print("== "..mod.." known by tester") end
    end
  end
  -- the Progress tab shows it
  if not (ForeverArtisanTailoringFrame and ForeverArtisanTailoringFrame._shown) then run("FATAILOR","") end
  for _,f in ipairs(frames) do if f._text=="Progress" and f.scripts.OnClick then f.scripts.OnClick(f) end end
  local said for _,f in ipairs(fonts) do local t=rawget(f,"_text") if type(t)=="string" and t:find("Planning ahead from skill 1") then said=t end end
  assert(said and said:find("built%-in recipe list"), "Progress tab says it's planning ahead")
  -- the first tab's Start planning button (shown without the profession) opens the Progress tab
  local btns=0
  for _,f in ipairs(frames) do if rawget(f,"_text")=="Start planning" and f.scripts.OnClick then
    local ok,err=pcall(f.scripts.OnClick,f) assert(ok,"start planning: "..tostring(err)) btns=btns+1 end end
  assert(btns==8, "Start planning in all 8 crafting windows: "..btns)
  -- an alt that read the window: its recipes are used instead
  local db=ForeverArtisanTailoringDB
  local alt={recipes={}}
  for name,r in pairs(tl.SeedRecipes()) do alt.recipes[name]={name=name,itemId=r.itemId,reagents=r.reagents,grayAt=r.grayAt,learned=true} end
  db.chars["Seamstress-Realm-0001"]=alt
  local _,_,_,_,_,_,a2 = tl.Plan(75)
  assert(a2.from=="alt" and a2.who=="Seamstress-Realm-0001", "alt's recipes")
  db.chars["Seamstress-Realm-0001"]=nil
  -- Engineering plans ahead from the beta capture; with no recipes on file at all, it says how to get them
  local en=loadedFrames["ForeverArtisan_Engineering"].ns
  local est,_,_,_,_,_,a4 = en.Plan(75)
  assert(a4 and a4.from=="beta" and #est>0, "Engineering plans ahead")
  local oldSeed=en.SeedRecipes en.SeedRecipes=function() return {} end
  local _,_,_,_,_,_,a3 = en.Plan(75)
  assert(a3 and a3.none, "no recipes on file: nothing to plan")
  en.SeedRecipes=oldSeed
  FA.ProfessionListLoaded=oldPL
  -- Season of Discovery recipes (listed by the window, don't exist on Forever): never planned, never kept
  do
    local sod=0 for _,r in pairs(tl.SeedRecipes()) do if FA.NotOnForever(r) then sod=sod+1 end end
    assert(sod==0, "the recipe builder leaves them out of the seeds now: "..sod)
    -- an alt saved by an older version still has some: planning ahead skips them
    local withSod=function() local s={} for n,r in pairs(tl.SeedRecipes()) do s[n]=r end
      s["Crimson Silk Shoulders"]={name="Crimson Silk Shoulders",group="SEASON OF DISCOVERY",reagents={{id=4305,n=5}}} return s end
    sod=1
    FA.ProfessionListLoaded=function() return true end
    local ahead=FA.AheadRecipes(ForeverArtisanTailoringDB.chars, withSod)
    assert(not ahead["Crimson Silk Shoulders"], "planning ahead skips Season of Discovery")
    for _,r in pairs(ahead) do assert(not FA.NotOnForever(r), "planning ahead skips "..r.name) end
    local rec={a={name="Old",group="SEASON OF DISCOVERY"},b={name="Linen",group="Cloth"}}
    assert(FA.DropNotOnForever(rec)==1 and rec.a==nil and rec.b, "saved ones dropped, the rest kept")
    assert(#FA.BestCrafts({x={name="Qiraji",learned=true,itemId=234009,group="Season of Discovery",reagents={}}}, nil, "profit")==0, "not in Best crafts")
    local list=FA.PlanRecipes("Tailoring",{x={name="Q",learned=true,group="SEASON OF DISCOVERY"},y={name="L",learned=true,group="Cloth"}})
    assert(#list==1 and list[1].name=="L", "not in plans")
    FA.ProfessionListLoaded=oldPL
    print("season of discovery filter ok", sod)
  end
  print("planning ahead ok")
end
-- 0.9.31: the on-screen goals list (Core Tracker.lua)
do
  local T=ForeverArtisan.Track
  assert(T, "tracker loaded")
  local tl=loadedFrames["ForeverArtisan_Tailoring"].ns
  local _,shopping=tl.Plan(75)
  local items={}
  for _,e in ipairs(shopping) do if type(e.id)=="number" and not e.train and e.need>0 then items[#items+1]=e end end
  assert(#items>=2, "Tailoring plan has items to track: "..#items)
  -- right-click one item: tracked, shown under "Tailoring shopping" with bags + bank counted
  local e=items[1]
  T.UntrackAll("Tailoring")
  assert(T.Toggle("Tailoring", e)==true and T.IsTracked("Tailoring", e.id), "toggle on")
  COUNTS[e.id]=1
  local found
  for _,g in ipairs(T.Lines()) do for _,l in ipairs(g.lines) do if l.id==e.id then found={g=g.title,l=l} end end end
  assert(found and found.g=="Tailoring shopping" and found.l.have==1 and found.l.want==e.need, "line shows: "..tostring(found and found.g))
  assert(ForeverArtisanGoalsFrame and ForeverArtisanGoalsFrame._shown, "goals frame shows")
  -- right-click again: off
  assert(T.Toggle("Tailoring", e)==false and not T.IsTracked("Tailoring", e.id), "toggle off")
  -- Track all, then the plan changes: amounts follow, dropped items go
  local n=T.TrackAll("Tailoring", shopping)
  assert(n>=2 and T.AllOn("Tailoring"), "track all: "..n)
  local fewer={} for i,x in ipairs(items) do if i>1 then fewer[#fewer+1]={id=x.id,name=x.name,need=x.need+5,have=0} end end
  T.Sync("Tailoring", fewer)
  assert(not T.IsTracked("Tailoring", items[1].id), "dropped from the plan: untracked")
  local want for _,g in ipairs(T.Lines()) do for _,l in ipairs(g.lines) do if l.id==items[2].id then want=l.want end end end
  assert(want==items[2].need+5, "amount follows the plan")
  -- done: green, then it drops off and stops being tracked
  local realTime=GetTime
  COUNTS[items[2].id]=items[2].need+5
  T.Lines()
  GetTime=function() return 1000+60 end
  T.Lines()
  assert(not T.IsTracked("Tailoring", items[2].id), "finished item drops off")
  GetTime=realTime
  -- gathering goals show too
  local mi=loadedFrames["ForeverArtisan_Mining"].ns
  local hasMining
  for _,g in ipairs(T.Lines()) do if g.title=="Mining" then hasMining=true end end
  assert(hasMining, "Mining goals on the list")
  -- goals are account-wide: a character without the profession doesn't see them
  T.Goals("Testing", function() return {{id=2447,name="Peacebloom",have=0,want=5}} end, function() return false end)
  for _,g in ipairs(T.Lines()) do assert(g.title~="Testing", "unlearned profession's goals hidden") end
  T.Goals("Testing", nil, nil)
  -- right-click a line on screen: it stops being tracked (Track all turns off), the rest stay
  T.TrackAll("Tailoring", shopping)
  local before=0 for _,id in ipairs(items) do if T.IsTracked("Tailoring", id.id) then before=before+1 end end
  local line
  for _,g in ipairs(T.Lines()) do for _,l in ipairs(g.lines) do if l.shopProf=="Tailoring" and not l.train and not line then line=l end end end
  assert(line, "a shopping line on screen")
  T.Refresh()
  local hit
  for _,f in ipairs(frames) do local ln=rawget(f,"ln") if type(ln)=="table" and ln.id==line.id and f.scripts.OnClick then hit=f end end
  local hintShown for _,x in ipairs(fonts) do if (rawget(x,"_text") or ""):find("Click: go there",1,true) and rawget(x,"_shown") then hintShown=true end end
  assert(hintShown, "hint under the list")
  assert(hit, "line button")
  hit.scripts.OnClick(hit, "RightButton")
  assert(not T.IsTracked("Tailoring", line.id) and not T.AllOn("Tailoring"), "right-click removes it")
  T.Refresh()
  local after=0 for _,id in ipairs(items) do if T.IsTracked("Tailoring", id.id) then after=after+1 end end
  assert(after==before-1, "the others stay: "..before.." -> "..after)
  T.UntrackAll("Tailoring")
  -- the Progress tab: right-click a shopping row and Track all, without errors
  run("FATAILOR","")
  for _,f in ipairs(frames) do if f._text=="Progress" and f.scripts.OnClick then f.scripts.OnClick(f) end end
  local clicked=0
  for _,f in ipairs(frames) do local d=rawget(f,"data") if type(d)=="table" and d.entry and f.scripts.OnClick then
    local ok,err=pcall(f.scripts.OnClick,f,"RightButton") assert(ok,"right-click: "..tostring(err)) clicked=clicked+1 end end
  assert(clicked>0, "shopping rows take a right-click")
  local tb=0
  for _,pg in ipairs(frames) do local f=rawget(pg,"trackAll") if type(f)=="table" and f.scripts.OnClick then
    local ok,err=pcall(f.scripts.OnClick,f) assert(ok,"track all: "..tostring(err)) tb=tb+1 end end
  assert(tb>=1, "Track all button")
  -- a new gathering goal brings a hidden list back
  ForeverArtisanSettings.track[ForeverArtisan.CharKey(ForeverArtisanSettings.track)].hidden=true
  T.Lines()
  T.Goals("Testing2", function() return {{id=765,name="Silverleaf",have=0,want=5}} end)
  T.Lines()
  assert(not ForeverArtisanSettings.track[ForeverArtisan.CharKey(ForeverArtisanSettings.track)].hidden, "new goal unhides")
  T.Goals("Testing2", nil)
  -- 0.9.39: a material made from another (bolts from cloth) updates with the window closed
  do
    local gf for _,f in ipairs(frames) do if f.scripts.OnUpdate and f.scripts.OnEvent and not rawget(f,"_name") then
      local src=debug.getinfo(f.scripts.OnUpdate,"S").source if src:find("Tracker.lua",1,true) then gf=f end end end
    assert(gf, "tracker event frame")
    local function tick() gf.scripts.OnUpdate(gf, 1.1) end
    local function settle() for _=1,3 do tick() end end
    -- a stand-in plan: B is made from 3 A each, so A's need follows how many B you hold
    local held={}
    T.Planner("Testing3", function()
      local bNeed=10 local bMiss=math.max(0,bNeed-(held.b or 0))
      return {{id=91001,name="B",need=bNeed,have=held.b or 0},{id=91002,name="A",need=bMiss*3,have=0}} end)
    T.TrackAll("Testing3", {{id=91001,name="B",need=10,have=0},{id=91002,name="A",need=30,have=0}})
    local function want(id) for _,g in ipairs(T.Lines()) do for _,l in ipairs(g.lines) do if l.id==id then return l.want end end end end
    assert(want(91002)==30, "A starts at 30")
    held.b=2 COUNTS[91001]=2
    fire("BAG_UPDATE_DELAYED") tick()
    assert(want(91002)==30, "0.9.45: no replan while the bags are still changing")
    tick() fire("BAG_UPDATE_DELAYED") tick() tick()
    assert(want(91002)==30, "0.9.45: another loot restarts the wait")
    settle()
    assert(want(91002)==24, "A follows B once the bags settle: "..tostring(want(91002)))
    -- in combat: waits for the end of it
    held.b=4 COUNTS[91001]=4
    local realIC=InCombatLockdown InCombatLockdown=function() return true end
    fire("BAG_UPDATE_DELAYED") settle()
    assert(want(91002)==24, "no replan in combat")
    InCombatLockdown=function() return false end tick()
    assert(want(91002)==18, "replans after combat: "..tostring(want(91002)))
    InCombatLockdown=realIC
    -- a planner that can't plan yet (nil) leaves the list alone
    T.Planner("Testing3", function() return nil end)
    fire("BAG_UPDATE_DELAYED") settle()
    assert(want(91002)==18 and T.IsTracked("Testing3", 91001), "nil plan keeps the list")
    T.Planner("Testing3", nil) T.UntrackAll("Testing3") COUNTS[91001]=nil
    -- every crafting module hands the tracker a plan
    for _,m in ipairs({"Alchemy","Blacksmithing","Cooking","Enchanting","Engineering","First Aid","Leatherworking","Tailoring"}) do
      local fn=T._planners and T._planners[m] assert(fn, "planner for "..m)
      local ok,list=pcall(fn) assert(ok, m.." planner: "..tostring(list))
    end
    -- the real thing: Tailoring tracked, bags change, amounts follow the plan
    T.TrackAll("Tailoring", shopping)
    fire("BAG_UPDATE_DELAYED") settle()
    assert(T.AllOn("Tailoring"), "still tracked after a replan")
    T.UntrackAll("Tailoring")
    print("goals replan ok")
  end
  -- /fa goals
  for _,a in ipairs({"","lock","unlock","reset","clear",""}) do run("FOREVERARTISAN","goals "..a) end
  for k in pairs(COUNTS) do COUNTS[k]=nil end
  print("goals tracker ok")
end
-- 0.9.31: weapon swap puts the off hand on first (it takes the two-handed pole off), and clicking first notes your weapons
do
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  NAMES[1111]="Test Dagger"; NAMES[2222]="Test Dirk"
  fns.SetGear("mh",1111); fns.SetGear("oh",2222)
  local wm=fns.swapButton.attrs.weaponmacro or ""
  assert(wm:find("/equipslot 17 item:2222",1,true) and wm:find("/equipslot 16 item:1111",1,true)
    and wm:find("17",1,true) < wm:find("16",1,true), "off hand first: "..wm)
  -- 0.9.43: by item ID, not name ("Sturdy Quarterstaff of the Wolf" is "Sturdy Quarterstaff" by its ID)
  assert(not wm:find("Test Dagger",1,true), "no names in the swap: "..wm)
  assert((fns.swapButton.attrs.polemacro or ""):find("^/equip item:%d+") or (fns.swapButton.attrs.polemacro or "")=="", "pole by ID too")
  local pc=fns.swapButton.scripts.PreClick
  assert(pc, "swap PreClick")
  local ok,err=pcall(pc,fns.swapButton) assert(ok, "PreClick: "..tostring(err))
  -- the off hand goes on once the main hand has landed (the game refuses it while the pole is on)
  local equipped
  EquipItemByName=function(id,slot) equipped={id,slot} end
  fns.pendingOH={mh=1111, oh=2222, till=GetTime()+5}
  COUNTS[2222]=1
  local realInv=GetInventoryItemID
  GetInventoryItemID=function(_,slot) if slot==16 then return 1111 end return nil end
  -- in the bags: picked up from its bag slot and put in the off hand
  local picked, cursorTo
  PickupContainerItem=function(b,sl) picked={b,sl} end EquipCursorItem=function(sl) cursorTo=sl end
  TEST_BAGS={[0]={9,2222}}
  fns.FinishOffHand()
  assert(picked and picked[1]==0 and picked[2]==2 and cursorTo==17, "off hand from its bag slot")
  -- two of the same weapon: the second copy comes from the bags, not from the main hand
  picked, cursorTo = nil, nil
  fns.pendingOH={mh=1111, oh=1111, till=GetTime()+5}
  TEST_BAGS={[0]={1111}}
  fns.FinishOffHand()
  assert(picked and picked[2]==1 and cursorTo==17, "second copy from the bags")
  -- not in the bags and the main hand holds the same item: don't move it
  picked, equipped = nil, nil
  fns.pendingOH={mh=1111, oh=1111, till=GetTime()+5}
  TEST_BAGS=nil
  fns.FinishOffHand()
  assert(not picked and not equipped, "main hand copy left alone")
  -- not in the bags (bank/elsewhere): falls back to equipping by name
  fns.pendingOH={mh=1111, oh=2222, till=GetTime()+5}
  fns.FinishOffHand()
  assert(equipped and equipped[1]==2222 and equipped[2]==17, "off hand follows the main hand"); fns.pendingOH=nil
  -- the reported case: two of the same knife, only the off hand got one, main hand empty:
  -- the second copy goes into the main hand from the bags
  picked, cursorTo = nil, nil
  GetInventoryItemID=function(_,slot) if slot==17 then return 1111 end return nil end
  TEST_BAGS={[0]={5,1111}}
  fns.pendingOH={mh=1111, oh=1111, till=GetTime()+5}
  fns.FinishOffHand()
  assert(picked and picked[2]==2 and cursorTo==16, "empty main hand filled from the bags")
  -- both hands right: done
  GetInventoryItemID=function(_,slot) return 1111 end
  fns.FinishOffHand()
  assert(not fns.pendingOH, "both hands: done")
  GetInventoryItemID=function(_,slot) if slot==16 then return 1111 end return nil end
  -- the swap macro: two of the same weapon only equips the main hand by name
  fns.SetGear("mh",1111); fns.SetGear("oh",1111)
  local wm2=fns.swapButton.attrs.weaponmacro or ""
  assert(not wm2:find("/equipslot 17",1,true) and wm2:find("/equipslot 16",1,true), "same weapon: main hand line only: "..wm2)
  PickupContainerItem=nil EquipCursorItem=nil
  -- swaps back to what you wore before the pole, unless you set the slots after that
  fns.SetGear("mh",1111); fns.SetGear("oh",2222)
  local realT=time
  time=function() return realT()+100 end
  local realInv2=GetInventoryItemID
  GetInventoryItemID=function(_,slot) if slot==16 then return 3333 elseif slot==17 then return 4444 end end
  fns.TrackGear()
  local m1,o1=fns.GearSet()
  assert(m1==3333 and o1==4444, "what you wore wins: "..tostring(m1).." "..tostring(o1))
  time=function() return realT()+200 end
  fns.SetGear("mh",1111)
  assert(fns.GearSet()==1111, "slots set afterwards win")
  time=realT GetInventoryItemID=realInv2
  GetInventoryItemID=realInv COUNTS[2222]=nil EquipItemByName=nil
  fns.SetGear("mh",nil); fns.SetGear("oh",nil)
  print("weapon swap order ok")
end
do -- 0.9.45: Keen Skinning Knife counts as a Skinning Knife (game tool category 166)
  local sk=loadedFrames["ForeverArtisan_Skinning"].ns
  local saved={} for _,id in ipairs({7005,269716,15138}) do saved[id]=COUNTS[id] COUNTS[id]=nil end
  assert(sk.HasKnife()==false, "no knife -> missing")
  COUNTS[269716]=1 assert(sk.HasKnife()==true, "Keen Skinning Knife counts") COUNTS[269716]=nil
  COUNTS[7005]=1 assert(sk.HasKnife()==true, "Skinning Knife counts") COUNTS[7005]=nil
  COUNTS[15138]=1 assert(sk.HasKnife()==false, "Onyxia Scale Cloak is not a knife") COUNTS[15138]=nil
  COUNTS[260811]=1 assert(sk.HasKnife()==true, "Gnomish Army Knife counts as a knife") COUNTS[260811]=nil
  -- 0.9.55: an item whose tooltip says "Serves as a Skinning Knife." counts, in your bags or worn
  -- (bug report, Nov 24: the Yeti Skinner, a thrown weapon, isn't in the game files' tool list)
  do
    local oC, oT, oI = C_Container, C_TooltipInfo, GetInventoryItemID
    local tipFor={ [999001]={ {leftText="Yeti Skinner"}, {leftText="Thrown"}, {leftText="\"Serves as a Skinning Knife.\""} },
                   [999002]={ {leftText="Rusty Spoon"}, {leftText="Junk"} } }
    local bags={ [0]={999002}, [1]={} }
    rawset(_G,"C_Container",{ GetContainerNumSlots=function(b) return bags[b] and #bags[b] or 0 end,
      GetContainerItemID=function(b,s) return bags[b] and bags[b][s] end })
    rawset(_G,"C_TooltipInfo",{ GetBagItem=function(b,s) local id=bags[b][s] return {lines=tipFor[id]} end,
      GetInventoryItem=function(_,slot) return slot==18 and {lines=tipFor[999001]} or nil end })
    local worn=nil
    GetInventoryItemID=function(_,slot) if slot==18 then return worn end end
    assert(sk.HasKnife()==false, "junk in bags: no knife")
    bags[1]={999001}
    assert(sk.HasKnife()==true, "Yeti Skinner in bags counts")
    bags[1]={} sk._isKnife[999001]=nil
    worn=999001
    assert(sk.HasKnife()==true, "Yeti Skinner worn in the ranged slot counts")
    worn=nil
    rawset(_G,"C_Container",oC) rawset(_G,"C_TooltipInfo",oT) GetInventoryItemID=oI
    sk._isKnife[999001]=nil sk._isKnife[999002]=nil
  end
  for id,v in pairs(saved) do COUNTS[id]=v end
  print("skinning knife ok")
end
do -- 0.9.45: Mining Picks from the game's tool data
  local mn=loadedFrames["ForeverArtisan_Mining"].ns
  local ids={2901,6206,259229,260811,778,1819,1893}
  local saved={} for _,id in ipairs(ids) do saved[id]=COUNTS[id] COUNTS[id]=nil end
  local has=mn.HasPick
  assert(has, "Mining HasPick exposed")
  assert(has()==false, "no pick -> missing")
  for _,id in ipairs({2901,6206,259229,260811}) do COUNTS[id]=1 assert(has()==true, "pick "..id.." counts") COUNTS[id]=nil end
  for _,id in ipairs({778,1819,1893}) do COUNTS[id]=1 assert(has()==false, "weapon "..id.." is not a pick") COUNTS[id]=nil end
  -- 0.9.55: a pick that only says so on its tooltip counts too, in your bags or worn
  do
    local oC, oT, oI = C_Container, C_TooltipInfo, GetInventoryItemID
    local tips={ [999101]={ {leftText="Hotfix Pick"}, {leftText="\"Serves as a Mining Pick.\""} } }
    local bags={ [0]={} }
    rawset(_G,"C_Container",{ GetContainerNumSlots=function(b) return bags[b] and #bags[b] or 0 end,
      GetContainerItemID=function(b,s) return bags[b] and bags[b][s] end })
    rawset(_G,"C_TooltipInfo",{ GetBagItem=function(b,s) return {lines=tips[bags[b][s]]} end, GetInventoryItem=function() return nil end })
    GetInventoryItemID=function() return nil end
    assert(has()==false, "empty bags: no pick")
    bags[0]={999101}
    assert(has()==true, "a pick by its tooltip counts")
    rawset(_G,"C_Container",oC) rawset(_G,"C_TooltipInfo",oT) GetInventoryItemID=oI
    mn._isPick[999101]=nil
  end
  for id,v in pairs(saved) do COUNTS[id]=v end
  print("mining pick ok")
end
do -- 0.9.45: the mouse wheel moves through the list already built, no rebuild per turn (stutter while flying)
  local aid=loadedFrames["ForeverArtisan_FirstAid"].ns
  local oldNow, calls=aid.MakeNow, 0
  aid.MakeNow=function() calls=calls+1 local t={} for i=1,30 do t[i]={r={name="Fake "..i,itemId=1251,reagents={}},color="orange",missing={},make=1,stations={}} end return t end
  for _,f in ipairs(frames) do if f._text=="First Aid" and f.scripts.OnClick then f.scripts.OnClick(f) end end
  aid.OnChange()
  local function top()
    local m for _,f in ipairs(frames) do
      local t=f.left and f._shown and f.left._text
      local i=t and tonumber(t:match("Fake (%d+)")) if i and (not m or i<m) then m=i end
    end return m end
  local row for _,f in ipairs(frames) do if f.left and f._shown and f.left._text and f.left._text:find("Fake 1|r",1,true) then row=f end end
  assert(row, "make now row")
  local before=calls
  row.scripts.OnMouseWheel(row,-1); row.scripts.OnMouseWheel(row,-1)
  assert(top()==7, "scrolled 6: "..tostring(top()))
  assert(calls==before, "scrolling rebuilt the list "..(calls-before).." times")
  row.scripts.OnMouseWheel(row,100) assert(top()==1, "back to the top")
  aid.OnChange() assert(calls==before+1, "a real change still rebuilds")
  aid.MakeNow=oldNow aid.OnChange()
  print("scroll without rebuild ok")
end
do -- 0.9.45: the Recipe book isn't rebuilt when only your bags change; hover text is built on hover
  local cns=loadedFrames["ForeverArtisan_Cooking"].ns
  for _,f in pairs(frames) do if f._text=="Recipe book" and f.scripts.OnClick then f.scripts.OnClick(f) end end
  cns.OnChange()
  local book=cns.lastBook
  assert(book and #book>1, "recipe book built")
  local un for _,d in ipairs(book) do if d.recipe and not d.recipe.learned then un=d break end end
  local any for _,d in ipairs(book) do if d.recipe then any=d break end end
  assert(any and any.tipFn and not any.tip, "book rows build their hover text on hover")
  local ok,txt=pcall(any.tipFn) assert(ok and type(txt)=="string", "hover text: "..tostring(txt))
  if un then local _,u=pcall(un.tipFn) assert(u:find("Where to get it",1,true), "unlearned: where to get it") end
  local realWhere, calls=ForeverArtisan.RecipeWhere, 0
  ForeverArtisan.RecipeWhere=function(...) calls=calls+1 return realWhere(...) end
  fire("BAG_UPDATE_DELAYED")
  assert(cns.lastBook==book, "bags changed: recipe book not rebuilt")
  cns.OnChange()
  assert(cns.lastBook~=book, "a real change still rebuilds")
  ForeverArtisan.RecipeWhere=realWhere
  print("recipe book bags ok")
end
do -- 0.9.46: disenchant tooltip lines have no BETA tag
  local src=io.open("ForeverArtisan_Core/Disenchant.lua"):read("*a")
  assert(not src:find("BETA",1,true), "no BETA in disenchant")
  print("no beta ok")
end
do -- 0.9.46: the Skinning line only on corpses the game marks "Skinnable" (Plains Creeper, Moonrage worgen)
  local sk=loadedFrames["ForeverArtisan_Skinning"].ns
  local sv={UnitCreatureType,UnitIsDead,UnitName,UnitLevel,UnitIsPlayer,UNIT_SKINNABLE_LEATHER}
  local dead,ctype=false,"Beast"
  UnitCreatureType=function() return ctype end UnitIsDead=function() return dead end
  UnitName=function() return "Mob" end UnitLevel=function() return 10 end
  UnitIsPlayer=function() return false end UNIT_SKINNABLE_LEATHER="Skinnable"
  local function tip(lines)
    local tt={added={}}
    _G.FATestTipTextLeft2={GetText=function() return lines[1] end}
    function tt:GetName() return "FATestTip" end
    function tt:NumLines() return 1+#lines end
    function tt:GetUnit() return "Mob","mouseover" end
    function tt:AddLine(x) self.added[#self.added+1]=x end
    function tt:AddDoubleLine(a) self.added[#self.added+1]=a end
    function tt:Show() end
    sk.UnitTip(tt)
    for _,x in ipairs(tt.added) do if tostring(x):find("Skinning") then return true end end
    return false
  end
  assert(tip({})==false, "a live beast: no line (can't know)")
  dead=true assert(tip({})==false, "a beast corpse without Skinnable (Plains Creeper): no line")
  assert(tip({"Skinnable"})==true, "a Skinnable corpse: line")
  ctype="Humanoid" assert(tip({"Skinnable"})==true, "a Skinnable humanoid corpse (Moonrage): line")
  assert(tip({})==false, "a humanoid corpse without Skinnable: no line")
  _G.FATestTipTextLeft2=nil
  UnitCreatureType,UnitIsDead,UnitName,UnitLevel,UnitIsPlayer,UNIT_SKINNABLE_LEATHER=sv[1],sv[2],sv[3],sv[4],sv[5],sv[6]
  print("skinnable ok")
end
-- 0.9.47 support link: a copy box on Info and /fa support, quiet (no popup)
do
  run("FOREVERARTISAN","")
  local pnl=_G.ForeverArtisanPanel
  assert(pnl.support and (pnl.support._text or pnl.support:GetText())=="foreverartisan.app/support", "Info has the support box")
  local P0=print; local out={}
  print=function(...) out[#out+1]=table.concat({...}," ") end
  local shown
  local SP=StaticPopup_Show; StaticPopup_Show=function(n) shown=n end
  run("FOREVERARTISAN","support"); print=P0; StaticPopup_Show=SP
  local txt=table.concat(out,"\n")
  assert(#out==1 and txt:find("foreverartisan.app/support",1,true) and txt:find("made your grind easier",1,true), "/fa support line: "..txt)
  assert(not txt:find("!",1,true), "no exclamation marks")
  assert(not shown, "no popup")
  assert(pnl._shown and pnl.tab=="info", "/fa support opens Info")
  print("0.9.47 support link ok")
end
-- 0.9.48 windows share a layer with the AH and profession windows: click one to bring it forward
do
  local pnl=_G.ForeverArtisanPanel
  assert(rawget(pnl,"_strata")=="MEDIUM", "panel not always on top: "..tostring(rawget(pnl,"_strata")))
  assert(rawget(pnl,"_top")==true, "panel comes forward when clicked")
  local wins=0
  for _,f in ipairs(frames) do
    if rawget(f,"_top")~=nil then
      wins=wins+1
      assert(rawget(f,"_strata")=="MEDIUM", "every FA window on the AH layer")
    end
  end
  assert(wins>=5, "module windows too: "..wins)
  local raiser
  for _,f in ipairs(frames) do if rawget(f,"_parent")==pnl and f.scripts.OnShow and not rawget(f,"_strata") then raiser=f end end
  local n=rawget(pnl,"_raised") or 0
  raiser.scripts.OnShow(raiser)
  assert((rawget(pnl,"_raised") or 0)==n+1, "opening it brings it to the front")
  print("0.9.48 window layer ok")
end
-- 0.9.49 fishing alert sound: a soft ping for pools, and a switch for the sound alone
do
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local oPS, oA, oGT = PlaySound, fns.Alert, GetTime
  local clock=500000 GetTime=function() return clock end
  local sounds, warned = 0, nil
  PlaySound=function() sounds=sounds+1 end
  fns.Alert=function(txt) warned=txt end
  local st=ForeverArtisanFishingDB.settings
  st.alertSound=false
  assert(fns.SeenPool("Firefin Snapper School") and sounds==0 and warned and warned:find("Firefin"), "sound off: banner, no sound")
  st.alertSound=nil; clock=clock+120; warned=nil
  fns.SeenPool("Firefin Snapper School")
  assert(sounds==1 and warned, "sound on again")
  PlaySound, fns.Alert, GetTime = oPS, oA, oGT
  print("0.9.49 alert sound ok")
end
-- 0.9.49 splash sound: Off / Soft / Medium / Loud, sounds from your character, old Boost = Loud
do
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local st=ForeverArtisanFishingDB.settings
  local oInv, oII, oCI, oCV, oSCV = GetInventoryItemID, GetItemInfoInstant, C_Item, GetCVar, SetCVar
  local cv={Sound_EnableSFX="1", Sound_SFXVolume="0.3", Sound_MusicVolume="0.6", Sound_AmbienceVolume="0.6", Sound_ListenerAtCharacter="0"}
  GetCVar=function(k) if cv[k] then return cv[k] end return oCV(k) end
  SetCVar=function(k,v) if cv[k] then cv[k]=v end end
  GetInventoryItemID=function(_,slot) if slot==16 then return 6256 end end
  local inst=function() return 6256,"","","INVTYPE_2HWEAPON",1,2,20 end
  GetItemInfoInstant=inst C_Item={GetItemInfoInstant=inst, GetItemInfo=function() end}
  fns.RestoreEnv()
  st.splash="off"; fns.UpdateEnv()
  assert(cv.Sound_SFXVolume=="0.3" and cv.Sound_ListenerAtCharacter=="0", "off: your sound settings untouched")
  st.splash="medium"; fns.UpdateEnv()
  assert(cv.Sound_SFXVolume=="0.75" and cv.Sound_MusicVolume=="0" and cv.Sound_ListenerAtCharacter=="1", "medium: louder effects, heard from you")
  st.splash="soft"; fns.UpdateEnv()
  assert(cv.Sound_SFXVolume=="0.5", "soft")
  fns.RestoreEnv()
  assert(cv.Sound_SFXVolume=="0.3" and cv.Sound_MusicVolume=="0.6" and cv.Sound_ListenerAtCharacter=="0", "pole off: all put back")
  -- the button steps Off > Soft > Medium > Loud > Off
  st.splash="loud"
  if SlashCmdList.FAFISH then pcall(SlashCmdList.FAFISH,"") end
  local btn
  for _,f in ipairs(frames) do
    if f.scripts.OnClick and rawget(f,"_w")==90 and rawget(f,"_h")==22 then
      st.splash="loud"; pcall(f.scripts.OnClick, f)
      if st.splash=="off" then btn=f break end
    end
  end
  assert(btn, "splash button: loud wraps to off")
  btn.scripts.OnClick(btn); assert(st.splash=="soft", "then soft")
  GetInventoryItemID, GetItemInfoInstant, C_Item, GetCVar, SetCVar = oInv, oII, oCI, oCV, oSCV
  st.splash="off"
  print("0.9.49 splash sound ok")
end
-- 0.9.49 taller windows: every list in the crafting, gathering, Trade Contacts and Fishing windows shows more rows
do
  local wins={
    {"ForeverArtisan_Tailoring","ForeverArtisanTailoringFrame"},{"ForeverArtisan_Alchemy","ForeverArtisanAlchemyFrame"},
    {"ForeverArtisan_Herbalism","ForeverArtisanHerbalismFrame"},{"ForeverArtisan_Contacts","ForeverArtisanContactsFrame"},
    {"ForeverArtisan_Fishing","ForeverArtisanFishingFrame"}, {"ForeverArtisan_Core","ForeverArtisanPanel"},
  }
  for _,w in ipairs(wins) do
    local ns=loadedFrames[w[1]] and loadedFrames[w[1]].ns
    local f=_G[w[2]]
    if not f and ns then
      local open=ns.ToggleWindow or ns.ToggleUI
      if open then pcall(open) end
      f=_G[w[2]]
    end
    assert(f, "window built: "..w[2])
    local pages={}
    for _,fr in ipairs(frames) do if rawget(fr,"_parent")==f and type(rawget(fr,"all"))=="table" then pages[#pages+1]=fr end end
    assert(#pages>0, "lists that grow: "..w[2])
    local before={}
    for i,pg in ipairs(pages) do before[i]=#pg.rows end
    local hook=f.scripts.OnSizeChanged
    assert(hook, "corner grip: "..w[2])
    local baseH=rawget(f,"_h") or 578
    hook(f, 470, baseH+240)     -- ten rows taller
    for i,pg in ipairs(pages) do
      assert(#pg.rows==math.min(#pg.all, before[i]+10), w[2].." list grew: "..before[i].." -> "..#pg.rows)
      for j=#pg.rows+1,#pg.all do assert(not pg.all[j]._shown, "rows past the bottom stay hidden") end
    end
    hook(f, 470, baseH)
    for i,pg in ipairs(pages) do assert(#pg.rows==before[i], w[2].." back to normal") end
    if f:IsShown() then f:Hide() end
  end
  print("0.9.49 taller windows ok")
end
-- 0.9.49 fishing buff reminder: no buff + one in your bags = one chat line naming the best; never more than every 10 minutes
do
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local oCount, oCU, oGT, oSay, oName = fns.ItemCount, C_UnitAuras, GetTime, fns.say, fns.ItemName
  local clock=900000 GetTime=function() return clock end
  local bag={[4594]=2, [6316]=5}
  fns.ItemCount=function(id) return bag[id] or 0 end
  fns.ItemName=function(id) return ({[4594]="Rockscale Cod",[6316]="Loch Frenzy Delight",[286732]="Shiny Silver Coin"})[id] end
  local buffed=false
  C_UnitAuras={GetPlayerAuraBySpellID=function(id) if buffed and id==1249521 then return {spellId=id} end end}
  local said
  fns.say=function(t) said=t end
  fns.BuffReminder()
  assert(said and said:find("eat") and said:find("Rockscale Cod") and said:find("+12 Fishing"), "best food named: "..tostring(said))
  said=nil; clock=clock+60; fns.BuffReminder()
  assert(not said, "not again for 10 minutes")
  clock=clock+600; bag[286732]=1; fns.BuffReminder()
  assert(said and said:find("toss your") and said:find("Shiny Silver Coin") and said:find("+30"), "coin beats food: "..tostring(said))
  said=nil; clock=clock+700; buffed=true; fns.BuffReminder()
  assert(not said, "already buffed: quiet")
  buffed=false; bag={}; fns.BuffReminder()
  assert(not said, "nothing in your bags: quiet")
  fns.ItemCount, C_UnitAuras, GetTime, fns.say, fns.ItemName = oCount, oCU, oGT, oSay, oName
  print("0.9.49 fishing buff reminder ok")
end
-- 0.9.49 no exclamation marks in player-facing text (only "Enjoy the journey!" and the game's own fish-escaped message)
do
  local mods={"Alchemy","Blacksmithing","Camping","Contacts","Cooking","Core","Enchanting","Engineering","FirstAid","Fishing",
    "Herbalism","Leatherworking","Mining","Skinning","Tailoring"}
  local hits={}
  for _,m in ipairs(mods) do
    local dir=ROOT.."/ForeverArtisan_"..m.."/"
    for _,name in ipairs({m..".lua","UI.lua","Extras.lua","Derby.lua","Progress.lua","Modules.lua","Finder.lua"}) do
      local fh=io.open(dir..name)
      if fh then
        local n=0
        for line in fh:lines() do
          n=n+1
          local code=line:gsub("%-%-.*$","")
          if code:find('[%a%.]![" |]') and not code:find("Enjoy the journey!",1,true) and not code:find("Fish escaped!",1,true)
            and not code:find("~=",1,true) then hits[#hits+1]=m.."/"..name..":"..n end
        end
        fh:close()
      end
    end
  end
  assert(#hits==0, "exclamation marks in text: "..table.concat(hits,", "))
  print("0.9.49 no exclamation marks ok")
end
-- 0.9.50 fishing: an item the game hasn't loaded shows "Loading item..." (not "item:6361"), asks for it,
-- and a saved placeholder name gives way to the real one
do
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local oGI, oCI = GetItemInfo, C_Item
  local loaded=false; local asked
  GetItemInfo=function(id) if id==6361 and loaded then return "Raw Rainbow Fin Albacore" end end
  C_Item={RequestLoadItemDataByID=function(id) asked=id end}
  fns.namePending[6361]=nil
  assert(fns.ItemName(6361)=="Loading item..." and asked==6361 and fns.namePending[6361], "loading, and asked the game")
  assert(fns.KnownName(6361)==nil, "nothing to save yet")
  loaded=true
  assert(fns.NameOr("item:6361", 6361)=="Raw Rainbow Fin Albacore", "old saved placeholder replaced")
  assert(fns.NameOr("Loading item...", 6361)=="Raw Rainbow Fin Albacore", "new placeholder replaced")
  assert(fns.NameOr("My Fish", 6361)=="My Fish", "real saved names kept")
  GetItemInfo, C_Item = oGI, oCI
  fns.namePending[6361]=nil
  print("0.9.50 loading item names ok")
end
-- 0.9.50 built-in recipe data names its reagents (filled from the game's item data, tools/fill_seed_names.py)
do
  local left={}
  for _,m in ipairs({"Alchemy","Blacksmithing","Cooking","Enchanting","Engineering","FirstAid","Leatherworking","Tailoring"}) do
    local fh=io.open(ROOT.."/ForeverArtisan_"..m.."/SeedRecipes.lua")
    local txt=fh:read("*a"); fh:close()
    for id in txt:gmatch('%[(%d+)%]="item:%d+"') do left[#left+1]=m..":"..id end
  end
  assert(#left<=4, "reagents without a name: "..table.concat(left,", "))
  print("0.9.50 seed names ok ("..#left.." not in the game data)")
end
-- 0.9.50 Fishing: the next rank's trainer or book seller gets a Waypoint button
do
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local n=fns.RankNPC(150)
  assert(n and n.n=="Old Man Heming" and n.m and n.x, "Expert: Old Man Heming with a spot")
  n=fns.RankNPC(225)
  assert(n and n.n=="Nat Pagle" and n.m, "Artisan: Nat Pagle")
  assert(fns.RankNPC(300)==nil, "nothing past the top rank")
  print("0.9.50 fishing rank waypoint ok")
end
-- 0.9.50 shopping list: "have" counts your bags; the bank part shows as "N in bank" (5 / 5 read as ready with all 5 banked)
do
  local fa=loadedFrames["ForeverArtisan_FirstAid"].ns
  local FA=ForeverArtisan
  local oPlan, oCount, oBank = fa.Plan, fa.Count, FA.BankCount
  fa.Plan=function() return {}, {{id=2447,name="Peacebloom",need=5,have=5,source="Herb"}}, nil end
  fa.Count=function(id) return 0 end
  FA.BankCount=function(id) if id==2447 then return 77, true end return 0, true end
  if not _G.ForeverArtisanFirstAidFrame then pcall(fa.ToggleWindow) end
  local f=_G.ForeverArtisanFirstAidFrame
  if f and not f:IsShown() then pcall(fa.ToggleWindow) end
  fa.ShowTab("progress")
  local row
  for _,fr in ipairs(frames) do local d=rawget(fr,"data"); if type(d)=="table" and d.name=="Peacebloom" and d.entry then row=d end end
  assert(row, "Peacebloom on the shopping list")
  local plain=(row.right:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""))
  assert(plain:find("^0 / 5") and plain:find("77 in bank"), "bags count, bank noted: "..plain)
  assert(row.right:find("|cff80c0ff0 / 5",1,true), "blue: covered by the bank")
  fa.Count=function(id) return 5 end
  fa.ShowTab("progress")
  for _,fr in ipairs(frames) do local d=rawget(fr,"data"); if type(d)=="table" and d.name=="Peacebloom" and d.entry then row=d end end
  plain=(row.right:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""))
  assert(plain:find("^5 / 5") and not plain:find("in bank"), "all in bags: 5 / 5: "..plain)
  fa.Plan, fa.Count, FA.BankCount = oPlan, oCount, oBank
  if f and f:IsShown() then pcall(fa.ToggleWindow) end
  print("0.9.50 bank on the shopping list ok")
end
-- 0.9.50 plans keep using what you own: owned materials cost nothing when picking between close recipes
do
  local FA=ForeverArtisan
  local oIP=FA.ItemPrice
  FA.ItemPrice=function(id) return ({[2589]=100,[3371]=4,[2447]=10,[2678]=1})[id] end
  local bandage={name="Heavy Linen Bandage",reagents={{id=2589,n=2}}}            -- 200c a craft to buy
  local potion={name="Minor Healing Potion",reagents={{id=3371,n=1},{id=2447,n=1},{id=2678,n=1}}} -- 15c
  local own={[2589]=34}
  local have=function(id) return own[id] or 0 end
  assert(FA.OwnedMoney(bandage,have)==0, "linen in your bags: free")
  assert(FA.OwnedMoney(potion,have)==15, "potion mats to buy: 15c")
  own[2589]=1
  assert(FA.OwnedMoney(bandage,have)==100, "one short: buy one")
  own[2589]=34
  local opts={{r=bandage,ch=1,bag=true,score=1.15},{r=potion,ch=1,bag=true,score=1.15}}
  local pick=FA.PickRecipe(opts, function(r) return FA.OwnedMoney(r,have) end)
  assert(pick.r==bandage, "keeps using the linen you bought")
  pick=FA.PickRecipe({{r=bandage,ch=1,bag=true,score=1.15},{r=potion,ch=1,bag=true,score=1.15}}, function(r) return FA.CraftMoney(r) end)
  assert(pick.r==potion, "(market price alone would switch to potions)")
  FA.ItemPrice=oIP
  print("0.9.50 plans use what you own ok")
end
do -- 0.9.51: an empty Off hand slot swaps back to the off hand you wear (Runic Stave, held in off hand)
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local realT, realInv = time, GetInventoryItemID
  GetInventoryItemID=function(_,slot) if slot==16 then return 3269 elseif slot==17 then return 15945 end end
  time=function() return realT()+1000 end
  fns.SetGear("mh",3269)
  fns.TrackGear()
  time=function() return realT()+2000 end
  fns.SetGear("oh",nil) -- right-click clear, newer than what you wore
  local m,o=fns.GearSet()
  assert(m==3269 and o==15945, "cleared Off hand slot keeps the stave: "..tostring(m).." "..tostring(o))
  -- the Fishing tab shows it in full color (gray read as "missing"): same as a slot you filled
  local function grays()
    for _,x in ipairs(fonts) do x._desat=nil end
    ForeverArtisanFishingToggle()
    for _,b in ipairs(frames) do if b._text=="Fishing" and b.scripts.OnClick then pcall(b.scripts.OnClick,b) end end
    local n=0
    for _,x in ipairs(fonts) do if rawget(x,"_desat") then n=n+1 end end
    ForeverArtisanFishingToggle()
    return n
  end
  local auto=grays()
  fns.SetGear("oh",15945)
  local filled=grays()
  assert(auto==filled, "weapon swap slots in full color: "..auto.." gray vs "..filled)
  fns.SetGear("oh",nil)
  -- a filled Off hand slot still wins
  fns.SetGear("oh",2222)
  assert(select(2,fns.GearSet())==2222, "filled Off hand slot wins")
  fns.SetGear("mh",nil); fns.SetGear("oh",nil)
  time, GetInventoryItemID = realT, realInv
  print("0.9.51 off hand kept ok")
end
do -- 0.9.51: an empty realm name at login finds the character's record instead of making "Name--GUID"
  local FA=ForeverArtisan
  local oR, oN, oG = GetRealmName, UnitName, UnitGUID
  GetRealmName=function() return "" end UnitName=function() return "Abigail" end UnitGUID=function() return "Player-1-03D5EC40" end
  local t={ ["Abigail-Realm 11-03D5EC40"]={ pole=6256 }, ["Abigail-Realm 11-0000AAAA"]={} }
  assert(FA.CharKey(t)=="Abigail-Realm 11-03D5EC40", "empty realm: same record: "..tostring(FA.CharKey(t)))
  assert(FA.CharKey({})=="Abigail--03D5EC40", "nothing known yet: the old key")
  GetRealmName=function() return "Realm 11" end
  assert(FA.CharKey(t)=="Abigail-Realm 11-03D5EC40", "realm known: unchanged")
  GetRealmName, UnitName, UnitGUID = oR, oN, oG
  print("0.9.51 empty realm key ok")
end
do -- 0.9.51: one switch per kind of tooltip line (/fa Tooltips tab); "Dropped by" can be turned off (Discord)
  local FA=ForeverArtisan
  -- earlier tests click every button on the panel (All off among them): start from defaults
  ForeverArtisanSettings.tips=nil; ForeverArtisanSettings.priceTips=nil; ForeverArtisanSettings.deTips=nil
  local cbs={}
  rawset(_G,"TooltipDataProcessor",{AddTooltipPostCall=function(kind,fn) if kind==0 then cbs[#cbs+1]=fn end end})
  rawset(_G,"Enum",{TooltipDataType={Item=0,Object=1,Unit=2}})
  fire("PLAYER_LOGIN")
  rawset(_G,"TooltipDataProcessor",nil); rawset(_G,"Enum",nil)
  local lines={}
  local tt=GameTooltip
  local function show(id, name)
    lines={}
    for _,k in ipairs({"faDropTip","faTailorDone","faHerbDone","faAidDone","faCookDone","faContactsDone","__faDE"}) do rawset(tt,k,nil) end
    rawset(tt,"AddLine",function(_,l) lines[#lines+1]=tostring(l) end)
    rawset(tt,"AddDoubleLine",function(_,l,r) lines[#lines+1]=tostring(l).." "..tostring(r) end)
    rawset(tt,"GetItem",function() return name, "|Hitem:"..id..":::|h["..name.."]|h" end)
    for _,fn in ipairs(cbs) do pcall(fn, tt, {id=id}) end
    return table.concat(lines,"\n")
  end
  assert(#cbs>=5, "tooltip hooks: "..#cbs)
  local before=show(12223,"Bat Wing")
  assert(before:find("Dropped by Mangy Duskbat"), "dropped by line shows: "..before)
  FA.SetTip("drop", false)
  local after=show(12223,"Bat Wing")
  assert(not after:find("Dropped by"), "dropped by off: "..after)
  assert(FA.TipOn("price") and FA.TipOn("sold"), "only that line is off")
  FA.SetTip("drop", true)
  assert(show(12223,"Bat Wing"):find("Dropped by"), "dropped by back on")
  -- the Tooltips tab: one row per kind, clicking one sets that switch
  FA.ShowPanel("tips")
  local pnl=_G.ForeverArtisanPanel
  local R=pnl.settingRows
  for _,k in ipairs(FA.TIP_KINDS) do assert(R["tip_"..k.key], "tooltips tab row "..k.key) end
  local c=R.tip_drop.check
  c.GetChecked=function() return false end; c.scripts.OnClick(c)
  assert(not FA.TipOn("drop") and ForeverArtisanSettings.tips.drop==false, "tab turns Dropped by off")
  c.GetChecked=function() return true end; c.scripts.OnClick(c)
  assert(FA.TipOn("drop") and not (ForeverArtisanSettings.tips and ForeverArtisanSettings.tips.drop==false), "tab turns it back on")
  -- profession lines: the tab's switch covers every profession; turning it on again also turns
  -- a window that was off back on; a window's own checkbox still works for that window alone
  local herb=loadedFrames["ForeverArtisan_Herbalism"].ns
  local hs=herb.DB().settings
  hs.tooltips=false
  FA.SetTip("gather", false)
  assert(not FA.TipOn("gather"), "gather off")
  FA.SetTip("gather", true)
  assert(hs.tooltips==true, "the tab's switch turns the herb window's checkbox back on")
  hs.tooltips=false
  FA.SetTip("gather", true, true)
  assert(hs.tooltips==false, "a single window turning on doesn't touch the others")
  hs.tooltips=true
  pnl:Hide()
  print("0.9.51 tooltip switches ok")
end
do -- 0.9.51: a profession linked in chat is someone else's: not read as yours (Discord bug report)
  local lw=loadedFrames["ForeverArtisan_Leatherworking"].ns
  local R={[3753]={name="Handstitched Leather Vest",out=5957,reag={{2318,3},{2320,1}}},
   [9195]={name="Dusky Leather Leggings",out=7373,reag={{4234,10},{2321,2}}}}
  local linked=true
  C_TradeSkillUI={GetAllRecipeIDs=function() local t={} for k in pairs(R) do t[#t+1]=k end return t end,
   GetRecipeInfo=function(id) local r=R[id] return {name=r.name,learned=true,maxTrivialLevel=200,relativeDifficulty=1} end,
   GetTradeSkillLineForRecipe=function() return 165,"Leatherworking",165 end,
   IsTradeSkillLinked=function() return linked end,
   GetProfessionInfoBySkillLineID=function() return {skillLevel=300,maxSkillLevel=300} end,
   GetRecipeSchematic=function(id) local r=R[id] local sl={} for _,g in ipairs(r.reag) do sl[#sl+1]={reagents={{itemID=g[1]}},quantityRequired=g[2]} end return {outputItemID=r.out,reagentSlotSchematics=sl,quantityMin=1} end}
  wipe(lw.CharRec().recipes)
  fire("TRADE_SKILL_SHOW")
  assert(next(lw.CharRec().recipes)==nil, "a linked window isn't read as yours")
  assert(ForeverArtisan.OthersTradeSkill(), "linked window seen")
  linked=false
  fire("TRADE_SKILL_SHOW")
  assert(lw.CharRec().recipes["Dusky Leather Leggings"], "your own window is read")
  wipe(lw.CharRec().recipes)
  C_TradeSkillUI=nil
  print("0.9.51 linked professions ok")
end
do -- 0.9.52: click a goals line for the nearest vendor (at the Auction House: search it), right-click removes it
  local FA=ForeverArtisan
  local T=FA.Track
  local oV, oS, oW = FA.VendorNPC, FA.SearchAH, FA.Vendors and FA.Vendors.waypoint
  local went, searched
  local npc={n="Kor'geld",s="The Drag",z="Orgrimmar",m=1454,x=55,y=50}
  FA.VendorNPC=function(id) if id==3713 then return npc end end
  FA.Vendors.waypoint=function(n) went=n end
  FA.SearchAH=function(name) if searched~=nil then searched=name return true end end
  local ln={id=3713,name="Soothing Spices",have=0,want=30}
  assert(T.Nearest(ln)==npc, "nearest vendor for a line")
  T.GoTo(ln)
  assert(went==npc, "click: waypoint to the nearest vendor")
  went=nil; searched=false
  T.GoTo(ln)
  assert(searched=="Soothing Spices" and went==nil, "at the Auction House: search it instead")
  searched=nil
  assert(T.Nearest({id=2447,name="Peacebloom"})==nil, "nobody sells it: no vendor")
  FA.VendorNPC, FA.SearchAH, FA.Vendors.waypoint = oV, oS, oW
  print("0.9.52 goals click for vendor ok")
end
do -- 0.9.52: Train lines on the goals list (Kerry: "add training to this list")
  local FA=ForeverArtisan
  local T=FA.Track
  T.UntrackAll("First Aid")
  local npc={n="Arnok",s="Valley of Spirits",z="Orgrimmar",m=1454,x=34,y=84,items={1,2,3}}
  local wool={name="Train Wool Bandage",need=1,have=0,train={at=80,who="Arnok",npc=npc,cost=250},price=250,source="Learn it at 80 from Arnok."}
  local heavy={name="Train Heavy Wool Bandage",need=1,have=0,train={at=115,who="Arnok",npc=npc},source="Learn it at 115."}
  local vial={id=3371,name="Empty Vial",need=5,have=0,source="x"}
  -- right-click a Train line: on screen, first in its group, "at 80", no bar count
  assert(T.Toggle("First Aid", wool)==true and T.TrainTracked("Train Wool Bandage"), "train line tracked")
  T.Toggle("First Aid", vial)
  local g
  for _,x in ipairs(T.Lines()) do if x.title=="First Aid shopping" then g=x end end
  assert(g and g.lines[1].train and g.lines[1].name=="Train Wool Bandage", "training comes first")
  local saved=ForeverArtisanSettings.track[FA.CharKey(ForeverArtisanSettings.track)].items["First Aid"]["train:Train Wool Bandage"]
  assert(saved.train.npc.n=="Arnok" and saved.train.npc.items==nil, "the trainer is saved, small")
  -- click: waypoint to the trainer
  local went local oW=FA.Vendors.waypoint
  FA.Vendors.waypoint=function(n) went=n end
  T.GoTo(g.lines[1])
  assert(went and went.n=="Arnok", "click a Train line: waypoint to the trainer")
  FA.Vendors.waypoint=oW
  -- learned: the plan stops listing it, so it drops off; Track all takes Train lines too
  T.Sync("First Aid", {heavy, vial})
  assert(not T.TrainTracked("Train Wool Bandage"), "learned: off the list")
  T.UntrackAll("First Aid")
  T.TrackAll("First Aid", {wool, heavy, vial})
  assert(T.TrainTracked("Train Wool Bandage") and T.TrainTracked("Train Heavy Wool Bandage") and T.IsTracked("First Aid", 3371), "track all includes training")
  -- the "Train now" line tracks every recipe on it, and again takes them off
  T.UntrackAll("First Aid")
  local rows=FA.TrainShopRows({wool, heavy}, 120)
  assert(rows[1].entry and rows[1].entry.group, "Train now line is trackable")
  T.Toggle("First Aid", rows[1].entry)
  assert(T.TrainTracked("Train Wool Bandage") and T.TrainTracked("Train Heavy Wool Bandage"), "Train now: both on")
  rows=FA.TrainShopRows({wool, heavy}, 120)
  assert(rows[1].left:find("ReadyCheck"), "check mark on a tracked Train line")
  T.Toggle("First Aid", rows[1].entry)
  assert(not T.TrainTracked("Train Wool Bandage"), "Train now again: off")
  -- right-click on screen removes a Train line
  T.Toggle("First Aid", wool)
  for _,x in ipairs(T.Lines()) do for _,l in ipairs(x.lines) do if l.train then T.RemoveLine(l) end end end
  assert(not T.TrainTracked("Train Wool Bandage"), "right-click removes a Train line")
  T.UntrackAll("First Aid")
  print("0.9.52 train lines on goals ok")
end
do -- 0.9.51: a trainer you only talked to (no list yet) keeps the built-in list's skills (Kerry, in
  -- Orgrimmar: FA sent him to Rhiannon Davis in Undercity because talking to Magar hid Magar's skills)
  local db=ForeverArtisanContactsDB
  local cns=loadedFrames["ForeverArtisan_Contacts"].ns
  local saved, sOff, oFac = db.entries, db.settings.seedsOff, UnitFactionGroup
  UnitFactionGroup=function() return "Horde" end
  db.entries={["service:3363"]={npcId=3363,name="Magar",title="Expert Tailor",kind="service",service="expert tailor",
    zone="Orgrimmar",subzone="The Drag",mapID=1454,x=63.5,y=50.3,lastSeen=time(),seenAt=time(),faction="Horde"}}
  db.settings.seedsOff=nil
  cns.OnContactsChanged()
  local magar
  for _,h in ipairs(ForeverArtisan.Vendors.hitsForLink(nil,"Journeyman Tailoring") or {}) do if h.npc.n=="Magar" then magar=h end end
  assert(magar, "talked-to Magar still teaches Journeyman Tailoring")
  local n=0 for _,c in ipairs(cns.Contacts()) do if c.n=="Magar" then n=n+1 end end
  assert(n==1, "one Magar, not two: "..n)
  db.entries, db.settings.seedsOff, UnitFactionGroup = saved, sOff, oFac
  cns.OnContactsChanged()
  print("0.9.51 talked-to trainer keeps skills ok")
end
do -- 0.9.51: the same item on two lists (Hot Spices for Cooking 25 and First Aid 30, 22 held): counted
  -- once, and each line says how many to buy in all (Kerry: "make it clear how many TOTAL I should buy")
  local T=ForeverArtisan.Track
  T.UntrackAll("Cooking"); T.UntrackAll("First Aid")
  local oc=COUNTS[2692]; COUNTS[2692]=22
  T.Toggle("Cooking", {id=2692,name="Hot Spices",need=25,have=22})
  T.Toggle("First Aid", {id=2692,name="Hot Spices",need=30,have=22})
  local got={}
  for _,g in ipairs(T.Lines()) do for _,l in ipairs(g.lines) do if l.id==2692 then got[l.shopProf]=l end end end
  local c,a=got["Cooking"],got["First Aid"]
  assert(c and a, "both lines show")
  assert(c.have==22 and a.have==0, "held once: Cooking 22 / 25, First Aid 0 / 30: "..c.have.." "..a.have)
  assert(c.shared.buy==33 and a.shared.buy==33 and c.shared.total==55, "buy 33 in all")
  T.Refresh()
  local shown for _,x in ipairs(fonts) do local tx=rawget(x,"_text") if type(tx)=="string" and tx:find("buy 33 in all",1,true) then shown=true end end
  assert(shown, "the line says buy 33 in all")
  -- Cooking's share is covered (26 held): its line stays, green, while First Aid still needs some,
  -- so the lines add up (Kerry: "1 / 30 (buy 29 in all)" with the Cooking line gone)
  COUNTS[2692]=26
  local realT=GetTime
  T.Lines()
  GetTime=function() return realT()+60 end
  got={}
  for _,g in ipairs(T.Lines()) do for _,l in ipairs(g.lines) do if l.id==2692 then got[l.shopProf]=l end end end
  GetTime=realT
  assert(got["Cooking"] and got["Cooking"].done and T.IsTracked("Cooking",2692), "done Cooking line stays while First Aid needs more")
  assert(got["First Aid"].have==1 and got["First Aid"].shared.buy==29, "First Aid 1 / 30, buy 29")
  T.UntrackAll("Cooking"); T.UntrackAll("First Aid"); COUNTS[2692]=oc
  print("0.9.51 shared items ok")
end
do -- 0.9.51: a steady plan: buying the materials for it doesn't reshuffle it (Kerry: "It said buy 30,
  -- I did, then it moved to 44. This looks really bad"). Only a clearly cheaper recipe (20%+ at market) moves it.
  local FA=ForeverArtisan
  local fa=loadedFrames["ForeverArtisan_FirstAid"].ns
  local c=fa.CharRec()
  local saved, savedPicks = c.recipes, c.planPicks
  c.recipes={
    ["Wool Bandage"]={name="Wool Bandage",learned=true,grayAt=400,itemId=3530,reagents={{id=2592,name="Wool Cloth",n=1}}},
    ["Healing Potion"]={name="Healing Potion",learned=true,grayAt=400,itemId=929,reagents={{id=3372,name="Leaded Vial",n=1},{id=2453,name="Bruiseweed",n=1},{id=2692,name="Hot Spices",n=1}}}}
  c.planPicks=nil
  local oIP=FA.ItemPrice
  local price={[2592]=100,[3372]=40,[2453]=40,[2692]=30} -- bandage 100c, potion 110c a craft
  FA.ItemPrice=function(id) return price[id] end
  local oc={} for _,id in ipairs({2592,3372,2453,2692}) do oc[id]=COUNTS[id]; COUNTS[id]=nil end
  local function count(target)
    local st,sh=fa.Plan(target)
    local n={} for _,x in ipairs(st) do n[x.r.name]=(n[x.r.name] or 0)+x.crafts end
    local need={} for _,e in ipairs(sh) do if e.id then need[e.id]=e.need end end
    return n, need
  end
  local skill=fa.Skill()
  assert(skill, "First Aid skill for the test")
  local n1,need1=count(skill+20)
  assert((n1["Wool Bandage"] or 0)>0 and not n1["Healing Potion"], "bandages are cheaper: all bandages")
  -- you buy 10 of each potion material (for something else): owning them made potions "free"
  for _,id in ipairs({3372,2453,2692}) do COUNTS[id]=10 end
  local n2,need2=count(skill+20)
  assert(not n2["Healing Potion"] and need2[2592]==need1[2592], "the plan didn't move: "..tostring(n2["Healing Potion"]))
  -- a real price drop (potion 50c, over 20% cheaper) still moves it
  price[3372],price[2453],price[2692]=20,15,15
  local n3=count(skill+20)
  assert((n3["Healing Potion"] or 0)>0, "clearly cheaper: the plan switches")
  FA.ItemPrice=oIP
  for id,v in pairs(oc) do COUNTS[id]=v end
  for _,id in ipairs({3372,2453,2692}) do COUNTS[id]=oc[id] end
  c.recipes, c.planPicks = saved, savedPicks
  print("0.9.51 steady plan ok")
end
do -- 0.9.52: one search box above the /fa panel's tabs (crafts, Auction House prices, recipes, vendors)
  local FA=ForeverArtisan
  local oName=C_Item and C_Item.GetItemNameByID
  local NAMES={[2589]="Linen Cloth",[2996]="Bolt of Linen Cloth",[765]="Silverleaf",[4306]="Silk Cloth"}
  local oCI=C_Item
  C_Item=setmetatable({GetItemNameByID=function(id) return NAMES[id] end},{__index=oCI or {}})
  FA.NotePrice(2589, 22); FA.NotePrice(2996, 52); FA.NotePrice(4306, 159)
  local groups=FA.SearchAll("linen")
  local by={} for _,g in ipairs(groups) do by[g.key]=g end
  assert(by.items, "Auction House prices group")
  local names={} for _,r in ipairs(by.items.rows) do names[#names+1]=r.item.name end
  assert(names[1]=="Linen Cloth" and names[2]=="Bolt of Linen Cloth", "closest names first: "..table.concat(names,", "))
  for _,n in ipairs(names) do assert(n:lower():find("linen"), "only matches: "..n) end
  assert(by.items.rows[1].right:find("22c"), "price on the row: "..by.items.rows[1].right)
  assert(#FA.SearchAll("l")==0, "one letter: nothing yet")
  -- recipes from your profession windows
  local rg for _,g in ipairs(FA.SearchAll("heavy linen")) do if g.key=="recipes" then rg=g end end
  assert(rg and rg.rows[1].recipe and rg.rows[1].recipe.prof.name, "recipes group: "..tostring(rg and rg.total))
  -- vendors and trainers from Trade Contacts: click for a waypoint
  local cg for _,g in ipairs(FA.SearchAll("banker bob")) do if g.key=="contacts" then cg=g end end
  if not cg then for _,g in ipairs(FA.SearchAll("magar")) do if g.key=="contacts" or g.key=="trainers" then cg=g end end end
  assert(cg and cg.rows[1].npc, "vendors and trainers group")
  -- a group caps at 6 rows with "N more", expanding shows them all
  for i=1,9 do NAMES[990000+i]="Linen Test "..i; FA.NotePrice(990000+i, 10+i) end
  local cap=FA.SearchAll("linen")[1]
  for _,g in ipairs(FA.SearchAll("linen")) do if g.key=="items" then cap=g end end
  assert(#cap.rows==6 and cap.more==cap.total-6, "six rows, then more")
  local all for _,g in ipairs(FA.SearchAll("linen",{items=true})) do if g.key=="items" then all=g end end
  assert(#all.rows==all.total and all.more==0, "expanded: all of them")
  -- the panel: typing shows the results over the tab, a tab click clears them, /fa find fills the box
  run("FOREVERARTISAN","find linen")
  local pnl=_G.ForeverArtisanPanel
  assert(pnl._shown, "/fa find opens the panel")
  local hit
  for _,f in ipairs(frames) do local d=rawget(f,"data") if type(d)=="table" and d.item and d.item.name=="Linen Cloth" and f._shown then hit=f end end
  assert(hit, "Linen Cloth row on screen")
  local searched
  local oS=FA.SearchAH FA.SearchAH=function(n) searched=n return true end
  hit.scripts.OnClick(hit,"LeftButton")
  assert(searched=="Linen Cloth", "at the Auction House: click searches it")
  FA.SearchAH=oS
  for _,b in ipairs(frames) do if b._text=="Market" and b.scripts.OnClick then b.scripts.OnClick(b) end end
  local visible=0 for _,f in ipairs(frames) do local d=rawget(f,"data") if type(d)=="table" and d.item and f._shown then visible=visible+1 end end
  assert(pnl.pages.market._shown, "a tab click brings the tab back")
  run("FOREVERARTISAN","find")
  pnl:Hide()
  for i=1,9 do NAMES[990000+i]=nil end
  C_Item=oCI
  print("0.9.52 search ok")
end
do -- 0.9.52/0.9.55: one Pop out puts the plan and the shopping list in the goals window (Kerry, Nov 22)
  local fa=loadedFrames["ForeverArtisan_FirstAid"].ns
  local FA=ForeverArtisan
  local T=FA.Track
  local oPlan=fa.Plan
  local to=40
  local bandage={name="Linen Bandage",itemId=1251,learned=true,reagents={{id=2589,n=1}}}
  fa.Plan=function() return {{r=bandage,from=1,to=to,crafts=45}}, {{id=2589,name="Linen Cloth",need=45,have=0,source="Cloth"}}, nil end
  if not _G.ForeverArtisanFirstAidFrame then pcall(fa.ToggleWindow) end
  local w=_G.ForeverArtisanFirstAidFrame
  if w and not w:IsShown() then pcall(fa.ToggleWindow) end
  fa.ShowTab("progress")
  local b=FA.PlanPop._buttons["First Aid"]
  assert(b and b._text=="Pop out", "Pop out button by Plan to skill")
  local st=ForeverArtisanSettings.track[FA.CharKey(ForeverArtisanSettings.track)]
  st.hidden, st.folded = true, true
  b.scripts.OnClick(b)
  assert(FA.PlanPop.IsOn("First Aid") and b._text=="Pop in", "popped out")
  assert(T.AllOn("First Aid") and st.hidden==nil and st.folded==nil, "the shopping list too, window shown and unfolded")
  local function groups() local g={} for _,x in ipairs(T.Lines()) do g[x.title]=x end return g end
  local g=groups()
  assert(g["First Aid plan"] and g["First Aid shopping"], "plan and shopping groups in the goals window")
  local pl
  for _,ln in ipairs(g["First Aid plan"].lines) do if ln.plan then pl=ln end end
  assert(pl and pl.plan.right:find("skill 1%-40") and pl.plan.tip and pl.plan.id==1251, "same row as the tab")
  local same
  for _,fr in ipairs(frames) do local d=rawget(fr,"data") if d==pl.plan then same=true end end
  assert(same, "the tab and the goals window show the same row")
  -- on screen: the plan row and the window wider for it
  T.Refresh()
  local gf=_G.ForeverArtisanGoalsFrame
  local onScreen
  for _,fr in ipairs(frames) do local ln=rawget(fr,"ln") if type(ln)=="table" and ln.plan==pl.plan and fr._shown then onScreen=fr end end
  assert(onScreen, "plan row on screen")
  -- training shows once: in the plan ("train at 80"), not again on the shopping list (Kerry: "Redundant?")
  st.items["First Aid"]=st.items["First Aid"] or {}
  -- 0.9.55: but a recipe trained only to make a material (no plan row of its own) stays (Kerry: "bolt of
  -- woolen cloth is not on the list?")
  pl.plan.train={at=80}
  st.items["First Aid"]["train:Train Linen Bandage"]={name="Train Linen Bandage",want=1,train={at=80}}
  st.items["First Aid"]["train:Train Bolt of Woolen Cloth"]={name="Train Bolt of Woolen Cloth",want=1,train={at=75}}
  local shown={}
  for _,x in ipairs(T.Lines()) do if x.title=="First Aid shopping" then for _,l in ipairs(x.lines) do if l.train then shown[l.name]=true end end end end
  assert(not shown["Train Linen Bandage"], "a plan row's training isn't repeated in shopping")
  assert(shown["Train Bolt of Woolen Cloth"], "training with no plan row stays in shopping")
  pl.plan.train=nil
  st.items["First Aid"]["train:Train Linen Bandage"]=nil
  st.items["First Aid"]["train:Train Bolt of Woolen Cloth"]=nil
  -- the plan sits right above its shopping list
  local order={} for _,x in ipairs(T.Lines()) do order[#order+1]=x.title end
  local ip, is
  for i,t in ipairs(order) do if t=="First Aid plan" then ip=i end if t=="First Aid shopping" then is=i end end
  assert(ip and is and ip+1==is, "plan right above shopping: "..table.concat(order,", "))
  -- a recipe still to train: clicking its plan row points to the trainer (Kerry, Nov 22)
  local npc={n="Arnok",s="Valley of Spirits",m=1454,x=38,y=86}
  pl.plan.train={at=50,who="Arnok",npc=npc}
  local wp
  local oW=FA.Vendors.waypoint; FA.Vendors.waypoint=function(n) wp=n end
  onScreen.scripts.OnClick(onScreen,"LeftButton")
  FA.Vendors.waypoint=oW
  assert(wp==npc, "waypoint to the trainer")
  pl.plan.train=nil
  -- window closed: a skill-up plans again and the goals window follows
  pcall(fa.ToggleWindow); assert(not w:IsShown(), "First Aid window closed")
  to=50
  fire("SKILL_LINES_CHANGED")
  FA.PlanPop.Replan()
  g=groups()
  pl=nil for _,ln in ipairs(g["First Aid plan"].lines) do if ln.plan then pl=ln end end
  assert(pl and pl.plan.right:find("skill 1%-50"), "follows the plan with the window closed")
  -- a heading folds its group
  local head
  for _,fr in ipairs(frames) do local ln=rawget(fr,"ln") if type(ln)=="table" and ln.head=="First Aid plan" and fr._shown then head=fr end end
  assert(head, "a plan heading")
  head.scripts.OnClick(head,"LeftButton")
  assert(st.foldG and st.foldG["First Aid plan"], "folded")
  head.scripts.OnClick(head,"LeftButton")
  assert(not (st.foldG and st.foldG["First Aid plan"]), "unfolded")
  -- right-click a plan row: both back in
  T.RemoveLine(pl)
  assert(not FA.PlanPop.IsOn("First Aid") and not T.AllOn("First Aid") and b._text=="Pop out", "popped back in")
  fa.Plan=oPlan
  print("0.9.55 plan and shopping pop-out ok")
end
do -- 0.9.52: one record per character, even when the realm name is empty all session (Kerry's Cooking plan, Nov 22)
  local FA=ForeverArtisan
  local oR, oN, oG = GetRealmName, UnitName, UnitGUID
  UnitName=function() return "Abigail" end UnitGUID=function() return "Player-1-03D5EC40" end
  -- his saves: the realm-less record is newer (skill 117, Smoked Sagefish learned), the other is old
  local function saves() return {
    ["Abigail--03D5EC40"]={ scanned=200, skill=117, recipes={ ["Smoked Sagefish"]={learned=true} }, planPicks={[117]="Smoked Sagefish"}, skillLog={{s=117}} },
    ["Abigail-Realm 11-03D5EC40"]={ scanned=100, skill=100, recipes={ ["Smoked Sagefish"]={learned=false}, ["Old Only"]={learned=true} }, gear={pole=1}, skillLog={{s=99},{s=100}} },
  } end
  GetRealmName=function() return "" end
  local t=saves()
  local k=FA.CharKey(t)
  assert(k=="Abigail-Realm 11-03D5EC40" and t["Abigail--03D5EC40"]==nil, "empty realm: merged into one record: "..k)
  local c=t[k]
  assert(c.skill==117 and c.recipes["Smoked Sagefish"].learned and c.planPicks[117]=="Smoked Sagefish", "the newer data wins")
  assert(c.recipes["Old Only"] and c.gear.pole==1, "what only the old one had is kept")
  assert(#c.skillLog==1 and c.skillLog[1].s==117, "logs aren't mixed")
  assert(FA.CharKey(t)==k, "same key every time")
  GetRealmName=function() return "Realm 11" end
  assert(FA.CharKey(t)==k, "realm back: same record")
  t=saves()
  assert(FA.CharKey(t)==k and t["Abigail--03D5EC40"]==nil and t[k].skill==117, "realm known: merged too")
  -- the goals list: no times saved; the full record keeps its items, the other fills in
  GetRealmName=function() return "" end
  t={ ["Abigail--03D5EC40"]={ items={}, pos={"LEFT"} }, ["Abigail-Realm 11-03D5EC40"]={ items={Cooking={[2692]={want=25}}}, all={Cooking=true} } }
  k=FA.CharKey(t)
  assert(t[k].items.Cooking[2692].want==25 and t[k].all.Cooking and t[k].pos[1]=="LEFT", "goals merged")
  -- a brand new character with no realm yet: a record of its own, merged once the realm shows
  t={}
  assert(FA.CharKey(t)=="Abigail--03D5EC40", "nothing known yet")
  t["Abigail--03D5EC40"]={ skill=5 }
  GetRealmName=function() return "Realm 11" end
  assert(FA.CharKey(t)==k and t[k].skill==5 and t["Abigail--03D5EC40"]==nil, "moved once the realm shows")
  GetRealmName, UnitName, UnitGUID = oR, oN, oG
  print("0.9.52 one record per character ok")
end
do -- 0.9.52: search headings and "N more" rows have no icon (Kerry, Nov 22: a "?" on every heading)
  run("FOREVERARTISAN","find linen")
  local head, item, more
  for _,f in ipairs(frames) do
    local l=rawget(f,"left")
    local txt=type(l)=="table" and rawget(l,"_text")
    if f._shown and txt and rawget(f,"icon") then
      if txt:find("Auction House prices",1,true) then head=f end
      if txt:find("more: click",1,true) then more=f end
      local d=rawget(f,"data") if type(d)=="table" and d.item then item=f end
    end
  end
  assert(head and head.icon._shown==false, "heading: no icon")
  assert(item and item.icon._shown==true, "item row: icon")
  if more then assert(more.icon._shown==false, "more row: no icon") end
  run("FOREVERARTISAN","find")
  _G.ForeverArtisanPanel:Hide()
  print("0.9.52 search headings ok")
end
do -- 0.9.52: a search row's name and detail never overlap (Kerry, Nov 22: vendor rows ran into the name)
  local rows={}
  for _,f in ipairs(frames) do
    local l,r=rawget(f,"left"),rawget(f,"right")
    if type(l)=="table" and type(r)=="table" and rawget(f,"icon") and f._w==428 then
      rows[#rows+1]=f
      for _,fs in ipairs({l,r}) do
        rawset(fs,"SetWidth",function(x,w) rawset(x,"_fw",w) end)
        rawset(fs,"GetStringWidth",function(x) local n=#((x._text or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""))*6 local fw=rawget(x,"_fw") if fw and fw>0 and fw<n then return fw end return n end)
      end
    end
  end
  assert(#rows>0, "search rows found")
  local oSA=ForeverArtisan.SearchAll
  ForeverArtisan.SearchAll=function() return {{ key="contacts", title="Vendors and trainers", total=1, more=0, rows={
    { id=5527, npc={n="x"}, left="Goblin Deviled Clams  Cooking 125", right="William Pickman, Gallows' End Tavern (met Nov 18)  3s" },
    { id=5527, left="Short", right="Valley of Strength  ·  visited, no list yet" } } }} end
  run("FOREVERARTISAN","find goblin deviled clams")
  ForeverArtisan.SearchAll=oSA
  local n=0
  for _,f in ipairs(rows) do
    if f._shown and rawget(f,"data") then
      n=n+1
      local lw=rawget(f.left,"_fw"); if not lw or lw==0 then lw=f.left:GetStringWidth() end
      local rw=rawget(f.right,"_fw"); if not rw or rw==0 then rw=f.right:GetStringWidth() end
      assert(lw+rw<=428-22-10, "fits: "..lw.."+"..rw.." "..tostring(f.left._text))
    end
  end
  assert(n>0, "rows checked")
  run("FOREVERARTISAN","find")
  _G.ForeverArtisanPanel:Hide()
  print("0.9.52 search rows fit ok")
end
do -- 0.9.52: recipes a trainer teaches get their own search group and say "learn at" (Kerry, Nov 22)
  local FA=ForeverArtisan
  local cns=loadedFrames["ForeverArtisan_Contacts"].ns
  local oSeeds=ForeverArtisanContactsDB.settings.seedsOff
  ForeverArtisanContactsDB.settings.seedsOff=nil; cns.OnContactsChanged()
  local rows=cns.SearchRows("goblin deviled clams")
  local tr for _,d in ipairs(rows) do if d.train then tr=d end end
  assert(tr and tr.left:find("learn at",1,true), "Contacts row says learn at: "..tostring(tr and tr.left))
  local groups={} for _,g in ipairs(FA.SearchAll("goblin deviled clams")) do groups[g.key]=g end
  assert(groups.trainers and groups.trainers.title=="Learn from a trainer", "a trainer group")
  for _,d in ipairs(groups.trainers.rows) do assert(d.teach and not d.item, "trainer rows don't search the AH") end
  assert(not groups.contacts or not groups.contacts.rows[1] or not groups.contacts.rows[1].teach, "vendors group has no training")
  -- a trainer found by name goes there too; a vendor stays under Vendors
  local oCS=FA.ContactsSearch
  FA.ContactsSearch=function() return { { npc={n="Zamja",k="trainer"}, trainer=true, left="Zamja" }, { npc={n="Shimra"}, id=6256, left="Fishing Pole" } } end
  groups={} for _,g in ipairs(FA.SearchAll("zz")) do groups[g.key]=g end
  assert(groups.trainers.rows[1].left=="Zamja" and groups.contacts.rows[1].left=="Fishing Pole", "trainer vs vendor")
  FA.ContactsSearch=oCS
  ForeverArtisanContactsDB.settings.seedsOff=oSeeds; cns.OnContactsChanged()
  print("0.9.52 trainer group ok")
end
do -- 0.9.52: nearest trainer for a rank counts both spellings; Cooking and First Aid get a next-rank Waypoint
  local FA=ForeverArtisan
  local V=FA.Vendors
  local oH, oS, oSel, oNT = V.hitsForLink, V.sortHits, V.sellers, V.nearestTrainer
  local rhiannon={ n="Rhiannon Davis", s="Magic Quarter", z="Undercity", m=1458, x=70, y=30, key="trainer:11049" }
  local magar={ n="Magar", s="The Drag", z="Orgrimmar", m=1454, x=63, y=50, key="trainer:3363", seed=true }
  local dist={ ["Rhiannon Davis"]=9000, Magar=10 }
  V.hitsForLink=function(_, key)
    if key=="Tailoring (Journeyman)" then return {{ npc=rhiannon }} end
    if key=="Journeyman Tailoring" then return {{ npc=magar }, { npc=rhiannon }} end
    return {}
  end
  V.sortHits=function(h) table.sort(h, function(a,b) return dist[a.npc.n] < dist[b.npc.n] end) return h end
  local tns=loadedFrames["ForeverArtisan_Tailoring"].ns
  local where, _, npc = tns.TrainerFor("Journeyman")
  assert(npc==magar and where=="Magar, The Drag", "standing on The Drag: Magar, not Rhiannon: "..tostring(where))
  -- Cooking: a book at 150, a quest at 225, a trainer at 75
  local wulan={ n="Wulan", s="Shadowprey Village", z="Desolace", m=1443, x=26, y=69 }
  V.sellers=function(id) if id==16072 then return {{ npc=wulan }} end return {} end
  local cns=loadedFrames["ForeverArtisan_Cooking"].ns
  local n, label = FA.NextRankNPC(cns.NEXT_RANK, 150)
  assert(n==wulan and label=="Buy Expert Cookbook", "Expert: the cookbook seller")
  local oQ=FA.QDB.Npc FA.QDB.Npc=function() return nil end
  n, label = FA.NextRankNPC(cns.NEXT_RANK, 225)
  assert(n and n.n=="Dirge Quikcleave" and n.m and label=="Quest for Artisan", "Artisan: the quest giver")
  FA.QDB.Npc=oQ
  V.nearestTrainer=function(p) return p=="Cooking" and { n="Zamja", s="The Drag", m=1454, x=57, y=53 } or nil end
  local oTr=V.trainers
  V.trainers=nil
  n, label = FA.NextRankNPC(cns.NEXT_RANK, 75)
  assert(n and n.n=="Zamja" and label=="Train Journeyman", "Journeyman: the nearest trainer")
  -- 0.9.56: the nearest one who can teach it (no Junior trainer, no rank title at or below it)
  V.trainers=function(p) if p=="Mining" then return {
    { npc={ n="Brom Killian", t="Junior Mining Trainer", s="Undercity", m=1458, x=56, y=36 } },
    { npc={ n="Brek Stonehoof", t="Mining Trainer", s="Thunder Bluff", m=1456, x=34, y=58 } } } end return {} end
  n = FA.NextRankNPC({ prof="Mining" }, 75)
  assert(n and n.n=="Brek Stonehoof", "Mining: not the Junior trainer: "..tostring(n and n.n))
  V.trainers=function() return {{ npc={ n="Only Junior", t="Junior Mining Trainer", m=1, x=1, y=1 } }} end
  assert(FA.NextRankNPC({ prof="Mining" }, 75)==nil, "only a Junior trainer: nobody")
  assert(FA.TrainerCanTeach({ t="Journeyman Leatherworker" }, "Journeyman")==false and FA.TrainerCanTeach({ t="Expert Leatherworker" }, "Journeyman")
    and FA.TrainerCanTeach({ t="Apprentice Herbalist" }, "Artisan") and FA.TrainerCanTeach({ t="Expert Tailor" }, "Expert")==false, "title rules")
  V.trainers=oTr
  local fns=loadedFrames["ForeverArtisan_FirstAid"].ns
  V.sellers=function(id) if id==16084 then return {{ npc={ n="Balai Lok'Wein", m=1445, x=36, y=30 } }} end return {} end
  n, label = FA.NextRankNPC(fns.NEXT_RANK, 150)
  assert(n and n.n=="Balai Lok'Wein" and label:find("Expert First Aid",1,true), "First Aid: the book seller")
  -- gathering: the nearest trainer for the next rank
  V.hitsForLink=function(_, key) if key=="Journeyman Herbalism" then return {{ npc=magar }} end return {} end
  n, label = FA.NextRankNPC({ prof="Herbalism" }, 75)
  assert(n==magar and label=="Train Journeyman", "gathering: trainer")
  V.hitsForLink, V.sortHits, V.sellers, V.nearestTrainer = oH, oS, oSel, oNT
  print("0.9.52 next rank everywhere ok")
end
do -- 0.9.52: the Modules tab is tall enough for everything under the search box (Kerry, Nov 22: text ran together at the bottom)
  if not _G.ForeverArtisanPanel then run("FOREVERARTISAN","") end
  local pnl=_G.ForeverArtisanPanel
  rawset(pnl,"SetHeight",function(x,h) rawset(x,"_hh",h) end)
  pnl.scripts.OnShow(pnl)
  local need=pnl.needH
  assert(need and need>=86+300 and rawget(pnl,"_hh")>=need, "panel fits its content: "..tostring(rawget(pnl,"_hh")).." / "..tostring(need))
  rawset(pnl,"SetHeight",nil)
  pnl:Hide()
  print("0.9.52 modules tab height ok")
end
do -- 0.9.52: your other characters on the Modules tab (Kerry, Nov 22: "confusing when switching between alts")
  local FA=ForeverArtisan
  local chars=ForeverArtisanSettings.account.chars
  local mine=FA.MyCharKey()
  chars["Boom-Realm-003E018A"]={ name="Boom", fullName="Boom Dynamite", className="Mage", level=23, seen=1795000000,
    trades={ cooking=114, skinning=145, ["first aid"]=62, fishing=161, alchemy=88 } }
  chars["Medz-Realm-013E7C9B"]={ name="Medz", className="Priest", level=3, trades={} }
  local rows=FA.AltRows()
  local keys={} for _,r in ipairs(rows) do keys[r.key]=r end
  assert(not keys[mine], "not this character")
  assert(rows[1].key=="Boom-Realm-003E018A", "highest level first")
  local plain=rows[1].line:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
  assert(plain=="Fishing 161  ·  Skinning 145  ·  Cooking 114  ·  Alchemy 88  ·  First Aid 62", "best skill first, names: "..plain)
  assert(keys["Medz-Realm-013E7C9B"].line:find("no professions yet",1,true), "none yet")
  -- on the panel: a profession only an alt knows moves to "Learned on your other characters", with who
  if not _G.ForeverArtisanPanel then run("FOREVERARTISAN","") end
  local pnl=_G.ForeverArtisanPanel
  pnl.scripts.OnShow(pnl)
  local alchRow, skinRow, none
  for _,f in ipairs(frames) do
    local m=rawget(f,"m")
    if type(m)=="table" and f._shown and m.title=="Alchemy" then alchRow=f end
    if type(m)=="table" and f._shown and m.title=="Skinning" then skinRow=f end
    if type(m)=="table" and f._shown and m.group==3 then none=f end
  end
  assert(alchRow and alchRow.m.group==2 and alchRow.title._text:find("Boom 88",1,true), "Alchemy: Boom 88: "..tostring(alchRow and alchRow.title._text))
  assert(skinRow and skinRow.m.group==1, "a trade you know stays under Your trades")
  assert(none, "the rest: not learned on any character")
  assert(pnl.headings[2]._shown and pnl.headings[2]._text:find("other characters",1,true), "the group heading")
  FA.ForgetCharacter("Medz-Realm-013E7C9B")
  assert(chars["Medz-Realm-013E7C9B"]==nil, "forget removes it")
  FA.ForgetCharacter(mine)
  assert(chars[mine], "can't remove yourself")
  chars["Boom-Realm-003E018A"]=nil
  pnl:Hide()
  print("0.9.52 other characters ok")
end
do -- 0.9.52: the Cast marker tab pops out into a see-through window (Kerry, Nov 22, at the Extravaganza)
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local S=fns.DB().settings
  S.castPop=nil
  fns.CastPopSet(true)
  local w=_G.ForeverArtisanCastMarkerFrame
  assert(w and w._shown and fns.CastPopOn(), "pops out")
  assert(w.stat._text==fns.MarkerLine(), "same marker line as the tab")
  -- the same controls: Set calibrates fresh, Add cast adds, Snap camera snaps, Show toggles the marker
  local called={}
  local oC, oS, oU = fns.CalibrateMarker, fns.SnapCamera, fns.UpdateMarker
  fns.CalibrateMarker=function(add) called[#called+1]=add and "add" or "set" end
  fns.SnapCamera=function() called[#called+1]="snap" end
  fns.UpdateMarker=function() end
  for _,b in ipairs(frames) do
    if rawget(b,"_parent")==w and b.scripts.OnClick and ({Set=1,["Add cast"]=1,["Snap camera"]=1})[b._text or ""] then b.scripts.OnClick(b) end
  end
  table.sort(called)
  assert(table.concat(called,",")=="add,set,snap", "buttons do the same thing: "..table.concat(called,","))
  rawset(w.show,"GetChecked",function() return true end); w.show.scripts.OnClick(w.show)
  assert(S.showMarker==true, "Show box")
  fns.CalibrateMarker, fns.SnapCamera, fns.UpdateMarker = oC, oS, oU
  assert(not rawget(w,"derby"), "no derby clock in the pop-out (the game announces it)")
  w.close.scripts.OnClick(w.close)
  assert(not w._shown and not fns.CastPopOn(), "x puts it back")
  print("0.9.52 cast marker pop-out ok")
end
do -- 0.9.52: the Fishing skill bar pops out too (Kerry, Nov 22)
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local S=fns.DB().settings
  S.skillPop=nil
  fns.SkillPopSet(true)
  local w=_G.ForeverArtisanFishingSkillFrame
  assert(w and w._shown and fns.SkillPopOn(), "pops out")
  local sb=fns.SkillBlock()
  assert(w.title._text:find(sb.big,1,true) and w.lines[1]._text==sb.s1 and w.lines[2]._text==sb.s2 and w.lines[3]._text==sb.s3, "short forms of the tab's lines")
  -- short enough for the small window (Kerry: "about 2.0 catches per..." was cut off)
  for k=1,3 do
    local plain=(w.lines[k]._text or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    assert(#plain<=48, "line "..k.." fits: "..plain)
  end
  w.close.scripts.OnClick(w.close)
  assert(not w._shown and not fns.SkillPopOn(), "x puts it back")
  print("0.9.52 skill bar pop-out ok")
end
do -- 0.9.52: gathering skill bars pop out too (Kerry, Nov 22: "let's do gathering as well")
  for _,m in ipairs({"Herbalism","Mining","Skinning"}) do
    local ns_=loadedFrames["ForeverArtisan_"..m].ns
    local pop=ns_.SkillPop
    assert(pop, m..": has a pop-out")
    ns_.DB().settings.skillPop=nil
    pop.Set(true)
    local w=_G["ForeverArtisan"..m.."SkillFrame"]
    assert(w and w._shown and pop.On(), m..": pops out")
    assert(w.title._text:find(m,1,true), m..": title")
    assert((w.lines[1]._text or "")~="" and (w.lines[2]._text or "")~="", m..": session and pace lines")
    w.close.scripts.OnClick(w.close)
    assert(not w._shown and not pop.On(), m..": x puts it back")
  end
  print("0.9.52 gathering pop-outs ok")
end
do -- 0.9.52: no fishing derby section on the Cast marker tab (Kerry, Nov 22: the game announces it)
  for _,fs in ipairs(fonts) do
    local t=rawget(fs,"_text")
    assert(not (type(t)=="string" and (t:find("Fishing derby",1,true) or t:find("This derby",1,true))), "no derby section: "..tostring(t))
  end
  print("0.9.52 no derby section ok")
end
do -- 0.9.52: the lure bar sits inside the popped-out Fishing skill window (Kerry, Nov 22)
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local hud=_G.ForeverArtisanFishingHUD
  assert(hud, "lure bar built")
  hud:Show()
  fns.DB().settings.skillPop=nil
  fns.SkillPopSet(true)
  local w=_G.ForeverArtisanFishingSkillFrame
  assert(hud.docked and w._shown, "docked in the window")
  assert(not hud.cap._shown, "its skill line hides (the window has it)")
  fns.SkillPopSet(false)
  assert(not hud.docked and hud.cap._shown, "back on its own when the window closes")
  -- not shown (no pole): the window doesn't make room for it
  hud:Hide(); fns.SkillPopSet(true)
  assert(not hud.docked, "hidden lure bar: not docked")
  fns.SkillPopSet(false)
  print("0.9.52 lure bar in the skill window ok")
end
do -- 0.9.52: a small FA badge on the on-screen windows (Kerry, Nov 22)
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  fns.SkillPopSet(true); fns.CastPopSet(true)
  local hns=loadedFrames["ForeverArtisan_Herbalism"].ns
  hns.SkillPop.Set(true)
  for _,n in ipairs({"ForeverArtisanFishingSkillFrame","ForeverArtisanCastMarkerFrame","ForeverArtisanHerbalismSkillFrame"}) do
    local w=_G[n]
    assert(w and rawget(w,"badge") and w.badge.tex, n..": FA badge")
  end
  fns.SkillPopSet(false); fns.CastPopSet(false); hns.SkillPop.Set(false)
  print("0.9.52 FA badge ok")
end
do -- 0.9.53: a search with no results says what the box covers (Kerry, Nov 22: "darthalia" found nothing)
  run("FOREVERARTISAN","find zzqqdarthalia")
  local e
  for _,fs in ipairs(fonts) do local t=rawget(fs,"_text") if type(t)=="string" and t:find("Nothing found for",1,true) then e=t end end
  assert(e and e:find("Quest givers",1,true), "says quest givers aren't in it: "..tostring(e))
  run("FOREVERARTISAN","find")
  _G.ForeverArtisanPanel:Hide()
  print("0.9.53 empty search message ok")
end
do -- 0.9.54: the Fishing alert boxes turn back on (Discord report: once off they stayed off)
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local S=fns.DB().settings
  -- find each box by the label text drawn on it
  local function box(label)
    for _,f in ipairs(frames) do if rawget(f,"label")==label and f.scripts.OnClick then return f end end
  end
  for _,label in ipairs({"Alerts: pools, rare catches, getaways","Alert sound"}) do
    local c=box(label)
    assert(c, "found the box: "..label)
    do
      rawset(c,"GetChecked",function() return false end); c.scripts.OnClick(c)
      rawset(c,"GetChecked",function() return true end); c.scripts.OnClick(c)
    end
  end
  assert(S.alerts ~= false and S.alertSound ~= false, "both back on after off then on")
  print("0.9.54 fishing alert boxes ok")
end
do -- 0.9.55: /fa goals reset unfolds the list too (Kerry, Nov 22: folded under the portrait, it looked gone)
  local key=ForeverArtisan.CharKey(ForeverArtisanSettings.track)
  local t=ForeverArtisanSettings.track[key]
  t.folded=true; t.pos={"TOPLEFT","TOPLEFT",7,-7}
  run("FOREVERARTISAN","goals reset")
  assert(t.folded==nil and t.pos==nil, "reset: first spot, unfolded")
  print("0.9.55 goals reset unfolds ok")
end
do -- 0.9.55: training lines on the goals list in the order you'll learn them (Kerry, Nov 22)
  local T=ForeverArtisan.Track
  local key=ForeverArtisan.CharKey(ForeverArtisanSettings.track)
  local st=ForeverArtisanSettings.track[key]
  st.items["Testcraft"]={ ["train:Azure Silk Hood"]={name="Azure Silk Hood",want=1,train={at=120}}, ["train:Woolen Cape"]={name="Woolen Cape",want=1,train={at=55}}, ["train:Bolt of Silk Cloth"]={name="Bolt of Silk Cloth",want=1,train={at=100}} }
  local order={}
  for _,g in ipairs(T.Lines()) do if g.title=="Testcraft shopping" then for _,l in ipairs(g.lines) do order[#order+1]=l.name end end end
  assert(table.concat(order,",")=="Woolen Cape,Bolt of Silk Cloth,Azure Silk Hood", "by skill: "..table.concat(order,","))
  st.items["Testcraft"]=nil
  print("0.9.55 training order ok")
end
do -- 0.9.55: gathered items go under the gathering profession only when you have it; crafted ones stay off
  local FA=ForeverArtisan
  local T=FA.Track
  local key=FA.CharKey(ForeverArtisanSettings.track)
  local st=ForeverArtisanSettings.track[key]
  local sns=loadedFrames["ForeverArtisan_Skinning"].ns
  local knowsNow=true
  T._gatheredBy=function(id) if id==4234 then return "Skinning" end end
  T.Goals("Skinning", function() return {} end, function() return knowsNow end, sns.RemoveGoal)
  st.items["Testcraft"]={ [4234]={name="Heavy Leather",want=40} }
  local function where()
    for _,g in ipairs(T.Lines()) do for _,l in ipairs(g.lines) do if l.id==4234 then return g.title end end end
  end
  local w1=where()
  knowsNow=false
  local w2=where()
  T._gatheredBy=nil
  T.Goals("Skinning", sns.GoalRows, sns.Knows, sns.RemoveGoal)
  assert(w1=="Skinning", "with Skinning: under Skinning, was "..tostring(w1))
  assert(w2=="Testcraft shopping", "no Skinning: under shopping, was "..tostring(w2))
  -- Track all leaves out what the plan makes itself
  st.items["Testcraft"]=nil; st.all["Testcraft"]=nil
  T.TrackAll("Testcraft", { {id=4305,name="Bolt of Silk Cloth",need=100,have=0,craft=89}, {id=4306,name="Silk Cloth",need=400,have=0} })
  assert(st.items["Testcraft"][4306] and not st.items["Testcraft"][4305], "cloth on the list, bolts made by the plan off")
  T.Sync("Testcraft", { {id=4305,name="Bolt of Silk Cloth",need=100,have=0,craft=89}, {id=4306,name="Silk Cloth",need=400,have=0} })
  assert(not st.items["Testcraft"][4305], "sync doesn't bring them back")
  st.items["Testcraft"]=nil; st.all["Testcraft"]=nil
  print("0.9.55 gathering group and crafted items ok")
end
do -- 0.9.55: AH or make, one line on screen: "Bolt of Silk Cloth 2 / 100 (AH or make: 392 Silk Cloth)"
  local FA=ForeverArtisan
  local T=FA.Track
  local st=ForeverArtisanSettings.track[FA.CharKey(ForeverArtisanSettings.track)]
  local alt={makes=1,from={{id=4306,name="Silk Cloth",n=4}}}
  T.TrackAll("Testcraft", { {id=4305,name="Bolt of Silk Cloth",need=100,have=0,alt=alt}, {id=4306,name="Silk Cloth",need=44,have=0} })
  assert(st.items["Testcraft"][4305] and st.items["Testcraft"][4305].alt, "the bolt line is tracked, with its make option")
  counts[4306]=52 -- 44 for the Silk Cloth line, 8 spare = 2 bolts
  local ln
  for _,g in ipairs(T.Lines()) do for _,l in ipairs(g.lines) do if l.id==4305 then ln=l end end end
  counts[4306]=nil
  assert(ln and ln.have==2, "spare cloth counts toward the bolts: "..tostring(ln and ln.have))
  assert(ln.note=="AH or make: 392 Silk Cloth", tostring(ln.note))
  st.items["Testcraft"]=nil; st.all["Testcraft"]=nil
  print("0.9.55 AH or make ok")
end
do -- 0.9.55: a recipe trained just now counts as learned before the profession window opens (Kerry, Nov 22)
  local FA=ForeverArtisan
  local tl=loadedFrames["ForeverArtisan_Tailoring"].ns
  local recs=tl.CharRec().recipes
  recs["Bolt of Woolen Cloth"]={name="Bolt of Woolen Cloth",id=2964,learned=false,itemId=2997,reagents={{id=2592,n=3}}}
  local msg=("You have learned how to create a new item: %s."):format("Bolt of Woolen Cloth")
  assert(msg:match(FA._LearnPattern())=="Bolt of Woolen Cloth", "chat line read: "..FA._LearnPattern())
  fire("CHAT_MSG_SYSTEM", msg)
  assert(recs["Bolt of Woolen Cloth"].learned==true, "learned from the chat line")
  recs["Bolt of Woolen Cloth"].learned=false
  fire("NEW_RECIPE_LEARNED", 2964)
  assert(recs["Bolt of Woolen Cloth"].learned==true, "learned from the event")
  assert(not FA.RecipeLearned("No Such Recipe"), "someone else's recipe: nothing changes")
  recs["Bolt of Woolen Cloth"]=nil
  print("0.9.55 learned at the trainer ok")
end
do -- 0.9.55: hovering Strange Dust says how many Motes the plan needs, since Dust to Motes can't be undone
  local en=loadedFrames["ForeverArtisan_Enchanting"].ns
  local recs=en.CharRec().recipes
  local keep={} for k,v in pairs(recs) do keep[k]=v end
  for k in pairs(recs) do recs[k]=nil end
  recs["Dust to Motes"]={name="Dust to Motes",learned=true,itemId=247786,makes=3,reagents={{id=10940,name="Strange Dust",n=1}}}
  recs["Enchant Bracer - Inferior Stamina"]={name="Enchant Bracer - Inferior Stamina",learned=true,reagents={{id=247786,name="Mote of Magic",n=1}}}
  recs["Enchant Chest - Inferior Stamina"]={name="Enchant Chest - Inferior Stamina",learned=true,reagents={{id=10940,name="Strange Dust",n=1}}}
  en._IndexUses()
  local oP, oI = GetProfessions, GetProfessionInfo
  GetProfessions=function() return 11 end
  GetProfessionInfo=function(i) return "Enchanting",1,15,75,0,0,333,0 end
  local function tipFor(id)
    local lines={}
    local tt={GetItem=function() return "Strange Dust","|cffffffff|Hitem:"..id.."::|h[x]|h|r" end, AddLine=function(_,a) lines[#lines+1]=tostring(a) end,
      AddDoubleLine=function(_,a,b) lines[#lines+1]=tostring(a).." "..tostring(b) end, Show=function() end, HookScript=function() end}
    en._ItemTip(tt) return table.concat(lines,"\n")
  end
  en.lastShop={ {id=247786,name="Mote of Magic",need=20,have=2} }
  local t=tipFor(10940)
  assert(t:find("can't be undone",1,true) and t:find("needs 18 more Mote of Magic (6 of these)",1,true), "how many: "..t)
  en.lastShop={}
  t=tipFor(10940)
  assert(t:find("needs no Mote of Magic right now",1,true), "none needed: "..t)
  en.lastShop=nil
  GetProfessions, GetProfessionInfo = oP, oI
  for k in pairs(recs) do recs[k]=nil end
  for k,v in pairs(keep) do recs[k]=v end
  en._IndexUses()
  print("0.9.55 dust to motes hint ok")
end
do -- 0.9.55: a recipe item lists your other characters: who knows it, who can learn it, who needs more skill
  -- (CurseForge request, Nov 23)
  local FA=ForeverArtisan
  local tl=loadedFrames["ForeverArtisan_Tailoring"].ns
  local db=tl.DB()
  local acct=ForeverArtisanSettings.account.chars
  local saveChars, saveAcct = {}, {}
  for k,v in pairs(db.chars) do saveChars[k]=v end
  for k,v in pairs(acct) do saveAcct[k]=v end
  local mine=FA.CharKey(db.chars)
  db.chars["Alta-R-1"]={ recipes={ ["Azure Silk Hood"]={name="Azure Silk Hood",learned=true} }, skill=160 }
  db.chars["Altb-R-2"]={ recipes={ ["Linen Bag"]={name="Linen Bag",learned=true} }, skill=150 }
  db.chars["Altc-R-3"]={ recipes={ ["Linen Bag"]={name="Linen Bag",learned=true} }, skill=120 }
  db.chars["Altd-R-4"]={ recipes={} }
  acct["Alta-R-1"]={name="Alta",trades={tailoring=160}}
  acct["Altb-R-2"]={name="Altb",trades={tailoring=150}}
  acct["Altc-R-3"]={name="Altc",trades={tailoring=120}}
  acct["Altd-R-4"]={name="Altd",trades={tailoring=90}}
  acct["Alte-R-5"]={name="Alte",trades={mining=100}}
  db.chars["Gone-R-9"]={ recipes={ ["Azure Silk Hood"]={name="Azure Silk Hood",learned=true} }, skill=200 }
  _G.FATestRTextLeft2={GetText=function() return "Requires Tailoring (145)" end}
  local function tip(itemName)
    local lines={}
    local tt={GetName=function() return "FATestR" end, NumLines=function() return 3 end,
      GetItem=function() return itemName,"|cffffffff|Hitem:7089::|h[x]|h|r" end,
      AddLine=function(_,a) lines[#lines+1]=tostring(a) end, AddDoubleLine=function(_,a,b) lines[#lines+1]=tostring(a).." "..tostring(b) end,
      Show=function() end, HookScript=function() end}
    tl._ItemTip(tt) return table.concat(lines,"\n")
  end
  local t=tip("Pattern: Azure Silk Hood")
  print("RECIPE WHO", t)
  assert(t:find("Alta  |cff40ff40knows it",1,true), "knows it: "..t)
  assert(t:find("Altb  |cffffff00can learn it (150)",1,true), "can learn: "..t)
  assert(t:find("Altc  ",1,true) and t:find("needs 145 (has 120)",1,true), "needs more: "..t)
  assert(t:find("Altd  ",1,true) and t:find("hasn't opened Tailoring yet",1,true), "no data yet: "..t)
  assert(not t:find("Alte",1,true), "no Tailoring: not listed")
  assert(not t:find("Gone",1,true), "removed from your list (or never on it): not listed")
  local a1=t:find("Alta",1,true) local b1=t:find("Altb",1,true) local c1=t:find("Altc",1,true)
  assert(a1<b1 and b1<c1, "knows, then can learn, then needs")
  -- not a Tailoring pattern (a Leatherworking one): Tailoring says nothing
  _G.FATestRTextLeft2={GetText=function() return "Requires Leatherworking (100)" end}
  assert(tip("Pattern: Some Leather Thing")=="", "another profession's pattern: nothing from Tailoring")
  -- 0.9.57: at a vendor the tooltip may not hand over the item; the merchant hook passes its link
  _G.FATestRTextLeft2={GetText=function() return "Requires Tailoring (145)" end}
  do
    local lines={}
    local tt={GetName=function() return "FATestR" end, NumLines=function() return 3 end,
      GetItem=function() return nil, nil end,
      AddLine=function(_,a) lines[#lines+1]=tostring(a) end, AddDoubleLine=function(_,a,b) lines[#lines+1]=tostring(a).." "..tostring(b) end,
      Show=function() end, HookScript=function() end}
    tl._ItemTip(tt, "|cffffffff|Hitem:7089::|h[Pattern: Azure Silk Hood]|h|r")
    local v=table.concat(lines,"\n")
    assert(v:find("Alta  |cff40ff40knows it",1,true), "vendor tooltip: alts listed: "..v)
    local again=#lines
    tl._ItemTip(tt, "|cffffffff|Hitem:7089::|h[Pattern: Azure Silk Hood]|h|r")
    assert(#lines==again, "once per tooltip, not twice")
  end
  _G.FATestRTextLeft2=nil
  for k in pairs(db.chars) do db.chars[k]=nil end for k,v in pairs(saveChars) do db.chars[k]=v end
  for k in pairs(acct) do acct[k]=nil end for k,v in pairs(saveAcct) do acct[k]=v end
  print("0.9.55 recipe who ok")
end
do -- 0.9.55: a recipe sold for Merchant's Favor says so (Kerry, Nov 25: the smoothie recipes)
  local FA=ForeverArtisan
  local cns=loadedFrames["ForeverArtisan_Contacts"].ns
  ForeverArtisanContactsDB.entries["vendor:990777"]={kind="vendor",npcId=990777,name="Testchef",title="Chef",zone="The Barrens",mapID=1413,x=50,y=30,
    items={ {name="Recipe: Mrrggl Smrrthle",itemId=249887,priceCopper=0,cost={{item="Merchant's Favor",amount=30}},requires={"Requires Cooking (125)"}} }}
  cns.OnContactsChanged()
  local lines=FA.RecipeWhere("Mrrggl Smrrthle",{"Recipe: "})
  local t=table.concat(lines,"\n")
  assert(t:find("Sold by: Testchef",1,true) and t:find("30 Merchant's Favor",1,true), "favor price shown: "..t)
  assert(cns.Money({p=0,cur="30 Merchant's Favor"})=="30 Merchant's Favor", "not 'free'")
  ForeverArtisanContactsDB.entries["vendor:990777"]=nil
  cns.OnContactsChanged()
  print("0.9.55 favor price ok")
end
do -- 0.9.55: a secret tooltip line or name in a dungeon is skipped, not an error (bug report Nov 25, Wailing Caverns)
  local cns=loadedFrames["ForeverArtisan_Contacts"].ns
  local SECRET=setmetatable({},{__tostring=function() return "<secret>" end,
    __index=function() error("attempt to index local 't' (a secret string value)") end})
  local old=issecretvalue
  issecretvalue=function(v) return v==SECRET end
  local oE, oN, oG, oL, oR = UnitExists, UnitName, UnitGUID, UnitLevel, UnitReaction
  UnitExists=function() return true end
  UnitGUID=function() return nil end
  UnitLevel=function() return 25 end
  UnitReaction=function() return 5 end
  local tip=cns._scanTip
  rawset(tip,"NumLines",function() return 2 end)
  _G.ForeverArtisanContactsScanTipTextLeft2={GetText=function() return SECRET end}
  UnitName=function() return "Disciple of Naralex" end
  local ok,n=pcall(cns._npcInfo,"target")
  assert(ok, "secret tooltip line: no error: "..tostring(n))
  assert(n and n.name=="Disciple of Naralex" and n.title==nil, "still read, just no title")
  UnitName=function() return SECRET end
  ok,n=pcall(cns._npcInfo,"target")
  assert(ok and n==nil, "secret name: skipped")
  _G.ForeverArtisanContactsScanTipTextLeft2=nil
  rawset(tip,"NumLines",nil)
  UnitExists, UnitName, UnitGUID, UnitLevel, UnitReaction = oE, oN, oG, oL, oR
  issecretvalue=old
  print("0.9.55 contacts secret ok")
end
do -- 0.9.55: right-click a heading in the goals window closes out that group (Kerry, Nov 25)
  local FA=ForeverArtisan
  local T=FA.Track
  local st=ForeverArtisanSettings.track[FA.CharKey(ForeverArtisanSettings.track)]
  local function groups() local g={} for _,x in ipairs(T.Lines()) do g[x.title]=x end return g end
  -- a profession's shopping list: the heading takes the whole profession out
  T.TrackAll("Testcraft", { {id=2589,name="Linen Cloth",need=40,have=0}, {id=2320,name="Coarse Thread",need=10,have=0} })
  local g=groups()
  assert(g["Testcraft shopping"], "shopping group shown")
  T.Refresh()
  local head
  for _,fr in ipairs(frames) do local ln=rawget(fr,"ln") if type(ln)=="table" and ln.head=="Testcraft shopping" and fr._shown then head=fr end end
  assert(head and head.ln.group, "heading carries its group")
  head.scripts.OnClick(head,"RightButton")
  assert(not st.items["Testcraft"] and not groups()["Testcraft shopping"], "right-click the heading: gone")
  -- left-click still folds
  T.TrackAll("Testcraft", { {id=2589,name="Linen Cloth",need=40,have=0} })
  T.Refresh()
  for _,fr in ipairs(frames) do local ln=rawget(fr,"ln") if type(ln)=="table" and ln.head=="Testcraft shopping" and fr._shown then head=fr end end
  head.scripts.OnClick(head,"LeftButton")
  assert(st.foldG and st.foldG["Testcraft shopping"] and st.items["Testcraft"], "left-click folds, keeps it")
  st.foldG["Testcraft shopping"]=nil
  T.UntrackAll("Testcraft")
  -- a plan heading: Pop in
  local popped=false
  local oIs, oT = FA.PlanPop.IsOn, FA.PlanPop.Toggle
  FA.PlanPop.IsOn=function(p) return p=="Testcraft" end
  FA.PlanPop.Toggle=function(p,on) if p=="Testcraft" and on==false then popped=true end end
  T.RemoveGroup({ title="Testcraft plan", plan="Testcraft", lines={} })
  FA.PlanPop.IsOn, FA.PlanPop.Toggle = oIs, oT
  assert(popped, "plan heading: popped in")
  -- a gathering heading: every goal under it, last index first
  local removed={}
  T.Goals("Testgather", function() return {} end, function() return true end, function(i) removed[#removed+1]=i end)
  T.RemoveGroup({ title="Testgather", lines={ {goalProf="Testgather",goalIndex=1}, {goalProf="Testgather",goalIndex=3}, {goalProf="Testgather",goalIndex=2} } })
  assert(table.concat(removed,",")=="3,2,1", "goals removed last first: "..table.concat(removed,","))
  print("0.9.55 close a group ok")
end
do -- 0.9.56: the craft queue (Kerry, Nov 25: "make 5 spider silk slippers and 5 woolen reagent bags")
  local FA=ForeverArtisan
  local T=FA.Track
  local Q=FA.Queue
  assert(Q, "Queue loaded")
  for p in pairs(Q._S()) do Q._S()[p]=nil end
  local slippers={name="Spider Silk Slippers",id=3856,itemId=4321,makes=1,
    reagents={{id=4305,n=2,name="Bolt of Silk Cloth"},{id=2321,n=1,name="Fine Thread"}}}
  local bag={name="Woolen Reagent Bag",id=99001,itemId=99002,makes=1,
    reagents={{id=2997,n=3,name="Bolt of Woolen Cloth"},{id=2321,n=2,name="Fine Thread"}}}
  Q.Add("Testtail", slippers, 5)
  Q.Add("Testtail", bag, 5)
  Q.Add("Testtail", slippers, 1) -- on top: 6
  local g=Q.Groups()[1]
  assert(g and g.prof=="Testtail" and #g.crafts==2 and g.crafts[1].n==6, "two crafts, the first topped up to 6")
  local need={} for _,m in ipairs(g.mats) do need[m.id]=m.need end
  assert(need[4305]==12 and need[2997]==15 and need[2321]==16, "materials merged: fine thread 6+10")
  -- the goals window: "Testtail queue", the crafts then the materials, with bags counted
  counts[2321]=10
  local grp for _,x in ipairs(T.Lines()) do if x.title=="Testtail queue" then grp=x end end
  counts[2321]=nil
  assert(grp and grp.queue=="Testtail", "queue group in the goals window")
  assert(grp.lines[1].queueCraft=="Spider Silk Slippers" and grp.lines[1].want==6 and grp.lines[1].have==0, "craft line first")
  local thread for _,l in ipairs(grp.lines) do if l.id==2321 then thread=l end end
  assert(thread and thread.have==10 and thread.want==16, "fine thread 10 / 16")
  -- crafting counts down: a cast of the recipe's spell, or its name
  fire("UNIT_SPELLCAST_SUCCEEDED","player","guid",3856)
  assert(Q.Groups()[1].crafts[1].made==1, "one made")
  assert(not Q.Made(nil,"Something Else",1), "another spell: nothing")
  for i=1,5 do Q.Made(nil,"Spider Silk Slippers",nil) end
  g=Q.Groups()[1]
  assert(#g.crafts==1 and g.crafts[1].name=="Woolen Reagent Bag", "all 6 made: it leaves the queue")
  need={} for _,m in ipairs(g.mats) do need[m.id]=m.need end
  assert(need[2321]==10 and not need[4305], "its materials go with it")
  -- right-click a craft line: out; the heading: all of it
  T.RemoveLine({queueProf="Testtail", queueCraft="Woolen Reagent Bag"})
  assert(#Q.Groups()==0, "craft line right-click: out of the queue")
  Q.Add("Testtail", bag, 2)
  T.RemoveGroup({title="Testtail queue", queue="Testtail", lines={}})
  assert(#Q.Groups()==0, "heading right-click: queue cleared")
  -- a material line's right-click does nothing (it goes with its crafts)
  Q.Add("Testtail", bag, 1)
  T.RemoveLine({queueProf="Testtail", id=2997})
  assert(#Q.Groups()==1, "material right-click leaves the queue alone")
  Q.Clear("Testtail")
  -- right-click a Best crafts row queues it (no popup in the test: one)
  local tl=loadedFrames["ForeverArtisan_Tailoring"].ns
  local oS, oP = StaticPopupDialogs, StaticPopup_Show
  StaticPopupDialogs=nil StaticPopup_Show=nil
  Q.Ask("Tailoring", slippers)
  assert(Q.Groups()[1] and Q.Groups()[1].crafts[1].n==1, "Ask without a popup: one")
  Q.Clear("Tailoring")
  StaticPopupDialogs={} local shown StaticPopup_Show=function(n,a) shown=a end
  Q.Ask("Tailoring", slippers)
  assert(shown=="Spider Silk Slippers" and StaticPopupDialogs.FOREVERARTISAN_QUEUE, "the how-many box")
  local eb={GetText=function() return "5" end}
  StaticPopupDialogs.FOREVERARTISAN_QUEUE.OnAccept({editBox=eb})
  assert(Q.Groups()[1].crafts[1].n==5, "5 queued from the box")
  Q.Clear("Tailoring")
  StaticPopupDialogs, StaticPopup_Show = oS, oP
  -- AH or make on a queue material: you know Bolt of Woolen Cloth (3 Wool Cloth each)
  local recs={ ["Bolt of Woolen Cloth"]={name="Bolt of Woolen Cloth",learned=true,itemId=2997,makes=1,reagents={{id=2592,n=3,name="Wool Cloth"}}} }
  Q.Register("Testtail", function() return recs end)
  Q.Add("Testtail", bag, 5) -- 15 bolts
  counts[2592]=9 -- 3 bolts' worth
  local bolt for _,x in ipairs(T.Lines()) do if x.title=="Testtail queue" then for _,l in ipairs(x.lines) do if l.id==2997 then bolt=l end end end end
  counts[2592]=nil
  assert(bolt and bolt.have==3 and bolt.want==15, "cloth counts toward the bolts: "..tostring(bolt and bolt.have))
  assert(bolt.note=="AH or make: 36 Wool Cloth", tostring(bolt.note))
  -- the window widens for a long line instead of cutting it off (Kerry: "bolt of silk cloth... cutoff")
  T.ShowList()
  local gf=_G.ForeverArtisanGoalsFrame
  rawset(gf.measure,"GetStringWidth",function(self) local t=rawget(self,"_text") or "" return #t*3 end)
  counts[2592]=9
  T.Refresh()
  counts[2592]=nil
  local want=0 for _,x in ipairs(T.Lines()) do for _,l in ipairs(x.lines) do if not l.plan then want=math.max(want,#T._LineText(l)*3+32) end end end
  assert(rawget(gf,"_w")==math.min(420,math.ceil(want)) and rawget(gf,"_w")>230, "window as wide as the longest line: "..tostring(rawget(gf,"_w")).." / "..want)
  rawset(gf.measure,"GetStringWidth",nil)
  recs["Bolt of Woolen Cloth"].learned=false
  local m=Q.Groups()[1].mats[1]
  assert(m.id==2997 and not m.alt, "not learned: no AH or make")
  Q.Clear("Testtail")
  -- Best crafts rows say "Right-click to queue it" on hover (Kerry: "I don't see where that is called out")
  do
    local lines={}
    local oG=GameTooltip
    GameTooltip=setmetatable({SetOwner=function() end, Show=function() end, AddLine=function(_,t) lines[#lines+1]=t end,
      SetItemByID=function() end},{__index=function() return function() end end})
    local row
    for _,fr in ipairs(frames) do if rawget(fr,"queueHint") then row=fr break end end
    assert(row, "a row marked for the hint")
    row.data={recipe=slippers} row.itemId=4321
    row.scripts.OnEnter(row)
    GameTooltip=oG
    assert(table.concat(lines,"|"):find("Right-click to queue it",1,true), "hint shown: "..table.concat(lines,"|"))
    row.data=nil row.itemId=nil
  end
  run("FOREVERARTISAN","queue")
  print("0.9.56 craft queue ok")
end
do -- 0.9.56: "Sell to a vendor" in Best crafts (a player's request: vendor refund in the formula)
  local FA=ForeverArtisan
  local oGI, oAH, oCM = GetItemInfo, FA.AHPrice, FA.CraftMoney
  GetItemInfo=function(id) if id==880001 then return "Test Shirt",nil,1,10,5,"Armor","Cloth",1,"INVTYPE_BODY",134400,300 end return oGI(id) end
  FA.AHPrice=function(id) if id==880001 then return 5000 end end   -- the AH says 50s (a price that never sells)
  FA.CraftMoney=function(r) return 1000 end                            -- 10s of materials
  local recs={ ["Test Shirt"]={name="Test Shirt",learned=true,itemId=880001,makes=1,reagents={}} }
  FA.SetVendorOnly(false)
  local p=FA.BestCrafts(recs,function() return 1 end,"profit")[1]
  assert(p and p.profit==5000*0.95-1000, "AH price: "..tostring(p and p.profit))
  local l=FA.BestCrafts(recs,function() return 1 end,"level")[1]
  assert(l.perPoint==1000, "cheapest to level: materials only")
  FA.SetVendorOnly(true)
  assert(FA.VendorOnly(), "on")
  p=FA.BestCrafts(recs,function() return 1 end,"profit")[1]
  assert(p and p.profit==300-1000, "vendor 3s against 10s of materials: a 7s loss, not a 37s profit: "..tostring(p and p.profit))
  l=FA.BestCrafts(recs,function() return 0.5 end,"level")[1]
  assert(l.perPoint==(1000-300)/0.5 and l.vendorBack, "cheapest to level: vendor price off the cost: "..tostring(l.perPoint))
  local b=FA.BestCrafts(recs,function() return 1 end,"both")
  assert(#b==0, "level + profit: doesn't pay for itself at the vendor")
  FA.SetVendorOnly(false)
  assert(not ForeverArtisanSettings.bestVendor, "off clears it")
  GetItemInfo, FA.AHPrice, FA.CraftMoney = oGI, oAH, oCM
  print("0.9.56 sell to a vendor ok")
end
-- 0.9.56: too low for the next rank? every profession says so, Fishing's way (Kerry at 32, Cooking 225)
do
  local FA=ForeverArtisan
  local oGP, oGPI, oLvl = GetProfessions, GetProfessionInfo, UnitLevel
  UnitLevel=function() return 32 end
  assert(FA.LevelFirst(35)==" You're level 32, so that's 3 more levels first.", tostring(FA.LevelFirst(35)))
  assert(FA.LevelFirst(33)==" You're level 32, so that's 1 more level first.", "one level")
  assert(FA.LevelFirst(20)==nil and FA.LevelFirst(nil)==nil, "there already: nothing")
  GetProfessions=function() return 1,2,3,4,5,6,7,8 end
  GetProfessionInfo=function(i) local t={[1]={"Herbalism",182},[2]={"Mining",186},[3]={"Skinning",393},[4]={"Fishing",356},[5]={"Cooking",185},[6]={"First Aid",129},[7]={"Alchemy",171},[8]={"Leatherworking",165}} local e=t[i] return e[1],1,225,225,0,0,e[2],0 end
  local cook=loadedFrames["ForeverArtisan_Cooking"].ns.SkillInfo()
  assert(cook.capped and cook.needLevel==35 and cook.advice:find("Dirge",1,true) and cook.advice:find("3 more levels first",1,true), "Cooking: "..tostring(cook.advice))
  local aid=loadedFrames["ForeverArtisan_FirstAid"].ns.SkillInfo()
  assert(aid.levelNote and aid.advice:find("3 more levels first",1,true), "First Aid: "..tostring(aid.advice))
  local alc=loadedFrames["ForeverArtisan_Alchemy"].ns.SkillInfo()
  assert(alc.capped and alc.needLevel==35 and alc.advice:find("3 more levels first",1,true), "Alchemy: "..tostring(alc.advice))
  UnitLevel=function() return 40 end
  cook=loadedFrames["ForeverArtisan_Cooking"].ns.SkillInfo()
  assert(not cook.levelNote and not cook.advice:find("more level",1,true), "level 40: no note")
  GetProfessions, GetProfessionInfo, UnitLevel = oGP, oGPI, oLvl
  print("0.9.56 level first ok")
end
-- 0.9.56: nobody lists Expert: a trainer titled a rank ABOVE it (Tepa <Expert Tailor> only teaches Journeyman)
do
  local FA=ForeverArtisan
  local V=FA.Vendors
  local oH, oS = V.hitsForLink, V.sortHits
  local victor={ n="Victor Ward", t="Journeyman Tailor", s="Magic Quarter", z="Undercity", m=1458, x=70, y=29, key="t1", seed=true }
  local tepa={ n="Tepa", t="Expert Tailor", s="Thunder Bluff", z="Thunder Bluff", m=1456, x=45, y=45, key="t2" }
  local josef={ n="Josef Gregorian", t="Artisan Tailor", s="Magic Quarter", z="Undercity", m=1458, x=71, y=31, key="t3" }
  local dist={ ["Victor Ward"]=1, Tepa=2, ["Josef Gregorian"]=50 }
  local list={{npc=victor},{npc=tepa},{npc=josef}}
  V.hitsForLink=function(_, key) if key=="Apprentice Tailoring" then return list end return {} end
  V.sortHits=function(h) table.sort(h, function(a,b) return dist[a.npc.n] < dist[b.npc.n] end) return h end
  local where, _, npc = FA.RankTrainer("Tailoring", "Expert")
  assert(npc==josef, "Expert: the Artisan Tailor, not Tepa (Expert Tailor): "..tostring(where))
  assert(select(3, FA.RankTrainer("Tailoring", "Artisan"))==nil, "nobody titled Master: nothing")
  assert(select(3, FA.RankTrainer("Tailoring", "Journeyman"))==tepa, "Journeyman: the nearest Expert-titled (Tepa)")
  local oGP, oGPI = GetProfessions, GetProfessionInfo
  GetProfessions=function() return 1,2,nil,nil,nil,nil,7,nil end
  GetProfessionInfo=function(i) if i==7 then return "Tailoring",1,150,150,0,0,197,0 end return oGPI(i) end
  local tns=loadedFrames["ForeverArtisan_Tailoring"].ns
  local inf=tns.SkillInfo()
  assert(inf.capped and inf.trainer==josef and inf.advice:find("Josef Gregorian",1,true), "Tailoring 150/150: "..tostring(inf.advice))
  -- nobody qualifies at all: the known trainer, with a waypoint
  list={{npc=victor},{npc=tepa}}
  inf=tns.SkillInfo()
  assert(inf.trainer and inf.trainer.n=="Josef Gregorian" and inf.trainer.m==1458 and inf.advice:find("Tepa and Magar only teach Journeyman",1,true), "known Expert trainer: "..tostring(inf.advice))
  GetProfessions, GetProfessionInfo = oGP, oGPI
  V.hitsForLink, V.sortHits = oH, oS
  print("0.9.56 nearest rank trainer ok")
end
-- 0.9.56: the empty Best crafts list at a cap names who to see
do
  local FA=ForeverArtisan
  local txt=FA.CapEmptyText({ trainer={ n="Rhiannon Davis", s="Magic Quarter" }, nextRank="Expert" })
  assert(txt=="You're at this rank's cap. Train Expert: Rhiannon Davis, Magic Quarter. Skill-up crafts show here again after that.", txt)
  txt=FA.CapEmptyText({ trainer={ n="Dirge Quikcleave", s="Gadgetzan" }, nextLabel="Quest for Artisan", levelNote=" You're level 32, so that's 3 more levels first." })
  assert(txt:find("Quest for Artisan: Dirge Quikcleave, Gadgetzan. You're level 32",1,true), txt)
  assert(FA.CapEmptyText({})=="You're at this rank's cap: train the next rank and skill-up crafts show here again.", "no trainer: as before")
  print("0.9.56 cap empty text ok")
end
-- 0.9.56: the built-in trainers keep the title rule (a rank title teaches up to the rank below it)
do
  local R={ Apprentice=0, Journeyman=1, Expert=2, Artisan=3, Master=4 }
  local seeds=ForeverArtisan_ContactsSeed or (loadedFrames["ForeverArtisan_Contacts"] and loadedFrames["ForeverArtisan_Contacts"].ns.SEED_TRAINERS)
  local checked=0
  for _, npc in ipairs(type(seeds)=="table" and seeds or {}) do
    local tr = type(npc.t)=="string" and R[npc.t:match("^(%a+)") or ""]
    if tr and tr>=1 and npc.prof and not npc.t:find("Herbalist") then
      for _, sk in ipairs(npc.skills or {}) do
        local r = sk.n and sk.n:match("^(%a+) "..npc.prof.."$")
        if r and R[r] then assert(R[r] < tr, npc.n.." <"..npc.t.."> teaches "..sk.n); checked=checked+1 end
      end
    end
  end
  print("0.9.56 trainer titles ok ("..checked.." checked)")
end
-- 0.9.56: Best crafts wording follows "Sell to a vendor"
do
  local FA=ForeverArtisan
  local was=FA.VendorOnly()
  FA.SetVendorOnly(false)
  assert(FA.BestExplain("profit","AH text")=="AH text" and FA.BestNoneText():find("today's prices",1,true), "AH: as before")
  FA.SetVendorOnly(true)
  assert(FA.BestExplain("profit","AH text"):find("vendor's price",1,true) and not FA.BestExplain("profit","x"):find("Auction House",1,true), "vendor: profit line")
  assert(not FA.BestExplain("both","x"):find("disenchant",1,true), "vendor: no disenchanting in Level + profit")
  assert(FA.BestExplain("disenchant","DE text")=="DE text", "Disenchant mode unchanged")
  assert(FA.BestNoneText():find("vendor's price",1,true), "vendor: empty list")
  for _, m in ipairs({ "profit", "return", "level", "both" }) do
    local txt=FA.BestExplain(m, "x")
    assert(#txt<=72, "vendor "..m.." line fits on one line ("..#txt.."): "..txt)
  end
  assert(FA.HouseTag({ better="goblin", diff=2500 })==nil, "vendor: no goblin AH tag")
  FA.SetVendorOnly(false)
  assert(FA.HouseTag({ better="goblin", diff=2500 }), "AH: goblin tag back")
  FA.SetVendorOnly(true)
  FA.SetVendorOnly(was)
  print("0.9.56 vendor wording ok")
end
-- 0.9.56: two boxes, Sell at the Auction House or Sell to a vendor, one or the other
do
  local FA=ForeverArtisan
  local ah, vd
  for _,f in pairs(frames) do
    if f.label=="Sell at the Auction House" and rawget(f,"Sync") then ah=ah or f end
    if f.label=="Sell to a vendor" and rawget(f,"Sync") then vd=vd or f end
  end
  assert(ah and vd and ah.scripts.OnClick and vd.scripts.OnClick, "both boxes exist")
  local was=FA.VendorOnly()
  vd.scripts.OnClick(vd)
  assert(FA.VendorOnly()==true, "vendor box: vendor prices")
  vd.scripts.OnClick(vd)
  assert(FA.VendorOnly()==true, "clicking the ticked one keeps it (one or the other)")
  ah.scripts.OnClick(ah)
  assert(FA.VendorOnly()==false, "AH box: AH prices")
  for _, c in ipairs({ ah, vd }) do c.SetChecked=function(self, v) self._ck=v end end
  ah:Sync() vd:Sync()
  assert(ah._ck==true and vd._ck==false, "only the AH box ticked")
  -- the Market tab has the same two boxes, and its note follows them
  local mp=_G.ForeverArtisanPanel and _G.ForeverArtisanPanel.pages and _G.ForeverArtisanPanel.pages.market
  assert(mp and mp.ahSell and mp.vendor, "Market: both boxes")
  local oStage=FA.MarketStage; FA.MarketStage=function() return nil end
  mp.showing, mp.watching = nil, nil
  mp.vendor.scripts.OnClick(mp.vendor)
  assert(FA.VendorOnly()==true and mp.note:GetText():find("vendor's price",1,true), "Market vendor: "..tostring(mp.note:GetText()))
  mp.ahSell.scripts.OnClick(mp.ahSell)
  assert(FA.VendorOnly()==false and mp.note:GetText():find("Auction House cut",1,true), "Market AH note")
  FA.MarketStage=oStage
  FA.SetVendorOnly(was)
  print("0.9.56 AH or vendor boxes ok")
end
-- 0.9.56: the queue's profit follows "Sell to a vendor"
do
  local FA=ForeverArtisan
  local Q=FA.Queue
  local was=FA.VendorOnly()
  local oAH, oV, oP = FA.AHPrice, FA.VendorSell, FA.ItemPrice
  FA.AHPrice=function(id) return id==7001 and 1000 or nil end
  FA.VendorSell=function(id) return id==7001 and 100 or nil end
  FA.ItemPrice=function(id) return id==7002 and 300 or nil end
  for p in pairs(Q._S()) do Q._S()[p]=nil end
  Q.Add("Tailoring", { name="Test Belt", itemId=7001, makes=1, reagents={{ id=7002, n=1, name="Bolt" }} }, 2)
  FA.SetVendorOnly(false)
  local g=Q.Groups()[1]
  assert(g.profit==2*(950-300), "AH: "..tostring(g.profit))
  FA.SetVendorOnly(true)
  g=Q.Groups()[1]
  assert(g.profit==2*(100-300), "vendor: "..tostring(g.profit))
  Q.Clear("Tailoring")
  FA.AHPrice, FA.VendorSell, FA.ItemPrice = oAH, oV, oP
  FA.SetVendorOnly(was)
  print("0.9.56 queue profit follows vendor ok")
end
-- 0.9.56: right-click a recipe you don't know: where to get it, in chat, and a waypoint
do
  local FA=ForeverArtisan
  local V=FA.Vendors
  local oH, oW, oP = V.hitsForLink, V.waypoint, FA.Printer
  local said, wp = {}, nil
  FA.Printer=function() return function(m) said[#said+1]=m end end
  local snang={ n="Snang", s="The Drag", z="Orgrimmar", m=1454, x=63, y=49 }
  V.hitsForLink=function(_, key) if key=="Test Robe" then return {{ npc=snang, item={ train=true, sk="Tailoring 70" } }} end return {} end
  V.waypoint=function(n) wp=n end
  FA.SayRecipeWhere("Test Robe", { "Pattern: " })
  local all=table.concat(said,"\n")
  assert(all:find("Where to get Test Robe:",1,true) and all:find("Train: Snang, The Drag",1,true) and wp==snang and all:find("Waypoint set",1,true), all)
  said, wp = {}, nil
  FA.SayRecipeWhere("Nowhere Robe", { "Pattern: " })
  all=table.concat(said,"\n")
  assert(all:find("Not found yet",1,true) and wp==nil, "unknown source: says so, no waypoint")
  V.hitsForLink, V.waypoint, FA.Printer = oH, oW, oP
  print("0.9.56 recipe where in chat ok")
end
-- 0.9.58: a queue material saved as "item:12037" shows its real name once the game knows it
do
  local FA=ForeverArtisan
  local Q=FA.Queue
  local oGI, oCI = GetItemInfo, C_Item
  C_Item=nil
  GetItemInfo=function(id) if id==12037 then return "Mystery Meat" end end
  assert(Q._MatName(12037, "item:12037")=="Mystery Meat", "resolved")
  assert(Q._MatName(12037, "Hot Spices")=="Hot Spices", "a real name stays")
  GetItemInfo=function() return nil end
  assert(Q._MatName(99999, "item:99999")=="item:99999", "not loaded yet: as before")
  for p in pairs(Q._S()) do Q._S()[p]=nil end
  GetItemInfo=function(id) if id==12037 then return "Mystery Meat" end end
  Q.Add("Cooking", { name="Carrion Surprise", itemId=12213, makes=1, reagents={{ id=12037, n=1, name="item:12037" }, { id=2678, n=1, name="Hot Spices" }} }, 100)
  local g=Q.Groups()[1]
  assert(g.mats[1].name=="Mystery Meat" and g.mats[2].name=="Hot Spices", "queue lines named: "..tostring(g.mats[1].name))
  Q.Clear("Cooking")
  GetItemInfo, C_Item = oGI, oCI
  print("0.9.58 queue material names ok")
end
-- 0.9.58: a secret chat line (CHAT_MSG_SYSTEM in a dungeon) is skipped, not read
do
  local FA=ForeverArtisan
  local oIS, oRL = issecretvalue, FA.RecipeLearned
  local line=(ERR_LEARN_RECIPE_S or "You have learned how to create a new item: %s."):format("Test Stew")
  local got={}
  FA.RecipeLearned=function(n) got[#got+1]=n end
  local tried=0
  for _,f in pairs(frames) do
    local h=f.scripts and f.scripts.OnEvent
    if h then
      issecretvalue=function(v) return v==line end
      pcall(h,f,"CHAT_MSG_SYSTEM",line)
      issecretvalue=oIS
      tried=tried+1
    end
  end
  assert(tried>0 and #got==0, "secret line not read: "..table.concat(got,","))
  for _,f in pairs(frames) do local h=f.scripts and f.scripts.OnEvent if h then pcall(h,f,"CHAT_MSG_SYSTEM",line) end end
  assert(got[1]=="Test Stew", "a normal line still read")
  FA.RecipeLearned=oRL
  print("0.9.58 secret chat ok")
end
-- 0.9.60: nobody lists the rank: the nearest trainer you've met who can teach it, Journeyman only on a guess
do
  local FA=ForeverArtisan
  local V=FA.Vendors
  local oH, oS, oT = V.hitsForLink, V.sortHits, V.trainers
  local junior={ n="Junior Kid", t="Junior Enchanting Trainer", s="Brill", z="Tirisfal Glades", m=1420, x=1, y=1, key="e1" }
  local lavinia={ n="Lavinia Crowe", t="Enchanting Trainer", s="Magic Quarter", z="Undercity", m=1458, x=62, y=61, key="e2" }
  V.hitsForLink=function() return {} end
  V.sortHits=function(h) return h end
  V.trainers=function(trade) if trade=="Enchanting" then return {{npc=junior},{npc=lavinia}} end return {} end
  local where, _, npc = FA.RankTrainer("Enchanting", "Journeyman")
  assert(npc==lavinia and where=="Lavinia Crowe, Magic Quarter", "Journeyman: nearest that can teach: "..tostring(where))
  assert(select(3, FA.RankTrainer("Enchanting", "Expert"))==nil, "Expert: no title, no guess")
  local oGP, oGPI = GetProfessions, GetProfessionInfo
  GetProfessions=function() return nil,nil,nil,nil,nil,nil,7,nil end
  GetProfessionInfo=function(i) if i==7 then return "Enchanting",1,75,75,0,0,333,0 end return oGPI(i) end
  local inf=loadedFrames["ForeverArtisan_Enchanting"].ns.SkillInfo()
  assert(inf.capped and inf.trainer==lavinia and inf.advice:find("Journeyman: Lavinia Crowe, Magic Quarter",1,true), "Enchanting 75/75: "..tostring(inf.advice))
  GetProfessions, GetProfessionInfo = oGP, oGPI
  V.hitsForLink, V.sortHits, V.trainers = oH, oS, oT
  print("0.9.60 nearest trainer on the main tab ok")
end
-- 0.9.60: Enchanting 150/150 with only Godan <Expert Enchanter> met: Hgarth, with a waypoint
do
  local FA=ForeverArtisan
  local V=FA.Vendors
  local oH, oS, oT = V.hitsForLink, V.sortHits, V.trainers
  local godan={ n="Godan", t="Expert Enchanter", s="The Drag", z="Orgrimmar", m=1454, x=53.7, y=38.5, key="g1" }
  V.hitsForLink=function() return {} end
  V.sortHits=function(h) return h end
  V.trainers=function(trade) if trade=="Enchanting" then return {{npc=godan}} end return {} end
  local oGP, oGPI = GetProfessions, GetProfessionInfo
  GetProfessions=function() return nil,nil,nil,nil,nil,nil,7,nil end
  GetProfessionInfo=function(i) if i==7 then return "Enchanting",1,150,150,0,0,333,0 end return oGPI(i) end
  local inf=loadedFrames["ForeverArtisan_Enchanting"].ns.SkillInfo()
  assert(inf.capped and inf.trainer and inf.trainer.n=="Hgarth" and inf.trainer.m==1442 and inf.advice:find("Hgarth, Sun Rock Retreat",1,true), "Enchanting 150/150: "..tostring(inf.advice))
  GetProfessions, GetProfessionInfo = oGP, oGPI
  V.hitsForLink, V.sortHits, V.trainers = oH, oS, oT
  print("0.9.60 expert enchanting trainer ok")
end
-- 0.9.60: every crafting profession names its Expert and Artisan trainers, with a waypoint
do
  local FA=ForeverArtisan
  local V=FA.Vendors
  local oH, oS, oT = V.hitsForLink, V.sortHits, V.trainers
  V.hitsForLink=function() return {} end
  V.sortHits=function(h) return h end
  V.trainers=function() return {} end
  local oGP, oGPI = GetProfessions, GetProfessionInfo
  local want={ Alchemy={"Doctor Herbert Halsey","Rogvar"}, Blacksmithing={"Saru Steelfury","Brikk Keencraft"},
    Engineering={"Roxxik","Buzzek Bracketswing"}, Leatherworking={"Una","Hahrana Ironhide"},
    Tailoring={"Josef Gregorian","Daryl Stack"}, Enchanting={"Hgarth","Annora"} }
  for prof, names in pairs(want) do
    for i, max in ipairs({150,225}) do
      GetProfessions=function() return nil,nil,nil,nil,nil,nil,7,nil end
      GetProfessionInfo=function(k) if k==7 then return prof,1,max,max,0,0,1,0 end return oGPI(k) end
      local inf=loadedFrames["ForeverArtisan_"..prof].ns.SkillInfo()
      if names[i] then
        assert(inf.trainer and inf.trainer.n==names[i] and inf.trainer.m and inf.advice:find(names[i],1,true), prof.." "..max..": "..tostring(inf.advice))
      else
        assert(inf.advice:find("Annora",1,true), prof.." "..max..": "..tostring(inf.advice))
      end
      assert(not inf.advice:find("a trainer titled",1,true), prof.." "..max.." still generic")
    end
  end
  GetProfessions, GetProfessionInfo = oGP, oGPI
  V.hitsForLink, V.sortHits, V.trainers = oH, oS, oT
  print("0.9.60 every profession names its trainers ok")
end
-- 0.9.60: First Aid and Cooking at 150/150 with no seller met: the known book seller, with a waypoint
do
  local FA=ForeverArtisan
  local oV=FA.VendorNPC
  FA.VendorNPC=function() return nil end
  local oGP, oGPI = GetProfessions, GetProfessionInfo
  for prof, who in pairs({ ["First Aid"]="Balai Lok'Wein", Cooking="Wulan" }) do
    GetProfessions=function() return nil,nil,nil,nil,nil,6,nil,nil end
    GetProfessionInfo=function(k) if k==6 then return prof,1,150,150,0,0,1,0 end return oGPI(k) end
    local mod = prof=="First Aid" and "ForeverArtisan_FirstAid" or "ForeverArtisan_Cooking"
    local inf=loadedFrames[mod].ns.SkillInfo()
    assert(inf.capped and inf.trainer and inf.trainer.n==who and inf.trainer.m and inf.nextLabel:find("Buy",1,true), prof..": "..tostring(inf.trainer and inf.trainer.n))
  end
  GetProfessions, GetProfessionInfo = oGP, oGPI
  FA.VendorNPC=oV
  print("0.9.60 book sellers ok")
end
-- 0.9.60: the plan says whose trainer list to open when recipes in its range aren't on file
do
  local FA=ForeverArtisan
  local V=FA.Vendors
  local oH, oS, oT, oW = V.hitsForLink, V.sortHits, V.trainers, FA.RecipeWhere
  V.hitsForLink=function() return {} end
  V.sortHits=function(h) return h end
  V.trainers=function() return {} end
  FA.RecipeWhere=function(name) if name=="Sold Pattern" then return {}, "vendor" end return {}, nil end
  local known=function(max) if max==150 then return { n="Josef Gregorian", s="Undercity" } end end
  local A={ name="Known Thing", learned=true, grayAt=200, reagents={{id=1,n=1}} }
  local recs={ ["Known Thing"]=A,
    ["Bag Thing"]={ name="Bag Thing", learned=false, grayAt=220, reagents={{id=2,n=1}} },
    ["Sold Pattern"]={ name="Sold Pattern", learned=false, grayAt=215, reagents={{id=3,n=1}} },
    ["Old Thing"]={ name="Old Thing", learned=false, grayAt=120, reagents={{id=4,n=1}} } }
  local h=FA.PlanGapHint("Tailoring", recs, {A}, 150, 225, nil, known, {"Pattern: "})
  print("GAP", h)
  assert(h=="Open Josef Gregorian's list (Undercity) once to add 1 more recipe to this plan.", tostring(h))
  -- 0.9.62: no trainer known says which profession's trainer, never "aren't on any trainer list"
  local h2=FA.PlanGapHint("Tailoring", recs, {A}, 150, 225, nil, function() end, {"Pattern: "})
  assert(h2=="Open a Tailoring trainer's list once (no need to learn anything) to add 1 more recipe to this plan.", tostring(h2))
  local recs2={ ["Known Thing"]=A, ["Bag Thing"]=recs["Bag Thing"], ["Other Bag"]={ name="Other Bag", learned=false, grayAt=210, reagents={{id=5,n=1}} } }
  local h3=FA.PlanGapHint("Tailoring", recs2, {A}, 150, 225, nil, function() end, {"Pattern: "})
  assert(h3 and h3:find("to add 2 more recipes to this plan.",1,true), tostring(h3))
  for _, t in ipairs({h, h2, h3}) do
    assert(not t:find("aren't on any",1,true) and not t:find("isn't on any",1,true) and not t:find("only uses what you know",1,true), t)
  end
  print("0.9.62 plan gap hint wording ok")
  assert(FA.PlanGapHint("Tailoring", recs, {A, recs["Bag Thing"]}, 150, 225, nil, known)==nil, "in the plan already: no hint")
  assert(FA.PlanGapHint("Tailoring", recs, {A}, 225, 225, nil, known)==nil, "nothing to plan: no hint")
  V.hitsForLink, V.sortHits, V.trainers, FA.RecipeWhere = oH, oS, oT, oW
  -- the built-in trainer list now has Josef Gregorian's Tailoring recipes (rebuilt from live, 0.9.60)
  local cdb=ForeverArtisanContactsDB; local oOff=cdb.settings.seedsOff
  cdb.settings.seedsOff=nil; loadedFrames["ForeverArtisan_Contacts"].ns.OnContactsChanged()
  local t=FA.TrainableRecipe("Tailoring", "Dreamweave Gloves")
  cdb.settings.seedsOff=oOff; loadedFrames["ForeverArtisan_Contacts"].ns.OnContactsChanged()
  print("SEED JOSEF", t and t.at, t and t.who)
  assert(t and t.at==190 and t.who:find("Josef Gregorian",1,true), "built-in Josef: "..tostring(t and t.who))
  print("0.9.60 plan gap hint ok")
end
-- 0.9.60: Fishing shares the soft-target settings with other addons instead of fighting over them
do
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local st=ForeverArtisanFishingDB.settings
  local oInv, oII, oCI, oCV, oSCV = GetInventoryItemID, GetItemInfoInstant, C_Item, GetCVar, SetCVar
  local cv={SoftTargetInteract="3", SoftTargetInteractArc="2", SoftTargetInteractRange="45"}
  GetCVar=function(k) if cv[k] then return cv[k] end return oCV(k) end
  SetCVar=function(k,v) if cv[k] then cv[k]=v end end
  GetInventoryItemID=function(_,slot) if slot==16 then return 6256 end end
  local inst=function() return 6256,"","","INVTYPE_2HWEAPON",1,2,20 end
  GetItemInfoInstant=inst C_Item={GetItemInfoInstant=inst, GetItemInfo=function() end}
  local oSame, oSplash = st.reelSameKey, st.splash
  st.reelSameKey=true; st.splash="off"
  fns.RestoreEnv(); fns.EnvForget(); fns.UpdateEnv()
  assert(cv.SoftTargetInteractRange=="45" and not fns.EnvMissing(), "another addon's higher range is left alone")
  cv.SoftTargetInteractRange="10"; fns.UpdateEnv()
  assert(cv.SoftTargetInteractRange=="30", "too short: raised for reel-in")
  cv.SoftTargetInteractRange="12" -- another addon changes it after we did
  fns.UpdateEnv()
  assert(cv.SoftTargetInteractRange=="12" and fns.EnvYielded("SoftTargetInteractRange"), "theirs now: not set back")
  assert(not fns.EnvMissing(), "no fight on the next cast")
  fns.RestoreEnv()
  assert(cv.SoftTargetInteractRange=="12", "pole off: their value stays")
  st.reelSameKey, st.splash = oSame, oSplash
  GetInventoryItemID, GetItemInfoInstant, C_Item, GetCVar, SetCVar = oInv, oII, oCI, oCV, oSCV
  print("0.9.60 fishing shares soft target ok")
end
-- 0.9.61: a trainer whose name the game hides in a dungeon is saved by place (Annora in Uldaman)
do
  local cns=loadedFrames["ForeverArtisan_Contacts"].ns
  local SECRET={}
  local o={UE=UnitExists, UN=UnitName, ISV=issecretvalue, GII=GetInstanceInfo, N=GetNumTrainerServices,
    I=GetTrainerServiceInfo, SR=GetTrainerServiceSkillReq, C=GetTrainerServiceCost, LR=GetTrainerServiceLevelReq}
  UnitExists=function(u) if u=="npc" then return true end return o.UE and o.UE(u) end
  UnitName=function(u) if u=="npc" then return SECRET end return o.UN(u) end
  issecretvalue=function(v) return v==SECRET end
  local svc={ {"Enchant Bracer - Healing Power","Enchanting 245",5000}, {"Enchant Weapon - Healing Power","Enchanting 275",20000} }
  GetNumTrainerServices=function() return #svc end
  GetTrainerServiceInfo=function(i) return svc[i][1], "available", "available" end
  GetTrainerServiceSkillReq=function(i) local p,n=svc[i][2]:match("^(.-) (%d+)$") return p, tonumber(n) end
  GetTrainerServiceCost=function(i) return svc[i][3] end
  GetTrainerServiceLevelReq=function() return 0 end
  GetInstanceInfo=function() return "Uldaman","party",1,"",5,0,false,70 end
  local count=cns._logTrainer(false)
  local e=ForeverArtisanContactsDB.entries["trainer:11073"]
  if not e then for k,v in pairs(ForeverArtisanContactsDB.entries) do if v.name=="Annora" then e=v end end end
  assert(count==2 and e and e.name=="Annora" and e.title=="Master Enchanter" and e.mapID==1418 and #e.skills==2, "Annora saved by place: "..tostring(count))
  -- the same hidden name outside a known dungeon: skipped
  GetInstanceInfo=function() return "Elsewhere","party",1,"",5,0,false,999 end
  assert((cns._logTrainer(false) or 0)==0, "unknown dungeon: not saved")
  GetInstanceInfo=function() return "Kalimdor","none",0,"",0,0,false,1 end
  assert((cns._logTrainer(false) or 0)==0, "outside a dungeon: not saved")
  UnitExists,UnitName,issecretvalue,GetInstanceInfo,GetNumTrainerServices,GetTrainerServiceInfo,GetTrainerServiceSkillReq,GetTrainerServiceCost,GetTrainerServiceLevelReq=o.UE,o.UN,o.ISV,o.GII,o.N,o.I,o.SR,o.C,o.LR
  for k,v in pairs(ForeverArtisanContactsDB.entries) do if v.name=="Annora" then ForeverArtisanContactsDB.entries[k]=nil end end
  cns.OnContactsChanged()
  print("0.9.61 dungeon trainer by place ok")
end
-- 0.9.61: a material two queues need is shared out (Kerry: 20 Simple Wood showed done under both)
do
  local FA=ForeverArtisan
  local T, Q = FA.Track, FA.Queue
  for p in pairs(Q._S()) do Q._S()[p]=nil end
  Q.Add("Cooking", {name="Basic Campfire",id=818,itemId=0,makes=1,reagents={{id=4470,n=1,name="Simple Wood"}}}, 20)
  Q.Add("Enchanting", {name="Enchanted Lute",id=1,itemId=0,makes=1,reagents={{id=4470,n=1,name="Simple Wood"},{id=10940,n=1,name="Strange Dust"}}}, 20)
  counts[4470]=20
  local wood={}
  for _,x in ipairs(T.Lines()) do
    if x.queue then for _,l in ipairs(x.lines) do if l.id==4470 then wood[x.queue]=l end end end
  end
  counts[4470]=nil
  assert(wood.Cooking and wood.Enchanting, "wood on both queues")
  assert(wood.Cooking.have==20 and wood.Cooking.done and wood.Enchanting.have==0 and not wood.Enchanting.done,
    "20 wood covers one queue: "..tostring(wood.Cooking.have).."/"..tostring(wood.Enchanting.have))
  assert(wood.Enchanting.shared and wood.Enchanting.shared.total==40 and wood.Enchanting.shared.buy==20, "buy 20 in all")
  -- a shopping list and a queue that need the same item share it too
  T.Toggle("Testcook", { id=4470, name="Simple Wood", need=10, have=0 })
  counts[4470]=25
  local shopW, cookW, enchW
  for _,x in ipairs(T.Lines()) do
    for _,l in ipairs(x.lines) do
      if l.id==4470 then
        if x.queue=="Cooking" then cookW=l elseif x.queue=="Enchanting" then enchW=l elseif l.shopProf=="Testcook" then shopW=l end
      end
    end
  end
  counts[4470]=nil
  assert(shopW and shopW.have==10 and cookW and cookW.have==15 and enchW and enchW.have==0,
    "list 10 first, then queues: "..tostring(shopW and shopW.have).."/"..tostring(cookW and cookW.have).."/"..tostring(enchW and enchW.have))
  assert(enchW.shared.total==50 and enchW.shared.buy==25 and #enchW.shared.lists==3, "50 in all, buy 25")
  T.Untrack("Testcook", 4470)
  for p in pairs(Q._S()) do Q._S()[p]=nil end
  print("0.9.61 queues share materials ok")
end
-- 0.9.61: fishing skill with buffs: "225 / 300 + 43 buffs = 268"
do
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  assert(fns.SkillTotalText({rank=225,max=300,mod=43})=="225 / 300 + 43 buffs = 268", fns.SkillTotalText({rank=225,max=300,mod=43}))
  assert(fns.SkillTotalText({rank=225,max=300,mod=0})=="225 / 300", "no bonus: plain")
  assert(fns.SkillTotalText({})==nil, "unknown: nil")
  print("0.9.61 fishing total ok")
end
-- 0.9.61: fishing worth: trunks wait to be opened, then what's inside counts; vendor mode uses vendor prices
do
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local ses=fns.session
  local oV, oSave, oCV = ses.value, ses.trunks, fns.CatchValue
  ses.value, ses.trunks = 0, {}
  fns.CatchValue=function(id) if id==4603 then return 38 end if id==2770 then return 10 end end
  fns.AddValue({ items={ {id=4603,n=2}, {id=21113,n=1} } })
  assert(ses.value==76 and fns.TrunksWaiting()==1, "fish counted, trunk waiting")
  -- open it: 50c and 3 Copper Ore inside, and the trunk leaves the bags
  local bag={[21113]=1}; local money=1000
  local oIC, oGM, oIF, oN, oL, oI = fns.ItemCount, GetMoney, IsFishingLoot, GetNumLootItems, GetLootSlotLink, GetLootSlotInfo
  fns.ItemCount=function(id) return bag[id] or 0 end
  GetMoney=function() return money end
  IsFishingLoot=function() return false end
  GetNumLootItems=function() return 1 end
  GetLootSlotLink=function() return "|Hitem:2770|h[Copper Ore]|h" end
  GetLootSlotInfo=function() return nil,"Copper Ore",3 end
  fns.TrunkLootOpened()
  bag[21113]=0; money=1050
  fns.TrunkLootClosed()
  assert(ses.value==76+50+30 and fns.TrunksWaiting()==0, "trunk contents added: "..ses.value)
  fns.ItemCount, GetMoney, IsFishingLoot, GetNumLootItems, GetLootSlotLink, GetLootSlotInfo = oIC, oGM, oIF, oN, oL, oI
  fns.CatchValue=oCV
  ses.value, ses.trunks = oV, oSave
  print("0.9.61 fishing trunks ok")
end
-- 0.9.61: price memories filed under an empty realm name ("-Horde") merge into the realm's
do
  local FA=ForeverArtisan
  local st=ForeverArtisanSettings
  local oP, oM, oL, oR = st.prices, st.market, st.lastRealm, GetRealmName
  st.prices={ ["-Horde"]={ [1]={p=10,t=200}, [2]={p=5,t=100} }, ["Test Realm-Horde"]={ [1]={p=99,t=100}, [2]={p=7,t=300} } }
  st.market={ ["-Horde"]={ [1]={ [20000]={p=10,q=1} } }, ["Test Realm-Horde"]={ [1]={ [20001]={p=11,q=2} } } }
  st.lastRealm=nil
  GetRealmName=function() return "" end
  FA.RealmName()
  assert(st.prices["-Horde"], "no realm known yet: left alone")
  GetRealmName=function() return "Test Realm" end
  FA.RealmName()
  local P=st.prices["Test Realm-Horde"]
  assert(not st.prices["-Horde"] and P[1].p==10 and P[2].p==7, "newer wins, orphan gone")
  local M=st.market["Test Realm-Horde"][1]
  assert(M[20000] and M[20001] and not st.market["-Horde"], "history days merged")
  GetRealmName=function() return "" end
  assert(FA.RealmName()=="Test Realm", "empty name: the last one seen")
  st.prices, st.market, st.lastRealm, GetRealmName = oP, oM, oL, oR
  print("0.9.61 price memories merged ok")
end
-- 0.9.61: reset the fishing session (Progress tab and pop-out)
do
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local ses=fns.session
  local keep={} for k,v in pairs(ses) do keep[k]=v end
  ses.catches, ses.ups, ses.value, ses.trunks, ses.firstCatch = 14, 2, 5860, {[21228]=2}, 1
  fns.ResetSession()
  assert(fns.session==ses and ses.catches==0 and ses.ups==0 and not ses.value and fns.TrunksWaiting()==0 and not ses.firstCatch, "session starts over")
  fns.SkillPopSet(true)
  local w=_G.ForeverArtisanFishingSkillFrame
  assert(w.reset and w.reset.scripts.OnClick, "pop-out has reset")
  ses.catches=3; w.reset.scripts.OnClick(w.reset)
  assert(ses.catches==0, "pop-out reset works")
  fns.SkillPopSet(false)
  for k in pairs(ses) do ses[k]=nil end for k,v in pairs(keep) do ses[k]=v end
  print("0.9.61 fishing session reset ok")
end
-- 0.9.61: the pop-out title fits with buffs on
do
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local oS=fns.SkillInfo
  fns.SkillInfo=function() return {rank=256,max=300,mod=113} end
  fns.SkillPopSet(true)
  local w=_G.ForeverArtisanFishingSkillFrame
  local plain=w.title._text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
  assert(plain=="Fishing  256 / 300 +113 = 369", plain)
  fns.SkillPopSet(false)
  fns.SkillInfo=oS
  print("0.9.61 pop-out title fits ok")
end
-- 0.9.61: gold an hour at each spot, from the catch log
do
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local oCV=fns.CatchValue
  fns.CatchValue=function(id) if id==1 then return 100 elseif id==2 then return 10 end end
  local raw={}
  -- spot A: 12 catches 60 s apart (11 min), each worth 100c -> 1200c / 11.33 min
  for k=0,11 do raw[#raw+1]={zone="Azshara",sub="Bay",t=1000+k*60,items={{id=1,n=1}}} end
  -- a 2-hour break, then one more catch: counted as one cast, not 2 hours
  raw[#raw+1]={zone="Azshara",sub="Bay",t=1000+11*60+7200,items={{id=1,n=1},{id=21228,n=1}}}
  -- spot B: 3 catches, too few for a rate
  for k=0,2 do raw[#raw+1]={zone="Tanaris",sub="Cove",t=5000+k*30,items={{id=2,n=1}}} end
  local w=fns.SpotWorth(raw)
  local a, b = w["Azshara / Bay"], w["Tanaris / Cove"]
  assert(a and a.catches==13 and a.value==1300 and a.trunks==1, "spot A totals")
  assert(math.abs(a.mins - (20+12*60-60+20)/60) < 0.01 or a.mins < 13, "breaks don't count: "..a.mins)
  assert(a.perHour and a.perHour > 6000 and a.perHour < 7000, "about 1300c in ~12 min: "..tostring(a.perHour))
  assert(b and not b.perHour, "3 catches: no rate yet")
  -- the All spots view: best gold an hour first, the rate on each row
  local db=fns.DB()
  local oZ, oR = db.zones, db.raw
  db.zones={ ["Azshara / Bay"]={zone="Azshara",sub="Bay",casts=13,catches=13,escaped=0,items={}},
    ["Tanaris / Cove"]={zone="Tanaris",sub="Cove",casts=30,catches=30,escaped=0,items={}} }
  db.raw=raw
  if SlashCmdList.FAFISH then pcall(SlashCmdList.FAFISH,"") end
  fns._ShowTab("log"); fns._view.mode="all"; fns.OnChange()
  local lp=fns._pages.log
  local r1=lp.rows[1]
  assert(r1.left._text:find("Bay",1,true) and r1.right._text:find("/hr",1,true), "Azshara first with a rate: "..tostring(r1.right._text))
  assert(lp.rows[2].right._text:find("--/hr",1,true), "Tanaris has no rate yet")
  fns._view.mode="spot"; fns._ShowTab("fish")
  db.zones, db.raw = oZ, oR
  fns.CatchValue=oCV
  print("0.9.61 spot gold an hour ok")
end
-- 0.9.61: items the game's data marks "can't be disenchanted" get no disenchant, and an item the game refuses is remembered
do
  local FA=ForeverArtisan
  local T=FA._DisenchantTest
  local oldGI=GetItemInfo
  GetItemInfo=function(item)
    local id=type(item)=="number" and item or tonumber(tostring(item):match("item:(%d+)") or item)
    if id==11288 then return "Greater Magic Wand",nil,2,23,18,"Weapon","Wands",1,"INVTYPE_RANGEDRIGHT",135139,300,2 end
    if id==9002 then return "Test Wand",nil,2,25,20,"Weapon","Wands",1,"INVTYPE_RANGEDRIGHT",135139,300,2 end
    return oldGI(item)
  end
  ForeverArtisanSettings.noDE=nil
  assert(FA.DisenchantInfo(11288)==nil and FA.CantDisenchant(11288), "Greater Magic Wand: no disenchant")
  local lines={} local tt={AddLine=function(_,a) lines[#lines+1]=a end, AddDoubleLine=function(_,a) lines[#lines+1]=a end}
  FA.DisenchantTipLines(tt, 11288)
  assert(#lines==0, "no disenchant lines on the wand's tooltip: "..table.concat(lines," | "))
  assert(FA.DisenchantInfo(9002), "other greens still disenchant")
  -- from the game's data: every Enchanting wand but Torch of Light is flagged; PvP rank gear too
  local D=FA.NoDisenchantData
  assert(D and D[11287] and D[11289] and D[249144] and D[249385] and D[16345], "game data list loaded")
  assert(not D[279246], "Torch of Light can be disenchanted")
  -- the game says no: remembered
  local link="|cff1eff00|Hitem:9002::::::::|h[Test Wand]|h|r"
  T.used(link)
  T.error(51, "Some other error")
  assert(FA.DisenchantInfo(9002), "other errors change nothing")
  T.error(51, "Item cannot be disenchanted")
  assert(FA.DisenchantInfo(9002)==nil and ForeverArtisanSettings.noDE[9002], "refused item remembered")
  -- old clients pass only the message; no item clicked recently, nothing learned
  ForeverArtisanSettings.noDE=nil
  T.error("Item cannot be disenchanted")
  assert(FA.DisenchantInfo(9002), "nothing to blame, nothing learned")
  GetItemInfo=oldGI; ForeverArtisanSettings.noDE=nil
  print("0.9.61 wands can't be disenchanted ok")
end
-- 0.9.61: right-click a camp item to queue it (Kerry: "right click to make 20 like other crafts")
do
  local FA=ForeverArtisan
  local T, Q = FA.Track, FA.Queue
  local cp=loadedFrames["ForeverArtisan_Camping"].ns
  for p in pairs(Q._S()) do Q._S()[p]=nil end
  local r=cp.QueueRecipe("Skinning","Camp Chair")
  assert(r and r.name=="Camp Chair" and r.makes==1 and #r.reagents==2, "camp chair as a queue recipe")
  assert(r.reagents[1].id==2318 and r.reagents[1].n==3 and r.reagents[2].id==4470 and r.reagents[2].n==2, "leather and wood with ids")
  assert(cp.QueueRecipe("Mining","Molten Foundry")==nil, "unknown materials: no recipe")
  -- every seeded material has an item id
  for item,list in pairs(cp.SEED_REAGENTS) do for _,g in ipairs(list) do assert(type(g.id)=="number", item.." / "..g.name.." has no id") end end
  -- the how-many box, then 20 chairs: 60 Light Leather + 40 Simple Wood on the goals list
  local oS, oP = StaticPopupDialogs, StaticPopup_Show
  StaticPopupDialogs={} local shown StaticPopup_Show=function(n,a) shown=a end
  assert(cp.Queue("Skinning","Camp Chair")==true and shown=="Camp Chair", "right-click asks how many")
  StaticPopupDialogs.FOREVERARTISAN_QUEUE.OnAccept({editBox={GetText=function() return "20" end}})
  local g=Q.Groups()[1]
  assert(g and g.prof=="Skinning" and g.crafts[1].name=="Camp Chair" and g.crafts[1].n==20, "20 Camp Chairs queued")
  local need={} for _,m in ipairs(g.mats) do need[m.id]=m.need end
  assert(need[2318]==60 and need[4470]==40, "60 leather, 40 wood: "..tostring(need[2318]).."/"..tostring(need[4470]))
  local grp for _,x in ipairs(T.Lines()) do if x.queue=="Skinning" then grp=x end end
  assert(grp and grp.lines[1].queueCraft=="Camp Chair" and grp.lines[1].want==20, "on the goals list")
  -- making one counts it down by the craft's name
  local oGS=GetSpellInfo
  GetSpellInfo=function(id) if id==77010 then return "Camp Chair" end end
  fire("UNIT_SPELLCAST_SUCCEEDED","player","g",77010)
  GetSpellInfo=oGS
  g=Q.Groups()[1]
  need={} for _,m in ipairs(g.mats) do need[m.id]=m.need end
  assert(g.crafts[1].made==1 and need[2318]==57 and need[4470]==38, "one made: 19 to go")
  Q.Clear("Skinning")
  -- a list saved before 0.9.61 (names only) still queues when the names are known; an unknown one says what to do
  local db=ForeverArtisanCampingDB
  local oldR=db.reagents
  db.reagents={ ["Camp Chair"]={ {name="Light Leather",n=4}, {name="Simple Wood",n=2} } }
  r=cp.QueueRecipe("Skinning","Camp Chair")
  assert(r and r.reagents[1].id==2318 and r.reagents[1].n==4, "old saved list: ids from the names")
  db.reagents={ ["Camp Chair"]={ {name="Mystery Hide",n=4} } }
  local before=#chat
  assert(cp.Queue("Skinning","Camp Chair")==false and #Q.Groups()==0, "unknown material: nothing queued")
  assert(chat[#chat]:find("Open your Skinning window once",1,true) and #chat==before+1, "says to open the window")
  -- the profession window saves each material's item id
  do
    local oldT, oGI, oCI = C_TradeSkillUI, GetItemInfo, C_Item
    C_Item=nil
    GetItemInfo=function(id) if id==2318 then return "Light Leather" elseif id==4470 then return "Simple Wood" end end
    C_TradeSkillUI={GetAllRecipeIDs=function() return {601} end, GetRecipeInfo=function() return {name="Camp Chair"} end,
      GetRecipeSchematic=function() return {reagentSlotSchematics={ {reagents={{itemID=2318}},quantityRequired=3}, {reagents={{itemID=4470}},quantityRequired=2} }} end}
    db.reagents=nil
    cp.LearnReagents()
    C_TradeSkillUI, GetItemInfo, C_Item = oldT, oGI, oCI
    local l=db.reagents and db.reagents["Camp Chair"]
    assert(l and l[1].id==2318 and l[1].n==3 and l[2].id==4470, "window read saves ids")
  end
  db.reagents=oldR
  -- the Camp tab: right-click the Skinning row queues its camp item; the tooltip says so
  StaticPopupDialogs={} shown=nil
  if not _G.ForeverArtisanCampingFrame or not ForeverArtisanCampingFrame:IsShown() then cp.ToggleWindow() end
  cp.OnChange()
  local row
  for _,fr in ipairs(frames) do
    local d=rawget(fr,"data")
    if rawget(fr,"queueHint") and d and d.tipTitle=="Camp Chair" and d.onQueue then row=fr end
  end
  assert(row and row.data.recipe and row.data.recipe.name=="Camp Chair", "the Skinning row carries its camp item")
  row.scripts.OnClick(row,"LeftButton")
  assert(shown==nil, "left-click doesn't queue")
  row.scripts.OnClick(row,"RightButton")
  assert(shown=="Camp Chair", "row right-click asks how many")
  do
    local lines={}
    local oG=GameTooltip
    GameTooltip=setmetatable({SetOwner=function() end, Show=function() end, AddLine=function(_,t) lines[#lines+1]=t end,
      SetItemByID=function() end},{__index=function() return function() end end})
    row.scripts.OnEnter(row)
    GameTooltip=oG
    assert(table.concat(lines,"|"):find("Right-click to queue it",1,true), "tooltip says right-click queues: "..table.concat(lines,"|"))
  end
  StaticPopupDialogs, StaticPopup_Show = oS, oP
  for p in pairs(Q._S()) do Q._S()[p]=nil end
  ForeverArtisanCampingFrame:Hide()
  print("0.9.61 camp items queue ok")
end
-- 0.9.61: a warning when fish keep getting away at a spot (3 of the last 10 casts there)
do
  local fns=loadedFrames["ForeverArtisan_Fishing"].ns
  local db=fns.DB()
  local oldAlerts=db.settings.alerts
  db.settings.alerts=nil
  fns.ResetAway()
  local function said(from) for i=from+1,#chat do if chat[i]:find("Fish are getting away here",1,true) then return chat[i] end end end
  local before=#chat
  fns.CastResult("Z / A", true) fns.CastResult("Z / A", false) fns.CastResult("Z / A", true)
  assert(not said(before), "two getaways: quiet")
  assert(fns.CastResult("Z / A", true)==true, "third getaway warns")
  local line=said(before)
  assert(line and line:find("3 of your last 4 casts",1,true) and line:find("stronger lure",1,true), "warning text: "..tostring(line))
  assert(not line:find("!",1,true), "no exclamation mark")
  before=#chat
  fns.CastResult("Z / A", true)
  assert(not said(before), "once per spot")
  -- catches push old getaways out of the last 10
  fns.CastResult("Z / B", true) fns.CastResult("Z / B", true)
  for _=1,8 do fns.CastResult("Z / B", false) end
  fns.CastResult("Z / B", true)
  local n,of,warned=fns.AwayCount("Z / B")
  assert(n==2 and of==10 and not warned and not said(before), "2 of the last 10: quiet ("..n.."/"..of..")")
  -- alerts off: counted, not said
  db.settings.alerts=false
  for _=1,3 do fns.CastResult("Z / C", true) end
  assert(not said(before) and fns.AwayCount("Z / C")==3, "alerts off: quiet")
  db.settings.alerts=nil
  -- from the game's message at the spot you're standing in; a click before the bite doesn't count
  local oSub=GetSubZoneText
  GetSubZoneText=function() return "Getaway Cove" end
  local z0=db.zones["Desolace / Getaway Cove"]
  local esc0=z0 and z0.escaped or 0
  for _=1,3 do fire("UI_ERROR_MESSAGE", 0, ERR_FISH_NOT_HOOKED or "No fish are hooked.") end
  assert(not said(before) and fns.AwayCount("Desolace / Getaway Cove")==0, "not hooked: not a getaway")
  for _=1,3 do fire("UI_ERROR_MESSAGE", 0, ERR_FISH_ESCAPED or "Fish escaped!") end
  assert(said(before), "three got away: warned")
  assert(db.zones["Desolace / Getaway Cove"].escaped==esc0+6, "the spot's own count still has all six")
  -- Reset session arms it again
  fns.ResetSession()
  before=#chat
  for _=1,3 do fire("UI_ERROR_MESSAGE", 0, ERR_FISH_ESCAPED or "Fish escaped!") end
  assert(said(before), "after a reset it can warn again")
  GetSubZoneText=oSub
  db.zones["Desolace / Getaway Cove"]=nil
  fns.ResetAway()
  db.settings.alerts=oldAlerts
  print("0.9.61 fish getting away ok")
end
-- 0.9.61: a Season of Discovery copy with the same name doesn't replace the Forever recipe in a scan
do
  local FA=ForeverArtisan
  local out={}
  local real={id=14810,name="Greater Mystic Wand",learned=true,group="Wands"}
  local copy={id=439134,name="Greater Mystic Wand",learned=false,group="Season of Discovery"}
  assert(FA.KeepScanned(out, real) and not FA.KeepScanned(out, copy), "the copy is left out")
  assert(out["Greater Mystic Wand"]==real, "the Forever recipe stays")
  out={}
  FA.KeepScanned(out, copy); FA.KeepScanned(out, real)
  assert(out["Greater Mystic Wand"]==real, "either order")
  -- same name, both on Forever: the learned one stays
  local a={id=1,name="Twin",learned=true,group="Wands"}
  local b={id=2,name="Twin",learned=false,group="Wands"}
  out={} FA.KeepScanned(out, a); FA.KeepScanned(out, b)
  assert(out.Twin==a, "learned wins")
  out={} FA.KeepScanned(out, b); FA.KeepScanned(out, a)
  assert(out.Twin==a, "learned wins, either order")
  print("0.9.61 same-name recipes ok")
end
-- 0.9.61: two recipes taking turns (powder, dynamite, powder...) are one plan row, not one per craft
do
  local FA=ForeverArtisan
  local en=loadedFrames["ForeverArtisan_Engineering"].ns
  local oIP=FA.ItemPrice
  FA.ItemPrice=function(id) return 10 end
  local oFold=FA.FoldSteps
  local function crafts(steps) local n,t={},0 for _,st in ipairs(steps) do n[st.r.name]=(n[st.r.name] or 0)+st.crafts; t=t+st.crafts
    for sr,k in pairs(st.sub or {}) do n[sr.name]=(n[sr.name] or 0)+k; t=t+k end end return n,t end
  local function turns(steps) local k=0 for i=1,#steps-2 do if steps[i].r==steps[i+2].r and steps[i].r~=steps[i+1].r and steps[i].crafts==1 then k=k+1 end end return k end
  FA.FoldSteps=nil
  local raw,rawShop=en.Plan(75)
  FA.FoldSteps=oFold
  local steps,shop=en.Plan(75)
  if os.getenv("FA_SHOW") then for _,st in ipairs(raw) do io.write(st.r.name," x",st.crafts," ",st.from,"-",st.to,"\n") end print("--") for _,st in ipairs(steps) do io.write(st.r.name," x",st.crafts," ",st.from,"-",st.to) for sr,k in pairs(st.sub or {}) do io.write(" + ",k," ",sr.name) end io.write("\n") end end
  assert(turns(raw)>5, "the old plan took turns, one row per craft")
  assert(turns(steps)==0 and #steps<#raw, "no rows taking turns")
  local a,ta=crafts(raw) local b,tb=crafts(steps)
  assert(ta==tb, "same number of crafts")
  for k,v in pairs(a) do assert(b[k]==v, "same crafts of "..k) end
  assert(steps[1].from==raw[1].from and steps[#steps].to==raw[#raw].to, "same skill range")
  for i=2,#steps do assert(steps[i].from==steps[i-1].to and steps[i].r~=steps[i-1].r, "rows follow each other, no repeats") end
  assert(#shop==#rawShop, "shopping list unchanged")
  local dyn=steps[1]
  assert(dyn.r.name~="Rough Blasting Powder" and dyn.from==1, "the row is the recipe that uses the powder")
  local pw for sr,k in pairs(dyn.sub) do if sr.name=="Rough Blasting Powder" then pw=k end end
  assert(pw and pw>=dyn.crafts, "its powder counted along the way")
  -- a long first step isn't pulled into the run after it; plain plans are left alone
  local A={name="A",itemId=1,reagents={}} local B={name="B",itemId=2,reagents={{id=1,n=1}}} local C={name="C",itemId=3,reagents={}}
  local f=FA.FoldSteps({{r=A,crafts=5,from=1,to=6},{r=B,crafts=1,from=6,to=7},{r=A,crafts=1,from=7,to=8},{r=B,crafts=1,from=8,to=9},{r=C,crafts=4,from=9,to=13}})
  assert(#f==3 and f[1].r==A and f[1].crafts==5 and f[2].r==B and f[2].crafts==2 and f[2].sub[A]==1 and f[2].from==6 and f[2].to==9 and f[3].r==C, "long first step stays")
  local g=FA.FoldSteps({{r=A,crafts=3,from=1,to=4},{r=C,crafts=1,from=4,to=5},{r=A,crafts=1,from=5,to=6},{r=C,crafts=1,from=6,to=7}})
  assert(#g==4, "unrelated recipes aren't folded")
  FA.ItemPrice=oIP
  print("0.9.61 plan rows taking turns ok")
end
-- 0.9.61: buying what the shopping list says doesn't change the plan or the list (Kerry, Dec 11, Engineering
-- 1 to 75: "Shopping list keeps changing... I buy 8.. it refreshes and says I need 10")
do
  local FA=ForeverArtisan
  local en=loadedFrames["ForeverArtisan_Engineering"].ns
  local c=en.CharRec()
  local saved, savedPicks, savedSkill = c.recipes, c.planPicks, c.skill
  local oPL=FA.ProfessionListLoaded FA.ProfessionListLoaded=function() return false end
  local function R(name,item,gray,re,makes) local r={name=name,itemId=item,grayAt=gray,learned=true,makes=makes or 1,reagents={}}
    for i=1,#re,2 do r.reagents[#r.reagents+1]={id=re[i],n=re[i+1],name="item"..re[i]} end return r end
  c.recipes={
    ["Rough Blasting Powder"]=R("Rough Blasting Powder",4357,40,{2835,1}),
    ["Rough Dynamite"]=R("Rough Dynamite",4358,60,{4357,1,2589,1},2),
    ["Handful of Copper Bolts"]=R("Handful of Copper Bolts",4359,60,{2840,1}),
    ["Rough Copper Bomb"]=R("Rough Copper Bomb",4360,90,{2840,1,4359,1,4357,2,2589,1},2),
    ["Copper Tube"]=R("Copper Tube",4361,110,{2840,2,2880,1}),
    ["Crude Scope"]=R("Crude Scope",4405,120,{4361,1,774,1,4359,1})}
  c.planPicks=nil c.skill=1
  local ids={2835,2589,2840,2880,774,4357,4358,4359,4360,4361,4405}
  local oc={} for _,id in ipairs(ids) do oc[id]=COUNTS[id]; COUNTS[id]=nil end
  local oIP=FA.ItemPrice
  local price={[2835]=10,[2589]=8,[2840]=20,[2880]=10,[774]=5}
  FA.ItemPrice=function(id) return price[id] end
  local function count()
    local st,sh=en.Plan(75)
    local n={} for _,x in ipairs(st) do n[x.r.name]=(n[x.r.name] or 0)+x.crafts for sr,k in pairs(x.sub or {}) do n[sr.name]=(n[sr.name] or 0)+k end end
    local need={} for _,e in ipairs(sh) do if e.id then need[e.id]=e.need end end
    return n, need
  end
  local function same(a,b,what) for k,v in pairs(a) do assert(b[k]==v, what..": "..tostring(k).." was "..tostring(v).." now "..tostring(b[k])) end
    for k,v in pairs(b) do assert(a[k]==v, what..": "..tostring(k).." is new ("..tostring(v)..")") end end
  local n1,need1=count()
  assert(en.Skill()==1 and next(n1), "an Engineering plan from 1")
  -- buy it in three trips: half of everything, then all of it, then a few spare
  for _,f in ipairs({0.5,1,1.3}) do
    for id,n in pairs(need1) do if price[id] then COUNTS[id]=math.floor(n*f) end end
    local n2,need2=count()
    same(n1,n2,"crafts after buying x"..f) same(need1,need2,"needs after buying x"..f)
  end
  -- a real price drop still moves it: copper bars almost free makes bolts and tubes the cheap way up
  price[2840]=1 price[2880]=1
  local n3=count()
  local moved=false for k,v in pairs(n3) do if n1[k]~=v then moved=true end end
  assert(moved, "clearly cheaper: the plan switches")
  FA.ItemPrice=oIP FA.ProfessionListLoaded=oPL
  for _,id in ipairs(ids) do COUNTS[id]=oc[id] end
  c.recipes, c.planPicks, c.skill = saved, savedPicks, savedSkill
  print("0.9.61 buying the list keeps the plan ok")
end
-- 0.9.61: a plan's note on the goals window wraps instead of being cut off (Kerry: "Goals cutting out text again")
do
  local T=ForeverArtisan.Track
  assert(T._WrapRows(100,316)==1 and T._WrapRows(316,316)==2 and T._WrapRows(560,316)==2 and T._WrapRows(700,316)==3 and T._WrapRows(nil,316)==1, "rows a note takes")
  print("0.9.61 goals note wraps ok")
end
-- 0.9.61: a recipe from the basics points to a trainer who takes beginners, not the nearer <Expert Alchemist>
-- who turns them away (Kerry, Alchemy 15: "Sending me to dr marsh for training. He does not train")
do
  local FA=ForeverArtisan
  local V=FA.Vendors
  local oH,oS=V.hitsForLink,V.sortHits
  local marsh={n="Doctor Marsh",t="Expert Alchemist",s="The Apothecarium"}
  local felben={n="Doctor Martin Felben",t="Journeyman Alchemist Trainer",s="The Apothecarium"}
  local plain={n="Some Trainer",s="Elsewhere"}
  local level=15
  V.hitsForLink=function() return { {npc=marsh,item={train=true,sk="Alchemy "..level,p=50}}, {npc=felben,item={train=true,sk="Alchemy "..level,p=45}} } end
  V.sortHits=function(h) return h end -- Marsh is nearer
  local t=FA.TrainableRecipe("Alchemy","Elixir of Minor Strength")
  assert(t and t.npc==felben and t.at==15, "the basics: Felben, not Marsh: "..tostring(t and t.npc and t.npc.n))
  level=140
  t=FA.TrainableRecipe("Alchemy","Elixir of Fire Power")
  assert(t and t.npc==marsh, "past the basics: the nearest one, as before")
  level=15
  V.hitsForLink=function() return { {npc=marsh,item={train=true,sk="Alchemy 15",p=50}} } end
  t=FA.TrainableRecipe("Alchemy","Elixir of Minor Strength")
  assert(t and t.npc==marsh, "nobody else teaches it: still named")
  local o=FA.BasicsFirst({ {npc=marsh},{npc=plain},{npc=felben} })
  assert(o[1].npc==plain and o[2].npc==felben and o[3].npc==marsh, "order kept, high titles last")
  V.hitsForLink,V.sortHits=oH,oS
  print("0.9.61 basics trainer first ok")
end
-- 0.9.61: with a plan popped out, buying everything on its list doesn't turn Track all off: what the plan
-- needs next still shows (Kerry: "Says I need to make 5 more... but nothing is on shopping list")
do
  local FA=ForeverArtisan
  local T=FA.Track
  local oIsOn,oGT=FA.PlanPop.IsOn,GetTime
  local clock=1000 GetTime=function() return clock end
  local oa,ob=COUNTS[990001],COUNTS[990002]
  local function shop() for _,g in ipairs(T.Lines()) do if g.title=="Testplan shopping" then return g end end end
  for _,on in ipairs({true,false}) do
    FA.PlanPop.IsOn=function(p) if p=="Testplan" then return on end return oIsOn(p) end
    COUNTS[990001]=0 COUNTS[990002]=2
    T.TrackAll("Testplan", { {id=990001,name="Vialish",need=5,have=0} })
    assert(shop() and #shop().lines==1, "the list shows")
    COUNTS[990001]=5 T.Lines() clock=clock+60 T.Lines() -- bought, and the done line has dropped off
    assert(not shop(), "bought: the list is empty")
    T.Sync("Testplan", { {id=990001,name="Vialish",need=5,have=5}, {id=990002,name="Rootish",need=10,have=2} })
    local g=shop()
    if on then assert(g and #g.lines==1 and g.lines[1].id==990002 and g.lines[1].have==2 and g.lines[1].want==10, "the plan's next need shows")
    else assert(not g, "no plan on screen: a finished list stays finished") end
    T.UntrackAll("Testplan") clock=clock+60
  end
  FA.PlanPop.IsOn,GetTime=oIsOn,oGT COUNTS[990001],COUNTS[990002]=oa,ob
  print("0.9.61 list follows the plan after it's bought ok")
end
-- 0.9.61: the goals window counts your bags; what's in the bank is noted, and the line stays until it's
-- in your bags (Kerry, Alchemy: 2 Earthroot in the bags, 8 in the bank, 8 needed, and no shopping list)
do
  local FA=ForeverArtisan
  local T=FA.Track
  local oBank,oGT=FA.BankCount,GetTime
  local clock=5000 GetTime=function() return clock end
  local bank={[990011]=8,[990012]=0}
  FA.BankCount=function(id) if bank[id] then return bank[id],true end return oBank(id) end
  local oa,ob=COUNTS[990011],COUNTS[990012]
  COUNTS[990011]=2 COUNTS[990012]=9
  local function shop() for _,g in ipairs(T.Lines()) do if g.title=="Testbank shopping" then return g end end end
  -- the module's "have" counts bags + bank (10 of 8): it used to look finished and never showed
  T.TrackAll("Testbank", { {id=990011,name="Rootish",need=8,have=10}, {id=990012,name="Vialish",need=9,have=9} })
  local g=shop()
  assert(g and #g.lines==1 and g.lines[1].id==990011, "the banked one shows, the one in your bags doesn't")
  local l=g.lines[1]
  assert(l.have==2 and l.want==8 and not l.done and l.note=="8 in bank", "2 / 8 (8 in bank): "..tostring(l.have).." "..tostring(l.note))
  assert(T._LineText(l):find("2 / 8") and T._LineText(l):find("8 in bank"), T._LineText(l))
  clock=clock+60 assert(shop() and #shop().lines==1, "it stays while it's in the bank")
  COUNTS[990011]=10 bank[990011]=0 -- fetched
  T.Lines() clock=clock+60 T.Lines()
  assert(not shop(), "in your bags: done and gone")
  T.UntrackAll("Testbank")
  FA.BankCount,GetTime=oBank,oGT COUNTS[990011],COUNTS[990012]=oa,ob
  print("0.9.61 goals count bags, note the bank ok")
end
-- 0.9.61: a tall note on the Progress tab pushes the plan and the shopping list down instead of running
-- over the first row; capped, the goals window names the next rank's trainer first (Kerry, Alchemy 75 / 75:
-- "text overwriting again. Not showing location of next trainer")
do
  local FA=ForeverArtisan
  for _,m in ipairs({"Alchemy","Blacksmithing","Cooking","Enchanting","Engineering","FirstAid","Leatherworking","Tailoring"}) do
    local src=io.open("ForeverArtisan_"..m.."/UI.lua","rb"):read("*a")
    assert(src:find("p.planBox:SetPoint(\"TOPLEFT\", 0, -100 - shift)",1,true) and src:find("-238 - addPlan * ROW_H - shift",1,true), m..": plan and list move with the note")
    assert(src:find("return RefreshProgressPage(p) end",1,true) and src:find("rows = popRows",1,true), m..": laid out again; next trainer row")
  end
  print("0.9.61 tall note moves the plan; next trainer on goals ok")
end
-- 0.9.61: the skill typed in "Plan to skill" is kept per character (a reload or a new rank doesn't stretch the plan)
do
  for _,m in ipairs({"Alchemy","Blacksmithing","Cooking","Enchanting","Engineering","FirstAid","Leatherworking","Tailoring"}) do
    local ns=loadedFrames["ForeverArtisan_"..m].ns
    local c=ns.CharRec()
    local sk,sp=c.skill,c.planTarget
    local oPL=ForeverArtisan.ProfessionListLoaded ForeverArtisan.ProfessionListLoaded=function() return false end
    local live=ns.Skill()
    if not live then c.skill=75 live=75 end
    ns.SetPlanTarget(live+25)
    assert(ns.PlanTarget()==live+25 and c.planTarget==live+25, m..": kept")
    ns.SetPlanTarget(live) assert(ns.PlanTarget()==nil and c.planTarget==nil, m..": reached: forgotten")
    c.skill,c.planTarget=sk,sp ForeverArtisan.ProfessionListLoaded=oPL
    local src=io.open("ForeverArtisan_"..m.."/UI.lua","rb"):read("*a")
    local _,n=src:gsub("view%.target or %(ns%.PlanTarget and ns%.PlanTarget%(%)%) or default","")
    assert(n==2 and src:find("ns.SetPlanTarget(n)",1,true), m..": the tab and the goals window use it")
  end
  print("0.9.61 plan target kept ok")
end
-- 0.9.62: a specialist (Okothos Ironrager <Armorsmith>) is never the rank trainer, unless their list has the rank
do
  local FA=ForeverArtisan
  local V=FA.Vendors
  local oH, oS, oT, oN = V.hitsForLink, V.sortHits, V.trainers, V.nearestTrainer
  local okothos={ n="Okothos Ironrager", t="Armorsmith", key="trainer:okothos", s="Valley of Honor", z="Orgrimmar", m=1454, x=75, y=34 }
  local saru={ n="Saru Steelfury", t="Blacksmithing Trainer", key="trainer:saru", s="Valley of Honor", z="Orgrimmar", m=1454, x=82, y=23 }
  local lists={}
  V.hitsForLink=function(_, key) return lists[key] or {} end
  V.sortHits=function(h) return h end
  -- no list has Journeyman: the nearest trainer who can teach it, never the Armorsmith next door
  V.trainers=function(p) if p=="Blacksmithing" then return {{npc=okothos},{npc=saru}} end return {} end
  local where, _, npc = FA.RankTrainer("Blacksmithing", "Journeyman")
  assert(npc==saru, "skip the Armorsmith: "..tostring(where))
  V.trainers=function(p) if p=="Blacksmithing" then return {{npc=okothos}} end return {} end
  where, _, npc = FA.RankTrainer("Blacksmithing", "Journeyman")
  assert(npc==nil, "only the Armorsmith met: nobody, not him: "..tostring(where))
  -- the Blacksmithing module falls back to its own advice, not Okothos
  local bns=loadedFrames["ForeverArtisan_Blacksmithing"].ns
  local w2, _, n2 = bns.TrainerFor("Journeyman")
  assert(n2==nil and not tostring(w2):find("Okothos",1,true), "Blacksmithing tab: "..tostring(w2))
  -- his saved list has the rank: then he counts
  lists["Journeyman Blacksmithing"]={{npc=okothos}}
  assert(FA.ListsRank(okothos, "Blacksmithing", "Journeyman") and FA.TrainerCanTeach(okothos, "Journeyman", false, "Blacksmithing"), "listed: ok")
  where, _, npc = FA.RankTrainer("Blacksmithing", "Journeyman")
  assert(npc==okothos, "listed rank: "..tostring(where))
  lists={}
  -- titles in every profession; a Master Axesmith is not a Master trainer
  for _, title in ipairs({"Armorsmith","Weaponsmith","Master Axesmith","Master Hammersmith","Master Swordsmith",
      "Dragonscale Leatherworker","Elemental Leatherworker","Tribal Leatherworker","Gnome Engineering Trainer","Gnomish Engineer","Goblin Engineering Trainer",
      "Master Gnome Engineer","Master Goblin Engineer","Master Dragonscale Leatherworker","Master Elemental Leatherworker",
      "Master Tribal Leatherworker","Tribal Leatherworking Trainer","Master Shadoweave Tailor"}) do
    assert(FA.SpecialistTrainer({t=title}), title)
    assert(FA.TrainerCanTeach({n="X", t=title}, "Artisan", true, "Blacksmithing")==false, title.." can't teach Artisan")
  end
  for _, title in ipairs({"Blacksmithing Trainer","Master Blacksmith","Expert Leatherworker","Engineering Trainer","Artisan Tailor",
      "Master Tailor","Master Engineer","Master Leatherworking Trainer","Master Alchemist","Expert Blacksmith"}) do
    assert(not FA.SpecialistTrainer({t=title}), title.." is a rank trainer")
  end
  -- the title-rank fallback skips a Master Hammersmith whose list shows a lower rank
  local ham={ n="Hammer Guy", t="Master Hammersmith", key="trainer:ham", m=1, x=1, y=1 }
  lists["Expert Blacksmithing"]={{npc=ham}}
  V.trainers=function() return {} end
  where, _, npc = FA.RankTrainer("Blacksmithing", "Artisan")
  assert(npc==nil, "Hammersmith is not an Artisan trainer: "..tostring(where))
  lists={}
  -- nearestTrainer (learning the profession) skips specialists too
  V.hitsForLink, V.sortHits, V.trainers = oH, oS, oT
  local cns=loadedFrames["ForeverArtisan_Contacts"].ns
  local oNT=cns.NearestTrainerHits
  cns.NearestTrainerHits=function() return {{npc=okothos},{npc=saru}} end
  assert(V.nearestTrainer("Blacksmithing")==saru, "nearest: skip the Armorsmith")
  cns.NearestTrainerHits=function() return {{npc=okothos}} end
  assert(V.nearestTrainer("Blacksmithing")==nil, "nearest: only the Armorsmith: nobody")
  cns.NearestTrainerHits=oNT
  V.nearestTrainer=oN
  -- Undercity, Artisan Tailoring: Josephine Lister <Master Shadoweave Tailor> is nearer than Daryl Stack, not his stand-in
  local jos={ n="Josephine Lister", t="Master Shadoweave Tailor", key="trainer:jos", m=1458, x=86, y=22 }
  local daryl={ n="Daryl Stack", t="Master Tailor", key="trainer:daryl", m=1424, x=64, y=21 }
  V.hitsForLink, V.sortHits = function() return {} end, function(h) return h end
  V.trainers=function(p) if p=="Tailoring" then return {{npc=jos},{npc=daryl}} end return {} end
  where, _, npc = FA.RankTrainer("Tailoring", "Artisan")
  assert(npc==daryl, "Artisan Tailoring: Daryl, not the Shadoweave tailor: "..tostring(where))
  V.hitsForLink, V.sortHits, V.trainers = oH, oS, oT
  print("0.9.62 specialist trainers skipped for ranks ok")
end
-- 0.9.62: Forever's rank spellings on trainer lists ("Journeyman Blacksmith", "Apprentice Engineer") count
do
  local FA=ForeverArtisan
  local V=FA.Vendors
  local oH, oS, oT, oSe = V.hitsForLink, V.sortHits, V.trainers, V.search
  local snarl={ n="Snarl", t="Expert Blacksmith", key="trainer:snarl", s="Valley of Honor", m=1454, x=79.5, y=23.1 }
  local okothos={ n="Okothos Ironrager", t="Armorsmith", key="trainer:okothos", m=1454, x=79.8, y=24 }
  local lists={ ["journeyman blacksmith"]={{npc=snarl}} }
  V.hitsForLink=function(_, key) return lists[(key or ""):lower()] or {} end
  V.sortHits=function(h) return h end
  V.trainers=function() return {{npc=okothos}} end
  local where, _, npc = FA.RankTrainer("Blacksmithing", "Journeyman")
  assert(npc==snarl and where=="Snarl, Valley of Honor", "Snarl's list counts: "..tostring(where))
  assert(FA.ListsRank(snarl, "Blacksmithing", "Journeyman"), "ListsRank: Journeyman Blacksmith")
  for prof, line in pairs({ Alchemy="Journeyman Alchemist", Engineering="Apprentice Engineer", Cooking="Journeyman Cook",
      Tailoring="Journeyman Tailoring", Enchanting="Expert Enchanting", Leatherworking="Journeyman Leatherworking" }) do
    assert(FA.IsRankLine(line, prof, (line:match("^(%a+)"))), line)
  end
  assert(not FA.IsRankLine("Journeyman Blacksmith", "Alchemy", "Journeyman"), "other profession")
  assert(not FA.IsRankLine("Apprentice Blacksmith", "Blacksmithing", "Journeyman"), "other rank")
  -- learning the profession: a trainer whose list says "Apprentice Blacksmith"
  local dwukk={ n="Dwukk", t="Journeyman Blacksmith", key="trainer:dwukk", m=1411, x=52, y=40 }
  V.search=function() return {{ npc=dwukk, ranks={"Apprentice Blacksmith"} }} end
  local bns=loadedFrames["ForeverArtisan_Blacksmithing"].ns
  assert(bns.LearnFrom()==dwukk, "LearnFrom: Apprentice Blacksmith")
  V.hitsForLink, V.sortHits, V.trainers, V.search = oH, oS, oT, oSe
  print("0.9.62 Forever rank spellings ok")
end
-- 0.9.62: with no trainer known, the Journeyman advice says who teaches it (not "any trainer")
do
  for m, noun in pairs({ Alchemy="Alchemist", Blacksmithing="Blacksmith", Enchanting="Enchanter", Engineering="Engineer", Leatherworking="Leatherworker", Tailoring="Tailor" }) do
    local f=io.open(ROOT.."/ForeverArtisan_"..m.."/"..m..".lua"); local src=f:read("*a"); f:close()
    assert(not src:find("Journeyman: any "..m.." trainer",1,true), m..": old advice")
    local _, c = src:gsub("Journeyman: a trainer titled Expert "..noun.." or higher %(needs 50, level 10%)%.", "")
    assert(c==2, m..": both factions")
  end
  print("0.9.62 Journeyman advice ok")
end
-- 0.9.63: QuestieDB both ways: GetLibQuestieDB (new) first, the LibQuestieDB global (old) as fallback
do
  local FA=ForeverArtisan
  local oG, oL = rawget(_G,"GetLibQuestieDB"), rawget(_G,"LibQuestieDB")
  local lib={ contractVersion=7, Npc={ GetAllIds=function() return {} end }, Item={ vendors=function() end } }
  local asked={}
  -- new way only (the global gone)
  LibQuestieDB=nil
  GetLibQuestieDB=function(c, name) asked[#asked+1]={c,name}; if c>=1 and c<=7 then return lib end return nil, "refused" end
  FA.QDB.Reset()
  assert(FA.QDB.Lib()==lib, "new way: the library")
  assert(asked[1][1]==3 and asked[1][2]=="ForeverArtisan_Core", "asks for contract 3 by name: "..tostring(asked[1][2]))
  assert(FA.QDB.Lib()==lib and #asked==1, "asked once, then kept")
  assert(FA.QDB.Present(), "present the new way")
  -- both: the new way wins, the global isn't touched (it may warn the player once it's going away)
  LibQuestieDB=setmetatable({}, { __index=function() error("read the old global") end })
  FA.QDB.Reset(); asked={}
  assert(FA.QDB.Lib()==lib and #asked==1, "both: the new way")
  -- the new way refuses our contract: nothing, and Questie counts as installed but incompatible
  local refusals=0
  GetLibQuestieDB=function() refusals=refusals+1 return nil, "QuestieDB contract mismatch" end
  FA.QDB.Reset()
  assert(FA.QDB.Lib()==nil and FA.QDB.Present(), "refused: nil, still present")
  FA.QDB.Lib(); FA.QDB.Lib()
  assert(refusals==1, "refused: asked once, not on every lookup ("..refusals..")")
  local cns=loadedFrames["ForeverArtisan_Contacts"].ns
  cns.QuestieReset()
  local st=cns.QuestieStatus(); assert(st=="incompatible", "refused: incompatible, got "..tostring(st))
  -- old way only (an older QuestieDB)
  GetLibQuestieDB=nil
  LibQuestieDB={ contractVersion=3, RequireContract=function(v) return v>=1 and v<=3 end }
  FA.QDB.Reset()
  assert(FA.QDB.Lib()==LibQuestieDB and FA.QDB.Present(), "old way still works")
  -- neither
  LibQuestieDB=nil; FA.QDB.Reset(); cns.QuestieReset()
  assert(FA.QDB.Lib()==nil and not FA.QDB.Present(), "neither: missing")
  GetLibQuestieDB, LibQuestieDB = oG, oL; FA.QDB.Reset(); cns.QuestieReset()
  print("0.9.63 QuestieDB both ways ok")
end
-- 0.9.63: mobs inside a dungeon get its name and a waypoint to its entrance
do
  local FA=ForeverArtisan
  local oG, oL = rawget(_G,"GetLibQuestieDB"), rawget(_G,"LibQuestieDB")
  local npcs={
    [14354]={name="Pusillin", sp={[10026]={{-1,-1}}}, zone=2557},          -- an alternative area of Dire Maul
    [9045]={name="Scarshield Acolyte", sp={[1583]={{-1,-1}}}, zone=1583},  -- Blackrock Spire itself
    [8001]={name="Outdoor Wolf", sp={[1583]={{-1,-1}}, [17]={{40,50}}}, zone=17}, -- outdoors wins
    [7777]={name="Nowhere Mob", sp={[9999]={{-1,-1}}}, zone=9999},          -- unknown dungeon: no place
  }
  local function field(k) return function(id) return npcs[id] and npcs[id][k] end end
  local lib={ contractVersion=7,
    Npc={ name=field("name"), subName=function() end, friendlyToFaction=function() end, spawns=field("sp"), zoneID=field("zone") },
    Item={ vendors=function() end, npcDrops=function(id) return id==18333 and {14354,9045} or nil end, name=function() return "Test Mat" end },
    Support={ Get=function(n) return n=="ZoneDB" and { private={
      areaIdToUiMapId="return {[357]=1444,[51]=1428,[46]=1427,[17]=1413}",
      dungeons={ [2557]={"Dire Maul",nil,357,{{357,62.1,30.2}}}, [1583]={"Blackrock Spire",{10003},51,{{51,34.9,83.9},{46,21,37.9}}} } } } or nil end } }
  LibQuestieDB=nil; GetLibQuestieDB=function() return lib end
  -- Pusillin's area 10026 isn't listed: his zoneID (Dire Maul) is
  FA.QDB.Reset()
  local p=FA.QDB.Npc(14354)
  assert(p and p.z=="Dire Maul" and p.m==1444 and p.x==62.1 and p.y==30.2 and p.dungeon, "Pusillin: Dire Maul, its door in Feralas")
  local a=FA.QDB.Npc(9045)
  assert(a and a.z=="Blackrock Spire" and a.m==1428 and a.x==34.9, "Blackrock Spire: its first entrance")
  local w=FA.QDB.Npc(8001)
  assert(w and w.m==1413 and w.x==40 and not w.dungeon, "an outdoor spawn wins over a dungeon one")
  local n=FA.QDB.Npc(7777)
  assert(n and not n.m and not n.z, "a dungeon QuestieDB doesn't list: no place, as before")
  -- what a player reads
  local line=FA.QuestieMaterial(18333)
  assert(line and line:find("Pusillin, Dire Maul",1,true) and line:find("Scarshield Acolyte, Blackrock Spire",1,true), "drops line names the dungeons: "..tostring(line))
  -- an older QuestieDB without the dungeon table: as before
  lib.Support.Get=function() return { private={ areaIdToUiMapId="return {[17]=1413}" } } end
  FA.QDB.Reset()
  assert(not FA.QDB.Npc(14354).m, "no dungeon table: no place")
  GetLibQuestieDB, LibQuestieDB = oG, oL; FA.QDB.Reset()
  print("0.9.63 dungeon places ok")
end
-- 0.9.63: when Questie changes QuestieDB's NPCs (the Darkmoon Faire moves), FA reads them again
do
  local FA=ForeverArtisan
  local oG, oL = rawget(_G,"GetLibQuestieDB"), rawget(_G,"LibQuestieDB")
  local spot={[12]={{40,70}}} -- Elwynn
  local cb, regName
  local lib={ contractVersion=7,
    RegisterCorrectionsChangedCallback=function(name, fn) regName, cb = name, fn end,
    Npc={ name=function() return "Faire Vendor" end, subName=function() end, friendlyToFaction=function() return "AH" end,
      spawns=function() return spot end },
    Support={ Get=function() return { private={ areaIdToUiMapId="return {[12]=1429,[215]=1412}" } } end } }
  LibQuestieDB=nil; GetLibQuestieDB=function() return lib end
  FA.QDB.Reset()
  assert(FA.QDB.Npc(14828).m==1429, "Elwynn first")
  assert(regName=="ForeverArtisan_Core" and type(cb)=="function", "subscribes by name")
  spot={[215]={{36,38}}} -- Questie moves the Faire to Mulgore
  assert(FA.QDB.Npc(14828).m==1429, "cached until QuestieDB says so")
  cb({Quest=true})
  assert(FA.QDB.Npc(14828).m==1429, "a quest change keeps NPCs")
  cb({Npc=true})
  local n=FA.QDB.Npc(14828)
  assert(n.m==1412 and n.x==36, "read again after an NPC change: Mulgore")
  -- an older QuestieDB without the callback: no error, as before
  lib.RegisterCorrectionsChangedCallback=nil
  FA.QDB.Reset()
  assert(FA.QDB.Lib()==lib, "no callback: still works")
  GetLibQuestieDB, LibQuestieDB = oG, oL; FA.QDB.Reset()
  print("0.9.63 Questie changes refresh ok")
end
-- 0.9.63: a module turned off for this character in WoW's AddOns list shows "Off", not "Reload to apply"
do
  local FA=ForeverArtisan
  local oIL, oES = C_AddOns.IsAddOnLoaded, C_AddOns.GetAddOnEnableState
  -- Aunt Banks: the game didn't load Alchemy at login, but asking by name ("Aunt") says "on"
  C_AddOns.IsAddOnLoaded=function(n) return n~="ForeverArtisan_Alchemy" end
  C_AddOns.GetAddOnEnableState=function() return 2 end
  assert(FA.ModuleEnabled("ForeverArtisan_Alchemy")==false, "not loaded at login: off for this character")
  assert(FA.ModuleEnabled("ForeverArtisan_Cooking")==true, "loaded: on")
  C_AddOns.IsAddOnLoaded, C_AddOns.GetAddOnEnableState = oIL, oES
  print("0.9.63 modules off for this character ok")
end
-- 0.9.63: a recipe that only drops (or comes from a quest) isn't listed under "Vendors"
do
  local FA=ForeverArtisan
  local oCS=FA.ContactsSearch
  local npc={ n="Grizzle", z="Blackrock Depths", m=1427, x=34.8, y=85.3 }
  FA.ContactsSearch=function() return {
    { id=11610, npc=npc, how="drop", left="Plans: Dark Iron Pulverizer", right="Drops from Grizzle, Blackrock Depths  ·  Questie" },
    { id=11611, npc={ n="Lokhtos" }, how="sold", left="Plans: Dark Iron Sunderer", right="Sold by Lokhtos" },
    { id=11612, npc={ n="Questgiver" }, how="quest", left="Plans: Dark Iron Rifle", right="Quest from Questgiver" },
  } end
  local got={}
  for _,g in ipairs(FA.SearchAll("dark iron")) do got[g.key]=g end
  assert(got.drops and got.drops.title=="Drops and quest rewards" and #got.drops.rows==2, "drops and quests get their own heading")
  assert(got.contacts and #got.contacts.rows==1 and got.contacts.rows[1].left:find("Sunderer",1,true), "Vendors keeps only what's sold")
  FA.ContactsSearch=function() return { { id=11610, npc=npc, how="drop", left="Plans: Dark Iron Pulverizer", right="Drops" } } end
  got={}
  for _,g in ipairs(FA.SearchAll("pulverizer")) do got[g.key]=g end
  assert(got.drops and not got.contacts, "drop only: no Vendors heading at all")
  FA.ContactsSearch=oCS
  print("0.9.63 search drops heading ok")
end
-- 0.9.63: a long search row drops its last "  ·  " parts before cutting words (Kerry Dec 23:
-- "Pattern: Filigreed Shadow Leg..." and "...Shadowfang Keep  ·  Q...")
do
  local rows={}
  for _,f in ipairs(frames) do
    local l,r=rawget(f,"left"),rawget(f,"right")
    if type(l)=="table" and type(r)=="table" and rawget(f,"icon") and f._w==428 then
      rows[#rows+1]=f
      for _,fs in ipairs({l,r}) do
        rawset(fs,"SetWidth",function(x,w) rawset(x,"_fw",w) end)
        rawset(fs,"GetStringWidth",function(x) local n=#((x._text or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""))*6 local fw=rawget(x,"_fw") if fw and fw>0 and fw<n then return fw end return n end)
      end
    end
  end
  local GRAY="|cff9d9d9d"
  local oSA=ForeverArtisan.SearchAll
  ForeverArtisan.SearchAll=function() return {{ key="drops", title="Drops and quest rewards", total=1, more=0, rows={
    { id=4352, npc={n="Fel Steed"}, left="Pattern: Filigreed Shadow Leggings", right=GRAY.."Drops from Fel Steed, Shadowfang  ·  Questie|r" } } }} end
  run("FOREVERARTISAN","find filigreed")
  ForeverArtisan.SearchAll=oSA
  local hit
  for _,f in ipairs(rows) do if f._shown and rawget(f,"data") then hit=f end end
  assert(hit, "row shown")
  local lw=rawget(hit.left,"_fw") or hit.left:GetStringWidth()
  assert(lw>=#"Pattern: Filigreed Shadow Leggings"*6, "the whole name shows: "..tostring(lw))
  local rt=hit.right._text
  assert(rt:find("Drops from Fel Steed, Shadowfang",1,true) and not rt:find("Questie",1,true), "the Questie tag went first: "..rt)
  assert(rt:sub(-2)=="|r", "color still closed")
  assert(lw+hit.right:GetStringWidth()<=428-22-10, "fits")
  run("FOREVERARTISAN","find")
  _G.ForeverArtisanPanel:Hide()
  print("0.9.63 long search rows ok")
end
-- 0.9.63: under "Drops and quest rewards" every row says where the same way: "Drops from" goes, since
-- the heading says it (Kerry Dec 23: one short row between two "Drops from" rows read oddly)
do
  local FA=ForeverArtisan
  local GRAY="|cff9d9d9d"
  local oCS=FA.ContactsSearch
  FA.ContactsSearch=function() return {
    { id=1, npc={n="Bloodmage Thalnos"}, how="drop", left="Pattern: Filigreed Shadow Gown", right=GRAY.."Drops from Bloodmage Thalnos, Scarlet Monastery  ·  Questie|r" },
    { id=3, npc={n="Fel Steed"}, how="drop", left="Pattern: Short", right=GRAY.."Drops from Fel Steed, Shadowfang Keep  ·  Questie|r" },
    { id=4, how="drop", left="Pattern: Many", right=GRAY.."Drops from 23 kinds of mobs  ·  Questie|r" },
    { id=2, npc={n="Giver"}, how="quest", left="Plans: X", right=GRAY.."Quest from Giver, Town  ·  Questie|r" } } end
  local dg
  for _,g in ipairs(FA.SearchAll("filigreed")) do if g.key=="drops" then dg=g end end
  local by={} for _,r in ipairs(dg.rows) do by[r.id]=r.right end
  assert(by[1]==GRAY.."Bloodmage Thalnos, Scarlet Monastery  ·  Questie|r", "long row: "..by[1])
  assert(by[3]==GRAY.."Fel Steed, Shadowfang Keep  ·  Questie|r", "short row the same way: "..by[3])
  assert(by[4]==GRAY.."Drops from 23 kinds of mobs  ·  Questie|r", "a count keeps its words: "..by[4])
  assert(by[2]==GRAY.."Quest: Giver, Town  ·  Questie|r", "quest: "..by[2])
  -- searching again (same rows) doesn't eat more words
  for _,g in ipairs(FA.SearchAll("filigreed")) do if g.key=="drops" then dg=g end end
  assert(dg.rows[1].right==GRAY.."Bloodmage Thalnos, Scarlet Monastery  ·  Questie|r", "again: same")
  -- drawn: the whole name, nothing cut
  local rows={}
  for _,f in ipairs(frames) do
    if type(rawget(f,"left"))=="table" and type(rawget(f,"right"))=="table" and rawget(f,"icon") and f._w==428 then rows[#rows+1]=f end
  end
  run("FOREVERARTISAN","find filigreed")
  FA.ContactsSearch=oCS
  local hit
  for _,f in ipairs(rows) do if f._shown and rawget(f,"data") and f.data.id==1 then hit=f end end
  assert(hit, "row shown")
  local lw=rawget(hit.left,"_fw") or hit.left:GetStringWidth()
  assert(lw>=#"Pattern: Filigreed Shadow Gown"*6, "the whole name shows: "..tostring(lw))
  assert(hit.right._text==GRAY.."Bloodmage Thalnos, Scarlet Monastery|r", "tag dropped to fit: "..hit.right._text)
  run("FOREVERARTISAN","find")
  _G.ForeverArtisanPanel:Hide()
  print("0.9.63 drops rows same wording ok")
end
-- 0.9.63: a search right after login or /reload reads Questie's recipe list now instead of waiting 12 s
do
  local FA=ForeverArtisan
  local oG, oL, oT = rawget(_G,"GetLibQuestieDB"), rawget(_G,"LibQuestieDB"), C_Timer
  local items={ [5]={ name="Recipe: Test Stew", class=9 } }
  local lib={ contractVersion=7,
    Npc={ name=function() end, friendlyToFaction=function() end, spawns=function() end },
    Item={ GetAllIds=function() return {5} end, class=function(id) return items[id] and items[id].class end,
      name=function(id) return items[id] and items[id].name end, vendors=function() end, npcDrops=function() end },
    Support={ Get=function() return { private={ areaIdToUiMapId="return {}" } } end } }
  LibQuestieDB=nil; GetLibQuestieDB=function() return lib end
  -- saved from an earlier session: ready the moment you search
  FA.QDB.Reset()
  ForeverArtisanSettings.questieRecipes={ version=FA.QDB.Version(), contract=7, index={["Recipe: Test Stew"]=5}, mats={}, vendors={} }
  assert(FA.QDB.IndexState()=="none", "not read yet (the 12 s wait)")
  FA.SearchAll("stew")
  assert(FA.QDB.IndexState()=="ready", "a search reads the saved list")
  -- first time after a Questie update: reads in the background, then the search redraws
  local queue={}
  C_Timer={ After=function(_, fn) queue[#queue+1]=fn end }
  FA.QDB.Reset()
  local redraws=0
  local oRS=FA.RefreshSearch; FA.RefreshSearch=function() redraws=redraws+1 end
  FA.SearchAll("stew")
  assert(FA.QDB.IndexState()=="ready" or FA.QDB.IndexState()=="building", "started")
  while #queue>0 do local fn=table.remove(queue,1); fn() end
  assert(FA.QDB.IndexState()=="ready", "done")
  assert(redraws>=1, "the search redrew when it was done")
  FA.RefreshSearch=oRS
  -- Questie off: nothing read
  C_Timer=oT
  ForeverArtisanContactsDB.settings.questieOff=true; FA.QDB.Reset()
  FA.SearchAll("stew")
  assert(FA.QDB.IndexState()=="none", "Questie off: not read")
  ForeverArtisanContactsDB.settings.questieOff=nil
  GetLibQuestieDB, LibQuestieDB = oG, oL; FA.QDB.Reset()
  print("0.9.63 search reads Questie at once ok")
end
-- 0.9.64: an item saved in an equipment set says "Keep: in your X set" in place of the disenchant verdict
do
  local FA=ForeverArtisan
  local oldGI, oldAH, oldES = GetItemInfo, FA.AHPrice, rawget(_G,"C_EquipmentSet")
  GetItemInfo=function(item)
    local id=type(item)=="number" and item or tonumber(tostring(item):match("item:(%d+)") or item)
    if id==9001 then return "Test Vest",nil,2,20,15,"Armor","Cloth",1,"INVTYPE_CHEST",134400,40,4 end
    return oldGI(item)
  end
  local PR={[10940]=100,[10938]=300}
  FA.AHPrice=function(id) return PR[id] end
  PR[9001]=math.floor(FA.DisenchantValue(9001)/3) -- disenchanting wins
  local sets={}
  C_EquipmentSet={ GetEquipmentSetIDs=function() local t={} for i in ipairs(sets) do t[#t+1]=i end return t end,
    GetItemIDs=function(i) return sets[i].ids end, GetEquipmentSetInfo=function(i) return sets[i].name end }
  local function tip()
    local lines={} local tt={AddLine=function(_,a) lines[#lines+1]=a end, AddDoubleLine=function(_,a,b) lines[#lines+1]=a.." = "..b end}
    FA.DisenchantTipLines(tt, 9001) return table.concat(lines,"\n") end
  -- no sets: the usual verdict
  local t=tip()
  assert(t:find("Worth more disenchanted") and not t:find("Keep:"), "no set: verdict: "..t)
  -- in a set that doesn't hold it: still the verdict
  sets[1]={ name="Shadow", ids={ [1]=-1, [5]=1234 } }
  assert(tip():find("Worth more disenchanted"), "other items only: verdict")
  -- in one set: keep line, no verdict; the Disenchant and Sold lines stay
  sets[1].ids[5]=9001
  t=tip()
  assert(t:find("Keep: in your Shadow set",1,true), "one set: "..t)
  assert(not t:find("Worth more") and not t:find("About even"), "no verdict with a keep line: "..t)
  assert(t:find("Disenchant") and t:find("Sold as it is"), "the math stays: "..t)
  -- two sets, three sets
  sets[2]={ name="Heal", ids={ [5]=9001 } }
  assert(tip():find("Keep: in your Shadow and Heal sets",1,true), "two sets")
  sets[3]={ name="Fishing", ids={ [5]=9001 } }
  assert(tip():find("Keep: in 3 of your sets (Shadow, Heal, Fishing)",1,true), "three sets")
  -- the game without the equipment manager: the usual verdict, no error
  C_EquipmentSet=nil
  assert(tip():find("Worth more disenchanted"), "no API: verdict")
  C_EquipmentSet=oldES; GetItemInfo=oldGI; FA.AHPrice=oldAH
  print("0.9.64 gear set keep line ok")
end
-- 0.9.64: a vendor's stack price says how many it's for ("60s for 5"), everywhere a Trade Contacts price shows
do
  local cns=loadedFrames["ForeverArtisan_Contacts"].ns
  local oC=rawget(_G,"GetCoinTextureString"); GetCoinTextureString=nil
  assert(cns.Money({ p=6000, stack=5 })=="60s for 5", "stack: "..cns.Money({ p=6000, stack=5 }))
  assert(cns.Money({ p=6000 })=="60s", "single: "..cns.Money({ p=6000 }))
  assert(cns.Money({ p=6000, stack=1 })=="60s", "stack of 1: no 'for'")
  assert(cns.Money({ p=12345, stack=20 })=="1g 23s 45c for 20", "g s c: "..cns.Money({ p=12345, stack=20 }))
  assert(cns.Money({ cur="30 Merchant's Favor", stack=5 })=="30 Merchant's Favor for 5", "currency stack")
  assert(cns.Money({ p=0, stack=5 })=="free", "free stays free")
  assert(cns.Money({})=="?", "no price")
  GetCoinTextureString=function(c) return "<"..c..">" end
  assert(cns.Money({ p=6000, stack=5 })=="<6000> for 5", "coin icons: "..cns.Money({ p=6000, stack=5 }))
  local d=cns.DetailText({ n="Quartermaster", z="Eastern Plaguelands", x=81.6, y=58.4, age=0 }, { n="Enriched Manna Biscuit", p=6000, stack=5 })
  assert(d:find("Enriched Manna Biscuit  <6000> for 5",1,true), "detail text: "..d)
  GetCoinTextureString=oC
  print("0.9.64 vendor stack price ok")
end
print("SUITE OK")
