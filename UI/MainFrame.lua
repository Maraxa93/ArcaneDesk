local addonName, ns = ...
ns = ns or _G.MageServices or {}
_G.MageServices = ns

local MAIN_WIDTH = 700
local MAIN_HEIGHT = 520

local function Label(parent, text, font, point, relativeTo, relativePoint, x, y, width)
    local label = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
    label:SetText(text or "")
    label:SetPoint(point, relativeTo, relativePoint, x or 0, y or 0)
    if width then
        label:SetWidth(width)
        label:SetJustifyH("LEFT")
        label:SetWordWrap(true)
    end
    return label
end

local function Button(parent, text, width, height)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width or 110, height or 25)
    button:SetText(text or "")
    return button
end

local function EditBox(parent, width, maxLetters)
    local editBox = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    editBox:SetSize(width or 170, 25)
    editBox:SetAutoFocus(false)
    editBox:SetMaxLetters(maxLetters or 64)
    editBox:SetTextInsets(6, 6, 0, 0)
    return editBox
end

local function AddSectionDivider(parent, y)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(0.45, 0.45, 0.45, 0.35)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, y)
    line:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, y)
    return line
end

function ns:CreateServicesPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints(parent)

    Label(page, "Service catalogue", "GameFontNormalLarge", "TOPLEFT", page, "TOPLEFT", 8, -8)
    Label(page, "Choose which services you offer and enter the price customers should see.", "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 8, -32, 640)

    self.serviceRows = {}
    for index, serviceId in ipairs(self.ServiceOrder or {}) do
        local service = self.Services[serviceId]
        if service then
            local top = -65 - ((index - 1) * 112)
            local row = CreateFrame("Frame", nil, page)
            row:SetPoint("TOPLEFT", page, "TOPLEFT", 6, top)
            row:SetSize(650, 103)

            Label(row, service.name, "GameFontNormal", "TOPLEFT", row, "TOPLEFT", 8, -8)
            Label(row, service.description, "GameFontHighlightSmall", "TOPLEFT", row, "TOPLEFT", 8, -31, 420)

            local status = Label(row, "Status: OFF", "GameFontNormalSmall", "TOPRIGHT", row, "TOPRIGHT", -118, -9)
            local toggle = Button(row, "Enable", 92, 24)
            toggle:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, -29)

            Label(row, "Advertised price", "GameFontNormalSmall", "BOTTOMLEFT", row, "BOTTOMLEFT", 8, 12)
            local price = EditBox(row, 165, 48)
            price:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 112, 7)

            local save = Button(row, "Save price", 92, 22)
            save:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 292, 8)

            local id = service.id
            toggle:SetScript("OnClick", function()
                local current = ns:GetProfile().services[id]
                ns:SetServiceEnabled(id, not current.enabled)
            end)

            local function SavePrice()
                ns:SetServicePrice(id, price:GetText())
                price:ClearFocus()
            end
            save:SetScript("OnClick", SavePrice)
            price:SetScript("OnEnterPressed", SavePrice)
            price:SetScript("OnEscapePressed", function(self)
                self:SetText(ns:GetProfile().services[id].price or "")
                self:ClearFocus()
            end)

            self.serviceRows[id] = { status = status, toggle = toggle, price = price }
            if index < #self.ServiceOrder then
                AddSectionDivider(row, -101)
            end
        end
    end

    return page
end

function ns:CreateProviderPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints(parent)

    Label(page, "Provider profile", "GameFontNormalLarge", "TOPLEFT", page, "TOPLEFT", 8, -8)
    Label(page, "Configure how your Mage service profile should appear to other players.", "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 8, -32, 640)

    Label(page, "Public display name", "GameFontNormal", "TOPLEFT", page, "TOPLEFT", 12, -82)
    local displayName = EditBox(page, 260, 48)
    displayName:SetPoint("TOPLEFT", page, "TOPLEFT", 12, -108)

    local saveName = Button(page, "Save name", 105, 25)
    saveName:SetPoint("LEFT", displayName, "RIGHT", 12, 0)
    saveName:SetScript("OnClick", function()
        ns:SetProviderDisplayName(displayName:GetText())
        displayName:ClearFocus()
    end)
    displayName:SetScript("OnEnterPressed", function()
        ns:SetProviderDisplayName(displayName:GetText())
        displayName:ClearFocus()
    end)
    displayName:SetScript("OnEscapePressed", function(self)
        self:SetText(ns:GetProfile().provider.displayName or "")
        self:ClearFocus()
    end)

    Label(page, "Short provider note", "GameFontNormal", "TOPLEFT", page, "TOPLEFT", 12, -160)
    local note = EditBox(page, 390, 100)
    note:SetPoint("TOPLEFT", page, "TOPLEFT", 12, -186)

    local saveNote = Button(page, "Save note", 105, 25)
    saveNote:SetPoint("LEFT", note, "RIGHT", 12, 0)
    saveNote:SetScript("OnClick", function()
        ns:SetProviderNote(note:GetText())
        note:ClearFocus()
    end)
    note:SetScript("OnEnterPressed", function()
        ns:SetProviderNote(note:GetText())
        note:ClearFocus()
    end)
    note:SetScript("OnEscapePressed", function(self)
        self:SetText(ns:GetProfile().provider.note or "")
        self:ClearFocus()
    end)

    local availability = Label(page, "Provider status: OFFLINE", "GameFontNormal", "TOPLEFT", page, "TOPLEFT", 12, -250)
    local toggle = Button(page, "Enable provider profile", 200, 28)
    toggle:SetPoint("TOPLEFT", page, "TOPLEFT", 12, -278)
    toggle:SetScript("OnClick", function()
        local provider = ns:GetProfile().provider
        ns:SetProviderEnabled(not provider.enabled)
    end)

    AddSectionDivider(page, -330)
    Label(page, "Local profile only", "GameFontNormal", "TOPLEFT", page, "TOPLEFT", 12, -350)
    Label(page, "Your profile and prices are saved on this character. Enabling this setting does not publish you to a global list yet; player discovery will arrive in a later release.", "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 12, -374, 610)

    self.providerWidgets = {
        displayName = displayName,
        note = note,
        availability = availability,
        toggle = toggle,
    }

    return page
end

function ns:CreateOrdersPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints(parent)

    Label(page, "Orders", "GameFontNormalLarge", "TOPLEFT", page, "TOPLEFT", 8, -8)
    Label(page, "Order inbox is not active in this alpha release.", "GameFontNormal", "TOPLEFT", page, "TOPLEFT", 12, -58)
    Label(page, "This page is reserved for customer requests, accept/decline actions and order history. The current release does not send or receive messages and cannot discover other Mage providers.", "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 12, -86, 610)

    return page
end

function ns:CreateSettingsPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints(parent)

    Label(page, "Settings & information", "GameFontNormalLarge", "TOPLEFT", page, "TOPLEFT", 8, -8)
    Label(page, "Mage Services " .. (self.VERSION or "0.2.0-alpha"), "GameFontNormal", "TOPLEFT", page, "TOPLEFT", 12, -58)
    Label(page, "Target interface: 16001 (WoW Forever 1.60.1)", "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 12, -84)
    Label(page, "Commands", "GameFontNormal", "TOPLEFT", page, "TOPLEFT", 12, -135)
    Label(page, "/msvc  - open or close Mage Services\n/mageservices  - alternative command", "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 12, -160, 610)
    AddSectionDivider(page, -220)
    Label(page, "Prices are text labels only. The addon does not collect gold, initiate trades, create portals or perform protected actions.", "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 12, -244, 610)

    return page
end

function ns:RefreshUI()
    local profile = self:GetProfile()

    for id, widgets in pairs(self.serviceRows or {}) do
        local config = profile.services[id]
        if config then
            widgets.status:SetText(config.enabled and "Status: ACTIVE" or "Status: OFF")
            widgets.toggle:SetText(config.enabled and "Disable" or "Enable")
            if not widgets.price:HasFocus() then
                widgets.price:SetText(config.price or "")
            end
        end
    end

    if self.providerWidgets then
        local provider = profile.provider
        self.providerWidgets.availability:SetText(provider.enabled and "Provider status: AVAILABLE (local)" or "Provider status: OFFLINE")
        self.providerWidgets.toggle:SetText(provider.enabled and "Disable provider profile" or "Enable provider profile")
        if not self.providerWidgets.displayName:HasFocus() then
            self.providerWidgets.displayName:SetText(provider.displayName or "")
        end
        if not self.providerWidgets.note:HasFocus() then
            self.providerWidgets.note:SetText(provider.note or "")
        end
    end
end

function ns:ShowTab(tabName)
    self.currentTab = tabName
    for name, page in pairs(self.pages or {}) do
        if name == tabName then
            page:Show()
        else
            page:Hide()
        end
    end
    self:RefreshUI()
end

function ns:CreateMainFrame()
    if self.mainFrame then return end

    local frame = CreateFrame("Frame", "MageServicesMainFrame", UIParent, "BasicFrameTemplateWithInset")
    frame:SetSize(MAIN_WIDTH, MAIN_HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetClampedToScreen(true)

    -- Forever uses the modern Retail UI engine. Avoid stopping movement
    -- during combat lockdown; the event resets our drag state if combat starts.
    local moving = false
    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_REGEN_DISABLED" then
            moving = false
        end
    end)
    frame:SetScript("OnDragStart", function(self)
        if InCombatLockdown and InCombatLockdown() then
            return
        end
        moving = true
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(self)
        if not moving then
            return
        end
        moving = false
        if not (InCombatLockdown and InCombatLockdown()) then
            self:StopMovingOrSizing()
        end
    end)

    local title = Label(frame, "Mage Services", "GameFontHighlight", "TOP", frame, "TOP", 0, -8)
    title:SetWidth(260)
    title:SetJustifyH("CENTER")

    local subtitle = Label(frame, "Universal Mage marketplace  |  " .. (self.VERSION or "0.2.0-alpha"), "GameFontNormalSmall", "TOP", frame, "TOP", 0, -34)
    subtitle:SetWidth(450)
    subtitle:SetJustifyH("CENTER")

    local content = CreateFrame("Frame", nil, frame)
    content:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -108)
    content:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -18, 18)

    local tabs = {
        { id = "services", label = "Services" },
        { id = "provider", label = "Provider" },
        { id = "orders", label = "Orders" },
        { id = "settings", label = "Settings" },
    }

    self.pages = {}
    self.tabs = {}
    local tabWidth = 155
    for index, tab in ipairs(tabs) do
        local button = Button(frame, tab.label, tabWidth, 26)
        button:SetPoint("TOPLEFT", frame, "TOPLEFT", 18 + ((index - 1) * (tabWidth + 7)), -68)
        local tabID = tab.id
        button:SetScript("OnClick", function()
            self:ShowTab(tabID)
        end)
        self.tabs[tabID] = button
    end

    self.pages.services = self:CreateServicesPage(content)
    self.pages.provider = self:CreateProviderPage(content)
    self.pages.orders = self:CreateOrdersPage(content)
    self.pages.settings = self:CreateSettingsPage(content)

    self.mainFrame = frame
    self:ShowTab("services")
    frame:Hide()
end

SLASH_MAGESERVICES1 = "/mageservices"
SLASH_MAGESERVICES2 = "/msvc"
SlashCmdList.MAGESERVICES = function()
    if not ns.mainFrame then
        ns:CreateMainFrame()
    end
    if ns.mainFrame:IsShown() then
        ns.mainFrame:Hide()
    else
        ns.mainFrame:Show()
        ns:RefreshUI()
    end
end
