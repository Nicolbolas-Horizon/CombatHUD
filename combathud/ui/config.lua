local M = {}
local ok, imgui = pcall(require, 'imgui')
if not ok then imgui = nil end
local open = false
local selectedTab="Appearance"
local cursorWasSet, originalCursor = false, false
local function cursor(enabled)
    if not imgui or type(imgui.GetIO) ~= 'function' then return end
    pcall(function()
        local io = imgui.GetIO()
        if not io then return end
        if enabled then
            if not cursorWasSet then originalCursor = io.MouseDrawCursor; cursorWasSet = true end
            io.MouseDrawCursor = true
        elseif cursorWasSet then io.MouseDrawCursor = originalCursor; cursorWasSet = false end
    end)
end
function M.toggle() open = not open; if not open then cursor(false) end end
function M.open() if not open then selectedTab="Appearance" end; open = true end
function M.close() open = false; cursor(false) end
local selectedJob='WAR'
local spellScroll=0
local selectedColour=nil
local modeLabels={'Always','Main Only','Sub Only','Never'}
function M.render(ctx)
    if not open or not imgui then cursor(false); return end
    cursor(true)
    local visible={true}
    local success,err=pcall(function()
        imgui.SetNextWindowSize({900,640},1)
        if imgui.Begin('CombatHUD - Unified Configuration (0.9.2.8-dev)',visible) then
            imgui.Text('HUD visibility (saved per character)')
            imgui.Text('Disabled = off  |  Auto-Hide = hide for menus/chat  |  Always = remain visible')
            local names={'combat','pet','spells','debuffs'}
            local labels={combat='Combat abilities',pet='Pet abilities',spells='Spells',debuffs='Debuffs'}
            for _,name in ipairs(names) do
                local current=ctx.settings.get().visibility[name] or 'auto'
                imgui.Text(labels[name])
                imgui.SameLine(185)
                for i,option in ipairs({'disabled','auto','always'}) do
                    if i>1 then imgui.SameLine() end
                    local title=({disabled='Disabled',auto='Auto-Hide',always='Always Visible'})[option]
                    if imgui.SmallButton((current==option and '['..title..']' or title)..'##visibility'..name..option) then
                        ctx.settings.get().visibility[name]=option
                        ctx.settings.save()
                    end
                end
            end
            imgui.Separator()
            if imgui.Button((selectedTab=='Combat' and '[Combat]' or 'Combat')..'##tabcombat') then selectedTab='Combat' end
            imgui.SameLine()
            if imgui.Button((selectedTab=='Spells' and '[Spells]' or 'Spells')..'##tabspells') then selectedTab='Spells' end
            imgui.SameLine()
            if imgui.Button((selectedTab=='Appearance' and '[Appearance]' or 'Appearance')..'##tabappearance') then selectedTab='Appearance' end
            imgui.SameLine()
            if imgui.Button((selectedTab=='Debuffs' and '[Debuffs]' or 'Debuffs')..'##tabdebuffs') then selectedTab='Debuffs' end
            imgui.Separator()
            if selectedTab=='Appearance' then
                local pref=ctx.settings.get().preferences
                if type(pref.appearance)~="table" then pref.appearance={} end; local a=pref.appearance
                if type(a.scales)~="table" then a.scales={} end; if type(a.colors)~="table" then a.colors={} end
                local changed=false
                imgui.Text('Window scale (10% steps; saved per character)')
                for _,k in ipairs({'combat','spells','debuffs','pet','roll'}) do
                    local n={ctx.appearance.scales[k]/10}
                    if imgui.SliderInt(k..'##scale',n,7,20) then a.scales[k]=n[1]*10;changed=true end
                    imgui.SameLine();imgui.Text(tostring(n[1]*10)..'%')
                end
                local A=ctx.appearance
                imgui.Text('Colour presets')
                for i,v in ipairs(A.presets) do
                    if i>1 and (i-1)%3~=0 then imgui.SameLine() end
                    if imgui.SmallButton(v.name..'##preset') then A.applyPreset(a,i);changed=true end
                end
                local opacity={A.opacity}
                if imgui.SliderInt('Background opacity (%)',opacity,0,100) then a.opacity=opacity[1];changed=true end
                local advanced={a.advanced==true}
                if imgui.Checkbox('Enable advanced colour customization',advanced) then a.advanced=advanced[1];changed=true end
                local hide={a.hideBorders==true}
                if imgui.Checkbox('Hide HUD Borders',hide) then a.hideBorders=hide[1];changed=true end
                for _,k in ipairs(A.keys) do
                    local c=a.colors[k] or A.colors[k]
                    imgui.Text(A.labels[k]);imgui.SameLine(180)
                    if a.advanced then
                        local rgb=A.rgb(c)
                        -- ImGuiColorEditFlags_NoInputs = 1 << 5; hide numeric inputs.
                        if imgui.ColorEdit3('##palette'..k,rgb,32+64) then
                            a.colors[k]=0xFF000000+math.floor(rgb[1]*255+0.5)*65536+math.floor(rgb[2]*255+0.5)*256+math.floor(rgb[3]*255+0.5);changed=true
                        end
                    else
                        if imgui.ColorButton('##current'..k,A.rgb(c),32+64,{48,20}) then if selectedColour==k then selectedColour=nil else selectedColour=k end end
                        if selectedColour==k then
                            for i,v in ipairs(A.curated[k]) do
                                if i>1 and (i-1)%8~=0 then imgui.SameLine() end
                                if imgui.ColorButton('##swatch'..k..i,A.rgb(v),32+64,{24,20}) then a.colors[k]=v;changed=true;selectedColour=nil end
                            end
                        end
                    end
                end
                imgui.Separator()
                local elemental={a.elementOverride~=false}
                if imgui.Checkbox('Override maneuver colours',elemental) then a.elementOverride=elemental[1];changed=true end
                if elemental[1] then
                    if type(a.elementColors)~='table' then a.elementColors={} end
                    for _,element in ipairs(A.elements) do
                        local k='element_'..element
                        local c=a.elementColors[element] or A.elementColors[element]
                        imgui.Text(element:sub(1,1):upper()..element:sub(2)..' Maneuver');imgui.SameLine(180)
                        if a.advanced then
                            local rgb=A.rgb(c)
                            if imgui.ColorEdit3('##palette'..k,rgb,32+64) then
                                a.elementColors[element]=0xFF000000+math.floor(rgb[1]*255+0.5)*65536+math.floor(rgb[2]*255+0.5)*256+math.floor(rgb[3]*255+0.5);changed=true
                            end
                        else
                            if imgui.ColorButton('##current'..k,A.rgb(c),32+64,{48,20}) then if selectedColour==k then selectedColour=nil else selectedColour=k end end
                            if selectedColour==k then
                                for i,v in ipairs(A.curated[k]) do
                                    if i>1 and (i-1)%8~=0 then imgui.SameLine() end
                                    if imgui.ColorButton('##swatch'..k..i,A.rgb(v),32+64,{24,20}) then a.elementColors[element]=v;changed=true;selectedColour=nil end
                                end
                            end
                        end
                    end
                    if imgui.Button('Restore elemental defaults') then a.elementColors={};changed=true end
                end
                if imgui.Button('Reset appearance defaults') then pref.appearance={};changed=true end
                if changed then ctx.applyAppearance();ctx.settings.save() end
            elseif selectedTab=='Debuffs' then
                local d=ctx.settings.readPreference('debuffDisplay') or {}
                local changed=false
                local max={math.max(4,math.min(44,tonumber(d.maxLines) or 12))}
                if imgui.SliderInt('Maximum visible rows',max,4,44) then d.maxLines=max[1];changed=true end
                local unlimited={d.unlimited==true}
                if imgui.Checkbox('Use full display capacity (44 rows)',unlimited) then d.unlimited=unlimited[1];changed=true end
                local pulse={d.pulse~=false}
                if imgui.Checkbox('Pulse approaching and early expirations',pulse) then d.pulse=pulse[1];changed=true end
                local codes={d.showCodes~=false}
                if imgui.Checkbox('Show short enemy identification codes',codes) then d.showCodes=codes[1];changed=true end
                if changed then ctx.settings.writePreference('debuffDisplay',d) end
                imgui.Text('Row limit includes headings and hidden-effects footer.')
                imgui.Text('Hidden effects continue to be tracked.')
            elseif selectedTab=='Combat' then
            local api=ctx.modules.combat.config()
            if not api then
                imgui.Text('Enable the Combat module to edit ability preferences.')
            else
                imgui.Text('Abilities: Always / Main Only / Sub Only / Never; two-hour: Always / Never')
                for i,job in ipairs(api.jobs) do
                    if i>1 and (i-1)%9~=0 then imgui.SameLine() end
                    if imgui.Button((job==selectedJob and '['..job..']' or job)..'##job'..job) then selectedJob=job end
                end
                imgui.Separator()
                imgui.Text('Job: '..selectedJob..'  |  Track when / Before / After / Order')
                local names=api.abilities(selectedJob)
                imgui.BeginChild('UnifiedAbilityList',{0,390},0)
                for i,name in ipairs(names) do
                    local key=selectedJob..name
                    imgui.Text(name)
                    imgui.SameLine(230)
                    local value=api.get(selectedJob,name)
                    local twoHour=api.isTwoHour(selectedJob,name)
                    if imgui.SmallButton(modeLabels[value]..'##mode'..key) then
                        local nextValue=twoHour and (value==1 and 4 or 1) or (value%4+1)
                        if not api.set(selectedJob,name,nextValue) then print('[CombatHUD] Could not save role rule.') end
                    end
                    imgui.SameLine(390)
                    local flags=api.spacing(selectedJob,name)
                    local before={flags and flags.before==true or false}
                    if imgui.Checkbox('Before##'..key,before) then api.setSpacing(selectedJob,name,'before',before[1]) end
                    imgui.SameLine()
                    local after={flags and flags.after==true or false}
                    if imgui.Checkbox('After##'..key,after) then api.setSpacing(selectedJob,name,'after',after[1]) end
                    imgui.SameLine()
                    if imgui.SmallButton('Up##'..key) then api.move(selectedJob,names,i,-1) end
                    imgui.SameLine()
                    if imgui.SmallButton('Down##'..key) then api.move(selectedJob,names,i,1) end
                end
                imgui.EndChild()
                imgui.Text('Changes persist automatically. Default tracking preserves previous behaviour.')
            end
            else
                local api=ctx.modules.spells.config()
                if not api then imgui.Text('Enable the Spells module to configure spells.')
                else
                    imgui.Text('Spells: tracking / sticky / order (per job)')
                    for i,job in ipairs(api.jobs) do
                        if i>1 and (i-1)%9~=0 then imgui.SameLine() end
                        if imgui.Button((job==selectedJob and '['..job..']' or job)..'##spelljob'..job) then selectedJob=job end
                    end
                    imgui.Separator()
                    imgui.Text('Job: '..selectedJob..'  |  Track / Sticky / Order')
                    local names=api.list(selectedJob)
                    imgui.BeginChild('UnifiedSpellList',{0,375},0)
                    for i,item in ipairs(names) do
                        local key=selectedJob..item.key
                        local mode,pinned=api.get(selectedJob,item.name)
                        imgui.Text(item.name)
                        imgui.SameLine(235)
                        if imgui.SmallButton(modeLabels[mode]..'##spellmode'..key) then api.set(selectedJob,item.name,'mode',mode%4+1) end
                        imgui.SameLine(370)
                        local stick={pinned}
                        if imgui.Checkbox('Sticky##'..key,stick) then api.set(selectedJob,item.name,'sticky',stick[1]) end
                        imgui.SameLine()
                        if imgui.SmallButton('Up##spell'..key) then api.move(selectedJob,item.name,-1) end
                        imgui.SameLine()
                        if imgui.SmallButton('Down##spell'..key) then api.move(selectedJob,item.name,1) end
                        imgui.SameLine()
                        if imgui.SmallButton('Top##spell'..key) then api.move(selectedJob,item.name,'top') end
                        imgui.SameLine()
                        if imgui.SmallButton('Bottom##spell'..key) then api.move(selectedJob,item.name,'bottom') end
                    end
                    imgui.EndChild()
                    imgui.Text('Spell preferences are saved per character. Sticky applies if either eligible job enables it.')
                end
            end
            imgui.Separator()
            imgui.Text('Debuffs: enemy debuff tracking, wear-off alerts and multi-target display.')
            imgui.Text('Use visibility controls above. Shift-drag to reposition its HUD.')
            imgui.Text('Clear tracked enemies: /hud debuffs clear')
        end
        imgui.End()
    end)
    if not success then print('[CombatHUD] Config UI error: '..tostring(err));M.close() end
    if not visible[1] then M.close() end
end
return M
