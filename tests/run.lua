local passed = 0
local failed = 0

local function fail(message)
    error(message or "assertion failed", 2)
end

local function assertTrue(value, message)
    if not value then fail(message or "expected a truthy value") end
end

local function assertFalse(value, message)
    if value then fail(message or "expected a false value") end
end

local function assertEqual(actual, expected, message)
    if actual ~= expected then
        fail((message and (message .. ": ") or "")
            .. "expected " .. tostring(expected) .. ", got " .. tostring(actual))
    end
end

local function test(name, callback)
    local ok, err = pcall(callback)
    if ok then
        passed = passed + 1
        io.write("PASS  " .. name .. "\n")
    else
        failed = failed + 1
        io.write("FAIL  " .. name .. "\n      " .. tostring(err) .. "\n")
    end
end

local ns = {}
_G.MageServices = ns
dofile("Modules/FoodWater.lua")
dofile("Modules/Portals.lua")
dofile("Database.lua")

local function resetDatabase()
    MageServicesDB = nil
    ns:InitializeDatabase()
end

local function findOrder(remoteID, role)
    for _, order in ipairs(ns:GetOrders()) do
        if tostring(order.remoteID) == tostring(remoteID)
            and (not role or order.role == role) then
            return order
        end
    end
    return nil
end

test("local orders validate required fields and support valid status changes", function()
    resetDatabase()
    local ok = ns:CreateLocalOrder("", "Food", "Two stacks", "5g")
    assertFalse(ok, "empty buyer should be rejected")

    local created, orderID = ns:CreateLocalOrder("Customer", "Food", "Two stacks", "5g")
    assertTrue(created, "valid local order should be created")
    local order = ns:GetOrders()[1]
    assertEqual(order.id, orderID)
    assertEqual(order.status, "pending")
    assertEqual(order.source, "local")

    assertFalse(ns:SetOrderStatus(orderID, "completed"),
        "pending local order cannot jump directly to completed")
    assertTrue(ns:SetOrderStatus(orderID, "accepted"))
    assertTrue(ns:SetOrderStatus(orderID, "completed"))
    assertEqual(order.status, "completed")
end)

test("reload converts persisted outgoing sending orders to unconfirmed", function()
    MageServicesDB = {
        profile = {
            orders = {
                {
                    id = "OUT-stuck", remote = true, role = "buyer",
                    remoteID = "stuck", peer = "provider",
                    delivery = "sending", status = "pending", createdAt = 1,
                },
                {
                    id = "OUT-acked", remote = true, role = "buyer",
                    remoteID = "acked", peer = "provider",
                    delivery = "received", status = "pending", createdAt = 2,
                },
                {
                    id = "IN-provider", remote = true, role = "provider",
                    remoteID = "incoming", peer = "buyer",
                    delivery = "received", status = "pending", createdAt = 3,
                },
            },
        },
    }
    ns:InitializeDatabase()
    local orders = ns:GetOrders()
    assertEqual(orders[1].delivery, "unconfirmed",
        "an interrupted send must not remain stuck after reload")
    assertEqual(orders[2].delivery, "received",
        "confirmed delivery must be preserved")
    assertEqual(orders[3].delivery, "received",
        "incoming provider records must not be changed")
end)

test("remote order insertion is idempotent for the same peer, ID and role", function()
    resetDatabase()
    local ok, first, inserted = ns:AddRemoteOrder({
        remoteID = "remote-42", peer = "Buyer-RealmOne", role = "buyer",
        service = "Food", request = "Two stacks",
    })
    assertTrue(ok)
    assertTrue(inserted)
    assertEqual(first.status, "pending")

    local duplicateOK, duplicate, duplicateInserted = ns:AddRemoteOrder({
        remoteID = "remote-42", peer = "buyer-RealmTwo", role = "buyer",
        service = "Food", request = "Changed duplicate should not replace original",
    })
    assertTrue(duplicateOK)
    assertFalse(duplicateInserted)
    assertEqual(duplicate, first)
    assertEqual(#ns:GetOrders(), 1)
    assertEqual(first.request, "Two stacks")

    local otherRoleOK, _, otherRoleInserted = ns:AddRemoteOrder({
        remoteID = "remote-42", peer = "Buyer-ThirdRealm", role = "provider",
        service = "Food", request = "Separate role record",
    })
    assertTrue(otherRoleOK)
    assertTrue(otherRoleInserted)
    assertEqual(#ns:GetOrders(), 2)
end)

test("incoming remote status updates enforce role-aware transitions", function()
    resetDatabase()
    local buyerOK, buyerOrder = ns:AddRemoteOrder({
        remoteID = "buyer-1", peer = "Provider-Realm", role = "buyer",
    })
    assertTrue(buyerOK)

    assertFalse(ns:ApplyRemoteOrderStatus("Provider-Realm", "buyer-1", "completed"),
        "buyer-side order cannot complete before acceptance")
    local accepted = ns:ApplyRemoteOrderStatus("Provider-OtherRealm", "buyer-1", "accepted")
    assertTrue(accepted)
    assertEqual(buyerOrder.status, "accepted")
    assertTrue(ns:ApplyRemoteOrderStatus("Provider-Realm", "buyer-1", "completed"))
    assertEqual(buyerOrder.status, "completed")
    assertFalse(ns:ApplyRemoteOrderStatus("Provider-Realm", "buyer-1", "cancelled"),
        "completed order cannot be cancelled")

    local providerOK, providerOrder = ns:AddRemoteOrder({
        remoteID = "provider-1", peer = "Customer-Realm", role = "provider",
    })
    assertTrue(providerOK)
    assertFalse(ns:ApplyRemoteOrderStatus("Customer-Realm", "provider-1", "accepted"),
        "buyer cannot accept the provider's incoming order")
    assertTrue(ns:ApplyRemoteOrderStatus("Customer-Realm", "provider-1", "cancelled"))
    assertEqual(providerOrder.status, "cancelled")
end)

test("remote local actions sync before mutating order state", function()
    resetDatabase()
    local canSend = false
    local sentStatuses = {}
    ns.SendOrderStatus = function(_, target, remoteID, status)
        sentStatuses[#sentStatuses + 1] = {
            target = target, remoteID = remoteID, status = status,
        }
        if not canSend then return false, "simulated network failure" end
        return true
    end

    local ok, providerOrder = ns:AddRemoteOrder({
        remoteID = "provider-action", peer = "Customer", peerTarget = "Customer-Realm",
        role = "provider",
    })
    assertTrue(ok)
    assertFalse(ns:SetOrderStatus(providerOrder.id, "accepted"))
    assertEqual(providerOrder.status, "pending",
        "failed status send must not mutate local state")

    canSend = true
    assertTrue(ns:SetOrderStatus(providerOrder.id, "accepted"))
    assertEqual(providerOrder.status, "accepted")
    assertTrue(ns:SetOrderStatus(providerOrder.id, "completed"))
    assertEqual(providerOrder.status, "completed")
    assertEqual(sentStatuses[1].target, "Customer-Realm")
    assertEqual(sentStatuses[2].status, "accepted")
    assertEqual(sentStatuses[3].status, "completed")

    local buyerOK, buyerOrder = ns:AddRemoteOrder({
        remoteID = "buyer-action", peer = "Provider", role = "buyer",
    })
    assertTrue(buyerOK)
    assertFalse(ns:SetOrderStatus(buyerOrder.id, "accepted"),
        "buyer cannot accept their own outgoing order")
    assertTrue(ns:SetOrderStatus(buyerOrder.id, "cancelled"))
    assertEqual(buyerOrder.status, "cancelled")
end)

local messages = {}
local sendShouldFail = false
local communicationFrame
_G.GetTime = function() return 42.25 end
_G.time = function() return 1700000000 end
_G.UnitName = function() return "LocalMage" end
_G.DEFAULT_CHAT_FRAME = { AddMessage = function() end }
_G.Enum = { SendAddonMessageResult = { Success = 0 } }
_G.C_Timer = { After = function() end }
_G.C_ChatInfo = {
    RegisterAddonMessagePrefix = function() return true end,
    SendAddonMessage = function(prefix, message, chatType, target)
        messages[#messages + 1] = {
            prefix = prefix, message = message, chatType = chatType, target = target,
        }
        if sendShouldFail then return 12 end
        return 0
    end,
}
_G.CreateFrame = function()
    local frame = {}
    function frame:RegisterEvent(event) self.registeredEvent = event end
    function frame:SetScript(scriptName, callback) self[scriptName] = callback end
    communicationFrame = frame
    return frame
end

dofile("Communication.lua")
ns:InitializeCommunication()

local function dispatch(message, sender, channel)
    communicationFrame.OnEvent(
        communicationFrame, "CHAT_MSG_ADDON", "MAGESVC",
        message, channel or "WHISPER", sender
    )
end

local function requestProviderSummary(token)
    messages = {}
    dispatch("D|" .. token, "Requester-Realm")
    local sent = messages[#messages]
    assertTrue(sent, "discovery request should produce a provider summary")
    assertEqual(sent.chatType, "WHISPER")
    local packetToken, status, displayName, note, professions, offers =
        sent.message:match("^M|([^|]+)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)$")
    assertTrue(packetToken, "provider response packet should parse")
    return {
        token = packetToken, status = status, displayName = displayName,
        note = note, professions = professions, offers = offers,
        packet = sent.message,
    }
end

test("provider summary groups catalogue items and avoids service duplication", function()
    resetDatabase()
    local profile = ns:GetProfile()
    profile.provider.status = "available"
    profile.provider.enabled = true
    profile.provider.displayName = "Arcane Shop"
    profile.provider.note = "Ready for orders"

    profile.services.foodWater.enabled = true
    profile.services.portals.enabled = true
    profile.catalog.food.muffin.enabled = true
    profile.catalog.food.muffin.price = "2g"
    profile.catalog.food.bread.enabled = true
    profile.catalog.water.water.enabled = true
    profile.catalog.water.water.price = "1g"
    profile.catalog.portals.stormwind.enabled = true
    profile.catalog.portals.stormwind.price = "10g"

    profile.professionServices["197"] = { enabled = true, price = "15g" }
    profile.professionServices["333"] = { enabled = true, price = "5g" }
    profile.enchantingOffers["enchant-1"] = { enabled = true, price = "5g" }
    profile.enchantingOffers["enchant-2"] = { enabled = true, price = "5g" }
    ns.ProfessionScan = {
        professions = {
            { key = 197, name = "Tailoring", isLearned = true, skillLoaded = true, skillLevel = 300 },
            { key = 333, name = "Enchanting", isLearned = true, skillLoaded = true, skillLevel = 300 },
        },
    }

    local summary = requestProviderSummary("summary-1")
    assertEqual(summary.token, "summary-1")
    assertEqual(summary.status, "available")
    assertEqual(summary.displayName, "Arcane Shop")
    assertEqual(summary.professions, "Tailoring 300, Enchanting 300")
    assertEqual(summary.offers,
        "Food x2:Quote, Conjured Water:1g, Stormwind:10g, Enchanting x2:5g, Tailoring:15g")
    assertFalse(string.find(summary.offers, "Food & Water", 1, true),
        "parent Food & Water service should be suppressed when specific items exist")
    assertEqual(#summary.packet <= 250, true,
        "provider summary must remain below the addon-message payload limit")
end)

test("provider summary preserves Enchanting when long Mage offers fill the previous payload limit", function()
    resetDatabase()
    local profile = ns:GetProfile()
    profile.provider.status = "available"
    profile.catalog.food.sweetRoll.enabled = true
    profile.catalog.food.sweetRoll.price = "1g"
    profile.catalog.water.crystalWater.enabled = true
    profile.catalog.water.crystalWater.price = "1g"
    profile.catalog.portals.stormwind.enabled = true
    profile.catalog.portals.ironforge.enabled = true
    profile.catalog.portals.darnassus.enabled = true

    profile.professionServices["333"] = { enabled = true, price = "5g" }
    profile.professionServices["197"] = { enabled = true, price = "5g" }
    profile.enchantingOffers["enchant-1"] = { enabled = true, price = "5g" }
    profile.enchantingOffers["enchant-2"] = { enabled = true, price = "5g" }
    ns.ProfessionScan = {
        professions = {
            { key = 333, name = "Enchanting", isLearned = true, skillLoaded = true, skillLevel = 300 },
            { key = 197, name = "Tailoring", isLearned = true, skillLoaded = true, skillLevel = 300 },
        },
    }

    local summary = requestProviderSummary("summary-packed")
    assertTrue(string.find(summary.offers, "Enchanting x2:5g", 1, true) ~= nil,
        "selected Enchanting recipes must remain visible in Discovery")
    assertTrue(string.find(summary.offers, "Tailoring:5g", 1, true) ~= nil,
        "secondary profession offers should remain when payload space allows")
    assertEqual(#summary.packet <= 250, true,
        "expanded offer list must still fit the addon-message payload limit")
end)

test("provider summary keeps a single catalogue item identifiable", function()
    local profile = ns:GetProfile()
    for _, group in pairs(profile.catalog) do
        for _, config in pairs(group) do config.enabled = false end
    end
    for _, config in pairs(profile.services) do config.enabled = false end
    for _, config in pairs(profile.professionServices) do config.enabled = false end
    for _, config in pairs(profile.enchantingOffers) do config.enabled = false end

    profile.services.foodWater.enabled = true
    profile.catalog.food.cinnamonRoll.enabled = true
    profile.catalog.food.cinnamonRoll.price = "3g"
    local summary = requestProviderSummary("summary-2")
    assertEqual(summary.offers, "Conjured Cinnamon Roll:3g")
end)

test("provider summary retains explicit broad services with no catalogue selections", function()
    local profile = ns:GetProfile()
    for _, group in pairs(profile.catalog) do
        for _, config in pairs(group) do config.enabled = false end
    end
    profile.services.foodWater.enabled = true
    profile.services.portals.enabled = true
    local summary = requestProviderSummary("summary-3")
    assertEqual(summary.offers, "Food & Water:Quote, Portals:Quote")
end)

test("offline providers do not answer discovery requests", function()
    local profile = ns:GetProfile()
    profile.provider.status = "offline"
    profile.provider.enabled = false
    messages = {}
    dispatch("D|summary-offline", "Requester-Realm")
    assertEqual(#messages, 0)
end)

test("incoming online orders are acknowledged and duplicate deliveries are idempotent", function()
    resetDatabase()
    local profile = ns:GetProfile()
    profile.provider.status = "available"
    profile.provider.enabled = true

    messages = {}
    local notifications = 0
    local notifiedOrder
    ns.ShowIncomingOrderNotification = function(_, newOrder)
        notifications = notifications + 1
        notifiedOrder = newOrder
    end

    local packet = "O|N|incoming-1|Portals|Darnassus|Quote"
    dispatch(packet, "Customer-Realm")
    assertEqual(#ns:GetOrders(), 1)
    local order = findOrder("incoming-1", "provider")
    assertEqual(notifications, 1,
        "a newly inserted online order should trigger one notification")
    assertEqual(notifiedOrder, order,
        "the notification should receive the stored order record")
    assertTrue(order)
    assertEqual(order.peer, "customer")
    assertEqual(order.service, "Portals")
    assertEqual(messages[#messages].message, "O|R|incoming-1|received")

    dispatch(packet, "Customer-AnotherRealm")
    assertEqual(#ns:GetOrders(), 1,
        "repeated delivery should not create a second provider order")
    assertEqual(notifications, 1,
        "a duplicate delivery must not display another notification")
    assertEqual(order.request, "Darnassus")
    assertEqual(messages[#messages].message, "O|R|incoming-1|received")

    dispatch("O|S|incoming-1|cancelled", "Customer-Realm")
    assertEqual(order.status, "cancelled")
end)

test("outgoing online orders acknowledge delivery and synchronize provider status", function()
    resetDatabase()
    local profile = ns:GetProfile()
    profile.provider.status = "available"
    profile.provider.enabled = true

    messages = {}
    local sent, remoteID = ns:SendOnlineOrder(
        "Provider-Realm", "Food & Water", "Two stacks", "5g"
    )
    assertTrue(sent)
    assertTrue(remoteID)
    local order = findOrder(remoteID, "buyer")
    assertTrue(order)
    assertEqual(order.delivery, "sending")
    assertTrue(string.find(messages[#messages].message, "^O|N|", 1, false))

    dispatch("O|R|" .. remoteID .. "|unexpected", "Provider-Realm")
    assertEqual(order.delivery, "sending",
        "an unknown ACK value must not mutate delivery state")
    dispatch("O|R|" .. remoteID .. "|received", "Provider-Realm")
    assertEqual(order.delivery, "received")
    dispatch("O|S|" .. remoteID .. "|accepted", "Provider-Realm")
    assertEqual(order.status, "accepted")
    dispatch("O|S|" .. remoteID .. "|completed", "Provider-Realm")
    assertEqual(order.status, "completed")
end)

test("failed online-order sends roll back the newly inserted order", function()
    resetDatabase()
    local profile = ns:GetProfile()
    profile.provider.status = "available"
    profile.provider.enabled = true
    local before = #ns:GetOrders()

    sendShouldFail = true
    local sent = ns:SendOnlineOrder("OfflineProvider", "Food", "One stack", "1g")
    sendShouldFail = false
    assertFalse(sent)
    assertEqual(#ns:GetOrders(), before)
end)

test("provider completion records actual gold and History totals only provider-side receipts", function()
    resetDatabase()
    ns.SendOrderStatus = function() return true end

    local providerOK, providerOrder = ns:AddRemoteOrder({
        remoteID = "gold-provider", peer = "Customer", role = "provider",
        service = "Portal", request = "Darnassus",
    })
    assertTrue(providerOK)
    assertTrue(ns:SetOrderStatus(providerOrder.id, "accepted"))
    local saved, order = ns:SetOrderGoldReceived(providerOrder.id, "12.50")
    assertTrue(saved)
    assertEqual(order, providerOrder)
    assertEqual(providerOrder.status, "completed")
    assertEqual(providerOrder.goldReceivedHundredths, 1250)

    local buyerOK, buyerOrder = ns:AddRemoteOrder({
        remoteID = "gold-buyer", peer = "Provider", role = "buyer",
        service = "Enchanting", request = "Enchant chest",
    })
    assertTrue(buyerOK)
    assertTrue(ns:ApplyRemoteOrderStatus("Provider", "gold-buyer", "accepted"))
    assertTrue(ns:ApplyRemoteOrderStatus("Provider", "gold-buyer", "completed"))
    buyerOrder.goldReceivedHundredths = 999900
    local total, recorded = ns:GetTotalGoldReceived()
    assertEqual(total, 1250,
        "customer-side orders must never count as gold received")
    assertEqual(recorded, 1)

    local localOK, localID = ns:CreateLocalOrder(
        "WalkInCustomer", "Food", "Two stacks", "3g"
    )
    assertTrue(localOK)
    assertTrue(ns:SetOrderStatus(localID, "accepted"))
    local localSaved, localOrder = ns:SetOrderGoldReceived(localID, "2.75")
    assertTrue(localSaved)
    assertEqual(localOrder.status, "completed")
    local totalAfterLocal, recordedAfterLocal = ns:GetTotalGoldReceived()
    assertEqual(totalAfterLocal, 1525)
    assertEqual(recordedAfterLocal, 2)
end)

test("gold receipt validation and failed status sync do not complete an order", function()
    resetDatabase()
    local canSend = true
    ns.SendOrderStatus = function()
        if not canSend then return false, "simulated network failure" end
        return true
    end

    local ok, order = ns:AddRemoteOrder({
        remoteID = "gold-validation", peer = "Customer", role = "provider",
        service = "Portal", request = "Ironforge",
    })
    assertTrue(ok)
    assertTrue(ns:SetOrderStatus(order.id, "accepted"))

    local valid, reason = ns:SetOrderGoldReceived(order.id, "")
    assertFalse(valid)
    assertTrue(string.find(reason, "valid amount", 1, true) ~= nil)
    assertFalse(ns:SetOrderGoldReceived(order.id, "-1"))
    assertFalse(ns:SetOrderGoldReceived(order.id, "1.234"))
    assertEqual(order.status, "accepted")
    assertEqual(order.goldReceivedHundredths, nil)

    canSend = false
    local sent, sendReason = ns:SetOrderGoldReceived(order.id, "5")
    assertFalse(sent)
    assertEqual(order.status, "accepted",
        "failed completion sync must leave the order accepted")
    assertEqual(order.goldReceivedHundredths, nil)
    assertTrue(sendReason ~= nil)
end)

test("clear history removes terminal orders and resets received gold only", function()
    resetDatabase()

    local pendingOK, pendingOrder = ns:AddRemoteOrder({
        remoteID = "clear-pending", peer = "ProviderA", role = "buyer",
        service = "Portal", request = "Darnassus",
    })
    local activeOK, activeOrder = ns:AddRemoteOrder({
        remoteID = "clear-active", peer = "CustomerB", role = "provider",
        service = "Enchanting", request = "Chest enchant",
    })
    local completedOK, completedOrder = ns:AddRemoteOrder({
        remoteID = "clear-completed", peer = "CustomerC", role = "provider",
        service = "Portal", request = "Ironforge",
    })
    local declinedOK, declinedOrder = ns:AddRemoteOrder({
        remoteID = "clear-declined", peer = "CustomerD", role = "provider",
        service = "Food", request = "Conjured food",
    })
    local cancelledOK, cancelledOrder = ns:AddRemoteOrder({
        remoteID = "clear-cancelled", peer = "CustomerE", role = "provider",
        service = "Water", request = "Conjured water",
    })
    local buyerHistoryOK, buyerHistoryOrder = ns:AddRemoteOrder({
        remoteID = "clear-buyer-history", peer = "ProviderF", role = "buyer",
        service = "Portal", request = "Theramore",
    })

    assertTrue(pendingOK and activeOK and completedOK and declinedOK and cancelledOK and buyerHistoryOK)
    activeOrder.status = "accepted"
    completedOrder.status = "completed"
    completedOrder.goldReceivedHundredths = 1250
    declinedOrder.status = "declined"
    declinedOrder.goldReceivedHundredths = nil
    cancelledOrder.status = "cancelled"
    buyerHistoryOrder.status = "completed"
    buyerHistoryOrder.goldReceivedHundredths = 999900

    assertEqual(ns:GetTotalGoldReceived(), 1250)
    local removed, removedGold = ns:ClearOrderHistory()
    assertEqual(removed, 4,
        "completed provider, declined, cancelled and completed buyer history should be removed")
    assertEqual(removedGold, 1250)
    assertEqual(#ns:GetOrders(), 2)
    assertEqual(findOrder("clear-pending", "buyer"), pendingOrder)
    assertEqual(findOrder("clear-active", "provider"), activeOrder)
    assertEqual(activeOrder.status, "accepted")
    assertEqual(ns:GetTotalGoldReceived(), 0)

    local secondRemoved = ns:ClearOrderHistory()
    assertEqual(secondRemoved, 0)
    assertEqual(#ns:GetOrders(), 2)
end)

test("recorded gold receipts are immutable and cannot be edited", function()
    resetDatabase()
    ns.SendOrderStatus = function() return true end
    local ok, order = ns:AddRemoteOrder({
        remoteID = "gold-immutable", peer = "Customer", role = "provider",
        service = "Food", request = "Conjured food",
    })
    assertTrue(ok)
    assertTrue(ns:SetOrderStatus(order.id, "accepted"))
    assertTrue(ns:SetOrderGoldReceived(order.id, "10"))
    assertEqual(ns:GetTotalGoldReceived(), 1000)
    local changed, reason = ns:SetOrderGoldReceived(order.id, "8.75")
    assertFalse(changed, "a second receipt write must be rejected")
    assertTrue(string.find(reason, "cannot be changed", 1, true) ~= nil)
    assertEqual(order.status, "completed")
    assertEqual(order.goldReceivedHundredths, 1000)
    assertEqual(ns:GetTotalGoldReceived(), 1000)
end)

test("legacy completed orders without a receipt can record gold once", function()
    resetDatabase()
    local ok, order = ns:AddRemoteOrder({
        remoteID = "gold-legacy", peer = "Customer", role = "provider",
        service = "Portal", request = "Ironforge",
    })
    assertTrue(ok)
    order.status = "completed"
    local recorded, result = ns:SetOrderGoldReceived(order.id, "4.25")
    assertTrue(recorded)
    assertEqual(result.goldReceivedHundredths, 425)
    local repeated = ns:SetOrderGoldReceived(order.id, "5")
    assertFalse(repeated, "a legacy order receipt may only be recorded once")
    assertEqual(order.goldReceivedHundredths, 425)
end)

test("buyers receive one notification for each valid remote order status change", function()
    resetDatabase()
    local notifications = {}
    ns.ShowOrderStatusNotification = function(_, order, status, detail)
        notifications[#notifications + 1] = {
            order = order, status = status, detail = detail,
        }
    end

    local ok, acceptedOrder = ns:AddRemoteOrder({
        remoteID = "notify-accepted", peer = "Provider", role = "buyer",
        service = "Portal", request = "Darnassus",
    })
    assertTrue(ok)
    dispatch("O|S|notify-accepted|accepted", "Provider-Realm")
    assertEqual(acceptedOrder.status, "accepted")
    assertEqual(#notifications, 1)
    assertEqual(notifications[1].status, "accepted")

    dispatch("O|S|notify-accepted|accepted", "Provider-Realm")
    assertEqual(#notifications, 1,
        "repeated status packet must not show a duplicate notification")

    dispatch("O|S|notify-accepted|completed", "Provider-Realm")
    assertEqual(acceptedOrder.status, "completed")
    assertEqual(#notifications, 2)
    assertEqual(notifications[2].status, "completed")

    local declinedOK, declinedOrder = ns:AddRemoteOrder({
        remoteID = "notify-declined", peer = "Provider", role = "buyer",
        service = "Enchanting", request = "Enchant chest",
    })
    assertTrue(declinedOK)
    dispatch("O|S|notify-declined|declined", "Provider-Realm")
    assertEqual(declinedOrder.status, "declined")
    assertEqual(#notifications, 3)
    assertEqual(notifications[3].status, "declined")

    local cancelledOK, cancelledOrder = ns:AddRemoteOrder({
        remoteID = "notify-cancelled", peer = "Provider", role = "buyer",
        service = "Food", request = "One stack",
    })
    assertTrue(cancelledOK)
    dispatch("O|S|notify-cancelled|accepted", "Provider-Realm")
    dispatch("O|S|notify-cancelled|cancelled", "Provider-Realm")
    assertEqual(cancelledOrder.status, "cancelled")
    assertEqual(#notifications, 5)
    assertEqual(notifications[4].status, "accepted")
    assertEqual(notifications[5].status, "cancelled")
end)

test("provider unavailable or rejected ACK notifies the buyer once", function()
    resetDatabase()
    local notifications = {}
    ns.ShowOrderStatusNotification = function(_, order, status, detail)
        notifications[#notifications + 1] = {
            order = order, status = status, detail = detail,
        }
    end

    local ok, order = ns:AddRemoteOrder({
        remoteID = "notify-unavailable", peer = "Provider", role = "buyer",
        service = "Portal", request = "Ironforge",
    })
    assertTrue(ok)

    dispatch("O|R|notify-unavailable|unavailable", "Provider-Realm")
    assertEqual(order.status, "declined")
    assertEqual(#notifications, 1)
    assertEqual(notifications[1].status, "declined")
    assertEqual(notifications[1].detail, "The provider is currently unavailable.")

    dispatch("O|R|notify-unavailable|unavailable", "Provider-Realm")
    assertEqual(#notifications, 1,
        "duplicate unavailable ACK must not show a second notification")
end)

test("offline providers reject incoming online orders without storing them", function()
    resetDatabase()
    local profile = ns:GetProfile()
    profile.provider.status = "offline"
    profile.provider.enabled = false
    messages = {}

    dispatch("O|N|offline-1|Food|One stack|Quote", "Customer-Realm")
    assertEqual(#ns:GetOrders(), 0)
    assertEqual(messages[#messages].message, "O|R|offline-1|unavailable")
end)

io.write("\n" .. tostring(passed) .. " passed, " .. tostring(failed) .. " failed\n")
if failed > 0 then os.exit(1) end
