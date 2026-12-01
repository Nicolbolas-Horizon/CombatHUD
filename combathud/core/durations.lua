-- Client clock protocol reference: Heals Statustimers and Horizon Timers.
-- Independent implementation; no dependency on either addon.
local M={}; local pointer=nil; local last=0; local effects={}; local names={}; local previous={}
function M.reset() effects={};previous={};last=0 end
function M.seconds(raw,utc)
 if not raw or raw==0 or raw==0x7FFFFFFF or not utc then return nil end
 local delta=(raw-(utc-0x3C307D70)*60)%4294967296
 if delta==0 or delta>2147483647 then return nil end
 return delta/60
end
local function snapshot()
 if not pointer then pointer=ashita.memory.find('FFXiMain.dll',0,'8B0D????????8B410C8B49108D04808D04808D04808D04C1C3',2,0) or 0 end
 if pointer==0 then return end
 local a=ashita.memory.read_uint32(pointer); if not a or a==0 then return end
 local b=ashita.memory.read_uint32(a); if not b or b==0 then return end
 local utc=ashita.memory.read_uint32(b+12); if not utc or utc<0x3C307D70 then return end
 local player=AshitaCore:GetMemoryManager():GetPlayer(); if not player then return end
 local icons,timers=player:GetStatusIcons(),player:GetStatusTimers()
 local nextEffects={}; local nextPrevious={}
 local at=ashita.time.clock()['ms']
 for i=1,32 do
  local id=tonumber(icons[i]); local raw=tonumber(timers[i]); local seconds=M.seconds(raw,utc)
  if id and id>0 and id~=255 and not seconds and previous[id] then
   -- An invalid timer for a still-present icon is not proof of removal.
   nextPrevious[id]=nextPrevious[id] or previous[id]
  elseif id and id>0 and id~=255 and seconds then
   -- Match by buff identity, not exact timer ticks. Small corrections are
   -- not refreshes; a substantial extension starts a new reference.
   local old=previous[id]
   local peak=seconds
   if old then
    local predicted=math.max(0,old.remaining-math.max(0,at-old.at)/1000)
    if seconds<=predicted+2 then peak=math.max(old.total,seconds) end
   end
   local record={remaining=seconds,total=peak,at=at}
   if not nextPrevious[id] or nextPrevious[id]==previous[id] or seconds>nextPrevious[id].remaining then nextPrevious[id]=record end
   if not names[id] then names[id]=AshitaCore:GetResourceManager():GetString('buffs.names',id) end
   local name=names[id]; if name then name=name:lower(); local current=nextEffects[name]; if not current or seconds>current.seconds then nextEffects[name]={seconds=seconds,total=peak,at=at} end end
  end
 end
 effects=nextEffects;previous=nextPrevious
end
function M.refresh()
 local now=os.time(); if now==last then return end;last=now
 effects={}; local ok=pcall(snapshot); if not ok then effects={} end
end
function M.fraction(name) local e=name and effects[name:lower()]; return e and {remaining=e.seconds,total=e.total,at=e.at} or 0 end
return M
