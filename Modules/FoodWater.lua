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
    { key = "muffin", name = "Conjured Muffin", detail = "Food · Rank 1 · Mage level 6", iconSpellID = 587 },
    { key = "bread", name = "Conjured Bread", detail = "Food · Rank 2 · Mage level 12", iconSpellID = 597 },
    { key = "rye", name = "Conjured Rye", detail = "Food · Rank 3 · Mage level 22", iconSpellID = 990 },
    { key = "pumpernickel", name = "Conjured Pumpernickel", detail = "Food · Rank 4 · Mage level 32", iconSpellID = 6129 },
    { key = "sourdough", name = "Conjured Sourdough", detail = "Food · Rank 5 · Mage level 42", iconSpellID = 10144 },
    { key = "sweetRoll", name = "Conjured Sweet Roll", detail = "Food · Rank 6 · Mage level 52", iconSpellID = 10145 },
    { key = "cinnamonRoll", name = "Conjured Cinnamon Roll", detail = "Food · Rank 7 · Mage level 60", iconSpellID = 28612 },
}

ns.Catalogs.water = {
    { key = "water", name = "Conjured Water", detail = "Water · Rank 1 · Mage level 4", iconSpellID = 5504 },
    { key = "freshWater", name = "Conjured Fresh Water", detail = "Water · Rank 2 · Mage level 10", iconSpellID = 5505 },
    { key = "purifiedWater", name = "Conjured Purified Water", detail = "Water · Rank 3 · Mage level 20", iconSpellID = 5506 },
    { key = "springWater", name = "Conjured Spring Water", detail = "Water · Rank 4 · Mage level 30", iconSpellID = 6127 },
    { key = "mineralWater", name = "Conjured Mineral Water", detail = "Water · Rank 5 · Mage level 40", iconSpellID = 10138 },
    { key = "sparklingWater", name = "Conjured Sparkling Water", detail = "Water · Rank 6 · Mage level 50", iconSpellID = 10139 },
    { key = "crystalWater", name = "Conjured Crystal Water", detail = "Water · Rank 7 · Mage level 60", iconSpellID = 10140 },
}
