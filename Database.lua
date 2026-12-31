local addonName, ns = ...
ns = ns or _G.MageServices or {}
_G.MageServices = ns

local function EnsureTable(parent, key)
    if type(parent[key]) ~= "table" then
        parent[key] = {}
    end
    return parent[key]
end

function ns:InitializeDatabase()
    MageServicesDB = type(MageServicesDB) == "table" and MageServicesDB or {}

    local profile = EnsureTable(MageServicesDB, "profile")

    -- Migrate the first scaffold's provider flag, if this profile already exists.
    local oldProviderEnabled = profile.enabled == true

    local provider = EnsureTable(profile, "provider")
    if type(provider.enabled) ~= "boolean" then
        provider.enabled = oldProviderEnabled
    end
    if type(provider.displayName) ~= "string" then
        provider.displayName = ""
    end
    if type(provider.note) ~= "string" then
        provider.note = ""
    end

    -- Convert the original boolean service flags into structured settings.
    local oldServices = EnsureTable(profile, "services")
    local services = {}
    for id in pairs(self.Services or {}) do
        local oldValue = oldServices[id]
        if type(oldValue) == "table" then
            services[id] = {
                enabled = oldValue.enabled == true,
                price = type(oldValue.price) == "string" and oldValue.price or "",
            }
        else
            services[id] = {
                enabled = oldValue == true,
                price = "",
            }
        end
    end
    profile.services = services

    local settings = EnsureTable(profile, "settings")
    if type(settings.showWelcome) ~= "boolean" then
        settings.showWelcome = true
    end
end

function ns:GetProfile()
    if not MageServicesDB or not MageServicesDB.profile then
        self:InitializeDatabase()
    end
    return MageServicesDB.profile
end

function ns:SetProviderEnabled(enabled)
    local profile = self:GetProfile()
    profile.provider.enabled = enabled == true
    self:RefreshUI()
end

function ns:SetProviderDisplayName(displayName)
    local profile = self:GetProfile()
    if type(displayName) ~= "string" then
        displayName = ""
    end
    profile.provider.displayName = displayName:match("^%s*(.-)%s*$") or ""
    self:RefreshUI()
end

function ns:SetServiceEnabled(serviceId, enabled)
    local profile = self:GetProfile()
    if not profile.services[serviceId] then
        return
    end
    profile.services[serviceId].enabled = enabled == true
    self:RefreshUI()
end

function ns:SetServicePrice(serviceId, price)
    local profile = self:GetProfile()
    if not profile.services[serviceId] then
        return
    end
    if type(price) ~= "string" then
        price = ""
    end
    profile.services[serviceId].price = price:match("^%s*(.-)%s*$") or ""
    self:RefreshUI()
end

function ns:Initialize()
    self:InitializeDatabase()

    if self.CreateMainFrame then
        self:CreateMainFrame()
    end
end
