local addonName, ns = ...
ns = ns or _G.MageServices or {}
_G.MageServices = ns

function ns:InitializeDatabase()
    MageServicesDB = MageServicesDB or {}
    MageServicesDB.profile = MageServicesDB.profile or {
        enabled = false,
        services = { foodWater = false, portals = false, enchanting = false },
        prices = {},
    }
end

function ns:Initialize()
    self:InitializeDatabase()
    if self.CreateMainFrame then self:CreateMainFrame() end
end
