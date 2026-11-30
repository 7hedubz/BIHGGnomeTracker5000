local root=arg[1]or'.'
local testdir=arg[0]:match('^(.*)/')or'tests'
local function regression(A,event,tick,clock,units,transition)
 units.target=nil;A.ClearNearby();local now=clock()
 for i=1,100 do
  A.NearbyNotice('Player-grow-'..i,'Contact'..i..'-Surname-Realm',i%3==0 and'Gnome'or'Human','Alliance',now,false,true,60,'Mage')
 end
 A.RefreshNearby(now)
 local entries=A.NearbyList(now)
 assert(#A.nearbyRows>=100,'overlay must grow beyond eight rows to show ALL current contacts')
 assert(A.nearbyFrame:GetWidth()==340 and A.nearbyFrame:GetHeight()==2228,'100 contacts grow vertically without a screen-height cap')
 assert(not A.nearbyButtons.previous and not A.nearbyButtons.next,'no paging controls remain')
 for i,e in ipairs(entries)do
  local row=A.nearbyRows[i]
  assert(row.data==e and row.displayFrame:IsShown(),'every sorted contact is displayed')
  assert(row.displayFrame:GetWidth()==332 and row.displayFrame.mouse==false,'rows remain compact passive displays')
  assert(row.hitFrame.parent==A.nearbyClickLayer and row.hitFrame.attrs.macrotext1==A.TargetMacro(e.name),'separate sibling hits target complete identities')
 end
 assert(not rawget(A.nearbyFrame,'protected'),'display must not inherit secure protection')
 A.nearbyFrame.left=120;A.nearbyFrame.top=800;A.nearbyFrame.GetEffectiveScale=function()return 0.75 end
 A.RefreshNearby(now)
 assert(A.nearbyClickLayer.coords[2]==A.nearbyFrame.parent and A.nearbyClickLayer.coords[4]==120*0.75 and A.nearbyClickLayer.coords[5]==800*0.75,'grown offscreen hit layer stays aligned at non-unit scale')
 assert(A.nearbyClickLayer:GetHeight()==A.nearbyFrame:GetHeight(),'grown hit layer covers the full uncapped display height')
 local pool={};for i,row in ipairs(A.nearbyRows)do pool[i]=row end
 local oldMacro=pool[1].hitFrame.attrs.macrotext1
 transition(true)
 for i=101,125 do A.NearbyNotice('Player-grow-'..i,'Combat'..i..'-Surname-Realm','Gnome','Alliance',now+1,false,true,55,'Rogue')end
 A.RefreshNearby(now+1)
 assert(#A.nearbyRows==125 and A.nearbyCount==125 and A.nearbyFrame:GetHeight()==2778,'combat arrivals grow the entire live display')
 assert(not A.nearbyClickLayer:IsVisible()and pool[1].hitFrame.attrs.macrotext1==oldMacro,'combat keeps stale native actions concealed and untouched')
 for i=101,125 do
  local row=A.nearbyRows[i]
  assert(row.data and row.displayFrame:IsShown()and not rawget(row,'hitFrame')and not rawget(row.displayFrame,'protected'),'new combat slots are display-only without secure construction')
 end
 transition(false);event('PLAYER_REGEN_ENABLED')
 entries=A.NearbyList(now+1)
 assert(A.nearbyClickLayer:IsVisible(),'regen exposes refreshed actions')
 for i,e in ipairs(entries)do
  local row=A.nearbyRows[i]
  assert(row.hitFrame.attrs.macrotext1==A.TargetMacro(e.name),'regen binds every current full identity including combat-born slots')
 end
 local grown=A.nearbyRows[125]
 A.ClearNearby()
 assert(A.nearbyFrame:GetHeight()==24 and #A.nearbyRows==125,'clearing shrinks height but preserves pooled rows')
 for _,row in ipairs(A.nearbyRows)do
  assert(not row.displayFrame:IsShown()and not row.hitFrame:IsShown()and not row.hitFrame.attrs.type1 and not row.hitFrame.attrs.macrotext1,'all unused native actions are cleared')
 end
 A.ToggleNearby(false)
 local binds=0;local bind=A.BindTargetButton
 A.BindTargetButton=function(...)binds=binds+1;return bind(...)end
 for i=1,140 do A.NearbyNotice('Player-hidden-'..i,'Hidden'..i..'-Realm','Human','Alliance',now,false,true,40,'Warrior')end
 for i=1,10 do A.RefreshNearby(now+i/10)end
 assert(binds==0 and #A.nearbyRows==125,'hidden arrival scans neither bind nor construct rows')
 A.ToggleNearby(true)
 assert(#A.nearbyRows==140 and A.nearbyRows[125]==grown and A.nearbyRows[1]==pool[1],'restore grows as needed and reuses existing pooled slots')
 A.BindTargetButton=bind
 A.nearbyButtons.collapse.scripts.OnClick()
 assert(A.nearbyFrame:GetHeight()==24 and not A.nearbyClickLayer:IsVisible(),'collapse hides all contacts and actions')
 A.nearbyButtons.collapse.scripts.OnClick()
 assert(A.nearbyFrame:GetHeight()==3108 and A.nearbyClickLayer:IsVisible(),'expand restores every contact, not a page')
 A.RefreshNearby(now+A.NEARBY_TTL+1)
 assert(A.nearbyCount==0 and A.nearbyFrame:GetHeight()==24 and not A.nearbyClickLayer:IsVisible(),'TTL expiry clears all rows and restores compact empty header')
 for _,row in ipairs(A.nearbyRows)do assert(not row.data and row.level.text==''and row.class.text==''and not row.hitFrame.attrs.macrotext1,'expired pooled metadata/actions are empty')end
 print('PASS nearby_growth: 100 contacts, 125 combat rows, lazy regen hits, full identities, 140 restored rows, pool reuse, collapse/expand, hidden no binds, TTL cleanup')
end
local env=setmetatable({arg={[0]=testdir..'/integration.lua',[1]=root,[2]='notifications'}},{__index=_G})
env.loadfile=function(path)
 if path==testdir..'/notifications.lua'then return function()return regression end end
 local chunk,err=loadfile(path);if chunk then setfenv(chunk,env)end;return chunk,err
end
assert(env.loadfile(testdir..'/integration.lua'))()
