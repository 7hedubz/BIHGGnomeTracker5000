local root=arg[1]or'.'
local now=1700000000
local A={}
for _,file in ipairs({'Core.lua','Accounts.lua','Sync.lua','GroupTracker.lua'})do assert(loadfile(root..'/'..file))('BIHGGnomeKillTracker5000',A)end
A.Secret=function()return false end
A.Init({},'Me-Realm',now);A.InitAccount({},'account',now)
A.guildKey='Guild-Realm';A.members={['Me-Realm']=true,['Alt-Realm']=true,['Peer-Realm']=true}
A.account.characters['Me-Realm'].characterGUID='Player-me'
A.account.characters['Alt-Realm']={characterGUID='Player-alt',total=0,days={}}
A.InitGroupTracking(now)
assert(A.AddHonorClaim('Me-Realm','Player-me','Player-gnome',now,now,now,'Player-me:1','root','H'))
assert(type(A.ConfirmedEncounterKills)=='function','account-wide per-victim confirmed kill projection exists')
assert(A.ConfirmedEncounterKills()['Player-gnome']==1,'one personal honorable kill counts once')
assert(A.AddHonorClaim('Alt-Realm','Player-alt','Player-gnome',now+6,now+6,now+6,'Player-alt:1','Player-me:1','H'))
assert(A.AddHonorClaim('Peer-Realm','Player-peer','Player-gnome',now+6,now+6,now+6,'Player-peer:1','Player-me:1','H'))
assert(A.ConfirmedEncounterKills()['Player-gnome']==2,'offline alt H credit included, guildmate credit excluded')
local same=A.ConfirmedEncounterKills();assert(same==A.ConfirmedEncounterKills(),'unchanged history reuses count projection')
-- A retained witness event is not personal H evidence; upgrading it in place
-- must invalidate the projection even though the actor bucket length is fixed.
local s=A.account.guildObservations[A.guildKey]
s.events['H:Player-me:Player-old:1']={kind='K',name='Me-Realm',actor='Player-me',target='Player-old',time=now-20,contribution=now-20,claim='Player-old:1',provenance='A'}
s.killLives['Player-old:1']={target='Player-old',parent='root'};s.killAliases['Player-old:1']='Player-old:1';s.killRoots['Player-old']='Player-old:1'
A.groupIndexes=nil
assert(not A.ConfirmedEncounterKills()['Player-old'],'old witnessed credit is not confirmed personal credit')
assert(not A.AddHonorClaim('Me-Realm','Player-me','Player-old',now-20,now-20,now,'Player-old:1','root','H'))
assert(A.ConfirmedEncounterKills()['Player-old']==1,'in-place A-to-H upgrade refreshes cached count')
-- Guild migration can map the same root life to different canonical tokens.
-- Carrying personal history must not make the account-wide total double.
A.guildKey='NewGuild-Realm';A.InitGroupTracking(now+10)
assert(A.AddHonorClaim('Me-Realm','Player-me','Player-gnome',now+1,now,now+10,'Player-new:1','root','H'))
assert(A.ConfirmedEncounterKills()['Player-gnome']==3,'unlinked stores are distinct before guild lineage import')
assert(not A.AddHonorClaim('Me-Realm','Player-me','Player-gnome',now,now,now+10,'Player-me:1','root','H'),'alias-only root replay adds no credit')
assert(A.ConfirmedEncounterKills()['Player-gnome']==2,'alias-only claim ingestion invalidates cached cross-guild deduplication')
A.CarryOwnGuildHistory(now+10)
assert(A.ConfirmedEncounterKills()['Player-gnome']==2,'old/new guild aliases count each actor/victim life once')
-- Swapping serialized stores or changing local actor authority invalidates cache.
local function clone(t)if type(t)~='table'then return t end;local out={};for k,v in pairs(t)do out[k]=clone(v)end;return out end
local before=A.ConfirmedEncounterKills();A.account.guildObservations=clone(A.account.guildObservations)
assert(A.ConfirmedEncounterKills()~=before and A.ConfirmedEncounterKills()['Player-gnome']==2,'serialized store replacement rebuilds without duplication')
A.account.characterGUIDs=A.account.characterGUIDs or{};A.account.characterGUIDs['Alt-Realm']='Player-contradiction'
assert(A.ConfirmedEncounterKills()['Player-gnome']==1,'contradictory local GUID mapping cannot import foreign counts')
A.account.characterGUIDs['Alt-Realm']=nil
local originalPairs=pairs;local fullScans=0
_G.pairs=function(t)for _,v in originalPairs(A.account.guildObservations)do if t==v.events then fullScans=fullScans+1 end end;return originalPairs(t)end
A.ConfirmedEncounterKills();for i=1,60 do A.ConfirmedEncounterKills()end
_G.pairs=originalPairs
assert(fullScans==0,'unchanged projections never rescan complete guild ledgers')
-- This is a projection only: anonymous legacy totals are never redistributed.
assert(not A.ConfirmedEncounterKills()['Player-unattributed'],'unknown victim history is not fabricated from total counters')
print('PASS confirmed encounter kills: account actors, peer exclusion, cache, H upgrade, guild carry, identity and no full-ledger rescans')
