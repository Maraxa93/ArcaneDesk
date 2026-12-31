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
    { key = "stormwind", name = "Stormwind", detail = "Alliance · Portal spell level 40" },
    { key = "ironforge", name = "Ironforge", detail = "Alliance · Portal spell level 40" },
    { key = "darnassus", name = "Darnassus", detail = "Alliance · Portal spell level 50" },
    { key = "orgrimmar", name = "Orgrimmar", detail = "Horde · Portal spell level 40" },
    { key = "undercity", name = "Undercity", detail = "Horde · Portal spell level 40" },
    { key = "thunderBluff", name = "Thunder Bluff", detail = "Horde · Portal spell level 50" },
}
