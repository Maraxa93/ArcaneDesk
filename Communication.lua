local addonName, ns = ...
ns = ns or _G.MageServices or {}
_G.MageServices = ns

local PREFIX = "MAGESVC"
local TIMEOUT_SECONDS = 15
local CHANNEL_TEST_NAME = "MageServicesTest"

ns.Protocol = {
    prefix = PREFIX,
    version = 2,
    enabled = false,
}

local function Print(message)
    local line = "|cffd9b46aMage Services:|r " .. tostring(message)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(line)
    else
        print(line)
    end
end

local function NormalizePlayerName(name)
    if type(name) ~= "string" then return "" end
    name = name:match("^%s*(.-)%s*$") or ""
    name = name:match("^([^%-]+)") or name
    return string.lower(name)
end

local function GetSendFunction()
    if C_ChatInfo and type(C_ChatInfo.SendAddonMessage) == "function" then
        return C_ChatInfo.SendAddonMessage
    end
    if type(SendAddonMessage) == "function" then
        return SendAddonMessage
    end
    return nil
end

local function SendAddonMessage(chatType, target, message)
    if C_ChatInfo and type(C_ChatInfo.InChatMessagingLockdown) == "function"
        and C_ChatInfo.InChatMessagingLockdown() then
        return false, "Chat messaging is temporarily restricted by the game."
    end

    local send = GetSendFunction()
    if not send then
        return false, "This client does not expose the addon-message API."
    end

    local ok, result = pcall(send, PREFIX, message, chatType, target)
    if not ok then
        return false, tostring(result)
    end

    local successCode = Enum and Enum.SendAddonMessageResult
        and Enum.SendAddonMessageResult.Success or 0
    if result ~= nil and result ~= true and result ~= successCode then
        local resultNames = {
            [1] = "Invalid prefix",
            [2] = "Invalid message",
            [3] = "Addon-message throttle",
            [4] = "Invalid chat type",
            [5] = "Not in a group",
            [6] = "A target is required",
            [7] = "Invalid channel",
            [8] = "Channel throttle",
            [9] = "General communication error",
            [10] = "Not in a guild",
            [11] = "Addon-message lockdown",
            [12] = "Target is offline",
        }
        return false, resultNames[result] or ("SendAddonMessage returned code " .. tostring(result))
    end

    return true
end

local function SendWhisper(target, message)
    return SendAddonMessage("WHISPER", target, message)
end

local function GetChannelTestID()
    if type(GetChannelName) ~= "function" then return nil end
    local channelID = tonumber(GetChannelName(CHANNEL_TEST_NAME))
    if channelID and channelID > 0 then return channelID end
    return nil
end

local function SafeField(value, limit)
    value = tostring(value or "")
    value = value:gsub("[|;]", "/"):gsub("[\r\n]", " ")
    value = value:gsub("%s+", " "):match("^%s*(.-)%s*$") or ""
    limit = tonumber(limit) or 40
    if #value > limit then value = value:sub(1, limit) end
    return value
end

local function BuildProviderSummary(token)
    local profile = ns:GetProfile()
    local provider = profile.provider or {}
    local status = provider.status or (provider.enabled and "available" or "offline")
    if status == "offline" then return nil end

    local characterName = type(UnitName) == "function" and UnitName("player") or "Mage"
    local displayName = SafeField(provider.displayName ~= "" and provider.displayName or characterName, 28)
    local note = SafeField(provider.note, 32)

    local professionParts = {}
    for _, profession in ipairs((ns.ProfessionScan and ns.ProfessionScan.professions) or {}) do
        if profession.isLearned == true then
            local label = SafeField(profession.name, 18)
            if profession.skillLoaded then
                label = label .. " " .. tostring(tonumber(profession.skillLevel) or 0)
            end
            professionParts[#professionParts + 1] = label
        end
    end
    local professions = SafeField(table.concat(professionParts, ", "), 42)

    local offerEntries = {}
    local seenOffers = {}
    local function AddOffer(label, price)
        label = SafeField(label, 24)
        price = SafeField(price ~= "" and price or "Quote", 10)
        if label == "" then return end

        local key = string.lower(label)
        if seenOffers[key] then return end
        seenOffers[key] = true
        offerEntries[#offerEntries + 1] = label .. ":" .. price
    end

    local function JoinOffers(limit)
        local parts = {}
        local length = 0
        limit = tonumber(limit) or 84
        for _, entry in ipairs(offerEntries) do
            local extra = #entry + (#parts > 0 and 2 or 0)
            if length + extra <= limit then
                parts[#parts + 1] = entry
                length = length + extra
            end
        end
        return table.concat(parts, ", ")
    end

    -- Prefer specific catalogue entries over their broad parent-service toggle.
    -- Multiple enabled ranks/destinations are represented by one concise category count.
    local categoryOrder = { "food", "water", "portals" }
    local categoryLabels = { food = "Food", water = "Water", portals = "Portals" }
    local categoryCounts = {}
    local categoryFirstOffers = {}
    for _, category in ipairs(categoryOrder) do
        local definitions = ns.Catalogs and ns.Catalogs[category] or {}
        local settings = profile.catalog and profile.catalog[category] or {}
        local count = 0
        for _, item in ipairs(definitions) do
            local config = settings[item.key]
            if config and config.enabled then
                count = count + 1
                if not categoryFirstOffers[category] then
                    categoryFirstOffers[category] = { name = item.name, price = config.price or "" }
                end
            end
        end
        categoryCounts[category] = count
    end

    local foodWaterCount = (categoryCounts.food or 0) + (categoryCounts.water or 0)
    local foodWaterService = profile.services and profile.services.foodWater
    if foodWaterCount == 0 then
        if foodWaterService and foodWaterService.enabled then
            AddOffer("Food & Water", foodWaterService.price or "")
        end
    else
        for _, category in ipairs({ "food", "water" }) do
            local count = categoryCounts[category] or 0
            if count == 1 then
                local item = categoryFirstOffers[category]
                AddOffer(item.name, item.price)
            elseif count > 1 then
                AddOffer(categoryLabels[category] .. " x" .. tostring(count), "")
            end
        end
    end

    local portalService = profile.services and profile.services.portals
    if (categoryCounts.portals or 0) == 0 then
        if portalService and portalService.enabled then
            AddOffer("Portals", portalService.price or "")
        end
    elseif categoryCounts.portals == 1 then
        local item = categoryFirstOffers.portals
        AddOffer(item.name, item.price)
    else
        AddOffer("Portals x" .. tostring(categoryCounts.portals), "")
    end

    -- Preserve additional non-catalogue service categories, if the addon adds them later.
    for _, serviceID in ipairs(ns.ServiceOrder or {}) do
        if serviceID ~= "foodWater" and serviceID ~= "portals" then
            local setting = profile.services and profile.services[serviceID]
            local service = ns.Services and ns.Services[serviceID]
            if setting and setting.enabled and service then
                AddOffer(service.name, setting.price or "")
            end
        end
    end

    local enchantingProfessionConfig
    local otherProfessionOffers = {}
    for _, profession in ipairs((ns.ProfessionScan and ns.ProfessionScan.professions) or {}) do
        if profession.isLearned == true then
            local professionKey = tostring(profession.key or "")
            local professionName = tostring(profession.name or "")
            local config = profile.professionServices
                and profile.professionServices[professionKey]
            local isEnchanting = professionKey == "333"
                or string.lower(professionName) == "enchanting"

            if isEnchanting then
                enchantingProfessionConfig = config
            elseif config and config.enabled then
                otherProfessionOffers[#otherProfessionOffers + 1] = {
                    name = professionName,
                    price = config.price or "",
                }
            end
        end
    end

    -- Enchanting is a core Mage service. Add it before secondary professions so
    -- it is not silently pushed out when the discovery payload has limited room.
    local enchantCount = 0
    for _, config in pairs(profile.enchantingOffers or {}) do
        if type(config) == "table" and config.enabled then
            enchantCount = enchantCount + 1
        end
    end
    if enchantCount > 0 then
        AddOffer("Enchanting x" .. tostring(enchantCount),
            enchantingProfessionConfig and enchantingProfessionConfig.price or "")
    elseif enchantingProfessionConfig and enchantingProfessionConfig.enabled then
        AddOffer("Enchanting", enchantingProfessionConfig.price or "")
    end

    for _, offer in ipairs(otherProfessionOffers) do
        AddOffer(offer.name, offer.price)
    end

    -- Reserve as much of the 250-byte message as possible for offers, up to
    -- 110 bytes. The previous fixed 84-byte limit hid valid offers such as Enchanting.
    local header = table.concat({
        "M", tostring(token), status, displayName, note, professions,
    }, "|")
    local offerBudget = math.max(0, math.min(110, 250 - #header - 1))
    local offers = SafeField(JoinOffers(offerBudget), offerBudget)
    if offers == "" then offers = "No active offers" end
    local packet = header .. "|" .. offers

    -- Defensive fallback if a future field expansion unexpectedly exceeds the cap.
    if #packet > 250 then
        note = SafeField(note, 20)
        professions = SafeField(professions, 30)
        header = table.concat({
            "M", tostring(token), status, displayName, note, professions,
        }, "|")
        offerBudget = math.max(0, 250 - #header - 1)
        offers = SafeField(JoinOffers(offerBudget), offerBudget)
        if offers == "" then offers = "No active offers" end
        packet = header .. "|" .. offers
    end
    return packet
end
local function NewDiscoveryToken()
    return tostring(math.floor((GetTime and GetTime() or 0) * 1000))
        .. tostring(math.random(1000, 9999))
end

local function NewOrderID()
    return tostring(math.floor((GetTime and GetTime() or 0) * 1000))
        .. tostring(math.random(100000, 999999))
end

local function FindRemoteOrder(remoteID, peer, role)
    for _, order in ipairs(ns:GetOrders()) do
        if order.remote == true
            and tostring(order.remoteID) == tostring(remoteID)
            and string.lower(tostring(order.peer or "")) == string.lower((tostring(peer or ""):match("^([^%-]+)") or tostring(peer or "")))
            and (not role or order.role == role) then
            return order
        end
    end
    return nil
end

local function CurrentProviderStatus()
    local provider = ns:GetProfile().provider or {}
    local status = provider.status or (provider.enabled and "available" or "offline")
    if status ~= "available" and status ~= "busy" then status = "offline" end
    return status
end

function ns:SendOrderStatus(target, remoteID, status)
    if status ~= "accepted" and status ~= "declined"
        and status ~= "completed" and status ~= "cancelled" then
        return false, "Invalid order status."
    end
    target = type(target) == "string" and target or ""
    remoteID = tostring(remoteID or "")
    if target == "" or not remoteID:match("^[%w%-]+$") then
        return false, "Missing recipient or order ID."
    end
    return SendWhisper(target, "O|S|" .. remoteID .. "|" .. status)
end

function ns:SendOnlineOrder(target, service, request, price)
    if not self.Protocol or not self.Protocol.enabled then
        return false, "Communication is not initialized."
    end

    target = type(target) == "string" and (target:match("^%s*(.-)%s*$") or "") or ""
    service = SafeField(service, 38)
    request = SafeField(request, 108)
    price = SafeField(price, 18)
    if target == "" then return false, "Enter the provider's character name." end
    if service == "" then return false, "Enter the requested service." end
    if request == "" then return false, "Enter the order details." end
    if NormalizePlayerName(target) == NormalizePlayerName(type(UnitName) == "function" and UnitName("player") or "") then
        return false, "You cannot send an online order to your own character."
    end

    local remoteID = NewOrderID()
    local packet = table.concat({ "O", "N", remoteID, service, request, price }, "|")
    if #packet > 245 then
        request = SafeField(request, math.max(24, 108 - (#packet - 245)))
        packet = table.concat({ "O", "N", remoteID, service, request, price }, "|")
    end
    if #packet > 250 then return false, "Order details are too long. Shorten the request." end

    local ok, order, inserted = self:AddRemoteOrder({
        remoteID = remoteID,
        peer = NormalizePlayerName(target),
        peerTarget = target,
        peerDisplay = target,
        role = "buyer",
        buyer = type(UnitName) == "function" and UnitName("player") or "Customer",
        service = service,
        request = request,
        price = price,
    })
    if not ok then return false, order end

    local sent, reason = SendWhisper(target, packet)
    if not sent then
        if inserted then
            local orders = self:GetOrders()
            for index = #orders, 1, -1 do
                if orders[index] == order then table.remove(orders, index) break end
            end
        end
        if self.RefreshUI then self:RefreshUI() end
        return false, reason
    end

    Print("Online order " .. remoteID .. " sent to " .. target .. ".")
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(20, function()
            local pending = FindRemoteOrder(remoteID, target, "buyer")
            if pending and pending.delivery == "sending" then
                pending.delivery = "unconfirmed"
                if ns.RefreshUI then ns:RefreshUI() end
            end
        end)
    end
    if self.RefreshUI then self:RefreshUI() end
    return true, remoteID
end

function ns:InitializeCommunication()
    if self.communicationFrame then return end

    local register
    if C_ChatInfo and type(C_ChatInfo.RegisterAddonMessagePrefix) == "function" then
        register = C_ChatInfo.RegisterAddonMessagePrefix
    elseif type(RegisterAddonMessagePrefix) == "function" then
        register = RegisterAddonMessagePrefix
    end

    if not register then
        Print("Addon-message registration API is unavailable.")
        return
    end

    local ok, registered = pcall(register, PREFIX)
    if not ok or registered == false then
        Print("Could not register communication prefix " .. PREFIX .. ".")
        return
    end

    local frame = CreateFrame("Frame")
    frame:RegisterEvent("CHAT_MSG_ADDON")
    frame:SetScript("OnEvent", function(_, event, prefix, message, channel, sender)
        if event ~= "CHAT_MSG_ADDON" or prefix ~= PREFIX then return end
        if type(message) ~= "string" or type(sender) ~= "string" or #message > 250 then return end

        local senderName = NormalizePlayerName(sender)
        if senderName == "" then return end
        local localName = NormalizePlayerName(type(UnitName) == "function" and UnitName("player") or "")
        if senderName == localName then return end

        -- Custom-channel discovery diagnostic. Keep this isolated from the
        -- production whisper/group/guild protocol until the Forever channel
        -- transport has been verified on live clients.
        if channel == "CHANNEL" then
            local queryToken = message:match("^C|Q|([%w%-]+)$")
            if queryToken then
                local channelID = GetChannelTestID()
                if channelID then
                    local sent, reason = SendAddonMessage("CHANNEL", channelID, "C|P|" .. queryToken)
                    if sent then
                        Print("Custom-channel test ping received from " .. sender .. "; reply sent.")
                    else
                        Print("Could not reply through the custom channel: " .. tostring(reason))
                    end
                else
                    Print("Received a custom-channel test ping, but the test channel is no longer joined.")
                end
                return
            end

            local responseToken = message:match("^C|P|([%w%-]+)$")
            if responseToken then
                local pending = ns.pendingChannelTests and ns.pendingChannelTests[responseToken]
                if pending and not pending.replies[senderName] then
                    pending.replies[senderName] = sender
                    pending.responseCount = (pending.responseCount or 0) + 1
                    Print("|cff55dd88CHANNEL TEST SUCCESS:|r reply received from " .. sender .. ".")
                end
                return
            end
            return
        end

        local command, token = message:match("^([PA])|([%w%-]+)$")
        if command == "P" then
            if channel ~= "WHISPER" then return end
            Print(sender .. " sent a communication test. Sending reply...")
            local sent, reason = SendWhisper(senderName, "A|" .. token)
            if sent then
                Print("Test reply sent to " .. senderName .. ".")
            else
                Print("Could not reply to " .. senderName .. ": " .. tostring(reason))
            end
            return
        elseif command == "A" then
            if channel ~= "WHISPER" then return end
            local pending = ns.pendingCommunicationTests and ns.pendingCommunicationTests[senderName]
            if pending and pending.token == token then
                ns.pendingCommunicationTests[senderName] = nil
                Print("|cff55dd88SUCCESS:|r two-way communication with " .. sender .. " works.")
            else
                Print("Received a test reply from " .. sender .. ", but there is no matching pending test.")
            end
            return
        end

        local discoveryToken = message:match("^D|([%w%-]+)$")
        if discoveryToken then
            local response = BuildProviderSummary(discoveryToken)
            if response then
                local sent, reason = SendWhisper(senderName, response)
                if sent then
                    Print("Discovery request from " .. sender .. " answered.")
                else
                    Print("Could not answer discovery request from " .. sender .. ": " .. tostring(reason))
                end
            end
            return
        end

        local responseToken, status, displayName, note, professions, offers =
            message:match("^M|([%w%-]+)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)$")
        if responseToken then
            local pending = ns.pendingProviderDiscovery
                and ns.pendingProviderDiscovery[responseToken]
            if not pending or channel ~= "WHISPER" then return end

            if type(ns.discoveredProviders) ~= "table" then ns.discoveredProviders = {} end
            ns.discoveredProviders[senderName] = {
                player = sender,
                displayName = displayName,
                status = status == "busy" and "busy" or "available",
                note = note,
                professions = professions,
                offers = offers,
                lastSeen = GetTime and GetTime() or 0,
                scanChannel = pending.channel,
            }
            pending.responses = (pending.responses or 0) + 1
            Print("|cff55dd88Provider found:|r " .. displayName .. " (" .. sender .. ").")
            if ns.RefreshProviderDiscoveryUI then ns:RefreshProviderDiscoveryUI() end
            return
        end

        local orderRemoteID, service, request, price = message:match(
            "^O|N|([%w%-]+)|([^|]*)|([^|]*)|([^|]*)$")
        if orderRemoteID then
            if channel ~= "WHISPER" then return end
            service = SafeField(service, 38)
            request = SafeField(request, 108)
            price = SafeField(price, 18)
            if service == "" or request == "" then
                SendWhisper(senderName, "O|R|" .. orderRemoteID .. "|rejected")
                return
            end
            local providerStatus = CurrentProviderStatus()
            if providerStatus == "offline" then
                SendWhisper(senderName, "O|R|" .. orderRemoteID .. "|unavailable")
                return
            end

            local added, order, inserted = ns:AddRemoteOrder({
                remoteID = orderRemoteID,
                peer = senderName,
                peerTarget = sender,
                peerDisplay = sender,
                role = "provider",
                buyer = sender,
                service = service,
                request = request,
                price = price,
            })
            if not added then
                SendWhisper(senderName, "O|R|" .. orderRemoteID .. "|rejected")
                Print("Could not store order from " .. sender .. ": " .. tostring(order))
                return
            end

            SendWhisper(senderName, "O|R|" .. orderRemoteID .. "|received")
            if inserted then
                Print("|cffd9b46aNew online order:|r " .. service .. " from " .. sender .. ".")
                if ns.ShowIncomingOrderNotification then
                    ns:ShowIncomingOrderNotification(order)
                end
            else
                Print("Duplicate online order received from " .. sender .. "; existing entry retained.")
            end
            return
        end

        local ackID, ackStatus = message:match("^O|R|([%w%-]+)|([%a]+)$")
        if ackID then
            if channel ~= "WHISPER" then return end
            if ackStatus ~= "received" and ackStatus ~= "unavailable"
                and ackStatus ~= "rejected" then
                return
            end
            local order = FindRemoteOrder(ackID, senderName, "buyer")
            if order then
                order.delivery = ackStatus
                local previousStatus = order.status
                local notificationDetail
                if ackStatus == "received" then
                    Print("Provider " .. sender .. " received order " .. ackID .. ".")
                elseif ackStatus == "unavailable" then
                    order.status = "declined"
                    notificationDetail = "The provider is currently unavailable."
                    Print(sender .. " is not accepting orders right now.")
                elseif ackStatus == "rejected" then
                    order.status = "declined"
                    notificationDetail = "The provider could not store your request."
                    Print(sender .. " could not store your order.")
                end
                if order.status == "declined" and previousStatus ~= "declined"
                    and ns.ShowOrderStatusNotification then
                    ns:ShowOrderStatusNotification(order, "declined", notificationDetail)
                end
                if ns.RefreshUI then ns:RefreshUI() end
            end
            return
        end

        local statusID, newStatus = message:match("^O|S|([%w%-]+)|([%a]+)$")
        if statusID then
            if channel ~= "WHISPER" then return end
            local applied, orderOrReason = ns:ApplyRemoteOrderStatus(senderName, statusID, newStatus)
            if applied then
                Print("Order " .. statusID .. " is now " .. string.upper(newStatus) .. ".")
                if orderOrReason and orderOrReason.role == "buyer"
                    and ns.ShowOrderStatusNotification then
                    ns:ShowOrderStatusNotification(orderOrReason, newStatus)
                end
            else
                Print("Ignored order update from " .. sender .. ": " .. tostring(orderOrReason))
            end
            return
        end

        local heartbeatToken = message:match("^H|Q|([%w%-]+)$")
        if heartbeatToken then
            if channel ~= "WHISPER" then return end
            local profile = ns:GetProfile()
            local provider = profile.provider or {}
            local displayName = SafeField(provider.displayName ~= "" and provider.displayName
                or (type(UnitName) == "function" and UnitName("player") or "Mage"), 28)
            local status = CurrentProviderStatus()
            SendWhisper(senderName, "H|P|" .. heartbeatToken .. "|" .. status .. "|" .. displayName)
            return
        end

        local pongToken, pongStatus, pongName = message:match(
            "^H|P|([%w%-]+)|([^|]*)|([^|]*)$")
        if pongToken then
            if channel ~= "WHISPER" then return end
            local provider = ns.discoveredProviders and ns.discoveredProviders[senderName]
            local pending = provider and provider.heartbeatPending
            if provider and pending and pending.token == pongToken then
                provider.heartbeatPending = nil
                provider.lastSeen = GetTime and GetTime() or 0
                provider.status = pongStatus == "busy" and "busy"
                    or pongStatus == "available" and "available" or "offline"
                if pongName ~= "" then provider.displayName = pongName end
                provider.heartbeatState = "live"
                if ns.RefreshProviderDiscoveryUI then ns:RefreshProviderDiscoveryUI() end
            end
            return
        end
    end)

    self.communicationFrame = frame
    self.pendingCommunicationTests = {}
    self.pendingProviderDiscovery = {}
    self.discoveredProviders = {}
    self.Protocol.enabled = true
    Print("Communication protocol ready (prefix " .. PREFIX .. ").")

    local function HeartbeatTick()
        if not ns.Protocol or not ns.Protocol.enabled then return end
        local now = GetTime and GetTime() or 0
        local changed = false
        for key, provider in pairs(ns.discoveredProviders or {}) do
            local pending = provider.heartbeatPending
            if pending and now - (tonumber(pending.sentAt) or now) > 12 then
                provider.heartbeatPending = nil
                if now - (tonumber(provider.lastSeen) or 0) > 45 then
                    if provider.status ~= "offline" then
                        provider.status = "offline"
                        provider.heartbeatState = "no response"
                        changed = true
                    end
                end
            end

            if not provider.heartbeatPending
                and now - (tonumber(provider.lastHeartbeatPing) or 0) >= 20 then
                local heartbeatToken = NewDiscoveryToken()
                local sent, sendReason = SendWhisper(provider.player, "H|Q|" .. heartbeatToken)
                provider.lastHeartbeatPing = now
                if sent then
                    provider.heartbeatPending = { token = heartbeatToken, sentAt = now }
                elseif sendReason == "Target is offline" then
                    if provider.status ~= "offline" then
                        provider.status = "offline"
                        provider.heartbeatState = "unreachable"
                        changed = true
                    end
                else
                    provider.heartbeatState = "retrying"
                end
            end
        end
        if changed and ns.RefreshProviderDiscoveryUI then ns:RefreshProviderDiscoveryUI() end
        if C_Timer and type(C_Timer.After) == "function" then
            C_Timer.After(15, HeartbeatTick)
        end
    end

    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(15, HeartbeatTick)
    end
end

function ns:StartProviderDiscovery(chatType, target)
    if not self.Protocol or not self.Protocol.enabled then
        Print("Communication is not initialized. Try /reload.")
        return false
    end

    chatType = tostring(chatType or ""):upper()
    if chatType ~= "PARTY" and chatType ~= "RAID"
        and chatType ~= "GUILD" and chatType ~= "INSTANCE_CHAT"
        and chatType ~= "WHISPER" then
        return false, "Choose Party, Raid, Guild, Instance or a direct Whisper scan."
    end

    if chatType == "WHISPER" then
        target = type(target) == "string" and target:match("^%s*(.-)%s*$") or ""
        if target == "" then
            Print("Enter a character name for a direct provider scan.")
            return false
        end
    else
        target = nil
    end

    local token = NewDiscoveryToken()
    self.pendingProviderDiscovery[token] = {
        channel = chatType,
        startedAt = GetTime and GetTime() or 0,
        responses = 0,
    }
    self.discoveredProviders = {}

    local sent, reason = SendAddonMessage(chatType, target, "D|" .. token)
    if not sent then
        self.pendingProviderDiscovery[token] = nil
        Print("Provider scan failed: " .. tostring(reason))
        if self.RefreshProviderDiscoveryUI then self:RefreshProviderDiscoveryUI() end
        return false, reason
    end

    local label = chatType == "WHISPER" and ("Whisper to " .. target) or chatType
    self.discoveryStatus = "Scanning " .. label .. " for Mage Services providers..."
    Print("Provider scan sent through " .. label .. ". Listening for responses for 10 seconds.")
    if self.RefreshProviderDiscoveryUI then self:RefreshProviderDiscoveryUI() end

    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(10, function()
            local pending = self.pendingProviderDiscovery
                and self.pendingProviderDiscovery[token]
            if pending then
                self.pendingProviderDiscovery[token] = nil
                local count = pending.responses or 0
                self.discoveryStatus = count > 0
                    and (tostring(count) .. " provider(s) found via " .. label .. ".")
                    or ("Scan finished. No Mage Services providers answered via " .. label .. ".")
                if self.RefreshProviderDiscoveryUI then self:RefreshProviderDiscoveryUI() end
            end
        end)
    end
    return true
end

function ns:ClearDiscoveredProviders()
    self.discoveredProviders = {}
    self.pendingProviderDiscovery = {}
    self.discoveryStatus = "Provider list cleared."
    if self.RefreshProviderDiscoveryUI then self:RefreshProviderDiscoveryUI() end
end

function ns:TestCommunication(target)
    if not self.Protocol or not self.Protocol.enabled then
        Print("Communication is not initialized. Try /reload and repeat the command.")
        return
    end

    target = type(target) == "string" and (target:match("^%s*(.-)%s*$") or "") or ""
    if target == "" then
        Print("Usage: /msvc test CharacterName")
        return
    end

    local targetKey = NormalizePlayerName(target)
    if targetKey == "" then
        Print("Enter the other player's character name.")
        return
    end

    local token = tostring(math.floor((GetTime and GetTime() or 0) * 1000))
        .. tostring(math.random(1000, 9999))
    self.pendingCommunicationTests[targetKey] = {
        token = token,
        target = target,
    }

    local sent, reason = SendWhisper(target, "P|" .. token)
    if not sent then
        self.pendingCommunicationTests[targetKey] = nil
        Print("Could not send test to " .. target .. ": " .. tostring(reason))
        return
    end

    Print("Test sent to " .. target .. ". Waiting up to " .. TIMEOUT_SECONDS .. " seconds for a reply...")
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(TIMEOUT_SECONDS, function()
            local pending = ns.pendingCommunicationTests
                and ns.pendingCommunicationTests[targetKey]
            if pending and pending.token == token then
                ns.pendingCommunicationTests[targetKey] = nil
                Print("|cffffbb55No reply received from " .. target .. ".|r Check that they have Mage Services enabled and are online.")
            end
        end)
    end
end

function ns:TestChannelCommunication()
    if not self.Protocol or not self.Protocol.enabled then
        Print("Communication is not initialized. Try /reload and repeat the command.")
        return
    end
    if type(GetChannelName) ~= "function" then
        Print("This client does not expose GetChannelName; custom-channel testing is unavailable.")
        return
    end

    local channelID = GetChannelTestID()
    if not channelID then
        local join = type(JoinTemporaryChannel) == "function" and JoinTemporaryChannel
            or (type(JoinChannelByName) == "function" and JoinChannelByName or nil)
        if not join then
            Print("This client does not expose a supported custom-channel join function.")
            return
        end

        local joined, joinType, joinName = pcall(join, CHANNEL_TEST_NAME)
        if not joined then
            Print("Could not join " .. CHANNEL_TEST_NAME .. ": " .. tostring(joinType))
            return
        end
        Print("Joining temporary test channel " .. CHANNEL_TEST_NAME .. "...")
    end

    self.pendingChannelTests = self.pendingChannelTests or {}
    local attempts = 0

    local function SendProbe()
        attempts = attempts + 1
        local currentChannelID = GetChannelTestID()
        if not currentChannelID then
            if attempts < 6 and C_Timer and type(C_Timer.After) == "function" then
                C_Timer.After(1, SendProbe)
            else
                Print("Could not confirm membership in " .. CHANNEL_TEST_NAME .. ". Check whether custom channels are available on this client.")
            end
            return
        end

        local token = NewDiscoveryToken()
        self.pendingChannelTests[token] = {
            replies = {},
            responseCount = 0,
            startedAt = GetTime and GetTime() or 0,
        }

        local sent, reason = SendAddonMessage("CHANNEL", currentChannelID, "C|Q|" .. token)
        if not sent then
            self.pendingChannelTests[token] = nil
            Print("Custom-channel send failed: " .. tostring(reason))
            return
        end

        Print("Custom-channel test broadcast sent. Other Mage Services users in the same channel will reply automatically.")
        if C_Timer and type(C_Timer.After) == "function" then
            C_Timer.After(TIMEOUT_SECONDS, function()
                local pending = ns.pendingChannelTests and ns.pendingChannelTests[token]
                if not pending then return end
                ns.pendingChannelTests[token] = nil
                if (pending.responseCount or 0) > 0 then
                    Print("|cff55dd88CUSTOM CHANNEL WORKS:|r received " .. tostring(pending.responseCount)
                        .. " reply/replies from other Mage Services client(s).")
                else
                    Print("|cffffbb55No custom-channel replies received.|r The send call was accepted, but delivery to another client was not confirmed.")
                end
            end)
        end
    end

    if channelID then
        SendProbe()
    elseif C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(2, SendProbe)
    else
        SendProbe()
    end
end
