-- Reuse actual TOC and strict native-widget integration harness without edits.
if arg[2]~='ui_scrolling_callback' then
 local base=arg[0]:match('^(.*)/')or'tests';local original=loadfile
 local callback=assert(original(base..'/ui_scrolling.lua'))
 arg[2]='ui_scrolling_callback';local test=callback();arg[2]='encounters'
 loadfile=function(path,...)
  if path==base..'/encounters.lua'then return function()return test end end
  return original(path,...)
 end
 return assert(original(base..'/integration.lua'))()
end
return function(A,event,tick,clock,units,transition)
 local groups={}
 for i=1,30 do groups[i]={id='group'..i,name=string.format('Alias%02d',i),isGroup=true,k=31-i,children={{name='Child'..i..'-Realm',k=31-i}}}end
 A.LeaderboardGroups=function()return groups end
 -- Slider's established native interaction API is EnableMouse, not a button-only enable contract.
 A.tableScrollbar.SetEnabled=function()error('table slider must use native EnableMouse')end
 -- Model synchronous native slider callbacks to prove SetValue cannot recurse.
 A.tableScrollbar.SetMinMaxValues=function(self,low,high)self.low=low;self.high=high;if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,math.max(low,math.min(rawget(self,'value')or low,high)))end end
 A.tableScrollbar.SetValue=function(self,v)self.value=v;if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,v)end end
 A.OpenView('Leaderboard',false)
 assert(A.tableScrollbar and A.tableScrollbar.scripts.OnValueChanged,'main table has a native slider with a value callback')
 assert(not A.previousButton and not A.nextButton,'main table has no pagination controls')
 assert(#A.rows==12 and A.window:GetWidth()==960,'fixed width and twelve virtual rows')
 local first=A.rows[1];local last=A.rows[12]
 A.window.scripts.OnMouseWheel(A.window,-1)
 assert(A.rows[1]==first and A.rows[12]==last and first.data.id=='group2','wheel advances one reused row, not one page')
 A.tableScrollbar.scripts.OnValueChanged(A.tableScrollbar,18)
 assert(first.data.id=='group19'and last.data.id=='group30','slider reaches the final full viewport')
 A.window.scripts.OnMouseWheel(A.window,-1);assert(first.data.id=='group19','bottom clamps')
 A.tableScrollbar.scripts.OnValueChanged(A.tableScrollbar,0);assert(first.data.id=='group1','slider returns to top')
 first.button.scripts.OnClick(first.button,'LeftButton',false)
 assert(A.rows[2].data.name=='Child1-Realm','expansion preserves flattened children')
 A.SelectPeriod('Today');assert(A.tableOffset==0,'period change resets row offset')
 A.tableScrollbar.scripts.OnValueChanged(A.tableScrollbar,18)
 groups={groups[1]};A.RefreshUI();assert(A.tableOffset==0 and not A.rows[3].data,'shrinking data clamps and clears unused rows')
 for _,mode in ipairs({'Charts','Settings'})do A.OpenView(mode,false);assert(not A.tableScrollbar:IsVisible(),'scrollbar hidden in '..mode)end
 local calls=0;local encounters={};local t=clock()
 for i=1,30 do encounters['Player-scroll-'..i]={name='Enemy'..i..'-Realm',race=i%2==0 and'Gnome'or'Human',last=t-i,first=t-i,days={[A.Day(t)]=true},level=60,class='Mage'}end
 A.KnownEncounters=function()return encounters end
 A.ConfirmedEncounterKills=function()calls=calls+1;return {['Player-scroll-2']=7,['Player-scroll-1']=99}end
 A.OpenView('Encounters',false)
 assert(A.headers[7]and A.headers[7]:GetText()=='Confirmed Kill','seventh column has exact requested title')
 assert(A.rows[1][7]:GetText()=='-'and A.rows[2][7]:GetText()=='7'and A.rows[4][7]:GetText()=='0','only Gnomes show lifetime GUID-keyed confirmed counts')
 assert(A.rows[2].data.guid=='Player-scroll-2','encounter row preserves GUID')
 for j=1,7 do assert(A.headers[j].coords[2]+A.headers[j]:GetWidth()<=904,'seven columns exclude scrollbar lane')end
 A.window.scripts.OnMouseWheel(A.window,-1)
 assert(A.rows[1].data.guid=='Player-scroll-2'and A.rows[1][7]:GetText()=='7','encounter wheel advances one chronological row with matching count')
 assert(A.rows[1].button.attrs.macrotext1:find('/targetexact Enemy2-Realm',1,true),'recycled encounter keeps full raw secure target')
 local offset=A.tableOffset;transition(true);event('PLAYER_REGEN_DISABLED');A.SetTableOffset(10)
 assert(A.tableOffset==offset and not A.window:IsShown(),'combat blocks scrolling and closes protected table')
 transition(false);event('PLAYER_REGEN_ENABLED');A.OpenView('Encounters',false)
 A.tableScrollbar.scripts.OnValueChanged(A.tableScrollbar,18)
 assert(A.rows[1].data.guid=='Player-scroll-19'and A.rows[12].data.guid=='Player-scroll-30','encounter slider reaches all rows')
 A.SelectPeriod('Today');assert(A.rows[2][7]:GetText()=='7','sighting period does not filter lifetime confirmed counts')
 A.SelectPeriod('Lifetime');A.OpenView('Leaderboard',false)
 assert(not A.headers[7]:IsShown()and not A.rows[1][7]:IsShown()and A.rows[1][7]:GetText()=='','seventh column hides and clears outside encounters')
 local before=calls;A.RefreshUI();A.OpenView('Charts',false);A.OpenView('Settings',false);A.window:Hide();A.mode='Encounters';A.RefreshUI()
 assert(calls==before,'confirmed count map is never requested outside visible Encounters')
 print('PASS ui_scrolling: continuous leaderboard/encounter wheel and slider, virtualization, clamps, expansion, seven columns, lifetime counts and visibility gating')
end
