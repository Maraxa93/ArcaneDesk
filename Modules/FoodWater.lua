local addonName, ns = ...
ns = ns or _G.MageServices or {}
_G.MageServices = ns

ns.Services = ns.Services or {}
ns.Services.foodWater = {
    id = "foodWater",
    name = "Food & Water",
    description = "Conjured food and water for players, groups and raids.",
}
ns.ServiceOrder = ns.ServiceOrder or {}
ns.ServiceOrder[1] = "foodWater"
