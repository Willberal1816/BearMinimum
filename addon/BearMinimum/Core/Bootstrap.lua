-- BearMinimum unified runtime bootstrap.

BearMinimum = BearMinimum or {}
BearMinimum.modules = BearMinimum.modules or {}
BearMinimum.features = BearMinimum.features or {}
BearMinimum.Features = BearMinimum.Features or {}
BearMinimum.baselineInfo = BearMinimum.baselineInfo or {}
BearMinimum.Teleports = BearMinimum.Teleports or {}

BearMinimumDB = BearMinimumDB or {}
BearMinimumDB.craft = BearMinimumDB.craft or {}
BearMinimumDB.tools = BearMinimumDB.tools or {}

function BearMinimum:RegisterModule(key, module)
    if type(key) ~= "string" then return module end
    module = type(module) == "table" and module or {}
    module.key = key
    module.name = module.name or key
    self.modules[key] = module
    return module
end

function BearMinimum:GetModule(key)
    return self.modules and self.modules[key]
end

function BearMinimum:OpenModule(key)
    if key == "BearMinimum" and type(_G.BearMinimum_OpenBearMinimumOptionsPanel) == "function" then
        return _G.BearMinimum_OpenBearMinimumOptionsPanel()
    end
    local module = self:GetModule(key)
    if module and module.build then
        return module.build()
    end
end

function BearMinimum:RegisterFeature(key, provider)
    if key == nil then return nil end
    key = tostring(key)
    if key == "" then return nil end
    self.Features = self.Features or {}
    self.Features[key] = provider == nil and true or provider
    return self.Features[key]
end

function BearMinimum:HasFeature(key)
    if key == nil or not self.Features then return false end
    local provider = self.Features[tostring(key)]
    if type(provider) == "function" then
        local ok, result = pcall(provider)
        return ok and result == true
    end
    return provider == true
end

function BearMinimum.Print(message, prefix)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage((prefix or "|cff00ff98BearMinimum:|r ") .. tostring(message))
    elseif print then
        print("BearMinimum: " .. tostring(message))
    end
end
