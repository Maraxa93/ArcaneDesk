local addonName, ns = ...
ns = ns or _G.MageServices or {}
_G.MageServices = ns

ns.Services = ns.Services or {}
ns.Services.enchanting = {
    id = "enchanting",
    name = "Enchanting",
    description = "Enchanting services and recipes your character knows.",
}
ns.ServiceOrder = ns.ServiceOrder or {}
ns.ServiceOrder[3] = "enchanting"
