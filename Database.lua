local addonName, ns = ...
ns = ns or _G.MageServices or {}
_G.MageServices = ns

local function EnsureTable(parent, key)
    if type(parent[key]) ~= "table" then
        parent[key] = {}
    end
    return parent[key]
end

local function NormalizeOrderPlayer(name)
    name = tostring(name or ""):match("^%s*(.-)%s*$") or ""
    name = name:match("^([^%-]+)") or name
    return string.lower(name)
end

local function ParseGoldReceived(value)
    if type(value) ~= "string" and type(value) ~= "number" then return nil end
    value = tostring(value):match("^%s*(.-)%s*$") or ""
    local whole, fraction = value:match("^(%d+)%.?(%d*)$")
    if not whole or #fraction > 2 then return nil end

    local gold = tonumber(whole)
    if not gold then return nil end
    if fraction == "" then
        fraction = "00"
    elseif #fraction == 1 then
        fraction = fraction .. "0"
    end

    local hundredths = (gold * 100) + (tonumber(fraction) or 0)
    if hundredths < 0 or hundredths > 2147483647 then return nil end
    return math.floor(hundredths)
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
    local professionServices = EnsureTable(profile, "professionServices")
    local legacyEnchanting = oldServices.enchanting
    if legacyEnchanting ~= nil then
        local existing = professionServices["333"]
        if type(existing) ~= "table" then
            local enabled = type(legacyEnchanting) == "table"
                and legacyEnchanting.enabled == true or legacyEnchanting == true
            local price = type(legacyEnchanting) == "table"
                and type(legacyEnchanting.price) == "string" and legacyEnchanting.price or ""
            professionServices["333"] = { enabled = enabled, price = price }
        elseif type(legacyEnchanting) == "table" then
            if existing.enabled ~= true and legacyEnchanting.enabled == true then
                existing.enabled = true
            end
            if (type(existing.price) ~= "string" or existing.price == "")
                and type(legacyEnchanting.price) == "string" then
                existing.price = legacyEnchanting.price
            end
        end
    end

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
    local orders = EnsureTable(profile, "orders")
    -- A reload cancels the in-memory acknowledgement timeout. A persisted
    -- "sending" state therefore cannot still be actively waiting for an ACK.
    for _, order in ipairs(orders) do
        if type(order) == "table" and order.remote == true
            and order.role == "buyer" and order.delivery == "sending" then
            order.delivery = "unconfirmed"
        end
    end
    EnsureTable(profile, "professionServices")
    EnsureTable(profile, "professionRecipeCache")
    EnsureTable(profile, "professionRecipeOffers")
end

function ns:GetOrders()
    local profile = self:GetProfile()
    if type(profile.orders) ~= "table" then
        profile.orders = {}
    end
    return profile.orders
end

function ns:CreateLocalOrder(buyer, service, request, price)
    local function Clean(value, limit)
        if type(value) ~= "string" then return "" end
        value = value:match("^%s*(.-)%s*$") or ""
        if #value > limit then value = value:sub(1, limit) end
        return value
    end

    buyer = Clean(buyer, 48)
    service = Clean(service, 64)
    request = Clean(request, 120)
    price = Clean(price, 24)

    if buyer == "" then return false, "Enter the customer's character name." end
    if service == "" then return false, "Enter the requested service." end
    if request == "" then return false, "Enter the order details." end

    local orders = self:GetOrders()
    if #orders >= 100 then
        return false, "The local order history is full. Remove older entries first."
    end

    local now = type(time) == "function" and time() or math.floor(GetTime and GetTime() or 0)
    local id = tostring(now) .. "-" .. tostring(math.random(1000, 9999))
    local used = true
    while used do
        used = false
        for _, order in ipairs(orders) do
            if tostring(order.id) == id then
                used = true
                id = id .. tostring(math.random(10, 99))
                break
            end
        end
    end

    table.insert(orders, {
        id = id,
        buyer = buyer,
        service = service,
        request = request,
        price = price,
        status = "pending",
        createdAt = now,
        source = "local",
    })

    if self.RefreshUI then self:RefreshUI() end
    return true, id
end

function ns:AddRemoteOrder(order)
    if type(order) ~= "table" or order.remoteID == nil or order.peer == nil then
        return false, "Invalid remote order."
    end

    local orders = self:GetOrders()
    local remoteID = tostring(order.remoteID)
    local peer = tostring(order.peer)
    local role = order.role == "provider" and "provider" or "buyer"

    for _, existing in ipairs(orders) do
        if existing.remote == true and tostring(existing.remoteID) == remoteID
            and NormalizeOrderPlayer(existing.peer) == NormalizeOrderPlayer(peer)
            and existing.role == role then
            return true, existing, false
        end
    end

    if #orders >= 100 then
        return false, "The local order history is full."
    end

    local now = type(time) == "function" and time() or math.floor(GetTime and GetTime() or 0)
    local internalID = (role == "provider" and "IN-" or "OUT-") .. remoteID
    local suffix = 1
    local used = true
    while used do
        used = false
        for _, existing in ipairs(orders) do
            if tostring(existing.id) == internalID then
                used = true
                suffix = suffix + 1
                internalID = (role == "provider" and "IN-" or "OUT-") .. remoteID .. "-" .. tostring(suffix)
                break
            end
        end
    end

    local record = {
        id = internalID,
        remoteID = remoteID,
        remote = true,
        role = role,
        peer = NormalizeOrderPlayer(peer),
        peerTarget = tostring(order.peerTarget or peer),
        peerDisplay = tostring(order.peerDisplay or peer),
        buyer = tostring(order.buyer or peer),
        service = tostring(order.service or "Service"),
        request = tostring(order.request or ""),
        price = tostring(order.price or ""),
        status = "pending",
        delivery = role == "buyer" and "sending" or "received",
        createdAt = now,
        source = "remote",
    }
    orders[#orders + 1] = record
    if self.RefreshUI then self:RefreshUI() end
    return true, record, true
end

function ns:ApplyRemoteOrderStatus(peer, remoteID, status)
    local allowed = {
        buyer = {
            pending = { accepted = true, declined = true, cancelled = true },
            accepted = { completed = true, cancelled = true },
        },
        provider = {
            pending = { cancelled = true },
            accepted = { cancelled = true },
        },
    }
    for _, order in ipairs(self:GetOrders()) do
        if order.remote == true and tostring(order.remoteID) == tostring(remoteID)
            and NormalizeOrderPlayer(order.peer) == NormalizeOrderPlayer(peer) then
            local role = order.role == "provider" and "provider" or "buyer"
            if not (allowed[role] and allowed[role][order.status]
                and allowed[role][order.status][status]) then
                return false, "Invalid remote order status transition."
            end
            order.status = status
            order.updatedAt = type(time) == "function" and time() or order.createdAt
            if self.RefreshUI then self:RefreshUI() end
            return true, order
        end
    end
    return false, "Matching remote order was not found."
end

function ns:SetOrderStatus(orderID, status)
    local allowed = {
        pending = { accepted = true, declined = true, cancelled = true },
        accepted = { completed = true, cancelled = true },
    }
    if status ~= "accepted" and status ~= "declined"
        and status ~= "completed" and status ~= "cancelled" then
        return false
    end

    for _, order in ipairs(self:GetOrders()) do
        if tostring(order.id) == tostring(orderID) then
            if not (allowed[order.status] and allowed[order.status][status]) then
                return false
            end

            if order.remote == true then
                local role = order.role == "provider" and "provider" or "buyer"
                local roleAllowed = role == "provider"
                    and ((order.status == "pending" and (status == "accepted" or status == "declined" or status == "cancelled"))
                        or (order.status == "accepted" and (status == "completed" or status == "cancelled")))
                    or role == "buyer"
                    and ((order.status == "pending" and status == "cancelled")
                        or (order.status == "accepted" and status == "cancelled"))
                if not roleAllowed then return false end
                if not self.SendOrderStatus then return false end
                local sent, reason = self:SendOrderStatus(order.peerTarget or order.peer, order.remoteID, status)
                if not sent then
                    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
                        DEFAULT_CHAT_FRAME:AddMessage("|cffff5555Mage Services:|r Could not sync order status: " .. tostring(reason))
                    end
                    return false
                end
            end

            order.status = status
            order.updatedAt = type(time) == "function" and time() or order.createdAt
            if self.RefreshUI then self:RefreshUI() end
            return true
        end
    end
    return false
end

function ns:SetOrderGoldReceived(orderID, goldValue)
    for _, order in ipairs(self:GetOrders()) do
        if tostring(order.id) == tostring(orderID) then
            if order.goldReceivedHundredths ~= nil then
                return false, "Gold received has already been recorded and cannot be changed."
            end

            local amount = ParseGoldReceived(goldValue)
            if amount == nil then
                return false, "Enter a valid amount in gold (for example 12 or 12.50). Use 0 if no gold was received."
            end

            local canReceiveGold = order.remote ~= true or order.role == "provider"
            if not canReceiveGold then
                return false, "Gold received can only be recorded on the provider's order."
            end
            if order.status ~= "accepted" and order.status ~= "completed" then
                return false, "Only accepted or completed orders can record gold received."
            end

            -- Completing a remote order must be synchronized before recording its receipt.
            if order.status == "accepted" then
                local completed = self:SetOrderStatus(order.id, "completed")
                if not completed then
                    return false, "Could not complete the order. The status was not changed."
                end
            end

            order.goldReceivedHundredths = amount
            order.goldReceivedUpdatedAt = type(time) == "function" and time() or order.updatedAt or order.createdAt
            if self.RefreshUI then self:RefreshUI() end
            return true, order
        end
    end
    return false, "Order was not found."
end

-- Returns the start of a reporting period. "week" means the rolling last
-- seven days; "month" means the current calendar month in the WoW client locale.
function ns:GetGoldReceivedPeriodStart(period, now)
    if period == nil or period == "all" then return nil end
    local clock = type(time) == "function" and time or (os and os.time)
    local dateParts = type(date) == "function" and date or (os and os.date)
    now = tonumber(now) or (type(clock) == "function" and clock()) or 0
    local parts = type(dateParts) == "function" and dateParts("*t", now) or nil
    if type(parts) ~= "table" then return nil end

    -- WoW's global time() does not accept a date table. Prefer os.time(table)
    -- where available; otherwise derive local midnight from the current date.
    local function timestampAtMidnight(day)
        local midnight = {
            year = parts.year, month = parts.month, day = day,
            hour = 0, min = 0, sec = 0,
        }
        if os and type(os.time) == "function" then
            return os.time(midnight)
        end
        return now - (parts.hour * 3600 + parts.min * 60 + parts.sec)
            - ((parts.day - day) * 24 * 60 * 60)
    end

    if period == "today" then
        return timestampAtMidnight(parts.day)
    elseif period == "week" then
        return now - (7 * 24 * 60 * 60)
    elseif period == "month" then
        return timestampAtMidnight(1)
    end
    return nil
end

function ns:GetGoldReceivedStats(period, now)
    local total, recordedOrders = 0, 0
    local startAt = self:GetGoldReceivedPeriodStart(period or "all", now)
    local clock = type(time) == "function" and time or (os and os.time)
    local currentTime = tonumber(now) or (type(clock) == "function" and clock()) or 0

    for _, order in ipairs(self:GetOrders()) do
        local providerSide = order.remote ~= true or order.role == "provider"
        local amount = tonumber(order.goldReceivedHundredths)
        local receivedAt = tonumber(order.goldReceivedUpdatedAt)
            or tonumber(order.updatedAt) or tonumber(order.createdAt)
        if providerSide and order.status == "completed"
            and amount and amount >= 0
            and (not startAt or (receivedAt and receivedAt >= startAt and receivedAt <= currentTime)) then
            total = total + math.floor(amount)
            recordedOrders = recordedOrders + 1
        end
    end
    return total, recordedOrders
end

function ns:GetTotalGoldReceived()
    return self:GetGoldReceivedStats("all")
end

function ns:GetProfessionServiceConfig(professionKey)
    local services = self:GetProfile().professionServices
    local key = tostring(professionKey or "")
    if key == "" then return nil end
    if type(services[key]) ~= "table" then
        services[key] = { enabled = false, price = "" }
    end
    return services[key]
end

function ns:SetProfessionServiceEnabled(professionKey, enabled)
    local config = self:GetProfessionServiceConfig(professionKey)
    if not config then return end
    config.enabled = enabled == true
    self:RefreshUI()
end

function ns:SetProfessionServicePrice(professionKey, price)
    local config = self:GetProfessionServiceConfig(professionKey)
    if not config then return end
    if type(price) ~= "string" then price = "" end
    config.price = price:match("^%s*(.-)%s*$") or ""
    self:RefreshUI()
end

function ns:GetProfessionRecipeOffer(professionKey, recipeKey)
    local allOffers = self:GetProfile().professionRecipeOffers
    local professionID = tostring(professionKey or "")
    local recipeID = tostring(recipeKey or "")
    if professionID == "" or recipeID == "" then return nil end
    if type(allOffers[professionID]) ~= "table" then
        allOffers[professionID] = {}
    end
    if type(allOffers[professionID][recipeID]) ~= "table" then
        allOffers[professionID][recipeID] = { enabled = false, price = "" }
    end
    return allOffers[professionID][recipeID]
end

function ns:SetProfessionRecipeOfferEnabled(professionKey, recipeKey, enabled)
    local config = self:GetProfessionRecipeOffer(professionKey, recipeKey)
    if not config then return end
    config.enabled = enabled == true
    if enabled then
        local professionService = self:GetProfessionServiceConfig(professionKey)
        if professionService then professionService.enabled = true end
    end
    self:RefreshUI()
end

function ns:SetProfessionRecipeOfferPrice(professionKey, recipeKey, price)
    local config = self:GetProfessionRecipeOffer(professionKey, recipeKey)
    if not config then return end
    if type(price) ~= "string" then price = "" end
    config.price = price:match("^%s*(.-)%s*$") or ""
    self:RefreshUI()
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
