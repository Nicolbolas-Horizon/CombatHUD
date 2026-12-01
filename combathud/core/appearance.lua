-- Phase 9.2.1: shared visual foundation. No tracking or preference ownership.
local M={font='Consolas',size=13,bold=false,line=20,padding=8,background=0xD0172538,border=0xD078879A,outline=0xFF000000,white=0xFFEEECE3}
M.defaults={ready=0xFFB2D6AC,active=0xFF9DDFDC,cooldown=0xFFEEECE3,warning=0xFFE6BB72,blocked=0xFFDB8585,secondary=0xFFA5B4C8,heading=0xFFD5DEEA,target=0xFFD7CEAB,exceptional=0xFFFF80D0}
M.colors={}; M.scales={}
M.keys={'ready','active','cooldown','warning','blocked','secondary','heading','target','exceptional','background','border','bar','underline'}
M.labels={ready='Ready',active='Active',cooldown='Cooldown / normal',warning='Warning',blocked='Blocked',secondary='Secondary',heading='Heading',target='Current target',exceptional='COR Best Rolls',background='Background',border='Border',bar='Cooldown bar',underline='Active duration underline'}
M.presets={}
local function preset(name,values)
    local colors={}; for i,k in ipairs(M.keys) do colors[k]=0xFF000000+values[i] end
    M.presets[#M.presets+1]={name=name,colors=colors}
end
preset('Refined FFXI',{0xB2D6AC,0x9DDFDC,0xEEECE3,0xE6BB72,0xDB8585,0xA5B4C8,0xD5DEEA,0xD7CEAB,0xFF80D0,0x172538,0xA5B4C8,0x536E92,0x9DDFDC})
preset('Classic FFXI',{0xFFFF65,0x70FF80,0xFFFFFF,0xFFAD42,0xFF6565,0xB8B8C8,0xE0E8FF,0xFFF0B0,0xFF8EFF,0x142A68,0xA0B9E5,0x3858A0,0x70FF80})
preset('Emerald',{0x72E8AB,0x65DDEB,0xE0EDE1,0xFFD080,0xFF8989,0xA0BBAA,0xCDEED8,0xF1E5AD,0xD9B2FF,0x102C23,0x568D71,0x285D48,0x65DDEB})
preset('Royal',{0xF5DC92,0xC8AEFF,0xF4EAFB,0xFFAD65,0xFF808C,0xBBAACB,0xE8D8FF,0xFFE9BA,0x8FFFE3,0x281735,0x9874B7,0x583B75,0xC8AEFF})
preset('Parchment',{0x24682E,0x245D9A,0x3C3024,0x975000,0xA31D30,0x655749,0x403529,0x65428A,0x792C96,0xE9DFC8,0x9D8968,0xC7B99A,0x245D9A})
preset('High Contrast',{0x80FF40,0x00DFFF,0xFFFFFF,0xFFB000,0xFF5050,0xC2C2C2,0xFFFFFF,0xD9D1FF,0xFF80FF,0x080808,0xC0C0C0,0x404040,0x00DFFF})
M.defaults=M.presets[6].colors
M.curated={}
local shared={0xFFFFFFFF,0xFFEEECE3,0xFFC2C2C2,0xFF8294AD,0xFF80FF40,0xFF70EE70,0xFFB2D6AC,0xFF299B65,0xFF00DFFF,0xFF65DDEB,0xFF89BFFF,0xFF4169E1,0xFFFFFF65,0xFFF5DC92,0xFFE6BB72,0xFFFF963C,0xFFFF5050,0xFFDB8585,0xFFFF80D0,0xFFE34DE8,0xFFC8AEFF,0xFF9460D1,0xFF353535,0xFF080808}
local backgrounds={0xFF172538,0xFF142A68,0xFF101B35,0xFF303C4C,0xFF080808,0xFF252525,0xFF404040,0xFF123638,0xFF102C23,0xFF303822,0xFF281735,0xFF381C28,0xFF30231D,0xFFE9DFC8,0xFFC5CDD6,0xFFF0EDE3}
for _,k in ipairs(M.keys) do M.curated[k]=k=="background" and backgrounds or shared end
M.elements={'fire','ice','wind','earth','thunder','water','light','dark'}
M.elementDefaults={fire=0xFFFF5050,ice=0xFF65DFFF,wind=0xFF50DD80,earth=0xFFD6A050,thunder=0xFFC080FF,water=0xFF508FFF,light=0xFFFFF080,dark=0xFFA0A0B8}
M.elementColors={}
for _,k in ipairs(M.elements) do
    local palette={M.elementDefaults[k]}; for _,v in ipairs(shared) do if v~=palette[1] then palette[#palette+1]=v end end
    M.curated['element_'..k]=palette
end
function M.applyPreset(pref,index)
    pref.colors={}; for k,v in pairs(M.presets[index].colors) do pref.colors[k]=v end
end
function M.rgb(c) return {math.floor(c/65536)%256/255,math.floor(c/256)%256/255,c%256/255,1} end
function M.configure(pref)
    pref=type(pref)=='table' and pref or {}
    for k,v in pairs(M.defaults) do
        local c=type(pref.colors)=='table' and pref.colors[k] or nil
        M.colors[k]=type(c)=='number' and c>=0xFF000000 and c<=0xFFFFFFFF and math.floor(c) or v
    end
    M.elementOverride=pref.elementOverride~=false
    for k,v in pairs(M.elementDefaults) do
        local c=type(pref.elementColors)=='table' and pref.elementColors[k] or nil
        M.elementColors[k]=type(c)=='number' and c>=0xFF000000 and c<=0xFFFFFFFF and math.floor(c) or v
    end
    M.hideBorders=pref.hideBorders==true
    M.border=0xFF000000+M.colors.border%0x1000000
    local rgb=M.rgb(M.colors.background); M.outline=(rgb[1]*0.299+rgb[2]*0.587+rgb[3]*0.114>0.6) and 0xFFF0EDE3 or 0xFF000000
    local opacity=tonumber(pref.opacity) or 81
    M.opacity=math.max(0,math.min(100,math.floor(opacity+0.5)))
    M.background=math.floor(M.opacity*255/100+0.5)*0x1000000+M.colors.background%0x1000000
    for _,k in ipairs({'combat','pet','roll','spells','debuffs'}) do
        local n=type(pref.scales)=='table' and tonumber(pref.scales[k]) or 100
        M.scales[k]=math.max(70,math.min(200,math.floor((n or 100)/10+0.5)*10))
    end
end
M.configure({})
function M.scale(k) return M.scales[k]/100 end
function M.px(v,k) return math.max(1,math.floor(v*M.scale(k)+0.5)) end
function M.resize(f,k) if f then f:SetFontHeight(M.px(M.size,k)); f:SetColorOutline(M.outline) end end
function M.fontStyle(f,k)
    f:SetFontFamily(M.font); f:SetFontHeight(k and M.px(M.size,k) or M.size); f:SetBold(M.bold)
    f:SetColor(M.white); f:SetColorOutline(M.outline)
end
local suffixes={'_EDGE_TOP','_EDGE_BOTTOM','_EDGE_LEFT','_EDGE_RIGHT'}
function M.deletePanel(alias)
    local pm=AshitaCore:GetPrimitiveManager()
    pm:Delete(alias)
    for _,s in ipairs(suffixes) do pm:Delete(alias..s) end
end
function M.createPanel(alias)
    M.deletePanel(alias)
    local pm=AshitaCore:GetPrimitiveManager()
    local bg=pm:Create(alias)
    if not bg then return nil end
    local edges={}
    local function setup(p,color)
        p:SetColor(color); p:SetCanFocus(false); p:SetLocked(true); p:SetLockedZ(true); p:SetVisible(false)
    end
    setup(bg,M.background)
    for i,s in ipairs(suffixes) do
        local p=pm:Create(alias..s)
        if p then setup(p,M.border); edges[i]=p end
    end
    local panel={x=0,y=0,w=0,h=0}
    local function layout(self)
        local x,y,w,h=self.x,self.y,self.w,self.h
        local bounds={{x,y,w,2},{x,y+h-2,w,2},{x,y,2,h},{x+w-2,y,2,h}}
        for i,p in pairs(edges) do
            local b=bounds[i]; p:SetPositionX(b[1]);p:SetPositionY(b[2]);p:SetWidth(math.max(1,b[3]));p:SetHeight(math.max(1,b[4]))
        end
    end
    function panel:SetPositionX(v) if self.x~=v then self.x=v;bg:SetPositionX(v);layout(self) end end
    function panel:SetPositionY(v) if self.y~=v then self.y=v;bg:SetPositionY(v);layout(self) end end
    function panel:SetWidth(v) if self.w~=v then self.w=v;bg:SetWidth(v);layout(self) end end
    function panel:SetHeight(v) if self.h~=v then self.h=v;bg:SetHeight(v);layout(self) end end
    function panel:SetVisible(v)
        if self.visible~=v then bg:SetVisible(v);self.visible=v end
        local edgeVisible=v and not M.hideBorders
        if self.edgeVisible~=edgeVisible then for _,p in pairs(edges) do p:SetVisible(edgeVisible) end;self.edgeVisible=edgeVisible end
    end
    function panel:SetColor(v)
        if self.color~=v then bg:SetColor(v);self.color=v end
        if self.edgeColor~=M.border then for _,e in pairs(edges) do e:SetColor(M.border) end;self.edgeColor=M.border end
    end
    function panel:SetCanFocus(v) bg:SetCanFocus(v) end
    function panel:SetLocked(v) bg:SetLocked(v) end
    function panel:SetLockedZ(v) bg:SetLockedZ(v) end
    return panel
end
-- Fixed-size pools; no allocation during rendering. Fractions use observed recast maxima.
-- Visual interpolation only; authoritative samples still own tracking.
local pools,animated={},{}
local now,lastAnimation=0,nil
local diagnostics=nil
-- Fonts are exclusively owned by the HUD. Cache only successful setter calls.
local fontMethods={}
for _,method in ipairs({'SetFontFamily','SetFontHeight','SetBold','SetColor','SetColorOutline','SetPositionX','SetPositionY','SetAutoResize','SetLocked','SetVisible','SetText'}) do
    fontMethods[method]=function(self,value)
        local d=diagnostics
        if d then d.fontChecks=d.fontChecks+1 end
        if self.values[method]==value then return end
        self.native[method](self.native,value)
        self.values[method]=value
        if d then d.fontWrites=d.fontWrites+1 end
    end
end
function M.cachedFont(native)
    if not native then return nil end
    return setmetatable({native=native,values={}}, {__index=fontMethods})
end
function M.profileSection(name,elapsed)
    if diagnostics then
        local s=diagnostics.sections[name]
        if not s then s={cpu=0,calls=0};diagnostics.sections[name]=s end
        s.cpu=s.cpu+elapsed;s.calls=s.calls+1
    end
end
function M.beginFrame() now=ashita.time.clock()['ms'] end
function M.due(last,interval) return not last or now<last or now-last>=interval end
function M.clock() return now end
function M.countdown(remaining,total,sampled)
    if remaining<=0 or total<=0 then return 0 end
    return {remaining=remaining,total=total,at=sampled or now}
end
function M.fraction(cache,key,remaining,ticksPerSecond)
    if remaining<=0 then return 0 end
    local peak=math.max(cache[key] or 0,remaining); cache[key]=peak
    return M.countdown(remaining/(ticksPerSecond or 1),peak/(ticksPerSecond or 1))
end
function M.barPool(alias,count)
    local pm=AshitaCore:GetPrimitiveManager(); local pool={}; pools[pool]=true
    for i=1,count do
        local name=alias..i; pm:Delete(name); local obj=pm:Create(name)
        if obj then obj:SetCanFocus(false);obj:SetLocked(true);obj:SetLockedZ(true);obj:SetVisible(false) end
        pool[i]={obj=obj,name=name}
    end
    function pool:paint(i,x,y,w,h,fraction,color,visible)
        local r=self[i]; if not r or not r.obj then return end
        r.animation=visible and type(fraction)=='table' and fraction or nil
        r.fullWidth=w
        local f=type(fraction)=='table' and 0 or fraction
        if r.animation then f=math.max(0,math.min(1,(fraction.remaining-math.max(0,now-fraction.at)/1000)/fraction.total)) end
        local width=math.floor(w*f+0.5); local show=visible and width>0
        if show then
            if r.x~=x then r.obj:SetPositionX(x);r.x=x end
            if r.y~=y then r.obj:SetPositionY(y);r.y=y end
            if r.w~=width then r.obj:SetWidth(width);r.w=width end
            if r.h~=h then r.obj:SetHeight(h);r.h=h end
            if r.color~=color then r.obj:SetColor(color);r.color=color end
        end
        if r.visible~=show then r.obj:SetVisible(show);r.visible=show end
        animated[r]=r.animation and show and true or nil
    end
    function pool:hide() for _,r in ipairs(self) do r.animation=nil; animated[r]=nil; if r.obj and r.visible then r.obj:SetVisible(false);r.visible=false end end end
    function pool:destroy() pools[self]=nil; for _,r in ipairs(self) do animated[r]=nil; pm:Delete(r.name) end end
    return pool
end
function M.animate()
    if next(animated)==nil or not M.due(lastAnimation,1000/30) then return end
    lastAnimation=now
    local checked,writes=0,0
    for r in pairs(animated) do
            local a=r.animation
            if a and r.obj and r.visible then
                checked=checked+1
                local width=math.floor(r.fullWidth*math.max(0,math.min(1,(a.remaining-math.max(0,now-a.at)/1000)/a.total))+0.5)
                if width<=0 then r.obj:SetVisible(false);r.visible=false;r.animation=nil;animated[r]=nil;writes=writes+1
                elseif width~=r.w then r.obj:SetWidth(width);r.w=width;writes=writes+1 end
            end
    end
    if diagnostics then diagnostics.ticks=diagnostics.ticks+1;diagnostics.checked=diagnostics.checked+checked;diagnostics.writes=diagnostics.writes+writes end
end
function M.profileStart() diagnostics={start=now,ticks=0,checked=0,writes=0,frames=0,cpu=0,fontChecks=0,fontWrites=0,sections={}} end
function M.profileFrame(cpu) if diagnostics then diagnostics.frames=diagnostics.frames+1;diagnostics.cpu=diagnostics.cpu+cpu end end
function M.profiling() return diagnostics~=nil end
function M.profileStop()
    local d=diagnostics;diagnostics=nil
    if not d then return 'No active performance sample.' end
    local count=0;for pool in pairs(pools) do count=count+#pool end
    local summary=string.format('Sample %.1fs: %d frames, %.3f s render CPU, %d animation ticks, %d animated rows checked, %d native animation writes, %d pooled primitives.',math.max(0,now-d.start)/1000,d.frames,d.cpu,d.ticks,d.checked,d.writes,count)
    local lines={summary}
    for _,name in ipairs({'core','combat','spells','debuffs','animation','ui'}) do
        local s=d.sections[name]
        if s then lines[#lines+1]=string.format('%s: %.3f s CPU, %d calls, %.3f ms/frame',name,s.cpu,s.calls,1000*s.cpu/math.max(1,d.frames)) end
    end
    lines[#lines+1]=string.format('Font setters: %d checked, %d native writes.',d.fontChecks,d.fontWrites)
    return table.concat(lines,'\n[CombatHUD] ')
end
return M
