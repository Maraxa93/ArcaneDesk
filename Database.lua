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

    -- Service IDs are stable keys shared by the UI and each service module.
    local oldServices = EnsureTable(profile, "services")
    local services = {}
    for _, serviceId in ipairs(self.ServiceOrder or {}) do
        local oldValue = oldServices[serviceId]
        if type(oldValue) == "table" then
            services[serviceId] = {
                enabled = oldValue.enabled == true,
                price = type(oldValue.price) == "string" and oldValue.price or "",
            }
        else
            services[serviceId] = {
                enabled = oldValue == true,
                price = "",
            }
        end
    end
    profile.services = services

    EnsureTable(profile, "settings")
end

function ns:GetProfile()
    if type(MageServicesDB) ~= "table" or type(MageServicesDB.profile) ~= "table" then
        self:InitializeDatabase()
    end
    return MageServicesDB.profile
end

function ns:SetProviderEnabled(enabled)
    self:GetProfile().provider.enabled = enabled == true
    self:RefreshUI()
end

function ns:SetProviderDisplayName(displayName)
    if type(displayName) ~= "string" then displayName = "" end
    self:GetProfile().provider.displayName = displayName:match("^%s*(.-)%s*$") or ""
    self:RefreshUI()
end

function ns:SetProviderNote(note)
    if type(note) ~= "string" then note = "" end
    self:GetProfile().provider.note = note:match("^%s*(.-)%s*$") or ""
    self:RefreshUI()
end

function ns:SetServiceEnabled(serviceId, enabled)
    local config = self:GetProfile().services[serviceId]
    if not config then return end
    config.enabled = enabled == true
    self:RefreshUI()
end

function ns:SetServicePrice(serviceId, price)
    local config = self:GetProfile().services[serviceId]
    if not config then return end
    if type(price) ~= "string" then price = "" end
    config.price = price:match("^%s*(.-)%s*$") or ""
    self:RefreshUI()
end

function ns:Initialize()
    self:InitializeDatabase()
    if self.CreateMainFrame then
        self:CreateMainFrame()
    end
end
