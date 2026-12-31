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
            return skillLineID, tonumber(info.professionID) or 333, info.professionName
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

    local ok, opened = pcall(api.OpenTradeSkill, skillLineID)
    if not ok or opened == false then
        self.EnchantingScan = {
            available = true,
            professionFound = true,
            recipes = {},
            message = "Found Enchanting, but Forever could not open its profession window.",
        }
        if self.RefreshUI then self:RefreshUI() end
        return false
    end

    self.EnchantingScan = {
        available = true,
        professionFound = true,
        recipes = {},
        message = "Opening Enchanting. Wait for its recipe list to load, then scan again.",
    }
    if self.RefreshUI then self:RefreshUI() end
    return true
end

function ns:ScanEnchantingRecipes()
    local result = {
        available = false,
        professionFound = false,
        professionOpen = false,
        recipes = {},
        message = "Enchanting scan has not run yet.",
        source = nil,
    }

    local api = C_TradeSkillUI
    if not api then
        result.message = "C_TradeSkillUI is unavailable in this client."
        self.EnchantingScan = result
        return result
    end

    local skillLineID, professionID = self:FindEnchantingSkillLine()
    if skillLineID then
        self.EnchantingSkillLineID = skillLineID
        self.EnchantingProfessionID = professionID
    end
    result.professionFound = skillLineID ~= nil

    -- In Forever, recipe info can be incomplete for a profession that is not
    -- currently open. Read the live recipe list only after Enchanting is shown.
    local openProfession
    if type(api.GetBaseProfessionInfo) == "function" then
        local openOK, info = pcall(api.GetBaseProfessionInfo)
        if openOK and IsEnchantingProfession(info) then
            openProfession = info
        end
    end

    if not openProfession then
        result.message = result.professionFound
            and "Enchanting is learned. Click Open Enchanting, wait for the profession window to load, then click Rescan."
            or "Enchanting was not found among this character's learned professions."
        self.EnchantingScan = result
        self.EnchantingRecipes = {}
        return result
    end

    result.professionOpen = true
    result.available = true

    local recipeIDs
    local recipeSource

    -- GetAllRecipeIDs is present in the Forever client and returns the open
    -- profession's recipe IDs. Keep guarded fallbacks for client variations.
    if type(api.GetAllRecipeIDs) == "function" then
        local listOK, ids = pcall(api.GetAllRecipeIDs)
        if listOK and type(ids) == "table" then
            recipeIDs = ids
            recipeSource = "GetAllRecipeIDs"
        end
    end

    if (type(recipeIDs) ~= "table" or #recipeIDs == 0)
        and type(api.GetFilteredRecipeIDs) == "function" then
        local listOK, ids = pcall(api.GetFilteredRecipeIDs)
        if listOK and type(ids) == "table" and #ids > 0 then
            recipeIDs = ids
            recipeSource = "GetFilteredRecipeIDs"
        end
    end

    if (type(recipeIDs) ~= "table" or #recipeIDs == 0)
        and type(api.GetProfessionSpells) == "function" then
        local currentProfessionID = tonumber(openProfession.professionID) or professionID or 333
        local currentSkillLineID = skillLineID
        local listOK, ids = pcall(api.GetProfessionSpells, currentProfessionID, currentSkillLineID)
        if listOK and type(ids) == "table" then
            recipeIDs = ids
            recipeSource = "GetProfessionSpells"
        end
    end

    if type(recipeIDs) ~= "table" or #recipeIDs == 0 then
        result.message = "Enchanting is open, but Forever has not returned a recipe list yet. Wait a moment and press Rescan."
        self.EnchantingScan = result
        self.EnchantingRecipes = {}
        return result
    end

    result.source = recipeSource
    local seen = {}
    local getSpellName = C_Spell and C_Spell.GetSpellName

    for _, recipeSpellID in ipairs(recipeIDs) do
        local infoOK, recipeInfo = false, nil
        if type(api.GetRecipeInfo) == "function" then
            infoOK, recipeInfo = pcall(api.GetRecipeInfo, recipeSpellID)
        end

        if infoOK and type(recipeInfo) == "table" then
            local learned = recipeInfo.learned
            local isEnchant = recipeInfo.isEnchantingRecipe == true
                or IsEnchantingProfession(openProfession)

            if isEnchant and learned ~= false and recipeInfo.isDummyRecipe ~= true then
                local recipeID = tonumber(recipeInfo.recipeID) or tonumber(recipeSpellID)
                local key = tostring(recipeID)
                if not seen[key] then
                    seen[key] = true
                    local recipeName = tostring(recipeInfo.name or "")
                    if recipeName == "" and type(getSpellName) == "function" then
                        local nameOK, spellName = pcall(getSpellName, recipeSpellID)
                        if nameOK then recipeName = tostring(spellName or "") end
                    end
                    if recipeName == "" then recipeName = "Enchant recipe " .. key end

                    table.insert(result.recipes, {
                        key = key,
                        recipeID = recipeID,
                        spellID = tonumber(recipeSpellID),
                        skillLineID = skillLineID,
                        name = recipeName,
                    })
                end
            end
        end
    end

    table.sort(result.recipes, function(a, b)
        return Lower(a.name) < Lower(b.name)
    end)

    if #result.recipes > 0 then
        result.message = string.format("%d learned Enchanting recipe(s) detected via %s.", #result.recipes, recipeSource)
    else
        result.message = "Enchanting opened, but no learned recipe records were returned. Confirm the profession window has finished loading, then press Rescan."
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
local registeredEvents = {
    "PLAYER_LOGIN",
    "SPELLS_CHANGED",
    "LEARNED_SPELL_IN_SKILL_LINE",
    "NEW_RECIPE_LEARNED",
    "TRADE_SKILL_SHOW",
    "TRADE_SKILL_LIST_UPDATE",
    "TRADE_SKILL_DATA_SOURCE_CHANGED",
}
for _, eventName in ipairs(registeredEvents) do
    pcall(scannerEvents.RegisterEvent, scannerEvents, eventName)
end

local function RefreshEnchantingAfterProfessionUpdate()
    local function Scan()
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

scannerEvents:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" or event == "SPELLS_CHANGED"
        or event == "LEARNED_SPELL_IN_SKILL_LINE" then
        if ns.ScanSpellbook then ns:ScanSpellbook() end
        return
    end

    if event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE"
        or event == "TRADE_SKILL_DATA_SOURCE_CHANGED" or event == "NEW_RECIPE_LEARNED" then
        RefreshEnchantingAfterProfessionUpdate()
    end
end)
