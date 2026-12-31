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
    if type(provider.enabled) ~= "boolean" then provider.enabled = oldProviderEnabled end
    if provider.status ~= "available" and provider.status ~= "busy" and provider.status ~= "offline" then
        provider.status = provider.enabled and "available" or "offline"
    end
    provider.enabled = provider.status ~= "offline"
    if type(provider.displayName) ~= "string" then provider.displayName = "" end
    if type(provider.note) ~= "string" then provider.note = "" end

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
            services[serviceId] = { enabled = oldValue == true, price = "" }
        end
    end
    profile.services = services

    -- Preserve existing item offers and prices when the catalogue expands.
    local oldCatalog = EnsureTable(profile, "catalog")
    local catalog = {}
    for category, definitions in pairs(self.Catalogs or {}) do
        local oldCategory = type(oldCatalog[category]) == "table" and oldCatalog[category] or {}
        local categorySettings = {}
        for _, item in ipairs(definitions) do
            local oldItem = oldCategory[item.key]
            if type(oldItem) == "table" then
                categorySettings[item.key] = {
                    enabled = oldItem.enabled == true,
                    price = type(oldItem.price) == "string" and oldItem.price or "",
                }
            else
                categorySettings[item.key] = { enabled = false, price = "" }
            end
        end
        catalog[category] = categorySettings
    end
    profile.catalog = catalog

    EnsureTable(profile, "enchantingOffers")
    EnsureTable(profile, "settings")
end

function ns:GetProfile()
    if type(MageServicesDB) ~= "table" or type(MageServicesDB.profile) ~= "table" then
        self:InitializeDatabase()
    end
    return MageServicesDB.profile
end

function ns:SetProviderStatus(status)
    if status ~= "available" and status ~= "busy" and status ~= "offline" then
        return false
    end

    local provider = self:GetProfile().provider
    provider.status = status
    provider.enabled = status ~= "offline"
    self:RefreshUI()
    return true
end

function ns:SetProviderEnabled(enabled)
    return self:SetProviderStatus(enabled == true and "available" or "offline")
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

function ns:SetCatalogItemEnabled(category, itemKey, enabled)
    local profile = self:GetProfile()
    local group = profile.catalog[category]
    local config = group and group[itemKey]
    if not config then return end
    config.enabled = enabled == true

    if enabled then
        local parentService = (category == "food" or category == "water") and "foodWater"
            or (category == "portals" and "portals" or nil)
        if parentService and profile.services[parentService] then
            profile.services[parentService].enabled = true
        end
    end
    self:RefreshUI()
end

function ns:SetCatalogItemPrice(category, itemKey, price)
    local group = self:GetProfile().catalog[category]
    local config = group and group[itemKey]
    if not config then return end
    if type(price) ~= "string" then price = "" end
    config.price = price:match("^%s*(.-)%s*$") or ""
    self:RefreshUI()
end

function ns:GetEnchantingOffer(recipeKey)
    local offers = self:GetProfile().enchantingOffers
    local key = tostring(recipeKey)
    if type(offers[key]) ~= "table" then
        offers[key] = { enabled = false, price = "" }
    end
    return offers[key]
end

function ns:SetEnchantingOfferEnabled(recipeKey, enabled)
    self:GetEnchantingOffer(recipeKey).enabled = enabled == true
    self:RefreshUI()
end

function ns:SetEnchantingOfferPrice(recipeKey, price)
    if type(price) ~= "string" then price = "" end
    self:GetEnchantingOffer(recipeKey).price = price:match("^%s*(.-)%s*$") or ""
    self:RefreshUI()
end

function ns:Initialize()
    self:InitializeDatabase()
    if self.InitializeCommunication then self:InitializeCommunication() end
    if self.CreateMainFrame then self:CreateMainFrame() end
end
