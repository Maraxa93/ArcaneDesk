local addonName, ns = ...
ns = ns or _G.MageServices or {}
_G.MageServices = ns

ns.Services = ns.Services or {}
ns.ServiceOrder = ns.ServiceOrder or {}
ns.Services.foodWater = {
    id = "foodWater",
    name = "Food & Water",
    description = "Conjured food and water for players, groups and raids.",
}
ns.ServiceOrder[1] = "foodWater"

ns.Catalogs = ns.Catalogs or {}
ns.Catalogs.food = {
    { key = "muffin", name = "Conjured Muffin", detail = "Food · Rank 1 · Mage level 6" },
    { key = "bread", name = "Conjured Bread", detail = "Food · Rank 2 · Mage level 12" },
    { key = "rye", name = "Conjured Rye", detail = "Food · Rank 3 · Mage level 22" },
    { key = "pumpernickel", name = "Conjured Pumpernickel", detail = "Food · Rank 4 · Mage level 32" },
    { key = "sourdough", name = "Conjured Sourdough", detail = "Food · Rank 5 · Mage level 42" },
    { key = "sweetRoll", name = "Conjured Sweet Roll", detail = "Food · Rank 6 · Mage level 52" },
    { key = "cinnamonRoll", name = "Conjured Cinnamon Roll", detail = "Food · Rank 7 · Mage level 60" },
}

ns.Catalogs.water = {
    { key = "water", name = "Conjured Water", detail = "Water · Rank 1 · Mage level 4" },
    { key = "freshWater", name = "Conjured Fresh Water", detail = "Water · Rank 2 · Mage level 10" },
    { key = "purifiedWater", name = "Conjured Purified Water", detail = "Water · Rank 3 · Mage level 20" },
    { key = "springWater", name = "Conjured Spring Water", detail = "Water · Rank 4 · Mage level 30" },
    { key = "mineralWater", name = "Conjured Mineral Water", detail = "Water · Rank 5 · Mage level 40" },
    { key = "sparklingWater", name = "Conjured Sparkling Water", detail = "Water · Rank 6 · Mage level 50" },
    { key = "crystalWater", name = "Conjured Crystal Water", detail = "Water · Rank 7 · Mage level 60" },
}
