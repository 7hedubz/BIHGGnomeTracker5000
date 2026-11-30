if arg[2]~='scroll_performance_callback'then
 local base=arg[0]:match('^(.*)/')or'tests';local original=loadfile
 arg[2]='scroll_performance_callback';local test=assert(original(base..'/scroll_performance.lua'))();arg[2]='encounters'
 loadfile=function(path,...)if path==base..'/encounters.lua'then return function()return test end end;return original(path,...)end
 return assert(original(base..'/integration.lua'))()
end
return function(A,event,tick,clock,units,transition)
 local now=clock();units.target=nil
 A.WithEncounterBatch(function()for i=1,2000 do A.Encounter('Player-scrollperf-'..i,string.format('Enemy%04d-Realm',i),'Gnome','Alliance',now)end end)
 A.OpenView('Encounters',false)
 local known,confirmed,sounds,sort=A.KnownEncounters,A.ConfirmedEncounterKills,A.RefreshSoundSettings,table.sort
 local reads,kills,settings,sorts=0,0,0,0
 A.KnownEncounters=function(...)reads=reads+1;return known(...)end
 A.ConfirmedEncounterKills=function(...)kills=kills+1;return confirmed(...)end
 A.RefreshSoundSettings=function(...)settings=settings+1;return sounds(...)end
 table.sort=function(...)sorts=sorts+1;return sort(...)end
 local started=os.clock()
 for i=1,120 do A.window.scripts.OnMouseWheel(A.window,-1)end
 local elapsed=os.clock()-started
 table.sort=sort
 print(string.format('SCROLL workload: 2000 entries, 120 wheel events, CPU %.6fs, encounter unions=%d, kill projections=%d, settings refreshes=%d, sorts=%d',elapsed,reads,kills,settings,sorts))
 assert(reads==0 and kills==0 and settings==0 and sorts==0,'scroll-only movement must redraw cached rows, not rebuild all encounter/account/settings data')
 local offset=A.tableOffset
 assert(offset>0 and A.rows[1].data and A.rows[12].data,'scroll still advances the live viewport')
 assert(A.rows[1].button.attrs.macrotext1==A.TargetMacro(A.rows[1].data.targetName),'cached rows retain exact current targets')
 A.RequestUIRefresh();A.window.scripts.OnMouseWheel(A.window,-1)
 assert(reads==1 and kills==1 and settings==1,'dirty data still causes exactly one authoritative rebuild before scrolling')
 -- Ordinary data refreshes still pick up new metadata, kill counts and filters.
 A.KnownEncounters=known;A.ConfirmedEncounterKills=confirmed;A.RefreshSoundSettings=sounds
 A.Encounter('Player-scrollperf-2000','Newest-Realm','Gnome','Alliance',now+1)
 A.SelectPeriod('Today')
 assert(A.tableOffset==0 and A.rows[1].data.targetName=='Newest-Realm','data/filter refresh invalidates the viewport snapshot')
 transition(true);event('PLAYER_REGEN_DISABLED');A.SetTableOffset(10)
 assert(A.tableOffset==0,'combat never rebinds cached row actions')
 transition(false);event('PLAYER_REGEN_ENABLED')
 print('PASS scroll_performance: cached viewport, fresh data and period invalidation, exact targets and combat gating')
end
