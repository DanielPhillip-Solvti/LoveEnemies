local Levels = {}

local DIR = "levels"

local builtin = nil
local builtinById = nil

local function loadBuiltin()
    if builtin ~= nil then
        return builtin
    end
    builtin = {}
    builtinById = {}
    local ok, defs = pcall(require, "data.levels")
    if ok and type(defs) == "table" then
        for _, entry in ipairs(defs) do
            if type(entry) == "table" and type(entry.id) == "string" and type(entry.data) == "table" then
                local item = {
                    id = entry.id,
                    name = entry.name or entry.id,
                    file = entry.id,
                    data = entry.data,
                }
                builtin[#builtin + 1] = item
                builtinById[item.id] = item
            end
        end
    end
    return builtin
end

function Levels.builtinEntries()
    return loadBuiltin()
end

function Levels.builtinData(name)
    loadBuiltin()
    local item = name and builtinById[name]
    return item and item.data or nil
end

local function serialize(value)
    local t = type(value)
    if t == "number" then
        return tostring(value)
    elseif t == "string" then
        return string.format("%q", value)
    elseif t == "boolean" then
        return tostring(value)
    elseif t == "table" then
        local parts = {}
        for k, v in pairs(value) do
            local keyStr
            if type(k) == "string" and k:match("^[%a_][%w_]*$") then
                keyStr = k
            else
                keyStr = "[" .. serialize(k) .. "]"
            end
            parts[#parts + 1] = keyStr .. "=" .. serialize(v)
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    return "nil"
end

function Levels.sanitize(name)
    local cleaned = (name or ""):gsub("[^%w_%-]", "_"):gsub("^_+", ""):gsub("_+$", "")
    if cleaned == "" then
        cleaned = "level"
    end
    return cleaned
end

function Levels.list()
    love.filesystem.createDirectory(DIR)
    local items = love.filesystem.getDirectoryItems(DIR)
    local names = {}
    for _, file in ipairs(items) do
        local base = file:match("^(.*)%.lua$")
        if base and base ~= "" then
            names[#names + 1] = base
        end
    end
    table.sort(names)
    return names
end

function Levels.exists(name)
    return love.filesystem.getInfo(DIR .. "/" .. Levels.sanitize(name) .. ".lua") ~= nil
end

function Levels.save(name, data)
    love.filesystem.createDirectory(DIR)
    local safe = Levels.sanitize(name)
    local path = DIR .. "/" .. safe .. ".lua"
    local body = "return " .. serialize(data) .. "\n"
    local ok, err = love.filesystem.write(path, body)
    return ok, err or safe
end

function Levels.load(name)
    local safe = Levels.sanitize(name)
    local path = DIR .. "/" .. safe .. ".lua"
    if love.filesystem.getInfo(path) then
        local chunk, err = love.filesystem.load(path)
        if not chunk then
            return nil, err
        end
        local ok, data = pcall(chunk)
        if not ok or type(data) ~= "table" then
            return nil, data
        end
        return data
    end
    local data = Levels.builtinData(name) or Levels.builtinData(safe)
    if data then
        return data
    end
    return nil
end

function Levels.delete(name)
    local path = DIR .. "/" .. Levels.sanitize(name) .. ".lua"
    if love.filesystem.getInfo(path) then
        return love.filesystem.remove(path)
    end
    return false
end

return Levels
