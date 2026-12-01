-- Integrated engine; metadata belongs to master CombatHUD.
addon.name = 'debuffhud';
addon.author = 'Nicolbolas';
addon.version = '0.2.1';
addon.desc = 'Standalone experimental enemy-only debuff tracker (XIUI-inspired).';
addon.link = '';
require 'common';
local A=CombatHUDAppearance;
local DEBUFF_HUD_X=430; local DEBUFF_HUD_Y=250;
local HUD_FONT_SIZE=A.px(A.size,"debuffs"); local HUD_LINE_HEIGHT=A.px(A.line,"debuffs");
local HUD_BACKGROUND_COLOR=A.background; local HUD_BACKGROUND_PADDING=A.px(A.padding,"debuffs"); local DEBUFF_BACKGROUND_ALIAS=nil; local DEBUFF_BACKGROUND=nil;
local function GetCurrentTarget() local tm=AshitaCore:GetMemoryManager():GetTarget(); local em=AshitaCore:GetMemoryManager():GetEntity(); if tm==nil or em==nil then return nil end local i=tm:GetTargetIndex(0); if i==nil or i==0 then return nil end local id=em:GetServerId(i); if id==nil or id==0 then return nil end return {Id=id,Name=em:GetName(i) or 'Unknown',Index=i}; end

-- ============================================================
-- DEBUFF HUD
-- ============================================================

local DebuffHUD = {
    Lines = {},

    MaxLines = 44,
    VisibleLines = 0,

    Dragging = false,

    DragOffsetX = 0,
    DragOffsetY = 0,

    Width = A.px(340,"debuffs"),

    PacketEventName = 'DEBUFFHUD_DebuffPackets',

    Targets = {},
};

local bars, alerts
local UpdateDebuffHUD
local function InitializeHudBackgrounds()
    DEBUFF_BACKGROUND_ALIAS = 'DEBUFFHUD_BACKGROUND'
    local pm = AshitaCore:GetPrimitiveManager()
    A.deletePanel(DEBUFF_BACKGROUND_ALIAS)
    DEBUFF_BACKGROUND = A.createPanel(DEBUFF_BACKGROUND_ALIAS)
    alerts=A.barPool('DEBUFFHUD_ALERT_',DebuffHUD.MaxLines)
    bars=A.barPool('DEBUFFHUD_ACTIVE_',DebuffHUD.MaxLines)
    if DEBUFF_BACKGROUND then
        DEBUFF_BACKGROUND:SetColor(HUD_BACKGROUND_COLOR)
        DEBUFF_BACKGROUND:SetCanFocus(false)
        DEBUFF_BACKGROUND:SetLocked(true)
        DEBUFF_BACKGROUND:SetLockedZ(true)
    end
end
local function UpdateHudBackgrounds()
    if not DEBUFF_BACKGROUND then return end
    DEBUFF_BACKGROUND:SetPositionX(DEBUFF_HUD_X - HUD_BACKGROUND_PADDING)
    DEBUFF_BACKGROUND:SetPositionY(DEBUFF_HUD_Y - HUD_BACKGROUND_PADDING)
    DEBUFF_BACKGROUND:SetWidth(DebuffHUD.Width + 2 * HUD_BACKGROUND_PADDING)
    DEBUFF_BACKGROUND:SetHeight(math.max(DebuffHUD.VisibleLines, 1) * HUD_LINE_HEIGHT + 2 * HUD_BACKGROUND_PADDING)
    DEBUFF_BACKGROUND:SetVisible(true)
end
local function DestroyHudBackgrounds()
    if bars then bars:destroy();bars=nil end
    if alerts then alerts:destroy();alerts=nil end
    if DEBUFF_BACKGROUND_ALIAS then A.deletePanel(DEBUFF_BACKGROUND_ALIAS) end
    DEBUFF_BACKGROUND = nil
end
local HudPositionsInitialized = false
local function GetSafePlayerName()
    local party = AshitaCore:GetMemoryManager():GetParty()
    if not party then return nil end
    local name = party:GetMemberName(0)
    if not name or name == '' then return nil end
    return name:gsub('[^%w_%-]', '_')
end
local function LoadHudPositions()
    if not GetSafePlayerName() then return false end
    local t=CombatHUDSettings.readPreference('debuffPosition') or {}
    if type(t.DEBUFF_HUD_X)=='number' then DEBUFF_HUD_X=t.DEBUFF_HUD_X end
    if type(t.DEBUFF_HUD_Y)=='number' then DEBUFF_HUD_Y=t.DEBUFF_HUD_Y end
    HudPositionsInitialized=true;return true
end
local function SaveHudPositions()
    if HudPositionsInitialized then CombatHUDSettings.writePreference('debuffPosition',{DEBUFF_HUD_X=math.floor(DEBUFF_HUD_X),DEBUFF_HUD_Y=math.floor(DEBUFF_HUD_Y)}) end
end
-- ============================================================
-- TARGET DEBUFF ESTIMATES
-- ============================================================

local TrackedDebuffs = {
    ['Dia'] = 60,
    ['Dia II'] = 120,

    ['Bio'] = 60,
    ['Bio II'] = 120,

    ['Poison'] = 90,
    ['Poison II'] = 120,

    ['Slow'] = 180,
    ['Paralyze'] = 120,

    ['Blind'] = 180,
    ['Silence'] = 120,

    ['Gravity'] = 120,
    ['Bind'] = 60,
    ['Stun'] = 5,

    ['Sleep'] = 60,
    ['Sleep II'] = 90,

    ['Sleepga'] = 60,
    ['Sleepga II'] = 90,

    ['Burn'] = 120,
    ['Frost'] = 120,
    ['Choke'] = 120,
    ['Rasp'] = 120,
    ['Shock'] = 120,
    ['Drown'] = 120,
};


-- ============================================================
-- FONT CREATION
--
-- Ashita's native FontManager supports outline color but
-- does not expose an outline-width setter.
--
-- The white outline therefore uses Ashita's native fixed
-- outline thickness.
-- ============================================================

local function CreateFont(alias, x, y)

    AshitaCore:GetFontManager():Delete(alias);

    local font =
        A.cachedFont(AshitaCore:GetFontManager():Create(alias));


    if (font ~= nil) then

        A.fontStyle(font,"debuffs");

        font:SetPositionX(x);
        font:SetPositionY(y);

        font:SetAutoResize(true);
        font:SetLocked(true);
        font:SetVisible(true);

        font:SetText('');

    end


    return font;

end


-- ============================================================
-- DEBUFF HUD CREATION
-- ============================================================

local function InitializeDebuffHUD()

    for i = 1, DebuffHUD.MaxLines do

        local alias =
            'DEBUFFHUD_LINE_'
            .. tostring(i);

        DebuffHUD.Lines[i] =
            CreateFont(
                alias,
                DEBUFF_HUD_X,
                DEBUFF_HUD_Y
                    + (
                        (i - 1)
                        * HUD_LINE_HEIGHT
                    )
            );

    end

end


local function DestroyDebuffHUD()

    for i = 1, DebuffHUD.MaxLines do

        AshitaCore:GetFontManager():Delete(
            'DEBUFFHUD_LINE_'
            .. tostring(i)
        );

        DebuffHUD.Lines[i] = nil;

    end

end


local function SetDebuffHudLine(
    index,
    text,
    color
)

    local line =
        DebuffHUD.Lines[index];

    if (line ~= nil) then

        line:SetText(
            text or ''
        );

        line:SetColor(
            color or A.colors.cooldown
        );

        line:SetVisible(true);

    end

end


local function ClearUnusedDebuffLines(
    startIndex
)

    for i = startIndex, DebuffHUD.MaxLines do

        if (
            DebuffHUD.Lines[i] ~= nil
        ) then

            DebuffHUD.Lines[i]:SetText('');

        end

    end

end


local function UpdateDebuffHudPositions()

    for i = 1, DebuffHUD.MaxLines do

        local line =
            DebuffHUD.Lines[i];

        if (line ~= nil) then

            line:SetPositionX(
                DEBUFF_HUD_X
            );

            line:SetPositionY(
                DEBUFF_HUD_Y
                + (
                    (i - 1)
                    * HUD_LINE_HEIGHT
                )
            );

        end

    end


    if UpdateDebuffHUD then UpdateDebuffHUD() end
    UpdateHudBackgrounds();

end


local function IsMouseOverDebuffHud(
    x,
    y
)

    local height =
        math.max(
            DebuffHUD.VisibleLines,
            1
        )
        * HUD_LINE_HEIGHT;


    return (
        x >= DEBUFF_HUD_X
        and x <=
            DEBUFF_HUD_X
            + DebuffHUD.Width

        and y >= DEBUFF_HUD_Y
        and y <=
            DEBUFF_HUD_Y
            + height
    );

end


local function RegisterHudMovement()
    ashita.events.register('key','DEBUFFHUD_HUD_Key',function(e)
        if e.wparam == 0x10 then
            DebuffHUD.ShiftDown = bit.band(e.lparam, bit.lshift(0x8000,0x10)) ~= bit.lshift(0x8000,0x10)
            if not DebuffHUD.ShiftDown and DebuffHUD.Dragging then DebuffHUD.Dragging=false; SaveHudPositions() end
        end
    end)
    ashita.events.register('mouse','DEBUFFHUD_HUD_Mouse',function(e)
        if e.message == 512 and DebuffHUD.ShiftDown and DebuffHUD.Dragging then
            DEBUFF_HUD_X=e.x-DebuffHUD.DragOffsetX; DEBUFF_HUD_Y=e.y-DebuffHUD.DragOffsetY
            UpdateDebuffHudPositions(); e.blocked=true; return
        end
        if e.message == 513 and DebuffHUD.ShiftDown and IsMouseOverDebuffHud(e.x,e.y) then
            DebuffHUD.Dragging=true; DebuffHUD.DragOffsetX=e.x-DEBUFF_HUD_X; DebuffHUD.DragOffsetY=e.y-DEBUFF_HUD_Y
            e.blocked=true; return
        end
        if e.message == 514 and DebuffHUD.Dragging then
            DebuffHUD.Dragging=false; SaveHudPositions(); e.blocked=true
        end
    end)
end
local function UnregisterHudMovement()
    ashita.events.unregister('key','DEBUFFHUD_HUD_Key')
    ashita.events.unregister('mouse','DEBUFFHUD_HUD_Mouse')
end
local function FormatSeconds(seconds)

    if (seconds < 0) then
        seconds = 0;
    end

    seconds =
        math.ceil(seconds);

    local minutes =
        math.floor(
            seconds / 60
        );

    local remaining =
        seconds % 60;


    return string.format(
        '%02d:%02d',
        minutes,
        remaining
    );

end


-- ============================================================
-- DEBUFF STORAGE
-- ============================================================

local function AddTrackedDebuff(
    targetId,
    targetName,
    debuffName,
    duration
)

    if (
        targetId == nil
        or debuffName == nil
        or duration == nil
    ) then
        return;
    end


    if (
        DebuffHUD.Targets[
            targetId
        ] == nil
    ) then

        DebuffHUD.Targets[
            targetId
        ] = {
            Name =
                targetName
                or 'Unknown',

            Effects = {},
        };

    end


    local target =
        DebuffHUD.Targets[
            targetId
        ];


    if (
        targetName ~= nil
        and targetName ~= ''
    ) then

        target.Name =
            targetName;

    end


    target.Effects[
        debuffName
    ] = {
        Name = debuffName,
        Duration = duration,

        StartTime =
            ashita.time.clock()['ms'],
    };

end


-- Display feedback durations, in milliseconds.
local EARLY_END_FLASH_MS = 3000
local NORMAL_END_RED_MS = 900
local EARLY_END_TOLERANCE_SEC = 1.5
local function MarkEffectEnded(effect, early)
    if not effect or effect.EndedAt then return end
    effect.EndedAt = ashita.time.clock()['ms']
    effect.EndKind = early and 'early' or 'normal'
end

local function RemoveExpiredDebuffs()

    local now =
        ashita.time.clock()['ms'];


    for _, target
        in pairs(
            DebuffHUD.Targets
        )
    do

        for name, effect
            in pairs(
                target.Effects
            )
        do

            local elapsed =
                (
                    now
                    - effect.StartTime
                )
                / 1000;


            if effect.EndedAt then
                local hold = effect.EndKind == 'early' and EARLY_END_FLASH_MS or NORMAL_END_RED_MS
                if now - effect.EndedAt >= hold then
                    target.Effects[name] = nil
                end
            elseif elapsed >= effect.Duration then
                MarkEffectEnded(effect, false)
            end

        end

    end

end


-- ============================================================
-- DEBUFF HUD UPDATE
-- ============================================================

local GetEntityNameById;
local function DebuffPreferences()
    local p=CombatHUDSettings.readPreference('debuffDisplay')
    return type(p)=='table' and p or {}
end
local function PaintDebuffGraphics(index,e,now,p)
    local y=DEBUFF_HUD_Y+(index-1)*HUD_LINE_HEIGHT
    local fraction=e and not e.EndedAt and A.countdown(e.Remaining,e.Duration,now) or 0
    local pulse=0
    local color=A.colors.warning
    if e and p.pulse~=false then
        if e.EndKind=='early' then pulse=0.22+0.22*(1+math.cos((now-e.EndedAt)*math.pi/500))/2;color=A.colors.blocked
        elseif not e.EndedAt and e.Remaining<=10 then pulse=0.08+0.12*(1+math.cos(now*math.pi/750))/2 end
    end
    local tint=math.floor(pulse*255)*0x1000000+color%0x1000000
    if alerts then alerts:paint(index,DEBUFF_HUD_X,y,DebuffHUD.Width,HUD_LINE_HEIGHT-2,pulse>0 and 1 or 0,tint,true) end
    if bars then bars:paint(index,DEBUFF_HUD_X,y+HUD_LINE_HEIGHT-2,DebuffHUD.Width,2,fraction,A.colors.underline,true) end
end
UpdateDebuffHUD=function()
    RemoveExpiredDebuffs();
    local current = GetCurrentTarget();
    local now = ashita.time.clock()['ms'];
    local groups = {};
    local pref=DebuffPreferences()
    local limit=math.max(4,math.min(DebuffHUD.MaxLines,math.floor(tonumber(pref.maxLines) or 12)))
    if pref.unlimited then limit=DebuffHUD.MaxLines end
    local totalEffects=0
    for id, mob in pairs(DebuffHUD.Targets) do
        local effects = {};
        for name, effect in pairs(mob.Effects) do
            local remaining = effect.Duration - (now - effect.StartTime) / 1000;
            if remaining > 0 or effect.EndedAt then
                effects[#effects + 1] = {
                    Name = name, Remaining = math.max(0, remaining),
                    Duration=effect.Duration, EndedAt = effect.EndedAt, EndKind = effect.EndKind
                };
            end
        end
        if #effects > 0 then
            totalEffects=totalEffects+#effects
            table.sort(effects, function(a,b)
                if (a.EndKind=="early")~=(b.EndKind=="early") then return a.EndKind=="early" end
                if a.Remaining == b.Remaining then return a.Name < b.Name end
                return a.Remaining < b.Remaining;
            end);
            local name = GetEntityNameById and GetEntityNameById(id) or nil;
            -- Names are also cached at the time of successful application.
            groups[#groups + 1] = { Id=id, Name=name or mob.Name or ('Enemy '..tostring(id)), Effects=effects,
                Current=(current ~= nil and current.Id == id), Early=effects[1].EndKind=="early", Urgent=effects[1].Remaining<=10 };
        else
            DebuffHUD.Targets[id] = nil;
        end
    end
    table.sort(groups, function(a,b)
        if a.Current ~= b.Current then return a.Current end
        if a.Early~=b.Early then return a.Early end
        if a.Urgent~=b.Urgent then return a.Urgent end
        if a.Name ~= b.Name then return a.Name < b.Name end
        return a.Id < b.Id;
    end);
    local line,shown=1,0
    local budget=limit
    if 1+#groups+totalEffects>limit then budget=limit-1 end
    local function row(text,color,e)
        SetDebuffHudLine(line,text,color)
        PaintDebuffGraphics(line,e,now,pref)
        line=line+1
    end
    row('=== ENEMY DEBUFFS ('..#groups..') ===',A.colors.heading)
    if #groups==0 then row('No confirmed debuffs observed',A.colors.cooldown) end
    for _,group in ipairs(groups) do
        if line+1>budget then break end
        local code=pref.showCodes~=false and string.format('[%03X] ',group.Id%0x1000) or ''
        row((group.Current and '> ' or '  ')..code..group.Name,group.Current and A.colors.target or A.colors.secondary)
        for _,effect in ipairs(group.Effects) do
            if line>budget then break end
            local color=effect.EndedAt and A.colors.blocked or (effect.Remaining<=30 and A.colors.warning or A.colors.ready)
            row(string.format('   %-22s %s',effect.Name,effect.EndedAt and 'ENDED' or FormatSeconds(effect.Remaining)),color,effect)
            shown=shown+1
        end
    end
    if shown<totalEffects then row('+'..(totalEffects-shown)..' effects hidden',A.colors.secondary) end
    DebuffHUD.VisibleLines=line-1
    ClearUnusedDebuffLines(line)
    for i=line,DebuffHUD.MaxLines do PaintDebuffGraphics(i,nil,now,pref) end

end

-- ============================================================
-- ACTION PACKET PARSER
-- ============================================================

local function ParseActionPacket(
    packet
)

    local result = {};


    if (
        string.byte(packet)
        ~= 0x28
    ) then
        return result;
    end


    local data =
        packet:totable();


    result.actor_id =
        ashita.bits.unpack_be(
            data,
            40,
            32
        );

    result.target_count =
        ashita.bits.unpack_be(
            data,
            72,
            10
        );

    result.type =
        ashita.bits.unpack_be(
            data,
            82,
            4
        );

    result.param =
        ashita.bits.unpack_be(
            data,
            86,
            16
        );

    result.targets = {};


    local offset = 150;


    for i = 1, result.target_count do

        local target = {};


        target.id =
            ashita.bits.unpack_be(
                data,
                offset,
                32
            );

        target.action_count =
            ashita.bits.unpack_be(
                data,
                offset + 32,
                4
            );

        target.actions = {};

        offset =
            offset + 36;


        for n = 1, target.action_count do

            local action = {};


            action.param =
                ashita.bits.unpack_be(
                    data,
                    offset + 27,
                    17
                );

            action.message =
                ashita.bits.unpack_be(
                    data,
                    offset + 44,
                    10
                );

            action.has_add_effect =
                ashita.bits.unpack_be(
                    data,
                    offset + 85,
                    1
                )
                == 1;

            offset =
                offset + 86;


            if (
                action.has_add_effect
            ) then

                offset =
                    offset + 37;

            end


            local hasSpike =
                ashita.bits.unpack_be(
                    data,
                    offset,
                    1
                )
                == 1;

            offset =
                offset + 1;


            if (hasSpike) then

                offset =
                    offset + 34;

            end


            table.insert(
                target.actions,
                action
            );

        end


        table.insert(
            result.targets,
            target
        );

    end


    return result;

end


-- ============================================================
-- ENTITY LOOKUP
-- ============================================================

GetEntityNameById = function(id) if id==nil then return nil end local em=AshitaCore:GetMemoryManager():GetEntity(); if em==nil then return nil end for i=0,2303 do if em:GetServerId(i)==id then return em:GetName(i) end end return nil end

-- ============================================================
-- DEBUFF PACKET HANDLING
-- ============================================================

local SuccessfulDebuffMessages = {
    [2] = true,
    [236] = true,
    [237] = true,
    [252] = true,
    [268] = true,
    [271] = true,
};


-- XIUI-derived effect mappings. Used only to clear a known active effect;
-- no new effect is inferred from an expiry/removal packet.
local EffectBuffIds = {
    ['Dia']=134, ['Dia II']=134, ['Bio']=135, ['Bio II']=135,
    ['Poison']=3, ['Poison II']=3, ['Paralyze']=4, ['Blind']=5,
    ['Silence']=6, ['Stun']=10, ['Bind']=11, ['Gravity']=12,
    ['Slow']=13, ['Sleep']=2, ['Sleep II']=19,
    ['Sleepga']=2, ['Sleepga II']=19,
};
local StatusOffMessages = {
    [64]=true, [159]=true, [168]=true, [204]=true, [206]=true,
    [321]=true, [322]=true, [341]=true, [342]=true, [343]=true,
    [344]=true, [350]=true, [378]=true, [531]=true,
    [647]=true, [805]=true, [806]=true,
};
local StatusOnMessages = {
    [101]=true, [127]=true, [160]=true, [164]=true, [166]=true,
    [186]=true, [194]=true, [203]=true, [205]=true, [230]=true,
    [236]=true, [266]=true, [267]=true, [268]=true, [269]=true,
    [237]=true, [271]=true, [272]=true, [277]=true, [278]=true,
    [279]=true, [280]=true, [319]=true, [320]=true, [375]=true,
    [412]=true, [645]=true, [754]=true, [755]=true, [804]=true,
};
local SpellDamageMessages = {[2]=true,[252]=true,[264]=true,[265]=true};
local DiaNames = {['Dia']=true,['Dia II']=true};
local BioNames = {['Bio']=true,['Bio II']=true};
local DeathMessages = {
    [6] = true,
    [20] = true,
    [113] = true,
    [406] = true,
    [605] = true,
    [646] = true,
};


-- Common FFXI monster server IDs occupy the 0x01xxxxxx range;
-- player IDs are typically 0x10xxxxxx. Avoid rejecting 0x01xxxxxx mobs.
-- This range filter is provisional pending in-game packet validation.
local function IsEnemyServerId(id)
    return type(id) == 'number' and id >= 0x01000000 and id < 0x10000000;
end

local function HandleDebuffAction(
    action
)

    if (
        action == nil
        or action.targets == nil
        or action.type ~= 4
    ) then
        return;
    end


    local spell =
        AshitaCore:
        GetResourceManager():
        GetSpellById(
            action.param
        );


    if (
        spell == nil
        or spell.Name == nil
    ) then
        return;
    end


    local spellName =
        spell.Name[1];

    local duration =
        TrackedDebuffs[
            spellName
        ];


    if (duration == nil) then
        return;
    end


    for _, target
        in ipairs(
            action.targets
        )
    do

        for _, result
            in ipairs(
                target.actions
            )
        do

            if IsEnemyServerId(target.id) and (StatusOnMessages[result.message] or
                ((DiaNames[spellName] or BioNames[spellName]) and SpellDamageMessages[result.message])) then

                local previous = DebuffHUD.Targets[target.id];
                if previous then
                    if DiaNames[spellName] then previous.Effects['Bio']=nil; previous.Effects['Bio II']=nil; end
                    if BioNames[spellName] then previous.Effects['Dia']=nil; previous.Effects['Dia II']=nil; end
                    if spellName == 'Sleep II' or spellName == 'Sleepga II' then
                        previous.Effects['Sleep']=nil; previous.Effects['Sleepga']=nil;
                    end
                end
                AddTrackedDebuff(
                    target.id,

                    GetEntityNameById(
                        target.id
                    ),

                    spellName,
                    duration
                );

                break;

            end

        end

    end

end


local function HandleActionMessage(data)
    local ok, targetId, param, messageId = pcall(function()
        return struct.unpack('I', data, 0x09),
               struct.unpack('I', data, 0x0D),
               struct.unpack('H', data, 0x19) % 32768;
    end);
    if not ok then return end
    if DeathMessages[messageId] then
        DebuffHUD.Targets[targetId] = nil;
        return;
    end
    if not StatusOffMessages[messageId] then return end
    local mob = DebuffHUD.Targets[targetId];
    if not mob then return end
    for name, buffId in pairs(EffectBuffIds) do
        if buffId == param or (param == 2 and (buffId == 19 or buffId == 2)) then
            local effect = mob.Effects[name]
            if effect then
                local remaining = effect.Duration - (ashita.time.clock()['ms'] - effect.StartTime) / 1000
                MarkEffectEnded(effect, remaining > EARLY_END_TOLERANCE_SEC)
            end
        end
    end
end

local function RegisterDebuffPackets()

    ashita.events.register(
        'packet_in',
        DebuffHUD.PacketEventName,
        function(e)

            if (e.blocked) then
                return;
            end


            if (
                e.id == 0x028
            ) then

                local ok, action = pcall(ParseActionPacket, e.data);
                if ok then HandleDebuffAction(action); end


            elseif (
                e.id == 0x029
            ) then

                HandleActionMessage(
                    e.data
                );


            elseif (
                e.id == 0x000A
            ) then

                DebuffHUD.Targets = {};

            end

        end
    );

end


local function UnregisterDebuffPackets()

    ashita.events.unregister(
        'packet_in',
        DebuffHUD.PacketEventName
    );

end


-- ============================================================
-- v0.1.0: independent visibility: XIUI-inspired menu / login visibility.
-- Only the rendering visibility is affected; timers and packets continue.
-- Signature and menu filtering adapted from XIUI (MIT, tirem / Team XIUI).
-- ============================================================
local Visibility = { ManualHidden=false, LastHidden=nil, MenuPointer=0, SignatureReady=false };
local IGNORED_MENUS = {
    inline=true, playermo=true, chatctrl=true, magselec=true,
    magic=true, abiselec=true, ability=true, mount=true,
};

local function InitializeMenuSignature()
    if Visibility.SignatureReady then return; end
    Visibility.SignatureReady = true;
    local ok, address = pcall(function()
        return ashita.memory.find('FFXiMain.dll', 0,
            '8B480C85C974??8B510885D274??3B05', 16, 0);
    end);
    if ok and type(address)=='number' and address > 0 then
        Visibility.MenuPointer = address;
    else
        -- Automatic menu hiding unavailable; remain silent during normal gameplay.
    end
end

local function GetMenuShortName()
    if Visibility.MenuPointer == 0 then return ''; end
    local ok, name = pcall(function()
        local ptr = ashita.memory.read_uint32(Visibility.MenuPointer);
        if not ptr or ptr == 0 then return ''; end
        local sub = ashita.memory.read_uint32(ptr);
        if not sub or sub == 0 then return ''; end
        local header = ashita.memory.read_uint32(sub + 4);
        if not header or header == 0 then return ''; end
        return ashita.memory.read_string(header + 0x46, 16) or '';
    end);
    if not ok or type(name) ~= 'string' then return ''; end
    name = name:gsub('%z', ''):gsub('%s+$', '');
    return name:match('^menu%s+(.+)') or name;
end

local function IsCharacterActive()
    local ok, active = pcall(function()
        local party = AshitaCore:GetMemoryManager():GetParty();
        if not party then return false; end
        local idx = party:GetMemberTargetIndex(0);
        if not idx or idx == 0 then return false; end
        local name = party:GetMemberName(0);
        return name ~= nil and name ~= '';
    end);
    return ok and active == true;
end

-- Phase 6.3: an empty DebuffHUD is useful information. Auto-hide only
-- responds to game menus/chat; Always remains visible in those contexts.
local function ShouldHidePanels()
    local mode = CombatHUDVisibility and CombatHUDVisibility('debuffs') or 'always'
    if mode == 'disabled' or Visibility.ManualHidden then return true end
    if not IsCharacterActive() then return true end
    if mode == 'always' then return false end
    local menu = GetMenuShortName()
    return menu ~= '' and not IGNORED_MENUS[menu]
end

local function ApplyPanelVisibility()
    local hidden = ShouldHidePanels()
    if hidden then if bars then bars:hide() end; if alerts then alerts:hide() end end
    if Visibility.LastHidden == hidden then return end
    Visibility.LastHidden = hidden
    for i = 1, DebuffHUD.MaxLines do
        if DebuffHUD.Lines[i] then DebuffHUD.Lines[i]:SetVisible(not hidden) end
    end
    if DEBUFF_BACKGROUND then DEBUFF_BACKGROUND:SetVisible(not hidden) end
    if hidden then if bars then bars:hide() end; if alerts then alerts:hide() end end
end
local FrameCounter = 0
local function EnsureHudPositionsInitialized()
    if HudPositionsInitialized then return end
    if LoadHudPositions() then UpdateDebuffHudPositions(); UpdateHudBackgrounds() end
end
local function PrintHelp()
    print('[DebuffHUD v0.2.2] /dhud hide | show | clear | menu | help')
    print('  Shift + left-click and drag to move the debuff panel.')
    print('  /addon reload debuffhud  - reload the addon')
end
ashita.events.register('command','DEBUFFHUD_Command',function(e)
    local args=e.command:args()
    if #args==0 or not args[1]:any('/dhud','/debuffhud') then return end
    e.blocked=true
    local cmd=args[2] and args[2]:lower() or 'help'
    if cmd=='hide' then Visibility.ManualHidden=true; Visibility.LastHidden=nil; ApplyPanelVisibility(); print('[DebuffHUD] Hidden.')
    elseif cmd=='show' then Visibility.ManualHidden=false; Visibility.LastHidden=nil; ApplyPanelVisibility(); print('[DebuffHUD] Automatic visibility restored.')
    elseif cmd=='clear' then DebuffHUD.Targets={}; print('[DebuffHUD] Tracking cleared.')
    elseif cmd=='menu' then local m=GetMenuShortName(); print('[DebuffHUD] Menu: '..(m~='' and m or '(none)'))
    else PrintHelp() end
end)
ashita.events.register('load','DEBUFFHUD_Load',function()
    LoadHudPositions(); InitializeDebuffHUD(); InitializeHudBackgrounds(); UpdateHudBackgrounds()
    RegisterHudMovement(); RegisterDebuffPackets(); UpdateDebuffHUD()
    InitializeMenuSignature(); ApplyPanelVisibility()
    -- Master CombatHUD handles startup announcements and help.
end)
ashita.events.register('unload','DEBUFFHUD_Unload',function()
    SaveHudPositions(); UnregisterDebuffPackets(); UnregisterHudMovement()
    DestroyHudBackgrounds(); DestroyDebuffHUD()
end)
ashita.events.register('d3d_present','DEBUFFHUD_Present',function()
    EnsureHudPositionsInitialized();
    if A.due(DebuffHUD.lastRefresh,250) then DebuffHUD.lastRefresh=A.clock(); UpdateDebuffHUD(); UpdateHudBackgrounds(); Visibility.LastHidden=nil end
    ApplyPanelVisibility()
end)

DebuffHUDModuleAPI = { clear=function() DebuffHUD.Targets={}; UpdateDebuffHUD(); UpdateHudBackgrounds(); Visibility.LastHidden=nil; ApplyPanelVisibility() end }

ashita.events.register('appearance','DEBUFFHUD_Appearance',function()
    HUD_BACKGROUND_COLOR=A.background; if DEBUFF_BACKGROUND then DEBUFF_BACKGROUND:SetColor(A.background) end
    HUD_FONT_SIZE=A.px(A.size,'debuffs');HUD_LINE_HEIGHT=A.px(A.line,'debuffs');HUD_BACKGROUND_PADDING=A.px(A.padding,'debuffs');DebuffHUD.Width=A.px(340,'debuffs')
    for _,f in pairs(DebuffHUD.Lines) do A.resize(f,'debuffs') end
    UpdateDebuffHudPositions()
end)
