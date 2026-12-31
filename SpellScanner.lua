local addonName, ns = ...
ns = ns or _G.MageServices or {}
_G.MageServices = ns

local FOOD_KEYS_BY_RANK = {
    "muffin", "bread", "rye", "pumpernickel", "sourdough", "sweetRoll", "cinnamonRoll",
}

local WATER_KEYS_BY_RANK = {
    "water", "freshWater", "purifiedWater", "springWater", "mineralWater", "sparklingWater", "crystalWater",
}

local PORTAL_KEYS = {
    stormwind = "stormwind",
    ironforge = "ironforge",
    darnassus = "darnassus",
    orgrimmar = "orgrimmar",
    undercity = "undercity",
    thunderbluff = "thunderBluff",
}

local function Lower(value)
    return string.lower(tostring(value or ""))
end

local function ParseRank(subName)
    return tonumber(tostring(subName or ""):match("[Rr]ank%s*(%d+)"))
end

local function NormalizeKey(value)
    return Lower(value):gsub("[^%a]", "")
end

local function IsEnchantingProfession(info)
    if type(info) ~= "table" then return false end
    local name = Lower(info.professionName or info.name)
    return name:find("enchant", 1, true) ~= nil or tonumber(info.professionID) == 333
end

function ns:FindEnchantingSkillLine()
    local api = C_TradeSkillUI
    if not api or type(api.GetAllProfessionTradeSkillLines) ~= "function"
        or type(api.GetProfessionInfoBySkillLineID) ~= "function" then
        return nil, nil, "Forever profession discovery APIs are unavailable."
    end

    local ok, skillLineIDs = pcall(api.GetAllProfessionTradeSkillLines)
    if not ok or type(skillLineIDs) ~= "table" then
        return nil, nil, "Could not read the character's profession skill lines."
    end

    for _, skillLineID in ipairs(skillLineIDs) do
        local infoOK, info = pcall(api.GetProfessionInfoBySkillLineID, skillLineID)
        if infoOK and IsEnchantingProfession(info) then
            -- If the discovered line belongs to a child profession, open its parent
            -- profession window. For Enchanting this normally resolves to base ID 333.
            local baseProfessionID = tonumber(info.parentProfessionID)
                or tonumber(info.professionID)
                or tonumber(info.skillLineID)
                or tonumber(skillLineID)
            return skillLineID, baseProfessionID, info.professionName or info.name
        end
    end

    return nil, nil, "Enchanting was not found in this character's known professions."
end

function ns:OpenEnchantingProfession()
    local api = C_TradeSkillUI
    if not api or type(api.OpenTradeSkill) ~= "function" then
        self.EnchantingScan = {
            available = false,
            professionFound = false,
            recipes = {},
            message = "This client does not expose C_TradeSkillUI.OpenTradeSkill.",
        }
        if self.RefreshUI then self:RefreshUI() end
        return false
    end

    local skillLineID, professionID, professionName = self:FindEnchantingSkillLine()
    if not skillLineID then
        self.EnchantingScan = {
            available = true,
            professionFound = false,
            recipes = {},
            message = professionID or professionName or "Enchanting was not found.",
        }
        if self.RefreshUI then self:RefreshUI() end
        return false
    end

    self.EnchantingSkillLineID = skillLineID
    self.EnchantingProfessionID = professionID

    -- Forever's OpenTradeSkill expects the base profession ID from ProfessionInfo.
    -- GetAllProfessionTradeSkillLines can enumerate a different line (for example,
    -- a child line), so do not pass that enumerated ID when a base ID is available.
    local openProfessionID = tonumber(professionID) or tonumber(skillLineID)
    if not openProfessionID then
        self.EnchantingScan = {
            available = true,
            professionFound = true,
            recipes = {},
            message = "Enchanting was found, but its base profession ID could not be determined.",
        }
        if self.RefreshUI then self:RefreshUI() end
        return false
    end

    -- OpenTradeSkill requires a hardware event. This function is called directly
    -- from the Open Enchanting button's OnClick handler; keep this call synchronous.
    local opened = api.OpenTradeSkill(openProfessionID)

    if not opened then
        self.EnchantingScan = {
            available = true,
            professionFound = true,
            recipes = {},
            message = "Forever rejected OpenTradeSkill for base profession ID " .. tostring(openProfessionID)
                .. " (discovered line " .. tostring(skillLineID) .. "). Open Enchanting manually, then press Rescan.",
        }
        if self.RefreshUI then self:RefreshUI() end
        return false
    end

    self.EnchantingScan = {
        available = true,
        professionFound = true,
        recipes = {},
        message = "Opening Enchanting and loading the full recipe list...",
    }

    -- Apply recipe visibility after the profession window opens; these are
    -- ordinary configuration calls and may be safely guarded.
    if type(api.SetShowLearned) == "function" then
        pcall(api.SetShowLearned, true)
    end
    if type(api.SetShowUnlearned) == "function" then
        pcall(api.SetShowUnlearned, true)
    end

    if self.RefreshUI then self:RefreshUI() end

    if C_Timer and C_Timer.After then
        C_Timer.After(1.0, function()
            if ns.ScanEnchantingRecipes then
                local scan = ns:ScanEnchantingRecipes()
                if not scan or scan.professionOpen ~= true then
                    local currentProfession = ""
                    if type(api.GetBaseProfessionInfo) == "function" then
                        local currentOK, currentInfo = pcall(api.GetBaseProfessionInfo)
                        if currentOK and type(currentInfo) == "table" then
                            currentProfession = tostring(currentInfo.professionName or currentInfo.name or "")
                        end
                    end

                    local message = "OpenTradeSkill was called with base ID " .. tostring(openProfessionID)
                        .. " (discovered line " .. tostring(skillLineID)
                        .. "), but Enchanting did not become the active profession."
                    if currentProfession ~= "" then
                        message = message .. " Current profession: " .. currentProfession .. "."
                    else
                        message = message .. " No active profession window was detected."
                    end
                    if scan then scan.message = message end
                end
                if ns.RefreshUI then ns:RefreshUI() end
            end
        end)
    end
    return true
end

local function RecipeNameKey(value)
    return Lower(value):gsub("[^%w]", "")
end

local function GetLiveRecipeName(recipeID, fallback)
    if C_Spell and type(C_Spell.GetSpellName) == "function" then
        local ok, name = pcall(C_Spell.GetSpellName, recipeID)
        if ok and type(name) == "string" and name ~= "" then
            return name
        end
    end
    return fallback
end

local EQUIPMENT_SLOT_NAMES = {
    INVTYPE_HEAD = "Head",
    INVTYPE_NECK = "Neck",
    INVTYPE_SHOULDER = "Shoulder",
    INVTYPE_CLOAK = "Cloak",
    INVTYPE_CHEST = "Chest",
    INVTYPE_ROBE = "Chest",
    INVTYPE_BODY = "Shirt",
    INVTYPE_TABARD = "Tabard",
    INVTYPE_WRIST = "Bracers",
    INVTYPE_HAND = "Gloves",
    INVTYPE_WAIST = "Belt",
    INVTYPE_LEGS = "Legs",
    INVTYPE_FEET = "Boots",
    INVTYPE_FINGER = "Ring",
    INVTYPE_TRINKET = "Trinket",
    INVTYPE_WEAPON = "Weapon",
    INVTYPE_2HWEAPON = "Two-Handed Weapon",
    INVTYPE_WEAPONMAINHAND = "Weapon",
    INVTYPE_WEAPONOFFHAND = "Off-Hand",
    INVTYPE_SHIELD = "Shield",
    INVTYPE_HOLDABLE = "Off-Hand",
    INVTYPE_RANGED = "Ranged",
    INVTYPE_RANGEDRIGHT = "Ranged",
    INVTYPE_THROWN = "Ranged",
    INVTYPE_RELIC = "Relic",
}

local function GetItemEquipmentSlot(itemID, itemLink)
    itemID = tonumber(itemID)
    if not itemID and type(itemLink) == "string" then
        itemID = tonumber(itemLink:match("|Hitem:(%d+)") or itemLink:match("^item:(%d+)"))
    end
    if not itemID then return "Other" end

    local equipLoc
    local instantInfo = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    if type(instantInfo) == "function" then
        local ok, _, _, _, value = pcall(instantInfo, itemID)
        if ok and type(value) == "string" and value ~= "" then
            equipLoc = value
        end
    end

    if not equipLoc then
        local getInfo = GetItemInfo or (C_Item and C_Item.GetItemInfo)
        if type(getInfo) == "function" then
            local ok, _, _, _, _, _, _, _, _, value = pcall(getInfo, itemLink or itemID)
            if ok and type(value) == "string" and value ~= "" then
                equipLoc = value
            end
        end
    end

    return EQUIPMENT_SLOT_NAMES[equipLoc or ""] or "Other"
end

function ns:GetItemEquipmentSlot(itemID, itemLink)
    return GetItemEquipmentSlot(itemID, itemLink)
end

local pendingItemQualityLoads = {}

local function GetItemQuality(itemID, itemLink)
    itemID = tonumber(itemID)
    if not itemID and type(itemLink) == "string" then
        itemID = tonumber(itemLink:match("|Hitem:(%d+)") or itemLink:match("^item:(%d+)"))
    end
    if not itemID then return nil end

    local getInfo = GetItemInfo or (C_Item and C_Item.GetItemInfo)
    if type(getInfo) == "function" then
        local ok, _, _, quality = pcall(getInfo, itemLink or itemID)
        if ok and quality ~= nil then
            pendingItemQualityLoads[itemID] = nil
            return tonumber(quality)
        end
    end

    local request = C_Item and C_Item.RequestLoadItemDataByID
    if type(request) == "function" and not pendingItemQualityLoads[itemID] then
        pendingItemQualityLoads[itemID] = true
        local ok = pcall(request, itemID)
        if not ok then pendingItemQualityLoads[itemID] = nil end
    end
    return nil
end

function ns:GetItemQuality(itemID, itemLink)
    return GetItemQuality(itemID, itemLink)
end

local function GetRecipeTooltipData(api, recipeSpellID, recipeInfo)
    if type(api) ~= "table" then return nil, nil, nil end

    local itemLink
    local recipeLink
    if type(recipeInfo) == "table" and type(recipeInfo.hyperlink) == "string"
        and recipeInfo.hyperlink ~= "" then
        recipeLink = recipeInfo.hyperlink
    end

    local recipeIDs = {}
    local spellID = tonumber(recipeSpellID)
    local internalRecipeID = type(recipeInfo) == "table" and tonumber(recipeInfo.recipeID) or nil
    if spellID then recipeIDs[#recipeIDs + 1] = spellID end
    if internalRecipeID and internalRecipeID ~= spellID then
        recipeIDs[#recipeIDs + 1] = internalRecipeID
    end

    for _, id in ipairs(recipeIDs) do
        if not itemLink and type(api.GetRecipeItemLink) == "function" then
            local ok, value = pcall(api.GetRecipeItemLink, id)
            if ok and type(value) == "string" and value ~= "" then
                itemLink = value
            end
        end
        if not recipeLink and type(api.GetRecipeLink) == "function" then
            local ok, value = pcall(api.GetRecipeLink, id)
            if ok and type(value) == "string" and value ~= "" then
                recipeLink = value
            end
        end
        if itemLink and recipeLink then break end
    end

    local itemID = type(recipeInfo) == "table"
        and (tonumber(recipeInfo.itemID) or tonumber(recipeInfo.outputItemID)) or nil
    if not itemID and type(itemLink) == "string" then
        itemID = tonumber(itemLink:match("|Hitem:(%d+)") or itemLink:match("^item:(%d+)"))
    end
    return itemID, itemLink, recipeLink, GetItemQuality(itemID, itemLink)
end

local function GetLiveRecipeDescription(recipeID, name, kind)
    if C_Spell and type(C_Spell.GetSpellDescription) == "function" then
        local ok, description = pcall(C_Spell.GetSpellDescription, recipeID)
        if ok and type(description) == "string" and description ~= "" then
            return description
        end
    end

    if kind == "craft" then
        return "Creates " .. tostring(name) .. "."
    end

    local lower = Lower(name)
    local stat = lower:match("%- ([%a ]+)$")
    if stat and lower:find("stats", 1, true) then
        return "Increases the wearer's primary stats."
    elseif stat and lower:find("stamina", 1, true) then
        return "Increases Stamina on the equipped item."
    elseif stat and lower:find("intellect", 1, true) then
        return "Increases Intellect on the equipped item."
    elseif stat and lower:find("spirit", 1, true) then
        return "Increases Spirit on the equipped item."
    elseif stat and lower:find("agility", 1, true) then
        return "Increases Agility on the equipped item."
    elseif stat and lower:find("strength", 1, true) then
        return "Increases Strength on the equipped item."
    elseif lower:find("healing power", 1, true) then
        return "Increases healing done by spells and effects."
    elseif lower:find("spell power", 1, true) or lower:find("fire power", 1, true)
        or lower:find("frost power", 1, true) or lower:find("arcane power", 1, true)
        or lower:find("holy power", 1, true) or lower:find("shadow power", 1, true)
        or lower:find("natural power", 1, true) then
        return "Increases spell damage and/or healing."
    elseif lower:find("crusader", 1, true) then
        return "Chance to heal the wielder and increase Strength."
    elseif lower:find("lifestealing", 1, true) then
        return "Steals life from the target on weapon hits."
    elseif lower:find("fiery weapon", 1, true) then
        return "Adds a chance to deal fire damage on hit."
    elseif lower:find("icy chill", 1, true) then
        return "Chance to slow the target with frost."
    elseif lower:find("striking", 1, true) or lower:find("impact", 1, true) then
        return "Increases the weapon's damage."
    elseif lower:find("beastslayer", 1, true) then
        return "Deals additional damage to Beasts."
    elseif lower:find("elemental slayer", 1, true) then
        return "Deals additional damage to Elementals."
    elseif lower:find("demonslaying", 1, true) then
        return "Grants a special effect against Demons."
    elseif lower:find("absorption", 1, true) then
        return "Chance to absorb some incoming damage."
    elseif lower:find("resistance", 1, true) then
        return "Increases resistance to magic damage."
    elseif lower:find("deflection", 1, true) or lower:find("deflect", 1, true) then
        return "Improves defensive capability."
    elseif lower:find("mana regeneration", 1, true) then
        return "Increases mana regeneration."
    elseif lower:find("speed", 1, true) then
        return "Increases movement speed."
    elseif lower:find("stealth", 1, true) then
        return "Improves stealth."
    elseif lower:find("subtlety", 1, true) then
        return "Reduces threat generated."
    elseif lower:find("threat", 1, true) then
        return "Increases threat generated."
    elseif lower:find("fishing", 1, true) then
        return "Increases Fishing skill."
    elseif lower:find("herbalism", 1, true) then
        return "Increases Herbalism skill."
    elseif lower:find("mining", 1, true) then
        return "Increases Mining skill."
    elseif lower:find("skinning", 1, true) then
        return "Increases Skinning skill."
    elseif lower:find("riding skill", 1, true) then
        return "Increases mount speed."
    end

    return "Permanently enhances the equipped item."
end

-- The profession window is only the live data source. Keep the last successful comparison in
-- SavedVariables so closing that window (or reloading the UI) does not empty Mage Services.
local function GetEnchantingCache(self)
    if type(self.GetProfile) ~= "function" then return nil end
    local ok, profile = pcall(self.GetProfile, self)
    if not ok or type(profile) ~= "table" then return nil end
    if type(profile.enchantingCache) ~= "table" then
        profile.enchantingCache = {}
    end
    return profile.enchantingCache
end

local function EnchantingCacheCharacterKey()
    if type(UnitGUID) == "function" then
        local guid = UnitGUID("player")
        if type(guid) == "string" and guid ~= "" then return guid end
    end
    if type(UnitName) == "function" then
        local name = UnitName("player")
        if type(name) == "string" and name ~= "" then return name end
    end
    return nil
end

local function SaveEnchantingCache(self, result)
    if type(result) ~= "table" or type(result.recipes) ~= "table" or #result.recipes == 0 then
        return
    end

    local cache = GetEnchantingCache(self)
    if not cache then return end

    local recipes = {}
    for _, recipe in ipairs(result.recipes) do
        recipes[#recipes + 1] = {
            key = tostring(recipe.key or recipe.recipeID or recipe.spellID or ""),
            recipeID = tonumber(recipe.recipeID),
            spellID = tonumber(recipe.spellID),
            name = tostring(recipe.name or ""),
            englishName = tostring(recipe.englishName or ""),
            description = tostring(recipe.description or ""),
            itemID = tonumber(recipe.itemID),
            itemLink = recipe.itemLink,
            recipeLink = recipe.recipeLink,
            itemQuality = tonumber(recipe.itemQuality),
            skill = tonumber(recipe.skill) or 0,
            category = tostring(recipe.category or ""),
            kind = tostring(recipe.kind or ""),
            learned = recipe.learned,
        }
    end

    cache.version = 1
    cache.characterKey = EnchantingCacheCharacterKey()
    cache.catalogSize = #(self.EnchantDatabase and self.EnchantDatabase.recipes or {})
    cache.complete = result.complete == true
    cache.professionFound = result.professionFound == true
    cache.source = result.source
    cache.savedAt = type(time) == "function" and time() or 0
    cache.recipes = recipes
end

local function RestoreEnchantingCache(self, result)
    local cache = GetEnchantingCache(self)
    if not cache or type(cache.recipes) ~= "table" or #cache.recipes == 0 then
        return nil
    end

    local characterKey = EnchantingCacheCharacterKey()
    if cache.characterKey and characterKey and cache.characterKey ~= characterKey then
        return nil
    end

    local currentCatalogSize = #(self.EnchantDatabase and self.EnchantDatabase.recipes or {})
    if cache.catalogSize and currentCatalogSize > 0 and cache.catalogSize ~= currentCatalogSize then
        return nil
    end

    local restored = {
        available = true,
        professionFound = result.professionFound or cache.professionFound == true,
        professionOpen = false,
        complete = cache.complete == true,
        recipes = cache.recipes,
        knownRecipes = {},
        missingRecipes = {},
        unknownRecipes = {},
        source = cache.source and (tostring(cache.source) .. " (saved)") or "Saved Enchanting catalogue",
    }

    local knownCount, missingCount = 0, 0
    for _, recipe in ipairs(restored.recipes) do
        if recipe.learned == true then
            knownCount = knownCount + 1
            restored.knownRecipes[#restored.knownRecipes + 1] = recipe
        elseif recipe.learned == false then
            missingCount = missingCount + 1
            restored.missingRecipes[#restored.missingRecipes + 1] = recipe
        else
            restored.unknownRecipes[#restored.unknownRecipes + 1] = recipe
        end
    end

    restored.message = string.format(
        "Cached catalogue · %d / %d known · %d missing. Open Enchanting to refresh.",
        knownCount,
        #restored.recipes,
        missingCount
    )

    self.EnchantingScan = restored
    self.EnchantingRecipes = restored.recipes
    self.KnownEnchantingRecipes = restored.knownRecipes
    self.MissingEnchantingRecipes = restored.missingRecipes
    return restored
end

local function PreserveEnchantingResults(self, result)
    local restored = RestoreEnchantingCache(self, result)
    if restored then return restored end

    local previous = self.EnchantingScan
    if type(previous) == "table" and type(previous.recipes) == "table" and #previous.recipes > 0 then
        previous.professionFound = result.professionFound or previous.professionFound
        previous.professionOpen = false
        self.EnchantingRecipes = previous.recipes
        self.KnownEnchantingRecipes = previous.knownRecipes or {}
        self.MissingEnchantingRecipes = previous.missingRecipes or {}
        return previous
    end

    self.EnchantingScan = result
    self.EnchantingRecipes = result.recipes
    self.KnownEnchantingRecipes = result.knownRecipes
    self.MissingEnchantingRecipes = result.missingRecipes
    return result
end

function ns:ScanEnchantingRecipes()
    local result = {
        available = false,
        professionFound = false,
        professionOpen = false,
        complete = false,
        recipes = {},
        knownRecipes = {},
        missingRecipes = {},
        unknownRecipes = {},
        message = "Enchanting scan has not run yet.",
        source = nil,
    }

    local api = C_TradeSkillUI
    local database = self.EnchantDatabase
    if type(database) ~= "table" or type(database.recipes) ~= "table"
        or #database.recipes == 0 then
        result.message = "The local Forever Enchanting database is missing."
        return PreserveEnchantingResults(self, result)
    end

    if not api then
        result.message = "C_TradeSkillUI is unavailable in this client."
        return PreserveEnchantingResults(self, result)
    end

    local skillLineID, professionID = self:FindEnchantingSkillLine()
    if skillLineID then
        self.EnchantingSkillLineID = skillLineID
        self.EnchantingProfessionID = professionID
    end
    result.professionFound = skillLineID ~= nil

    local openProfession
    if type(api.GetBaseProfessionInfo) == "function" then
        local openOK, info = pcall(api.GetBaseProfessionInfo)
        if openOK and IsEnchantingProfession(info) then
            openProfession = info
        end
    end

    if not openProfession then
        result.message = result.professionFound
            and "Enchanting is learned. Open your Enchanting profession, then press Rescan."
            or "Enchanting was not found among this character's learned professions."
        return PreserveEnchantingResults(self, result)
    end

    result.professionOpen = true
    result.available = true

    if type(api.SetShowLearned) == "function" then
        pcall(api.SetShowLearned, true)
    end
    if type(api.SetShowUnlearned) == "function" then
        pcall(api.SetShowUnlearned, true)
    end
    if type(api.ClearRecipeCategoryFilter) == "function" then
        pcall(api.ClearRecipeCategoryFilter)
    end
    if type(api.ClearRecipeSourceTypeFilter) == "function" then
        pcall(api.ClearRecipeSourceTypeFilter)
    end
    if type(api.SetOnlyShowAvailableForOrders) == "function" then
        pcall(api.SetOnlyShowAvailableForOrders, false)
    end

    local recipeIDs
    local recipeSource
    if type(api.GetFilteredRecipeIDs) == "function" then
        local ok, ids = pcall(api.GetFilteredRecipeIDs)
        if ok and type(ids) == "table" and #ids > 0 then
            recipeIDs = ids
            recipeSource = "GetFilteredRecipeIDs"
        end
    end
    if (type(recipeIDs) ~= "table" or #recipeIDs == 0)
        and type(api.GetAllRecipeIDs) == "function" then
        local ok, ids = pcall(api.GetAllRecipeIDs)
        if ok and type(ids) == "table" and #ids > 0 then
            recipeIDs = ids
            recipeSource = "GetAllRecipeIDs"
        end
    end
    if (type(recipeIDs) ~= "table" or #recipeIDs == 0)
        and type(api.GetProfessionSpells) == "function" then
        local currentProfessionID = tonumber(openProfession.professionID) or professionID or 333
        local ok, ids = pcall(api.GetProfessionSpells, currentProfessionID, skillLineID)
        if ok and type(ids) == "table" and #ids > 0 then
            recipeIDs = ids
            recipeSource = "GetProfessionSpells"
        end
    end

    if type(recipeIDs) ~= "table" or #recipeIDs == 0 then
        result.message = "Enchanting is open, but the client returned no recipe list. Showing the last saved scan if available."
        return PreserveEnchantingResults(self, result)
    end

    result.source = "Local Forever database + " .. tostring(recipeSource)
    local knownByID = {}
    local knownByName = {}
    local profile = self:GetProfile()
    local savedOffers = profile and profile.enchantingOffers or {}

    for _, recipeSpellID in ipairs(recipeIDs) do
        local infoOK, recipeInfo = false, nil
        if type(api.GetRecipeInfo) == "function" then
            infoOK, recipeInfo = pcall(api.GetRecipeInfo, recipeSpellID)
        end

        if infoOK and type(recipeInfo) == "table" then
            local learned = recipeInfo.learned
            if learned == true or learned == false then
                knownByID[tonumber(recipeSpellID)] = learned
                if recipeInfo.recipeID then
                    knownByID[tonumber(recipeInfo.recipeID)] = learned
                end
            elseif recipeSource == "GetProfessionSpells" then
                knownByID[tonumber(recipeSpellID)] = true
            end

            local apiName = tostring(recipeInfo.name or "")
            if apiName ~= "" and type(learned) == "boolean" then
                knownByName[RecipeNameKey(apiName)] = learned
            end

            -- Preserve offers saved by the earlier API recipeID key.
            local apiRecipeID = tonumber(recipeInfo.recipeID)
            local spellID = tonumber(recipeSpellID)
            if apiRecipeID and spellID and apiRecipeID ~= spellID then
                local oldKey = tostring(apiRecipeID)
                local newKey = tostring(spellID)
                if savedOffers[oldKey] and not savedOffers[newKey] then
                    savedOffers[newKey] = savedOffers[oldKey]
                end
            end
        elseif recipeSource == "GetProfessionSpells" then
            knownByID[tonumber(recipeSpellID)] = true
        end
    end

    local canInspectRecipeInfo = type(api.GetRecipeInfo) == "function"
    local knownCount, missingCount, unknownCount = 0, 0, 0

    for _, dbRecipe in ipairs(database.recipes) do
        local recipeID = tonumber(dbRecipe.id)
        local learned = knownByID[recipeID]
        local liveInfo

        if learned == nil and canInspectRecipeInfo then
            local ok, info = pcall(api.GetRecipeInfo, recipeID)
            if ok and type(info) == "table" and type(info.learned) == "boolean" then
                learned = info.learned
                liveInfo = info
            end
        end

        if learned == nil then
            local dbNameKey = RecipeNameKey(dbRecipe.name)
            if knownByName[dbNameKey] ~= nil then
                learned = knownByName[dbNameKey]
            elseif recipeSource == "GetProfessionSpells" then
                learned = false
            else
                -- The local reference database defines the full 226-recipe set.
                -- Anything not returned by the character's learned recipe list
                -- is treated as not learned.
                learned = false
            end
        end

        local localizedName = GetLiveRecipeName(recipeID, dbRecipe.name)
        local description = GetLiveRecipeDescription(recipeID, localizedName, dbRecipe.kind)
        if not liveInfo and canInspectRecipeInfo then
            local infoOK, info = pcall(api.GetRecipeInfo, recipeID)
            if infoOK and type(info) == "table" then liveInfo = info end
        end
        local itemID, itemLink, recipeLink, itemQuality = GetRecipeTooltipData(api, recipeID, liveInfo)
        local recipe = {
            key = tostring(recipeID),
            recipeID = recipeID,
            spellID = recipeID,
            itemID = itemID,
            itemLink = itemLink,
            recipeLink = recipeLink,
            itemQuality = itemQuality,
            name = localizedName,
            englishName = dbRecipe.name,
            description = description,
            skill = dbRecipe.skill,
            category = dbRecipe.category,
            kind = dbRecipe.kind,
            learned = learned,
        }

        table.insert(result.recipes, recipe)
        if learned == true then
            knownCount = knownCount + 1
            table.insert(result.knownRecipes, recipe)
        elseif learned == false then
            missingCount = missingCount + 1
            table.insert(result.missingRecipes, recipe)
        else
            unknownCount = unknownCount + 1
            table.insert(result.unknownRecipes, recipe)
        end
    end

    table.sort(result.recipes, function(a, b)
        if a.skill ~= b.skill then return a.skill < b.skill end
        return Lower(a.name) < Lower(b.name)
    end)
    table.sort(result.knownRecipes, function(a, b)
        return Lower(a.name) < Lower(b.name)
    end)
    table.sort(result.missingRecipes, function(a, b)
        return Lower(a.name) < Lower(b.name)
    end)

    result.complete = (#database.recipes == 226 and unknownCount == 0)
    result.message = string.format(
        "%d / %d recipes known · %d missing.",
        knownCount,
        #database.recipes,
        missingCount
    )

    self.EnchantingScan = result
    self.EnchantingRecipes = result.recipes
    self.KnownEnchantingRecipes = result.knownRecipes
    self.MissingEnchantingRecipes = result.missingRecipes
    SaveEnchantingCache(self, result)
    return result
end

local PROFESSION_NAMES_BY_ENUM = {
    [0] = "First Aid",
    [1] = "Blacksmithing",
    [2] = "Leatherworking",
    [3] = "Alchemy",
    [4] = "Herbalism",
    [5] = "Cooking",
    [6] = "Mining",
    [7] = "Tailoring",
    [8] = "Engineering",
    [9] = "Enchanting",
    [10] = "Fishing",
    [11] = "Skinning",
    [12] = "Jewelcrafting",
    [13] = "Inscription",
    [14] = "Archaeology",
}

local PROFESSION_ICONS_BY_ENUM = {
    [0] = "Interface\\Icons\\Trade_FirstAid",
    [1] = "Interface\\Icons\\Trade_BlackSmithing",
    [2] = "Interface\\Icons\\Trade_LeatherWorking",
    [3] = "Interface\\Icons\\Trade_Alchemy",
    [4] = "Interface\\Icons\\Trade_Herbalism",
    [5] = "Interface\\Icons\\Trade_Cooking",
    [6] = "Interface\\Icons\\Trade_Mining",
    [7] = "Interface\\Icons\\Trade_Tailoring",
    [8] = "Interface\\Icons\\Trade_Engineering",
    [9] = "Interface\\Icons\\Trade_Enchanting",
    [10] = "Interface\\Icons\\Trade_Fishing",
    [11] = "Interface\\Icons\\Trade_Skinning",
    [12] = "Interface\\Icons\\INV_Misc_Gem_01",
    [13] = "Interface\\Icons\\INV_Inscription_Tradeskill01",
    [14] = "Interface\\Icons\\Ability_Trade_Archaeology",
}

local SECONDARY_PROFESSION_ENUMS = {
    [0] = true,
    [5] = true,
    [10] = true,
}

local function GetProfessionCharacterKey()
    if type(UnitGUID) == "function" then
        local guid = UnitGUID("player")
        if type(guid) == "string" and guid ~= "" then return guid end
    end
    if type(UnitName) == "function" then
        local name = UnitName("player")
        if type(name) == "string" and name ~= "" then return name end
    end
    return "unknown-character"
end

function ns:ScanProfessions(silent)
    local result = {
        available = false,
        professions = {},
        primaryCount = 0,
        secondaryCount = 0,
        message = "Waiting for profession data...",
    }

    local api = C_TradeSkillUI
    local hasLegacyProfessionList = type(GetProfessions) == "function"
        and type(GetProfessionInfo) == "function"
    local learnedProfessions = {}

    -- GetProfessions returns the character's learned profession spell-tab indices.
    -- Unlike GetAllProfessionTradeSkillLines, it does not enumerate every possible
    -- profession skill line. It also exposes secondary professions on the Forever client.
    if hasLegacyProfessionList then
        local ok, primaryOne, primaryTwo, archaeology, fishing, cooking, firstAid = pcall(GetProfessions)
        if ok then
            result.available = true
            local indices = {
                { index = primaryOne, isPrimary = true },
                { index = primaryTwo, isPrimary = true },
                { index = archaeology, isPrimary = false },
                { index = fishing, isPrimary = false },
                { index = cooking, isPrimary = false },
                { index = firstAid, isPrimary = false },
            }

            for _, entry in ipairs(indices) do
                local professionIndex = tonumber(entry.index)
                if professionIndex then
                    local infoOK, name, icon, skillLevel, maxSkillLevel, _, _, skillLineID =
                        pcall(GetProfessionInfo, professionIndex)

                    if infoOK and type(name) == "string" and name ~= "" then
                        skillLineID = tonumber(skillLineID)
                        if skillLineID then
                            learnedProfessions[#learnedProfessions + 1] = {
                                name = name,
                                icon = icon,
                                skillLevel = tonumber(skillLevel) or 0,
                                maxSkillLevel = tonumber(maxSkillLevel) or 0,
                                skillLineID = skillLineID,
                                isPrimary = entry.isPrimary,
                            }
                        end
                    end
                end
            end
        end
    end

    -- Compatibility fallback for clients without GetProfessions/GetProfessionInfo.
    -- In this path, only professions with a positive trained skill are accepted;
    -- zero-skill entries from the broad skill-line list are not shown as services.
    if not result.available then
        if not api
            or type(api.GetAllProfessionTradeSkillLines) ~= "function"
            or type(api.GetProfessionInfoBySkillLineID) ~= "function" then
            result.message = "This client does not expose learned-profession discovery APIs."
            self.ProfessionScan = result
            if not silent and self.RefreshUI then self:RefreshUI() end
            return result
        end

        local ok, skillLineIDs = pcall(api.GetAllProfessionTradeSkillLines)
        if not ok or type(skillLineIDs) ~= "table" then
            result.message = "Could not read the character's profession list."
            self.ProfessionScan = result
            if not silent and self.RefreshUI then self:RefreshUI() end
            return result
        end

        result.available = true
        for _, skillLineID in ipairs(skillLineIDs) do
            local infoOK, info = pcall(api.GetProfessionInfoBySkillLineID, skillLineID)
            if infoOK and type(info) == "table" then
                local skillLevel = tonumber(info.skillLevel) or 0
                local maxSkillLevel = tonumber(info.maxSkillLevel) or 0
                if skillLevel > 0 and maxSkillLevel > 0 then
                    local professionEnum = tonumber(info.profession)
                    local name = tostring(info.professionName or info.name
                        or PROFESSION_NAMES_BY_ENUM[professionEnum] or "")
                    if name ~= "" then
                        learnedProfessions[#learnedProfessions + 1] = {
                            name = name,
                            icon = PROFESSION_ICONS_BY_ENUM[professionEnum],
                            skillLevel = skillLevel,
                            maxSkillLevel = maxSkillLevel,
                            skillLineID = tonumber(skillLineID),
                            professionID = tonumber(info.parentProfessionID)
                                or tonumber(info.professionID) or tonumber(skillLineID),
                            professionEnum = professionEnum,
                            isPrimary = type(info.isPrimaryProfession) == "boolean"
                                and info.isPrimaryProfession
                                or not SECONDARY_PROFESSION_ENUMS[professionEnum],
                        }
                    end
                end
            end
        end
    end

    local byProfessionID = {}
    for _, learned in ipairs(learnedProfessions) do
        local info = nil
        if api and type(api.GetProfessionInfoBySkillLineID) == "function" then
            local infoOK, value = pcall(api.GetProfessionInfoBySkillLineID, learned.skillLineID)
            if infoOK and type(value) == "table" then info = value end
        end

        local professionEnum = tonumber(info and info.profession)
        if not professionEnum then
            for enum, professionName in pairs(PROFESSION_NAMES_BY_ENUM) do
                if Lower(professionName) == Lower(learned.name) then
                    professionEnum = tonumber(enum)
                    break
                end
            end
        end

        local professionID = tonumber(info and info.parentProfessionID)
            or tonumber(info and info.professionID)
            or tonumber(learned.professionID)
            or tonumber(learned.skillLineID)
        local name = tostring(info and (info.professionName or info.name) or learned.name)
        local key = tostring(professionID or learned.skillLineID)
        local skillLevel = learned.skillLevel
        local maxSkillLevel = learned.maxSkillLevel

        -- The C_TradeSkillUI record can provide a refreshed level, but only replace
        -- the trusted learned-profession values when it returns a positive level.
        if info then
            local apiSkill = tonumber(info.skillLevel) or 0
            local apiMaxSkill = tonumber(info.maxSkillLevel) or 0
            if apiSkill > 0 then skillLevel = apiSkill end
            if apiMaxSkill > 0 then maxSkillLevel = apiMaxSkill end
        end

        local isPrimary = learned.isPrimary
        if info and type(info.isPrimaryProfession) == "boolean" then
            isPrimary = info.isPrimaryProfession
        end

        local profession = byProfessionID[key]
        if not profession then
            profession = {
                key = key,
                name = name,
                professionID = professionID,
                skillLineID = tonumber(learned.skillLineID) or professionID,
                professionEnum = professionEnum,
                isPrimary = isPrimary == true,
                isLearned = true,
                skillLevel = skillLevel,
                maxSkillLevel = maxSkillLevel,
                skillLoaded = skillLevel > 0 and maxSkillLevel > 0,
                icon = learned.icon or PROFESSION_ICONS_BY_ENUM[professionEnum]
                    or "Interface\\Icons\\INV_Misc_Book_09",
                recipeCount = nil,
            }
            byProfessionID[key] = profession
        elseif skillLevel > profession.skillLevel then
            profession.skillLevel = skillLevel
            profession.maxSkillLevel = maxSkillLevel
            profession.skillLoaded = skillLevel > 0 and maxSkillLevel > 0
            profession.skillLineID = tonumber(learned.skillLineID) or profession.skillLineID
        end
    end

    for _, profession in pairs(byProfessionID) do
        local cache
        if type(self.GetProfile) == "function" then
            local profileOK, profile = pcall(self.GetProfile, self)
            if profileOK and type(profile) == "table" then
                local cacheTable = profile.professionRecipeCache
                local characterKey = GetProfessionCharacterKey()
                cache = type(cacheTable) == "table"
                    and cacheTable[characterKey .. ":" .. profession.key] or nil
            end
        end

        if type(cache) == "table" and type(cache.recipes) == "table" then
            profession.recipeCount = #cache.recipes
            profession.recipesScannedAt = cache.scannedAt
            if not profession.skillLoaded
                and (tonumber(cache.skillLevel) or 0) > 0
                and (tonumber(cache.maxSkillLevel) or 0) > 0 then
                profession.skillLevel = tonumber(cache.skillLevel)
                profession.maxSkillLevel = tonumber(cache.maxSkillLevel)
                profession.skillLoaded = true
                profession.skillCached = true
            end
        end

        result.professions[#result.professions + 1] = profession
        if profession.isPrimary then
            result.primaryCount = result.primaryCount + 1
        else
            result.secondaryCount = result.secondaryCount + 1
        end
    end

    table.sort(result.professions, function(a, b)
        if a.isPrimary ~= b.isPrimary then return a.isPrimary end
        return Lower(a.name) < Lower(b.name)
    end)

    if #result.professions == 0 then
        result.message = "No trained professions found on this character."
    else
        result.message = string.format(
            "Detected %d trained profession(s): %d primary and %d secondary.",
            #result.professions,
            result.primaryCount,
            result.secondaryCount
        )
    end

    self.ProfessionScan = result
    if not silent and self.RefreshUI then self:RefreshUI() end
    return result
end
function ns:ScanOpenProfessionRecipes(professionKey)
    local api = C_TradeSkillUI
    if not api or type(api.GetFilteredRecipeIDs) ~= "function"
        or type(api.GetRecipeInfo) ~= "function" then
        return false, "This client does not expose the required recipe-list APIs."
    end

    local ok, recipeIDs = pcall(api.GetFilteredRecipeIDs)
    if not ok or type(recipeIDs) ~= "table" then
        return false, "Could not read the currently open profession's recipe list."
    end
    if #recipeIDs == 0 then
        return false, "The profession is open, but no recipes are available yet. Try Rescan in a moment."
    end

    local info
    if type(api.GetBaseProfessionInfo) == "function" then
        local infoOK, value = pcall(api.GetBaseProfessionInfo)
        if infoOK and type(value) == "table" then info = value end
    end

    -- Resolve the actual open profession instead of trusting the last UI button
    -- pressed. The player can also switch professions directly in Blizzard's UI.
    local actualProfessionID = info and (
        tonumber(info.parentProfessionID) or tonumber(info.professionID)
    )
    if not actualProfessionID and type(api.GetTradeSkillLine) == "function" then
        local lineOK, currentSkillLineID = pcall(api.GetTradeSkillLine)
        if lineOK then actualProfessionID = tonumber(currentSkillLineID) end
    end
    local actualProfessionKey = tostring(actualProfessionID or professionKey or "current")

    local recipes = {}
    local knownCount = 0
    for _, recipeSpellID in ipairs(recipeIDs) do
        local recipeOK, recipeInfo = pcall(api.GetRecipeInfo, recipeSpellID)
        if recipeOK and type(recipeInfo) == "table" then
            local recipeID = tonumber(recipeInfo.recipeID) or tonumber(recipeSpellID)
            local itemID, itemLink, recipeLink, itemQuality =
                GetRecipeTooltipData(api, recipeSpellID, recipeInfo)
            recipes[#recipes + 1] = {
                id = recipeID,
                spellID = tonumber(recipeSpellID),
                itemID = itemID,
                itemLink = itemLink,
                recipeLink = recipeLink,
                slot = GetItemEquipmentSlot(itemID, itemLink),
                itemQuality = itemQuality,
                name = tostring(recipeInfo.name or "Unknown recipe"),
                icon = tonumber(recipeInfo.icon),
                learned = recipeInfo.learned,
            }
            if recipeInfo.learned == true then knownCount = knownCount + 1 end
        end
    end

    local profile = self:GetProfile()
    if type(profile.professionRecipeCache) ~= "table" then
        profile.professionRecipeCache = {}
    end

    local characterKey = GetProfessionCharacterKey()
    local cacheKey = characterKey .. ":" .. actualProfessionKey
    local now = type(time) == "function" and time() or 0
    profile.professionRecipeCache[cacheKey] = {
        professionKey = actualProfessionKey,
        professionName = info and tostring(info.professionName or info.name or "") or "",
        skillLevel = info and tonumber(info.skillLevel) or 0,
        maxSkillLevel = info and tonumber(info.maxSkillLevel) or 0,
        scannedAt = now,
        recipes = recipes,
        knownCount = knownCount,
    }

    -- Cache the profession that is actually open, but do not change the
    -- profession selected in Mage Services. Background TRADE_SKILL_* events
    -- must never steal the catalogue selection from the user.
    self.ActiveProfessionKey = actualProfessionKey
    if self.ScanProfessions then self:ScanProfessions(true) end
    if self.RefreshUI then self:RefreshUI() end
    return true, #recipes
end

function ns:OpenProfession(skillLineID, professionID, professionKey)
    local api = C_TradeSkillUI
    if not api or type(api.OpenTradeSkill) ~= "function" then
        return false, "The profession window API is unavailable."
    end

    local openID = tonumber(professionID) or tonumber(skillLineID)
    if not openID then
        return false, "The profession ID is unavailable."
    end

    -- OpenTradeSkill must execute directly inside this button's hardware event.
    local opened = api.OpenTradeSkill(openID)
    if not opened then
        return false, "The game did not open this profession."
    end

    -- Expose the full recipe list for this profession, not just the last UI filter.
    if type(api.SetShowLearned) == "function" then
        pcall(api.SetShowLearned, true)
    end
    if type(api.SetShowUnlearned) == "function" then
        pcall(api.SetShowUnlearned, true)
    end
    if type(api.ClearRecipeCategoryFilter) == "function" then
        pcall(api.ClearRecipeCategoryFilter)
    end
    if type(api.ClearRecipeSourceTypeFilter) == "function" then
        pcall(api.ClearRecipeSourceTypeFilter)
    end
    if type(api.SetOnlyShowAvailableForOrders) == "function" then
        pcall(api.SetOnlyShowAvailableForOrders, false)
    end

    local requestedProfessionKey = tostring(professionKey or openID)
    self.ProfessionOpenRequestToken = (self.ProfessionOpenRequestToken or 0) + 1
    local requestToken = self.ProfessionOpenRequestToken
    self.ActiveProfessionKey = requestedProfessionKey
    self.ActiveProfessionSkillLineID = tonumber(skillLineID)
    self.ActiveProfessionID = openID
    self.currentProfessionCatalogKey = requestedProfessionKey

    local function RefreshProfessionData()
        -- A delayed scan from a previous click must not override a newer selection.
        if self.ProfessionOpenRequestToken ~= requestToken
            or tostring(self.currentProfessionCatalogKey or "") ~= requestedProfessionKey then
            return
        end
        if ns.ScanProfessions then ns:ScanProfessions(true) end
        if ns.ScanOpenProfessionRecipes then
            local loaded, result = ns:ScanOpenProfessionRecipes(requestedProfessionKey)
            if not loaded and ns.professionScanStatus then
                ns.professionScanStatus:SetText(tostring(result or "Profession recipe scan is not ready yet."))
            end
        elseif ns.RefreshUI then
            ns:RefreshUI()
        end
    end

    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(0.9, RefreshProfessionData)
    else
        RefreshProfessionData()
    end
    return true
end

function ns:ScanSpellbook()
    if self.ScanProfessions then self:ScanProfessions(true) end

    local result = {
        available = false,
        total = 0,
        relevantSpells = {},
        knownCatalog = {
            food = {},
            water = {},
            portals = {},
        },
        catalogSpellIDs = {
            food = {},
            water = {},
            portals = {},
        },
        counts = {
            food = 0,
            water = 0,
            portals = 0,
        },
        message = "Waiting for the player spellbook.",
    }

    local api = C_SpellBook
    local playerBank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    local spellItemType = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell

    if not api
        or type(api.GetNumSpellBookSkillLines) ~= "function"
        or type(api.GetSpellBookSkillLineInfo) ~= "function"
        or type(api.GetSpellBookItemInfo) ~= "function"
        or playerBank == nil
        or spellItemType == nil then
        result.message = "The Forever spellbook API is unavailable in this client."
        self.SpellScan = result
        self:ScanEnchantingRecipes()
        if self.RefreshUI then self:RefreshUI() end
        return result
    end

    local okCount, skillLineCount = pcall(api.GetNumSpellBookSkillLines)
    if not okCount or type(skillLineCount) ~= "number" then
        result.message = "Could not read spellbook skill lines. Try Rescan."
        self.SpellScan = result
        self:ScanEnchantingRecipes()
        if self.RefreshUI then self:RefreshUI() end
        return result
    end

    result.available = true

    for skillLineIndex = 1, skillLineCount do
        local okLine, skillLineInfo = pcall(api.GetSpellBookSkillLineInfo, skillLineIndex)
        if okLine and type(skillLineInfo) == "table" then
            local firstSlot = (tonumber(skillLineInfo.itemIndexOffset) or 0) + 1
            local slotCount = tonumber(skillLineInfo.numSpellBookItems) or 0

            for slotIndex = firstSlot, firstSlot + slotCount - 1 do
                local okItem, spellInfo = pcall(api.GetSpellBookItemInfo, slotIndex, playerBank)
                if okItem and type(spellInfo) == "table" and spellInfo.itemType == spellItemType then
                    local name = tostring(spellInfo.name or "")
                    local nameLower = Lower(name)
                    local subName = tostring(spellInfo.subName or "")
                    local spellID = tonumber(spellInfo.spellID) or tonumber(spellInfo.actionID)

                    result.total = result.total + 1

                    local category
                    if nameLower:find("conjure food", 1, true) then
                        category = "food"
                        result.counts.food = result.counts.food + 1
                        local rank = ParseRank(subName)
                        local catalogKey = rank and FOOD_KEYS_BY_RANK[rank]
                        if catalogKey then
                            result.knownCatalog.food[catalogKey] = true
                            result.catalogSpellIDs.food[catalogKey] = spellID
                        end
                    elseif nameLower:find("conjure water", 1, true) then
                        category = "water"
                        result.counts.water = result.counts.water + 1
                        local rank = ParseRank(subName)
                        local catalogKey = rank and WATER_KEYS_BY_RANK[rank]
                        if catalogKey then
                            result.knownCatalog.water[catalogKey] = true
                            result.catalogSpellIDs.water[catalogKey] = spellID
                        end
                    elseif nameLower:match("^portal:") then
                        category = "portals"
                        result.counts.portals = result.counts.portals + 1
                        local destination = name:match("^[Pp]ortal:%s*(.+)$")
                        local catalogKey = destination and PORTAL_KEYS[NormalizeKey(destination)]
                        if catalogKey then
                            result.knownCatalog.portals[catalogKey] = true
                            result.catalogSpellIDs.portals[catalogKey] = spellID
                        end
                    end

                    if category then
                        table.insert(result.relevantSpells, {
                            category = category,
                            catalogKey = category == "food" and (ParseRank(subName) and FOOD_KEYS_BY_RANK[ParseRank(subName)])
                                or category == "water" and (ParseRank(subName) and WATER_KEYS_BY_RANK[ParseRank(subName)])
                                or category == "portals" and (name:match("^[Pp]ortal:%s*(.+)$")
                                    and PORTAL_KEYS[NormalizeKey(name:match("^[Pp]ortal:%s*(.+)$"))]),
                            name = name,
                            subName = subName,
                            spellID = spellID,
                            skillLine = tostring(skillLineInfo.name or ""),
                        })
                    end
                end
            end
        end
    end

    result.message = string.format(
        "Scanned %d spell(s): %d food, %d water, %d portal(s).",
        result.total,
        result.counts.food,
        result.counts.water,
        result.counts.portals
    )

    self.SpellScan = result
    self:ScanEnchantingRecipes()

    if self.RefreshUI then
        self:RefreshUI()
    end

    return result
end

local scannerEvents = CreateFrame("Frame")
local itemQualityRefreshToken = 0

local function QueueItemQualityRefresh()
    itemQualityRefreshToken = itemQualityRefreshToken + 1
    local token = itemQualityRefreshToken
    local function RefreshIfLatest()
        if token ~= itemQualityRefreshToken then return end
        if ns.RefreshUI then ns:RefreshUI() end
    end

    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(0.2, RefreshIfLatest)
    else
        RefreshIfLatest()
    end
end

local registeredEvents = {
    "PLAYER_LOGIN",
    "SPELLS_CHANGED",
    "LEARNED_SPELL_IN_SKILL_LINE",
    "SKILL_LINES_CHANGED",
    "NEW_RECIPE_LEARNED",
    "TRADE_SKILL_SHOW",
    "TRADE_SKILL_CLOSE",
    "TRADE_SKILL_LIST_UPDATE",
    "TRADE_SKILL_DATA_SOURCE_CHANGED",
    "GET_ITEM_INFO_RECEIVED",
}
for _, eventName in ipairs(registeredEvents) do
    pcall(scannerEvents.RegisterEvent, scannerEvents, eventName)
end

local function RefreshEnchantingAfterProfessionUpdate()
    local function Scan()
        if ns.ScanProfessions then ns:ScanProfessions(true) end
        if ns.ScanOpenProfessionRecipes and ns.ActiveProfessionKey then
            ns:ScanOpenProfessionRecipes(ns.ActiveProfessionKey)
        end
        if ns.ScanEnchantingRecipes then
            ns:ScanEnchantingRecipes()
            if ns.RefreshUI then ns:RefreshUI() end
        end
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(0.35, Scan)
    else
        Scan()
    end
end

scannerEvents:SetScript("OnEvent", function(self, event, itemID, success)
    if event == "GET_ITEM_INFO_RECEIVED" then
        local requestedItemID = tonumber(itemID)
        if requestedItemID and pendingItemQualityLoads[requestedItemID] then
            pendingItemQualityLoads[requestedItemID] = nil
            if success ~= false then QueueItemQualityRefresh() end
        end
        return
    end

    if event == "PLAYER_LOGIN" or event == "SPELLS_CHANGED"
        or event == "LEARNED_SPELL_IN_SKILL_LINE"
        or event == "SKILL_LINES_CHANGED" then
        if ns.ScanSpellbook then ns:ScanSpellbook() end
        return
    end

    if event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_CLOSE"
        or event == "TRADE_SKILL_LIST_UPDATE"
        or event == "TRADE_SKILL_DATA_SOURCE_CHANGED" or event == "NEW_RECIPE_LEARNED" then
        RefreshEnchantingAfterProfessionUpdate()
    end
end)
