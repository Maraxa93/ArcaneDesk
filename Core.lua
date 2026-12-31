local addonName, ns = ...
ns = ns or {}
_G.ArcaneDesk = ns

ns.addonName = addonName
ns.VERSION = "0.10.25-alpha"

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, event, loadedAddon)
    if loadedAddon ~= addonName then return end

    if type(ArcaneDeskDB) ~= "table" then
        ArcaneDeskDB = {}
    end

    if ns.Initialize then
        ns:Initialize()
    end
    self:UnregisterEvent("ADDON_LOADED")
end)
