local addonName, ns = ...
ns = ns or _G.MageServices or {}
_G.MageServices = ns

local PREFIX = "MAGESVC"
local TIMEOUT_SECONDS = 15

ns.Protocol = {
    prefix = PREFIX,
    version = 1,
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

local function SendWhisper(target, message)
    if C_ChatInfo and type(C_ChatInfo.InChatMessagingLockdown) == "function"
        and C_ChatInfo.InChatMessagingLockdown() then
        return false, "Chat messaging is temporarily restricted by the game."
    end

    local send = GetSendFunction()
    if not send then
        return false, "This client does not expose the addon-message API."
    end

    local ok, result = pcall(send, PREFIX, message, "WHISPER", target)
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
        if type(message) ~= "string" or type(sender) ~= "string" then return end

        local command, token = message:match("^([PA])|([%w%-]+)$")
        if not command or not token then return end

        local senderName = NormalizePlayerName(sender)
        if senderName == "" then return end

        if command == "P" then
            Print(sender .. " sent a communication test. Sending reply...")
            local sent, reason = SendWhisper(senderName, "A|" .. token)
            if sent then
                Print("Test reply sent to " .. senderName .. ".")
            else
                Print("Could not reply to " .. senderName .. ": " .. tostring(reason))
            end
            return
        end

        local pending = ns.pendingCommunicationTests and ns.pendingCommunicationTests[senderName]
        if pending and pending.token == token then
            ns.pendingCommunicationTests[senderName] = nil
            Print("|cff55dd88SUCCESS:|r two-way communication with " .. sender .. " works.")
        else
            Print("Received a test reply from " .. sender .. ", but there is no matching pending test.")
        end
    end)

    self.communicationFrame = frame
    self.pendingCommunicationTests = {}
    self.Protocol.enabled = true
    Print("Communication protocol ready (prefix " .. PREFIX .. ").")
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
