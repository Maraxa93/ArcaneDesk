local addonName, ns = ...
ns = ns or _G.MageServices or {}
_G.MageServices = ns

ns.Services = ns.Services or {}
ns.ServiceOrder = ns.ServiceOrder or {}
ns.Services.portals = {
    id = "portals",
    name = "Portals",
    description = "Portal services to destinations your character can access.",
}
ns.ServiceOrder[2] = "portals"

ns.Catalogs = ns.Catalogs or {}
ns.Catalogs.portals = {
    { key = "stormwind", name = "Stormwind", detail = "Alliance · Portal spell level 40", iconSpellID = 10059 },
    { key = "ironforge", name = "Ironforge", detail = "Alliance · Portal spell level 40", iconSpellID = 11416 },
    { key = "darnassus", name = "Darnassus", detail = "Alliance · Portal spell level 50", iconSpellID = 11419 },
    { key = "orgrimmar", name = "Orgrimmar", detail = "Horde · Portal spell level 40", iconSpellID = 11417 },
    { key = "undercity", name = "Undercity", detail = "Horde · Portal spell level 40", iconSpellID = 11418 },
    { key = "thunderBluff", name = "Thunder Bluff", detail = "Horde · Portal spell level 50", iconSpellID = 11420 },
}
