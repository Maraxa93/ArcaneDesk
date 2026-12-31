local addonName, ns = ...
ns = ns or _G.ArcaneDesk or {}
_G.ArcaneDesk = ns

local MAIN_WIDTH = 1120
local MAIN_HEIGHT = 760
local MIN_MAIN_WIDTH = 820
local MIN_MAIN_HEIGHT = 560

local COLORS = {
    window = { 0.055, 0.064, 0.082, 0.98 },
    header = { 0.085, 0.095, 0.12, 1 },
    sidebar = { 0.075, 0.084, 0.105, 1 },
    panel = { 0.105, 0.118, 0.145, 1 },
    card = { 0.125, 0.14, 0.17, 1 },
    hover = { 0.17, 0.16, 0.14, 1 },
    active = { 0.27, 0.19, 0.12, 1 },
    gold = { 0.82, 0.66, 0.38, 1 },
    text = { 0.91, 0.92, 0.95, 1 },
    muted = { 0.61, 0.65, 0.72, 1 },
    green = { 0.43, 0.78, 0.56, 1 },
    red = { 0.84, 0.48, 0.43, 1 },
}

local function SetTextureColor(texture, color)
    texture:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
end

local SPELL_ICON_CACHE = {}

local function GetSpellIcon(spellID)
    spellID = tonumber(spellID)
    if not spellID then return nil end

    if SPELL_ICON_CACHE[spellID] then
        return SPELL_ICON_CACHE[spellID]
    end

    local icon
    if C_Spell and type(C_Spell.GetSpellTexture) == "function" then
        local ok, texture = pcall(C_Spell.GetSpellTexture, spellID)
        if ok and texture then icon = texture end
    end

    if not icon and type(GetSpellTexture) == "function" then
        local ok, texture = pcall(GetSpellTexture, spellID)
        if ok and texture then icon = texture end
    end

    if not icon and type(GetSpellInfo) == "function" then
        local ok, _, _, texture = pcall(GetSpellInfo, spellID)
        if ok and texture then icon = texture end
    end

    if icon then
        SPELL_ICON_CACHE[spellID] = icon
    end
    return icon
end

local function SetSpellIcon(texture, spellID)
    if not texture then return end
    local icon = GetSpellIcon(spellID)
    if icon then
        texture:SetTexture(icon)
        texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        texture:Show()
    else
        texture:Hide()
    end
end

local function GetRecipeTooltipLinks(recipe)
    if type(recipe) ~= "table" then return {} end

    local links = {}
    local function AddLink(value)
        if type(value) == "string" and value ~= "" then
            for _, existing in ipairs(links) do
                if existing == value then return end
            end
            links[#links + 1] = value
        end
    end

    AddLink(recipe.itemLink)
    AddLink(recipe.recipeLink)

    local api = C_TradeSkillUI
    local recipeSpellID = tonumber(recipe.spellID or recipe.recipeID or recipe.id)
    if api and recipeSpellID then
        if not recipe.itemLink and type(api.GetRecipeItemLink) == "function" then
            local ok, value = pcall(api.GetRecipeItemLink, recipeSpellID)
            if ok and type(value) == "string" and value ~= "" then
                recipe.itemLink = value
                AddLink(value)
            end
        end
        if not recipe.recipeLink and type(api.GetRecipeLink) == "function" then
            local ok, value = pcall(api.GetRecipeLink, recipeSpellID)
            if ok and type(value) == "string" and value ~= "" then
                recipe.recipeLink = value
                AddLink(value)
            end
        end
    end

    if not recipe.itemID and type(recipe.itemLink) == "string" then
        recipe.itemID = tonumber(recipe.itemLink:match("|Hitem:(%d+)")
            or recipe.itemLink:match("^item:(%d+)"))
    end
    if recipe.itemID then AddLink("item:" .. tostring(recipe.itemID)) end

    if recipeSpellID then
        if tostring(recipe.kind or "") == "enchant" then
            AddLink("enchant:" .. tostring(recipeSpellID))
        end
        AddLink("spell:" .. tostring(recipeSpellID))
    end
    return links
end

local function BindRecipeTooltip(button)
    if not button or button.recipeTooltipBound then return end
    button:EnableMouse(true)
    button:SetScript("OnEnter", function(self)
        if not GameTooltip or type(GameTooltip.SetHyperlink) ~= "function" then return end
        local links = GetRecipeTooltipLinks(self.recipe)
        if #links == 0 then return end

        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        for _, link in ipairs(links) do
            local ok = pcall(GameTooltip.SetHyperlink, GameTooltip, link)
            if ok then
                GameTooltip:Show()
                return
            end
        end
        GameTooltip:Hide()
    end)
    button:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
    button.recipeTooltipBound = true
end

local function SetRecipeTooltip(button, recipe)
    if not button then return end
    BindRecipeTooltip(button)
    button.recipe = recipe
end

local function GetCurrentProfessionCacheKey(professionKey)
    local characterKey
    if type(UnitGUID) == "function" then characterKey = UnitGUID("player") end
    if (type(characterKey) ~= "string" or characterKey == "")
        and type(UnitName) == "function" then
        characterKey = UnitName("player")
    end
    characterKey = tostring(characterKey or "unknown-character")
    return characterKey .. ":" .. tostring(professionKey or "")
end

local function Background(parent, color, layer)
    local texture = parent:CreateTexture(nil, layer or "BACKGROUND")
    SetTextureColor(texture, color)
    texture:SetAllPoints(parent)
    return texture
end

local function Outline(parent, color)
    color = color or { 0.22, 0.25, 0.31, 1 }

    local top = parent:CreateTexture(nil, "BORDER")
    top:SetHeight(1)
    top:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    top:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
    SetTextureColor(top, color)

    local bottom = parent:CreateTexture(nil, "BORDER")
    bottom:SetHeight(1)
    bottom:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
    bottom:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
    SetTextureColor(bottom, color)

    local left = parent:CreateTexture(nil, "BORDER")
    left:SetWidth(1)
    left:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    left:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
    SetTextureColor(left, color)

    local right = parent:CreateTexture(nil, "BORDER")
    right:SetWidth(1)
    right:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
    right:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
    SetTextureColor(right, color)
end

local function Label(parent, text, font, point, relativeTo, relativePoint, x, y, width)
    local label = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
    label:SetText(text or "")
    label:SetPoint(point, relativeTo, relativePoint, x or 0, y or 0)
    if width then
        label:SetWidth(width)
        label:SetJustifyH("LEFT")
        label:SetWordWrap(true)
    end
    if font == "GameFontNormalLarge" then
        label:SetTextColor(0.94, 0.82, 0.62)
    elseif font == "GameFontHighlightSmall" or font == "GameFontNormalSmall" then
        label:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
    else
        label:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3])
    end
    return label
end

local function Button(parent, text, width, height)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width or 110, height or 30)

    button.background = button:CreateTexture(nil, "BACKGROUND")
    button.background:SetAllPoints(button)
    SetTextureColor(button.background, COLORS.panel)
    Outline(button, { 0.24, 0.27, 0.33, 1 })

    button.accent = button:CreateTexture(nil, "ARTWORK")
    button.accent:SetWidth(4)
    button.accent:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
    button.accent:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 0)
    SetTextureColor(button.accent, COLORS.gold)
    button.accent:Hide()

    button.activeTop = button:CreateTexture(nil, "ARTWORK")
    button.activeTop:SetHeight(1)
    button.activeTop:SetPoint("TOPLEFT", button, "TOPLEFT", 4, 0)
    button.activeTop:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0)
    SetTextureColor(button.activeTop, COLORS.gold)
    button.activeTop:Hide()

    button.activeBottom = button:CreateTexture(nil, "ARTWORK")
    button.activeBottom:SetHeight(1)
    button.activeBottom:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 4, 0)
    button.activeBottom:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
    SetTextureColor(button.activeBottom, COLORS.gold)
    button.activeBottom:Hide()

    button.label = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    button.label:SetPoint("LEFT", button, "LEFT", 10, 0)
    button.label:SetPoint("RIGHT", button, "RIGHT", -10, 0)
    button.label:SetJustifyH("CENTER")
    button.label:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3])

    function button:SetText(value)
        self.baseText = value or ""
        self.label:SetText(self.baseText)
    end

    function button:SetActive(active, compact)
        self.active = active == true
        if compact ~= nil then
            self.compactActiveStyle = compact == true
        end
        if self.active then
            button.background:SetColorTexture(0.31, 0.235, 0.15, 1)
            if self.compactActiveStyle then
                self.accent:Hide()
            else
                self.accent:Show()
            end
            self.activeTop:Show()
            self.activeBottom:Show()
            self.label:SetTextColor(1, 0.9, 0.72)
        else
            SetTextureColor(self.background, COLORS.panel)
            self.accent:Hide()
            self.activeTop:Hide()
            self.activeBottom:Hide()
            self.label:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3])
        end
    end

    button:SetText(text or "")
    button:SetScript("OnEnter", function(self)
        if not self.active then SetTextureColor(self.background, COLORS.hover) end
    end)
    button:SetScript("OnLeave", function(self)
        if not self.active then SetTextureColor(self.background, COLORS.panel) end
    end)
    button:SetScript("OnMouseDown", function(self)
        if not self.active then SetTextureColor(self.background, COLORS.active) end
    end)
    button:SetScript("OnMouseUp", function(self)
        if self.active then
            self:SetActive(true)
        elseif self:IsMouseOver() then
            SetTextureColor(self.background, COLORS.hover)
        else
            SetTextureColor(self.background, COLORS.panel)
        end
    end)
    return button
end

local function SecureMakeButton(parent)
    local button = CreateFrame("Button", nil, parent, "SecureActionButtonTemplate")
    button:SetSize(78, 24)
    button:RegisterForClicks("LeftButtonUp")
    button:SetAttribute("useOnKeyDown", false)

    button.background = button:CreateTexture(nil, "BACKGROUND")
    button.background:SetAllPoints(button)
    button.background:SetColorTexture(0.18, 0.19, 0.22, 1)
    Outline(button, { 0.30, 0.32, 0.37, 1 })

    button.label = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    button.label:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.label:SetText("Locked")
    button.label:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])

    function button:SetMakeSpell(spellID, available, actionName)
        self.pendingSpellID = tonumber(spellID)
        self.pendingAvailable = available == true and self.pendingSpellID ~= nil
        self.actionName = tostring(actionName or "spell")

        -- Secure attributes are protected during combat. Keep the requested
        -- state and apply it after PLAYER_REGEN_ENABLED instead.
        if InCombatLockdown and InCombatLockdown() then return end

        if self.pendingAvailable then
            self:SetAttribute("type", "spell")
            self:SetAttribute("spell", tostring(self.pendingSpellID))
            self.label:SetText("Make")
            self.label:SetTextColor(1, 0.88, 0.62)
            self.background:SetColorTexture(0.25, 0.19, 0.12, 1)
        else
            self:SetAttribute("type", nil)
            self:SetAttribute("spell", nil)
            self.label:SetText("Locked")
            self.label:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
            self.background:SetColorTexture(0.18, 0.19, 0.22, 1)
        end
    end

    function button:ApplyPendingMakeSpell()
        self:SetMakeSpell(self.pendingSpellID, self.pendingAvailable, self.actionName)
    end

    button:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if self.pendingAvailable then
            GameTooltip:SetText("Make / cast")
            GameTooltip:AddLine("Click to cast " .. tostring(self.actionName) .. ".", 1, 1, 1, true)
        else
            GameTooltip:SetText("Spell not learned")
            GameTooltip:AddLine("Learn this spell and rescan your Spellbook to enable Make.", 0.7, 0.7, 0.7, true)
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)

    return button
end

local function CreatePanel(parent, width, height, x, y, color)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetSize(width, height)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    Background(panel, color or COLORS.card)
    Outline(panel)
    return panel
end

local function CreateMetricCard(parent, x, title, value, detail)
    local card = CreatePanel(parent, 172, 112, x, -82, COLORS.card)
    local accent = card:CreateTexture(nil, "ARTWORK")
    accent:SetHeight(3)
    accent:SetPoint("TOPLEFT", card, "TOPLEFT", 0, 0)
    accent:SetPoint("TOPRIGHT", card, "TOPRIGHT", 0, 0)
    SetTextureColor(accent, COLORS.gold)

    local heading = Label(card, title, "GameFontNormalSmall", "TOPLEFT", card, "TOPLEFT", 13, -19, 145)
    local number = Label(card, value or "0", "GameFontNormalLarge", "TOPLEFT", card, "TOPLEFT", 13, -48, 145)
    number:SetTextColor(0.96, 0.86, 0.68)
    local caption = Label(card, detail or "", "GameFontHighlightSmall", "BOTTOMLEFT", card, "BOTTOMLEFT", 13, 12, 145)
    return { frame = card, value = number, detail = caption, heading = heading }
end

local function EditBox(parent, width, maxLetters)
    local editBox = CreateFrame("EditBox", nil, parent)
    editBox:SetSize(width or 170, 26)
    editBox:SetAutoFocus(false)
    editBox:EnableMouse(true)
    editBox:SetMaxLetters(maxLetters or 64)
    editBox:SetTextInsets(8, 8, 0, 0)
    if editBox.SetFontObject and ChatFontNormal then
        editBox:SetFontObject(ChatFontNormal)
    end
    editBox:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3])

    editBox.background = editBox:CreateTexture(nil, "BACKGROUND")
    editBox.background:SetAllPoints(editBox)
    editBox.background:SetColorTexture(0.045, 0.052, 0.068, 1)

    editBox.border = {}
    local function MakeEdge(point1, point2, widthValue, heightValue)
        local edge = editBox:CreateTexture(nil, "BORDER")
        edge:SetColorTexture(0.27, 0.30, 0.36, 1)
        if widthValue then edge:SetWidth(widthValue) end
        if heightValue then edge:SetHeight(heightValue) end
        edge:SetPoint(point1, editBox, point1, 0, 0)
        if point2 then edge:SetPoint(point2, editBox, point2, 0, 0) end
        return edge
    end
    editBox.border.top = MakeEdge("TOPLEFT", "TOPRIGHT", nil, 1)
    editBox.border.bottom = MakeEdge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
    editBox.border.left = MakeEdge("TOPLEFT", "BOTTOMLEFT", 1, nil)
    editBox.border.right = MakeEdge("TOPRIGHT", "BOTTOMRIGHT", 1, nil)

    local function SetFocused(focused)
        local color = focused and COLORS.gold or { 0.27, 0.30, 0.36, 1 }
        for _, edge in pairs(editBox.border) do
            edge:SetColorTexture(color[1], color[2], color[3], 1)
        end
        editBox.background:SetColorTexture(
            focused and 0.065 or 0.045,
            focused and 0.071 or 0.052,
            focused and 0.086 or 0.068,
            1
        )
    end
    editBox:SetScript("OnEditFocusGained", function() SetFocused(true) end)
    editBox:SetScript("OnEditFocusLost", function() SetFocused(false) end)
    return editBox
end

local function FormatGoldReceived(hundredths)
    hundredths = math.max(0, math.floor(tonumber(hundredths) or 0))
    local gold = math.floor(hundredths / 100)
    local silver = hundredths % 100
    if gold > 0 and silver > 0 then
        return tostring(gold) .. "g " .. tostring(silver) .. "s"
    elseif gold > 0 then
        return tostring(gold) .. "g"
    elseif silver > 0 then
        return tostring(silver) .. "s"
    end
    return "0g"
end

local function AddSectionDivider(parent, y)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(0.45, 0.45, 0.45, 0.35)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, y)
    line:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, y)
    return line
end

local function CreateScrollArea(parent, topOffset, rightOffset)
    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, topOffset or -70)
    scroll:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", rightOffset or -28, 8)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(700, 1)
    scroll:SetScrollChild(child)
    return scroll, child
end

function ns:CreateOverviewPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints(parent)

    Label(page, "Arcane command center", "GameFontNormalLarge", "TOPLEFT", page, "TOPLEFT", 6, -8)
    Label(page, "A clear view of your service offers and profession progress.",
        "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 6, -34, 680)

    self.overviewWidgets = {
        provider = CreateMetricCard(page, 4, "PROVIDER STATUS", "OFFLINE", "Character profile"),
        services = CreateMetricCard(page, 186, "ACTIVE SERVICES", "0", "Enabled categories"),
        offers = CreateMetricCard(page, 368, "LIVE OFFERS", "0", "Visible catalogue offers"),
        enchants = CreateMetricCard(page, 550, "KNOWN ENCHANTS", "0 / 226", "Recipes on this character"),
    }

    local profilePanel = CreatePanel(page, 350, 190, 4, -218, COLORS.panel)
    local profileAccent = profilePanel:CreateTexture(nil, "ARTWORK")
    profileAccent:SetHeight(2)
    profileAccent:SetPoint("TOPLEFT", profilePanel, "TOPLEFT", 1, -1)
    profileAccent:SetPoint("TOPRIGHT", profilePanel, "TOPRIGHT", -1, -1)
    SetTextureColor(profileAccent, COLORS.gold)

    Label(profilePanel, "Provider profile", "GameFontNormalLarge", "TOPLEFT", profilePanel, "TOPLEFT", 16, -20)
    self.overviewWidgets.profileName = Label(profilePanel, "No public display name set",
        "GameFontNormal", "TOPLEFT", profilePanel, "TOPLEFT", 16, -58, 310)
    self.overviewWidgets.profileNote = Label(profilePanel, "Add a short note to describe your services.",
        "GameFontHighlightSmall", "TOPLEFT", profilePanel, "TOPLEFT", 16, -88, 310)
    self.overviewWidgets.profileStatus = Label(profilePanel, "Profile settings are saved on this character.",
        "GameFontHighlightSmall", "BOTTOMLEFT", profilePanel, "BOTTOMLEFT", 16, 18, 310)

    local quickPanel = CreatePanel(page, 350, 190, 370, -218, COLORS.panel)
    local quickAccent = quickPanel:CreateTexture(nil, "ARTWORK")
    quickAccent:SetHeight(2)
    quickAccent:SetPoint("TOPLEFT", quickPanel, "TOPLEFT", 1, -1)
    quickAccent:SetPoint("TOPRIGHT", quickPanel, "TOPRIGHT", -1, -1)
    SetTextureColor(quickAccent, COLORS.gold)

    self.overviewWidgets.quickPanelTitle = Label(quickPanel, "Quick actions", "GameFontNormalLarge",
        "TOPLEFT", quickPanel, "TOPLEFT", 16, -20)
    self.overviewWidgets.quickPanelSubtitle = Label(quickPanel, "Open a workspace directly.",
        "GameFontHighlightSmall", "TOPLEFT", quickPanel, "TOPLEFT", 16, -45, 310)

    local actions = {
        { label = "Enchanting", tab = "enchanting" },
        { label = "Item Catalog", tab = "catalog" },
        { label = "Services", tab = "services" },
        { label = "Provider Profile", tab = "provider" },
    }
    self.overviewWidgets.quickButtons = {}
    for _, action in ipairs(actions) do
        local button = Button(quickPanel, action.label, 145, 32)
        local tab = action.tab
        button:SetScript("OnClick", function() self:ShowTab(tab) end)
        self.overviewWidgets.quickButtons[tab] = button
    end

    self.overviewWidgets.profilePanel = profilePanel
    self.overviewWidgets.quickPanel = quickPanel

    local function LayoutOverview()
        local pageWidth = page:GetWidth() or 0
        if pageWidth < 100 then return end

        local availableWidth = math.max(280, pageWidth - 8)
        local columns = availableWidth >= 740 and 4 or 2
        local cardGap = 10
        local cardHeight = columns == 4 and 112 or 92
        local cardWidth = (availableWidth - 8 - ((columns - 1) * cardGap)) / columns
        local cards = { self.overviewWidgets.provider, self.overviewWidgets.services,
            self.overviewWidgets.offers, self.overviewWidgets.enchants }

        for index, card in ipairs(cards) do
            local column = (index - 1) % columns
            local row = math.floor((index - 1) / columns)
            card.frame:SetSize(cardWidth, cardHeight)
            card.frame:ClearAllPoints()
            card.frame:SetPoint("TOPLEFT", page, "TOPLEFT",
                4 + (column * (cardWidth + cardGap)), -82 - (row * (cardHeight + 10)))
            local textWidth = math.max(90, cardWidth - 26)
            card.heading:SetWidth(textWidth)
            card.value:SetWidth(textWidth)
            card.detail:SetWidth(textWidth)
        end

        local rowCount = math.ceil(#cards / columns)
        local panelsTop = -82 - (rowCount * (cardHeight + 10)) - 14
        local panelGap = 12
        local panelWidth = (availableWidth - 8 - panelGap) / 2
        local panelHeight = 180

        profilePanel:SetSize(panelWidth, panelHeight)
        profilePanel:ClearAllPoints()
        profilePanel:SetPoint("TOPLEFT", page, "TOPLEFT", 4, panelsTop)
        quickPanel:SetSize(panelWidth, panelHeight)
        quickPanel:ClearAllPoints()
        quickPanel:SetPoint("TOPLEFT", page, "TOPLEFT", 4 + panelWidth + panelGap, panelsTop)

        local profileTextWidth = math.max(120, panelWidth - 32)
        self.overviewWidgets.profileName:SetWidth(profileTextWidth)
        self.overviewWidgets.profileNote:SetWidth(profileTextWidth)
        self.overviewWidgets.profileStatus:SetWidth(profileTextWidth)

        local quickTextWidth = math.max(120, panelWidth - 32)
        self.overviewWidgets.quickPanelTitle:SetWidth(quickTextWidth)
        self.overviewWidgets.quickPanelSubtitle:SetWidth(quickTextWidth)

        local buttonGap = 8
        local buttonWidth = math.max(88, (panelWidth - 48) / 2)
        local secondColumn = 16 + buttonWidth + buttonGap
        local buttonPositions = {
            enchanting = { 16, -76 },
            catalog = { secondColumn, -76 },
            services = { 16, -122 },
            provider = { secondColumn, -122 },
        }
        for tab, button in pairs(self.overviewWidgets.quickButtons) do
            local point = buttonPositions[tab]
            button:SetSize(buttonWidth, 32)
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", quickPanel, "TOPLEFT", point[1], point[2])
        end
    end

    page:SetScript("OnSizeChanged", LayoutOverview)
    LayoutOverview()
    return page
end

function ns:RefreshOverviewUI()
    local widgets = self.overviewWidgets
    if not widgets then return end

    local profile = self:GetProfile()
    local provider = profile.provider or {}
    local hasEnchantingProfession = false
    for _, profession in ipairs((self.ProfessionScan and self.ProfessionScan.professions) or {}) do
        if string.lower(tostring(profession.name or "")):find("enchant", 1, true)
            or tonumber(profession.professionID) == 333 then
            hasEnchantingProfession = true
            break
        end
    end

    local enabledServices = 0
    for _, serviceID in ipairs(self.ServiceOrder or {}) do
        local setting = profile.services and profile.services[serviceID]
        local professionAvailable = serviceID ~= "enchanting"
            or not (self.ProfessionScan and self.ProfessionScan.available)
            or hasEnchantingProfession
        if setting and setting.enabled and professionAvailable then
            enabledServices = enabledServices + 1
        end
    end

    for _, setting in pairs(profile.professionServices or {}) do
        if type(setting) == "table" and setting.enabled then enabledServices = enabledServices + 1 end
    end

    local activeOffers = 0
    for _, group in pairs(profile.catalog or {}) do
        for _, setting in pairs(group or {}) do
            if type(setting) == "table" and setting.enabled then activeOffers = activeOffers + 1 end
        end
    end
    for _, setting in pairs(profile.enchantingOffers or {}) do
        if type(setting) == "table" and setting.enabled then activeOffers = activeOffers + 1 end
    end
    for professionKey, offers in pairs(profile.professionRecipeOffers or {}) do
        local professionService = profile.professionServices
            and profile.professionServices[professionKey]
        if professionService and professionService.enabled then
            for _, setting in pairs(offers or {}) do
                if type(setting) == "table" and setting.enabled then
                    activeOffers = activeOffers + 1
                end
            end
        end
    end

    local known = #(self.KnownEnchantingRecipes or {})
    local total = #(self.EnchantingRecipes or {})
    local providerStatus = provider.status or (provider.enabled and "available" or "offline")
    local providerLabel = providerStatus == "available" and "AVAILABLE"
        or providerStatus == "busy" and "BUSY" or "OFFLINE"
    local providerColor = providerStatus == "available" and COLORS.green
        or providerStatus == "busy" and { 0.9, 0.68, 0.34 } or COLORS.red
    widgets.provider.value:SetText(providerLabel)
    widgets.provider.value:SetTextColor(providerColor[1], providerColor[2], providerColor[3])
    widgets.provider.detail:SetText(providerStatus == "offline"
        and "Profile not accepting requests" or "Profile status saved locally")
    widgets.services.value:SetText(tostring(enabledServices))
    widgets.services.detail:SetText("Services and professions enabled")
    widgets.offers.value:SetText(tostring(activeOffers))
    widgets.offers.detail:SetText("Offers marked as visible")
    widgets.enchants.value:SetText(tostring(known) .. " / " .. (total > 0 and tostring(total) or "226"))
    widgets.enchants.detail:SetText("Known Enchanting recipes")

    local name = tostring(provider.displayName or "")
    widgets.profileName:SetText(name ~= "" and name or "No public display name set")
    local note = tostring(provider.note or "")
    widgets.profileNote:SetText(note ~= "" and note or "Add a short note to describe your services.")
    widgets.profileStatus:SetText(provider.enabled
        and "Profile is enabled on this character. Network discovery is not active yet."
        or "Your profile and settings are saved locally on this character.")
end

function ns:CreateServicesPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints(parent)

    Label(page, "Service management", "GameFontNormalLarge", "TOPLEFT", page, "TOPLEFT", 8, -8)
    Label(page, "Mage utilities and every profession learned by this character.",
        "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 8, -32, 650)

    local scroll, child = CreateScrollArea(page, -66, -28)
    self.servicesScroll = scroll
    self.servicesChild = child
    child:SetWidth(700)

    Label(child, "ARCANEDESK", "GameFontNormalSmall",
        "TOPLEFT", child, "TOPLEFT", 8, -10, 300)
        :SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])

    self.serviceRows = {}
    local serviceIcons = {
        foodWater = 587,
        portals = 10059,
    }

    for index, serviceId in ipairs(self.ServiceOrder or {}) do
        local service = self.Services[serviceId]
        if service then
            local row = CreateFrame("Frame", nil, child)
            row:SetSize(690, 116)
            row:SetPoint("TOPLEFT", child, "TOPLEFT", 4, -30 - ((index - 1) * 124))
            Background(row, COLORS.card)
            Outline(row)

            local icon = row:CreateTexture(nil, "ARTWORK")
            icon:SetSize(46, 46)
            icon:SetPoint("TOPLEFT", row, "TOPLEFT", 14, -16)
            SetSpellIcon(icon, serviceIcons[serviceId])

            Label(row, string.upper(service.name), "GameFontNormalSmall",
                "TOPLEFT", row, "TOPLEFT", 76, -16, 340)
                :SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
            local description = Label(row, service.description, "GameFontHighlightSmall",
                "TOPLEFT", row, "TOPLEFT", 76, -40, 390)
            if description.SetMaxLines then description:SetMaxLines(2) end

            local status = Label(row, "OFFLINE", "GameFontNormalSmall",
                "TOPRIGHT", row, "TOPRIGHT", -16, -17, 110)
            status:SetJustifyH("RIGHT")
            local statusDot = row:CreateTexture(nil, "ARTWORK")
            statusDot:SetSize(7, 7)
            statusDot:SetPoint("RIGHT", status, "LEFT", -7, 0)
            statusDot:SetTexture("Interface\Buttons\WHITE8X8")
            if statusDot.SetMask then
                pcall(statusDot.SetMask, statusDot, "Interface\CHARACTERFRAME\TempPortraitAlphaMask")
            end
            statusDot:SetVertexColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3], 1)

            local toggle = Button(row, "Enable service", 126, 25)
            toggle:SetPoint("TOPRIGHT", row, "TOPRIGHT", -16, -45)

            local priceLabel = Label(row, "GENERAL PRICE", "GameFontNormalSmall",
                "BOTTOMLEFT", row, "BOTTOMLEFT", 76, 16, 110)
            priceLabel:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])

            local price = EditBox(row, 135, 48)
            price:SetJustifyH("CENTER")
            price:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 188, 8)

            local save = Button(row, "Save price", 94, 24)
            save:SetPoint("LEFT", price, "RIGHT", 10, 0)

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

            self.serviceRows[id] = {
                row = row, description = description,
                status = status, statusDot = statusDot,
                toggle = toggle, price = price, icon = icon,
            }
        end
    end

    local professionHeaderY = 30 + (#(self.ServiceOrder or {}) * 124) + 20
    self.professionsSectionTitle = Label(child, "PROFESSION SERVICES",
        "GameFontNormalSmall", "TOPLEFT", child, "TOPLEFT", 8, -professionHeaderY, 300)
    self.professionsSectionTitle:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])

    self.professionScanStatus = Label(child, "Detecting this character's professions...",
        "GameFontHighlightSmall", "TOPLEFT", child, "TOPLEFT", 8, -(professionHeaderY + 22), 640)

    self.professionRows = {}
    self.professionEmpty = Label(child,
        "No additional professions detected. Learn a profession or rescan.",
        "GameFontHighlightSmall", "TOPLEFT", child, "TOPLEFT", 12, -(professionHeaderY + 54), 590)

    local rescan = Button(page, "Rescan professions", 142, 24)
    rescan:SetPoint("TOPRIGHT", page, "TOPRIGHT", -8, -8)
    rescan:SetScript("OnClick", function()
        if ns.ScanProfessions then ns:ScanProfessions(false) end
    end)

    self.professionsHeaderY = professionHeaderY
    self:RefreshProfessionServicesUI()
    return page
end

function ns:CreateCatalogPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints(parent)

    Label(page, "Item catalogue", "GameFontNormalLarge", "TOPLEFT", page, "TOPLEFT", 8, -8)
    Label(page, "Manage conjured supplies and destination portals as individual offers.",
        "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 8, -32, 590)

    self.catalogScanStatus = Label(page, "Spellbook scan pending...", "GameFontNormalSmall",
        "TOPLEFT", page, "TOPLEFT", 8, -55, 500)

    local rescan = Button(page, "Rescan", 78, 22)
    rescan:SetPoint("TOPRIGHT", page, "TOPRIGHT", -8, -48)
    rescan:SetScript("OnClick", function()
        if ns.ScanSpellbook then ns:ScanSpellbook() end
    end)

    local scroll, child = CreateScrollArea(page, -112, -28)
    self.catalogScroll = scroll
    self.catalogChild = child
    child:SetWidth(690)

    self.catalogRows = {}
    local categories = {
        { id = "food", label = "Food" },
        { id = "water", label = "Water" },
        { id = "portals", label = "Portals" },
    }
    self.catalogCategoryButtons = {}

    for index, category in ipairs(categories) do
        local button = Button(page, category.label, 116, 26)
        button:SetPoint("TOPLEFT", page, "TOPLEFT", 8 + ((index - 1) * 124), -76)
        local categoryID = category.id
        button:SetScript("OnClick", function()
            self:ShowCatalogCategory(categoryID)
        end)
        self.catalogCategoryButtons[categoryID] = button
    end

    for _, category in ipairs(categories) do
        local categoryID = category.id
        local definitions = self.Catalogs[categoryID] or {}
        self.catalogRows[categoryID] = {}

        for rowIndex, item in ipairs(definitions) do
            local row = CreateFrame("Frame", nil, child)
            row:SetSize(670, 68)
            row:SetPoint("TOPLEFT", child, "TOPLEFT", 4, -4 - ((rowIndex - 1) * 74))
            Background(row, COLORS.card)
            Outline(row)

            local icon = row:CreateTexture(nil, "ARTWORK")
            icon:SetSize(44, 44)
            icon:SetPoint("LEFT", row, "LEFT", 12, 0)
            SetSpellIcon(icon, item.iconSpellID)

            local name = Label(row, item.name, "GameFontNormal",
                "TOPLEFT", row, "TOPLEFT", 68, -13, 174)
            local detail = Label(row, item.detail, "GameFontHighlightSmall",
                "TOPLEFT", row, "TOPLEFT", 68, -35, 174)
            if detail.SetMaxLines then detail:SetMaxLines(2) end

            local detected = Label(row, "UNKNOWN", "GameFontNormalSmall",
                "TOPRIGHT", row, "TOPRIGHT", -12, -10, 104)
            detected:SetJustifyH("RIGHT")

            local offer = Button(row, "Hidden", 78, 24)
            offer:SetPoint("TOPLEFT", row, "TOPLEFT", 260, -22)

            local price = EditBox(row, 112, 48)
            price:SetJustifyH("CENTER")
            price:SetPoint("TOPLEFT", row, "TOPLEFT", 348, -21)

            local save = Button(row, "Save", 62, 24)
            save:SetPoint("TOPLEFT", row, "TOPLEFT", 470, -21)

            local make = SecureMakeButton(row)
            make:SetPoint("TOPLEFT", row, "TOPLEFT", 572, -21)

            local itemKey = item.key
            offer:SetScript("OnClick", function()
                local group = ns:GetProfile().catalog[categoryID]
                ns:SetCatalogItemEnabled(categoryID, itemKey, not group[itemKey].enabled)
            end)

            local function SaveItemPrice()
                ns:SetCatalogItemPrice(categoryID, itemKey, price:GetText())
                price:ClearFocus()
            end
            save:SetScript("OnClick", SaveItemPrice)
            price:SetScript("OnEnterPressed", SaveItemPrice)
            price:SetScript("OnEscapePressed", function(self)
                self:SetText(ns:GetProfile().catalog[categoryID][itemKey].price or "")
                self:ClearFocus()
            end)

            self.catalogRows[categoryID][itemKey] = {
                row = row, icon = icon, iconSpellID = item.iconSpellID,
                name = name, detail = detail, detected = detected,
                offer = offer, price = price, make = make,
            }
        end
    end

    self:ShowCatalogCategory("food")
    return page
end

function ns:ShowCatalogCategory(categoryID)
    if InCombatLockdown and InCombatLockdown() then
        print("|cffffaa55ArcaneDesk:|r Item Catalog navigation is locked during combat; Make buttons remain usable.")
        return
    end
    self.currentCatalogCategory = categoryID

    local definitions = self.Catalogs and self.Catalogs[categoryID] or {}
    for category, rows in pairs(self.catalogRows or {}) do
        for _, widgets in pairs(rows) do
            if category == categoryID then widgets.row:Show() else widgets.row:Hide() end
        end
    end

    if self.catalogChild then
        self.catalogChild:SetHeight(math.max(48, (#definitions * 74) + 8))
        if self.catalogScroll then self.catalogScroll:SetVerticalScroll(0) end
    end
    self:RefreshCatalogUI()
end

function ns:RefreshCatalogUI()
    local profile = self:GetProfile()
    local scan = self.SpellScan

    if self.catalogScanStatus then
        if scan and scan.available then
            self.catalogScanStatus:SetText(scan.message or "Spellbook scanned.")
        else
            self.catalogScanStatus:SetText(scan and scan.message or "Spellbook scan pending...")
        end
    end

    for category, rows in pairs(self.catalogRows or {}) do
        local settings = profile.catalog[category] or {}
        for key, widgets in pairs(rows) do
            local config = settings[key]
            if config then
                SetSpellIcon(widgets.icon, widgets.iconSpellID)
                local available = scan and scan.knownCatalog
                    and scan.knownCatalog[category] and scan.knownCatalog[category][key] == true
                local castSpellID = scan and scan.catalogSpellIDs
                    and scan.catalogSpellIDs[category] and scan.catalogSpellIDs[category][key]
                if available and not castSpellID then castSpellID = widgets.iconSpellID end
                widgets.make:SetMakeSpell(castSpellID, available, widgets.name:GetText())
                widgets.offer:SetText(config.enabled and "Offered" or "Hidden")
                widgets.offer:SetActive(config.enabled == true, true)
                if not widgets.price:HasFocus() then
                    widgets.price:SetText(config.price or "")
                end

                if not scan or not scan.available then
                    widgets.detected:SetText("UNKNOWN")
                    widgets.detected:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
                elseif scan.knownCatalog[category] and scan.knownCatalog[category][key] then
                    widgets.detected:SetText("LEARNED")
                    widgets.detected:SetTextColor(COLORS.green[1], COLORS.green[2], COLORS.green[3])
                elseif (category == "food" and (scan.counts.food or 0) > 0)
                    or (category == "water" and (scan.counts.water or 0) > 0) then
                    widgets.detected:SetText("RANK UNCLEAR")
                    widgets.detected:SetTextColor(0.88, 0.7, 0.42)
                else
                    widgets.detected:SetText("NOT LEARNED")
                    widgets.detected:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
                end
            end
        end
    end

    for category, button in pairs(self.catalogCategoryButtons or {}) do
        local categoryLabel = category == "food" and "Food"
            or category == "water" and "Water" or "Portals"
        button:SetText(categoryLabel)
        button:SetActive(category == self.currentCatalogCategory, true)
    end
end

function ns:CreateSpellbookPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints(parent)

    Label(page, "Spellbook", "GameFontNormalLarge", "TOPLEFT", page, "TOPLEFT", 8, -8)
    Label(page, "Your learned Mage utility spells, grouped by service type.",
        "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 8, -32, 540)

    self.spellbookStatus = Label(page, "Waiting for spellbook scan...", "GameFontNormalSmall",
        "TOPLEFT", page, "TOPLEFT", 8, -57, 670)

    self.spellbookCounts = Label(page, "FOOD 0   ·   WATER 0   ·   PORTALS 0",
        "GameFontNormalSmall", "TOPLEFT", page, "TOPLEFT", 8, -79, 480)
    self.spellbookCounts:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])

    local rescan = Button(page, "Rescan spellbook", 130, 25)
    rescan:SetPoint("TOPRIGHT", page, "TOPRIGHT", -8, -10)
    rescan:SetScript("OnClick", function()
        if ns.ScanSpellbook then ns.ScanSpellbook() end
    end)

    local scroll, child = CreateScrollArea(page, -106, -28)
    self.spellbookScroll = scroll
    self.spellbookChild = child
    child:SetWidth(700)
    self.spellbookRows = {}
    self.spellbookEmpty = Label(child, "No Mage service spells detected yet. Learn a Conjure or Portal spell, then rescan.",
        "GameFontHighlight", "TOPLEFT", child, "TOPLEFT", 12, -14, 580)
    return page
end

function ns:RefreshSpellbookUI()
    local scan = self.SpellScan
    if not self.spellbookStatus then return end

    if scan and scan.available then
        self.spellbookStatus:SetText(scan.message or "Spellbook scan complete.")
    else
        self.spellbookStatus:SetText(scan and scan.message or "Waiting for spellbook scan...")
    end

    local counts = scan and scan.counts or {}
    if self.spellbookCounts then
        self.spellbookCounts:SetText(
            "FOOD  " .. tostring(counts.food or 0)
            .. "     WATER  " .. tostring(counts.water or 0)
            .. "     PORTALS  " .. tostring(counts.portals or 0)
        )
    end

    local spells = scan and scan.relevantSpells or {}
    if #spells == 0 then
        self.spellbookEmpty:Show()
    else
        self.spellbookEmpty:Hide()
    end

    local rowHeight = 78
    for index, spell in ipairs(spells) do
        local row = self.spellbookRows[index]
        if not row then
            row = CreateFrame("Frame", nil, self.spellbookChild)
            row:SetSize(670, 70)
            Background(row, COLORS.card)
            Outline(row)

            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(46, 46)
            row.icon:SetPoint("LEFT", row, "LEFT", 12, 0)

            row.name = Label(row, "", "GameFontNormal", "TOPLEFT", row, "TOPLEFT", 72, -15, 420)
            row.detail = Label(row, "", "GameFontHighlightSmall", "TOPLEFT", row, "TOPLEFT", 72, -39, 410)
            row.category = Label(row, "", "GameFontNormalSmall", "TOPRIGHT", row, "TOPRIGHT", -16, -27, 100)
            row.category:SetJustifyH("RIGHT")

            self.spellbookRows[index] = row
        end

        SetSpellIcon(row.icon, spell.spellID)
        row.name:SetText(spell.name or "Unknown spell")

        local detail = tostring(spell.subName or "")
        if detail == "" then detail = "Known Mage service spell" end
        if tostring(spell.skillLine or "") ~= "" then
            detail = detail .. "  ·  " .. tostring(spell.skillLine)
        end
        row.detail:SetText(detail)

        local category = string.upper(tostring(spell.category or "SERVICE"))
        row.category:SetText(category)
        if spell.category == "food" then
            row.category:SetTextColor(0.86, 0.70, 0.43)
        elseif spell.category == "water" then
            row.category:SetTextColor(0.48, 0.73, 0.92)
        else
            row.category:SetTextColor(COLORS.green[1], COLORS.green[2], COLORS.green[3])
        end

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", self.spellbookChild, "TOPLEFT", 4, -4 - ((index - 1) * rowHeight))
        row:Show()
    end

    for index = #spells + 1, #self.spellbookRows do
        self.spellbookRows[index]:Hide()
    end
    self.spellbookChild:SetHeight(math.max(48, (#spells * rowHeight) + 8))
end

local RARITY_OPTIONS = {
    { quality = 0, label = "Poor" },
    { quality = 1, label = "Common" },
    { quality = 2, label = "Uncommon" },
    { quality = 3, label = "Rare" },
    { quality = 4, label = "Epic" },
    { quality = 5, label = "Legendary" },
    { key = "noOutput", label = "No output" },
}
local function GetRarityFilterKey(option)
    return option.key or option.quality
end
local RARITY_NAMES = {
    [0] = "Poor", [1] = "Common", [2] = "Uncommon",
    [3] = "Rare", [4] = "Epic", [5] = "Legendary",
}
local function GetRecipeQuality(recipe)
    if type(recipe) ~= "table" then return nil end
    local quality = tonumber(recipe.itemQuality)
    if quality == nil and tonumber(recipe.itemID) and ns.GetItemQuality then
        quality = ns:GetItemQuality(recipe.itemID, recipe.itemLink)
        recipe.itemQuality = quality
    end
    return quality
end
local function GetRarityColor(quality)
    local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if color then
        return color.r or color[1] or 1, color.g or color[2] or 1, color.b or color[3] or 1
    end
    local fallback = {
        [0] = { 0.62, 0.62, 0.62 }, [1] = { 1, 1, 1 },
        [2] = { 0.12, 1, 0 }, [3] = { 0, 0.44, 0.87 },
        [4] = { 0.64, 0.21, 0.93 }, [5] = { 1, 0.5, 0 },
    }
    local value = fallback[quality] or COLORS.muted
    return value[1], value[2], value[3]
end
local function SetRecipeRarity(row, recipe)
    local quality = GetRecipeQuality(recipe)
    if quality ~= nil and RARITY_NAMES[quality] then
        local r, g, b = GetRarityColor(quality)
        row.name:SetTextColor(r, g, b)
        row.rarity:SetText(string.upper(RARITY_NAMES[quality]))
        row.rarity:SetTextColor(r, g, b)
    else
        row.name:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3])
        row.rarity:SetText(tonumber(recipe and recipe.itemID) and "LOADING" or "NO OUTPUT")
        row.rarity:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
    end
end
local function SetRarityButtonColor(button, quality)
    local r, g, b = GetRarityColor(quality)
    if button and button.label then button.label:SetTextColor(r, g, b) end
end

local function LayoutFilterButtons(buttons, options, parent, buttonWidth, gap, topOffset, rowHeight, getKey)
    local parentWidth = parent and parent:GetWidth() or 700
    local rightEdge = math.max(16, parentWidth - 8)
    local x = 8
    local row = 0

    for _, option in ipairs(options or {}) do
        local key = getKey and getKey(option) or option.id
        local button = buttons and buttons[key]
        if button then
            local width = button:GetWidth() or buttonWidth
            if x + width > rightEdge and x > 8 then
                row = row + 1
                x = 8
            end
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, topOffset - (row * rowHeight))
            button:Show()
            x = x + width + gap
        end
    end

    return row + 1
end

function ns:CreateEnchantingPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints(parent)

    Label(page, "Enchanting catalogue", "GameFontNormalLarge", "TOPLEFT", page, "TOPLEFT", 8, -8)
    Label(page, "Search recipes, filter by equipment slot and manage the enchants you offer.",
        "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 8, -32, 570)

    self.enchantingStatus = Label(page, "Open Enchanting to scan recipes.", "GameFontNormalSmall",
        "TOPLEFT", page, "TOPLEFT", 8, -56, 500)

    local rescan = Button(page, "Rescan", 78, 23)
    rescan:SetPoint("TOPRIGHT", page, "TOPRIGHT", -8, -8)
    rescan:SetScript("OnClick", function()
        if ns.ScanEnchantingRecipes then
            ns.ScanEnchantingRecipes()
            ns:RefreshUI()
        end
    end)

    Label(page, "SEARCH RECIPES", "GameFontNormalSmall", "TOPLEFT", page, "TOPLEFT", 8, -88)
        :SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
    local search = EditBox(page, 260, 64)
    search:SetPoint("TOPLEFT", page, "TOPLEFT", 112, -82)
    search:SetText("")
    search:SetScript("OnTextChanged", function(self)
        ns.enchantingSearchQuery = string.lower(self:GetText() or "")
        if ns.enchantingScroll then ns.enchantingScroll:SetVerticalScroll(0) end
        ns:RefreshEnchantingUI()
    end)
    self.enchantingSearchBox = search

    local clearSearch = Button(page, "Clear", 64, 24)
    clearSearch:SetPoint("LEFT", search, "RIGHT", 8, 0)
    clearSearch:SetScript("OnClick", function()
        search:SetText("")
        search:ClearFocus()
    end)

    self.enchantingFilters = {}
    local filters = {
        { id = "known", label = "Known" },
        { id = "missing", label = "Missing" },
        { id = "all", label = "All recipes" },
    }

    for index, filter in ipairs(filters) do
        local button = Button(page, filter.label, 116, 26)
        button:SetPoint("TOPLEFT", page, "TOPLEFT", 8 + ((index - 1) * 124), -116)
        local filterID = filter.id
        button:SetScript("OnClick", function()
            self.currentEnchantFilter = filterID
            if self.enchantingScroll then self.enchantingScroll:SetVerticalScroll(0) end
            self:RefreshEnchantingUI()
        end)
        self.enchantingFilters[filterID] = button
    end

    self.enchantingSlotFilters = {}
    local slotFilters = {
        { id = "all", label = "All slots" },
        { id = "Chest", label = "Chest" },
        { id = "Bracers", label = "Bracers" },
        { id = "Cloak", label = "Cloak" },
        { id = "Gloves", label = "Gloves" },
        { id = "Boots", label = "Boots" },
        { id = "Weapon", label = "Weapon" },
        { id = "Two-Handed Weapon", label = "2H Weapon" },
        { id = "Shield", label = "Shield" },
        { id = "Off-Hand", label = "Off-hand" },
        { id = "Necklace", label = "Necklace" },
        { id = "Wands", label = "Wands" },
        { id = "Staves", label = "Staves" },
        { id = "Relics", label = "Relics" },
        { id = "other", label = "Other" },
    }
    self.enchantingSlotFilterOptions = slotFilters

    for _, filter in ipairs(slotFilters) do
        local button = Button(page, filter.label, 80, 22)
        button:SetPoint("TOPLEFT", page, "TOPLEFT", 8, -148)
        local filterID = filter.id
        button:SetScript("OnClick", function()
            self.currentEnchantSlotFilter = filterID
            if self.enchantingScroll then self.enchantingScroll:SetVerticalScroll(0) end
            self:RefreshEnchantingUI()
        end)
        self.enchantingSlotFilters[filterID] = button
    end

    self.enchantingRarityLabel = Label(page, "FILTER BY RARITY · MULTI-SELECT", "GameFontNormalSmall",
        "TOPLEFT", page, "TOPLEFT", 8, -208)
    self.enchantingRarityLabel:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
    self.enchantingRarityButtons = {}
    self.currentEnchantRarityFilters = {}
    for _, option in ipairs(RARITY_OPTIONS) do
        local button = Button(page, option.label, 88, 22)
        button:SetPoint("TOPLEFT", page, "TOPLEFT", 8, -230)
        if option.quality ~= nil then
            SetRarityButtonColor(button, option.quality)
        else
            button.label:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
        end
        local filterKey = GetRarityFilterKey(option)
        button:SetScript("OnClick", function()
            local filters = self.currentEnchantRarityFilters or {}
            if filters[filterKey] then filters[filterKey] = nil else filters[filterKey] = true end
            self.currentEnchantRarityFilters = filters
            if self.enchantingScroll then self.enchantingScroll:SetVerticalScroll(0) end
            self:RefreshEnchantingUI()
        end)
        self.enchantingRarityButtons[filterKey] = button
    end

    self.enchantingResultCount = Label(page, "", "GameFontHighlightSmall",
        "TOPRIGHT", page, "TOPRIGHT", -30, -123, 170)

    local scroll, child = CreateScrollArea(page, -260, -28)
    self.enchantingScroll = scroll
    self.enchantingChild = child
    child:SetWidth(700)
    self.enchantingRows = {}
    self.enchantingEmpty = Label(child, "No recipes in this view. Open Enchanting and press Rescan.",
        "GameFontHighlight", "TOPLEFT", child, "TOPLEFT", 12, -14, 590)
    self.currentEnchantFilter = "known"
    self.currentEnchantSlotFilter = "all"
    self.currentEnchantRarityFilters = {}
    self.enchantingSearchQuery = ""
    return page
end

function ns:RefreshEnchantingUI()
    if not self.enchantingStatus then return end

    local scan = self.EnchantingScan
    local known = self.KnownEnchantingRecipes or {}
    local missing = self.MissingEnchantingRecipes or {}
    local all = self.EnchantingRecipes or {}

    self.enchantingStatus:SetText(scan and scan.message or "Open Enchanting to scan recipes.")

    local complete = scan and scan.complete == true
    if self.enchantingFilters then
        self.enchantingFilters.known:SetText("Known  " .. tostring(#known))
        self.enchantingFilters.missing:SetText(complete and ("Missing  " .. tostring(#missing)) or "Missing  ?")
        self.enchantingFilters.all:SetText("All recipes  " .. tostring(#all))
    end

    local filter = self.currentEnchantFilter or "known"
    for filterID, button in pairs(self.enchantingFilters or {}) do
        button:SetActive(filterID == filter, true)
    end
    local enchantingPage = self.enchantingPage
    local slotRows = LayoutFilterButtons(
        self.enchantingSlotFilters, self.enchantingSlotFilterOptions, enchantingPage,
        80, 6, -148, 28, function(option) return option.id end
    )
    local rarityHeaderY = -148 - (slotRows * 28) - 6
    if self.enchantingRarityLabel then
        self.enchantingRarityLabel:ClearAllPoints()
        self.enchantingRarityLabel:SetPoint("TOPLEFT", enchantingPage, "TOPLEFT", 8, rarityHeaderY)
    end
    local rarityRows = LayoutFilterButtons(
        self.enchantingRarityButtons, RARITY_OPTIONS, enchantingPage,
        88, 6, rarityHeaderY - 20, 28, GetRarityFilterKey
    )

    local rarityFilters = self.currentEnchantRarityFilters or {}
    local rarityFilterActive = next(rarityFilters) ~= nil
    for quality, button in pairs(self.enchantingRarityButtons or {}) do
        button:SetActive(rarityFilters[quality] == true, true)
    end

    local scrollTop = rarityHeaderY - 52 - ((rarityRows - 1) * 28)
    if self.enchantingScroll then
        self.enchantingScroll:ClearAllPoints()
        self.enchantingScroll:SetPoint("TOPLEFT", enchantingPage, "TOPLEFT", 8, scrollTop)
        self.enchantingScroll:SetPoint("BOTTOMRIGHT", enchantingPage, "BOTTOMRIGHT", -28, 8)
    end

    local sourceRecipes
    if filter == "missing" then
        sourceRecipes = missing
    elseif filter == "all" then
        sourceRecipes = all
    else
        sourceRecipes = known
    end

    local query = string.lower(self.enchantingSearchQuery or "")
    local slotFilter = self.currentEnchantSlotFilter or "all"
    local equipmentCategories = {
        Chest = true,
        Bracers = true,
        Cloak = true,
        Gloves = true,
        Boots = true,
        Weapon = true,
        ["Two-Handed Weapon"] = true,
        Shield = true,
        ["Off-Hand"] = true,
        ["Off-Hands"] = true,
        Necklace = true,
        Wands = true,
        Staves = true,
        Relics = true,
    }
    local recipes = {}
    for _, recipe in ipairs(sourceRecipes) do
        local category = tostring(recipe.category or "")
        local slotMatches = slotFilter == "all"
            or (slotFilter == "Off-Hand" and (category == "Off-Hand" or category == "Off-Hands"))
            or (slotFilter == "other" and not equipmentCategories[category])
            or (slotFilter ~= "all" and slotFilter ~= "Off-Hand" and slotFilter ~= "other"
                and category == slotFilter)
        local searchable = string.lower(tostring(recipe.name or ""))
            .. " " .. string.lower(tostring(recipe.englishName or ""))
            .. " " .. string.lower(tostring(recipe.description or ""))
            .. " " .. string.lower(category)
            .. " " .. tostring(recipe.recipeID or "")
            .. " " .. tostring(recipe.spellID or "")
        local matchesQuery = query == "" or searchable:find(query, 1, true) ~= nil
        local recipeQuality = GetRecipeQuality(recipe)
        local hasNoOutput = tonumber(recipe.itemID) == nil
        local matchesRarity = not rarityFilterActive
            or (recipeQuality ~= nil and rarityFilters[recipeQuality] == true)
            or (hasNoOutput and rarityFilters.noOutput == true)
        if slotMatches and matchesQuery and matchesRarity then
            table.insert(recipes, recipe)
        end
    end

    table.sort(recipes, function(a, b)
        local qualityA = GetRecipeQuality(a)
        local qualityB = GetRecipeQuality(b)
        if qualityA ~= qualityB then
            if qualityA == nil then return false end
            if qualityB == nil then return true end
            return qualityA > qualityB
        end
        return string.lower(tostring(a.name or "")) < string.lower(tostring(b.name or ""))
    end)

    if self.enchantingResultCount then
        self.enchantingResultCount:SetText(tostring(#recipes) .. " recipes shown")
    end

    local emptyText
    if #recipes == 0 and query ~= "" then
        emptyText = "No enchants match \"" .. query .. "\"."
    elseif rarityFilterActive then
        emptyText = "No Enchanting recipes match the selected rarity filters."
    elseif filter == "missing" and not complete then
        emptyText = "A complete missing-recipe list is not available. Open Enchanting and press Rescan."
    elseif slotFilter ~= "all" then
        emptyText = "No Enchanting recipes found for " .. slotFilter .. "."
    elseif filter == "missing" then
        emptyText = "No missing Enchanting recipes detected."
    elseif filter == "all" then
        emptyText = "No Enchanting recipes detected."
    else
        emptyText = "No learned Enchanting recipes detected."
    end
    self.enchantingEmpty:SetText(emptyText)

    if #recipes == 0 then
        self.enchantingEmpty:Show()
    else
        self.enchantingEmpty:Hide()
    end

    local rowHeight = 102
    for index, recipe in ipairs(recipes) do
        local row = self.enchantingRows[recipe.key]
        if not row then
            row = CreateFrame("Frame", nil, self.enchantingChild)
            row:SetSize(670, 94)
            Background(row, COLORS.card)
            Outline(row)

            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(44, 44)
            row.icon:SetPoint("LEFT", row, "LEFT", 12, 0)

            row.name = Label(row, "", "GameFontNormal", "TOPLEFT", row, "TOPLEFT", 68, -9, 250)
            row.name:SetHeight(25)
            if row.name.SetMaxLines then row.name:SetMaxLines(2) end

            row.tooltip = CreateFrame("Button", nil, row)
            row.tooltip:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
            row.tooltip:SetSize(324, 94)
            row.tooltip:SetFrameLevel(row:GetFrameLevel() + 5)
            BindRecipeTooltip(row.tooltip)

            row.description = Label(row, "", "GameFontHighlightSmall", "TOPLEFT", row, "TOPLEFT", 68, -34, 250)
            row.description:SetHeight(25)
            if row.description.SetMaxLines then row.description:SetMaxLines(2) end

            row.meta = Label(row, "", "GameFontNormalSmall", "TOPLEFT", row, "TOPLEFT", 68, -62, 250)
            row.meta:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])

            row.state = Label(row, "", "GameFontNormalSmall", "TOPRIGHT", row, "TOPRIGHT", -16, -13, 112)
            row.state:SetJustifyH("RIGHT")
            row.rarity = Label(row, "", "GameFontNormalSmall",
                "TOPLEFT", row, "TOPLEFT", 68, -78, 120)
            row.rarity:SetJustifyH("LEFT")

            row.offer = Button(row, "Hidden", 78, 24)
            row.offer:SetPoint("TOPLEFT", row, "TOPLEFT", 340, -42)
            row.price = EditBox(row, 112, 48)
            row.price:SetJustifyH("CENTER")
            row.price:SetPoint("TOPLEFT", row, "TOPLEFT", 428, -41)
            row.save = Button(row, "Save", 62, 24)
            row.save:SetPoint("TOPLEFT", row, "TOPLEFT", 548, -41)

            local recipeKey = recipe.key
            row.offer:SetScript("OnClick", function()
                local config = ns:GetEnchantingOffer(recipeKey)
                ns:SetEnchantingOfferEnabled(recipeKey, not config.enabled)
            end)

            local function SavePrice()
                ns:SetEnchantingOfferPrice(recipeKey, row.price:GetText())
                row.price:ClearFocus()
            end
            row.save:SetScript("OnClick", SavePrice)
            row.price:SetScript("OnEnterPressed", SavePrice)
            row.price:SetScript("OnEscapePressed", function(self)
                self:SetText(ns:GetEnchantingOffer(recipeKey).price or "")
                self:ClearFocus()
            end)

            self.enchantingRows[recipe.key] = row
        end

        row.name:SetText(recipe.name)
        row.description:SetText(recipe.description or "")
        SetRecipeTooltip(row.tooltip, recipe)
        row.meta:SetText(
            tostring(recipe.category or "Recipe") .. "  ·  Skill " .. tostring(recipe.skill or "?")
        )
        SetRecipeRarity(row, recipe)
        SetSpellIcon(row.icon, recipe.spellID or recipe.recipeID)

        if recipe.learned == true then
            local config = self:GetEnchantingOffer(recipe.key)
            row.state:SetText("KNOWN")
            row.state:SetTextColor(COLORS.green[1], COLORS.green[2], COLORS.green[3])
            row.offer:Show()
            row.price:Show()
            row.save:Show()
            row.offer:SetText(config.enabled and "Offered" or "Hidden")
            row.offer:SetActive(config.enabled == true, true)
            if not row.price:HasFocus() then
                row.price:SetText(config.price or "")
            end
        elseif recipe.learned == false then
            row.state:SetText("MISSING")
            row.state:SetTextColor(0.88, 0.70, 0.42)
            row.offer:Hide()
            row.price:Hide()
            row.save:Hide()
        else
            row.state:SetText("UNKNOWN")
            row.state:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
            row.offer:Hide()
            row.price:Hide()
            row.save:Hide()
        end

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", self.enchantingChild, "TOPLEFT", 4, -4 - ((index - 1) * rowHeight))
        row:Show()
    end

    local visibleKeys = {}
    for _, recipe in ipairs(recipes) do visibleKeys[recipe.key] = true end
    for key, row in pairs(self.enchantingRows) do
        if not visibleKeys[key] then row:Hide() end
    end

    self.enchantingChild:SetHeight(math.max(48, (#recipes * rowHeight) + 8))
end

function ns:CreateProfessionCatalogPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints(parent)
    self.professionsWorkspacePage = page

    Label(page, "Profession catalogue", "GameFontNormalLarge",
        "TOPLEFT", page, "TOPLEFT", 8, -8)
    self.professionCatalogStatus = Label(page, "Detecting trained professions...",
        "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 8, -32, 650)

    self.professionCatalogOpenButton = Button(page, "Open profession", 150, 25)
    self.professionCatalogOpenButton:SetPoint("TOPRIGHT", page, "TOPRIGHT", -8, -8)
    self.professionCatalogOpenButton:Hide()

    Label(page, "PRIMARY PROFESSIONS", "GameFontNormalSmall",
        "TOPLEFT", page, "TOPLEFT", 8, -64)
        :SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
    Label(page, "SECONDARY PROFESSIONS", "GameFontNormalSmall",
        "TOPLEFT", page, "TOPLEFT", 8, -110)
        :SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])

    self.professionPrimaryButtons = {}
    self.professionSecondaryButtons = {}

    local workspace = CreateFrame("Frame", nil, page)
    workspace:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -154)
    workspace:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 0)
    self.professionsWorkspaceContent = workspace

    local catalogue = CreateFrame("Frame", nil, workspace)
    catalogue:SetAllPoints(workspace)
    self.professionCatalogPage = catalogue

    Label(catalogue, "SEARCH RECIPES", "GameFontNormalSmall",
        "TOPLEFT", catalogue, "TOPLEFT", 8, -12)
        :SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
    local search = EditBox(catalogue, 260, 64)
    search:SetPoint("TOPLEFT", catalogue, "TOPLEFT", 112, -6)
    search:SetText("")
    search:SetScript("OnTextChanged", function(self)
        ns.professionCatalogSearchQuery = string.lower(self:GetText() or "")
        if ns.professionCatalogScroll then ns.professionCatalogScroll:SetVerticalScroll(0) end
        ns:RefreshProfessionCatalogUI()
    end)
    self.professionCatalogSearchBox = search

    local clearSearch = Button(catalogue, "Clear", 64, 24)
    clearSearch:SetPoint("LEFT", search, "RIGHT", 8, 0)
    clearSearch:SetScript("OnClick", function()
        search:SetText("")
        search:ClearFocus()
    end)

    Label(catalogue, "FILTER BY SLOT", "GameFontNormalSmall",
        "TOPLEFT", catalogue, "TOPLEFT", 8, -42)
        :SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
    self.professionCatalogSlotButtons = {}

    self.professionCatalogRarityLabel = Label(catalogue, "FILTER BY RARITY · MULTI-SELECT",
        "GameFontNormalSmall", "TOPLEFT", catalogue, "TOPLEFT", 8, -125)
    self.professionCatalogRarityLabel:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
    self.professionCatalogRarityButtons = {}
    self.currentProfessionRarityFilters = {}
    for index, option in ipairs(RARITY_OPTIONS) do
        local button = Button(catalogue, option.label, 88, 22)
        if option.quality ~= nil then
            SetRarityButtonColor(button, option.quality)
        else
            button.label:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
        end
        local filterKey = GetRarityFilterKey(option)
        button:SetScript("OnClick", function()
            local filters = self.currentProfessionRarityFilters or {}
            if filters[filterKey] then filters[filterKey] = nil else filters[filterKey] = true end
            self.currentProfessionRarityFilters = filters
            if self.professionCatalogScroll then self.professionCatalogScroll:SetVerticalScroll(0) end
            self:RefreshProfessionCatalogUI()
        end)
        self.professionCatalogRarityButtons[filterKey] = button
    end

    self.professionCatalogFilters = {}
    local filterIDs = {
        { id = "known", label = "Known" },
        { id = "missing", label = "Missing" },
        { id = "all", label = "All loaded" },
    }
    for index, filter in ipairs(filterIDs) do
        local button = Button(catalogue, filter.label, 104, 24)
        local filterID = filter.id
        button:SetScript("OnClick", function()
            self.currentProfessionRecipeFilter = filterID
            if self.professionCatalogScroll then self.professionCatalogScroll:SetVerticalScroll(0) end
            self:RefreshProfessionCatalogUI()
        end)
        self.professionCatalogFilters[filterID] = button
    end

    self.professionCatalogCount = Label(catalogue, "0 recipes shown",
        "GameFontHighlightSmall", "TOPRIGHT", catalogue, "TOPRIGHT", -30, -122, 170)
    self.professionCatalogCount:SetJustifyH("RIGHT")

    local scroll, child = CreateScrollArea(catalogue, -160, -28)
    self.professionCatalogScroll = scroll
    self.professionCatalogChild = child
    child:SetWidth(700)
    self.professionCatalogRows = {}
    self.professionCatalogEmpty = Label(child,
        "No recipe data yet. Open & scan the selected profession from Services.",
        "GameFontHighlightSmall", "TOPLEFT", child, "TOPLEFT", 14, -18, 620)
    self.currentProfessionRecipeFilter = "known"
    self.currentProfessionSlotFilter = "all"
    self.professionCatalogSearchQuery = ""

    self.enchantingPage = self:CreateEnchantingPage(workspace)
    self.enchantingPage:Hide()
    return page
end

function ns:CreateProviderPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints(parent)

    Label(page, "Provider profile", "GameFontNormalLarge", "TOPLEFT", page, "TOPLEFT", 8, -8)
    Label(page, "Build the profile customers will see when provider discovery is enabled.",
        "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 8, -32, 650)

    local providerScroll, providerContent = CreateScrollArea(page, -66, -28)
    providerScroll:EnableMouseWheel(true)
    providerScroll:SetScript("OnMouseWheel", function(self, delta)
        local step = math.max(40, (self:GetHeight() or 200) * 0.2)
        local current = self:GetVerticalScroll() or 0
        local maximum = self:GetVerticalScrollRange() or 0
        self:SetVerticalScroll(math.max(0, math.min(maximum, current - (delta * step))))
    end)
    providerContent:SetSize(720, 520)

    local editor = CreatePanel(providerContent, 330, 420, 8, -8, COLORS.card)
    local editorAccent = editor:CreateTexture(nil, "ARTWORK")
    editorAccent:SetHeight(2)
    editorAccent:SetPoint("TOPLEFT", editor, "TOPLEFT", 1, -1)
    editorAccent:SetPoint("TOPRIGHT", editor, "TOPRIGHT", -1, -1)
    SetTextureColor(editorAccent, COLORS.gold)

    Label(editor, "PROFILE DETAILS", "GameFontNormalSmall", "TOPLEFT", editor, "TOPLEFT", 16, -22, 280)
        :SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])

    Label(editor, "Public display name", "GameFontNormal", "TOPLEFT", editor, "TOPLEFT", 16, -62)
    local displayName = EditBox(editor, 220, 48)
    displayName:SetPoint("TOPLEFT", editor, "TOPLEFT", 16, -88)

    local saveName = Button(editor, "Save", 64, 25)
    saveName:SetPoint("LEFT", displayName, "RIGHT", 8, 0)
    local function SaveName()
        ns:SetProviderDisplayName(displayName:GetText())
        displayName:ClearFocus()
    end
    saveName:SetScript("OnClick", SaveName)
    displayName:SetScript("OnEnterPressed", SaveName)
    displayName:SetScript("OnEscapePressed", function(self)
        self:SetText(ns:GetProfile().provider.displayName or "")
        self:ClearFocus()
    end)

    Label(editor, "Short provider note", "GameFontNormal", "TOPLEFT", editor, "TOPLEFT", 16, -145)
    local note = EditBox(editor, 290, 100)
    note:SetPoint("TOPLEFT", editor, "TOPLEFT", 16, -171)

    local saveNote = Button(editor, "Save note", 100, 25)
    saveNote:SetPoint("TOPLEFT", editor, "TOPLEFT", 16, -207)
    local function SaveNote()
        ns:SetProviderNote(note:GetText())
        note:ClearFocus()
    end
    saveNote:SetScript("OnClick", SaveNote)
    note:SetScript("OnEnterPressed", SaveNote)
    note:SetScript("OnEscapePressed", function(self)
        self:SetText(ns:GetProfile().provider.note or "")
        self:ClearFocus()
    end)

    AddSectionDivider(editor, -250)
    Label(editor, "AVAILABILITY", "GameFontNormalSmall", "TOPLEFT", editor, "TOPLEFT", 16, -272)
        :SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
    Label(editor, "Choose the status shown on your provider profile.",
        "GameFontHighlightSmall", "TOPLEFT", editor, "TOPLEFT", 16, -294, 285)

    local statusButtons = {}
    local statusOptions = {
        { id = "available", label = "Available", width = 92 },
        { id = "busy", label = "Busy", width = 76 },
        { id = "offline", label = "Offline", width = 82 },
    }
    local x = 16
    for _, option in ipairs(statusOptions) do
        local button = Button(editor, option.label, option.width, 28)
        button:SetPoint("TOPLEFT", editor, "TOPLEFT", x, -328)
        local status = option.id
        button:SetScript("OnClick", function()
            ns:SetProviderStatus(status)
        end)
        statusButtons[status] = button
        x = x + option.width + 6
    end

    Label(editor, "Your profile is shared when a group, guild or direct scan reaches this character.",
        "GameFontHighlightSmall", "BOTTOMLEFT", editor, "BOTTOMLEFT", 16, 18, 290)

    local preview = CreatePanel(providerContent, 350, 500, 354, -8, COLORS.panel)
    local previewAccent = preview:CreateTexture(nil, "ARTWORK")
    previewAccent:SetHeight(2)
    previewAccent:SetPoint("TOPLEFT", preview, "TOPLEFT", 1, -1)
    previewAccent:SetPoint("TOPRIGHT", preview, "TOPRIGHT", -1, -1)
    SetTextureColor(previewAccent, COLORS.gold)

    Label(preview, "PUBLIC PROFILE PREVIEW", "GameFontNormalSmall",
        "TOPLEFT", preview, "TOPLEFT", 16, -22, 310)
        :SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])

    local previewName = Label(preview, "Your Mage name", "GameFontNormalLarge",
        "TOPLEFT", preview, "TOPLEFT", 16, -62, 310)
    local previewStatusDot = preview:CreateTexture(nil, "ARTWORK")
    previewStatusDot:SetSize(7, 7)
    previewStatusDot:SetPoint("TOPLEFT", preview, "TOPLEFT", 17, -91)
    previewStatusDot:SetTexture("Interface\\Buttons\\WHITE8X8")
    if previewStatusDot.SetMask then
        pcall(previewStatusDot.SetMask, previewStatusDot, "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
    end
    previewStatusDot:SetVertexColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3], 1)
    local previewStatus = Label(preview, "OFFLINE", "GameFontNormalSmall",
        "TOPLEFT", preview, "TOPLEFT", 30, -92, 296)
    local previewNote = Label(preview, "Your provider note will appear here.",
        "GameFontHighlightSmall", "TOPLEFT", preview, "TOPLEFT", 16, -119, 310)
    if previewNote.SetMaxLines then previewNote:SetMaxLines(3) end

    AddSectionDivider(preview, -174)
    Label(preview, "SERVICES", "GameFontNormalSmall",
        "TOPLEFT", preview, "TOPLEFT", 16, -196, 300)
        :SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])

    local previewRows = {}
    local rowY = -224
    for _, serviceID in ipairs(self.ServiceOrder or {}) do
        local service = self.Services[serviceID]
        if service then
            local row = CreateFrame("Frame", nil, preview)
            row:SetSize(318, 42)
            row:SetPoint("TOPLEFT", preview, "TOPLEFT", 16, rowY)

            local name = Label(row, service.name, "GameFontNormal",
                "LEFT", row, "LEFT", 0, 0, 185)
            local price = Label(row, "Not offered", "GameFontHighlightSmall",
                "RIGHT", row, "RIGHT", 0, 0, 115)
            price:SetJustifyH("RIGHT")
            previewRows[serviceID] = { frame = row, name = name, price = price }
            rowY = rowY - 48
        end
    end

    local previewProfessions = Label(preview, "No additional profession services enabled.",
        "GameFontHighlightSmall", "BOTTOMLEFT", preview, "BOTTOMLEFT", 16, 104, 318)
    previewProfessions:SetHeight(36)
    if previewProfessions.SetMaxLines then previewProfessions:SetMaxLines(3) end

    local previewFooterDivider = preview:CreateTexture(nil, "ARTWORK")
    previewFooterDivider:SetColorTexture(0.45, 0.45, 0.45, 0.35)
    previewFooterDivider:SetHeight(1)
    previewFooterDivider:SetPoint("BOTTOMLEFT", preview, "BOTTOMLEFT", 8, 82)
    previewFooterDivider:SetPoint("BOTTOMRIGHT", preview, "BOTTOMRIGHT", -8, 82)

    local previewFooter = Label(preview, "DISCOVERY · SHARED WHEN YOU ARE AVAILABLE OR BUSY",
        "GameFontNormalSmall", "BOTTOMLEFT", preview, "BOTTOMLEFT", 16, 18, 315)
    previewFooter:SetHeight(26)
    previewFooter:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])

    local function ResizeProviderPanels(visibleServiceCount)
        local rowHeight = 42
        local rowSpacing = 48
        local lastRowBottom = visibleServiceCount > 0
            and (224 + ((visibleServiceCount - 1) * rowSpacing) + rowHeight) or 224
        -- The preview keeps enough height for all services, profession notes and footer.
        -- Short windows scroll this content instead of allowing it to escape the main frame.
        local previewHeight = math.max(420, lastRowBottom + 154)
        local editorHeight = 420

        local pageWidth = page:GetWidth() or 760
        local availableWidth = math.max(330, pageWidth - 48)
        local stacked = availableWidth < 720
        local contentWidth = stacked and availableWidth or math.max(720, availableWidth)
        providerContent:SetWidth(contentWidth)

        local editorWidth = stacked and math.max(314, availableWidth - 16) or 330
        local previewWidth = stacked and math.max(314, availableWidth - 16) or 350
        editor:ClearAllPoints()
        preview:ClearAllPoints()
        editor:SetSize(editorWidth, editorHeight)
        preview:SetSize(previewWidth, previewHeight)

        if stacked then
            editor:SetPoint("TOPLEFT", providerContent, "TOPLEFT", 8, -8)
            preview:SetPoint("TOPLEFT", providerContent, "TOPLEFT", 8, -(editorHeight + 24))
        else
            editor:SetPoint("TOPLEFT", providerContent, "TOPLEFT", 8, -8)
            preview:SetPoint("TOPLEFT", providerContent, "TOPLEFT", 354, -8)
        end

        local rowWidth = math.max(286, previewWidth - 32)
        for _, row in pairs(previewRows) do
            row.frame:SetWidth(rowWidth)
            row.name:SetWidth(math.max(150, rowWidth - 125))
            row.price:SetWidth(115)
        end
        previewName:SetWidth(math.max(240, previewWidth - 32))
        previewStatus:SetWidth(math.max(220, previewWidth - 54))
        previewNote:SetWidth(math.max(240, previewWidth - 32))
        previewProfessions:SetWidth(math.max(240, previewWidth - 32))
        previewFooter:SetWidth(math.max(240, previewWidth - 32))

        local contentHeight
        if stacked then
            contentHeight = editorHeight + 24 + previewHeight + 16
        else
            contentHeight = math.max(editorHeight, previewHeight) + 16
        end
        providerContent:SetHeight(contentHeight)

        local current = providerScroll:GetVerticalScroll() or 0
        local maximum = providerScroll:GetVerticalScrollRange() or 0
        providerScroll:SetVerticalScroll(math.max(0, math.min(current, maximum)))
    end

    page:SetScript("OnSizeChanged", function()
        local visibleCount = 0
        for _, serviceID in ipairs(ns.ServiceOrder or {}) do
            local row = previewRows[serviceID]
            if row and row.frame:IsShown() then visibleCount = visibleCount + 1 end
        end
        ResizeProviderPanels(visibleCount)
    end)
    ResizeProviderPanels(0)

    self.providerWidgets = {
        displayName = displayName,
        note = note,
        statusButtons = statusButtons,
        previewName = previewName,
        previewStatus = previewStatus,
        previewStatusDot = previewStatusDot,
        previewNote = previewNote,
        previewRows = previewRows,
        previewProfessions = previewProfessions,
        previewPanel = preview,
        resizePanels = ResizeProviderPanels,
    }
    return page
end

function ns:CreateProviderDiscoveryPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints(parent)
    self.discoveryRows = {}

    Label(page, "Find Providers", "GameFontNormalLarge", "TOPLEFT", page, "TOPLEFT", 8, -8)
    Label(page, "Find other ArcaneDesk players through your group, guild or a direct character scan.",
        "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 8, -32, 660)

    self.discoveryStatusText = Label(page, "No discovery scan has been run this session.",
        "GameFontNormalSmall", "TOPLEFT", page, "TOPLEFT", 8, -56, 650)

    local scanGroup = Button(page, "Scan Group", 112, 26)
    scanGroup:SetPoint("TOPLEFT", page, "TOPLEFT", 8, -78)
    scanGroup:SetScript("OnClick", function()
        local channel = (IsInRaid and IsInRaid()) and "RAID" or "PARTY"
        ns:StartProviderDiscovery(channel)
    end)

    local scanGuild = Button(page, "Scan Guild", 112, 26)
    scanGuild:SetPoint("LEFT", scanGroup, "RIGHT", 8, 0)
    scanGuild:SetScript("OnClick", function()
        ns:StartProviderDiscovery("GUILD")
    end)

    local clear = Button(page, "Clear", 72, 26)
    clear:SetPoint("LEFT", scanGuild, "RIGHT", 8, 0)
    clear:SetScript("OnClick", function()
        ns:ClearDiscoveredProviders()
    end)

    Label(page, "DIRECT PLAYER", "GameFontNormalSmall",
        "TOPLEFT", page, "TOPLEFT", 8, -116, 120)
        :SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])

    self.discoveryTarget = EditBox(page, 170, 48)
    self.discoveryTarget:SetPoint("TOPLEFT", page, "TOPLEFT", 126, -110)
    self.discoveryTarget:SetText("")

    local scanPlayer = Button(page, "Scan Player", 104, 26)
    scanPlayer:SetPoint("LEFT", self.discoveryTarget, "RIGHT", 8, 0)
    local function ScanDirectPlayer()
        local target = self.discoveryTarget:GetText()
        ns:StartProviderDiscovery("WHISPER", target)
        self.discoveryTarget:ClearFocus()
    end
    scanPlayer:SetScript("OnClick", ScanDirectPlayer)
    self.discoveryTarget:SetScript("OnEnterPressed", ScanDirectPlayer)

    local scroll, child = CreateScrollArea(page, -148, -28)
    self.discoveryScroll = scroll
    self.discoveryChild = child
    child:SetWidth(700)

    self.discoveryEmpty = Label(child,
        "No providers found yet. Scan your group or guild, or enter a character name above.",
        "GameFontHighlightSmall", "TOPLEFT", child, "TOPLEFT", 14, -18, 620)
    return page
end

function ns:RefreshProviderDiscoveryUI()
    if not self.discoveryChild then return end

    local providers = {}
    for key, provider in pairs(self.discoveredProviders or {}) do
        provider.key = key
        providers[#providers + 1] = provider
    end
    table.sort(providers, function(a, b)
        return (tonumber(a.lastSeen) or 0) > (tonumber(b.lastSeen) or 0)
    end)

    if self.discoveryStatusText then
        self.discoveryStatusText:SetText(self.discoveryStatus
            or "Scan your group or guild to find providers.")
    end
    if self.discoveryEmpty then
        if #providers == 0 then self.discoveryEmpty:Show() else self.discoveryEmpty:Hide() end
    end

    local visible = {}
    local rowHeight = 112
    for index, provider in ipairs(providers) do
        local key = tostring(provider.key)
        visible[key] = true
        local row = self.discoveryRows[key]
        if not row then
            row = CreateFrame("Frame", nil, self.discoveryChild)
            row:SetSize(670, 104)
            Background(row, COLORS.card)
            Outline(row)

            row.name = Label(row, "", "GameFontNormal",
                "TOPLEFT", row, "TOPLEFT", 14, -12, 430)
            row.character = Label(row, "", "GameFontHighlightSmall",
                "TOPLEFT", row, "TOPLEFT", 14, -34, 430)
            row.note = Label(row, "", "GameFontHighlightSmall",
                "TOPLEFT", row, "TOPLEFT", 14, -53, 630)
            row.note:SetHeight(18)
            if row.note.SetMaxLines then row.note:SetMaxLines(1) end
            row.professions = Label(row, "", "GameFontNormalSmall",
                "TOPLEFT", row, "TOPLEFT", 14, -72, 630)
            row.offers = Label(row, "", "GameFontNormalSmall",
                "TOPLEFT", row, "TOPLEFT", 14, -87, 630)

            row.status = Label(row, "", "GameFontNormalSmall",
                "TOPRIGHT", row, "TOPRIGHT", -14, -13, 110)
            row.status:SetJustifyH("RIGHT")

            row.requestButton = Button(row, "Request", 82, 23)
            row.requestButton:SetPoint("TOPRIGHT", row, "TOPRIGHT", -14, -39)
            self.discoveryRows[key] = row
        end

        row.name:SetText(tostring(provider.displayName or provider.player or "Unknown provider"))
        local elapsed = math.max(0, math.floor((GetTime and GetTime() or 0) - (tonumber(provider.lastSeen) or 0)))
        local seenText = elapsed < 60 and (tostring(elapsed) .. "s ago")
            or (tostring(math.floor(elapsed / 60)) .. "m ago")
        row.character:SetText("CHARACTER  ·  " .. tostring(provider.player or key) .. "  ·  LAST SEEN " .. seenText)
        row.note:SetText(provider.note ~= "" and provider.note or "No provider note.")
        row.professions:SetText("PROFESSIONS  ·  "
            .. (provider.professions ~= "" and tostring(provider.professions) or "Not listed"))
        row.offers:SetText("OFFERS  ·  "
            .. (provider.offers ~= "" and tostring(provider.offers) or "No active offers listed"))

        local status = provider.status == "busy" and "BUSY"
            or provider.status == "offline" and "OFFLINE" or "AVAILABLE"
        local color = provider.status == "busy" and { 0.9, 0.68, 0.34 }
            or provider.status == "offline" and COLORS.muted or COLORS.green
        row.status:SetText(status)
        row.status:SetTextColor(color[1], color[2], color[3])
        row.requestButton:SetScript("OnClick", function()
            if ns.PrepareOnlineOrder then
                ns:PrepareOnlineOrder(provider.player or key)
            end
        end)
        row.requestButton:SetShown(provider.status ~= "offline")

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", self.discoveryChild, "TOPLEFT", 4, -4 - ((index - 1) * rowHeight))
        row:Show()
    end

    for key, row in pairs(self.discoveryRows) do
        if not visible[key] then row:Hide() end
    end
    self.discoveryChild:SetHeight(math.max(48, (#providers * rowHeight) + 8))
end

function ns:PrepareOnlineOrder(providerName)
    if not self.orderFormWidgets then
        return false
    end
    local fields = self.orderFormWidgets
    fields.buyer:SetText(tostring(providerName or ""))
    fields.service:SetText("")
    fields.request:SetText("")
    fields.price:SetText("")
    if self.ordersFormStatus then
        self.ordersFormStatus:SetText("Online request for " .. tostring(providerName) .. ". Enter the service and details, then choose Send Online.")
        self.ordersFormStatus:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
    end
    self:ShowTab("orders")
    fields.service:SetFocus()
    return true
end

function ns:CreateOrdersPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints(parent)

    Label(page, "Orders & requests", "GameFontNormalLarge", "TOPLEFT", page, "TOPLEFT", 8, -8)
    Label(page, "Manage incoming service requests and track each order through completion.",
        "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 8, -32, 650)

    self.ordersPage = page
    local form = CreatePanel(page, 690, 178, 6, -62, COLORS.card)
    self.ordersFormPanel = form
    local formAccent = form:CreateTexture(nil, "ARTWORK")
    formAccent:SetHeight(2)
    formAccent:SetPoint("TOPLEFT", form, "TOPLEFT", 1, -1)
    formAccent:SetPoint("TOPRIGHT", form, "TOPRIGHT", -1, -1)
    SetTextureColor(formAccent, COLORS.gold)

    Label(form, "NEW ORDER REQUEST", "GameFontNormalSmall",
        "TOPLEFT", form, "TOPLEFT", 12, -16, 200)
        :SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])

    local buyerLabel = Label(form, "PROVIDER / CUSTOMER", "GameFontNormalSmall",
        "TOPLEFT", form, "TOPLEFT", 12, -43, 145)
    buyerLabel:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
    local buyer = EditBox(form, 152, 48)
    buyer:SetPoint("TOPLEFT", form, "TOPLEFT", 12, -66)
    buyer:SetText("")

    local serviceLabel = Label(form, "SERVICE", "GameFontNormalSmall",
        "TOPLEFT", form, "TOPLEFT", 178, -43, 145)
    serviceLabel:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
    local service = EditBox(form, 154, 64)
    service:SetPoint("TOPLEFT", form, "TOPLEFT", 178, -66)
    service:SetText("")

    local priceLabel = Label(form, "PRICE", "GameFontNormalSmall",
        "TOPLEFT", form, "TOPLEFT", 346, -43, 100)
    priceLabel:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
    local price = EditBox(form, 110, 24)
    price:SetPoint("TOPLEFT", form, "TOPLEFT", 346, -66)
    price:SetText("")

    local requestLabel = Label(form, "REQUEST DETAILS", "GameFontNormalSmall",
        "TOPLEFT", form, "TOPLEFT", 12, -104, 250)
    requestLabel:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
    local request = EditBox(form, 470, 120)
    request:SetPoint("TOPLEFT", form, "TOPLEFT", 12, -128)
    request:SetText("")

    local addOrder = Button(form, "Add Local", 88, 27)
    addOrder:SetPoint("TOPLEFT", form, "TOPLEFT", 492, -128)
    local sendOnline = Button(form, "Send Online", 98, 27)
    sendOnline:SetPoint("TOPLEFT", form, "TOPLEFT", 586, -128)

    self.ordersFormStatus = Label(form,
        "Send an online request to a discovered provider, or add a local test order.",
        "GameFontHighlightSmall", "BOTTOMLEFT", form, "BOTTOMLEFT", 12, 8, 650)

    self.orderFormWidgets = {
        buyer = buyer, service = service, price = price, request = request,
        buyerLabel = buyerLabel, serviceLabel = serviceLabel, priceLabel = priceLabel,
        requestLabel = requestLabel, addOrder = addOrder, sendOnline = sendOnline,
    }

    addOrder:SetScript("OnClick", function()
        local ok, result = ns:CreateLocalOrder(
            buyer:GetText(), service:GetText(), request:GetText(), price:GetText()
        )
        if ok then
            buyer:SetText("")
            service:SetText("")
            request:SetText("")
            price:SetText("")
            buyer:ClearFocus()
            service:ClearFocus()
            request:ClearFocus()
            price:ClearFocus()
            self.ordersFormStatus:SetText("Local order added to the inbox.")
            self.ordersFormStatus:SetTextColor(COLORS.green[1], COLORS.green[2], COLORS.green[3])
        else
            self.ordersFormStatus:SetText(tostring(result))
            self.ordersFormStatus:SetTextColor(COLORS.red[1], COLORS.red[2], COLORS.red[3])
        end
    end)

    sendOnline:SetScript("OnClick", function()
        local ok, result = ns:SendOnlineOrder(
            buyer:GetText(), service:GetText(), request:GetText(), price:GetText()
        )
        if ok then
            self.ordersFormStatus:SetText("Online request sent to " .. tostring(buyer:GetText()) .. ".")
            self.ordersFormStatus:SetTextColor(COLORS.green[1], COLORS.green[2], COLORS.green[3])
            service:SetText("")
            request:SetText("")
            price:SetText("")
            buyer:ClearFocus()
            service:ClearFocus()
            request:ClearFocus()
            price:ClearFocus()
        else
            self.ordersFormStatus:SetText(tostring(result))
            self.ordersFormStatus:SetTextColor(COLORS.red[1], COLORS.red[2], COLORS.red[3])
        end
    end)

    self.orderFilters = {}
    local filters = {
        { id = "all", label = "All orders" },
        { id = "active", label = "Accepted" },
        { id = "history", label = "History" },
    }
    self.orderFilterOptions = filters
    for index, filter in ipairs(filters) do
        local button = Button(page, filter.label, 112, 26)
        button:SetPoint("TOPLEFT", page, "TOPLEFT", 8 + ((index - 1) * 120), -256)
        local filterID = filter.id
        button:SetScript("OnClick", function()
            self.currentOrderFilter = filterID
            if self.ordersScroll then self.ordersScroll:SetVerticalScroll(0) end
            self:RefreshOrdersUI()
        end)
        self.orderFilters[filterID] = button
    end

    self.orderCount = Label(page, "0 orders", "GameFontHighlightSmall",
        "TOPRIGHT", page, "TOPRIGHT", -30, -262, 210)
    self.orderCount:SetJustifyH("RIGHT")

    local scroll, child = CreateScrollArea(page, -292, -28)
    self.ordersScroll = scroll
    self.ordersChild = child
    child:SetWidth(700)
    self.orderRows = {}

    self.historyPeriod = self.historyPeriod or "all"
    self.historyPeriodButtons = {}
    local historyPeriods = {
        { id = "today", label = "Today", width = 76 },
        { id = "week", label = "Last 7 Days", width = 96 },
        { id = "month", label = "This Month", width = 96 },
        { id = "all", label = "All Time", width = 84 },
    }
    local periodX = 8
    for _, period in ipairs(historyPeriods) do
        local button = Button(child, period.label, period.width, 24)
        button:SetPoint("TOPLEFT", child, "TOPLEFT", periodX, -6)
        local periodID = period.id
        button:SetScript("OnClick", function()
            self.historyPeriod = periodID
            if self.ordersScroll then self.ordersScroll:SetVerticalScroll(0) end
            self:RefreshOrdersUI()
        end)
        self.historyPeriodButtons[periodID] = button
        button:Hide()
        periodX = periodX + period.width + 6
    end

    self.ordersEmptyPanel = CreatePanel(child, 560, 148, 70, -24, COLORS.card)
    local emptyAccent = self.ordersEmptyPanel:CreateTexture(nil, "ARTWORK")
    emptyAccent:SetHeight(2)
    emptyAccent:SetPoint("TOPLEFT", self.ordersEmptyPanel, "TOPLEFT", 1, -1)
    emptyAccent:SetPoint("TOPRIGHT", self.ordersEmptyPanel, "TOPRIGHT", -1, -1)
    SetTextureColor(emptyAccent, COLORS.gold)

    local emptyIcon = self.ordersEmptyPanel:CreateTexture(nil, "ARTWORK")
    emptyIcon:SetSize(34, 34)
    emptyIcon:SetPoint("TOP", self.ordersEmptyPanel, "TOP", 0, -22)
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, icon = pcall(C_Spell.GetSpellTexture, 1459)
        if ok and icon then emptyIcon:SetTexture(icon) end
    end

    self.ordersEmptyTitle = Label(self.ordersEmptyPanel, "YOUR INBOX IS CLEAR",
        "GameFontNormalLarge", "TOPLEFT", self.ordersEmptyPanel, "TOPLEFT", 18, -66, 524)
    self.ordersEmptyTitle:SetJustifyH("CENTER")
    self.ordersEmptyDetail = Label(self.ordersEmptyPanel,
        "New customer requests will appear here. Add a local test order above to try the workflow.",
        "GameFontHighlightSmall", "TOPLEFT", self.ordersEmptyPanel, "TOPLEFT", 34, -92, 492)
    self.ordersEmptyDetail:SetJustifyH("CENTER")
    self.ordersEmptyHint = Label(self.ordersEmptyPanel,
        "PENDING   >   ACCEPTED   >   COMPLETED",
        "GameFontNormalSmall", "BOTTOM", self.ordersEmptyPanel, "BOTTOM", 0, 16, 480)
    self.ordersEmptyHint:SetJustifyH("CENTER")
    self.ordersEmptyHint:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])

    self.currentOrderFilter = "all"

    local function LayoutOrdersPage()
        local pageWidth = page:GetWidth() or 0
        if pageWidth < 100 then return end

        local compact = pageWidth < 720
        local formWidth = compact and math.max(420, pageWidth - 12) or math.min(690, pageWidth - 12)
        local formHeight = compact and 238 or 178
        form:SetSize(formWidth, formHeight)
        form:ClearAllPoints()
        form:SetPoint("TOPLEFT", page, "TOPLEFT", 6, -62)

        if compact then
            local innerWidth = formWidth - 24
            local columnGap = 10
            local columnWidth = (innerWidth - (2 * columnGap)) / 3
            local columns = {
                { label = buyerLabel, edit = buyer },
                { label = serviceLabel, edit = service },
                { label = priceLabel, edit = price },
            }
            for index, column in ipairs(columns) do
                local x = 12 + ((index - 1) * (columnWidth + columnGap))
                column.label:ClearAllPoints()
                column.label:SetPoint("TOPLEFT", form, "TOPLEFT", x, -43)
                column.label:SetWidth(columnWidth)
                column.edit:ClearAllPoints()
                column.edit:SetPoint("TOPLEFT", form, "TOPLEFT", x, -66)
                column.edit:SetWidth(columnWidth)
            end

            requestLabel:ClearAllPoints()
            requestLabel:SetPoint("TOPLEFT", form, "TOPLEFT", 12, -104)
            requestLabel:SetWidth(innerWidth)
            request:ClearAllPoints()
            request:SetPoint("TOPLEFT", form, "TOPLEFT", 12, -128)
            request:SetWidth(innerWidth)

            local actionStart = formWidth - 12 - 88 - 8 - 98
            addOrder:ClearAllPoints()
            addOrder:SetPoint("TOPLEFT", form, "TOPLEFT", actionStart, -166)
            sendOnline:ClearAllPoints()
            sendOnline:SetPoint("TOPLEFT", form, "TOPLEFT", actionStart + 96, -166)
            self.ordersFormStatus:ClearAllPoints()
            self.ordersFormStatus:SetPoint("BOTTOMLEFT", form, "BOTTOMLEFT", 12, 8)
            self.ordersFormStatus:SetWidth(innerWidth)
            if self.ordersFormStatus.SetHeight then self.ordersFormStatus:SetHeight(30) end
        else
            buyerLabel:ClearAllPoints()
            buyerLabel:SetPoint("TOPLEFT", form, "TOPLEFT", 12, -43)
            buyerLabel:SetWidth(145)
            buyer:ClearAllPoints()
            buyer:SetPoint("TOPLEFT", form, "TOPLEFT", 12, -66)
            buyer:SetWidth(152)

            serviceLabel:ClearAllPoints()
            serviceLabel:SetPoint("TOPLEFT", form, "TOPLEFT", 178, -43)
            serviceLabel:SetWidth(145)
            service:ClearAllPoints()
            service:SetPoint("TOPLEFT", form, "TOPLEFT", 178, -66)
            service:SetWidth(154)

            priceLabel:ClearAllPoints()
            priceLabel:SetPoint("TOPLEFT", form, "TOPLEFT", 346, -43)
            priceLabel:SetWidth(100)
            price:ClearAllPoints()
            price:SetPoint("TOPLEFT", form, "TOPLEFT", 346, -66)
            price:SetWidth(110)

            requestLabel:ClearAllPoints()
            requestLabel:SetPoint("TOPLEFT", form, "TOPLEFT", 12, -104)
            requestLabel:SetWidth(250)
            request:ClearAllPoints()
            request:SetPoint("TOPLEFT", form, "TOPLEFT", 12, -128)
            request:SetWidth(470)

            addOrder:ClearAllPoints()
            addOrder:SetPoint("TOPLEFT", form, "TOPLEFT", 492, -128)
            sendOnline:ClearAllPoints()
            sendOnline:SetPoint("TOPLEFT", form, "TOPLEFT", 586, -128)
            self.ordersFormStatus:ClearAllPoints()
            self.ordersFormStatus:SetPoint("BOTTOMLEFT", form, "BOTTOMLEFT", 12, 8)
            self.ordersFormStatus:SetWidth(650)
        end

        local filterTop = -(62 + formHeight + 16)
        local filterRows = LayoutFilterButtons(
            self.orderFilters, self.orderFilterOptions, page,
            112, 8, filterTop, 30, function(option) return option.id end
        )
        if self.orderCount then
            self.orderCount:ClearAllPoints()
            self.orderCount:SetPoint("TOPRIGHT", page, "TOPRIGHT", -30,
                filterTop - 2 - ((filterRows - 1) * 30))
            self.orderCount:SetWidth(math.max(150, pageWidth * 0.38))
        end
        if self.ordersScroll then
            local scrollTop = filterTop - 34 - ((filterRows - 1) * 30)
            self.ordersScroll:ClearAllPoints()
            self.ordersScroll:SetPoint("TOPLEFT", page, "TOPLEFT", 8, scrollTop)
            self.ordersScroll:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -28, 8)
        end

        local rowWidth = math.max(320, pageWidth - 36)
        if self.ordersChild then self.ordersChild:SetWidth(rowWidth + 8) end
        if self.ordersEmptyPanel then
            local emptyWidth = math.min(560, math.max(300, rowWidth - 16))
            self.ordersEmptyPanel:SetSize(emptyWidth, 148)
            self.ordersEmptyPanel:ClearAllPoints()
            self.ordersEmptyPanel:SetPoint("TOPLEFT", self.ordersChild, "TOPLEFT",
                math.max(4, (rowWidth - emptyWidth) / 2), -24)
            self.ordersEmptyTitle:SetWidth(emptyWidth - 36)
            self.ordersEmptyDetail:SetWidth(emptyWidth - 48)
            self.ordersEmptyHint:SetWidth(emptyWidth - 40)
        end
        for _, row in pairs(self.orderRows or {}) do
            row:SetWidth(rowWidth)
            row.buyer:SetWidth(math.min(270, rowWidth - 280))
            row.detail:SetWidth(math.min(290, rowWidth - 280))
            row.request:SetWidth(math.min(300, rowWidth - 280))
            row.price:ClearAllPoints()
            row.price:SetPoint("TOPLEFT", row, "TOPLEFT", math.min(330, rowWidth - 240), -20)
        end
    end

    page:SetScript("OnSizeChanged", function()
        LayoutOrdersPage()
        self:RefreshOrdersUI()
    end)
    LayoutOrdersPage()
    return page
end

function ns:GetSetting(key, defaultValue)
    local settings = self:GetProfile().settings
    local value = settings[key]
    if value == nil then return defaultValue end
    return value
end

function ns:SetSetting(key, value)
    local settings = self:GetProfile().settings
    settings[key] = value
    if self.RefreshSettingsUI then self:RefreshSettingsUI() end
end

function ns:CreateSettingsPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints(parent)
    Label(page, "Settings", "GameFontNormalLarge", "TOPLEFT", page, "TOPLEFT", 8, -8)
    Label(page, "General", "GameFontNormal", "TOPLEFT", page, "TOPLEFT", 12, -48)
        :SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])

    self.settingsControls = {}
    local function AddToggle(key, title, description, y, defaultValue)
        local button = Button(page, "OFF", 82, 26)
        button:SetPoint("TOPRIGHT", page, "TOPRIGHT", -18, y + 4)
        button:SetScript("OnClick", function()
            self:SetSetting(key, not self:GetSetting(key, defaultValue))
        end)
        local label = Label(page, title, "GameFontNormal", "TOPLEFT", page, "TOPLEFT", 16, y, 300)
        local detail = Label(page, description, "GameFontHighlightSmall",
            "TOPLEFT", page, "TOPLEFT", 16, y - 20, 650)
        self.settingsControls[key] = { button = button, label = label, detail = detail, defaultValue = defaultValue }
    end

    AddToggle("showNotifications", "Order notifications",
        "Show incoming orders and order status pop-ups.", -78, true)
    AddToggle("rememberLastTab", "Remember last workspace tab",
        "Reopen ArcaneDesk on the last tab you visited.", -136, true)
    AddToggle("lockWindow", "Lock window position",
        "Prevent accidental movement of the ArcaneDesk window.", -194, false)

    Label(page, "Interface scale", "GameFontNormal", "TOPLEFT", page, "TOPLEFT", 16, -276)
    Label(page, "Choose a comfortable size for the workspace.", "GameFontHighlightSmall",
        "TOPLEFT", page, "TOPLEFT", 16, -298, 620)
    self.settingsScaleButtons = {}
    for index, scale in ipairs({ 0.9, 1.0, 1.1 }) do
        local button = Button(page, tostring(math.floor(scale * 100 + 0.5)) .. "%", 72, 26)
        button:SetPoint("TOPLEFT", page, "TOPLEFT", 16 + ((index - 1) * 82), -320)
        button:SetScript("OnClick", function()
            self:SetSetting("uiScale", scale)
            if self.mainFrame then self.mainFrame:SetScale(scale) end
        end)
        self.settingsScaleButtons[scale] = button
    end

    AddSectionDivider(page, -372)
    Label(page, "About", "GameFontNormal", "TOPLEFT", page, "TOPLEFT", 12, -398)
        :SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
    Label(page, "ArcaneDesk " .. (self.VERSION or "0.10.25-alpha"),
        "GameFontNormal", "TOPLEFT", page, "TOPLEFT", 16, -426)
    Label(page, "Target interface: 16001 (WoW Forever 1.60.1)",
        "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 16, -450)
    Label(page, "/ad  - open or close ArcaneDesk",
        "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 16, -480, 650)
    Label(page, "Prices are text labels only. The addon does not collect gold, initiate trades, create portals or perform protected actions.",
        "GameFontHighlightSmall", "TOPLEFT", page, "TOPLEFT", 16, -526, 700)

    self:RefreshSettingsUI()
    return page
end

function ns:RefreshSettingsUI()
    for key, control in pairs(self.settingsControls or {}) do
        local enabled = self:GetSetting(key, control.defaultValue) == true
        control.button:SetText(enabled and "ON" or "OFF")
        control.button:SetActive(enabled, true)
        control.button.background:SetColorTexture(enabled and 0.13 or 0.18,
            enabled and 0.31 or 0.19, enabled and 0.21 or 0.22, 1)
    end
    local selectedScale = tonumber(self:GetSetting("uiScale", 1.0)) or 1.0
    for scale, button in pairs(self.settingsScaleButtons or {}) do
        button:SetActive(math.abs(selectedScale - scale) < 0.01, true)
    end
end

function ns:RefreshProfessionCatalogUI()
    if not self.professionCatalogChild then return end

    local scan = self.ProfessionScan
    local primary, secondary, professions = {}, {}, {}
    for _, profession in ipairs((scan and scan.professions) or {}) do
        if profession.isLearned == true then
            professions[#professions + 1] = profession
            if profession.isPrimary == true then
                primary[#primary + 1] = profession
            else
                secondary[#secondary + 1] = profession
            end
        end
    end

    if self.professionCatalogStatus then
        self.professionCatalogStatus:SetText(scan and scan.message
            or "Profession detection has not run yet.")
    end

    if not self.currentProfessionCatalogKey and (primary[1] or secondary[1]) then
        self.currentProfessionCatalogKey = (primary[1] or secondary[1]).key
    end

    local function RefreshProfessionButtons(list, buttonSet, topOffset)
        local visible = {}
        for index, profession in ipairs(list) do
            local key = tostring(profession.key)
            visible[key] = true
            local button = buttonSet[key]
            if not button then
                button = Button(self.professionsWorkspacePage, profession.name, 112, 24)
                button:SetScript("OnClick", function()
                    self.ProfessionOpenRequestToken = (self.ProfessionOpenRequestToken or 0) + 1
                    self.currentProfessionCatalogKey = key
                    self.currentProfessionSlotFilter = "all"
                    if self.professionCatalogScroll then self.professionCatalogScroll:SetVerticalScroll(0) end
                    self:RefreshProfessionCatalogUI()
                end)
                buttonSet[key] = button
            end
            local column = (index - 1) % 6
            local rowIndex = math.floor((index - 1) / 6)
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", self.professionsWorkspacePage, "TOPLEFT",
                8 + (column * 118), topOffset - (rowIndex * 28))
            button:SetText(profession.name)
            button:SetActive(key == tostring(self.currentProfessionCatalogKey), true)
            button:Show()
        end
        for key, button in pairs(buttonSet) do
            if not visible[key] then button:Hide() end
        end
    end

    RefreshProfessionButtons(primary, self.professionPrimaryButtons, -82)
    RefreshProfessionButtons(secondary, self.professionSecondaryButtons, -128)

    local selected
    for _, profession in ipairs(professions) do
        if tostring(profession.key) == tostring(self.currentProfessionCatalogKey) then
            selected = profession
            break
        end
    end
    if not selected and (primary[1] or secondary[1]) then
        selected = primary[1] or secondary[1]
        self.currentProfessionCatalogKey = tostring(selected.key)
    end

    for _, buttonSet in ipairs({ self.professionPrimaryButtons, self.professionSecondaryButtons }) do
        for key, button in pairs(buttonSet or {}) do
            button:SetActive(selected and key == tostring(selected.key), true)
        end
    end

    local selectedName = string.lower(tostring(selected and selected.name or ""))
    local isEnchanting = selected
        and (selectedName:find("enchant", 1, true) ~= nil or tonumber(selected.professionID) == 333)

    local openProfessionButton = self.professionCatalogOpenButton
    if openProfessionButton then
        if selected then
            local selectedNameForButton = tostring(selected.name or "profession")
            openProfessionButton:SetText("Open " .. selectedNameForButton)
            openProfessionButton:Show()

            if isEnchanting then
                openProfessionButton:SetScript("OnClick", function()
                    local opened = ns:OpenEnchantingProfession()
                    if self.professionCatalogStatus then
                        self.professionCatalogStatus:SetText(opened
                            and "Opening Enchanting and loading recipes..."
                            or "Could not open Enchanting. Check that the profession is learned.")
                    end
                end)
            else
                local selectedSkillLineID = selected.skillLineID
                local selectedProfessionID = selected.professionID
                local selectedKey = tostring(selected.key)
                openProfessionButton:SetScript("OnClick", function()
                    local opened, reason = ns:OpenProfession(
                        selectedSkillLineID, selectedProfessionID, selectedKey
                    )
                    if self.professionCatalogStatus then
                        if opened then
                            self.professionCatalogStatus:SetText("Opening " .. selectedNameForButton .. " and loading recipes...")
                        else
                            self.professionCatalogStatus:SetText(tostring(reason or "Could not open profession."))
                        end
                    end
                end)
            end
        else
            openProfessionButton:Hide()
        end
    end

    if self.enchantingPage then self.enchantingPage:SetShown(isEnchanting == true) end
    if self.professionCatalogPage then self.professionCatalogPage:SetShown(not isEnchanting) end
    if isEnchanting then
        self:RefreshEnchantingUI()
        return
    end

    local cache
    if selected then
        local profile = self:GetProfile()
        cache = profile.professionRecipeCache
            and profile.professionRecipeCache[GetCurrentProfessionCacheKey(selected.key)]
    end

    local function GetRecipeSlot(recipe)
        if type(recipe.slot) == "string" and recipe.slot ~= "" then return recipe.slot end
        if ns.GetItemEquipmentSlot and tonumber(recipe.itemID) then
            return ns:GetItemEquipmentSlot(recipe.itemID, recipe.itemLink)
        end
        return "Other"
    end

    local slotOrder = {
        "Head", "Neck", "Shoulder", "Cloak", "Chest", "Shirt", "Tabard",
        "Bracers", "Gloves", "Belt", "Legs", "Boots", "Ring", "Trinket",
        "Weapon", "Two-Handed Weapon", "Off-Hand", "Shield", "Ranged", "Relic", "Other",
    }
    local slotLabels = {
        ["Two-Handed Weapon"] = "2H Weapon",
    }
    local availableSlots = {}
    for _, recipe in ipairs((cache and cache.recipes) or {}) do
        availableSlots[GetRecipeSlot(recipe)] = true
    end

    local slotOptions = { { id = "all", label = "All slots" } }
    for _, slot in ipairs(slotOrder) do
        if availableSlots[slot] then
            slotOptions[#slotOptions + 1] = { id = slot, label = slotLabels[slot] or slot }
        end
    end

    for _, option in ipairs(slotOptions) do
        local button = self.professionCatalogSlotButtons[option.id]
        if not button then
            button = Button(self.professionCatalogPage, option.label, 78, 22)
            local slotID = option.id
            button:SetScript("OnClick", function()
                self.currentProfessionSlotFilter = slotID
                if self.professionCatalogScroll then self.professionCatalogScroll:SetVerticalScroll(0) end
                self:RefreshProfessionCatalogUI()
            end)
            self.professionCatalogSlotButtons[option.id] = button
        end
        button:SetText(option.label)
        button:Show()
    end
    local visibleSlotButtons = {}
    for _, option in ipairs(slotOptions) do visibleSlotButtons[option.id] = true end
    for key, button in pairs(self.professionCatalogSlotButtons) do
        if not visibleSlotButtons[key] then button:Hide() end
    end
    local slotRows = LayoutFilterButtons(
        self.professionCatalogSlotButtons, slotOptions, self.professionCatalogPage,
        78, 6, -82, 27, function(option) return option.id end
    )

    local slotFilter = self.currentProfessionSlotFilter or "all"
    if slotFilter ~= "all" and not availableSlots[slotFilter] then
        slotFilter = "all"
        self.currentProfessionSlotFilter = "all"
    end
    for slotID, button in pairs(self.professionCatalogSlotButtons) do
        button:SetActive(slotID == slotFilter, true)
    end

    local rarityHeaderY = -82 - (slotRows * 27) - 6
    self.professionCatalogRarityLabel:ClearAllPoints()
    self.professionCatalogRarityLabel:SetPoint("TOPLEFT", self.professionCatalogPage,
        "TOPLEFT", 8, rarityHeaderY)
    local rarityFilters = self.currentProfessionRarityFilters or {}
    local rarityRows = LayoutFilterButtons(
        self.professionCatalogRarityButtons, RARITY_OPTIONS, self.professionCatalogPage,
        88, 6, rarityHeaderY - 20, 28, GetRarityFilterKey
    )
    for _, option in ipairs(RARITY_OPTIONS) do
        local filterKey = GetRarityFilterKey(option)
        local button = self.professionCatalogRarityButtons[filterKey]
        if button then button:SetActive(rarityFilters[filterKey] == true, true) end
    end

    local filterY = rarityHeaderY - 50 - ((rarityRows - 1) * 28)
    for index, filterID in ipairs({ "known", "missing", "all" }) do
        local button = self.professionCatalogFilters[filterID]
        if button then
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", self.professionCatalogPage, "TOPLEFT",
                8 + ((index - 1) * 112), filterY)
        end
    end
    if self.professionCatalogCount then
        self.professionCatalogCount:ClearAllPoints()
        self.professionCatalogCount:SetPoint("TOPRIGHT", self.professionCatalogPage,
            "TOPRIGHT", -30, filterY - 2)
    end
    if self.professionCatalogScroll then
        self.professionCatalogScroll:ClearAllPoints()
        self.professionCatalogScroll:SetPoint("TOPLEFT", self.professionCatalogPage,
            "TOPLEFT", 8, filterY - 32)
        self.professionCatalogScroll:SetPoint("BOTTOMRIGHT", self.professionCatalogPage,
            "BOTTOMRIGHT", -28, 8)
    end


    local recipes = {}
    local query = string.lower(tostring(self.professionCatalogSearchQuery or ""))
    local rarityFilters = self.currentProfessionRarityFilters or {}
    local rarityFilterActive = next(rarityFilters) ~= nil
    if cache and type(cache.recipes) == "table" then
        for _, recipe in ipairs(cache.recipes) do
            local learned = recipe.learned
            local filter = self.currentProfessionRecipeFilter or "known"
            local show = (filter == "known" and learned == true)
                or (filter == "missing" and learned == false)
                or (filter == "all")
            local recipeSlot = GetRecipeSlot(recipe)
            local matchesSlot = slotFilter == "all" or recipeSlot == slotFilter
            local recipeQuality = GetRecipeQuality(recipe)
            local hasNoOutput = tonumber(recipe.itemID) == nil
            local matchesRarity = not rarityFilterActive
                or (recipeQuality ~= nil and rarityFilters[recipeQuality] == true)
                or (hasNoOutput and rarityFilters.noOutput == true)
            local searchable = string.lower(tostring(recipe.name or ""))
                .. " " .. string.lower(tostring(recipe.description or ""))
                .. " " .. string.lower(tostring(recipe.category or ""))
                .. " " .. string.lower(recipeSlot)
                .. " " .. tostring(recipe.id or recipe.spellID or "")
                .. " " .. tostring(recipe.itemID or "")
                .. " " .. string.lower(RARITY_NAMES[recipeQuality] or "")
                .. (hasNoOutput and " no output" or "")
            local matchesQuery = query == "" or searchable:find(query, 1, true) ~= nil
            if show and matchesSlot and matchesQuery and matchesRarity then
                table.insert(recipes, recipe)
            end
        end
    end

    table.sort(recipes, function(a, b)
        local qualityA = GetRecipeQuality(a)
        local qualityB = GetRecipeQuality(b)
        if qualityA ~= qualityB then
            if qualityA == nil then return false end
            if qualityB == nil then return true end
            return qualityA > qualityB
        end
        return string.lower(tostring(a.name or "")) < string.lower(tostring(b.name or ""))
    end)

    for filterID, button in pairs(self.professionCatalogFilters or {}) do
        button:SetActive(filterID == (self.currentProfessionRecipeFilter or "known"), true)
    end

    if self.professionCatalogCount then
        self.professionCatalogCount:SetText(tostring(#recipes) .. " recipes shown")
    end

    local cache
    if selected then
        local profile = self:GetProfile()
        cache = profile.professionRecipeCache
            and profile.professionRecipeCache[GetCurrentProfessionCacheKey(selected.key)]
    end

    if #recipes == 0 then
        if not selected then
            self.professionCatalogEmpty:SetText("No learned professions detected on this character.")
        elseif not cache then
            self.professionCatalogEmpty:SetText("No recipe snapshot yet. Open & scan " .. selected.name .. " from Services.")
        elseif query ~= "" then
            self.professionCatalogEmpty:SetText("No recipes match \"" .. query .. "\".")
        elseif slotFilter ~= "all" then
            self.professionCatalogEmpty:SetText("No recipes found for " .. slotFilter .. ".")
        elseif rarityFilterActive then
            self.professionCatalogEmpty:SetText("No recipes match the selected rarity filters.")
        elseif self.currentProfessionRecipeFilter == "missing" then
            self.professionCatalogEmpty:SetText("No missing recipes were returned by the open profession list.")
        else
            self.professionCatalogEmpty:SetText("No recipes in this filter. Try All loaded or scan the profession again.")
        end
        self.professionCatalogEmpty:Show()
    else
        self.professionCatalogEmpty:Hide()
    end

    local rowHeight = 74
    local visibleKeys = {}
    local selectedProfessionKey = selected and tostring(selected.key) or ""
    for index, recipe in ipairs(recipes) do
        local recipeKey = tostring(recipe.id or recipe.spellID or index)
        local rowKey = selectedProfessionKey .. ":" .. recipeKey
        visibleKeys[rowKey] = true
        local row = self.professionCatalogRows[rowKey]
        if not row then
            row = CreateFrame("Frame", nil, self.professionCatalogChild)
            row:SetSize(670, 66)
            Background(row, COLORS.card)
            Outline(row)

            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(40, 40)
            row.icon:SetPoint("LEFT", row, "LEFT", 12, 0)

            row.name = Label(row, "", "GameFontNormal",
                "TOPLEFT", row, "TOPLEFT", 64, -13, 270)
            row.detail = Label(row, "", "GameFontHighlightSmall",
                "TOPLEFT", row, "TOPLEFT", 64, -38, 260)

            row.tooltip = CreateFrame("Button", nil, row)
            row.tooltip:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
            row.tooltip:SetSize(330, 66)
            row.tooltip:SetFrameLevel(row:GetFrameLevel() + 5)
            BindRecipeTooltip(row.tooltip)

            row.state = Label(row, "", "GameFontNormalSmall",
                "TOPRIGHT", row, "TOPRIGHT", -12, -12, 92)
            row.state:SetJustifyH("RIGHT")
            row.rarity = Label(row, "", "GameFontNormalSmall",
                "TOPLEFT", row, "TOPLEFT", 64, -54, 120)
            row.rarity:SetJustifyH("LEFT")

            row.offer = Button(row, "Hidden", 76, 22)
            row.offer:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 360, 8)

            row.price = EditBox(row, 108, 48)
            row.price:SetJustifyH("CENTER")
            row.price:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 444, 6)

            row.save = Button(row, "Save", 60, 22)
            row.save:SetPoint("LEFT", row.price, "RIGHT", 8, 0)

            self.professionCatalogRows[rowKey] = row
        end

        row.name:SetText(tostring(recipe.name or "Unknown recipe"))
        SetRecipeRarity(row, recipe)
        row.detail:SetText("Recipe ID  " .. tostring(recipe.id or recipe.spellID or "?")
            .. (recipe.itemID and ("  ·  Item ID  " .. tostring(recipe.itemID)) or "")
            .. "  ·  " .. GetRecipeSlot(recipe))
        SetRecipeTooltip(row.tooltip, recipe)
        if recipe.icon then
            row.icon:SetTexture(recipe.icon)
        else
            SetSpellIcon(row.icon, recipe.spellID or recipe.id)
        end

        local state = recipe.learned == true and "KNOWN"
            or recipe.learned == false and "MISSING" or "UNKNOWN"
        local stateColor = recipe.learned == true and COLORS.green
            or recipe.learned == false and { 0.9, 0.68, 0.34 } or COLORS.muted
        row.state:SetText(state)
        row.state:SetTextColor(stateColor[1], stateColor[2], stateColor[3])

        if recipe.learned == true and selected then
            local professionKey = tostring(selected.key)
            local currentRecipeKey = recipeKey
            local profile = self:GetProfile()
            local offerGroup = profile.professionRecipeOffers
                and profile.professionRecipeOffers[professionKey]
            local offer = type(offerGroup) == "table" and offerGroup[currentRecipeKey] or nil
            if type(offer) ~= "table" then offer = { enabled = false, price = "" } end
            row.offer:Show()
            row.price:Show()
            row.save:Show()
            row.offer:SetText(offer.enabled and "Offered" or "Hidden")
            row.offer:SetActive(offer.enabled == true, true)
            if not row.price:HasFocus() then row.price:SetText(offer.price or "") end
            row.offer:SetScript("OnClick", function()
                local current = ns:GetProfessionRecipeOffer(professionKey, currentRecipeKey)
                ns:SetProfessionRecipeOfferEnabled(professionKey, currentRecipeKey, not current.enabled)
            end)
            local function SaveRecipePrice()
                ns:SetProfessionRecipeOfferPrice(professionKey, currentRecipeKey, row.price:GetText())
                row.price:ClearFocus()
            end
            row.save:SetScript("OnClick", SaveRecipePrice)
            row.price:SetScript("OnEnterPressed", SaveRecipePrice)
            row.price:SetScript("OnEscapePressed", function(self)
                self:SetText(ns:GetProfessionRecipeOffer(professionKey, currentRecipeKey).price or "")
                self:ClearFocus()
            end)
        else
            row.offer:Hide()
            row.price:Hide()
            row.save:Hide()
        end

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", self.professionCatalogChild, "TOPLEFT", 4, -4 - ((index - 1) * rowHeight))
        row:Show()
    end

    for key, row in pairs(self.professionCatalogRows) do
        if not visibleKeys[key] then row:Hide() end
    end
    self.professionCatalogChild:SetHeight(math.max(48, (#recipes * rowHeight) + 8))
end

function ns:RefreshOrdersUI()
    if not self.ordersChild then return end

    local pageWidth = self.ordersPage and self.ordersPage:GetWidth() or 700
    local rowWidth = math.max(320, pageWidth - 36)
    self.ordersChild:SetWidth(rowWidth + 8)

    local orders = self:GetOrders()
    local filter = self.currentOrderFilter or "all"
    local visible = {}

    local historyStart = filter == "history" and self:GetGoldReceivedPeriodStart(self.historyPeriod or "all") or nil
    local historyNow = type(time) == "function" and time() or 0
    for _, order in ipairs(orders) do
        local status = tostring(order.status or "pending")
        local isHistory = status == "completed" or status == "declined" or status == "cancelled"
        local historyAt = tonumber(order.goldReceivedUpdatedAt)
            or tonumber(order.updatedAt) or tonumber(order.createdAt)
        local inHistoryPeriod = not historyStart
            or (historyAt and historyAt >= historyStart and historyAt <= historyNow)
        local show = (filter == "all" and status == "pending")
            or (filter == "active" and status == "accepted")
            or (filter == "history" and isHistory and inHistoryPeriod)
        if show then table.insert(visible, order) end
    end

    table.sort(visible, function(a, b)
        return (tonumber(a.createdAt) or 0) > (tonumber(b.createdAt) or 0)
    end)

    local pendingCount, activeCount = 0, 0
    for _, order in ipairs(orders) do
        if order.status == "pending" then pendingCount = pendingCount + 1 end
        if order.status == "accepted" then activeCount = activeCount + 1 end
    end

    if self.orderCount then
        if filter == "history" and self.GetGoldReceivedStats then
            local totalGold, recordedOrders = self:GetGoldReceivedStats(self.historyPeriod or "all")
            local periodLabel = (self.historyPeriod or "all") == "today" and "TODAY"
                or (self.historyPeriod or "all") == "week" and "LAST 7 DAYS"
                or (self.historyPeriod or "all") == "month" and "THIS MONTH" or "ALL TIME"
            self.orderCount:SetText(periodLabel .. "  ·  " .. FormatGoldReceived(totalGold)
                .. "  ·  " .. tostring(recordedOrders) .. " receipts")
        else
            self.orderCount:SetText(tostring(#visible) .. " shown  ·  "
                .. tostring(pendingCount) .. " pending  ·  " .. tostring(activeCount) .. " active")
        end
    end

    for periodID, button in pairs(self.historyPeriodButtons or {}) do
        button:SetShown(filter == "history")
        button:SetActive(periodID == (self.historyPeriod or "all"), true)
    end
    local historyOffset = (filter == "history") and 34 or 0

    -- Keep the empty state below the History period buttons instead of
    -- allowing its top border to run through the buttons.
    if self.ordersEmptyPanel then
        self.ordersEmptyPanel:ClearAllPoints()
        self.ordersEmptyPanel:SetPoint("TOPLEFT", self.ordersChild, "TOPLEFT",
            70, -24 - historyOffset)
    end

    for filterID, button in pairs(self.orderFilters or {}) do
        button:SetActive(filterID == filter, true)
    end

    if #visible == 0 then
        self.ordersEmptyTitle:SetText(filter == "active" and "NO ACCEPTED ORDERS"
            or filter == "history" and "NO ORDERS IN THIS PERIOD"
            or "NO NEW REQUESTS")
        self.ordersEmptyDetail:SetText(filter == "active" and "Orders you accept will be listed here until they are completed or cancelled."
            or filter == "history" and "Try another time period to view more completed, declined or cancelled orders."
            or "New online or local requests waiting for your response will appear here. Accept a request to move it into Accepted.")
        self.ordersEmptyPanel:Show()
        self.ordersChild:SetHeight(184 + historyOffset)
    else
        self.ordersEmptyPanel:Hide()
        self.ordersChild:SetHeight(math.max(48, (#visible * 88) + 8 + historyOffset))
    end

    local rowHeight = 88
    for index, order in ipairs(visible) do
        local row = self.orderRows[tostring(order.id)]
        if not row then
            row = CreateFrame("Frame", nil, self.ordersChild)
            row:SetSize(rowWidth, 80)
            Background(row, COLORS.card)
            Outline(row)

            row.buyer = Label(row, "", "GameFontNormal", "TOPLEFT", row, "TOPLEFT", 14, -12, 270)
            row.detail = Label(row, "", "GameFontHighlightSmall", "TOPLEFT", row, "TOPLEFT", 14, -35, 290)
            if row.detail.SetMaxLines then row.detail:SetMaxLines(2) end
            row.request = Label(row, "", "GameFontHighlightSmall", "TOPLEFT", row, "TOPLEFT", 14, -57, 300)
            if row.request.SetMaxLines then row.request:SetMaxLines(1) end

            row.price = Label(row, "", "GameFontNormalSmall", "TOPLEFT", row, "TOPLEFT", 330, -20, 92)
            row.price:SetJustifyH("RIGHT")

            row.status = Label(row, "", "GameFontNormalSmall", "TOPRIGHT", row, "TOPRIGHT", -12, -12, 104)
            row.status:SetJustifyH("RIGHT")

            row.primary = Button(row, "", 78, 23)
            row.primary:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -94, 10)
            row.secondary = Button(row, "", 72, 23)
            row.secondary:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -12, 10)

            self.orderRows[tostring(order.id)] = row
        end

        row:SetWidth(rowWidth)
        row.buyer:SetWidth(math.min(270, rowWidth - 280))
        row.detail:SetWidth(math.min(290, rowWidth - 280))
        row.request:SetWidth(math.min(300, rowWidth - 280))
        row.price:ClearAllPoints()
        row.price:SetPoint("TOPLEFT", row, "TOPLEFT", math.min(330, rowWidth - 240), -20)

        if order.remote == true and order.role == "buyer" then
            row.buyer:SetText("TO  " .. tostring(order.peerDisplay or order.peer or "Unknown provider"))
        elseif order.remote == true and order.role == "provider" then
            row.buyer:SetText("FROM  " .. tostring(order.buyer or order.peerDisplay or order.peer or "Unknown customer"))
        else
            row.buyer:SetText(tostring(order.buyer or "Unknown customer"))
        end
        local orderSource = order.remote == true and "ONLINE" or "LOCAL"
        row.detail:SetText(tostring(order.service or "Service") .. "  ·  " .. orderSource .. "  ·  "
            .. tostring(order.createdAt and date and date("%d %b %H:%M", order.createdAt) or "Local order"))
        local requestText = tostring(order.request or "")
        if order.remote == true and order.role == "buyer" then
            local delivery = order.delivery == "received" and " · RECEIVED BY PROVIDER"
                or order.delivery == "unconfirmed" and " · DELIVERY UNCONFIRMED"
                or order.delivery == "unavailable" and " · PROVIDER UNAVAILABLE"
                or order.delivery == "rejected" and " · PROVIDER REJECTED REQUEST"
                or " · SENDING"
            requestText = requestText .. delivery
        end
        row.request:SetText(requestText)
        local priceText = tostring(order.price or "")
        local providerSideOrder = order.remote ~= true or order.role == "provider"
        if order.status == "completed" and providerSideOrder then
            if order.goldReceivedHundredths ~= nil then
                row.price:SetText("+" .. FormatGoldReceived(order.goldReceivedHundredths))
                row.price:SetTextColor(COLORS.green[1], COLORS.green[2], COLORS.green[3])
            else
                row.price:SetText("Not recorded")
                row.price:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
            end
        else
            row.price:SetText(priceText ~= "" and priceText or "On request")
            row.price:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
        end

        local status = tostring(order.status or "pending")
        local statusLabels = {
            pending = "PENDING",
            accepted = "ACCEPTED",
            declined = "DECLINED",
            completed = "COMPLETED",
            cancelled = "CANCELLED",
        }
        local statusColors = {
            pending = { 0.9, 0.68, 0.34 },
            accepted = COLORS.green,
            declined = COLORS.red,
            completed = COLORS.green,
            cancelled = COLORS.muted,
        }
        local color = statusColors[status] or COLORS.muted
        row.status:SetText(statusLabels[status] or string.upper(status))
        row.status:SetTextColor(color[1], color[2], color[3])

        local currentOrderID = order.id
        row.primary:Hide()
        row.secondary:Hide()
        if order.remote == true and order.role == "buyer" then
            if status == "pending" or status == "accepted" then
                row.primary:SetText("Cancel")
                row.primary:SetScript("OnClick", function()
                    ns:SetOrderStatus(currentOrderID, "cancelled")
                end)
                row.primary:Show()
            end
        elseif status == "pending" then
            row.primary:SetText("Accept")
            row.primary:SetScript("OnClick", function()
                ns:SetOrderStatus(currentOrderID, "accepted")
            end)
            row.secondary:SetText("Decline")
            row.secondary:SetScript("OnClick", function()
                ns:SetOrderStatus(currentOrderID, "declined")
            end)
            row.primary:Show()
            row.secondary:Show()
        elseif status == "accepted" then
            row.primary:SetText("Complete")
            row.primary:SetScript("OnClick", function()
                ns:ShowGoldReceiptDialog(currentOrderID)
            end)
            row.secondary:SetText("Cancel")
            row.secondary:SetScript("OnClick", function()
                ns:SetOrderStatus(currentOrderID, "cancelled")
            end)
            row.primary:Show()
            row.secondary:Show()
        elseif status == "completed" and providerSideOrder
            and filter == "history" and order.goldReceivedHundredths == nil then
            row.primary:SetText("Record Gold")
            row.primary:SetScript("OnClick", function()
                ns:ShowGoldReceiptDialog(currentOrderID)
            end)
            row.primary:Show()
        end

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", self.ordersChild, "TOPLEFT",
            4, -4 - historyOffset - ((index - 1) * rowHeight))
        row:Show()
    end

    local visibleIDs = {}
    for _, order in ipairs(visible) do visibleIDs[tostring(order.id)] = true end
    for id, row in pairs(self.orderRows) do
        if not visibleIDs[id] then row:Hide() end
    end
end

function ns:RefreshProfessionServicesUI()
    if not self.servicesChild then return end

    local scan = self.ProfessionScan
    local professions = scan and scan.professions or {}
    local displayProfessions = {}
    for _, profession in ipairs(professions) do
        -- Every learned profession is listed here, including Enchanting.
        if profession.isLearned == true then
            displayProfessions[#displayProfessions + 1] = profession
        end
    end

    if self.professionScanStatus then
        self.professionScanStatus:SetText(scan and scan.message
            or "Profession detection has not run yet.")
    end
    if self.professionEmpty then
        if #displayProfessions == 0 then
            self.professionEmpty:Show()
        else
            self.professionEmpty:Hide()
        end
    end

    local startY = (self.professionsHeaderY or 424) + 54
    local rowHeight = 96
    local visibleKeys = {}

    for index, profession in ipairs(displayProfessions) do
        local key = tostring(profession.key)
        visibleKeys[key] = true
        local row = self.professionRows[key]
        if not row then
            row = CreateFrame("Frame", nil, self.servicesChild)
            row:SetSize(670, 86)
            Background(row, COLORS.card)
            Outline(row)

            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(42, 42)
            row.icon:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -18)

            row.name = Label(row, "", "GameFontNormal",
                "TOPLEFT", row, "TOPLEFT", 66, -15, 250)
            row.kind = Label(row, "", "GameFontNormalSmall",
                "TOPLEFT", row, "TOPLEFT", 66, -40, 180)

            row.skill = Label(row, "", "GameFontHighlightSmall",
                "TOPLEFT", row, "TOPLEFT", 260, -40, 220)

            row.open = Button(row, "Open & scan", 100, 24)
            row.open:SetPoint("TOPRIGHT", row, "TOPRIGHT", -12, -10)

            row.offer = Button(row, "Hidden", 82, 23)
            row.offer:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 326, 10)

            row.price = EditBox(row, 108, 48)
            row.price:SetJustifyH("CENTER")
            row.price:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 418, 8)

            row.save = Button(row, "Save", 62, 23)
            row.save:SetPoint("LEFT", row.price, "RIGHT", 8, 0)

            self.professionRows[key] = row
        end

        row.name:SetText(profession.name)
        row.kind:SetText(profession.isPrimary and "PRIMARY PROFESSION" or "SECONDARY PROFESSION")
        row.kind:SetTextColor(
            profession.isPrimary and COLORS.gold[1] or COLORS.muted[1],
            profession.isPrimary and COLORS.gold[2] or COLORS.muted[2],
            profession.isPrimary and COLORS.gold[3] or COLORS.muted[3]
        )
        row.icon:SetTexture(profession.icon or "Interface\Icons\INV_Misc_Book_09")

        if profession.skillLoaded then
            row.skill:SetText("SKILL  " .. tostring(profession.skillLevel)
                .. " / " .. tostring(profession.maxSkillLevel)
                .. (profession.skillCached and "  ·  CACHED" or "")
                .. (profession.recipeCount and ("  ·  " .. tostring(profession.recipeCount) .. " recipes") or ""))
            row.skill:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3])
        else
            row.skill:SetText("Skill data not loaded · open profession to refresh")
            row.skill:SetTextColor(0.88, 0.70, 0.42)
        end

        local config = ns:GetProfessionServiceConfig(key)
        row.offer:SetText(config.enabled and "Offered" or "Hidden")
        row.offer:SetActive(config.enabled == true, true)
        if not row.price:HasFocus() then row.price:SetText(config.price or "") end

        local professionID = profession.professionID
        local skillLineID = profession.skillLineID
        local professionKey = key
        row.open:SetScript("OnClick", function()
            local opened, reason = ns:OpenProfession(skillLineID, professionID, professionKey)
            if not opened and self.professionScanStatus then
                self.professionScanStatus:SetText(tostring(reason or "Could not open profession."))
            end
        end)
        row.offer:SetScript("OnClick", function()
            local current = ns:GetProfessionServiceConfig(professionKey)
            ns:SetProfessionServiceEnabled(professionKey, not current.enabled)
        end)

        local function SaveProfessionPrice()
            ns:SetProfessionServicePrice(professionKey, row.price:GetText())
            row.price:ClearFocus()
        end
        row.save:SetScript("OnClick", SaveProfessionPrice)
        row.price:SetScript("OnEnterPressed", SaveProfessionPrice)
        row.price:SetScript("OnEscapePressed", function(self)
            self:SetText(ns:GetProfessionServiceConfig(professionKey).price or "")
            self:ClearFocus()
        end)

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", self.servicesChild, "TOPLEFT", 4, -startY - ((index - 1) * rowHeight))
        row:Show()
    end

    for key, row in pairs(self.professionRows or {}) do
        if not visibleKeys[key] then row:Hide() end
    end

    local totalHeight = startY + (#displayProfessions * rowHeight) + 18
    self.servicesChild:SetHeight(math.max(500, totalHeight))
end

function ns:RefreshUI()
    if InCombatLockdown and InCombatLockdown() then
        self.pendingMainUIRefresh = true
        return
    end
    local profile = self:GetProfile()

    for id, widgets in pairs(self.serviceRows or {}) do
        local config = profile.services[id]
        if config then
            local enabled = config.enabled == true
            widgets.status:SetText(enabled and "AVAILABLE" or "OFFLINE")
            local color = enabled and COLORS.green or COLORS.muted
            widgets.status:SetTextColor(color[1], color[2], color[3])
            if widgets.statusDot then
                widgets.statusDot:SetVertexColor(color[1], color[2], color[3], 1)
            end
            widgets.toggle:SetText(enabled and "Disable service" or "Enable service")
            widgets.toggle:SetActive(enabled, true)
            if not widgets.price:HasFocus() then widgets.price:SetText(config.price or "") end
        end
    end

    local provider = profile.provider or {}
    local providerStatus = provider.status or (provider.enabled and "available" or "offline")
    local statusText = providerStatus == "available" and "PROVIDER AVAILABLE"
        or providerStatus == "busy" and "PROVIDER BUSY" or "PROVIDER OFFLINE"
    local statusColor = providerStatus == "available" and COLORS.green
        or providerStatus == "busy" and { 0.9, 0.68, 0.34 } or COLORS.muted

    if self.headerStatus then
        self.headerStatus:SetText(statusText)
        self.headerStatus:SetTextColor(statusColor[1], statusColor[2], statusColor[3])
    end

    if self.providerWidgets then
        local widgets = self.providerWidgets
        local statusLabel = providerStatus == "available" and "AVAILABLE"
            or providerStatus == "busy" and "BUSY" or "OFFLINE"

        if not widgets.displayName:HasFocus() then
            widgets.displayName:SetText(provider.displayName or "")
        end
        if not widgets.note:HasFocus() then
            widgets.note:SetText(provider.note or "")
        end

        if widgets.statusButtons then
            for status, button in pairs(widgets.statusButtons) do
                button:SetActive(status == providerStatus, true)
            end
        end
        if widgets.previewName then
            local displayName = tostring(provider.displayName or "")
            widgets.previewName:SetText(displayName ~= "" and displayName or "Your Mage name")
            widgets.previewStatus:SetText(statusLabel)
            widgets.previewStatus:SetTextColor(statusColor[1], statusColor[2], statusColor[3])
            if widgets.previewStatusDot then
                widgets.previewStatusDot:SetVertexColor(statusColor[1], statusColor[2], statusColor[3], 1)
            end
            local note = tostring(provider.note or "")
            widgets.previewNote:SetText(note ~= "" and note or "Your provider note will appear here.")
        end

        for serviceID, row in pairs(widgets.previewRows or {}) do
            local setting = profile.services and profile.services[serviceID]
            local professionAvailable = serviceID ~= "enchanting"
                or not (self.ProfessionScan and self.ProfessionScan.available)
                or enchantingProfession ~= nil
            if setting and setting.enabled and professionAvailable then
                row.frame:Show()
                row.name:SetText(self.Services[serviceID].name)
                local price = tostring(setting.price or "")
                row.price:SetText(price ~= "" and price or "Price on request")
                row.price:SetTextColor(COLORS.green[1], COLORS.green[2], COLORS.green[3])
            else
                row.frame:Hide()
            end
        end

        -- Reflow only visible services so inactive entries never reserve vertical space.
        local visibleServiceCount = 0
        for _, serviceID in ipairs(self.ServiceOrder or {}) do
            local row = widgets.previewRows and widgets.previewRows[serviceID]
            if row and row.frame:IsShown() then
                row.frame:ClearAllPoints()
                row.frame:SetPoint("TOPLEFT", widgets.previewPanel, "TOPLEFT",
                    16, -224 - (visibleServiceCount * 48))
                visibleServiceCount = visibleServiceCount + 1
            end
        end
        if widgets.resizePanels then
            widgets.resizePanels(visibleServiceCount)
        end

        local activeProfessionNames = {}
        for _, profession in ipairs((self.ProfessionScan and self.ProfessionScan.professions) or {}) do
            local config = self:GetProfessionServiceConfig(profession.key)
            if config and config.enabled then
                local professionLabel = tostring(profession.name)
                local professionPrice = tostring(config.price or "")
                if professionPrice ~= "" then
                    professionLabel = professionLabel .. " (" .. professionPrice .. ")"
                end
                activeProfessionNames[#activeProfessionNames + 1] = professionLabel
            end
        end
        if widgets.previewProfessions then
            if #activeProfessionNames > 0 then
                widgets.previewProfessions:SetText("PROFESSIONS  ·  " .. table.concat(activeProfessionNames, ", "))
            else
                widgets.previewProfessions:SetText("No additional profession services enabled.")
            end
        end
    end

    self:RefreshProfessionServicesUI()
    self:RefreshProfessionCatalogUI()
    self:RefreshCatalogUI()
    self:RefreshSpellbookUI()
    self:RefreshEnchantingUI()
    self:RefreshOrdersUI()
    self:RefreshProviderDiscoveryUI()
    self:RefreshOverviewUI()
end

function ns:ShowTab(tabName)
    if InCombatLockdown and InCombatLockdown() then
        print("|cffffaa55ArcaneDesk:|r Workspace navigation is locked during combat; Make buttons remain usable.")
        return
    end
    self.currentTab = tabName
    if self:GetSetting("rememberLastTab", true) then
        self:GetProfile().settings.lastTab = tabName
    end
    for name, page in pairs(self.pages or {}) do
        if name == tabName then page:Show() else page:Hide() end
    end
    for name, button in pairs(self.sidebarButtons or {}) do
        button:SetActive(name == tabName)
    end
    self:RefreshUI()
end

function ns:CreateMainFrame()
    if self.mainFrame then return end

    local frame = CreateFrame("Frame", "ArcaneDeskMainFrame", UIParent)

    local settings = self:GetProfile().settings or {}
    local uiWidth = UIParent:GetWidth() or MAIN_WIDTH
    local uiHeight = UIParent:GetHeight() or MAIN_HEIGHT
    local maxWidth = math.max(MIN_MAIN_WIDTH, uiWidth - 24)
    local maxHeight = math.max(MIN_MAIN_HEIGHT, uiHeight - 24)
    local defaultWidth = math.min(MAIN_WIDTH, maxWidth)
    local defaultHeight = math.min(MAIN_HEIGHT, maxHeight)
    local savedSize = settings.mainFrameSizeV1
    local initialWidth = defaultWidth
    local initialHeight = defaultHeight
    if type(savedSize) == "table" then
        if type(savedSize.width) == "number" then
            initialWidth = math.max(MIN_MAIN_WIDTH, math.min(maxWidth, savedSize.width))
        end
        if type(savedSize.height) == "number" then
            initialHeight = math.max(MIN_MAIN_HEIGHT, math.min(maxHeight, savedSize.height))
        end
    end
    frame:SetSize(initialWidth, initialHeight)
    frame:SetScale(tonumber(settings.uiScale) or 1.0)
    frame:SetResizable(true)
    if frame.SetResizeBounds then
        frame:SetResizeBounds(MIN_MAIN_WIDTH, MIN_MAIN_HEIGHT, maxWidth, maxHeight)
    else
        if frame.SetMinResize then frame:SetMinResize(MIN_MAIN_WIDTH, MIN_MAIN_HEIGHT) end
        if frame.SetMaxResize then frame:SetMaxResize(maxWidth, maxHeight) end
    end

    -- Use a fresh key: the previous release could save an off-screen position.
    local savedPosition = settings.mainFramePositionV2

    if type(savedPosition) == "table"
        and type(savedPosition.x) == "number"
        and type(savedPosition.y) == "number"
        and savedPosition.x >= 0 and savedPosition.x <= 1
        and savedPosition.y >= 0 and savedPosition.y <= 1 then
        local centerX = savedPosition.x * uiWidth
        local centerY = savedPosition.y * uiHeight

        -- Keep the full window inside the usable screen area.
        local halfWidth = math.min(initialWidth / 2, uiWidth / 2)
        local halfHeight = math.min(initialHeight / 2, uiHeight / 2)
        centerX = math.max(halfWidth, math.min(uiWidth - halfWidth, centerX))
        centerY = math.max(halfHeight, math.min(uiHeight - halfHeight, centerY))
        frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", centerX, centerY)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
    frame:SetFrameStrata("DIALOG")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:SetClampedToScreen(true)

    Background(frame, COLORS.window)

    local topBorder = frame:CreateTexture(nil, "BORDER")
    topBorder:SetHeight(1)
    topBorder:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    topBorder:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    SetTextureColor(topBorder, COLORS.gold)

    local bottomBorder = frame:CreateTexture(nil, "BORDER")
    bottomBorder:SetHeight(1)
    bottomBorder:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    bottomBorder:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    SetTextureColor(bottomBorder, COLORS.gold)

    local leftBorder = frame:CreateTexture(nil, "BORDER")
    leftBorder:SetWidth(1)
    leftBorder:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    leftBorder:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    SetTextureColor(leftBorder, COLORS.gold)

    local rightBorder = frame:CreateTexture(nil, "BORDER")
    rightBorder:SetWidth(1)
    rightBorder:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    rightBorder:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    SetTextureColor(rightBorder, COLORS.gold)

    local innerBackground = frame:CreateTexture(nil, "BACKGROUND")
    innerBackground:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    innerBackground:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
    innerBackground:SetColorTexture(COLORS.window[1], COLORS.window[2], COLORS.window[3], 1)

    local header = CreateFrame("Frame", nil, frame)
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
    header:SetHeight(70)
    Background(header, COLORS.header)

    local headerRule = header:CreateTexture(nil, "ARTWORK")
    headerRule:SetHeight(2)
    headerRule:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    headerRule:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    SetTextureColor(headerRule, COLORS.gold)

    local logo = CreateFrame("Frame", nil, header)
    logo:SetSize(38, 38)
    logo:SetPoint("LEFT", header, "LEFT", 18, 0)
    local logoTexture = logo:CreateTexture(nil, "ARTWORK")
    logoTexture:SetAllPoints(logo)
    logoTexture:SetTexture("Interface\\AddOns\\ArcaneDesk\\assets\\ArcaneDesk-Icon")

    local title = Label(header, "ARCANEDESK", "GameFontNormalLarge", "TOPLEFT", header, "TOPLEFT", 68, -15, 300)
    title:SetTextColor(0.96, 0.88, 0.73)
    local subtitle = Label(header, "ARCANE SERVICE MARKETPLACE", "GameFontNormalSmall", "TOPLEFT", header, "TOPLEFT", 69, -43, 340)
    subtitle:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])

    self.headerVersion = Label(header, self.VERSION or "0.6.0-alpha", "GameFontNormalSmall",
        "TOPRIGHT", header, "TOPRIGHT", -54, -28, 110)
    self.headerVersion:SetJustifyH("RIGHT")
    self.headerStatus = Label(header, "LOCAL PROFILE", "GameFontNormalSmall",
        "TOPRIGHT", header, "TOPRIGHT", -180, -28, 120)
    self.headerStatus:SetJustifyH("RIGHT")
    self.headerStatus:SetTextColor(COLORS.green[1], COLORS.green[2], COLORS.green[3])

    local close = CreateFrame("Button", nil, header, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", header, "TOPRIGHT", -5, -5)
    close:SetScript("OnClick", function()
        if InCombatLockdown and InCombatLockdown() then
            print("|cffffaa55ArcaneDesk:|r Close the workspace after combat.")
            return
        end
        frame:Hide()
    end)

    local moving, sizing = false, false
    local function SaveFramePosition()
        local x, y = frame:GetCenter()
        local width = UIParent:GetWidth()
        local height = UIParent:GetHeight()
        if not x or not y or not width or not height or width <= 0 or height <= 0 then
            return
        end

        -- Clamp the saved center as well, so an invalid drag cannot persist
        -- a position that hides the title bar outside the screen.
        local halfWidth = math.min((frame:GetWidth() or initialWidth) / 2, width / 2)
        local halfHeight = math.min((frame:GetHeight() or initialHeight) / 2, height / 2)
        x = math.max(halfWidth, math.min(width - halfWidth, x))
        y = math.max(halfHeight, math.min(height - halfHeight, y))

        local profile = ns:GetProfile()
        profile.settings = profile.settings or {}
        profile.settings.mainFramePositionV2 = {
            x = x / width,
            y = y / height,
        }
    end

    local function SaveFrameSize()
        local profile = ns:GetProfile()
        profile.settings = profile.settings or {}
        profile.settings.mainFrameSizeV1 = {
            width = frame:GetWidth(),
            height = frame:GetHeight(),
        }
    end

    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_REGEN_DISABLED" and (moving or sizing) then
            moving, sizing = false, false
            if not (InCombatLockdown and InCombatLockdown()) then
                frame:StopMovingOrSizing()
                SaveFramePosition()
                SaveFrameSize()
            end
        elseif event == "PLAYER_REGEN_ENABLED" then
            for _, rows in pairs(ns.catalogRows or {}) do
                for _, widgets in pairs(rows) do
                    if widgets.make and widgets.make.ApplyPendingMakeSpell then
                        widgets.make:ApplyPendingMakeSpell()
                    end
                end
            end
            if ns.pendingMainUIRefresh then
                ns.pendingMainUIRefresh = nil
                if ns.mainFrame and ns.mainFrame:IsShown() then
                    ns:RefreshUI()
                end
            end
        end
    end)

    frame:SetScript("OnHide", function()
        if moving or sizing then
            moving, sizing = false, false
            if not (InCombatLockdown and InCombatLockdown()) then
                frame:StopMovingOrSizing()
            end
        end
        SaveFramePosition()
        SaveFrameSize()
    end)

    -- Use WoW's native drag lifecycle so the drag reliably ends even when
    -- the cursor is released outside the narrow title bar.
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        if InCombatLockdown and InCombatLockdown() then return end
        if ns:GetSetting("lockWindow", false) then return end
        moving = true
        frame:StartMoving()
    end)
    header:SetScript("OnDragStop", function()
        if not moving then return end
        moving = false
        if not (InCombatLockdown and InCombatLockdown()) then
            frame:StopMovingOrSizing()
            SaveFramePosition()
        end
    end)

    -- Drag the lower-right corner to resize; dimensions persist per character.
    local resizeHandle = CreateFrame("Button", nil, frame)
    resizeHandle:SetSize(20, 20)
    resizeHandle:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -3, 3)
    resizeHandle:SetFrameLevel(frame:GetFrameLevel() + 30)
    resizeHandle:EnableMouse(true)
    local grip = resizeHandle:CreateTexture(nil, "ARTWORK")
    grip:SetSize(12, 12)
    grip:SetPoint("BOTTOMRIGHT", resizeHandle, "BOTTOMRIGHT", -2, 2)
    grip:SetTexture("Interface\\Buttons\\WHITE8X8")
    grip:SetVertexColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3], 0.85)
    local hover = resizeHandle:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints(resizeHandle)
    hover:SetColorTexture(1, 1, 1, 0.12)
    resizeHandle:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" or (InCombatLockdown and InCombatLockdown()) then return end
        sizing = true
        frame:StartSizing("BOTTOMRIGHT")
    end)
    resizeHandle:SetScript("OnMouseUp", function()
        if not sizing then return end
        sizing = false
        if not (InCombatLockdown and InCombatLockdown()) then
            frame:StopMovingOrSizing()
            SaveFrameSize()
            SaveFramePosition()
            if ns.RefreshUI then ns:RefreshUI() end
        end
    end)
    resizeHandle:SetScript("OnEnter", function()
        GameTooltip:SetOwner(resizeHandle, "ANCHOR_TOPLEFT")
        GameTooltip:SetText("Drag to resize ArcaneDesk")
        GameTooltip:Show()
    end)
    resizeHandle:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local function UpdateProfessionRowWidths()
        local childWidth = math.max(700, (frame:GetWidth() or initialWidth) - 260)
        local function UpdateRows(child, rows, isEnchanting)
            if child then child:SetWidth(childWidth) end
            for _, row in pairs(rows or {}) do
                local rowWidth = childWidth - 16
                row:SetWidth(rowWidth)
                if row.name then row.name:SetWidth(math.max(250, rowWidth - (isEnchanting and 410 or 400))) end
                if row.detail then row.detail:SetWidth(math.max(240, rowWidth - 410)) end
                if row.description then row.description:SetWidth(math.max(240, rowWidth - 410)) end
                if row.meta then row.meta:SetWidth(math.max(240, rowWidth - 410)) end
                if row.offer and row.price and row.save then
                    row.offer:ClearAllPoints()
                    row.price:ClearAllPoints()
                    row.save:ClearAllPoints()
                    row.save:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -12, 8)
                    row.price:SetPoint("RIGHT", row.save, "LEFT", -8, 0)
                    row.offer:SetPoint("RIGHT", row.price, "LEFT", -8, 0)
                end
            end
        end
        UpdateRows(ns.professionCatalogChild, ns.professionCatalogRows, false)
        UpdateRows(ns.enchantingChild, ns.enchantingRows, true)
    end

    local filterLayoutRefreshPending = false
    local function QueueFilterLayoutRefresh()
        if filterLayoutRefreshPending then return end
        filterLayoutRefreshPending = true
        local function RefreshFilterLayouts()
            filterLayoutRefreshPending = false
            if self.professionCatalogChild and self.RefreshProfessionCatalogUI then
                self:RefreshProfessionCatalogUI()
            end
        end
        if C_Timer and type(C_Timer.After) == "function" then
            C_Timer.After(0.12, RefreshFilterLayouts)
        else
            RefreshFilterLayouts()
        end
    end

    frame:SetScript("OnSizeChanged", function()
        UpdateProfessionRowWidths()
        QueueFilterLayoutRefresh()
    end)

    local sidebar = CreateFrame("Frame", nil, frame)
    sidebar:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -82)
    sidebar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 12, 12)
    sidebar:SetWidth(162)
    Background(sidebar, COLORS.sidebar)

    Label(sidebar, "WORKSPACE", "GameFontNormalSmall", "TOPLEFT", sidebar, "TOPLEFT", 14, -18, 130)
        :SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])

    local content = CreateFrame("Frame", nil, frame)
    content:SetPoint("TOPLEFT", frame, "TOPLEFT", 190, -86)
    content:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -18, 18)
    Background(content, COLORS.panel)

    local tabs = {
        { id = "overview", label = "Overview" },
        { id = "services", label = "Services" },
        { id = "professions", label = "Professions" },
        { id = "catalog", label = "Item Catalog" },
        { id = "spellbook", label = "Spellbook" },
        { id = "provider", label = "Provider" },
        { id = "discovery", label = "Discovery" },
        { id = "orders", label = "Orders" },
        { id = "settings", label = "Settings" },
    }

    self.pages = {}
    self.sidebarButtons = {}
    self.tabs = self.sidebarButtons

    for index, tab in ipairs(tabs) do
        local button = Button(sidebar, tab.label, 144, 36)
        button:SetPoint("TOPLEFT", sidebar, "TOPLEFT", 9, -42 - ((index - 1) * 43))
        button.label:ClearAllPoints()
        button.label:SetPoint("LEFT", button, "LEFT", 14, 0)
        button.label:SetPoint("RIGHT", button, "RIGHT", -30, 0)
        button.label:SetJustifyH("LEFT")
        local tabID = tab.id
        button:SetText(tab.label)
        button:SetScript("OnClick", function() self:ShowTab(tabID) end)
        self.sidebarButtons[tabID] = button
    end

    self.pages.overview = self:CreateOverviewPage(content)
    self.pages.services = self:CreateServicesPage(content)
    self.pages.professions = self:CreateProfessionCatalogPage(content)
    self.pages.catalog = self:CreateCatalogPage(content)
    self.pages.spellbook = self:CreateSpellbookPage(content)
    self.pages.provider = self:CreateProviderPage(content)
    self.pages.discovery = self:CreateProviderDiscoveryPage(content)
    self.pages.orders = self:CreateOrdersPage(content)
    self.pages.settings = self:CreateSettingsPage(content)

    self.mainFrame = frame
    UpdateProfessionRowWidths()
    local rememberedTab = self:GetSetting("rememberLastTab", true)
        and self:GetProfile().settings.lastTab or nil
    if type(rememberedTab) ~= "string" or not self.pages[rememberedTab] then
        rememberedTab = "overview"
    end
    self:ShowTab(rememberedTab)
    frame:Hide()
end


local ORDER_NOTIFICATION_SECONDS = 12
local ORDER_STATUS_NOTIFICATION_SECONDS = 8

local ORDER_STATUS_TITLES = {
    accepted = "ORDER ACCEPTED",
    declined = "ORDER DECLINED",
    completed = "ORDER COMPLETED",
    cancelled = "ORDER CANCELLED",
}

local ORDER_STATUS_MESSAGES = {
    accepted = "The provider accepted your request.",
    declined = "The provider declined your request.",
    completed = "Your service request has been completed.",
    cancelled = "The service request was cancelled.",
}

local function NotificationKey(kind, order, status)
    return table.concat({
        tostring(kind or ""),
        tostring(order and order.id or ""),
        tostring(status or ""),
    }, ":")
end

function ns:EnsureOrderNotificationFrame()
    if self.orderNotificationFrame then return self.orderNotificationFrame end

    local frame = CreateFrame("Frame", "ArcaneDeskOrderNotificationFrame", UIParent)
    frame:SetSize(440, 204)
    frame:SetPoint("TOP", UIParent, "TOP", 0, -132)
    frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(100)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    Background(frame, COLORS.card)
    Outline(frame, { 0.48, 0.39, 0.25, 1 })

    local header = frame:CreateTexture(nil, "BORDER")
    header:SetHeight(42)
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
    SetTextureColor(header, COLORS.header)

    local accent = frame:CreateTexture(nil, "ARTWORK")
    accent:SetWidth(4)
    accent:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    accent:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 1)
    SetTextureColor(accent, COLORS.gold)

    local brand = Label(frame, "ARCANEDESK", "GameFontNormalSmall",
        "TOPLEFT", frame, "TOPLEFT", 18, -11, 250)
    brand:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])

    frame.title = Label(frame, "NEW SERVICE REQUEST", "GameFontNormalLarge",
        "TOPLEFT", frame, "TOPLEFT", 18, -52, 350)
    frame.title:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3])

    frame.customer = Label(frame, "", "GameFontHighlightSmall",
        "TOPLEFT", frame, "TOPLEFT", 18, -80, 400)
    frame.service = Label(frame, "", "GameFontNormal",
        "TOPLEFT", frame, "TOPLEFT", 18, -101, 400)
    frame.request = Label(frame, "", "GameFontHighlightSmall",
        "TOPLEFT", frame, "TOPLEFT", 18, -123, 400)
    frame.price = Label(frame, "", "GameFontNormalSmall",
        "TOPLEFT", frame, "TOPLEFT", 18, -145, 400)
    frame.price:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])

    frame.accept = Button(frame, "ACCEPT", 184, 30)
    frame.accept:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 18, 12)
    frame.accept.background:SetColorTexture(0.13, 0.31, 0.21, 1)
    frame.accept.label:SetTextColor(0.84, 1, 0.88)
    frame.accept:SetScript("OnClick", function()
        local current = frame.currentOrder
        if not current then return end
        if ns:SetOrderStatus(current.id, "accepted") then
            ns:DismissOrderNotification()
        end
    end)

    frame.decline = Button(frame, "DECLINE", 184, 30)
    frame.decline:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -18, 12)
    frame.decline.background:SetColorTexture(0.34, 0.16, 0.16, 1)
    frame.decline.label:SetTextColor(1, 0.86, 0.84)
    frame.decline:SetScript("OnClick", function()
        local current = frame.currentOrder
        if not current then return end
        if ns:SetOrderStatus(current.id, "declined") then
            ns:DismissOrderNotification()
        end
    end)

    frame.close = Button(frame, "X", 24, 22)
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, -8)
    frame.close:SetScript("OnClick", function()
        ns:DismissOrderNotification()
    end)

    frame:Hide()
    self.orderNotificationFrame = frame
    return frame
end

function ns:ShowNextOrderNotification()
    local frame = self.orderNotificationFrame
    if not frame or frame:IsShown() then return end

    local queue = self.orderNotificationQueue or {}
    while #queue > 0 do
        local notification = table.remove(queue, 1)
        local order = notification and (notification.order or notification)
        local kind = notification and notification.kind or "incoming"
        local valid = type(order) == "table"
            and ((kind == "incoming" and order.status == "pending")
                or (kind == "status" and ORDER_STATUS_TITLES[notification.status] ~= nil))

        if valid then
            self.activeOrderNotification = notification
            frame.currentNotification = notification
            frame.currentOrder = order

            if kind == "incoming" then
                frame.title:SetText("NEW SERVICE REQUEST")
                frame.title:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3])
                frame.customer:SetText("CUSTOMER  ·  " .. tostring(
                    order.buyer or order.peerDisplay or order.peer or "Unknown player"))
                frame.price:SetText("OFFER  ·  " .. (
                    tostring(order.price or "") ~= "" and tostring(order.price) or "On request"))
                frame.accept:Show()
                frame.decline:Show()
            else
                local status = notification.status
                frame.title:SetText(ORDER_STATUS_TITLES[status])
                local color = (status == "accepted" or status == "completed")
                    and COLORS.green or (status == "declined" and COLORS.red or COLORS.muted)
                frame.title:SetTextColor(color[1], color[2], color[3])
                frame.customer:SetText("PROVIDER  ·  " .. tostring(
                    order.peerDisplay or order.peer or "Unknown provider"))
                frame.price:SetText(notification.detail
                    or ORDER_STATUS_MESSAGES[status] or "Your order status has changed.")
                frame.accept:Hide()
                frame.decline:Hide()
            end

            frame.service:SetText("SERVICE  ·  " .. tostring(order.service or "Service"))
            frame.request:SetText("REQUEST  ·  " .. tostring(order.request or ""))
            frame:Show()

            self.orderNotificationToken = (self.orderNotificationToken or 0) + 1
            local token = self.orderNotificationToken
            local duration = kind == "incoming"
                and ORDER_NOTIFICATION_SECONDS or ORDER_STATUS_NOTIFICATION_SECONDS
            if C_Timer and type(C_Timer.After) == "function" then
                C_Timer.After(duration, function()
                    if ns.orderNotificationToken == token
                        and ns.activeOrderNotification == notification then
                        ns:DismissOrderNotification()
                    end
                end)
            end
            return
        end
    end
end

function ns:DismissOrderNotification()
    self.orderNotificationToken = (self.orderNotificationToken or 0) + 1
    self.activeOrderNotification = nil
    if self.orderNotificationFrame then
        self.orderNotificationFrame.currentNotification = nil
        self.orderNotificationFrame.currentOrder = nil
        self.orderNotificationFrame:Hide()
    end
    self:ShowNextOrderNotification()
end

local function QueueOrderNotification(self, notification)
    if self:GetSetting("showNotifications", true) == false then return false end
    local key = notification.key
    local active = self.activeOrderNotification
    if active and active.key == key then return false end

    self.orderNotificationQueue = self.orderNotificationQueue or {}
    for _, queued in ipairs(self.orderNotificationQueue) do
        if queued.key == key then return false end
    end

    self.orderNotificationQueue[#self.orderNotificationQueue + 1] = notification
    self:EnsureOrderNotificationFrame()
    self:ShowNextOrderNotification()
    return true
end

function ns:ShowIncomingOrderNotification(order)
    if type(order) ~= "table" or order.remote ~= true
        or order.role ~= "provider" or order.status ~= "pending" then
        return false
    end

    local orderID = tostring(order.id or "")
    if orderID == "" then return false end
    return QueueOrderNotification(self, {
        kind = "incoming",
        key = NotificationKey("incoming", order),
        order = order,
    })
end

function ns:ShowOrderStatusNotification(order, status, detail)
    if type(order) ~= "table" or order.remote ~= true
        or order.role ~= "buyer" or not ORDER_STATUS_TITLES[status] then
        return false
    end

    local orderID = tostring(order.id or "")
    if orderID == "" then return false end
    return QueueOrderNotification(self, {
        kind = "status",
        key = NotificationKey("status", order, status),
        order = order,
        status = status,
        detail = detail,
    })
end

function ns:ShowGoldReceiptDialog(orderID)
    if InCombatLockdown and InCombatLockdown() then
        print("|cffffaa55ArcaneDesk:|r Gold receipts can only be entered outside combat.")
        return false
    end

    local order
    for _, candidate in ipairs(self:GetOrders()) do
        if tostring(candidate.id) == tostring(orderID) then
            order = candidate
            break
        end
    end
    if not order then return false end

    local canReceiveGold = order.remote ~= true or order.role == "provider"
    if not canReceiveGold then return false end
    if order.status ~= "accepted" and order.status ~= "completed" then
        return false
    end
    if order.goldReceivedHundredths ~= nil then
        return false
    end

    local frame = self.goldReceiptDialog
    if not frame then
        frame = CreateFrame("Frame", "ArcaneDeskGoldReceiptDialog", UIParent)
        frame:SetSize(430, 232)
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 35)
        frame:SetFrameStrata("DIALOG")
        frame:SetFrameLevel(160)
        frame:SetClampedToScreen(true)
        frame:EnableMouse(true)
        Background(frame, COLORS.card)
        Outline(frame, { 0.48, 0.39, 0.25, 1 })

        local header = frame:CreateTexture(nil, "BORDER")
        header:SetHeight(42)
        header:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
        header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
        SetTextureColor(header, COLORS.header)

        frame.title = Label(frame, "COMPLETE ORDER", "GameFontNormalLarge",
            "TOPLEFT", frame, "TOPLEFT", 16, -14, 360)
        frame.title:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
        frame.detail = Label(frame, "", "GameFontHighlightSmall",
            "TOPLEFT", frame, "TOPLEFT", 16, -60, 396)
        frame.amountLabel = Label(frame, "GOLD RECEIVED", "GameFontNormalSmall",
            "TOPLEFT", frame, "TOPLEFT", 16, -96, 180)
        frame.amountLabel:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
        frame.amount = EditBox(frame, 170, 16)
        frame.amount:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -118)
        frame.hint = Label(frame,
            "Example: 12.50 = 12g 50s. Enter 0 if it was free or unpaid.",
            "GameFontHighlightSmall", "TOPLEFT", frame, "TOPLEFT", 198, -126, 214)
        frame.message = Label(frame, "", "GameFontHighlightSmall",
            "BOTTOMLEFT", frame, "BOTTOMLEFT", 16, 52, 396)
        frame.message:SetTextColor(COLORS.red[1], COLORS.red[2], COLORS.red[3])

        frame.confirm = Button(frame, "COMPLETE ORDER", 184, 30)
        frame.confirm:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 16, 12)
        frame.confirm.background:SetColorTexture(0.13, 0.31, 0.21, 1)
        frame.confirm.label:SetTextColor(0.84, 1, 0.88)
        frame.cancel = Button(frame, "CANCEL", 184, 30)
        frame.cancel:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -16, 12)
        frame.cancel:SetScript("OnClick", function() frame:Hide() end)

        local function SubmitGoldReceipt()
            if not frame.orderID then return end
            local ok, result = ns:SetOrderGoldReceived(frame.orderID, frame.amount:GetText())
            if ok then
                frame:Hide()
            else
                frame.message:SetText(tostring(result or "Could not save gold received."))
                frame.message:SetTextColor(COLORS.red[1], COLORS.red[2], COLORS.red[3])
            end
        end
        frame.confirm:SetScript("OnClick", SubmitGoldReceipt)
        frame.amount:SetScript("OnEnterPressed", SubmitGoldReceipt)
        frame.amount:SetScript("OnEscapePressed", function() frame:Hide() end)
        self.goldReceiptDialog = frame
    end

    local isRecordingCompletedOrder = order.status == "completed"
    frame.orderID = order.id
    frame.title:SetText(isRecordingCompletedOrder and "RECORD GOLD RECEIVED" or "COMPLETE ORDER")
    frame.confirm:SetText(isRecordingCompletedOrder and "RECORD GOLD" or "COMPLETE ORDER")
    frame.detail:SetText(
        tostring(order.service or "Service") .. "  ·  "
        .. tostring(order.buyer or order.peerDisplay or order.peer or "Customer")
        .. "  ·  " .. tostring(order.request or "")
    )
    frame.amount:SetText("")
    frame.message:SetText("")
    frame:Show()
    return true
end


SLASH_ARCANEDESK1 = "/ad"
SlashCmdList.ARCANEDESK = function(message)
    local command, argument = (message or ""):match("^(%S+)%s*(.-)$")
    command = string.lower(command or "")

    if command == "test" then
        if ns.TestCommunication then
            ns:TestCommunication(argument)
        else
            print("|cffff5555ArcaneDesk:|r Communication module is unavailable.")
        end
        return
    elseif command == "channeltest" then
        if ns.TestChannelCommunication then
            ns:TestChannelCommunication()
        else
            print("|cffff5555ArcaneDesk:|r Channel test is unavailable.")
        end
        return
    elseif command == "reset" then
        if InCombatLockdown and InCombatLockdown() then
            print("|cffffaa55ArcaneDesk:|r Window position can only be reset outside combat.")
            return
        end
        local profile = ns:GetProfile()
        profile.settings = profile.settings or {}
        profile.settings.mainFramePosition = nil
        profile.settings.mainFramePositionV2 = nil
        profile.settings.mainFrameSizeV1 = nil
        if not ns.mainFrame then ns:CreateMainFrame() end
        ns.mainFrame:StopMovingOrSizing()
        local uiWidth = UIParent:GetWidth() or MAIN_WIDTH
        local uiHeight = UIParent:GetHeight() or MAIN_HEIGHT
        local resetWidth = math.min(MAIN_WIDTH, math.max(MIN_MAIN_WIDTH, uiWidth - 24))
        local resetHeight = math.min(MAIN_HEIGHT, math.max(MIN_MAIN_HEIGHT, uiHeight - 24))
        ns.mainFrame:SetSize(resetWidth, resetHeight)
        ns.mainFrame:ClearAllPoints()
        ns.mainFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        ns.mainFrame:Show()
        print("|cffd9b46aArcaneDesk:|r Window position reset to screen center.")
        return
    elseif command == "help" then
        print("|cffd9b46aArcaneDesk commands:|r")
        print("/ad - open or close ArcaneDesk")
        print("/ad reset - center the window and clear its saved position")
        print("/ad test CharacterName - test direct addon communication")
        print("/ad channeltest - test custom-channel addon communication")
        return
    end

    if InCombatLockdown and InCombatLockdown() then
        print("|cffffaa55ArcaneDesk:|r Open/close the workspace outside combat. Keep it open before combat to use Make.")
        return
    end
    if not ns.mainFrame then ns:CreateMainFrame() end
    if ns.mainFrame:IsShown() then
        ns.mainFrame:Hide()
    else
        ns.mainFrame:Show()
        ns:RefreshUI()
    end
end
