local addonName, ns = ...
ns = ns or _G.MageServices or {}
_G.MageServices = ns

function ns:CreateMainFrame()
    if self.mainFrame then return end
    local frame = CreateFrame("Frame", "MageServicesMainFrame", UIParent, "BasicFrameTemplateWithInset")
    frame:SetSize(520, 360)
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()

    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("TOP", 0, -5)
    title:SetText("Mage Services")

    local subtitle = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    subtitle:SetPoint("TOPLEFT", 18, -42)
    subtitle:SetText("Universal Mage marketplace | Alpha 0.1.0")

    local status = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    status:SetPoint("TOPLEFT", 18, -75)
    status:SetText("Welcome! Provider profiles and service listings are coming next.")

    self.mainFrame = frame
end

SLASH_MAGESERVICES1 = "/mageservices"
SLASH_MAGESERVICES2 = "/msvc"
SlashCmdList.MAGESERVICES = function()
    if not ns.mainFrame then ns:CreateMainFrame() end
    if ns.mainFrame:IsShown() then ns.mainFrame:Hide() else ns.mainFrame:Show() end
end
