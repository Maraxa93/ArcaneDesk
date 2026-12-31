local addonName, ns = ...
ns = ns or _G.MageServices or {}
_G.MageServices = ns

ns.Services = ns.Services or {}
ns.Services.portals = {
    id = "portals",
    name = "Portals",
    description = "Portal services to destinations your character can access.",
}
ns.ServiceOrder = ns.ServiceOrder or {}
ns.ServiceOrder[2] = "portals"
