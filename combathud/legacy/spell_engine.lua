addon.name = 'spellhud';
addon.author = 'CombatHUD experimental';
addon.version = '0.3.3';
addon.desc = 'Standalone rolling spell HUD prototype for Ashita v4.';
addon.link = '';
require 'common';
local A=CombatHUDAppearance;


local X,Y,W,LINE,FONT=25,450,A.px(355,"spells"),A.px(A.line,"spells"),A.px(A.size,"spells");
local shiftDown=false; local dragging=false; local dragDX,dragDY=0,0;
local MAX=10; local MINMAX=10; local interrupted={}; local previousRecast={}; local buffFirstSeen={}; local knownBuffs={};
local PAD=A.px(A.padding,"spells"); local STATUS_RIGHT=A.px(251,"spells"); local MARGIN=A.px(12,"spells"); local entries={}; local fonts={}; local bg=nil;
local settingsLoaded=false; local dirty=true; local frames=0; local lastRender=nil;
local readySince={}; local castAttempts={}; local castStates={};
local lastCharacter=nil;
local policyCache,pinnedCandidates={},{}
local policySignature=nil; local policyRevision=0; local builtRevision=-1
local lastPinCheck=nil; local pinsNeedRefresh=true
local JOBS={'WAR','MNK','WHM','BLM','RDM','THF','PLD','DRK','BST','BRD','RNG','SAM','NIN','DRG','SMN','BLU','COR','PUP'}
local spellRules={}; local spellCatalog=nil; local spellIndex={}; local modeNames={'Always','Main Only','Sub Only','Never'}; local JOBIDS={}
for i,j in ipairs(JOBS) do JOBIDS[j]=i end
local buffAliases={
 ['protect ii']='protect',['protect iii']='protect',['protect iv']='protect',['protect v']='protect',
 ['shell ii']='shell',['shell iii']='shell',['shell iv']='shell',['shell v']='shell',
 ['stoneskin']='stoneskin',['blink']='blink',['aquaveil']='aquaveil',
 ['phalanx']='phalanx',['refresh']='refresh',['regen']='regen',
 ['regen ii']='regen',['regen iii']='regen',['regen iv']='regen',
 ['haste']='haste',['ice spikes']='ice spikes',['shock spikes']='shock spikes',
 ['blaze spikes']='blaze spikes',['enfire']='enfire',['enblizzard']='enblizzard',
 ['enaero']='enaero',['enstone']='enstone',['enthunder']='enthunder',['enwater']='enwater',
 ['barfire']='barfire',['barblizzard']='barblizzard',['baraero']='baraero',
 ['barstone']='barstone',['barthunder']='barthunder',['barwater']='barwater',
 ['barfira']='barfire',['barblizzara']='barblizzard',['baraera']='baraero',
 ['barstonra']='barstone',['barthundra']='barthunder',['barwatera']='barwater',
 ['invisible']='invisible',['sneak']='sneak',['deodorize']='deodorize',
 ['utsusemi: ichi']='copy image',['utsusemi: ni']='copy image',
};
local function norm(s) return (s or ''):lower():gsub('^%s+',''):gsub('%s+$',''):gsub('%s+',' ') end
local function charName()
 local ok,n=pcall(function() return AshitaCore:GetMemoryManager():GetParty():GetMemberName(0) end)
 return ok and type(n)=='string' and n~='' and n or nil
end
local function save()
 CombatHUDSettings.writePreference('spells',{x=math.floor(X),y=math.floor(Y),max=MAX,rules=spellRules})
end
local catalog
local function load()
 local n=charName();if not n then return end
 if lastCharacter==n and settingsLoaded then return end
 lastCharacter=n;settingsLoaded=true;policyRevision=policyRevision+1;entries={};spellRules={};readySince={};interrupted={};previousRecast={};buffFirstSeen={};knownBuffs={};castStates={}
 local ok,t=pcall(CombatHUDSettings.readPreference,'spells')
 if ok and type(t)=='table' then
  if type(t.x)=='number' then X=t.x end
  if type(t.y)=='number' then Y=t.y end
  if type(t.max)=='number' then MAX=math.max(MINMAX,math.min(40,math.floor(t.max))) end
  if type(t.rules)=='table' then spellRules=t.rules end

 end
 dirty=true
end
local function spellById(id)
 local ok,r=pcall(function() return AshitaCore:GetResourceManager():GetSpellById(id) end)
 if not ok or not r or not r.Name then return nil end
 return r.Name[1],r
end
local function availabilityDetails(id)
 local mm=AshitaCore:GetMemoryManager()
 local p=mm:GetPlayer();local party=mm:GetParty()
 if not p or not party then return false,'player/party unavailable' end
 local okLearned,learned=pcall(function() return p:HasSpell(id) end)
 local okJobs,mj,ml,sj,sl=pcall(function()
  return party:GetMemberMainJob(0),party:GetMemberMainJobLevel(0),
         party:GetMemberSubJob(0),party:GetMemberSubJobLevel(0)
 end)
 if not okJobs then return false,'job data unavailable' end
 local okResource,r=pcall(function() return AshitaCore:GetResourceManager():GetSpellById(id) end)
 if not okResource or not r or not r.LevelRequired then return false,'level resource unavailable' end
 local function requirement(job)
  if type(job)~='number' or job<1 then return nil,nil,nil end
  local okPlus,plus=pcall(function() return r.LevelRequired[job+1] end)
  local okSame,same=pcall(function() return r.LevelRequired[job] end)
  local okMinus,minus=pcall(function() return r.LevelRequired[job-1] end)
  return okPlus and tonumber(plus) or nil,okSame and tonumber(same) or nil,okMinus and tonumber(minus) or nil
 end
 local mp,ma,mb=requirement(mj);local sp,sa,sb=requirement(sj)
 local function meets(level,req)
  return type(level)=='number' and type(req)=='number' and req>0 and req<=99 and level>=req
 end
 -- Live BLM/RDM diagnostics: BLM spells appear at LevelRequired[job+1],
 -- not [job] or [job-1]. Keep all three offsets visible for verification.
 local can=meets(ml,mp) or meets(sl,sp)
 local learnedOK=okLearned and (learned==true or learned==1)
 local detail=string.format('id=%s learned=%s main=%s/%s req[j+1]=%s req[j]=%s req[j-1]=%s sub=%s/%s req[j+1]=%s req[j]=%s req[j-1]=%s',
  tostring(id),tostring(learned),tostring(mj),tostring(ml),tostring(mp),tostring(ma),tostring(mb),
  tostring(sj),tostring(sl),tostring(sp),tostring(sa),tostring(sb))
 return can and learnedOK,detail
end
local function spellAvailable(id)
 local yes=availabilityDetails(id)
 return yes
end
local function jobInfo()
 local party=AshitaCore:GetMemoryManager():GetParty()
 if not party then return 0,0,0,0 end
 return party:GetMemberMainJob(0),party:GetMemberMainJobLevel(0),party:GetMemberSubJob(0),party:GetMemberSubJobLevel(0)
end
local function spellRequirement(r,job)
 local req=r and r.LevelRequired and r.LevelRequired[job+1]
 req=tonumber(req)
 if req and req>0 and req<=99 then return req end
 return nil
end
catalog=function()
 if spellCatalog then return spellCatalog end
 spellCatalog={};spellIndex={}
 for id=1,895 do
  local name,r=spellById(id)
  if name and name~='' then
   local key=norm(name); local jobs={}
   for _,job in ipairs(JOBS) do
    if spellRequirement(r,JOBIDS[job]) then jobs[#jobs+1]=job end
   end
   if #jobs>0 and not spellIndex[key] then
    local item={id=id,name=name,key=key,jobs=jobs}
    spellCatalog[#spellCatalog+1]=item;spellIndex[key]=item
   end
  end
 end
 return spellCatalog
end
local function rule(job,key)
 local rules=spellRules[job]
 return rules and rules[key] or nil
end
local function calculatePolicy(id,name)
 local mj,ml,sj,sl=jobInfo()
 local _,r=spellById(id)
 local key=norm(name)
 local eligible=false;local pinned=false
 for _,job in ipairs(JOBS) do
  local jid=JOBIDS[job]
  local isMain=jid==mj and ml>= (spellRequirement(r,jid) or 999)
  local isSub=jid==sj and sl>= (spellRequirement(r,jid) or 999)
  if isMain or isSub then
   local x=rule(job,key)
   local mode=x and x.mode or 1
   local allowed=(mode==1 or (mode==2 and isMain) or (mode==3 and isSub))
   if allowed then eligible=true;if x and x.sticky then pinned=true end end
  end
 end
 return eligible,pinned
end
local function calculateOrder(e)
 local mj,ml,sj,sl=jobInfo()
 local _,resource=spellById(e.id)
 local key=norm(e.name)
 local function eligible(jobid,level,mode)
  local required=spellRequirement(resource,jobid)
  return required and level>=required and (mode==1 or mode==2 and jobid==mj or mode==3 and jobid==sj)
 end
 for priority,jobid in ipairs({mj,sj}) do
  if jobid and jobid>0 then
   local job=JOBS[jobid]
   if job then
    local r=rule(job,key);local mode=r and r.mode or 1
    local level=priority==1 and ml or sl
    if eligible(jobid,level,mode) then
     local order=r and tonumber(r.order) or 0
     -- Unconfigured items follow explicitly ordered ones, in name order.
     if order<=0 then order=100000 end
     return priority,order
    end
   end
  end
 end
 return 3,100000
end
-- Cache policy and ordering by job/level and rule revision. Learned status
-- remains separately refreshed; it is not assumed immutable.
local function refreshPolicyContext()
 local mj,ml,sj,sl=jobInfo()
 local signature=table.concat({mj or 0,ml or 0,sj or 0,sl or 0},':')
 if signature~=policySignature or builtRevision~=policyRevision then
  policySignature=signature;builtRevision=policyRevision
  policyCache={};pinnedCandidates={};pinsNeedRefresh=true
  -- Only configured sticky rules can produce pinned entries.
  catalog()
  for _,jid in ipairs({mj or 0,sj or 0}) do
   local rules=spellRules[JOBS[jid]]
   if rules then for key,r in pairs(rules) do
    if r.sticky and spellIndex[key] then pinnedCandidates[key]=spellIndex[key] end
   end end
  end
 end
end
local function cachedPolicy(id,name)
 local c=policyCache[id]
 if not c then
  local allowed,pinned=calculatePolicy(id,name)
  local priority,order=calculateOrder({id=id,name=name})
  c={allowed=allowed,pinned=pinned,priority=priority,order=order,key=norm(name)}
  policyCache[id]=c
 end
 return c
end
local function spellPolicy(id,name)
 local c=cachedPolicy(id,name);return c.allowed,c.pinned
end
local function displayLess(a,b)
 local ap,bp=cachedPolicy(a.id,a.name),cachedPolicy(b.id,b.name)
 if ap.priority~=bp.priority then return ap.priority<bp.priority end
 if ap.order~=bp.order then return ap.order<bp.order end
 return ap.key<bp.key
end
local function spellDisplayAllowed(id,name)
 local allowed=spellPolicy(id,name)
 return allowed
end
SpellHUDConfigAPI={jobs=JOBS,modes=modeNames}
function SpellHUDConfigAPI.list(job)
 load();local out={}
 for _,item in ipairs(catalog()) do
  for _,j in ipairs(item.jobs) do if j==job then out[#out+1]=item;break end end
 end
 table.sort(out,function(a,b)
  local ra=rule(job,a.key);local rb=rule(job,b.key)
  local oa=ra and ra.order or 0;local ob=rb and rb.order or 0
  if oa~=ob then return oa<ob end
  return a.name<b.name
 end)
 return out
end
function SpellHUDConfigAPI.get(job,name)
 load();local r=rule(job,norm(name))
 return r and r.mode or 1,r and r.sticky or false,r and r.before or false,r and r.after or false
end
function SpellHUDConfigAPI.set(job,name,field,value)
 load();if not JOBIDS[job] then return false end
 local key=norm(name);if not spellIndex[key] then catalog() end
 if not spellIndex[key] then return false end
 spellRules[job]=spellRules[job] or {}
 local r=spellRules[job][key] or {mode=1,sticky=false,before=false,after=false,order=0}
 if field=='mode' and type(value)=='number' and value>=1 and value<=4 then r.mode=value
 elseif field=='sticky' or field=='before' or field=='after' then r[field]=value==true
 else return false end
 spellRules[job][key]=r;policyRevision=policyRevision+1;save();dirty=true;return true
end
function SpellHUDConfigAPI.move(job,name,direction)
 local items=SpellHUDConfigAPI.list(job);local index=nil
 for i,v in ipairs(items) do if v.key==norm(name) then index=i;break end end
 if not index then return end
 local target
 if direction=='top' then target=1
 elseif direction=='bottom' then target=#items
 elseif type(direction)=='number' then target=index+direction
 else return end
 if target<1 or target>#items or target==index then return end
 for i,item in ipairs(items) do
  spellRules[job]=spellRules[job] or {}
  local r=spellRules[job][item.key] or {mode=1}
  r.order=i*10;spellRules[job][item.key]=r
 end
 local moving=table.remove(items,index)
 table.insert(items,target,moving)
 for i,item in ipairs(items) do
  spellRules[job][item.key].order=i*10
 end
 policyRevision=policyRevision+1;save();dirty=true
end
function SpellHUDConfigAPI.max() load();return MAX end
function SpellHUDConfigAPI.setMax(n) load();MAX=math.max(10,math.min(40,n));save();dirty=true end

local function isBuffSpell(name) return buffAliases[norm(name)]~=nil end
local function upsert(id,name)
 if not id or not name then return end
 load();refreshPolicyContext()
 if not spellDisplayAllowed(id,name) then return end
 local key=norm(name);local e=entries[key] or {id=id,name=name,at=0};if isBuffSpell(name) then e.buffSection=true end
 e.id=id;e.name=name;e.at=os.time();entries[key]=e;castAttempts[key]=os.time();castStates[key]='CASTING';interrupted[key]=nil;readySince[key]=nil;dirty=true
end
local renderBuffs,renderRecasts
local function buffActive(name)
 local target=buffAliases[norm(name)] or norm(name)
 if renderBuffs then return renderBuffs[target]==true end
 local p=AshitaCore:GetMemoryManager():GetPlayer();if not p then return false end
 local buffs=p:GetBuffs();if not buffs then return false end
 for i=0,31 do
  local id=buffs[i]
  if id and id~=0 and id~=255 then
   local ok,bn=pcall(function() return AshitaCore:GetResourceManager():GetString('buffs.names',id) end)
   if ok and bn and norm(bn)==target then return true end
  end
 end
 return false
end
local function recast(id)
 if renderRecasts and renderRecasts[id]~=nil then return renderRecasts[id] end
 local ok,t=pcall(function() return AshitaCore:GetMemoryManager():GetRecast():GetSpellTimer(id) end)
 local value=(ok and type(t)=='number' and t>0) and t/60 or 0
 if renderRecasts then renderRecasts[id]=value end
 return value
end
local function fmt(sec)
 if sec<=0 then return 'READY' end
 sec=math.ceil(sec)
 if sec>=3600 then return string.format('%d:%02d:%02d',math.floor(sec/3600),math.floor(sec/60)%60,sec%60) end
 return string.format('%d:%02d',math.floor(sec/60),sec%60)
end
local function makeFont(alias)
 local m=AshitaCore:GetFontManager();m:Delete(alias);local f=A.cachedFont(m:Create(alias))
 A.fontStyle(f,"spells");f:SetAutoResize(true)
 f:SetLocked(true);f:SetVisible(true);f:SetText('');return f
end
local spellBars,spellPeaks=nil,{}
local spellUnderlines=nil
local function init()
 bg=A.createPanel('SPELLHUD_BG')
 if bg then bg:SetColor(A.background);bg:SetCanFocus(false);bg:SetLocked(true);bg:SetLockedZ(true) end
 spellBars=A.barPool('SPELLHUD_BAR_',44)
 spellUnderlines=A.barPool('SPELLHUD_ACTIVE_',44)
 for i=1,MAX+4 do
  fonts[i]={name=makeFont('SPELLHUD_NAME_'..i),status=makeFont('SPELLHUD_STATUS_'..i),timer=makeFont('SPELLHUD_TIMER_'..i)}
 end
end
local function ensureFonts()
 for i=1,MAX+4 do
  if not fonts[i] then fonts[i]={name=makeFont('SPELLHUD_NAME_'..i),status=makeFont('SPELLHUD_STATUS_'..i),timer=makeFont('SPELLHUD_TIMER_'..i)} end
 end
end
-- Phase 4.5: SpellHUD is not a generic always-visible panel. A job pair with
-- no actually learned, level-eligible spells should not have a background or
-- any orphaned font rows. Check on job changes and periodically thereafter to
-- support learning spells without requiring a reload.
local lastAvailabilitySignature=nil
local lastAvailabilityCheck=0
local hasUsableSpells=false
local function hideSpellPanel()
 if spellBars then spellBars:hide() end
 if spellUnderlines then spellUnderlines:hide() end
 if bg then bg:SetVisible(false) end
 for _,row in pairs(fonts) do
  for _,font in pairs(row) do if font then font:SetVisible(false) end end
 end
end
local function canUseAnySpell()
 local mj,ml,sj,sl=jobInfo()
 if not mj or mj==0 then return false end
 for _,item in ipairs(catalog()) do
  local _,resource=spellById(item.id)
  if resource then
   local mainRequired=spellRequirement(resource,mj)
   local subRequired=(sj and sj>0) and spellRequirement(resource,sj) or nil
   if (mainRequired and ml>=mainRequired) or (subRequired and sl>=subRequired) then
    if spellAvailable(item.id) then return true end
   end
  end
 end
 return false
end
local function spellPanelEligible()
 local mj,ml,sj,sl=jobInfo()
 local signature=table.concat({lastCharacter or '',mj or 0,ml or 0,sj or 0,sl or 0},':')
 local now=os.time()
 if signature~=lastAvailabilitySignature or now-lastAvailabilityCheck>=10 then
  lastAvailabilitySignature=signature
  lastAvailabilityCheck=now
  hasUsableSpells=canUseAnySpell()
 end
 return hasUsableSpells
end
-- Phase 6.2: Auto-Hide also follows the established menu-based hiding
-- behaviour. A non-empty sticky list alone should not force the window to
-- remain visible while a blocking game menu is open.
local menuPointer=nil
local menuSignatureChecked=false
local SPELL_IGNORED_MENUS={inline=true,playermo=true,chatctrl=true,magselec=true,magic=true,abiselec=true,ability=true,mount=true}
local function spellBlockingMenu()
 if not menuSignatureChecked then
  menuSignatureChecked=true
  local ok,ptr=pcall(function() return ashita.memory.find('FFXiMain.dll',0,'8B480C85C974??8B510885D274??3B05',16,0) end)
  if ok and type(ptr)=='number' and ptr>0 then menuPointer=ptr end
 end
 if not menuPointer then return false end
 local ok,name=pcall(function()
  local ptr=ashita.memory.read_uint32(menuPointer)
  if not ptr or ptr==0 then return '' end
  local sub=ashita.memory.read_uint32(ptr)
  if not sub or sub==0 then return '' end
  local header=ashita.memory.read_uint32(sub+4)
  if not header or header==0 then return '' end
  return ashita.memory.read_string(header+0x46,16) or ''
 end)
 if not ok or type(name)~='string' then return false end
 name=name:gsub('%z',''):gsub('%s+$',''):gsub('^menu%s+',''):lower()
 return name~='' and not SPELL_IGNORED_MENUS[name]
end
local function render()
 load();ensureFonts();refreshPolicyContext()
 local mode=CombatHUDVisibility and CombatHUDVisibility('spells') or 'auto'
 if mode=='disabled' or not spellPanelEligible() or (mode=='auto' and spellBlockingMenu()) then hideSpellPanel(); return end
 renderBuffs={};renderRecasts={}
 local player=AshitaCore:GetMemoryManager():GetPlayer()
 local buffs=player and player:GetBuffs()
 if buffs then for i=0,31 do
  local id=buffs[i]
  if id and id~=0 and id~=255 then
   local ok,bn=pcall(function() return AshitaCore:GetResourceManager():GetString('buffs.names',id) end)
   if ok and bn then renderBuffs[norm(bn)]=true end
  end
 end end
 local now=os.time()
 local regularPins,regular,activePins,activeOthers={},{},{},{}
 if pinsNeedRefresh or not lastPinCheck or now-lastPinCheck>=1 then
  pinsNeedRefresh=false;lastPinCheck=now
  for _,item in pairs(pinnedCandidates) do
   local allowed,pinned=spellPolicy(item.id,item.name)
   if allowed and pinned and not entries[item.key] and spellAvailable(item.id) then entries[item.key]={id=item.id,name=item.name,at=0} end
  end
 end
 for name,e in pairs(entries) do
  local policyAllowed,policyPinned=spellPolicy(e.id,e.name)
  if policyAllowed then
   local buff=isBuffSpell(e.name);if buff then e.buffSection=true end
   local isActive=buff and buffActive(e.name)
   local remain=recast(e.id)
   if castAttempts[name] then
    local elapsed=now-castAttempts[name]
    local ok,r=pcall(function() return AshitaCore:GetResourceManager():GetSpellById(e.id) end)
    local expected=(ok and r and tonumber(r.CastTime) or 12)/4
    -- A recast or matching buff confirms completion; lack of recast does NOT
    -- prove interruption (could still be casting or out of range).
    if remain>0 or isActive then
     castStates[name]=nil;castAttempts[name]=nil;interrupted[name]=nil
    elseif elapsed>math.max(4,expected+3) then
     castStates[name]=nil;castAttempts[name]=nil
     readySince[name]=now
    end
   end
   local isPinned=policyPinned
   if isActive then
    readySince[name]=nil;interrupted[name]=nil;castStates[name]=nil;castAttempts[name]=nil
    if not buffFirstSeen[name] then buffFirstSeen[name]=now end
    if isPinned then activePins[#activePins+1]=e else activeOthers[#activeOthers+1]=e end
   else
    buffFirstSeen[name]=nil
    if remain>0 then readySince[name]=nil;interrupted[name]=nil;castStates[name]=nil;castAttempts[name]=nil
    else readySince[name]=readySince[name] or now end
    if isPinned then
     if buff then activePins[#activePins+1]=e else regularPins[#regularPins+1]=e end
    else
     local hold=interrupted[name] and 20 or 10
     if castStates[name]=='CASTING' or remain>0 or now-readySince[name]<hold then
       if e.buffSection then activeOthers[#activeOthers+1]=e else regular[#regular+1]=e end
     else entries[name]=nil;readySince[name]=nil;interrupted[name]=nil end
    end
   end
  end
 end
 local function newest(a,b) return a.at>b.at end
 table.sort(regular,displayLess);table.sort(activeOthers,displayLess)
 table.sort(regularPins,displayLess);table.sort(activePins,displayLess)
 local selected,active={},{}
 local used={}
 local function add(dest,e)
  local k=norm(e.name)
  if used[k] or #selected+#active>=MAX then return end
  dest[#dest+1]=e;used[k]=true
 end
 for _,e in ipairs(activePins) do add(active,e) end
 for _,e in ipairs(regularPins) do add(selected,e) end
 for _,e in ipairs(activeOthers) do add(active,e) end
 for _,e in ipairs(regular) do add(selected,e) end
 if mode=='auto' and #selected==0 and #active==0 then hideSpellPanel(); return end
 -- Fixed-size background, with the ACTIVE STATUS block anchored to its bottom.
 local totalRows=MAX+4
 for i=totalRows+1,#fonts do for _,f in pairs(fonts[i]) do f:SetVisible(false) end end
 if spellUnderlines then for i=totalRows+1,44 do spellUnderlines:paint(i,0,0,0,0,0,A.colors.underline,false) end end
 if spellBars then for i=totalRows+1,44 do spellBars:paint(i,0,0,0,0,0,A.colors.bar,false) end end
 if bg then bg:SetPositionX(X-PAD);bg:SetPositionY(Y-PAD);bg:SetWidth(W+2*PAD);bg:SetHeight(totalRows*LINE+2*PAD);bg:SetVisible(true) end
 local rows={}
 rows[1]={name='=== SPELLS ===',color=A.colors.heading}
 for i,e in ipairs(selected) do rows[i+1]={entry=e} end
 local statusHeader=totalRows-#active-1
 rows[statusHeader]={name='--- ACTIVE STATUS ---',color=A.colors.heading}
 for i,e in ipairs(active) do rows[statusHeader+i]={entry=e,active=buffActive(e.name)} end
 for i=1,totalRows do
  local row=fonts[i];local item=rows[i]
  local name,status,timer,color='','','',A.colors.cooldown
  local fraction=0; local activeFraction=0
  if item then
   if item.entry then
    local e=item.entry;local key=norm(e.name)
    name=(spellPolicy(e.id,e.name) and (select(2,spellPolicy(e.id,e.name)) and '* ' or '') or '')..e.name
    local remaining=recast(e.id)
    fraction=A.fraction(spellPeaks,e.id,remaining)
    local isActive=item.active or false
    if isActive then
     -- Buff remaining time is not exposed reliably by the basic GetBuffs API.
     -- Keep ACTIVE rather than display a fabricated exact duration.
     status='ACTIVE'; activeFraction=CombatHUDDurations.fraction(buffAliases[key] or key)
    elseif interrupted[key] and remaining<=0 then status='INTERRUPTED'
    elseif castStates[key]=='CASTING' then status='CASTING' end
    timer=fmt(remaining)
    color=isActive and A.colors.active or (remaining>0 and A.colors.cooldown or A.colors.ready)
   else name=item.name;color=item.color end
  end
  row.name:SetText(name);row.name:SetColor(color)
  row.status:SetText(status);row.status:SetColor(status=='INTERRUPTED' and A.colors.blocked or A.colors.active)
  row.timer:SetText(timer);row.timer:SetColor(timer=='READY' and A.colors.ready or A.colors.cooldown)
  local y=Y+(i-1)*LINE
  if spellBars then spellBars:paint(i,X,y,W,LINE-2,fraction,A.colors.bar,true) end
  if spellUnderlines then spellUnderlines:paint(i,X,y+LINE-2,W,2,activeFraction,A.colors.underline,true) end
  row.name:SetPositionX(X);row.name:SetPositionY(y)
  row.status:SetPositionX(X+STATUS_RIGHT-#status*FONT*.60);row.status:SetPositionY(y)
  row.timer:SetPositionX(X+W-MARGIN-#timer*FONT*.60);row.timer:SetPositionY(y)
  row.name:SetVisible(item~=nil);row.status:SetVisible(item~=nil);row.timer:SetVisible(item~=nil)
 end
end
local function help()
 print('[SpellHUD 0.3.3] /spellhud pin <spell> | unpin <spell> | max <10-40> | list | debug <spell> | help')
 print('[SpellHUD] Shift + left-click and drag to move the HUD.')
 print('[SpellHUD] Sticky spells and active buffs take priority; minimum 10 tracked spells.')
end
ashita.events.register('key','SPELLHUD_KEY',function(e)
 if e.wparam==0x10 then
  shiftDown=bit.band(e.lparam,bit.lshift(0x8000,0x10))~=bit.lshift(0x8000,0x10)
  if not shiftDown and dragging then dragging=false;save() end
 end
end)
ashita.events.register('mouse','SPELLHUD_MOUSE',function(e)
 if e.message==513 and shiftDown and e.x>=X-PAD and e.x<=X+W+PAD and e.y>=Y-PAD and e.y<=Y+(MAX+4)*LINE+PAD then
  dragging=true;dragDX=e.x-X;dragDY=e.y-Y;e.blocked=true;return
 end
 if e.message==512 and dragging then
  X=e.x-dragDX;Y=e.y-dragDY;dirty=true;e.blocked=true;return
 end
 if e.message==514 and dragging then dragging=false;save();e.blocked=true;return end
end)
-- Outgoing 0x01A magic request: category 3 at bytes 11-12, spell ID at bytes 13-14.
-- This records attempted casts; confirmation/interruption filtering is a later diagnostic milestone.
ashita.events.register('packet_out','SPELLHUD_CAST',function(e)
 if e.blocked or e.id~=0x01A or not e.data then return end
 local data=e.data
 local ok,category,id=pcall(function()
  local function b(i) return data:byte(i) or 0 end
  return b(11)+256*b(12),b(13)+256*b(14)
 end)
 if not ok or category~=3 then return end
 local name=spellById(id);if name then upsert(id,name);interrupted[norm(name)]=nil;readySince[norm(name)]=nil end
end)
-- Explicit player interruption text is a safer signal than recast absence.
-- Language/client variations may not produce these exact messages; in those
-- cases we intentionally show READY rather than a false INTERRUPTED.
ashita.events.register('text_in','SPELLHUD_INTERRUPTION_TEXT',function(e)
 local msg=tostring(e.message or ''):lower()
 if not (msg:find('your casting is interrupted',1,true) or
         msg:find('you were interrupted',1,true) or
         msg:find('your spell is interrupted',1,true)) then return end
 local latest=nil;local latestAt=-1
 for key,at in pairs(castAttempts) do
  if castStates[key]=='CASTING' and at>latestAt then latest=key;latestAt=at end
 end
 if latest then
  castStates[latest]=nil;castAttempts[latest]=nil
  interrupted[latest]=true;readySince[latest]=os.time()
 end
end)
ashita.events.register('d3d_present','SPELLHUD_PRESENT',function()
 if A.due(lastRender,50) then lastRender=A.clock();render();renderBuffs=nil;renderRecasts=nil end
end)
ashita.events.register('load','SPELLHUD_LOAD',function() init();load() end)
ashita.events.register('unload','SPELLHUD_UNLOAD',function()
 if spellBars then spellBars:destroy();spellBars=nil end
 if spellUnderlines then spellUnderlines:destroy();spellUnderlines=nil end
 local m=AshitaCore:GetFontManager()
 for i=1,math.max(MAX,40)+4 do for _,suffix in ipairs({'NAME','STATUS','TIMER'}) do m:Delete('SPELLHUD_'..suffix..'_'..i) end end
 A.deletePanel('SPELLHUD_BG')
 ashita.events.unregister('key','SPELLHUD_KEY')
 ashita.events.unregister('mouse','SPELLHUD_MOUSE')
end)

ashita.events.register('appearance','SPELLHUD_Appearance',function()
 if bg then bg:SetColor(A.background) end
 W=A.px(355,'spells');LINE=A.px(A.line,'spells');FONT=A.px(A.size,'spells');PAD=A.px(A.padding,'spells');STATUS_RIGHT=A.px(251,'spells');MARGIN=A.px(12,'spells')
 for _,row in pairs(fonts) do for _,f in pairs(row) do A.resize(f,'spells') end end
 dirty=true
end)
