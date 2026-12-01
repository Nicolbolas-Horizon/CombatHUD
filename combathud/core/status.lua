-- Optional, display-only status rows. No gear or profile dependencies.
local M={}
local owner, job, rows=nil,nil,{}
local colors={green="ready",red="blocked",yellow="warning",white="cooldown",cyan="active"}
local function identity()
    local ok,n,j=pcall(function()
        local mm=AshitaCore:GetMemoryManager()
        return mm:GetParty():GetMemberName(0),mm:GetPlayer():GetMainJob()
    end)
    if ok and type(n)=='string' and n~='' and type(j)=='number' and j>0 then return n:lower(),j end
end
function M.refresh()
    local n,j=identity()
    if n~=owner or j~=job then owner,job,rows=n,j,{} end
end
function M.rows() M.refresh(); return rows end
-- /hud statusrows <character> <main-job-id> <color:label_with_underscores> ...
-- An empty snapshot clears the rows. At most six rows, 36 characters each.
function M.receive(args)
    M.refresh()
    if not owner or tostring(args[3] or ''):lower()~=owner or tonumber(args[4])~=job then return false end
    if #args>10 then return false end
    local nextRows={}
    for i=5,#args do
        local color,label=tostring(args[i]):match('^(%a+):([%w_:%-]+)$')
        if not color or not colors[color] or #label>36 then return false end
        nextRows[#nextRows+1]={text=label:gsub('_',' '),color=colors[color]}
    end
    rows=nextRows
    return true
end
return M
