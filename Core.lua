local addonName, ns = ...
ns = ns or {}
_G.MageServices = ns

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, event, loadedAddon)
    if loadedAddon ~= addonName then return end
    MageServicesDB = type(MageServicesDB) == "table" and MageServicesDB or {}
    if ns.Initialize then ns:Initialize() end
    self:UnregisterEvent("ADDON_LOADED")
end)
