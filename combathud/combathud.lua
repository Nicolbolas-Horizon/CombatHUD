addon.name = 'combathud';
addon.author = 'Nicolbolas';
addon.version = '0.9.2.8.2-dev';
addon.desc = 'CombatHUD Phase 9.2.8.2 - Experimental Duration and PUP Refinements';
addon.link = '';
require 'common';

local function loadModule(path)
    local base = AshitaCore:GetInstallPath() .. 'addons\\combathud\\'
    local ok, result = pcall(dofile, base .. path)
    if not ok then error('[CombatHUD] Failed loading ' .. path .. ': ' .. tostring(result)) end
    return result
end
local settings = loadModule('core\\settings.lua')
local appearance = loadModule('core\\appearance.lua')
local status = loadModule('core\\status.lua')
local durations = loadModule('core\\durations.lua')
local modules = {
    combat = loadModule('modules\\combat.lua'),
    spells = loadModule('modules\\spells.lua'),
    debuffs = loadModule('modules\\debuffs.lua'),
}
local ui = loadModule('ui\\config.lua')
local context = { settings = settings, modules = modules, statusRows = status.rows, appearance = appearance, durations=durations }
local function log(message) print('[CombatHUD] ' .. tostring(message)) end
local function visibility(name)
    local state=settings.get()
    if state.hidden then return 'disabled' end
    return state.visibility[name] or 'auto'
end
context.visibility=visibility
local configuredState=nil
function context.applyAppearance()
    appearance.configure(settings.get().preferences.appearance)
    for _,mod in pairs(modules) do if mod.running then mod.dispatch('appearance',{}) end end
end
local function syncModules()
    if not settings.ready() then return end
    if configuredState~=settings.get() then configuredState=settings.get(); context.applyAppearance() end
    for name, mod in pairs(modules) do
        local wanted = (settings.get().visibility[name] ~= 'disabled')
        if wanted and not mod.running then
            local started=os.clock()
            if (name=='combat' or name=='spells') and not modules.combat.running and not modules.spells.running then durations.reset() end
            local ok, err = pcall(mod.start, context)
            log(string.format("Startup %s: %.3f s (os.clock)",name,os.clock()-started))
            if ok then mod.running = true else log(name .. ' startup error: ' .. tostring(err)) end
        elseif not wanted and mod.running then
            local ok, err = pcall(mod.stop, context)
            if not ok then log(name .. ' stop error: ' .. tostring(err)) end
            mod.running = false
        end
    end
end
local function shutdown()
    ui.close()
    for _, mod in pairs(modules) do
        if mod.running then pcall(mod.stop, context); mod.running = false end
    end
    settings.save()
end
ashita.events.register('command','COMBATHUD_V2_Command',function(e)
    local args = e.command:args()
    if not args or not args[1] then return end
    local rootcmd = tostring(args[1]):lower()
    if rootcmd ~= '/hud' and rootcmd ~= '/combathud' then return end
    e.blocked = true
    -- A bare /hud can be emitted by job-change scripts; do not print help implicitly.
    -- Only an explicit /hud help should print the command list.
    if not args[2] or tostring(args[2]) == '' then ui.open(); return end
    local cmd = tostring(args[2]):lower()
    if cmd == 'statusrows' then status.receive(args)
    elseif cmd == 'config' then ui.open()
    elseif cmd == 'show' then settings.get().hidden = false; syncModules(); log('Global visibility restored.')
    elseif cmd == 'hide' then settings.get().hidden = true; syncModules(); log('All HUD components hidden.')
    elseif cmd == 'status' then
        log('Phase 9.2.8.2 - Experimental Duration and PUP Refinements (v' .. addon.version .. ')')
        for _, name in ipairs({'combat','spells','debuffs'}) do
            log(name .. ': ' .. tostring(settings.get().visibility[name]) .. (name == 'combat' and ' (legacy combat engine)' or name == 'spells' and ' (legacy spell engine)' or ' (legacy debuff engine)'))
        end
    elseif cmd == 'enable' or cmd == 'disable' then
        local name = tostring(args[3] or ''):lower()
        if not modules[name] then log('Usage: /hud ' .. cmd .. ' combat|spells|debuffs'); return end
        settings.get().visibility[name] = cmd == 'enable' and 'auto' or 'disabled'
        settings.save(); syncModules(); log(name .. ' ' .. (cmd == 'enable' and 'enabled' or 'disabled'))
    elseif cmd == 'debuffs' and tostring(args[3] or ''):lower() == 'clear' then
        local api = modules.debuffs.config and modules.debuffs.config()
        if api and api.clear then api.clear(); log('Debuff tracking cleared.') else log('Debuffs module is disabled.') end
    elseif cmd == 'perf' then
        if tostring(args[3] or ''):lower()=='start' then appearance.profileStart(); log('Performance sample started.')
        elseif tostring(args[3] or ''):lower()=='stop' then log(appearance.profileStop())
        else log('Usage: /hud perf start | stop') end
    elseif cmd == 'help' then
        log('Commands: /hud config | help | status | show | hide | enable <module> | disable <module>')
    else
        -- Unknown legacy /hud subcommands must not trigger repeated help on job changes.
        -- Deliberately silent; /hud help remains available on request.
    end
end)
ashita.events.register('d3d_present','COMBATHUD_V2_Present',function()
    appearance.beginFrame()
    local started=appearance.profiling() and os.clock() or nil
    status.refresh()
    if settings.characterChanged() then
        durations.reset()
        for _,mod in pairs(modules) do if mod.running then mod.stop(context) end end
    end
    settings.refreshCharacter()
    if not settings.ready() then return end
    syncModules()
    if modules.combat.running or modules.spells.running then durations.refresh() end
    if started then
        appearance.profileSection('core',os.clock()-started)
        for _,name in ipairs({'combat','spells','debuffs'}) do
            if modules[name].running then
                local t=os.clock();modules[name].dispatch('d3d_present',{});appearance.profileSection(name,os.clock()-t)
            end
        end
        local t=os.clock();appearance.animate();appearance.profileSection('animation',os.clock()-t)
        t=os.clock();ui.render(context);appearance.profileSection('ui',os.clock()-t)
    else
        if modules.combat.running then modules.combat.dispatch('d3d_present',{}) end
        if modules.spells.running then modules.spells.dispatch('d3d_present',{}) end
        if modules.debuffs.running then modules.debuffs.dispatch('d3d_present',{}) end
        appearance.animate();ui.render(context)
    end
    if started then appearance.profileFrame(os.clock()-started) end
end)
ashita.events.register('unload','COMBATHUD_V2_Unload',shutdown)
for _, kind in ipairs({'key','mouse','packet_in','packet_out','text_in'}) do
    ashita.events.register(kind,'COMBATHUD_V3_'..kind,function(e)
        if modules.combat.running then modules.combat.dispatch(kind,e) end
        if modules.spells.running then modules.spells.dispatch(kind,e) end
        if modules.debuffs.running then modules.debuffs.dispatch(kind,e) end
    end)
end
log('Phase 9.2.8.2 - Experimental Duration and PUP Refinements (v' .. addon.version .. ') loaded. Use /hud or /combathud to open configuration.')
