local addonName, ns = ...
ns = ns or {}
_G.MageServices = ns

ns.addonName = addonName
ns.VERSION = "1.0.0-alpha.1"

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, event, loadedAddon)
    if loadedAddon ~= addonName then return end

    if type(MageServicesDB) ~= "table" then
        MageServicesDB = {}
    end

    if ns.Initialize then
        ns:Initialize()
    end
    self:UnregisterEvent("ADDON_LOADED")
end)
