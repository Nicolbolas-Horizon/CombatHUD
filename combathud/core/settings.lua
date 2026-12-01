local M = {}
local state = nil
local character = nil
local VERSION = 3
local function defaults()
    -- Schema 3: visibility is the single authority for component enablement.
    return { schemaVersion = VERSION, hidden = false, preferences = {},
        visibility = { combat = "auto", pet = "auto", spells = "auto", debuffs = "always" } }
end
local function playerName()
    local ok, name = pcall(function() return AshitaCore:GetMemoryManager():GetParty():GetMemberName(0) end)
    if ok and type(name) == 'string' and name ~= '' then return name:gsub('[^%w_%-]','_') end
    return nil
end
local function filePath(name)
    return AshitaCore:GetInstallPath() .. 'config\\addons\\combathud\\' .. name .. '.lua'
end
local function ensureDirectory()
    local path = AshitaCore:GetInstallPath() .. 'config\\addons\\combathud'
    pcall(function() os.execute('mkdir "' .. path .. '" 2>nul') end)
end
local function merge(t)
    local d = defaults()
    if type(t) ~= 'table' then return d end
    -- Session-only global hide must never be restored from disk.
    local choices = { disabled=true, auto=true, always=true }
    for name in pairs(d.visibility) do
        local explicit = type(t.visibility) == 'table' and t.visibility[name] or nil
        if choices[explicit] then
            d.visibility[name] = explicit

        end
    end
    if type(t.preferences)=='table' then
        d.preferences=t.preferences
        d.preferences.ignored=nil
        if type(d.preferences.spells)=='table' then d.preferences.spells.sticky=nil end
    end
    return d
end
local function valid(data)
    return type(data)=='table' and data.schemaVersion==VERSION
end
function M.ready() return character~=nil and playerName()==character end
function M.characterChanged()
    local n=playerName()
    return n and character and n~=character
end
function M.refreshCharacter()
    local name = playerName()
    if not name or name == character then return end
    if character then M.save() end
    character = name
    local ok, data = pcall(dofile, filePath(name))
    if not ok or not valid(data) then
        local backupOk, backupData = pcall(dofile, filePath(name) .. '.bak')
        if backupOk and valid(backupData) then
            state=merge(backupData)
            print('[CombatHUD] Recovered schema 3 settings from backup for ' .. name)
            M.save()
        else
            state=defaults()
            M.save(); M.save()
        end
    else
        state=merge(data)
    end

end
function M.get()
    if not state then M.refreshCharacter() end
    if not state then state = defaults() end
    return state
end
function M.save()
    if not character then return false end
    ensureDirectory()
    local path = filePath(character)
    local temp = path .. '.tmp'
    local f = io.open(temp, 'w')
    if not f then print('[CombatHUD] Unable to write settings temporary file.'); return false end
    local d = M.get()
    local function encode(v)
        if type(v)=='table' then
            local parts={}
            for k,x in pairs(v) do parts[#parts+1]='['..encode(k)..']='..encode(x)..',' end
            table.sort(parts)
            return '{'..table.concat(parts,'\n')..'}'
        elseif type(v)=='string' then return string.format('%q',v)
        elseif type(v)=='number' or type(v)=='boolean' then return tostring(v) end
        error('Unsupported preference value')
    end
    local ok,serialized=pcall(encode,{schemaVersion=VERSION,visibility=d.visibility,preferences=d.preferences})
    if not ok then f:close();os.remove(temp);return false end
    f:write('return '..serialized..'\n')
    f:close()
    -- Validate the new file before touching the previous saved version.
    local parsedOk, parsed = pcall(dofile, temp)
    if not parsedOk or not valid(parsed) then
        os.remove(temp)
        print('[CombatHUD] Settings validation failed; existing settings preserved.')
        return false
    end
    local backup = path .. '.bak'
    local old = io.open(path, 'r')
    if old then
        old:close()
        -- Do not destroy a previous backup until the old file is known readable.
        local oldOk, oldData = pcall(dofile, path)
        if oldOk and valid(oldData) then
            os.remove(backup)
            if not os.rename(path, backup) then
                os.remove(temp)
                print('[CombatHUD] Could not back up settings; existing settings preserved.')
                return false
            end
        else
            -- Preserve an invalid existing file for manual inspection.
            local damaged = path .. '.invalid'
            os.remove(damaged)
            if not os.rename(path, damaged) then
                os.remove(temp)
                print('[CombatHUD] Could not preserve invalid settings; save cancelled.')
                return false
            end
        end
    end
    if not os.rename(temp, path) then
        -- Restore the backup if replacement failed.
        local current = io.open(path,'r')
        if current then current:close() else os.rename(backup,path) end
        os.remove(temp)
        print('[CombatHUD] Could not commit settings; previous settings restored if possible.')
        return false
    end
    return true
end

function M.readPreference(key)
    if not character or playerName()~=character then return nil end
    return M.get().preferences[key]
end
function M.writePreference(key,value)
    if not character or playerName()~=character then return false end
    M.get().preferences[key]=value
    return M.save()
end
return M
