-- Actual-TOC personal HK attribution regressions; all native/public sends mocked.
if arg[2]~='honor_correlation_callback'then
 local base=arg[0]:match('^(.*)/')or'tests';local original=loadfile
 arg[2]='honor_correlation_callback';local test=assert(original(base..'/honor_correlation.lua'))();arg[2]='encounters'
 loadfile=function(path,...)if path==base..'/encounters.lua'then return function()return test end end;return original(path,...)end
 return assert(original(base..'/integration.lua'))()
end
return function(A,event,tick,clock,units)
 local hk=10;GetPVPLifetimeStats=function()return hk,0 end
 UnitIsFriend=function(_,u)return units[u]and units[u].friendly==true or false end
 local serial=0
 local function start()
  serial=serial+1;clock(clock()+30);units.party1=nil;units.focus=nil;units.mouseover=nil;units.target=nil
  A.ResetHonorEvidence(clock());A.plates={};A.ClearNearby()
  local g='Player-correlation-'..serial
  units.target={guid=g,name='Slycin',race='Gnome',faction='Alliance',hp=1000,enemy=true}
  event('UNIT_FLAGS','target')
  return g,A.db.owners[A.owner].total
 end
 local function finish(g)
  units.target.dead=true;event('PARTY_KILL','Player-me',g)
  event('CHAT_MSG_COMBAT_HONOR_GAIN','You have been awarded 12 Honor.')
  hk=hk+1;event('PLAYER_PVP_KILLS_CHANGED');clock(clock()+8);A.HonorProgress(clock())
 end
 local g,n=start()
 units.party1={guid='Player-friendly-correlation',name='FriendlyHorde',race='Orc',faction='Horde',hp=1000,enemy=false,friendly=true,dead=true,guild='Other Guild'}
 event('UNIT_FLAGS','party1')
 finish(g)
 assert(A.db.owners[A.owner].total==n+1,'positively friendly non-guild corpse must not poison a unique enemy HK')
 assert(not A.killCandidates['Player-friendly-correlation']and not A.db.dead['Player-friendly-correlation'],'friendly victim must not enter enemy life/candidate storage')
 print('PASS friendly corpse cannot compete with a unique Gnome HK; nonguild companion is independent')
 -- A corpse scan can arrive before the native kill event and before fresh race
 -- lookup is available. The later same-life native event must enrich it.
 g,n=start();A.ResetHonorEvidence(clock());units.target.dead=true
 local oldRace,oldInfo=UnitRace,GetPlayerInfoByGUID;local ready=false
 UnitRace=function(u)if u=='target'then return nil,nil end;return oldRace(u)end
 GetPlayerInfoByGUID=function(id)if id==g then if ready then return 'Rogue','ROGUE','Gnome','Gnome',2,'Slycin','Realm'end;return end;return oldInfo(id)end
 event('UNIT_FLAGS','target')
 local c=A.killCandidates[g];assert(c and not c.race,'first corpse creates an uncertain candidate, not fresh race proof')
 local deathTime=c.time;clock(clock()+1);ready=true
 event('PARTY_KILL','Player-me',g)
 assert(A.killCandidates[g]==c and c.time==deathTime and c.race=='Gnome'and c.killerGUID=='Player-me','late same-life native evidence enriches race/killer without replacing the death or authority snapshot')
 event('CHAT_MSG_COMBAT_HONOR_GAIN','You have been awarded 12 Honor.');hk=hk+1;event('PLAYER_PVP_KILLS_CHANGED')
 clock(deathTime+8);A.HonorProgress(clock())
 assert(A.db.owners[A.owner].total==n+1,'fresh native race plus unique local HK counts after corpse-first ordering')
 event('PARTY_KILL','Player-me',g);assert(A.db.owners[A.owner].total==n+1,'late native replay cannot duplicate credit')
 UnitRace,GetPlayerInfoByGUID=oldRace,oldInfo
 print('PASS corpse-first native enrichment preserves candidate life/time/authority and credits once with independent HK')
 -- Never exclude a second potential enemy merely because it is dead,
 -- unattackable, same-faction, or lacks readable friendship information.
 local oldFriend,oldAttack,oldEnemy,oldSecret=UnitIsFriend,UnitCanAttack,UnitIsEnemy,issecretvalue
 local hidden={};issecretvalue=function(v)return rawequal(v,hidden)end
 for _,kind in ipairs({'false','missing','secret','throwing','same-faction','hostile-wins','enemy-wins','prior-enemy'})do
  g,n=start()
  units.focus={guid='Player-competing-'..serial,name='Other',race='Human',faction=kind=='same-faction'and'Horde'or'Alliance',hp=1000,enemy=true,dead=kind~='prior-enemy',friendly=true}
  if kind=='prior-enemy'then event('UNIT_FLAGS','focus');units.focus.dead=true end
  if kind=='missing'then UnitIsFriend=nil
  else UnitIsFriend=function(_,u)if u=='focus'then if kind=='throwing'then error('unreadable relationship')end;return kind=='secret'and hidden or(kind=='hostile-wins'or kind=='enemy-wins'or kind=='prior-enemy')end;return oldFriend(_,u)end end
  UnitCanAttack=function(p,u)if kind=='hostile-wins'and u=='focus'then return true end;return oldAttack(p,u)end
  UnitIsEnemy=function(p,u)if kind=='enemy-wins'and u=='focus'then return true end;return oldEnemy(p,u)end
  event('UNIT_FLAGS','focus');finish(g)
  assert(A.db.owners[A.owner].total==n,'own killing blow must not select a Gnome over a second possible enemy: '..kind)
  assert(A.killCandidates[units.focus.guid],'unproven friend remains a competing candidate: '..kind)
  UnitIsFriend,UnitCanAttack,UnitIsEnemy=oldFriend,oldAttack,oldEnemy
 end
 issecretvalue=oldSecret
 print('PASS unknown/secret friendship, same faction, hostile contradiction and prior enemy remain conservative competitors')
 -- A raw native replay of a positively friendly corpse must also be ignored.
 g,n=start();units.party1={guid='Player-native-friendly',name='Buddy',race='Orc',faction='Horde',hp=1000,dead=true,friendly=true}
 event('PARTY_KILL','Player-other',units.party1.guid);finish(g)
 assert(A.db.owners[A.owner].total==n+1 and not A.db.dead['Player-native-friendly'],'native friendly replay cannot reintroduce ambiguity or enemy dedup')
 -- Personal killing-blow evidence remains insufficient without personal HK.
 for _,evidence in ipairs({'none','bonus-only'})do
  g,n=start();units.target.dead=true;event('PARTY_KILL','Player-me',g)
  local c=A.killCandidates[g];assert(c.killerGUID=='Player-me','readable killer GUID is retained')
  if evidence=='bonus-only'then event('CHAT_MSG_COMBAT_HONOR_GAIN','You have been awarded 12 Honor.')end
  clock(clock()+8);A.HonorProgress(clock())
  assert(A.db.owners[A.owner].total==n,'personal KB without independent HK cannot count: '..evidence)
 end
 print('PASS native friendly exclusion, native killer retention, no-HK and bonus-only rejection')
 g,n=start();local selfGUID=UnitGUID('player')
 units.focus={guid=selfGUID,name='SelfAlias',race='Orc',faction='Horde',hp=1000,dead=true,friendly=true}
 event('UNIT_FLAGS','focus');event('PARTY_KILL','Player-other',selfGUID);finish(g)
 assert(A.db.owners[A.owner].total==n+1 and not A.killCandidates[selfGUID]and not A.db.dead[selfGUID],'self aliases never become enemy candidates or saved own-death data')
 local disposition=A.IsFriendlyHonorVictim;local checks=0
 A.IsFriendlyHonorVictim=function(...)checks=checks+1;return disposition(...)end
 g,n=start();for i=1,60 do A.Scan('target',{})end
 assert(checks==0,'living scans do not enumerate friendly-victim exclusions')
 units.target.dead=true;event('UNIT_HEALTH','target');local afterDeath=checks
 for i=1,60 do A.Scan('target',{})end
 assert(checks==afterDeath,'already reserved enemy corpses do not repeatedly enumerate disposition')
 A.IsFriendlyHonorVictim=disposition
 print('PASS self-victim exclusion and bounded death-only disposition checks')
 -- Native enrichment must not extend the window or upgrade death-time authority.
 for _,kind in ipairs({'expired','ineligible'})do
  g,n=start();A.ResetHonorEvidence(clock());units.target.dead=true;ready=false
  UnitRace=function(u)if u=='target'then return nil,nil end;return oldRace(u)end
  GetPlayerInfoByGUID=function(id)if id==g then if ready then return 'Rogue','ROGUE','Gnome','Gnome',2,'Slycin','Realm'end;return end;return oldInfo(id)end
  if kind=='ineligible'then A.members[A.owner]=nil end
  event('UNIT_HEALTH','target');local pending=A.killCandidates[g];local at=pending.time
  A.members[A.owner]=true;clock(at+(kind=='expired'and 9 or 1));ready=true
  event('PARTY_KILL','Player-me',g)
  assert(pending.time==at and(kind~='expired'or not pending.race),'late native metadata never retimes or reopens an expired life')
  event('CHAT_MSG_COMBAT_HONOR_GAIN','You have been awarded 12 Honor.');hk=hk+1;event('PLAYER_PVP_KILLS_CHANGED')
  clock(clock()+8);A.HonorProgress(clock());assert(A.db.owners[A.owner].total==n,'late metadata cannot authorize '..kind..' death')
  UnitRace,GetPlayerInfoByGUID=oldRace,oldInfo
 end
 assert(not A.lastError,A.lastError)
 print('PASS expired candidates and death-time membership remain closed under late native enrichment')
end
