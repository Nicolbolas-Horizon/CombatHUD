-- Phase 3 compatibility adapter: preserves the archived CombatHUD engine unchanged.
-- Captures its event registrations and dispatches them through the single master addon.
local M = { name='combat', running=false }
local handlers = {}
local loaded = false
local engineEnv = nil
local contextRef = nil
local function log(s) print('[CombatHUD combat] '..tostring(s)) end
local function dispatch(kind, event)
    if not M.running then return end
    local group = handlers[kind]
    if not group then return end
    for _,entry in ipairs(group) do
        local ok,err=pcall(entry.fn,event)
        if not ok then log(kind..' ['..entry.name..'] error: '..tostring(err)) end
    end
end
function M.dispatch(kind,event) dispatch(kind,event) end
function M.start(context)
    if M.running then return end
    handlers = {}
    contextRef=context
    local realAshita=ashita
    local eventProxy={}
    function eventProxy.register(kind,name,fn)
        if type(fn)~='function' then return end
        handlers[kind]=handlers[kind] or {}
        table.insert(handlers[kind],{name=name,fn=fn})
    end
    function eventProxy.unregister(kind,name)
        local group=handlers[kind] or {}
        for i=#group,1,-1 do if group[i].name==name then table.remove(group,i) end end
    end
    setmetatable(eventProxy,{__index=realAshita.events})
    local proxy=setmetatable({events=eventProxy},{__index=realAshita})
    local path=AshitaCore:GetInstallPath()..'addons\\combathud\\legacy\\combat_engine.lua'
    local chunk,err=loadfile(path)
    if not chunk then error(err) end
    -- Ashita v4 uses LuaJIT/Lua 5.1; keep a Lua 5.2-compatible fallback.
    if setfenv then
        local env=setmetatable({CombatHUDAppearance=context.appearance, CombatHUDDurations=context.durations, CombatHUDSettings=context.settings, CombatHUDStatusRows=context.statusRows, ashita=proxy, addon=setmetatable({}, {__index=addon}), CombatHUDVisibility=function(part) return contextRef and contextRef.visibility(part) or 'auto' end},{__index=_G})
        setfenv(chunk,env)
        engineEnv=env
    else
        error('Unsupported Lua runtime: cannot sandbox legacy event registrations.')
    end
    local ok,result=pcall(chunk)
    if not ok then handlers={}; error(result) end
    M.running=true
    dispatch('load',{})
    loaded=true
    -- Normal startup is silent; master addon announces the version once.
end
function M.config() return engineEnv and rawget(engineEnv,'CombatHUDConfigAPI') or nil end
function M.stop(context)
    if not M.running then return end
    dispatch('unload',{})
    M.running=false
    handlers={}
    loaded=false
    engineEnv=nil
    -- Normal shutdown is silent.
end
return M
