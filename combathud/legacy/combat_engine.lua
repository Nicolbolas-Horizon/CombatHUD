addon.name = 'combathud';
addon.author = 'Nicolbolas';
addon.version = '1.7.0-experimental1';
addon.desc = 'Standalone combat HUD with automatic job ability discovery.';
addon.link = '';
require 'common';
local A=CombatHUDAppearance;

local HUD_X=25; local HUD_Y=250;
local HUD_FONT_SIZE=A.px(A.size,"combat"); local HUD_LINE_HEIGHT=A.px(A.line,"combat"); local RECAST_TICKS_PER_SECOND=60;
local HUD_BACKGROUND_COLOR=A.background; local HUD_BACKGROUND_PADDING=A.px(A.padding,"combat"); local HUD_BACKGROUND_ALIAS=nil; local HUD_BACKGROUND=nil;
local JOBS={[1]='WAR',[2]='MNK',[3]='WHM',[4]='BLM',[5]='RDM',[6]='THF',[7]='PLD',[8]='DRK',[9]='BST',[10]='BRD',[11]='RNG',[12]='SAM',[13]='NIN',[14]='DRG',[15]='SMN',[16]='BLU',[17]='COR',[18]='PUP',[19]='DNC',[20]='SCH',[21]='GEO',[22]='RUN'};
local function GetJobs() local p=AshitaCore:GetMemoryManager():GetPlayer(); if p==nil then return nil,nil; end return JOBS[p:GetMainJob()] or '---', JOBS[p:GetSubJob()] or '---'; end
local function GetBuffCount(v) local p=AshitaCore:GetMemoryManager():GetPlayer(); if p==nil then return 0; end local buffs=p:GetBuffs(); if buffs==nil then return 0; end local c=0; for i=0,31 do local id=buffs[i]; if id~=nil and id~=0 and id~=255 then if type(v)=='number' and id==v then c=c+1 elseif type(v)=='string' then local n=AshitaCore:GetResourceManager():GetString('buffs.names',id); if n~=nil and string.lower(n)==string.lower(v) then c=c+1 end end end end return c; end
-- ============================================================
-- MAIN HUD
-- ============================================================

local HUD_STATUS_RIGHT = A.px(245,"combat");
local HUD_RECAST_RIGHT = A.px(328,"combat"); -- HUD.Width (340) minus 12px content margin

local HUD = {
    DisplayStatus = {},
    DisplayRecast = {},
    Lines = {},
    StatusLines = {},
    RecastLines = {},

    FrameCounter = 0,

    MaxLines = 80,
    VisibleLines = 0,

    EventName = 'COMBATHUD_AbilityHUD',
    MouseEventName = 'COMBATHUD_HUD_Mouse',
    KeyEventName = 'COMBATHUD_HUD_Key',

    ShiftDown = false,
    Dragging = false,

    DragOffsetX = 0,
    DragOffsetY = 0,

    Width = A.px(340,"combat"),
};


-- ============================================================
-- HUD BACKGROUNDS
-- ============================================================

local function InitializeHudBackgrounds()

    HUD_BACKGROUND_ALIAS =
        'COMBATHUD_HUD_BACKGROUND';


    A.deletePanel(
        HUD_BACKGROUND_ALIAS
    );


    HUD_BACKGROUND =
        A.createPanel(
            HUD_BACKGROUND_ALIAS
        );


    if (HUD_BACKGROUND ~= nil) then

        HUD_BACKGROUND:SetPositionX(
            HUD_X - HUD_BACKGROUND_PADDING
        );

        HUD_BACKGROUND:SetPositionY(
            HUD_Y - HUD_BACKGROUND_PADDING
        );

        HUD_BACKGROUND:SetWidth(
            HUD.Width
            + (HUD_BACKGROUND_PADDING * 2)
        );

        HUD_BACKGROUND:SetHeight(
            HUD_LINE_HEIGHT
            + (HUD_BACKGROUND_PADDING * 2)
        );

        HUD_BACKGROUND:SetColor(
            HUD_BACKGROUND_COLOR
        );

        HUD_BACKGROUND:SetCanFocus(false);
        HUD_BACKGROUND:SetLocked(true);
        HUD_BACKGROUND:SetLockedZ(true);
        HUD_BACKGROUND:SetVisible(true);

    end

end


local function UpdateHudBackgrounds()

    if (HUD_BACKGROUND ~= nil) then

        HUD_BACKGROUND:SetPositionX(
            HUD_X - HUD_BACKGROUND_PADDING
        );

        HUD_BACKGROUND:SetPositionY(
            HUD_Y - HUD_BACKGROUND_PADDING
        );

        HUD_BACKGROUND:SetWidth(
            HUD.Width
            + (HUD_BACKGROUND_PADDING * 2)
        );

        HUD_BACKGROUND:SetHeight(
            math.max(
                HUD.VisibleLines,
                1
            )
            * HUD_LINE_HEIGHT
            + (HUD_BACKGROUND_PADDING * 2)
        );

        HUD_BACKGROUND:SetVisible(true);

    end

end


local function DestroyHudBackgrounds()

    if (HUD_BACKGROUND_ALIAS ~= nil) then

        A.deletePanel(
            HUD_BACKGROUND_ALIAS
        );

    end


    HUD_BACKGROUND = nil;


end



-- ============================================================
-- HUD POSITION PERSISTENCE
-- ============================================================

local function GetSafePlayerName()
 local p=AshitaCore:GetMemoryManager():GetParty(); if p==nil then return nil end local n=p:GetMemberName(0); if n==nil or n=='' then return nil end return n:gsub('[^%w_%-]','_');
end

local HudPositionsInitialized = false;


local function LoadHudPositions()
    if not GetSafePlayerName() then return false end
    local t=CombatHUDSettings.readPreference('abilityPosition') or {}
    if type(t.HUD_X)=='number' then HUD_X=t.HUD_X end
    if type(t.HUD_Y)=='number' then HUD_Y=t.HUD_Y end
    HudPositionsInitialized=true;return true
end
local function SaveHudPositions()
    if HudPositionsInitialized then CombatHUDSettings.writePreference('abilityPosition',{HUD_X=math.floor(HUD_X),HUD_Y=math.floor(HUD_Y)}) end
end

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

        A.fontStyle(font,"combat");

        font:SetPositionX(x);
        font:SetPositionY(y);

        font:SetAutoResize(true);
        font:SetLocked(true);
        font:SetVisible(true);

        font:SetText('');

    end


    return font;

end


-- Position a font so the final visible glyph aligns to a fixed right edge.
-- Consolas is monospaced; use the native measured width when available.
-- The fallback is calibrated to the 13px Consolas font used by this HUD.
local function RightAlignHudFont(font, value, rightEdge)
    if font == nil then return end
    -- Avoid querying font metrics from the native font object during d3d_present.
    -- Ashita font metric calls are not guaranteed safe in this callback.
    -- Consolas is monospaced, so character-count sizing is predictable.
    local width = #(value or '') * (HUD_FONT_SIZE * 0.60)
    font:SetPositionX(HUD_X + rightEdge - width)
end

-- ============================================================
-- MAIN HUD CREATION
-- ============================================================

local mainBars, mainPeaks, mainFractions = nil, {}, {}
local mainUnderlines, mainActive = nil, {}
local function InitializeHUD()

    for i = 1, HUD.MaxLines do

        local alias =
            'COMBATHUD_HUD_'
            .. tostring(i);

        HUD.StatusLines[i] = CreateFont('COMBATHUD_HUD_STATUS_' .. tostring(i), HUD_X + HUD_STATUS_RIGHT, HUD_Y + (i - 1) * HUD_LINE_HEIGHT);
        HUD.RecastLines[i] = CreateFont('COMBATHUD_HUD_RECAST_' .. tostring(i), HUD_X + HUD_RECAST_RIGHT, HUD_Y + (i - 1) * HUD_LINE_HEIGHT);

        HUD.Lines[i] =
            CreateFont(
                alias,
                HUD_X,
                HUD_Y
                    + (
                        (i - 1)
                        * HUD_LINE_HEIGHT
                    )
            );

    end

end


local function DestroyHUD()
    if mainBars then mainBars:destroy();mainBars=nil end
    if mainUnderlines then mainUnderlines:destroy();mainUnderlines=nil end

    for i = 1, HUD.MaxLines do

        AshitaCore:GetFontManager():Delete(
            'COMBATHUD_HUD_'
            .. tostring(i)
        );

        AshitaCore:GetFontManager():Delete('COMBATHUD_HUD_STATUS_' .. tostring(i));
        AshitaCore:GetFontManager():Delete('COMBATHUD_HUD_RECAST_' .. tostring(i));
        HUD.StatusLines[i] = nil;
        HUD.RecastLines[i] = nil;
        HUD.Lines[i] = nil;

    end

end


local function SetHudLine(
    index,
    text,
    color
)

    local statusLine = HUD.StatusLines[index];
    local recastLine = HUD.RecastLines[index];
    HUD.DisplayStatus[index] = ''; HUD.DisplayRecast[index] = '';
    if statusLine then statusLine:SetText(''); end
    if recastLine then recastLine:SetText(''); end

    local line =
        HUD.Lines[index];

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


local function ClearUnusedHudLines(
    startIndex
)

    for i = startIndex, HUD.MaxLines do

        if (
            HUD.Lines[i] ~= nil
        ) then

            HUD.Lines[i]:SetText('');
            HUD.DisplayStatus[i] = ''; HUD.DisplayRecast[i] = '';
            if HUD.StatusLines[i] then HUD.StatusLines[i]:SetText(''); end
            if HUD.RecastLines[i] then HUD.RecastLines[i]:SetText(''); end

        end

    end

end


-- ============================================================
-- HUD POSITIONING
-- ============================================================

local function UpdateHudPositions()

    for i = 1, HUD.MaxLines do

        local line =
            HUD.Lines[i];

        if (line ~= nil) then

            if HUD.StatusLines[i] then
                RightAlignHudFont(HUD.StatusLines[i], HUD.DisplayStatus[i] or '', HUD_STATUS_RIGHT);
                HUD.StatusLines[i]:SetPositionY(HUD_Y + (i - 1) * HUD_LINE_HEIGHT);
            end
            if HUD.RecastLines[i] then
                RightAlignHudFont(HUD.RecastLines[i], HUD.DisplayRecast[i] or '', HUD_RECAST_RIGHT);
                HUD.RecastLines[i]:SetPositionY(HUD_Y + (i - 1) * HUD_LINE_HEIGHT);
            end
            line:SetPositionX(HUD_X);

            line:SetPositionY(
                HUD_Y
                + (
                    (i - 1)
                    * HUD_LINE_HEIGHT
                )
            );

        end

    end

    UpdateHudBackgrounds();

end


-- ============================================================
-- HUD HITBOXES
-- ============================================================

local function IsMouseOverHud(x, y)

    local height =
        math.max(
            HUD.VisibleLines,
            1
        )
        * HUD_LINE_HEIGHT;


    return (
        x >= HUD_X
        and x <= HUD_X + HUD.Width
        and y >= HUD_Y
        and y <= HUD_Y + height
    );

end


local function RegisterHudMovement()
    ashita.events.register('key','COMBATHUD_HUD_Key',function(e)
        if e.wparam == 0x10 then
            HUD.ShiftDown = bit.band(e.lparam, bit.lshift(0x8000,0x10)) ~= bit.lshift(0x8000,0x10)
            if not HUD.ShiftDown and HUD.Dragging then HUD.Dragging=false; SaveHudPositions() end
        end
    end)
    ashita.events.register('mouse','COMBATHUD_HUD_Mouse',function(e)
        if e.message == 512 and HUD.ShiftDown and HUD.Dragging then
            HUD_X=e.x-HUD.DragOffsetX; HUD_Y=e.y-HUD.DragOffsetY
            UpdateHudPositions(); e.blocked=true; return
        end
        if e.message == 513 and HUD.ShiftDown and IsMouseOverHud(e.x,e.y) then
            HUD.Dragging=true; HUD.DragOffsetX=e.x-HUD_X; HUD.DragOffsetY=e.y-HUD_Y
            e.blocked=true; return
        end
        if e.message == 514 and HUD.Dragging then
            HUD.Dragging=false; SaveHudPositions(); e.blocked=true
        end
    end)
end
local function UnregisterHudMovement()
    ashita.events.unregister('key','COMBATHUD_HUD_Key')
    ashita.events.unregister('mouse','COMBATHUD_HUD_Mouse')
end
-- ============================================================
-- RECAST HELPERS
-- ============================================================

local function GetAbilityRecasts()

    local result = {};

    local recast =
        AshitaCore:
        GetMemoryManager():
        GetRecast();

    local resources =
        AshitaCore:
        GetResourceManager();


    for i = 0, 31 do

        local timerId =
            recast:
            GetAbilityTimerId(i);

        local timer =
            recast:
            GetAbilityTimer(i);


        -- Timer ID 0 in slot 0 is the shared SP / two-hour timer.
        if (
            (timerId ~= 0 or i == 0)
            and timer > 0
        ) then

            local ability =
                resources:
                GetAbilityByTimerId(
                    timerId
                );


            if (
                ability ~= nil
                and ability.Name ~= nil
            ) then

                local name =
                    ability.Name[1];


                if (
                    name ~= nil
                    and name ~= 'Unknown'
                ) then

                    result[name] =
                        timer;

                end

            end

        end

    end


    return result;

end


local function GetAbilityRecast(
    name,
    recasts
)

    local timer =
        recasts[name];

    if (
        timer == nil
        or timer <= 0
    ) then

        return 0;

    end

    return timer;

end


local function GetSpellRecast(
    spellId
)

    return
        AshitaCore:
        GetMemoryManager():
        GetRecast():
        GetSpellTimer(
            spellId
        );

end


local function FormatRecast(timer)

    if (
        timer == nil
        or timer <= 0
    ) then

        return 'READY';

    end


    local seconds =
        math.ceil(
            timer
            / RECAST_TICKS_PER_SECOND
        );

    local hours =
        math.floor(
            seconds / 3600
        );

    local minutes =
        math.floor(
            (seconds % 3600)
            / 60
        );

    local remaining =
        seconds % 60;


    if (hours > 0) then

        return string.format(
            '%d:%02d:%02d',
            hours,
            minutes,
            remaining
        );

    end


    return string.format(
        '%02d:%02d',
        minutes,
        remaining
    );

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
-- BUFF HELPERS
-- ============================================================

local function IsBuffActive(name)

    return (
        (
            GetBuffCount(name)
            or 0
        )
        > 0
    );

end


local function HasShadows()

    if (
        (GetBuffCount(66) or 0)
        > 0
    ) then
        return true;
    end

    if (
        (GetBuffCount(444) or 0)
        > 0
    ) then
        return true;
    end

    if (
        (GetBuffCount(445) or 0)
        > 0
    ) then
        return true;
    end

    if (
        (GetBuffCount(446) or 0)
        > 0
    ) then
        return true;
    end

    return false;

end


-- ============================================================
-- HUD DRAWING HELPERS
-- ============================================================

local function DrawBuffAbility(
    line,
    name,
    buffName,
    recasts
)

    local active =
        IsBuffActive(
            buffName
        );

    local recast =
        GetAbilityRecast(
            name,
            recasts
        );


    SetHudLine(
        line,
        string.format(
            '%-18s %-10s %8s',
            name,
            active
                and 'ACTIVE'
                or 'INACTIVE',
            FormatRecast(recast)
        ),
        active
            and A.colors.ready
            or A.colors.blocked
    );


    return line + 1;

end


local function DrawBuffStatus(
    line,
    name,
    buffName
)

    local active =
        IsBuffActive(
            buffName
        );


    SetHudLine(
        line,
        string.format(
            '%-18s %-10s',
            name,
            active
                and 'ACTIVE'
                or 'INACTIVE'
        ),
        active
            and A.colors.ready
            or A.colors.blocked
    );


    return line + 1;

end


local function DrawBuffAbility(
    line,
    name,
    buffName,
    recasts
)

    local active =
        IsBuffActive(
            buffName
        );


    local recast =
        GetAbilityRecast(
            name,
            recasts
        );


    local activeText;
    local color;


    if (active) then

        activeText =
            'ACTIVE';

        -- Active abilities are white.
        color =
            A.colors.cooldown;

    else

        activeText =
            'INACTIVE';

        -- Inactive + cooldown = red.
        -- Inactive + ready    = yellow.
        if (recast > 0) then

            color =
                A.colors.blocked;

        else

            color =
                A.colors.ready;

        end

    end


    SetHudLine(
        line,
        string.format(
            '%-18s %-10s %8s',
            name,
            activeText,
            FormatRecast(recast)
        ),
        color
    );


    return line + 1;

end


local function DrawInstantAbility(
    line,
    name,
    recasts
)

    local recast =
        GetAbilityRecast(
            name,
            recasts
        );


    local color;


    if (recast <= 0) then

        -- Ready instant abilities are yellow.
        color =
            A.colors.ready;

    else

        -- Instant abilities on cooldown are red.
        color =
            A.colors.blocked;

    end


    SetHudLine(
        line,
        string.format(
            '%-18s %-10s %8s',
            name,
            '',
            FormatRecast(recast)
        ),
        color
    );


    return line + 1;

end


-- ============================================================
-- WAR HUD
-- ============================================================

local function DrawWarHud(
    line,
    recasts
)

    SetHudLine(
        line,
        '=== WAR ABILITIES ===',
        A.colors.ready
    );


    line =
        line + 1;


    line =
        DrawBuffAbility(
            line,
            'Berserk',
            'Berserk',
            recasts
        );


    line =
        DrawBuffAbility(
            line,
            'Aggressor',
            'Aggressor',
            recasts
        );


    line =
        DrawBuffAbility(
            line,
            'Warcry',
            'Warcry',
            recasts
        );


    line =
        DrawBuffAbility(
            line,
            'Retaliation',
            'Retaliation',
            recasts
        );


    line =
        DrawBuffAbility(
            line,
            'Warrior\'s Charge',
            'Warrior\'s Charge',
            recasts
        );


    line =
        DrawBuffAbility(
            line,
            'Mighty Strikes',
            'Mighty Strikes',
            recasts
        );


    line =
        DrawInstantAbility(
            line,
            'Provoke',
            recasts
        );


    return line;

end


-- ============================================================
-- SAM SUBJOB HUD
--
-- Seigan excluded.
-- Warding Circle excluded.
-- ============================================================

local function DrawSamHud(
    line,
    recasts
)

    SetHudLine(
        line,
        '=== SAM SUBJOB ===',
        A.colors.active
    );


    line =
        line + 1;


    line =
        DrawBuffAbility(
            line,
            'Hasso',
            'Hasso',
            recasts
        );


    line =
        DrawBuffAbility(
            line,
            'Third Eye',
            'Third Eye',
            recasts
        );


    line =
        DrawBuffAbility(
            line,
            'Meditate',
            'Meditate',
            recasts
        );


    return line;

end


-- ============================================================
-- NIN SUBJOB HUD
-- ============================================================

local function DrawNinHud(line)

    SetHudLine(
        line,
        '=== NIN SUBJOB ===',
        A.colors.active
    );


    line =
        line + 1;


    local shadows =
        HasShadows();


    local shadowStatus;
    local shadowColor;


    if (shadows) then

        shadowStatus =
            'ACTIVE';

        shadowColor =
            A.colors.cooldown;

    else

        shadowStatus =
            'INACTIVE';

        shadowColor =
            A.colors.blocked;

    end


    SetHudLine(
        line,
        string.format(
            '%-18s %-10s %8s',
            'Shadows',
            shadowStatus,
            ''
        ),
        shadowColor
    );


    line =
        line + 1;


    -- Utsusemi:
    -- Ichi spell ID = 338
    -- Ni spell ID   = 339

    local ichiRecast =
        GetSpellRecast(338);


    local niRecast =
        GetSpellRecast(339);


    SetHudLine(
        line,
        string.format(
            '%-18s %-10s %8s',
            'Utsusemi: Ichi',
            '',
            FormatRecast(
                ichiRecast
            )
        ),
        ichiRecast <= 0
            and A.colors.ready
            or A.colors.blocked
    );


    line =
        line + 1;


    SetHudLine(
        line,
        string.format(
            '%-18s %-10s %8s',
            'Utsusemi: Ni',
            '',
            FormatRecast(
                niRecast
            )
        ),
        niRecast <= 0
            and A.colors.ready
            or A.colors.blocked
    );


    line =
        line + 1;


    return line;

end


-- ============================================================
-- THF SUBJOB HUD
-- ============================================================

local function DrawThfHud(
    line,
    recasts
)

    SetHudLine(
        line,
        '=== THF SUBJOB ===',
        A.colors.active
    );


    line =
        line + 1;


    line =
        DrawBuffAbility(
            line,
            'Sneak Attack',
            'Sneak Attack',
            recasts
        );


    line =
        DrawBuffAbility(
            line,
            'Trick Attack',
            'Trick Attack',
            recasts
        );


    line =
        DrawBuffAbility(
            line,
            'Flee',
            'Flee',
            recasts
        );


    line =
        DrawInstantAbility(
            line,
            'Steal',
            recasts
        );


    line =
        DrawInstantAbility(
            line,
            'Mug',
            recasts
        );


    return line;

end


local function DrawBlmHud(
    line,
    recasts
)

    SetHudLine(
        line,
        '=== BLM ABILITIES ===',
        A.colors.ready
    );

    line = line + 1;


    line =
        DrawBuffAbility(
            line,
            'Elemental Seal',
            'Elemental Seal',
            recasts
        );


    line =
        DrawBuffAbility(
            line,
            'Manafont',
            'Manafont',
            recasts
        );


    return line;

end


local function DrawRdmHud(line)

    SetHudLine(
        line,
        '=== RDM SUBJOB ===',
        A.colors.active
    );

    line = line + 1;


    line =
        DrawBuffStatus(
            line,
            'Stoneskin',
            'Stoneskin'
        );

    line =
        DrawBuffStatus(
            line,
            'Blink',
            'Blink'
        );

    line =
        DrawBuffStatus(
            line,
            'Phalanx',
            'Phalanx'
        );

    line =
        DrawBuffStatus(
            line,
            'Aquaveil',
            'Aquaveil'
        );


    return line;

end


local function DrawWhmHud(
    line,
    recasts
)

    SetHudLine(
        line,
        '=== WHM SUBJOB ===',
        A.colors.active
    );

    line = line + 1;


    line =
        DrawBuffAbility(
            line,
            'Divine Seal',
            'Divine Seal',
            recasts
        );

    line =
        DrawBuffStatus(
            line,
            'Stoneskin',
            'Stoneskin'
        );

    line =
        DrawBuffStatus(
            line,
            'Blink',
            'Blink'
        );

    line =
        DrawBuffStatus(
            line,
            'Aquaveil',
            'Aquaveil'
        );


    return line;

end


-- v1.1: Enumerate the character's actual learned/available job abilities.
-- FFXI job ability resources begin at 0x200.  HasAbility is authoritative;
-- pet commands use a separate availability API and are not mixed in here.
local AbilityCache = { key = nil, entries = {} };
-- Pet transitions can change learned pet actions without changing the job key.
-- Force a fresh read when the pet identity changes and while the game finishes
-- publishing the new avatar's action data.
local function InvalidateAvailableAbilities()
    AbilityCache.key = nil;
    AbilityCache.expires = nil;
end


local function GetAvailableAbilities()
    local player = AshitaCore:GetMemoryManager():GetPlayer();
    if (player == nil or not player:HasAbilityData()) then return {}; end
    local key = tostring(player:GetMainJob()) .. ':' ..
                tostring(player:GetMainJobLevel()) .. ':' ..
                tostring(player:GetSubJob()) .. ':' ..
                tostring(player:GetSubJobLevel());
    -- Refresh the ability list periodically as merits/unlocks may change.
    local now = os.clock();
    if (AbilityCache.key == key and AbilityCache.expires ~= nil and now < AbilityCache.expires) then
        return AbilityCache.entries;
    end
    local resources = AshitaCore:GetResourceManager();
    local entries = {};
    local seen = {};
    for id = 0x200, 0x5FF do
        if (player:HasAbility(id)) then
            local a = resources:GetAbilityById(id);
            if (a ~= nil and a.Name ~= nil) then
                local name = a.Name[1];
                if (name ~= nil and name ~= '' and name ~= 'Unknown' and not seen[name]) then
                    seen[name] = true;
                    entries[#entries + 1] = { name = name, timer = a.RecastTimerId, id = id };
                end
            end
        end
    end
    -- Phase 3.3.2: Tame is reported by the client in the lower ability
    -- resource range.  Do not enumerate that range into the HUD: it also
    -- contains weapon skills.  Only admit the exact named, learned ability.
    -- This deliberately narrow compatibility path can be replaced once the
    -- client's ability-resource classification is verified in-game.
    if (not seen['Tame']) then
        for id = 0x000, 0x1FF do
            if (player:HasAbility(id)) then
                local a = resources:GetAbilityById(id);
                if (a ~= nil and a.Name ~= nil and a.Name[1] == 'Tame') then
                    seen['Tame'] = true;
                    entries[#entries + 1] = { name = 'Tame', timer = a.RecastTimerId, id = id };
                    break;
                end
            end
        end
    end
    table.sort(entries, function(a,b) return a.name < b.name; end);
    AbilityCache.key = key;
    AbilityCache.entries = entries;
    AbilityCache.expires = now + 10;
    return entries;
end

local function GetRecastsByTimer()
    local result = {};
    local recast = AshitaCore:GetMemoryManager():GetRecast();
    if (recast == nil) then return result; end
    for i = 0, 31 do
        local timerId = recast:GetAbilityTimerId(i);
        local timer = recast:GetAbilityTimer(i);
        if (timerId ~= nil and timer ~= nil and (timerId ~= 0 or i == 0)) then
            result[timerId] = math.max(result[timerId] or 0, timer);
        end
    end
    return result;
end

local SubjobAbilities = {
    WAR={'Provoke','Berserk','Defender','Warcry','Aggressor'},
    MNK={'Boost','Dodge','Focus','Chakra','Counterstance'},
    WHM={'Divine Seal'},
    BLM={'Elemental Seal'},
    RDM={'Chainspell'},
    THF={'Steal','Sneak Attack','Flee','Trick Attack','Mug','Hide'},
    PLD={'Holy Circle','Shield Bash','Sentinel','Cover'},
    DRK={'Arcane Circle','Last Resort','Weapon Bash','Souleater'},
    BST={'Charm','Gauge','Reward','Call Beast','Tame','Leave'},
    BRD={'Pianissimo'},
    RNG={'Sharpshot','Scavenge','Barrage','Shadowbind','Camouflage','Unlimited Shot'},
    SAM={'Third Eye','Warding Circle','Hasso','Seigan','Meditate'},
    NIN={'Yonin','Innin','Sange'},
    DRG={'Ancient Circle','Jump','High Jump','Super Jump'},
    SMN={'Elemental Siphon'},
    BLU={'Burst Affinity','Chain Affinity'},
    COR={'Phantom Roll','Double-Up','Quick Draw','Random Deal'},
    PUP={'Activate','Deactivate','Repair','Deploy','Retrieve'},
    DNC={'Drain Samba','Drain Samba II','Aspir Samba','Haste Samba','Curing Waltz','Curing Waltz II','Curing Waltz III','Divine Waltz','Healing Waltz','Quickstep','Box Step','Stutter Step','Violent Flourish','Animated Flourish','Desperate Flourish','Reverse Flourish','Building Flourish','Spectral Jig','Chocobo Jig'},
    SCH={'Light Arts','Dark Arts','Addendum: White','Addendum: Black','Penury','Parsimony','Celerity','Alacrity','Rapture','Ebullience','Accession','Manifestation'}
}
local SubjobNameLookup = {}
for job, names in pairs(SubjobAbilities) do
    SubjobNameLookup[job] = {}
    for _, name in ipairs(names) do SubjobNameLookup[job][name:lower()] = true; end
end

-- v1.7.0 experimental: optional ImGui configuration panel.
local AbilityOrder = {}
local AbilityOrderCharacter = nil

local function RefreshAbilityOrder()
    local n = GetSafePlayerName()
    if not n or AbilityOrderCharacter == n then return end
    AbilityOrderCharacter = n
    AbilityOrder = {}
    local ok, data = pcall(CombatHUDSettings.readPreference,'order')
    if ok and type(data)=='table' then
        for job, list in pairs(data) do
            if type(job)=='string' and type(list)=='table' then
                AbilityOrder[job] = {}
                for _, name in ipairs(list) do
                    if type(name)=='string' then AbilityOrder[job][#AbilityOrder[job]+1]=name:lower() end
                end
            end
        end
    end
end
local function SaveAbilityOrder() return CombatHUDSettings.writePreference('order',AbilityOrder) end
local IsTwoHour
local AbilitySpacing = {}
local SpacingCharacter = nil

local function RefreshAbilitySpacing()
    local n=GetSafePlayerName()
    if not n or n==SpacingCharacter then return end
    SpacingCharacter=n; AbilitySpacing={}
    local ok,data=pcall(CombatHUDSettings.readPreference,'spacing')
    if ok and type(data)=='table' then AbilitySpacing=data end
end
local function SaveAbilitySpacing() return CombatHUDSettings.writePreference('spacing',AbilitySpacing) end
local function SpacingFlags(job,name)
    RefreshAbilitySpacing()
    local entries=AbilitySpacing[job]
    local saved = entries and entries[name:lower()] or nil
    if saved then return saved end
    -- New jobs use the existing spacing flag, not a special render-time gap.
    if IsTwoHour and IsTwoHour(job,name) then return { before=false, after=true } end
    return nil
end
local function SetSpacingFlag(job,name,flag,value)
    RefreshAbilitySpacing()
    AbilitySpacing[job]=AbilitySpacing[job] or {}
    local key=name:lower()
    local flags=AbilitySpacing[job][key] or {}
    flags[flag]=value
    AbilitySpacing[job][key]=flags
    return SaveAbilitySpacing()
end
local function SortAbilityGroup(group, job)
    RefreshAbilityOrder()
    local order=AbilityOrder[job] or {}
    local positions={}
    for i,name in ipairs(order) do positions[name]=i end
    table.sort(group,function(a,b)
        local pa=positions[a.name:lower()] or 100000
        local pb=positions[b.name:lower()] or 100000
        if pa~=pb then return pa<pb end
        if pa==100000 and pb==100000 and IsTwoHour(job,a.name)~=IsTwoHour(job,b.name) then return IsTwoHour(job,a.name) end
        return a.name:lower()<b.name:lower()
    end)
end
local TwoHourAbilities = {
    WAR='Mighty Strikes',
    MNK='Hundred Fists',
    WHM='Benediction',
    BLM='Manafont',
    RDM='Chainspell',
    THF='Perfect Dodge',
    PLD='Invincible',
    DRK='Blood Weapon',
    BST='Familiar',
    BRD='Soul Voice',
    RNG='Eagle Eye Shot',
    SAM='Meikyo Shisui',
    NIN='Mijin Gakure',
    DRG='Spirit Surge',
    SMN='Astral Flow',
    BLU='Azure Lore',
    COR='Wild Card',
    PUP='Overdrive',
}
IsTwoHour = function(job,name)
    return job and TwoHourAbilities[job] and name:lower()==TwoHourAbilities[job]:lower()
end
-- Phase 3.1: per-job eligibility; nil means legacy/default tracking enabled.
local RoleRules, RoleRulesCharacter = {}, nil
local RoleValues = {'Always','Main Only','Sub Only','Never'}

local function LoadRoleRules()
    local n=GetSafePlayerName(); if not n or n==RoleRulesCharacter then return end
    RoleRulesCharacter=n;RoleRules={}
    local ok,t=pcall(CombatHUDSettings.readPreference,'roles')
    if ok and type(t)=='table' then
        for job,entries in pairs(t) do
            if type(job)=='string' and type(entries)=='table' then
                RoleRules[job]={}
                for name,rule in pairs(entries) do
                    if type(name)=='string' and type(rule)=='number' and rule>=1 and rule<=4 then
                        RoleRules[job][name:lower()]=rule
                    end
                end
            end
        end
    end

end
local function SaveRoleRules() return CombatHUDSettings.writePreference('roles',RoleRules) end
local function RoleEligible(job,name,isMain)
    LoadRoleRules()
    local rule=RoleRules[job] and RoleRules[job][name:lower()] or nil
    if IsTwoHour(job,name) then
        -- Two-hour abilities cannot be obtained from subjobs. Normalize old role settings.
        return isMain and (rule == nil or rule == 1 or rule == 2)
    end
    if rule==nil then return true end -- preserves prior behaviour until customized
    return rule==1 or (rule==2 and isMain) or (rule==3 and not isMain)
end
local function TrackingEligible(name,mainJob,subJob)
    -- Any eligible job may contribute; a Never setting never vetoes the other job.
    local key=name:lower()
    local mainOwns=SubjobNameLookup[mainJob] and SubjobNameLookup[mainJob][key]
    local subOwns=SubjobNameLookup[subJob] and SubjobNameLookup[subJob][key]
    -- Uncatalogued abilities are attributed to main job, as in the original engine.
    if not mainOwns and not subOwns then return RoleEligible(mainJob,name,true),mainJob end
    local fromMain=mainOwns and RoleEligible(mainJob,name,true)
    local fromSub=subOwns and subJob~=mainJob and RoleEligible(subJob,name,false)
    if fromMain then return true,mainJob end
    if fromSub then return true,subJob end
    return false,nil
end
local ConfigJobs={'WAR','MNK','WHM','BLM','RDM','THF','PLD','DRK','BST','BRD','RNG','SAM','NIN','DRG','SMN','BLU','COR','PUP'}
local function ConfigAbilities(job)
    local names,seen={},{}
    local function add(name)
        if type(name)=='string' and name~='' and not seen[name:lower()] then
            seen[name:lower()]=true; names[#names+1]=name
        end
    end
    add(TwoHourAbilities[job])
    -- Seed from the job lists already used by CombatHUD, then supplement
    -- with the actual available abilities for the current main/subjob.
    for _,name in ipairs(SubjobAbilities[job] or {}) do add(name) end
    local main,sub=GetJobs()
    if job==main or job==sub then
        for _,a in ipairs(GetAvailableAbilities()) do
            local n=a.name:lower()
            if (SubjobNameLookup[job] and SubjobNameLookup[job][n]) or
                (job==main and not (sub~=main and SubjobNameLookup[sub] and SubjobNameLookup[sub][n] and not (SubjobNameLookup[main] and SubjobNameLookup[main][n]))) then
                add(a.name)
            end
        end
    end
    if job=='NIN' then add('Utsusemi: Ichi');add('Utsusemi: Ni');add('Shadows') end
    if job=='COR' then add('Double-Up');add('Phantom Roll') end
    local saved=AbilityOrder[job] or {}
    local ranks={}
    for i,n in ipairs(saved) do ranks[n]=i end
    table.sort(names,function(a,b)
        local x,y=ranks[a:lower()] or 100000,ranks[b:lower()] or 100000
        if x~=y then return x<y end
        if x==100000 and y==100000 then
            if IsTwoHour(job,a)~=IsTwoHour(job,b) then return IsTwoHour(job,a) end
        end
        return a:lower()<b:lower()
    end)
    return names
end
-- Module-facing configuration API. Kept in the engine environment, not global _G.
CombatHUDConfigAPI = {
  jobs=ConfigJobs, modes=RoleValues, isTwoHour=function(job,name) return IsTwoHour(job,name) end,
  abilities=function(job) RefreshAbilityOrder();return ConfigAbilities(job) end,
  get=function(job,name)
    LoadRoleRules()
    local value=(RoleRules[job] and RoleRules[job][name:lower()]) or 1
    if IsTwoHour(job,name) then return (value==3 or value==4) and 4 or 1 end
    return value
  end,
  set=function(job,name,value)
    if IsTwoHour(job,name) and value~=1 and value~=4 then return false end
    LoadRoleRules();RoleRules[job]=RoleRules[job] or {}
    RoleRules[job][name:lower()]=value
    return SaveRoleRules()
  end,
  spacing=function(job,name) RefreshAbilitySpacing();return SpacingFlags(job,name) end,
  setSpacing=function(job,name,flag,value) return SetSpacingFlag(job,name,flag,value) end,
}
local function MoveConfigAbility(job, names, index, offset)
    local other=index+offset
    if other<1 or other>#names then return end
    names[index],names[other]=names[other],names[index]
    AbilityOrder[job]={}
    for _,name in ipairs(names) do AbilityOrder[job][#AbilityOrder[job]+1]=name:lower() end
    if not SaveAbilityOrder() then print('[CombatHUD] Could not save ability order.') end
end
CombatHUDConfigAPI.move=MoveConfigAbility
local UpdateHUD
-- Long-lived ability effects: use observed player buffs, never recast alone.
-- Names are the client buff-resource names (case-insensitive via GetBuffCount).
-- Unmapped / instant abilities retain READY / cooldown presentation.
local AbilityBuffs = {
    ['fire maneuver']='Fire Maneuver', ['ice maneuver']='Ice Maneuver',
    ['wind maneuver']='Wind Maneuver', ['earth maneuver']='Earth Maneuver',
    ['thunder maneuver']='Thunder Maneuver', ['water maneuver']='Water Maneuver',
    ['light maneuver']='Light Maneuver', ['dark maneuver']='Dark Maneuver',
    ['berserk']='Berserk', ['defender']='Defender',
    ['aggressor']='Aggressor', ['warcry']='Warcry',
    ['retaliation']='Retaliation', ["warrior's charge"]="Warrior's Charge",
    ['mighty strikes']='Mighty Strikes', ['blood rage']='Blood Rage',
    ['dodge']='Dodge', ['focus']='Focus', ['counterstance']='Counterstance',
    ['hundred fists']='Hundred Fists', ['perfect counter']='Perfect Counter',
    ['divine seal']='Divine Seal', ['elemental seal']='Elemental Seal',
    ['chainspell']='Chainspell', ['composure']='Composure',
    ['sneak attack']='Sneak Attack', ['trick attack']='Trick Attack',
    ['flee']='Flee', ['hide']='Hide', ['perfect dodge']='Perfect Dodge',
    ['sentinel']='Sentinel', ['rampart']='Rampart', ['cover']='Cover',
    ['invincible']='Invincible', ['holy circle']='Holy Circle',
    ['last resort']='Last Resort', ['sou leater']='Souleater',
    ['sou leater']='Souleater', ['souleater']='Souleater',
    ['arcane circle']='Arcane Circle', ['blood weapon']='Blood Weapon',
    ['soul voice']='Soul Voice', ['pianissimo']='Pianissimo',
    ['sharpshot']='Sharpshot', ['barrage']='Barrage',
    ['camouflage']='Camouflage', ['unlimited shot']='Unlimited Shot',
    ['eagle eye shot']='Eagle Eye Shot',
    ['third eye']='Third Eye', ['hasso']='Hasso', ['seigan']='Seigan',
    ['meditate']='Meditate', ['warding circle']='Warding Circle',
    ['meikyo shisui']='Meikyo Shisui',
    ['yonin']='Yonin', ['innin']='Innin', ['sange']='Sange',
    ['ancient circle']='Ancient Circle', ['spirit surge']='Spirit Surge',
    ['astral flow']='Astral Flow', ['elemental siphon']='Elemental Siphon',
    ['chain affinity']='Chain Affinity', ['burst affinity']='Burst Affinity',
    ['azure lore']='Azure Lore',
    ['light arts']='Light Arts', ['dark arts']='Dark Arts',
    ['addendum: white']='Addendum: White',
    ['addendum: black']='Addendum: Black',
    ['penury']='Penury', ['parsimony']='Parsimony',
    ['celerity']='Celerity', ['alacrity']='Alacrity',
    ['rapture']='Rapture', ['ebullience']='Ebullience',
    ['accession']='Accession', ['manifestation']='Manifestation',
    ['spectral jig']='Sneak', ['chocobo jig']='Chocobo Jig',
    ['drain samba']='Drain Samba', ['drain samba ii']='Drain Samba',
    ['aspir samba']='Aspir Samba', ['haste samba']='Haste Samba',
    ['fan dance']='Fan Dance', ['saber dance']='Saber Dance',
    ['manafont']='Manafont',
}

-- BST pet commands can be exposed under alternate resource names by the client.
-- Filter by recast timer as well as normalized name, not name alone.
-- Keep owner abilities (Call Beast, Reward, Charm, etc.) on the main HUD.
local BSTPetCommandTimers = { [99]=true, [100]=true, [101]=true, [102]=true }
local BSTPetCommandNames = {
    ['fight']=true, ['stay']=true, ['leave']=true, ['heel']=true,
    ['ready']=true, ['sic']=true, ['pet commands']=true,
}
-- Classification uses the ability's owning job, not the current main job.
-- The available-ability list is authoritative for subjob level/unlocks.
local PetCommandNames = {
    DRG={['dismiss']=true, ['spirit link']=true, ['deep breathing']=true,
         ['steady wing']=true, ['restoring breath']=true, ['smiting breath']=true},
    PUP={['activate']=true, ['deactivate']=true, ['deploy']=true,
         ['retrieve']=true, ['repair']=true, ['maintenance']=true,
         ['role reversal']=true, ['ventriloquy']=true, ['tactical switch']=true,
         ['cooldown']=true, ['deus ex automata']=true},
}
local function PetAbilityOwner(mainJob,subJob,ability)
    local timer=tonumber(ability.timer)
    local name=ability.name:lower():gsub('^%s+',''):gsub('%s+$','')
    if (mainJob=='SMN' or subJob=='SMN') and
       (timer==173 or timer==174 or name:find('blood pact',1,true)) then return 'SMN' end
    if mainJob=='BST' or subJob=='BST' then
        local normalized=name:gsub('^pet%s*:%s*',''):gsub('^pet%s+','')
            :gsub('%s*%b()$',''):gsub('%s+ability$','')
        -- Phase 3.3.5: ability recast timer IDs are NOT unique pet-command
        -- identifiers. Tame (resource 566) shares timer 99 with Leave, so
        -- timer-only classification wrongly removed it from the main HUD.
        -- Explicitly named owner abilities must stay in the main HUD.
        local ownerAbilities = {
            ['tame']=true, ['charm']=true, ['gauge']=true,
            ['call beast']=true, ['reward']=true,
        }
        if ownerAbilities[normalized] then return nil end
        if BSTPetCommandNames[normalized] then return 'BST' end
        -- Retain timer fallback only for the client's generic pet-command
        -- labels; never infer a pet command from an unrelated named ability.
        if BSTPetCommandTimers[timer] and
           (normalized=='pet' or normalized=='pet command' or
            normalized=='pet commands' or normalized=='') then
            return 'BST'
        end
    end
    for _,job in ipairs({'DRG','PUP'}) do
        if (mainJob==job or subJob==job) and PetCommandNames[job][name] then
            return job
        end
    end
    return nil
end
local function PetAbilityEligible(mainJob,subJob,ability)
    local owner=PetAbilityOwner(mainJob,subJob,ability)
    if not owner then return false,nil end
    return RoleEligible(owner,ability.name,mainJob==owner),owner
end

-- Phase 8.3: server-calibrated overload risk, not hidden burden.
local PUP = { samples={}, visible={}, elements={fire=true,ice=true,wind=true,earth=true,thunder=true,water=true,light=true,dark=true} }
function PUP.chance(element, now)
    local sample=PUP.samples[element]
    if not sample then return nil end
    return math.max(0,sample.chance-math.floor(math.max(0,now-sample.at)/3))
end
local pupBuffNames={}
function PUP.observe()
    if not A.due(PUP.lastObserve,250) then return end
    PUP.lastObserve=A.clock()
    local main,sub=GetJobs()
    if main~='PUP' and sub~='PUP' then
        PUP.samples={}; PUP.visible={}; PUP.latest=nil; PUP.started=nil; PUP.expected=nil; PUP.overloaded=false; PUP.counts=nil
        return
    end
    local now=os.time()
    local counts={}
    local player=AshitaCore:GetMemoryManager():GetPlayer()
    local buffs=player and player:GetBuffs()
    if not buffs then return end
    for i=0,31 do
        local id=buffs[i]
        if id and id~=0 and id~=255 then
            local name=pupBuffNames[id]
            if not name then
                name=AshitaCore:GetResourceManager():GetString('buffs.names',id)
                if name then name=name:lower();pupBuffNames[id]=name end
            end
            if name then counts[name]=(counts[name] or 0)+1 end
        end
    end
    PUP.counts=counts
    local active=(counts.overload or 0)>0
    if active and not PUP.overloaded then
        PUP.started=now
        PUP.expected=PUP.latest and now-PUP.latest.at<=5 and PUP.latest.chance or nil
    elseif not active and PUP.overloaded then
        PUP.started=nil; PUP.expected=nil
    end
    PUP.overloaded=active
    -- Maintain row lifetime even while the pet panel is hidden.
    for element in pairs(PUP.elements) do
        local name=element:sub(1,1):upper()..element:sub(2)..' Maneuver'
        local count=counts[name:lower()] or 0
        local chance=PUP.chance(element,now)
        local state=PUP.visible[element]
        if count>0 or (chance or 0)>0 then
            PUP.visible[element]={}
        elseif state then
            state.emptySince=state.emptySince or now
            if now-state.emptySince>=10 then PUP.visible[element]=nil end
        end
    end
end
ashita.events.register('d3d_present','COMBATHUD_PUPObserve',PUP.observe)
ashita.events.register('text_in','COMBATHUD_PUPOverloadText',function(e)
    local main,sub=GetJobs()
    if main~='PUP' and sub~='PUP' then return end
    local party=AshitaCore:GetMemoryManager():GetParty()
    local name=party and party:GetMemberName(0)
    if not name or name=='' then return end
    local msg=tostring(e.message or ''):lower()
    local owner,element,raw=msg:match("([%w_%-]+)'s%s+(%a+)%s+maneuver%s+overload%s+chance%s+is%s+(%d+)%%")
    local chance=tonumber(raw)
    if owner~=name:lower() or not PUP.elements[element] or not chance or chance>100 then return end
    local now=os.time()
    local sample={chance=chance,at=now}
    PUP.samples[element]=sample; PUP.latest=sample
    if chance>0 then PUP.visible[element]={} end
    -- The chat report can arrive just after the buff transition.
    if PUP.overloaded and PUP.started and now-PUP.started<=5 and not PUP.expected then
        PUP.expected=chance
    end
end)

-- Populated by the COR module below; callbacks resolve after addon initialization.
local CORIsActive
local CORStatusForRoll
UpdateHUD = function()
    local mainJob, subJob = GetJobs();
    if (mainJob == nil) then return; end
    local line = 1;
    mainFractions={};mainActive={}
    local abilities = GetAvailableAbilities();
    local timers = GetRecastsByTimer();
    SetHudLine(line, '=== ABILITIES: ' .. mainJob .. '/' .. subJob .. ' ===', A.colors.heading);
    line = line + 1;
    if (#abilities == 0) then
        SetHudLine(line, 'No available abilities reported yet', A.colors.cooldown);
        line = line + 1;
    end
    local main, sub = {}, {}
    local ninjaLevel = 0
    local player = AshitaCore:GetMemoryManager():GetPlayer()
    if player then
        if mainJob == 'NIN' then ninjaLevel = player:GetMainJobLevel()
        elseif subJob == 'NIN' then ninjaLevel = player:GetSubJobLevel() end
    end
    local ninSpells = {
        {name='Utsusemi: Ichi', id=338, level=12},
        {name='Utsusemi: Ni', id=339, level=37},
    }
    if ninjaLevel > 0 then
        for _, spell in ipairs(ninSpells) do
            if ninjaLevel >= spell.level then
                local known = true
                if player and type(player.HasSpell)=='function' then
                    local ok, value = pcall(function() return player:HasSpell(spell.id) end)
                    if ok then known = value end
                end
                if known and RoleEligible('NIN',spell.name,mainJob=='NIN') then
                    local entry = {name=spell.name, spellId=spell.id}
                    if mainJob=='NIN' then main[#main+1]=entry
                    else sub[#sub+1]=entry end
                end
            end
        end
    end
    for _, ability in ipairs(abilities) do
        if not ((mainJob=='PUP' or subJob=='PUP') and PUP.elements[ability.name:lower():match('^(%a+) maneuver$') or '']) and not PetAbilityOwner(mainJob,subJob,ability) and not (mainJob=='COR' and ability.name:lower():find('roll',1,true) and ability.name:lower()~='phantom roll') and TrackingEligible(ability.name,mainJob,subJob) then
            local subOwns = subJob ~= '---' and subJob ~= mainJob
                and SubjobNameLookup[subJob] ~= nil
                and SubjobNameLookup[subJob][ability.name:lower()]
            -- Shared/ambiguous abilities stay with main job by default.
            if subOwns and not (SubjobNameLookup[mainJob]
                and SubjobNameLookup[mainJob][ability.name:lower()]) then
                sub[#sub+1] = ability
            else
                main[#main+1] = ability
            end
        end
    end
    local function DrawGroup(title, group)
        if #group == 0 then return end
        SetHudLine(line, title, A.colors.heading); line=line+1
        for _, ability in ipairs(group) do
            if line > HUD.MaxLines - 7 then break end
            local flags=SpacingFlags(title:match('^MAIN JOB %- (.+)$') or title:match('^SUBJOB %- (.+)$'),ability.name)
            if flags and flags.before and line <= HUD.MaxLines-7 then
                SetHudLine(line,'',A.colors.cooldown);line=line+1
            end
            local remaining = ability.spellId and (GetSpellRecast(ability.spellId) or 0) or (timers[ability.timer] or 0)
            local ready = remaining <= 0
            local buffName = not ability.spellId and AbilityBuffs[ability.name:lower()] or nil
            local active = (buffName ~= nil and IsBuffActive(buffName)) or (mainJob=='COR' and CORIsActive and CORIsActive(ability.name))
            -- Independent fixed-width status and recast columns.  An active buff
            -- does not replace or obscure the ability's actual recast.
            local status = active and 'ACTIVE' or ''
            local recast = ready and 'READY' or FormatRecast(remaining)
            local color = active and A.colors.active or (ready and A.colors.ready or A.colors.cooldown)
            SetHudLine(line, ability.name, color)
            mainActive[line]=active and CombatHUDDurations.fraction(buffName) or 0
            mainFractions[line]=A.fraction(mainPeaks,mainJob..":"..subJob..":"..ability.name,remaining,60)
            if HUD.StatusLines[line] then
                HUD.DisplayStatus[line] = status;
                HUD.StatusLines[line]:SetText(status);
                RightAlignHudFont(HUD.StatusLines[line], status, HUD_STATUS_RIGHT);
                HUD.StatusLines[line]:SetColor(A.colors.active);
            end
            if HUD.RecastLines[line] then
                HUD.DisplayRecast[line] = recast;
                HUD.RecastLines[line]:SetText(recast);
                RightAlignHudFont(HUD.RecastLines[line], recast, HUD_RECAST_RIGHT);
                HUD.RecastLines[line]:SetColor(ready and A.colors.ready or A.colors.cooldown);
            end
            line = line + 1
            local job=title:match('^MAIN JOB %- (.+)$') or title:match('^SUBJOB %- (.+)$')
            if flags and flags.after then
                if line <= HUD.MaxLines-7 then SetHudLine(line,'',A.colors.cooldown);line=line+1 end
            end
        end
    end
    SortAbilityGroup(main,mainJob)
    SortAbilityGroup(sub,subJob)
    DrawGroup('MAIN JOB - ' .. mainJob, main)
    if #sub > 0 then
        SetHudLine(line, '', A.colors.cooldown); line=line+1
        DrawGroup('SUBJOB - ' .. subJob, sub)
    end
    if ninjaLevel > 0 and RoleEligible('NIN','Shadows',mainJob=='NIN') then
        SetHudLine(line, 'Shadows: ' .. (HasShadows() and 'ACTIVE' or 'INACTIVE'), HasShadows() and A.colors.cooldown or A.colors.blocked)
        line = line + 1
    end
    local extra = CombatHUDStatusRows and CombatHUDStatusRows() or {}
    if #extra > 0 and line < HUD.MaxLines then
        SetHudLine(line, '', A.colors.cooldown); line = line + 1
        for _, row in ipairs(extra) do
            if line > HUD.MaxLines then break end
            SetHudLine(line, row.text, A.colors[row.color] or A.colors.cooldown); line = line + 1
        end
    end
    HUD.VisibleLines = line - 1;
    ClearUnusedHudLines(line);
end

-- ============================================================
-- v1.5.0: independent visibility: XIUI-inspired menu / login visibility.
-- Only the rendering visibility is affected; timers and packets continue.
-- Signature and menu filtering adapted from XIUI (MIT, tirem / Team XIUI).
-- ============================================================
local Visibility = { ManualHidden=false, AutoHide=true, LastHidden=nil, MenuPointer=0, SignatureReady=false };
-- Character-specific persistent visibility mode: show or autohide.
-- /hud hide is a session-only override and never overwrites that preference.
local VisibilityCharacter = nil
local function LoadVisibilityPreference()
    local n=GetSafePlayerName()
    if not n or n==VisibilityCharacter then return end
    VisibilityCharacter=n;Visibility.ManualHidden=false;Visibility.LastHidden=nil
end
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
        print('[CombatHUD] Menu signature unavailable; automatic menu hiding disabled.');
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

local function ShouldHidePanels()
    local mode=CombatHUDVisibility and CombatHUDVisibility('combat') or 'auto'
    if mode=='disabled' then return true end
    LoadVisibilityPreference()
    if Visibility.ManualHidden then return true; end
    if not IsCharacterActive() then return true; end
    if mode=='always' then return false end
    local menu = GetMenuShortName();
    return menu ~= '' and not IGNORED_MENUS[menu];
end

local function ApplyPanelVisibility()
    local hidden = ShouldHidePanels()
    if Visibility.LastHidden == hidden then return end
    Visibility.LastHidden = hidden
    for i=1,HUD.MaxLines do
        if HUD.Lines[i] then HUD.Lines[i]:SetVisible(not hidden) end
        if HUD.StatusLines[i] then HUD.StatusLines[i]:SetVisible(not hidden) end
        if HUD.RecastLines[i] then HUD.RecastLines[i]:SetVisible(not hidden) end
    end
    if HUD_BACKGROUND then HUD_BACKGROUND:SetVisible(not hidden) end
    if mainUnderlines then for i=1,HUD.MaxLines do mainUnderlines:paint(i,HUD_X,HUD_Y+i*HUD_LINE_HEIGHT-2,HUD.Width,2,mainActive[i] or 0,A.colors.underline,not hidden) end end
    if mainBars then for i=1,HUD.MaxLines do mainBars:paint(i,HUD_X,HUD_Y+(i-1)*HUD_LINE_HEIGHT,HUD.Width,HUD_LINE_HEIGHT-2,mainFractions[i] or 0,A.colors.bar,not hidden) end end
end
local function EnsureHudPositionsInitialized()
    if HudPositionsInitialized then return end
    if LoadHudPositions() then UpdateHudPositions(); UpdateHudBackgrounds() end
end
-- Phase 4.4: Only the unified master command dispatcher owns /hud help.
-- Legacy help output was being emitted repeatedly during main-job changes.
-- Retain the legacy handler for its internal compatibility commands, but do
-- not expose or print its obsolete command list.
ashita.events.register('load','COMBATHUD_Load',function()
    LoadHudPositions(); InitializeHUD(); InitializeHudBackgrounds(); mainBars=A.barPool("COMBATHUD_BAR_",HUD.MaxLines); mainUnderlines=A.barPool("COMBATHUD_ACTIVE_",HUD.MaxLines); UpdateHudBackgrounds()
    RegisterHudMovement(); LoadVisibilityPreference(); UpdateHUD(); InitializeMenuSignature(); ApplyPanelVisibility()
    -- Startup reporting is owned by the unified addon.
end)
ashita.events.register('unload','COMBATHUD_Unload',function()
    SaveHudPositions(); UnregisterHudMovement(); DestroyHudBackgrounds(); DestroyHUD()
end)
ashita.events.register('d3d_present','COMBATHUD_Present',function()
    EnsureHudPositionsInitialized();
    if A.due(HUD.lastRefresh,250) then HUD.lastRefresh=A.clock(); UpdateHUD(); UpdateHudBackgrounds(); Visibility.LastHidden=nil end
    ApplyPanelVisibility()
end)

-- ============================================================
-- CombatHUD diagnostic recorder (opt-in, v1.5.1-DIAG1)
-- ============================================================
local Diag = { enabled=false, file=nil, count=0, lastSnapshot=0, lastState='', limit=3000, path=nil }
local function DiagWrite(message)
    if not Diag.enabled or not Diag.file then return end
    if Diag.count >= Diag.limit then
        Diag.file:write(os.date('%H:%M:%S') .. ' [LIMIT] Recording stopped at 3000 entries.\n')
        Diag.file:flush(); Diag.file:close(); Diag.file=nil; Diag.enabled=false
        print('[CombatHUD DIAG] Recording limit reached; use /huddiag start for another session.')
        return
    end
    Diag.count=Diag.count+1
    local ok=pcall(function() Diag.file:write(os.date('%H:%M:%S') .. ' ' .. tostring(message) .. '\n'); Diag.file:flush() end)
    if not ok then print('[CombatHUD DIAG] Log write failed.'); Diag.enabled=false; pcall(function() Diag.file:close() end); Diag.file=nil end
end
local function DiagHex(data, limit)
    if type(data)~='string' then return '(unavailable)' end
    local bytes={}; local n=math.min(#data, limit or 192)
    for i=1,n do bytes[#bytes+1]=string.format('%02X', data:byte(i)) end
    return table.concat(bytes,' ') .. (#data>n and (' ... [total='..#data..']') or '')
end
local function DiagSnapshot(force)
    if not Diag.enabled then return end
    local ok, err=pcall(function()
        local p=AshitaCore:GetMemoryManager():GetPlayer()
        local r=AshitaCore:GetMemoryManager():GetRecast()
        if not p or not r then return end
        local job=JOBS[p:GetMainJob()] or '?'
        if job~='COR' and job~='SMN' and job~='BST' and not force then return end
        local entries={}
        for i=0,31 do
            local id=r:GetAbilityTimerId(i); local ticks=r:GetAbilityTimer(i)
            if id~=nil and ticks~=nil and (id~=0 or i==0) then
                entries[#entries+1]=tostring(i)..':'..tostring(id)..'='..tostring(ticks)
            end
        end
        local buffs=p:GetBuffs(); local bs={}
        if buffs then for i=0,31 do local b=buffs[i]; if b and b~=0 and b~=255 then bs[#bs+1]=tostring(b) end end end
        local state='job='..job..' recasts=['..table.concat(entries,',')..'] buffs=['..table.concat(bs,',')..']'
        if force or state~=Diag.lastState then
            Diag.lastState=state
            DiagWrite('[SNAPSHOT] '..state)
        end
    end)
    if not ok then DiagWrite('[SNAPSHOT ERROR] '..tostring(err)) end
end
local function DiagStop()
    if Diag.enabled then DiagWrite('[STOP] Recording ended') end
    Diag.enabled=false
    if Diag.file then pcall(function() Diag.file:close() end); Diag.file=nil end
end
local function DiagStart()
    DiagStop()
    local dir=AshitaCore:GetInstallPath()..'addons\\combathud\\'
    local name='CombatHUD_Diagnostic_'..os.date('%Y%m%d_%H%M%S')..'.txt'
    local path=dir..name
    local f=io.open(path,'w')
    if not f then
        print('[CombatHUD DIAG] Could not open log at '..path)
        return
    end
    Diag.file=f; Diag.path=path; Diag.enabled=true; Diag.count=0; Diag.lastState=''; Diag.lastSnapshot=0
    DiagWrite('[START] CombatHUD 1.5.1 diagnostic; timestamps are local. Packet hex is truncated to 192 bytes.')
    DiagWrite('[NOTE] Logs may contain character/target identifiers; review before sharing.')
    DiagSnapshot(true)
    print('[CombatHUD DIAG] Recording. Use /huddiag mark COR roll etc., then /huddiag stop.')
    print('[CombatHUD DIAG] Log: '..path)
end
ashita.events.register('command','COMBATHUD_DiagCommand',function(e)
    local a=e.command:args()
    if #a==0 or not a[1]:any('/huddiag','/chuddiag') then return end
    e.blocked=true
    local cmd=(a[2] or 'help'):lower()
    if cmd=='start' then DiagStart()
    elseif cmd=='stop' then DiagStop(); print('[CombatHUD DIAG] Stopped. Log: '..tostring(Diag.path or '(none)'))
    elseif cmd=='mark' then
        local label=table.concat(a,' ',3)
        if label=='' then label='manual marker' end
        DiagWrite('[MARK] '..label); DiagSnapshot(true)
        print('[CombatHUD DIAG] Marked: '..label)
    elseif cmd=='snapshot' then DiagSnapshot(true); print('[CombatHUD DIAG] Snapshot recorded (if active).')
    elseif cmd=='status' then print('[CombatHUD DIAG] '..(Diag.enabled and 'ON' or 'OFF')..' entries='..Diag.count..' file='..tostring(Diag.path))
    else print('[CombatHUD DIAG] /huddiag start | mark <description> | snapshot | status | stop') end
end)
-- Phase 3.3.4: master-dispatched, read-only Tame display-pipeline diagnostic.
-- Invoke with /hud tameprobe (or /hudtameprobe) on BST.
ashita.events.register('tame_probe','COMBATHUD_TameProbe',function(e)
    local player=AshitaCore:GetMemoryManager():GetPlayer()
    local resources=AshitaCore:GetResourceManager()
    if not player or not resources then
        print('[CombatHUD TameProbe] Player or resources unavailable.'); return
    end
    local main,sub=GetJobs()
    print('[CombatHUD TameProbe] BEGIN main='..tostring(main)..' sub='..tostring(sub)..
        ' abilityData='..tostring(player:HasAbilityData()))
    LoadRoleRules()
    local rule=RoleRules.BST and RoleRules.BST['tame'] or nil
    print('[CombatHUD TameProbe] config BST.Tame='..tostring(rule or 1)..
        ' trackingEligible='..tostring(TrackingEligible('Tame',main,sub))..
        ' roleEligible='..tostring(RoleEligible('BST','Tame',main=='BST')))
    local list=GetAvailableAbilities()
    local found=0
    for _,a in ipairs(list) do
        if tostring(a.name):lower():find('tame',1,true) then
            found=found+1
            print('[CombatHUD TameProbe] available name='..tostring(a.name)..
                ' id='..tostring(a.id)..' timer='..tostring(a.timer)..
                ' petOwner='..tostring(PetAbilityOwner(main,sub,a)))
        end
    end
    print('[CombatHUD TameProbe] availableCount='..tostring(#list)..' tameCount='..tostring(found))
    local matches=0
    for id=0,0x5FF do
        local resource=resources:GetAbilityById(id)
        local name=(resource and resource.Name and resource.Name[1]) or ''
        if tostring(name):lower():find('tame',1,true) then
            matches=matches+1
            local ok,has=pcall(function() return player:HasAbility(id) end)
            print('[CombatHUD TameProbe] resource id='..tostring(id)..
                ' name='..tostring(name)..' has='..tostring(ok and has or 'error')..
                ' timer='..tostring(resource.RecastTimerId))
        end
    end
    print('[CombatHUD TameProbe] END resourceMatches='..tostring(matches)..
        ' (copy all TameProbe lines)')
end)

-- Action packets (0x028), action messages (0x029), and outgoing action requests (0x01A).
-- Capture only while recording, only for the three test jobs; never block packets.
ashita.events.register('packet_in','COMBATHUD_DiagPacketIn',function(e)
    if not Diag.enabled or (e.id~=0x028 and e.id~=0x029) then return end
    local ok,err=pcall(function()
        local job=select(1,GetJobs())
        if job~='COR' and job~='SMN' and job~='BST' then return end
        DiagWrite(string.format('[IN 0x%03X] %s',e.id,DiagHex(e.data,192)))
    end)
    if not ok then DiagWrite('[PACKET IN ERROR] '..tostring(err)) end
end)
ashita.events.register('packet_out','COMBATHUD_DiagPacketOut',function(e)
    if not Diag.enabled or e.id~=0x01A then return end
    local ok,err=pcall(function()
        local job=select(1,GetJobs())
        if job~='COR' and job~='SMN' and job~='BST' then return end
        DiagWrite('[OUT 0x01A] '..DiagHex(e.data,192))
    end)
    if not ok then DiagWrite('[PACKET OUT ERROR] '..tostring(err)) end
end)
ashita.events.register('d3d_present','COMBATHUD_DiagPoll',function()
    if not Diag.enabled then return end
    local now=os.clock()
    if now-Diag.lastSnapshot>=2 then Diag.lastSnapshot=now; DiagSnapshot(false) end
end)
ashita.events.register('unload','COMBATHUD_DiagUnload',function() DiagStop() end)


-- ============================================================
-- v1.6.0 BETA: independent pet HUD and COR roll readout.
-- Uses native recast timers, never injects or modifies packets.
-- ============================================================
local PetPanel={x=415,y=250,width=340,lines={},background=nil,visible=0,drag=false,dx=0,dy=0,loaded=false}
local RollPanel={x=415,y=390,width=340,lines={},background=nil,visible=0,drag=false,dx=0,dy=0,loaded=false}

local function LoadExtra(panel,suffix)
    if panel.loaded or not GetSafePlayerName() then return end
    panel.loaded=true
    local t=CombatHUDSettings.readPreference(suffix) or {}
    if type(t.x)=='number' then panel.x=t.x end
    if type(t.y)=='number' then panel.y=t.y end
end
local function SaveExtra(panel,suffix)
    if panel.loaded then CombatHUDSettings.writePreference(suffix,{x=math.floor(panel.x),y=math.floor(panel.y)}) end
end
local petPeaks={}
local function InitExtra(panel,alias)
    panel.alias=alias
    panel.key=panel==PetPanel and "pet" or "roll"
    panel.width=A.px(340,panel.key); panel.line=A.px(A.line,panel.key); panel.pad=A.px(A.padding,panel.key); panel.fontSize=A.px(A.size,panel.key); panel.margin=A.px(12,panel.key)
    for i=1,24 do panel.lines[i]=CreateFont(alias..'_LINE_'..i,panel.x,panel.y+(i-1)*panel.line) end
    for _,f in pairs(panel.lines) do A.resize(f,panel.key) end
    if panel.key=='pet' then
        panel.timers={}
        for i=1,24 do panel.timers[i]=CreateFont(alias..'_TIMER_'..i,panel.x,panel.y);A.resize(panel.timers[i],panel.key) end
    end
    A.deletePanel(alias..'_BG')
    panel.background=A.createPanel(alias..'_BG')
    if panel.background then
        panel.background:SetColor(HUD_BACKGROUND_COLOR)
        panel.background:SetCanFocus(false);panel.background:SetLocked(true);panel.background:SetLockedZ(true)
    end
    panel.bars=A.barPool(alias..'_BAR_',24)
    if panel.key=='pet' then panel.indicators=A.barPool(alias..'_SHAPE_',9*3*7) end
    if panel.key=='roll' then panel.underlines=A.barPool(alias..'_ACTIVE_',24) end
end
local function DestroyExtra(panel)
    if panel.bars then panel.bars:destroy();panel.bars=nil end
    if panel.indicators then panel.indicators:destroy();panel.indicators=nil end
    if panel.underlines then panel.underlines:destroy();panel.underlines=nil end
    for i=1,24 do if panel.alias then AshitaCore:GetFontManager():Delete(panel.alias..'_LINE_'..i) end end
    if panel.timers then for i=1,24 do AshitaCore:GetFontManager():Delete(panel.alias..'_TIMER_'..i) end end
    if panel.alias then A.deletePanel(panel.alias..'_BG') end
end
local function PaintExtra(panel,rows,component)
    panel.visible=#rows
    -- Pet and roll panels have distinct visibility owners. Previously both
    -- inherited Combat's menu state, so Pet Auto-Hide acted like Always.
    local owner = component == 'pet' and 'pet' or 'combat'
    local mode = CombatHUDVisibility and CombatHUDVisibility(owner) or 'auto'
    -- No empty auxiliary backgrounds for jobs without relevant abilities.
    local eligible = (#rows > 0)
    local hidden = (mode == 'disabled') or not eligible
    if not hidden then
        if owner == 'combat' then
            hidden = ShouldHidePanels()
        else
            -- Pet uses the same login/menu detector, but its own mode.
            hidden = not IsCharacterActive() or Visibility.ManualHidden
            if not hidden and mode == 'auto' then
                local menu = GetMenuShortName()
                hidden = menu ~= '' and not IGNORED_MENUS[menu]
            end
        end
    end
    local shapeRow=0
    for i=1,24 do
        local font=panel.lines[i]
        if panel.indicators and rows[i] and rows[i][6] and shapeRow<9 then
            shapeRow=shapeRow+1
            local r=rows[i]; local unit=math.max(1,math.floor(panel.fontSize/7)); local size=7*unit
            for j=1,3 do for k=1,7 do
                local width=0; local offset=0
                if r and r[6] then
                    local widths=r[6]=='diamond' and {1,3,5,7,5,3,1} or {3,5,7,7,7,5,3}
                    width=widths[k]*unit;offset=(size-width)/2
                    -- Empty slots use a dim version of the same row colour.
                end
                local x=panel.x+(r and r[6]=='diamond' and A.px(62,'pet') or A.px(174,'pet'))+(j-1)*(size+unit)+offset
                local y=panel.y+(i-1)*panel.line+math.floor((panel.line-size)/2)+(k-1)*unit
                local color=r and r[2] or A.colors.cooldown
                if r and r[5] and j>r[5] then color=0x60000000+color%0x1000000 end
                panel.indicators:paint((shapeRow-1)*21+(j-1)*7+k,x,y,width,unit,1,color,not hidden and width>0)
            end end
        end
        if panel.underlines then panel.underlines:paint(i,panel.x,panel.y+i*panel.line-2,panel.width,2,rows[i] and rows[i][4] or 0,A.colors.underline,not hidden) end
        if panel.bars then panel.bars:paint(i,panel.x,panel.y+(i-1)*panel.line,panel.width,panel.line-2,rows[i] and rows[i][3] or 0,A.colors.bar,not hidden) end
        if font then
            local r=rows[i]
            font:SetPositionX(panel.x);font:SetPositionY(panel.y+(i-1)*panel.line)
            local label=r and r[1] or ''
            local prefix,timer
            if panel.timers and r then
                prefix,timer=label:match('^(.-)%s%s+(READY)$')
                if not timer then prefix,timer=label:match('^(.-)%s%s+(%d+:%d+[:%d]*)$') end
                if not timer then prefix,timer=label:match('^(.-)%s%s+(BLOCKED)$') end
                if not timer then prefix,timer=label:match('^(.-)%s%s+(%-%-)$') end
                if not timer then prefix,timer=label:match('^(Next charge:)%s+(%S+)$') end
            end
            if r and r[7] and panel.timers then prefix,timer=r[7],r[8] end
            font:SetText(prefix or label)
            font:SetColor(r and r[2] or A.colors.cooldown)
            local tf=panel.timers and panel.timers[i]
            if tf then
                tf:SetText(timer or '');tf:SetColor(r and (r[9] or r[2]) or A.colors.cooldown)
                tf:SetPositionX(panel.x+panel.width-panel.margin-#(timer or '')*panel.fontSize*0.60)
                tf:SetPositionY(panel.y+(i-1)*panel.line);tf:SetVisible(not hidden and timer~=nil)
            end
            font:SetVisible(not hidden and r~=nil)
        end
    end
    if panel.indicators then for i=shapeRow*21+1,189 do panel.indicators:paint(i,0,0,0,0,0,0,false) end end
    if panel.background then
        panel.background:SetPositionX(panel.x-panel.pad)
        panel.background:SetPositionY(panel.y-panel.pad)
        panel.background:SetWidth(panel.width+2*panel.pad)
        panel.background:SetHeight(math.max(1,#rows)*panel.line+2*panel.pad)
        panel.background:SetVisible(not hidden)
    end
end
local function AddRow(rows,label,color,fraction,activeFraction)
    if #rows<24 then rows[#rows+1]={label,color or A.colors.cooldown,fraction,activeFraction} end
end
-- Read Ready timer and its signed recast modifier from the same table as XIUI.
-- On signature failure retain the ordinary Ashita timer as a safe fallback.
local ReadyRecastPointer=nil
local function GetReadyTimerData(fallback)
    local recast=fallback or 0
    local modifier=0
    if not (ashita and ashita.memory and ashita.memory.find and ashita.memory.read_uint32) then
        return recast,modifier
    end
    if not ReadyRecastPointer then
        local ok,ptr=pcall(function()
            local address=ashita.memory.find('FFXiMain.dll',0,'894124E9????????8B46??6A006A00508BCEE8',0x19,0)
            if not address or address==0 then return nil end
            return ashita.memory.read_uint32(address)
        end)
        if ok and ptr and ptr~=0 then ReadyRecastPointer=ptr end
    end
    if not ReadyRecastPointer then return recast,modifier end
    local ok,raw,mod=pcall(function()
        for i=1,31 do
            local id=ashita.memory.read_uint8(ReadyRecastPointer+i*8+3)
            if id==102 then
                return ashita.memory.read_uint32(ReadyRecastPointer+i*4+0xF8),
                       ashita.memory.read_int16(ReadyRecastPointer+i*8+4)
            end
        end
        return nil,nil
    end)
    if ok and raw then return raw,mod or 0 end
    if not ok then ReadyRecastPointer=nil end
    return recast,modifier
end

-- HorizonXI Wiki Category:Familiars (27 pets, 13 move families).
-- Missing charge cost is represented by nil, never guessed.
local BSTReadyMoves = {
 rabbit={{'Whirl Claws',1},{'Dust Cloud',1},{'Foot Kick',1},{'Wild Carrot',2}},
 sheep={{'Lamb Chop',1},{'Rage',2},{'Sheep Charge',1},{'Sheep Song',2}},
 mandragora={{'Head Butt',1},{'Scream',1},{'Dream Flower',2},{'Wild Oats',1},{'Leaf Dagger',1}},
 tiger={{'Claw Cyclone',1},{'Razor Fang',1},{'Roar',2}},
 flytrap={{'Gloeosuccus',2},{'Palsy Pollen',1},{'Soporific',1}},
 lizard={{'Blockhead',1},{'Secretion',1},{'Fireball',1},{'Tail Blow',1},{'Brain Crush',1},{'Infrasonics',2}},
 fly={{'Cursed Sphere',1},{'Venom',1},{'Somersault',1}},
 eft={{'Nimble Snap',1},{'Cyclotail',1},{'Geist Wall',1},{'Numbing Noise',1},{'Toxic Spit',2}},
 beetle={{'Spoil',1},{'Rhino Guard',1},{'Rhino Attack',1},{'Power Attack',1},{'Hi-Freq Field',2}},
 antlion={{'Sandpit',2},{'Sandblast',1},{'Venom Spray',2},{'Mandibular Bite',1}},
 crab={{'Metallic Body',1},{'Bubble Shower',1},{'Bubble Curtain',3},{'Scissor Guard',2},{'Big Scissors',1}},
 diremite={{'Grapple',1},{'Spinning Top',1},{'Double Claw',1},{'Filamented Hold',2}},
 funguar={{'Frog Kick',1},{'Queasyshroom',1},{'Silence Gas',3},{'Numbshroom',2},{'Spore',1},{'Dark Spore',3},{'Shakeshroom',2}},
 sabotender={{'1000 Needles',3},{'Needleshot',1},{'Photosynthesis',nil}},
}
local BSTPetNames = {
 harefamiliar='rabbit',keenearedsteffi='rabbit', sheepfamiliar='sheep',lullabymelodia='sheep',
 flowerpotbill='mandragora',flowerpotben='mandragora',homunculus='mandragora',
 tigerfamiliar='tiger',sabersiravarde='tiger',flytrapfamiliar='flytrap',voraciousaudrey='flytrap',
 lizardfamiliar='lizard',coldbloodcomo='lizard',mayflyfamiliar='fly',shellbusterorob='fly',
 eftfamiliar='eft',ambusherallie='eft',beetlefamiliar='beetle',panzergalahad='beetle',
 antlionfamiliar='antlion',chopsueychucky='antlion',crabfamiliar='crab',couriercarrie='crab',
 mitefamiliar='diremite',lifedrinkerlars='diremite',funguarfamiliar='funguar',
 amigosabotender='sabotender',
}
local function GetCurrentBSTPetFamily()
    local ok,petName=pcall(function()
        if type(GetPlayerEntity) ~= 'function' or type(GetEntity) ~= 'function' then return nil end
        local owner=GetPlayerEntity()
        if not owner or not owner.PetTargetIndex or owner.PetTargetIndex==0 then return nil end
        local pet=GetEntity(owner.PetTargetIndex)
        return pet and pet.Name or nil
    end)
    if not ok or type(petName)~='string' or petName=='' then return nil,nil end
    local compact=petName:lower():gsub('[^%a]','')
    return BSTPetNames[compact],petName
end

-- Astral Flow pacts are temporary and may not be published by HasAbility.
-- The list is keyed by the currently summoned avatar, not the selected job.
local AstralFlowPacts = {
    ['ifrit']='Inferno', ['shiva']='Diamond Dust', ['garuda']='Aerial Blast',
    ['titan']='Earthen Fury', ['ramuh']='Judgment Bolt',
    ['leviathan']='Tidal Wave', ['carbuncle']='Searing Light',
    ['fenrir']='Howling Moon', ['diabolos']='Ruinous Omen',
}
local function ActiveAvatarAstralPact()
    if GetBuffCount('Astral Flow') <= 0 then return nil end
    local ok, name = pcall(function()
        local player=GetPlayerEntity()
        if not player or not player.PetTargetIndex or player.PetTargetIndex==0 then return nil end
        local pet=GetEntity(player.PetTargetIndex)
        return pet and pet.Name or nil
    end)
    if not ok or type(name)~='string' then return nil end
    local normalized=name:lower():gsub('[^%a]','')
    return AstralFlowPacts[normalized]
end

local function PetRows()
    local rows={}
    local main,sub=GetJobs()
    local jobs={}
    for _,candidate in ipairs({main,sub}) do
        if (candidate=='SMN' or candidate=='BST' or candidate=='DRG' or candidate=='PUP') then
            local seen=false
            for _,j in ipairs(jobs) do if j==candidate then seen=true end end
            if not seen then jobs[#jobs+1]=candidate end
        end
    end
    if #jobs==0 then return rows end
    local timers=GetRecastsByTimer()
    local available=GetAvailableAbilities()
    local petFamily,petName=GetCurrentBSTPetFamily()
    for _,job in ipairs(jobs) do
    local commands={}
    for _,ability in ipairs(available) do
        local eligible,owner=PetAbilityEligible(main,sub,ability)
        if eligible and owner==job then commands[#commands+1]=ability end
    end
    -- Do not show an empty panel for an unavailable subjob pet toolkit.
    if job==sub and #commands==0 and job~="SMN" then
        -- No subjob toolkit published yet; continue checking other jobs.
    else
    AddRow(rows,'=== PET ABILITIES: '..job..' ===',A.colors.heading)
    if job=='SMN' then
        -- Blood Pact ability resources share Rage (173) or Ward (174) recasts.
        -- Render their shared cooldown once, followed by individual available
        -- pacts without misleading per-ability cooldowns.
        local pacts={ [173]={}, [174]={} }
        for _,ability in ipairs(commands) do
            local timer=tonumber(ability.timer)
            if pacts[timer]
                and ability.name:lower()~='blood pact: rage'
                and ability.name:lower()~='blood pact: ward' then
                pacts[timer][#pacts[timer]+1]=ability.name
            end
        end
        -- Add the avatar's Astral Flow pact only while Astral Flow is active.
        -- Do not duplicate it if the client already exposes the command.
        local special=ActiveAvatarAstralPact()
        if special then
            local found=false
            for _,name in ipairs(pacts[173]) do
                if name:lower()==special:lower() then found=true;break end
            end
            if not found then pacts[173][#pacts[173]+1]=special end
        end
        for _,v in ipairs({{'Blood Pact: Rage',173},{'Blood Pact: Ward',174}}) do
            local n=timers[v[2]] or 0
            AddRow(rows,string.format('%-23s %s',v[1],n<=0 and 'READY' or FormatRecast(n)),n<=0 and A.colors.ready or A.colors.cooldown,A.fraction(petPeaks,job..':'..v[1],n,60))
            table.sort(pacts[v[2]])
            for _,name in ipairs(pacts[v[2]]) do
                AddRow(rows,'  '..name,n<=0 and A.colors.ready or A.colors.cooldown)
            end
            if v[2]==173 then AddRow(rows,' ',A.colors.cooldown) end
        end
    elseif job=='BST' then
        if petFamily or (main~='SMN' and sub~='SMN') then
        local ready,modifier=GetReadyTimerData(timers[102] or 0)
        -- XIUI / PetMe calculation: three charges, modifier applied to total base recast.
        local period=math.max(60,60*(90+modifier)/3)
        local used=math.min(3,math.max(0,math.ceil(ready/period)))
        local available=3-used
        local nextTicks=ready>0 and ((ready-1)%period+1) or 0
        AddRow(rows,string.format('Ready:       (%d/3)',available),available>0 and A.colors.ready or A.colors.blocked)
        rows[#rows][5]=available; rows[#rows][6]='diamond'
        AddRow(rows,'Next charge: '..(nextTicks<=0 and 'READY' or FormatRecast(nextTicks)),nextTicks<=0 and A.colors.ready or A.colors.cooldown,A.countdown(nextTicks/60,period/60))
        for _,v in ipairs({{'Fight',100},{'Stay',101},{'Leave',99}}) do
            local n=timers[v[2]] or 0
            AddRow(rows,string.format('%-23s %s',v[1],n<=0 and 'READY' or FormatRecast(n)),n<=0 and A.colors.ready or A.colors.cooldown,A.fraction(petPeaks,job..':'..v[1],n,60))
        end
        AddRow(rows,' ',A.colors.cooldown)
        local family=petFamily
        if family and BSTReadyMoves[family] then
            AddRow(rows,'--- '..petName..' Ready moves ---',A.colors.ready)
            for _,move in ipairs(BSTReadyMoves[family]) do
                local cost=move[2]
                AddRow(rows,string.format('%-23s %s',move[1],cost and (tostring(cost)..' charge'..(cost==1 and '' or 's')) or 'charge unknown'),
                    cost and (available>=cost and A.colors.ready or A.colors.blocked) or A.colors.cooldown)
            end
        elseif petName and (main~='SMN' and sub~='SMN') then
            AddRow(rows,'Pet: '..petName,A.colors.cooldown)
            -- Unknown BST pet: do not mislabel avatars as unmapped Ready pets.
        end
        end
    else
        -- DRG/PUP: available pet commands with actual ability recasts.
        -- Pet identity/HP are supplied only when the client reports them.
        for _,ability in ipairs(commands) do
            local n=timers[tonumber(ability.timer)] or 0
            AddRow(rows,string.format('%-23s %s',ability.name,n<=0 and 'READY' or FormatRecast(n)),
                n<=0 and A.colors.ready or A.colors.cooldown,A.fraction(petPeaks,job..":"..ability.name,n,60))
        end
        local ok,petName=pcall(function()
            local owner=GetPlayerEntity()
            if not owner or not owner.PetTargetIndex or owner.PetTargetIndex==0 then return nil end
            local pet=GetEntity(owner.PetTargetIndex)
            return pet and pet.Name or nil
        end)
        if ok and type(petName)=='string' and petName~='' then AddRow(rows,'Pet: '..petName,A.colors.cooldown) end
        if job=='PUP' then
            local maneuverTimer=nil
            local elements={'Dark','Earth','Fire','Ice','Light','Thunder','Water','Wind'}
            for _,ability in ipairs(available) do
                if PUP.elements[ability.name:lower():match('^(%a+) maneuver$') or ''] then
                    local n=timers[tonumber(ability.timer)] or 0
                    maneuverTimer=math.max(maneuverTimer or 0,n)
                end
            end
            local now=os.time()
            local overloaded=PUP.counts and (PUP.counts.overload or 0)>0 or (not PUP.counts and GetBuffCount('Overload')>0)
            local seconds=PUP.expected and PUP.started and math.max(0,PUP.expected-math.max(0,now-PUP.started)) or nil
            local remaining=math.max(maneuverTimer or 0, overloaded and (seconds or 0)*RECAST_TICKS_PER_SECOND or 0)
            local label=overloaded and 'Maneuver (OVERLOAD)' or 'Maneuver'
            local recast
            if overloaded and (not seconds or seconds<=0) then
                recast=remaining>0 and FormatRecast(remaining) or 'BLOCKED'
            elseif remaining>0 then recast=FormatRecast(remaining)
            elseif maneuverTimer~=nil then recast='READY'
            else recast='--' end
            AddRow(rows,' ',A.colors.cooldown)
            AddRow(rows,string.format('%-24s%13s',label,recast),overloaded and A.colors.blocked or (remaining>0 and A.colors.cooldown or A.colors.ready),A.fraction(petPeaks,'maneuver',maneuverTimer or 0,60))
            local maneuvers={}
            for _,element in ipairs(elements) do
                local key=element:lower()
                local name=element..' Maneuver'
                local count=PUP.counts and (PUP.counts[name:lower()] or 0) or GetBuffCount(name)
                local chance=PUP.chance(key,now)
                if PUP.visible[key] or count>0 or (chance or 0)>0 then
                    maneuvers[#maneuvers+1]={name=name,count=count,chance=chance,element=key}
                end
            end
            table.sort(maneuvers,function(a,b)
                local av,bv=a.chance or -1,b.chance or -1
                if av~=bv then return av>bv end
                return a.name<b.name
            end)
            for _,m in ipairs(maneuvers) do
                if #rows<24 then
                    local base=m.count>0 and A.colors.cooldown or A.colors.ready
                    local risk=m.chance~=nil and tostring(m.chance)..'%' or '--'
                    AddRow(rows,string.format('%-22s     %s',m.name,risk),A.elementOverride and A.elementColors[m.element] or base)
                    local row=rows[#rows]; row[5]=math.min(3,m.count); row[6]='circle'
                    if A.elementOverride then row[7]=m.name;row[8]=risk;row[9]=base end
                end
            end
        end
    end
    end -- job has eligible commands
    end -- each pet job
    return rows
end
local Lucky={['corsair\'s roll']={5,9},['ninja roll']={4,8},['hunter\'s roll']={4,8},['chaos roll']={4,8},['fighter\'s roll']={5,9},['healer\'s roll']={3,7},['wizard\'s roll']={5,9},['warlock\'s roll']={4,8},['samurai roll']={2,6},['evoker\'s roll']={5,9},['rogue\'s roll']={5,9},['gallant\'s roll']={3,7},['monk\'s roll']={3,7},['beast roll']={4,8},['choral roll']={2,6},['dancer\'s roll']={3,7},['scholar\'s roll']={2,6},['bolter\'s roll']={3,9},['tactician\'s roll']={5,8}}
-- COR action packet decoder (experimental). Action data bitfield at 0x028
-- byte offsets 26-27 holds reported roll value; 0x69 initial, 0x6A Double-Up.
-- Outgoing 0x01A category 9 ability IDs identify the roll being used.
local CORAbilityNames = { [0x6E]='Ninja Roll',[0x6C]="Hunter's Roll",[0x7B]='Double-Up' }
local CORActiveRolls = {}
-- Roll duration is normally 5 minutes. No duration packet was decoded in
-- this beta, so the timer is explicitly approximate and begins on observation.
local COR_ROLL_DURATION=300
local CORObservedBuffs={}
local CORRollStart={}
local function CORClock() return os.time() end
local CORPending = nil
local CORRecent = nil
local CORRollBuffs = {
    [308]="Ninja Roll", [320]="Hunter's Roll",
}
local CORRollNameById = {}
local function CORNormalize(s) return (s or ''):lower():gsub('[^%a]','') end
local function CORIsRollName(s)
    local v=(s or ''):lower()
    return v:find('roll',1,true) ~= nil and v~='phantom roll' and v~='double-up'
end
local function CORFindRollAbility(id)
    local r=AshitaCore:GetResourceManager():GetAbilityById(id+0x200)
    if not r then r=AshitaCore:GetResourceManager():GetAbilityById(id) end
    local name=r and r.Name and r.Name[1]
    return name
end
local function CORBytes(data)
    if not data then return nil end
    local ok,b=pcall(function() return data:totable() end)
    if ok and b then return b end
    if type(data)=='string' then local t={} for i=1,#data do t[i]=data:byte(i) end return t end
    return nil
end
local function CORUint16(b,index) return (b[index] or 0)+256*(b[index+1] or 0) end
local function CORBuffPresent(name)
    local p=AshitaCore:GetMemoryManager():GetPlayer()
    if not p then return false end
    local buffs=p:GetBuffs()
    if not buffs then return false end
    for i=0,31 do
        local id=buffs[i]
        if id and id>0 and id<65535 then
            local n=AshitaCore:GetResourceManager():GetString('buffs.names',id)
            if n and CORNormalize(n)==CORNormalize(name) then return true end
        end
    end
    return false
end
local CORBustStarted=nil
local function CORBustActive()
    local p=AshitaCore:GetMemoryManager():GetPlayer()
    if not p then return false end
    local buffs=p:GetBuffs()
    if not buffs then return false end
    for i=0,31 do
        local id=buffs[i]
        if id and id>0 and id<65535 then
            local n=AshitaCore:GetResourceManager():GetString('buffs.names',id)
            if n and CORNormalize(n)=='bust' then return true end
        end
    end
    return false
end
local Rolls={name=nil,total=nil,bust=false,source='none',lastAction=0}
local function CORRecord(name,total,bust)
    if not name then return end
    Rolls.name=name;Rolls.total=total;Rolls.bust=bust or false;Rolls.source='packet';Rolls.lastAction=os.clock()
    if bust then CORActiveRolls[CORNormalize(name)]=nil; CORRollStart[CORNormalize(name)]=nil; CORBustStarted=CORClock()
    else
        CORActiveRolls[CORNormalize(name)]={name=name,total=total,seen=os.clock()}
        -- Refresh only on initial roll, not Double-Up, which does not renew duration.
        if not CORRollStart[CORNormalize(name)] then CORRollStart[CORNormalize(name)]=CORClock() end
    end
end
-- Roll-specific buff presence is authoritative for ACTIVE; packet records provide
-- names and numeric values, and are reconciled with player buffs on each refresh.
CORIsActive=function(name)
    if not CORIsRollName(name) then return false end
    return CORBuffPresent(name)
end
CORStatusForRoll=function(name)
    if not CORBuffPresent(name) then
        CORRollStart[CORNormalize(name)]=nil
        CORActiveRolls[CORNormalize(name)]=nil
        return nil
    end
    local started=CORRollStart[CORNormalize(name)]
    if not started then return 'ACTIVE' end -- preexisting roll, time unknown
    local remaining=math.max(0,COR_ROLL_DURATION-(CORClock()-started))
    return string.format('%d:%02d',math.floor(remaining/60),remaining%60)
end
ashita.events.register('packet_out','COMBATHUD_COROut',function(e)
    if e.id~=0x01A or select(1,GetJobs())~='COR' then return end
    local b=CORBytes(e.data)
    if not b or #b<14 or CORUint16(b,11)~=9 then return end
    local id=CORUint16(b,13)
    local name=CORAbilityNames[id] or CORFindRollAbility(id)
    if name=='Double-Up' then
        CORPending={name=Rolls.name,double=true,when=os.clock()}
    elseif CORIsRollName(name) then
        CORPending={name=name,double=false,when=os.clock()}
        CORRollStart[CORNormalize(name)]=CORClock()
    end
end)
ashita.events.register('packet_in','COMBATHUD_CORIn',function(e)
    if e.id~=0x028 or select(1,GetJobs())~='COR' then return end
    local b=CORBytes(e.data_modified or e.data)
    if not b or #b<30 then return end
    -- Action packets contain several bit-packed fields. This experimental
    -- extractor is limited to the observed COR result signature.
    local message=b[30]
    if message~=0x69 and message~=0x6A then return end
    if not CORPending or os.clock()-CORPending.when>12 then return end
    local name=CORPending.name
    if not name then return end
    local value=math.floor((b[27] or 0)/32)+8*((b[28] or 0)%2)
    if value<1 or value>12 then return end
    -- The observed action result reports the current roll total, including
    -- small totals after a rapid Double-Up. Never discard totals <= 6.
    CORRecord(name,value,value>11)
    CORPending=nil
end)
local function CORColorFor(name,total,bust)
    if bust or (total and total>11) then return A.colors.blocked end
    if not total then return A.colors.secondary end
    local values=Lucky[(name or ''):lower()]
    if total==11 then return A.colors.exceptional end
    if values and total==values[1] then return A.colors.exceptional end
    if values and total==values[2] then return A.colors.warning end
    return A.colors.cooldown
end
local function RollColor()
    return CORColorFor(Rolls.name,Rolls.total,Rolls.bust)
end

local function RollRows()
    if select(1,GetJobs())~='COR' then return {} end
    local rows={}
    AddRow(rows,'=== COR ROLL TRACKING (BETA) ===',A.colors.heading)
    AddRow(rows,'Roll: '..(Rolls.name or 'Not detected'),A.colors.active)
    local status=Rolls.bust and 'BUST' or (Rolls.total and tostring(Rolls.total) or 'Awaiting confirmed value')
    AddRow(rows,'Total: '..status,RollColor())
    AddRow(rows,' ',A.colors.cooldown)
    AddRow(rows,'--- AVAILABLE ROLLS ---',A.colors.heading)
    -- GetAvailableAbilities uses the same authoritative learned-ability
    -- enumeration as the main HUD; no hardcoded full roll list.
    local names={}
    for _,a in ipairs(GetAvailableAbilities()) do
        if CORIsRollName(a.name) then
            names[#names+1]=a.name
        end
    end
    table.sort(names)
    for _,name in ipairs(names) do
        local timer=CORStatusForRoll(name)
        if timer then
            local recorded=CORActiveRolls[CORNormalize(name)]
            local total=recorded and recorded.total
            local started=CORRollStart[CORNormalize(name)]
            local fraction=started and A.countdown(math.max(0,COR_ROLL_DURATION-(CORClock()-started)),COR_ROLL_DURATION) or 0
            AddRow(rows,string.format('%-23s %s  %s',name,total and tostring(total) or '',timer),CORColorFor(name,total,false),0,fraction)
        else
            AddRow(rows,name,A.colors.ready)
        end
    end
    if CORBustActive() then
        if not CORBustStarted then CORBustStarted=CORClock() end
        local remaining=math.max(0,COR_ROLL_DURATION-(CORClock()-CORBustStarted))
        AddRow(rows,string.format('Bust                    %d:%02d',math.floor(remaining/60),remaining%60),A.colors.blocked)
    else
        CORBustStarted=nil
    end
    return rows
end
local function RefreshExtra()
    LoadExtra(PetPanel,'PetPosition')
    LoadExtra(RollPanel,'RollPosition')
    PaintExtra(PetPanel,PetRows(),'pet')
    PaintExtra(RollPanel,RollRows(),'combat')
end
local function HitExtra(p,x,y)
    return p.visible>0 and x>=p.x and x<=p.x+p.width and y>=p.y and y<=p.y+p.visible*p.line
end
ashita.events.register('key','COMBATHUD_ExtraKey',function(e)
    if e.wparam==0x10 and not HUD.ShiftDown then
        for _,p in ipairs({PetPanel,RollPanel}) do
            if p.drag then p.drag=false;SaveExtra(p,p==PetPanel and 'PetPosition' or 'RollPosition') end
        end
    end
end)
ashita.events.register('mouse','COMBATHUD_ExtraMouse',function(e)
    if e.message==513 and HUD.ShiftDown then
        for _,p in ipairs({PetPanel,RollPanel}) do
            if HitExtra(p,e.x,e.y) then p.drag=true;p.dx=e.x-p.x;p.dy=e.y-p.y;e.blocked=true;return end
        end
    elseif e.message==512 then
        for _,p in ipairs({PetPanel,RollPanel}) do
            if p.drag then p.x=e.x-p.dx;p.y=e.y-p.dy;RefreshExtra();e.blocked=true;return end
        end
    elseif e.message==514 then
        for _,p in ipairs({PetPanel,RollPanel}) do
            if p.drag then p.drag=false;SaveExtra(p,p==PetPanel and 'PetPosition' or 'RollPosition');e.blocked=true;return end
        end
    end
end)
ashita.events.register('command','COMBATHUD_BetaRollCommand',function(e)
    local a=e.command:args()
    if #a<2 or not a[1]:any('/hud','/combathud','/chud') or (a[2] or ''):lower()~='roll' then return end
    e.blocked=true
    local arg=(a[3] or ''):lower()
    if arg=='clear' then Rolls={name=nil,total=nil,bust=false,source='manual'}
    elseif arg=='bust' then Rolls.bust=true;Rolls.total=nil;Rolls.source='manual'
    elseif #a>=4 then
        local n=tonumber(a[#a])
        if n and n>=1 and n<=11 then
            Rolls.name=table.concat(a,' ',3,#a-1)
            Rolls.total=n;Rolls.bust=false;Rolls.source='manual'
        else print('[CombatHUD] Use /hud roll <roll name> <1-11>') end
    else print('[CombatHUD] /hud roll <name> <1-11> | bust | clear') end
    RefreshExtra()
end)
ashita.events.register('load','COMBATHUD_BetaLoad',function()
    LoadExtra(PetPanel,'PetPosition');LoadExtra(RollPanel,'RollPosition')
    InitExtra(PetPanel,'COMBATHUD_PET');InitExtra(RollPanel,'COMBATHUD_ROLL')
    RefreshExtra()
    -- Master addon owns the single version announcement.
end)
-- Lightweight pet identity check each frame.  Only rebuild the pet ability
-- rows on a transition; retain the existing 15-frame refresh for timers and
-- as a fallback for game state that becomes available after pet spawn.
local LastPetIdentity=nil
local PetIdentityInitialized=false
local PetRefreshBurst=0
local function CurrentPetIdentity()
    local ok,key=pcall(function()
        local job=select(1,GetJobs())
        if job~='SMN' and job~='BST' then return job or 'NONE' end
        local owner=GetPlayerEntity()
        if not owner then return job..':unknown' end
        local idx=tonumber(owner.PetTargetIndex) or 0
        if idx==0 then return job..':none' end
        local pet=GetEntity(idx)
        if not pet then return job..':'..tostring(idx)..':pending' end
        return job..':'..tostring(idx)..':'..tostring(pet.Name or '')
    end)
    return ok and key or nil
end
ashita.events.register('d3d_present','COMBATHUD_BetaPresent',function()
    local identity=CurrentPetIdentity()
    local changed=false
    if identity~=nil then
        if not PetIdentityInitialized then
            LastPetIdentity=identity
            PetIdentityInitialized=true
        elseif identity~=LastPetIdentity then
            LastPetIdentity=identity
            -- The pet entity may be visible before the ability data is updated.
            -- Retry for up to ~1 second, without enumerating on every frame.
            PetRefreshBurst=60
            InvalidateAvailableAbilities()
            changed=true
        end
    end
    -- Retry briefly after a transition in case the ability API lags the pet
    -- entity by a frame or two.  Never enumerate abilities every frame forever.
    local burstRefresh=false
    if PetRefreshBurst>0 then
        -- During a pet transition, refresh the underlying ability data every
        -- third frame. This bypasses the 10-second cache while keeping the
        -- costly 0x200..0x5FF enumeration off most render frames.
        burstRefresh = changed or (PetRefreshBurst%3==0)
        PetRefreshBurst=PetRefreshBurst-1
        if burstRefresh then InvalidateAvailableAbilities() end
    end
    if changed or burstRefresh or A.due(PetPanel.lastRefresh,250) then
        PetPanel.lastRefresh=A.clock()
        RefreshExtra()
    end
end)
ashita.events.register('unload','COMBATHUD_BetaUnload',function()
    SaveExtra(PetPanel,'PetPosition');SaveExtra(RollPanel,'RollPosition')
    DestroyExtra(PetPanel);DestroyExtra(RollPanel)
end)

-- Config window migrated to master ImGui; legacy renderer intentionally disabled.

ashita.events.register('appearance','COMBATHUD_Appearance',function()
    HUD_BACKGROUND_COLOR=A.background; if HUD_BACKGROUND then HUD_BACKGROUND:SetColor(A.background) end
    HUD_FONT_SIZE=A.px(A.size,'combat'); HUD_LINE_HEIGHT=A.px(A.line,'combat'); HUD_BACKGROUND_PADDING=A.px(A.padding,'combat')
    HUD.Width=A.px(340,'combat'); HUD_STATUS_RIGHT=A.px(245,'combat'); HUD_RECAST_RIGHT=A.px(328,'combat')
    for _,list in ipairs({HUD.Lines,HUD.StatusLines,HUD.RecastLines}) do for _,f in pairs(list) do A.resize(f,'combat') end end
    UpdateHudPositions()
    for _,panel in ipairs({PetPanel,RollPanel}) do
        if panel.background then panel.background:SetColor(A.background) end
        panel.width=A.px(340,panel.key);panel.line=A.px(A.line,panel.key);panel.pad=A.px(A.padding,panel.key); panel.fontSize=A.px(A.size,panel.key); panel.margin=A.px(12,panel.key)
        for _,f in pairs(panel.lines) do A.resize(f,panel.key) end
        for _,f in pairs(panel.timers or {}) do A.resize(f,panel.key) end
    end
    RefreshExtra()
end)
