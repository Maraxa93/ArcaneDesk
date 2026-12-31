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

function ns:ScanEnchantingRecipes()
    local result = {
        available = false,
        professionFound = false,
        recipes = {},
        message = "Enchanting scan has not run yet.",
    }

    local api = C_TradeSkillUI
    if not api
        or type(api.GetAllProfessionTradeSkillLines) ~= "function"
        or type(api.GetProfessionInfoBySkillLineID) ~= "function"
        or type(api.GetProfessionSpells) ~= "function"
        or type(api.GetRecipeInfo) ~= "function" then
        result.message = "This client does not expose the required profession recipe APIs."
        self.EnchantingScan = result
        return result
    end

    local okLines, skillLineIDs = pcall(api.GetAllProfessionTradeSkillLines)
    if not okLines or type(skillLineIDs) ~= "table" then
        result.message = "Could not read profession skill lines. Open Enchanting and try Rescan."
        self.EnchantingScan = result
        return result
    end

    result.available = true
    local seen = {}

    for _, skillLineID in ipairs(skillLineIDs) do
        local okProfession, professionInfo = pcall(api.GetProfessionInfoBySkillLineID, skillLineID)
        if okProfession and type(professionInfo) == "table" then
            local professionName = Lower(professionInfo.professionName)
            local professionID = tonumber(professionInfo.professionID)

            if professionName:find("enchant", 1, true) or professionID == 333 then
                result.professionFound = true

                local okSpells, spellIDs = pcall(api.GetProfessionSpells, professionID, skillLineID)
                if okSpells and type(spellIDs) == "table" then
                    for _, spellID in ipairs(spellIDs) do
                        local okRecipe, recipeInfo = pcall(api.GetRecipeInfo, spellID)
                        if okRecipe and type(recipeInfo) == "table" then
                            local recipeName = tostring(recipeInfo.name or ("Recipe " .. tostring(spellID)))
                            local nameLower = Lower(recipeName)
                            local isEnchant = recipeInfo.isEnchantingRecipe == true
                                or nameLower:find("enchant", 1, true) ~= nil

                            if isEnchant and recipeInfo.learned ~= false then
                                local recipeID = tonumber(recipeInfo.recipeID) or tonumber(spellID)
                                local key = tostring(recipeID)

                                if not seen[key] then
                                    seen[key] = true
                                    table.insert(result.recipes, {
                                        key = key,
                                        recipeID = recipeID,
                                        spellID = tonumber(spellID),
                                        name = recipeName,
                                        skillLineID = skillLineID,
                                    })
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    table.sort(result.recipes, function(a, b)
        return Lower(a.name) < Lower(b.name)
    end)

    if not result.professionFound then
        result.message = "Enchanting was not found on this character."
    elseif #result.recipes == 0 then
        result.message = "Enchanting found, but no learned enchant recipes were returned. Open the profession window and rescan."
    else
        result.message = tostring(#result.recipes) .. " learned enchant recipe(s) detected."
    end

    self.EnchantingScan = result
    self.EnchantingRecipes = result.recipes
    return result
end

function ns:ScanSpellbook()
    local result = {
        available = false,
        total = 0,
        relevantSpells = {},
        knownCatalog = {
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
                        end
                    elseif nameLower:find("conjure water", 1, true) then
                        category = "water"
                        result.counts.water = result.counts.water + 1
                        local rank = ParseRank(subName)
                        local catalogKey = rank and WATER_KEYS_BY_RANK[rank]
                        if catalogKey then
                            result.knownCatalog.water[catalogKey] = true
                        end
                    elseif nameLower:match("^portal:") then
                        category = "portals"
                        result.counts.portals = result.counts.portals + 1
                        local destination = name:match("^[Pp]ortal:%s*(.+)$")
                        local catalogKey = destination and PORTAL_KEYS[NormalizeKey(destination)]
                        if catalogKey then
                            result.knownCatalog.portals[catalogKey] = true
                        end
                    end

                    if category then
                        table.insert(result.relevantSpells, {
                            category = category,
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
scannerEvents:RegisterEvent("PLAYER_LOGIN")
scannerEvents:RegisterEvent("SPELLS_CHANGED")
scannerEvents:RegisterEvent("LEARNED_SPELL_IN_SKILL_LINE")
scannerEvents:RegisterEvent("NEW_RECIPE_LEARNED")
scannerEvents:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
scannerEvents:SetScript("OnEvent", function()
    if ns.ScanSpellbook then
        ns:ScanSpellbook()
    end
end)
